class_name CharacterSpecials
extends Node
## Shared type actions. The ball owns integration/contact; Scorecraft owns awards.
## Legacy homing signal names remain the presentation/scoring adapter contract.
signal character_changed(id: String)
signal special_activated(id: String)
signal target_acquired(target: Node2D)
signal homing_started(target: Node2D, direction: Vector2)
signal homing_ended(reason: String)
signal special_hit(target: Node2D, multiplier: int)
signal flight_started
signal flight_lift_applied
signal flight_ended(reason: String)
signal smash_started
signal smash_diving
signal smash_ended
signal area_started(source: String, origin: Vector2, size: Vector2)
signal area_target_activated(source: String, target: Node2D, multiplier: int)
signal area_completed(source: String, targets: int, rings: int)
signal effects_cleared(reason: String)
signal meter_changed(value: float)
signal meter_spent(amount: float)
signal meter_replenished(amount: float)
## Only the extra charge actually retained after capacity clipping.
signal team_charge_added(amount: float)
## Full menu order. Each row has one runner per team, from Sonic to Ancients.
const CHARACTERS := {
 "sonic": preload("res://data/characters/sonic.tres"),
 "shadow": preload("res://data/characters/shadow.tres"),
 "amy": preload("res://data/characters/amy.tres"),
 "espio": preload("res://data/characters/espio.tres"),
 "metal_sonic": preload("res://data/characters/metal_sonic.tres"),
 "marine": preload("res://data/characters/marine.tres"),
 "emerl": preload("res://data/characters/emerl.tres"),
 "tails": preload("res://data/characters/tails.tres"),
 "rouge": preload("res://data/characters/rouge.tres"),
 "cream": preload("res://data/characters/cream.tres"),
 "charmy": preload("res://data/characters/charmy.tres"),
 "sage": preload("res://data/characters/sage.tres"),
 "silver": preload("res://data/characters/silver.tres"),
 "tikal": preload("res://data/characters/tikal.tres"),
 "knuckles": preload("res://data/characters/knuckles.tres"),
 "omega": preload("res://data/characters/omega.tres"),
 "big": preload("res://data/characters/big.tres"),
 "vector": preload("res://data/characters/vector.tres"),
 "eggman": preload("res://data/characters/eggman.tres"),
 "blaze": preload("res://data/characters/blaze.tres"),
 "chaos": preload("res://data/characters/chaos.tres"),
}
## Stable editor and spin_ball.gdshader indices. Append new entries here.
const CHARACTER_IDS: Array[String] = [
 "sonic", "tails", "knuckles", "shadow", "rouge", "amy", "blaze", "cream", "big",
 "sage", "metal_sonic", "emerl", "chaos", "eggman",
 "omega", "espio", "charmy", "vector", "marine", "silver", "tikal",
]
const FLIGHT_KEY := "type_flight"
const SMASH_RISE := 1.0
const SMASH_DIVE := 1.0
var game: Node
var character_id := "sonic"
var definition: CharacterDefinition = CHARACTERS.sonic
var action: TypeAction:
 get: return definition.type_action
var target: Node2D
var pending_target: Node2D
var homing_remaining := 0.0
var windup_remaining := 0.0
var windup_origin := Vector2.ZERO
## Current target-facing unit vector in gameplay XY, zero when inactive.
var homing_direction := Vector2.ZERO
var flight_remaining := 0.0
var _dash_exit_pending := false
var _dash_exit_direction := Vector2.ZERO
var _area_pending := false
var smash_remaining := 0.0
var smash_origin := Vector2.ZERO
var feedback := "Collect rings and hit bumpers to charge"
var _scan_remaining := 0.0
var _flight_modifier := PhysicsModifier.new()
var _flight_weight := -1.0

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_PAUSABLE
 _flight_modifier.display_name = "Flight (temporary)"
 game.ball.type_action_controller = self
 game.ball.physical_impact.connect(_on_impact)
 game.ball.reposition_requested.connect(_on_reposition)

func select_character(id: String) -> void:
 if not CHARACTERS.has(id):
  return
 reset(true, "Character changed")
 character_id = id
 game.character_id = id
 definition = CHARACTERS[id]
 game.tuning.use_profile(definition.profile)
 character_changed.emit(id)

func can_use() -> bool:
 return not get_tree().paused and not game.loading_act and not game.ball.on_ramp and not game.ball.serve_pending and not game.ball._teleport_pending and game.respawn_time < 0.0

func ready_to_use() -> bool:
 return game.special_meter >= definition.meter_cost and flight_remaining <= 0.0 and homing_remaining <= 0.0 and not _area_pending

func charge(base_amount: float) -> Dictionary:
 var normal := base_amount * float(game.tuning.effective.special_meter_charge_multiplier)
 return apply_charge(normal, normal * maxf(0.0, definition.team.special_charge_bonus_percent))

## Return only the clipped portion. Stored charge has already received all
## modifiers, so keep its Team share separate until the meter accepts it.
func apply_charge(normal: float, team_bonus: float) -> Dictionary:
 var before: float = game.special_meter
 var ordinary_meter := minf(definition.meter_capacity, before + normal)
 var requested := before + normal + team_bonus
 game.special_meter = minf(definition.meter_capacity, requested)
 var team_gain: float = game.special_meter - ordinary_meter
 if team_gain > 0.0: team_charge_added.emit(team_gain)
 _notify_charge(before)
 if requested <= definition.meter_capacity: return {}
 return {"normal": maxf(0.0, before + normal - ordinary_meter), "team": maxf(0.0, team_bonus - team_gain)}

## A refund restores meter already spent, independent of charge multipliers.
func refund(amount: float) -> void:
 var before: float = game.special_meter
 game.special_meter = minf(definition.meter_capacity, before + maxf(0.0, amount))
 _notify_charge(before)

func _notify_charge(before: float) -> void:
 var gained: float = game.special_meter - before
 if gained > 0.0:
  meter_replenished.emit(gained)
  meter_changed.emit(game.special_meter)

func find_target() -> Node2D:
 var nearest: Node2D
 var best_distance := action.target_range
 var best_priority := 2
 var query := PhysicsTestMotionParameters2D.new()
 query.from = game.ball.transform
 query.margin = 0.1 * game.ball.radius / PlaygroundBall.RADIUS
 var hit := PhysicsTestMotionResult2D.new()
 for candidate: Node2D in game.playfield.bumpers:
  if not game.scoring_target_eligible(candidate):
   continue
  var distance: float = game.ball.position.distance_to(candidate.global_position)
  var priority := _homing_priority(candidate, &"bumper")
  if distance < 0.01 or distance > action.target_range or priority > best_priority or (priority == best_priority and distance > best_distance):
   continue
  # Sweep the full authoritative ball shape. Terrain, paddles and closed gates
  # reject a target if they are the first obstruction, including narrow corners.
  query.motion = candidate.global_position - game.ball.position
  if PhysicsServer2D.body_test_motion(game.ball.get_rid(), query, hit) and hit.get_collider() == candidate:
   best_distance = distance
   best_priority = priority
   nearest = candidate
 for candidate: Node2D in game.enemy_targets():
  var distance: float = game.ball.position.distance_to(candidate.global_position)
  var priority := _homing_priority(candidate, &"enemy")
  if distance < 0.01 or distance > action.target_range or priority > best_priority or (priority == best_priority and distance > best_distance): continue
  query.motion = candidate.global_position - game.ball.position
  # Enemies are sensors, so a clear full-ball sweep has no native collision.
  if not PhysicsServer2D.body_test_motion(game.ball.get_rid(), query, hit):
   best_distance = distance
   best_priority = priority
   nearest = candidate
 return nearest

func _homing_priority(candidate: Node2D, kind: StringName) -> int:
 var source := str(candidate.get_meta("scoring_source", candidate.get_instance_id()))
 # All living enemies, including respawns, compete with fresh bumpers.
 if not game.scorecraft.enabled or game.scorecraft.builder_eligible(kind, source): return 0
 return 1

func _set_target(value: Node2D) -> void:
 if target != value:
  target = value
  target_acquired.emit(target)

func activate() -> bool:
 if not can_use():
  feedback = "Launch and resume play before using Special"
  return false
 if not ready_to_use():
  feedback = "Special already active" if flight_remaining > 0.0 or homing_remaining > 0.0 or _area_pending else "Need %d meter (%d / %d)" % [definition.meter_cost, game.special_meter, definition.meter_capacity]
  return false
 if action.kind == TypeAction.Kind.SPEED:
  if game.ball.in_loop or (is_instance_valid(game.ball.launch_tube) and game.ball.launch_tube.contained):
   feedback = "Finish the ride before using Target Boost"
   return false
  _set_target(find_target())
  if not is_instance_valid(target):
   feedback = "No clear target in range — meter kept"
   return false
  var offset: Vector2 = target.global_position - game.ball.position
  pending_target = target
  homing_direction = offset.normalized()
  windup_remaining = action.dash_windup
  windup_origin = game.ball.position
  game.ball.linear_velocity = Vector2.ZERO
  game.ball.angular_velocity = 0.0
  game.ball._reset_steering("Target Boost")
  homing_remaining = action.dash_duration(offset.length(), 0.0)
  _dash_exit_pending = false
  feedback = "TARGET BOOST — enemy locked" if target.has_meta("enemy_id") else "TARGET BOOST — bumper locked"
  homing_started.emit(pending_target, homing_direction)
 elif action.kind == TypeAction.Kind.FLY:
  flight_remaining = action.flight_duration
  _flight_weight = -1.0
  _update_flight()
  # One bounded impulse can rescue a fall. It does not continuously power ascent.
  if game.ball.linear_velocity.y > 0.0:
   var lift: float = minf(action.flight_lift_limit, game.ball.linear_velocity.y + 160.0)
   game.ball.apply_central_impulse(Vector2.UP * lift * game.ball.mass)
   if lift > 0.0: flight_lift_applied.emit()
  feedback = "FLIGHT — guide the shot"
  flight_started.emit()
 elif action.kind == TypeAction.Kind.POWER:
  if game.ball.in_loop or (is_instance_valid(game.ball.launch_tube) and game.ball.launch_tube.contained):
   feedback = "Finish the ride before using Table Smash"
   return false
  smash_origin = game.ball.position
  smash_remaining = SMASH_RISE + SMASH_DIVE
  game.ball.linear_velocity = Vector2.ZERO
  game.ball.angular_velocity = 0.0
  game.ball._reset_steering("Table Smash")
  feedback = "TABLE SMASH — jump"
 else:
  return false
 # Prevent synchronous callback reentry while a radial use is being resolved.
 _area_pending = action.kind == TypeAction.Kind.POWER
 game.special_meter = maxf(0.0, game.special_meter - definition.meter_cost)
 meter_spent.emit(definition.meter_cost)
 meter_changed.emit(game.special_meter)
 special_activated.emit(character_id)
 if smash_remaining > 0.0: smash_started.emit()
 return true

func smash_height_fraction() -> float:
 if smash_remaining <= 0.0: return 0.0
 if smash_remaining > SMASH_DIVE:
  return 1.0 - pow((smash_remaining - SMASH_DIVE) / SMASH_RISE, 2)
 return 1.0 - pow(1.0 - smash_remaining / SMASH_DIVE, 2)

func _on_reposition() -> void:
 _cancel_smash()
 clear_homing("Repositioned")
 _dash_exit_pending = false
 _dash_exit_direction = Vector2.ZERO

func _cancel_smash() -> void:
 if smash_remaining <= 0.0: return
 smash_remaining = 0.0
 _area_pending = false
 smash_ended.emit()

func _advance_smash(delta: float) -> void:
 if not can_use() or game.ball.in_loop or (is_instance_valid(game.ball.launch_tube) and game.ball.launch_tube.contained):
  _cancel_smash()
  return
 var rising := smash_remaining > SMASH_DIVE
 smash_remaining = maxf(0.0, smash_remaining - delta)
 if is_equal_approx(smash_remaining, SMASH_DIVE): smash_remaining = SMASH_DIVE
 if is_zero_approx(smash_remaining):
  smash_remaining = 0.0
  _release_area("table_smash", smash_origin)
  _area_pending = false
  smash_ended.emit()
 elif rising and smash_remaining <= SMASH_DIVE:
  feedback = "TABLE SMASH — slam"
  smash_diving.emit()

func _on_impact(body: Node2D, _normal: Vector2, _speed: float) -> void:
 if homing_remaining > 0.0 and body != pending_target:
  clear_homing("Collision")

# True while the planted sprint owns this physics step.
func integrate_guidance(state: PhysicsDirectBodyState2D) -> bool:
 if homing_remaining <= 0.0: return false
 if not can_use() or not is_instance_valid(pending_target):
  clear_homing("Target lost")
  return false
 var enemy := pending_target.has_meta("enemy_id")
 if (enemy and not game.enemy_targets().has(pending_target)) or (not enemy and not game.scoring_target_eligible(pending_target)):
  clear_homing("Target lost")
  return false
 if windup_remaining > 0.0:
  state.transform = Transform2D(0.0, windup_origin)
 else:
  homing_remaining = maxf(0.0, homing_remaining - state.step)
 var offset: Vector2 = pending_target.global_position - state.transform.origin
 if homing_remaining == 0.0 or offset.length() > action.target_range * 1.5:
  clear_homing("Expired")
  feedback = "Target Boost ended — no bonus"
  return false
 # Revalidate a moving/closing route using the full ball, never steer through walls.
 var query := PhysicsTestMotionParameters2D.new()
 query.from = state.transform
 query.motion = offset
 query.margin = 0.1 * game.ball.radius / PlaygroundBall.RADIUS
 var hit := PhysicsTestMotionResult2D.new()
 if PhysicsServer2D.body_test_motion(game.ball.get_rid(), query, hit) and hit.get_collider() != pending_target:
  clear_homing("Blocked")
  return false
 if not offset.is_zero_approx(): homing_direction = offset.normalized()
 if windup_remaining > 0.0:
  state.linear_velocity = Vector2.ZERO
  state.angular_velocity = 0.0
  windup_remaining = maxf(0.0, windup_remaining - state.step)
  if windup_remaining < 0.000001:
   windup_remaining = 0.0
   homing_remaining = action.dash_duration(offset.length(), 0.0)
  return true
 var contact_radius: float = game.ball.radius + (12.0 if enemy else game.playfield.bumper_radius(pending_target))
 state.linear_velocity = action.guided_velocity(state.linear_velocity, offset, contact_radius, state.step)
 game.ball._reset_steering("Target Boost")
 return false

func finish_guidance(state: PhysicsDirectBodyState2D) -> void:
 if not _dash_exit_pending: return
 _dash_exit_pending = false
 var velocity := state.linear_velocity
 if _dash_exit_direction != Vector2.ZERO:
  # Preserve tangent motion and an existing outward rebound, but replace inward
  # enemy pass-through with a small recoil. No scripted position changes.
  var outward := velocity.dot(_dash_exit_direction)
  velocity += _dash_exit_direction * maxf(0.0, action.dash_contact_speed - outward)
 state.linear_velocity = velocity.limit_length(action.dash_exit_speed)
 _dash_exit_direction = Vector2.ZERO
 game.ball._reset_steering("Target Boost exit")

func _area_contains(_source: String, origin: Vector2, point: Vector2) -> bool:
 return origin.distance_squared_to(point) <= pow(clampf(action.smash_radius, 0.0, 600.0), 2)

func _release_area(source: String, origin: Vector2) -> void:
 if source != "table_smash": return
 # Reuse the original radial target lists and atomic claim/cooldown callbacks.
 # Stateful switches, banks, rails, gates, slingshots and springs are not in them.
 area_started.emit(source, origin, Vector2.ONE * clampf(action.smash_radius, 0, 600))
 var seen: Dictionary = {}
 var count := 0
 var pickups := 0
 for body: Node2D in game.playfield.bumpers:
  if not game.scoring_target_eligible(body) or seen.has(body.get_instance_id()): continue
  seen[body.get_instance_id()] = true
  if _area_contains(source, origin, body.global_position) and game.activate_area_target(body, source, 1):
   count += 1
   area_target_activated.emit(source, body, 1)
 for body: Node2D in game.enemy_targets():
  if seen.has(body.get_instance_id()): continue
  seen[body.get_instance_id()] = true
  if _area_contains(source, origin, body.global_position) and game.destroy_enemy_target(body, StringName(source)):
   count += 1
   area_target_activated.emit(source, body, 1)
 for index in game.ring_field.rings.size():
  var ring: Dictionary = game.ring_field.rings[index]
  if not ring.active or not game.ring_field.ring_eligible(ring) or not _area_contains(source, origin, ring.home): continue
  if game.ring_field.claim_ring(index, source, 1): pickups += 1
 feedback = "TABLE SMASH — %d targets, %d rings" % [count, pickups]
 area_completed.emit(source, count, pickups)

func hit_multiplier(body: Node2D) -> int:
 if homing_remaining > 0.0 and windup_remaining <= 0.0 and is_instance_valid(pending_target) and body == pending_target:
  _dash_exit_direction = -homing_direction
  clear_homing("Hit")
  feedback = "TARGET BOOST HIT!"
  if game.scorecraft.enabled:
   feedback += " +1 combo hit" if body.has_meta("enemy_id") else " Combo cashed out"
  special_hit.emit(body, 5)
  return 5 # Existing Scorecraft Target Boost marker, not a 5x multiplier.
 return 1

func clear_homing(reason: String = "Cancelled") -> void:
 var was_homing := homing_direction != Vector2.ZERO
 pending_target = null
 windup_remaining = 0.0
 homing_remaining = 0.0
 homing_direction = Vector2.ZERO
 _set_target(null)
 if was_homing:
  _dash_exit_pending = true
  if reason != "Hit": _dash_exit_direction = Vector2.ZERO
  homing_ended.emit(reason)

func reset(clear_meter: bool = false, reason: String = "Reset") -> void:
 game._target_awards.clear()
 _cancel_smash()
 _area_pending = false
 clear_homing(reason)
 _dash_exit_pending = false
 _dash_exit_direction = Vector2.ZERO
 var was_flying := flight_remaining > 0.0
 flight_remaining = 0.0
 game.tuning.clear_temporary(FLIGHT_KEY)
 if was_flying:
  flight_ended.emit(reason)
 if clear_meter:
  game.special_meter = 0.0
  meter_changed.emit(0.0)
 feedback = "Collect rings and hit bumpers to charge"
 effects_cleared.emit(reason)

func act_advanced() -> void:
 reset(false, "Act advanced")

func _update_flight() -> void:
 var weight := smoothstep(0.0, action.flight_fade, flight_remaining)
 if is_equal_approx(weight, _flight_weight):
  return
 _flight_weight = weight
 _flight_modifier.multipliers.clear()
 for key: String in action.flight_multipliers:
  _flight_modifier.multipliers[key] = lerpf(1.0, action.flight_multipliers[key], weight)
 game.tuning.set_temporary(FLIGHT_KEY, _flight_modifier)

func _physics_process(delta: float) -> void:
 if smash_remaining > 0.0: _advance_smash(delta)
 if flight_remaining > 0.0:
  flight_remaining = maxf(0.0, flight_remaining - delta)
  if flight_remaining > 0.0:
   _update_flight()
  else:
   game.tuning.clear_temporary(FLIGHT_KEY)
   feedback = "Flight ended — ordinary physics restored"
   flight_ended.emit("Expired")
 _scan_remaining -= delta
 if _scan_remaining <= 0.0:
  _scan_remaining = 0.1
  if homing_remaining <= 0.0:
   _set_target(find_target() if action.kind == TypeAction.Kind.SPEED and ready_to_use() and can_use() else null)
