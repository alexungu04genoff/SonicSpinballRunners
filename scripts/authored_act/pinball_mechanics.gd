extends Node
## Authored mechanics run only through the authoritative ball's 120 Hz integration.
signal rail_traveled(rail_id: String, from: float, to: float)
signal mechanic_score(kind: StringName, object_id: String, points: int)
signal mechanic_rings(kind: StringName, object_id: String, amount: int)
signal feature_completed(kind: StringName, object_id: String, bonus: int)
signal enemy_destroyed(enemy_type: StringName, object_id: String, base_points: int, source: StringName)
## Movement events describe actual launches and rail ownership, independently of rewards.
signal traversal_event(kind: StringName, object_id: String, phase: StringName)
## Accepted state transitions only. Observers must not feed back into gameplay.
signal drop_target_event(bank_id: String, target_id: String, phase: StringName, target_count: int)
const Objects = preload("res://scripts/act_editor/gameplay_objects.gd")
const RailPath = preload("res://scripts/authored_act/rail_path.gd")
const LoopPath = Objects.LoopPath
const Contact = preload("res://scripts/authored_act/gimmick_geometry.gd")
const Lanes = preload("res://scripts/authored_act/passing_lanes.gd")
const Banks = preload("res://scripts/act_editor/switch_banks.gd")
const Enemies = preload("res://scripts/enemies/enemy_runtime.gd")
const Teleporter = preload("res://scripts/authored_act/teleporter.gd")
var enemies := Enemies.new()
var scoring_allowed: Callable
const MAX_FIELD_ACCELERATION := 600.0
const MAX_TICKS_PER_STEP := 2
var ball: PlaygroundBall
## Streaming coordinates several independent Act runtimes through one ball adapter.
var bind_ball_on_ready := true
## Loaded neighbors retain physical routes, but only the active Act owns objectives.
var scoring_active := true
var items: Array[Dictionary] = []
var banks: Array = []
var by_id: Dictionary = {}
var ramp: Dictionary = {}
var progress := 0.0
var speed := 0.0
var age := 0.0
var chute_entry := Vector2.ZERO
var loop_entry_offset := Vector2.ZERO
var reentry_time := 0.0
var last_track_id := ""
var _saved_layer := 2
var _saved_mask := 1
var _travel_origin: Variant = null
var exit_obstacles: Array = []
var cell_size := 50.0

func _init() -> void:
 enemies.enemy_destroyed.connect(func(type: StringName, id: String, points: int, source: StringName): enemy_destroyed.emit(type, id, points, source))
 enemies.destruction_allowed = _enemy_scoring_allowed

func _enemy_scoring_allowed() -> bool:
 return scoring_active and is_instance_valid(ball) and not ball.serve_pending and not ball._teleport_pending and (not scoring_allowed.is_valid() or scoring_allowed.call())

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_PAUSABLE
 enemies.ball = ball
 if bind_ball_on_ready: ball.mechanics = self

func _exit_tree() -> void:
 reset()
 if is_instance_valid(ball) and ball.mechanics == self: ball.mechanics = null

func add_object(placement: Dictionary, descriptor: Dictionary) -> void:
 var item := placement.duplicate(true)
 item.properties = Objects.properties(placement)
 item["spin"] = 0.0
 item["angle"] = 0.0
 item["tick_rotation"] = 0.0
 item["cooldown"] = 0.0
 item["active"] = false
 item["open"] = item.properties.get("initial_state", "closed") == "open"
 item["latched"] = false
 item["passing"] = false
 item["pulse"] = 0.0
 item["launch_count"] = 0
 if Enemies.is_enemy(item.type): enemies.add(item)
 if item.type == "moving_bumper":
  item["patrol_phase"] = 0.0
  item["patrol_offset"] = 0.0
 if item.type == "score_chute": item["lit_bars"] = 0
 if item.type == "sonic_loop": item["rings_paid"] = false
 if item.type == "drop_target_bank":
  item["targets"] = []
  item["complete"] = false
  item["reset_remaining"] = 0.0
  for offset: Vector2 in Objects.drop_positions(item):
   item.targets.append({"object_id": str(item.object_id) + "/target_" + str(item.targets.size()), "position": Vector2(item.position) + offset.rotated(deg_to_rad(float(item.rotation_degrees))), "down": false, "retraction": 0.0})
 if item.type == "spinner":
  item["goal_ticks"] = 0
  item["completions"] = 0
 if item.type == "lane_barrier":
  item["posts"] = Objects.world_posts(item)
  item["lanes"] = []
  for i in item.posts.size() - 1: item.lanes.append(Lanes.make_lane())
  item["complete"] = false
  item["completions"] = 0
 if item.type == "diverter":
  item["state"] = item.properties.initial_state
  item["pending_state"] = ""
 if item.type == "elevated_rail":
  var control: PackedVector2Array = item.properties.points.duplicate()
  for i in control.size(): control[i] = item.position + control[i].rotated(deg_to_rad(float(item.rotation_degrees)))
  item["path"] = RailPath.build(control, item.properties.terrain_ramp)
 items.append(item)
 by_id[item.object_id] = item
 descriptor["mechanic"] = item

func reset() -> void:
 leave_ramp()
 reset_motion()
 reentry_time = 0.0
 for item: Dictionary in items:
  item.spin = 0.0
  item.angle = 0.0
  item.tick_rotation = 0.0
  item.cooldown = 0.0
  item.active = false
  item.open = item.properties.get("initial_state", "closed") == "open"
  item.latched = false
  item.passing = false
  item.pulse = 0.0
  item.launch_count = 0
  if item.type == "sonic_loop": item.rings_paid = false
  if item.type == "moving_bumper":
   item.patrol_phase = 0.0
   item.patrol_offset = 0.0
   if is_instance_valid(item.get("body")): item.body.position = item.position
  if item.type == "drop_target_bank":
   item.complete = false
   item.reset_remaining = 0.0
   for target: Dictionary in item.targets:
    target.down = false
    target.retraction = 0.0
  if item.type == "spinner":
   item.goal_ticks = 0
   item.completions = 0
  if item.type == "lane_barrier":
   for i in item.lanes.size(): item.lanes[i] = Lanes.make_lane()
   item.complete = false
   item.completions = 0
  elif item.type == "diverter":
   item.state = item.properties.initial_state
   item.pending_state = ""
 for bank: Dictionary in banks:
  bank["complete"] = false
  bank["reset_remaining"] = 0.0

func reset_for_retry() -> void:
 # Objective state and authored timers belong to the Act, not the lost ball.
 leave_ramp()
 reentry_time = 0.0
 for item: Dictionary in items:
  item.latched = false
  item.passing = false
  if item.type == "spinner": item.spin = 0.0
 # Keep pending diverter commands: they represent earned routing changes and
 # will apply through the usual clearance check after the ball leaves spawn.

func reset_motion() -> void:
 _travel_origin = null
 enemies.reset_motion()
 for item: Dictionary in items:
  if item.type == "lane_barrier":
   for lane: Dictionary in item.lanes:
    lane.side = 0
    lane.latched = false

func leave_ramp(completed := false) -> void:
 var leaving_rail: bool = ramp.get("type") == "elevated_rail"
 if ramp.get("type") == "score_chute": ramp.lit_bars = 0
 var leaving_id: String = ramp.get("object_id", "")
 if is_instance_valid(ball) and not ramp.is_empty():
  if ramp.type == "sonic_loop":
   ball.loop_item = {}
   ball.transfer_serial += 1
  ball.collision_layer = _saved_layer
  ball.collision_mask = _saved_mask
  ball.gravity_scale = float(ball.tuning.effective.gravity_scale)
  last_track_id = leaving_id
  ball.has_track_frame = false
  ball.track_speed = 0.0
  ball.on_ramp = false
  ball.ramp_height = 0.0
 ramp = {}
 progress = 0.0
 speed = 0.0
 age = 0.0
 reset_motion()
 if leaving_rail: traversal_event.emit(&"elevated_rail", leaving_id, &"completed" if completed else &"exited")

func tick(dt: float) -> void:
 if scoring_active: enemies.tick(dt)
 reentry_time = maxf(0.0, reentry_time - dt)
 var budget := MAX_TICKS_PER_STEP
 for bank: Dictionary in banks:
  if not bank.get("complete", false) or float(bank.get("reset_delay", 0.0)) <= 0.0: continue
  bank.reset_remaining = maxf(0.0, float(bank.get("reset_remaining", 0.0)) - dt)
  if bank.reset_remaining <= 0.0:
   bank.complete = false
   for id: String in bank.members:
    if by_id.has(id): by_id[id].active = false
 for item: Dictionary in items:
  item.cooldown = maxf(0.0, item.cooldown - dt)
  item.pulse = maxf(0.0, item.pulse - dt)
  if item.type == "moving_bumper":
   var span := float(item.properties.patrol_right) - float(item.properties.patrol_left)
   if span > 0.0:
    var direction := -1.0 if item.properties.starting_direction == "left" else 1.0
    item.patrol_phase = fposmod(float(item.patrol_phase) + direction * float(item.properties.patrol_speed) * dt, span * 2.0)
    item.patrol_offset = float(item.properties.patrol_left) + pingpong(float(item.patrol_phase) - float(item.properties.patrol_left), span)
    item.body.position = Vector2(item.position) + Vector2.RIGHT * float(item.patrol_offset)
  if item.type == "drop_target_bank": tick_drop_bank(item, dt)
  if item.type == "lane_barrier":
   for lane: Dictionary in item.lanes: lane.pulse = maxf(0.0, lane.pulse - dt)
   if item.complete and item.cooldown <= 0.0:
    item.complete = false
    for lane: Dictionary in item.lanes: lane.lit = false
  if item.type != "spinner": continue
  var rotation_step: float = item.spin * dt
  item.angle = fposmod(item.angle + rotation_step, TAU)
  item.tick_rotation += absf(rotation_step)
  item.spin *= exp(-float(item.properties.decay) * dt)
  if absf(item.spin) < 0.02: item.spin = 0.0
  var ticks := mini(budget, floori(item.tick_rotation / PI))
  # Discard excess complete rotations instead of building an event backlog.
  item.tick_rotation = fmod(item.tick_rotation, PI)
  if not scoring_active: continue
  for i in ticks:
   mechanic_score.emit(&"spinner_tick", item.object_id, int(item.properties.tick_score))
   if not bool(item.properties.completion_enabled): continue
   item.goal_ticks += 1
   if item.goal_ticks >= int(item.properties.target_ticks):
    # Consume the threshold before dispatch, so callbacks cannot award it twice.
    item.goal_ticks = 0
    item.completions += 1
    item.pulse = 0.6
    complete_feature(&"spinner_goal", item.object_id, int(item.properties.completion_bonus))
  budget -= ticks

static func magnetic_acceleration(item: Dictionary, at: Vector2) -> Vector2:
 var offset: Vector2 = item.position - at
 var distance := offset.length()
 var radius := float(item.properties.radius)
 if distance >= radius or distance < 0.001: return Vector2.ZERO
 # Smooth center clamp and outer falloff: no inverse-distance singularity or trap.
 var weight := minf(1.0, distance / maxf(8.0, radius * 0.2)) * (1.0 - distance / radius)
 return offset / distance * float(item.properties.strength) * weight * (-1.0 if item.properties.mode == "repel" else 1.0)

func apply_fields(state: PhysicsDirectBodyState2D) -> void:
 var acceleration := Vector2.ZERO
 for item: Dictionary in items:
  if item.type == "magnetic_field": acceleration += magnetic_acceleration(item, state.transform.origin)
 state.apply_central_impulse(acceleration.limit_length(MAX_FIELD_ACCELERATION) * ball.mass * state.step)

static func crossing_fraction(start: Vector2, end: Vector2, center: Vector2, forward: Vector2, half_width: float, one_way: bool) -> float:
 var a := (start - center).dot(forward)
 var b := (end - center).dot(forward)
 if one_way and not (a <= 0.0 and b > 0.0): return -1.0
 if not one_way and not ((a <= 0.0 and b > 0.0) or (a >= 0.0 and b < 0.0)): return -1.0
 var fraction := -a / (b - a)
 var sideways := Vector2(-forward.y, forward.x)
 if absf((start.lerp(end, fraction) - center).dot(sideways)) > half_width: return -1.0
 return fraction

func observe_actual_motion(state: PhysicsDirectBodyState2D) -> void:
 # Reward only actual travel since the last integration, never a speculative shot
 # that the ball's conservative terrain sweep might rebound before completing.
 if _travel_origin != null:
  if not ball.on_ramp: enemies.observe(state, _travel_origin, ball.radius)
  _observe_travel(state, _travel_origin, state.transform.origin)
 _travel_origin = state.transform.origin

func observe_motion(state: PhysicsDirectBodyState2D, sample_travel := true) -> bool:
 if items.is_empty(): return false
 if sample_travel: observe_actual_motion(state)
 var start := state.transform.origin
 var motion := state.linear_velocity * state.step
 _advance_diverters(start, motion)
 var query := PhysicsTestMotionParameters2D.new()
 query.from = state.transform
 query.motion = motion
 var hit := PhysicsTestMotionResult2D.new()
 if PhysicsServer2D.body_test_motion(ball.get_rid(), query, hit): motion = hit.get_travel()
 var end := start + motion
 if _observe_teleporters(state, start, motion): return true
 if _observe_gimmicks(state, start, motion):
  # Launches and one-way responses remain ordinary free flight on the same ball.
  # The native-body sweep still protects the new direction against nearby terrain.
  ball.flipper_launch_pending = false
  ball._guard_fast_motion(state)
  ball._previous_step_velocity = state.linear_velocity
  return true
 for item: Dictionary in items:
  if item.type == "spinner" and item.cooldown <= 0.0:
   var forward := Vector2.UP.rotated(deg_to_rad(float(item.rotation_degrees)))
   if crossing_fraction(start, end, item.position, forward, float(item.properties.width) * 0.5, false) >= 0.0:
    item.spin = clampf(float(item.spin) + state.linear_velocity.dot(forward) * 0.08, -float(item.properties.max_spin), float(item.properties.max_spin))
    item.cooldown = 0.08
  elif item.type == "score_chute" and scoring_active and reentry_time <= 0.0:
   var down := -Objects.forward(item)
   var width := float(item.properties.width)
   var top := Vector2(item.position) - down * width * 0.3
   var fraction := crossing_fraction(start, end, top, down, width * 0.5 - ball.radius, true)
   if fraction < 0.0: continue
   var entry := start.lerp(end, fraction)
   # Keep the lateral entry coordinate, including on a rotated chute.
   query.from = Transform2D(0.0, entry)
   query.motion = down * (width * 0.6 + ball.radius + 1.0)
   if PhysicsServer2D.body_test_motion(ball.get_rid(), query): continue
   chute_entry = entry
   item.lit_bars = 0
   _capture(item)
   advance_ramp(state, state.step * (1.0 - fraction))
   return true
  elif item.type == "sonic_loop" and scoring_active and (reentry_time <= 0.0 or item.object_id != last_track_id):
   var fraction := LoopPath.entry_fraction(start, end, state.linear_velocity, item, ball.radius)
   if fraction < 0.0: continue
   loop_entry_offset = start.lerp(end, fraction) - Vector2(item.position)
   _capture(item)
   ball.loop_item = item
   ball.transfer_serial += 1
   speed = clampf(state.linear_velocity.dot(Objects.forward(item)), 420.0, 900.0)
   advance_ramp(state, state.step * (1.0 - fraction))
   return true
  elif item.type == "elevated_rail" and reentry_time <= 0.0:
   var forward := RailPath.tangent(item.path, 0.0)
   var incoming := state.linear_velocity.dot(forward)
   if incoming < float(item.properties.entry_speed): continue
   if incoming / maxf(1.0, state.linear_velocity.length()) < 0.35: continue
   var fraction := crossing_fraction(start, end, item.path.points[0], forward, maxf(1.0, float(item.properties.width) * 0.5 - ball.radius), true)
   if fraction < 0.0: continue
   _capture(item)
   speed = minf(incoming, 2400.0)
   traversal_event.emit(&"elevated_rail", item.object_id, &"entered")
   advance_ramp(state, state.step * (1.0 - fraction))
   return true
 return false

func _observe_teleporters(state: PhysicsDirectBodyState2D, start: Vector2, motion: Vector2) -> bool:
 if ball.teleporter_arrival.is_finite() or ball.teleporter_cooldown > 0.0: return false
 for item: Dictionary in items:
  if item.type != "teleporter": continue
  if Contact.circle_hit(start, motion, item.position, float(item.properties.radius) + ball.radius).is_empty(): continue
  var exit := Objects.teleporter_exit(item)
  # Do not move or reward the ball if a moving body currently occupies the exit.
  if not _exit_clear(exit) or not Teleporter.hardware_clear(exit, ball.radius + 2.0, exit_obstacles, cell_size): continue
  var velocity := Objects.teleporter_direction(item) * minf(state.linear_velocity.length(), Teleporter.SPEED_CAP)
  state.transform = Transform2D(0.0, exit)
  state.linear_velocity = velocity
  state.angular_velocity = 0.0
  ball.teleporter_arrival = exit
  ball.transfer_serial += 1
  ball.teleporter_cooldown = 0.35
  ball.flipper_launch_pending = false
  ball._flipper_strike.clear()
  ball._contact_cooldowns.clear()
  ball._reset_steering("Teleporter")
  # Reset every resident Act's swept history; the jump must never collect objects.
  if is_instance_valid(ball.mechanics): ball.mechanics.reset_motion()
  ball._guard_fast_motion(state)
  ball._previous_step_velocity = state.linear_velocity
  traversal_event.emit(&"teleporter", item.object_id, &"used")
  return true
 return false

func _activate_switch(item: Dictionary) -> void:
 if not scoring_active or item.active: return
 item.active = true
 item.latched = true
 item.pulse = 0.25
 mechanic_score.emit(&"switch", item.object_id, int(item.properties.score_reward))
 for bank: Dictionary in banks:
  if bank.get("complete", false): continue
  var complete: bool = not bank.members.is_empty()
  for id: String in bank.members:
   if not by_id.has(id) or not by_id[id].active: complete = false
  if not complete: continue
  bank["complete"] = true
  bank["reset_remaining"] = float(bank.get("reset_delay", 0.0))
  complete_feature(&"switch_bank", bank.bank_id, int(bank.get("completion_bonus", 0)))
  for action: Dictionary in Banks.actions(bank):
   if not by_id.has(action.object_id): continue
   var target: Dictionary = by_id[action.object_id]
   if action.action == "open": target.open = true
   else: request_diverter(target, action.action)

func complete_feature(kind: StringName, object_id: String, bonus: int) -> void:
 if not scoring_active: return
 mechanic_score.emit(kind, object_id, bonus)
 feature_completed.emit(kind, object_id, bonus)

func request_diverter(item: Dictionary, action: String) -> void:
 var requested: String = item.pending_state if not str(item.pending_state).is_empty() else item.state
 match action:
  "set_a": requested = "a"
  "set_b": requested = "b"
  "toggle": requested = "b" if requested == "a" else "a"
  _: return
 item.pending_state = "" if requested == item.state else requested

func _advance_diverters(at: Vector2, motion: Vector2) -> void:
 for item: Dictionary in items:
  if item.type != "diverter" or item.pending_state == "": continue
  # The full circumscribed sweep must be empty, including this tick's travel.
  # A delayed instantaneous switch cannot intersect, carry or launch the ball.
  var nearest := Geometry2D.get_closest_point_to_segment(item.position, at, at + motion)
  if nearest.distance_to(item.position) <= float(item.properties.length) * 0.5 + ball.radius + 5.0: continue
  item.state = item.pending_state
  item.pending_state = ""
  item.pulse = 0.25

func _observe_travel(state: PhysicsDirectBodyState2D, start: Vector2, end: Vector2) -> void:
 for item: Dictionary in items:
  if item.type == "lane_barrier":
   if not scoring_active: continue
   for i in item.lanes.size():
    if not Lanes.observe(item.lanes[i], start, end, item.posts[i], item.posts[i + 1], item.properties.post_radius, ball.radius): continue
    if item.complete: continue
    var source := "%s:lane:%d" % [item.object_id, i]
    traversal_event.emit(&"lane", source, &"used")
    var reward := int(item.properties.lane_reward)
    if reward > 0:
     if item.properties.reward_type == "rings": mechanic_rings.emit(&"lane", source, reward)
     else: mechanic_score.emit(&"lane", source, reward)
    if item.properties.completion_mode == "light_all" and item.lanes.all(func(lane): return lane.lit):
     item.complete = true
     item.completions += 1
     item.cooldown = float(item.properties.reset_delay)
     item.pulse = item.cooldown
     complete_feature(&"lane_set", item.object_id, int(item.properties.completion_bonus))
  elif item.type == "dash_panel":
   var forward := Objects.forward(item)
   var half_segment := maxf(0.0, float(item.properties.width) * 0.5 - 18.0)
   var radius := 18.0 + ball.radius
   var inside := not Contact.capsule_hit(start, Vector2.ZERO, item.position, forward, half_segment, radius + 0.5).is_empty()
   if not inside: item.latched = false
   if item.latched or item.cooldown > 0.0: continue
   if inside:
    item.latched = true # Placement inside the pad is not an entry crossing.
    continue
   if (end - start).length_squared() < 0.0001: continue
   if Contact.capsule_hit(start, end - start, item.position, forward, half_segment, radius).is_empty(): continue
   item.latched = true
   item.cooldown = 0.18
   item.pulse = 0.3
   item.launch_count += 1
   state.linear_velocity = Objects.dash_velocity(state.linear_velocity, item)
   ball._reset_steering("Dash Panel")
   ball.traversal_launched.emit(&"dash_panel", state.linear_velocity)
   traversal_event.emit(&"dash_panel", item.object_id, &"used")

func _observe_gimmicks(state: PhysicsDirectBodyState2D, start: Vector2, motion: Vector2) -> bool:
 var events: Array[Dictionary] = []
 for item: Dictionary in items:
  var contact := {}
  if item.type == "drop_target_bank":
   for target: Dictionary in item.targets:
    if target.down: continue
    var hit := Contact.capsule_hit(start, motion, target.position, Objects.forward(item), float(item.properties.target_size) * 0.5 - 4.0, ball.radius + 4.0)
    if hit.is_empty() or motion.dot(hit.normal) >= -0.001: continue
    hit["item"] = item
    hit["target"] = target
    events.append(hit)
   continue
  if item.type in ["switch_target", "wall_switch"]:
   var outside := Contact.circle_hit(start, Vector2.ZERO, item.position, Objects.switch_radius(item) + ball.radius + 0.5).is_empty()
   if outside: item.latched = false
   elif item.active: item.latched = true
   if item.latched and not item.active: continue
  if item.type == "switch_target":
   if item.active: continue
   contact = Contact.circle_hit(start, motion, item.position, Objects.switch_radius(item) + ball.radius)
  elif item.type == "wall_switch":
   if item.active: continue
   var forward := Objects.forward(item)
   var distance := (start - Vector2(item.position)).dot(forward)
   if distance < ball.radius - 0.5 or motion.dot(forward) >= -0.001: continue
   contact = Contact.capsule_hit(start, motion, item.position, forward, maxf(0.0, Objects.switch_radius(item) - 2.0), ball.radius + 2.0)
   if not contact.is_empty() and Vector2(contact.normal).dot(forward) < 0.5: continue
  elif item.type == "slingshot":
   contact = Contact.capsule_hit(start, motion, item.position, Objects.forward(item), float(item.properties.width) * 0.5 - 4.0, ball.radius + 4.0)
   if not contact.is_empty() and motion.dot(contact.normal) >= -0.001: continue
  elif item.type == "diverter":
   contact = Contact.capsule_hit(start, motion, item.position, Objects.diverter_forward(item, item.state), float(item.properties.length) * 0.5 - 4.0, ball.radius + 4.0)
   if not contact.is_empty() and motion.dot(contact.normal) >= -0.001: continue
  elif item.type in ["one_way_gate", "spring"]:
   var forward := Objects.forward(item)
   var depth := 4.0 if item.type == "one_way_gate" else float(item.properties.width) * 0.5
   var half_segment := float(item.properties.width) * 0.5 - depth
   var radius := ball.radius + depth
   var overlap := Contact.capsule_hit(start, Vector2.ZERO, item.position, forward, half_segment, radius + 0.5)
   if item.type == "spring":
    if overlap.is_empty(): item.latched = false
    if item.latched or item.cooldown > 0.0: continue
   else:
    if item.open: continue
    if overlap.is_empty(): item.passing = false
    var distance: float = (start - Vector2(item.position)).dot(forward)
    # A ball entering from the allowed side stays unblocked until fully clear,
    # even if gravity reverses it while it straddles the flap.
    if not overlap.is_empty() and distance < 0.0: item.passing = true
    if item.passing or distance < 0.0 or motion.dot(forward) >= 0.0: continue
   contact = Contact.capsule_hit(start, motion, item.position, forward, half_segment, radius)
   if item.type == "one_way_gate" and not contact.is_empty() and motion.dot(contact.normal) >= 0.0: continue
  else: continue
  if not contact.is_empty():
   contact["item"] = item
   events.append(contact)
 events.sort_custom(func(a: Dictionary, b: Dictionary):
  if is_equal_approx(a.fraction, b.fraction): return str(a.item.object_id) < str(b.item.object_id)
  return a.fraction < b.fraction)
 for event: Dictionary in events:
  var item: Dictionary = event.item
  if item.type == "drop_target_bank":
   drop_target(item, event.target)
   state.transform = Transform2D(0.0, start + motion * float(event.fraction) + Vector2(event.normal) * 0.05)
   state.linear_velocity = state.linear_velocity.bounce(event.normal) * float(ball.tuning.effective.wall_restitution)
   ball._reset_steering("Drop target contact")
   return true
  if item.type in ["switch_target", "wall_switch"]:
   _activate_switch(item)
  elif item.type == "slingshot":
   var facing := Objects.forward(item)
   var powered: bool = slingshot_active(item, start, motion, event.normal) and item.cooldown <= 0.0
   state.transform = Transform2D(0.0, start + motion * float(event.fraction) + Vector2(event.normal) * 0.05)
   if powered:
    state.linear_velocity = facing * float(item.properties.strength)
    item.cooldown = 0.12
    item.pulse = 0.2
    item.launch_count += 1
    traversal_event.emit(&"spring", item.object_id, &"used")
   else:
    state.linear_velocity = state.linear_velocity.bounce(event.normal) * float(ball.tuning.effective.wall_restitution)
   ball._reset_steering("Slingshot contact")
   return true
  elif item.type in ["one_way_gate", "diverter"]:
   if item.open: continue # An earlier switch contact may complete its bank this step.
   var incoming := state.linear_velocity.dot(event.normal)
   if incoming >= 0.0: continue
   state.transform = Transform2D(0.0, start + motion * float(event.fraction) + Vector2(event.normal) * 0.05)
   state.linear_velocity -= Vector2(event.normal) * incoming * (1.0 + float(ball.tuning.effective.wall_restitution))
   ball._reset_steering("Diverter" if item.type == "diverter" else "One-way gate")
   item.pulse = 0.15
   return true
  elif item.type == "spring":
   item.latched = true
   item.cooldown = 0.12
   item.pulse = 0.2
   item.launch_count += 1
   state.transform = Transform2D(0.0, start + motion * float(event.fraction))
   state.linear_velocity = Objects.forward(item) * float(item.properties.launch_strength)
   state.angular_velocity = 0.0
   ball._reset_steering("Spring launch")
   ball.traversal_launched.emit(&"spring", state.linear_velocity)
   traversal_event.emit(&"spring", item.object_id, &"used")
   return true
 return false

func _capture(item: Dictionary) -> void:
 ramp = item
 progress = 0.0
 age = 0.0
 _saved_layer = ball.collision_layer
 _saved_mask = ball.collision_mask
 ball.collision_layer = 0
 ball.collision_mask = 0
 ball.gravity_scale = 0.0
 ball.on_ramp = true
 ball._reset_steering("Captured by " + str(item.type))
 ball.flipper_launch_pending = false

func _advance_chute(state: PhysicsDirectBodyState2D) -> void:
 var down := -Objects.forward(ramp)
 var width := float(ramp.properties.width)
 var stage := mini(3, 1 + floori(age * 6.0))
 while int(ramp.lit_bars) < stage:
  ramp.lit_bars += 1
  if scoring_active: mechanic_score.emit(&"score_chute", ramp.object_id, 25)
 state.transform = Transform2D(0.0, chute_entry + down * float(stage - 1) * width * 0.3)
 state.linear_velocity = Vector2.ZERO
 state.angular_velocity = 0.0
 if age < 0.5: return
 var exit := chute_entry + down * (width * 0.6 + ball.radius + 1.0)
 if not _exit_clear(exit):
  if age >= 2.0: ball.teleport_to(ball.serve_position, Vector2.ZERO, true)
  return
 state.transform = Transform2D(0.0, exit)
 leave_ramp()
 reentry_time = 0.15
 state.linear_velocity = down * 100.0
 ball._previous_step_velocity = state.linear_velocity

func advance_ramp(state: PhysicsDirectBodyState2D, dt: float) -> void:
 if ramp.is_empty(): return
 age += dt
 if ramp.type == "sonic_loop":
  _advance_loop(state, dt)
  return
 if ramp.type == "score_chute":
  _advance_chute(state)
  return
 if age > 30.0:
  # Last-resort lifecycle reset for an externally obstructed mouth, never a rail exit.
  ball.teleport_to(ball.serve_position, Vector2.ZERO, true)
  return
 var path: Dictionary = ramp.path
 var tangent := RailPath.tangent(path, progress)
 var rise := (RailPath.height(path, progress + 0.5, ramp.properties.height) - RailPath.height(path, progress - 0.5, ramp.properties.height))
 var gravity := float(ProjectSettings.get_setting("physics/2d/default_gravity", 700.0)) * float(ball.tuning.effective.gravity_scale)
 var metric := sqrt(1.0 + rise * rise)
 var acceleration := gravity * (tangent.y - rise) / metric
 # A weak shot can roll back. A stalled/very long ride eventually rolls to entry.
 if age > 12.0: acceleration = -180.0
 speed = (speed + acceleration * dt) * exp(-float(ramp.properties.drag) * dt)
 speed = clampf(speed, -2400.0, 2400.0)
 var previous_progress := progress
 progress += speed * dt / metric
 var at_end: bool = progress >= path.length
 var at_start := progress <= 0.0 and speed < 0.0
 progress = clampf(progress, 0.0, path.length)
 var point := RailPath.sample(path, progress)
 state.transform = Transform2D(0.0, point)
 state.linear_velocity = Vector2.ZERO
 state.angular_velocity = 0.0
 ball.ramp_height = RailPath.height(path, progress, ramp.properties.height)
 tangent = RailPath.tangent(path, progress)
 rise = RailPath.height(path, progress + 0.5, ramp.properties.height) - RailPath.height(path, progress - 0.5, ramp.properties.height)
 ball.track_frame = Basis.looking_at(Vector3(tangent.x, rise, tangent.y).normalized())
 ball.track_speed = speed
 ball.has_track_frame = true
 if scoring_active: rail_traveled.emit(str(ramp.object_id), previous_progress, progress)
 if at_end or at_start:
  var outgoing := RailPath.tangent(path, progress) * speed
  if not _exit_clear(point):
   # A moving flipper may temporarily cover the mouth; reverse along the rail.
   speed = -maxf(80.0, absf(speed)) if at_end else maxf(80.0, absf(speed))
   return
  leave_ramp(at_end)
  reentry_time = 0.3
  state.linear_velocity = outgoing
  ball._previous_step_velocity = outgoing

func _advance_loop(state: PhysicsDirectBodyState2D, dt: float) -> void:
 var item := ramp
 var size_value := float(item.properties.scale)
 var length := LoopPath.LENGTH * size_value
 # Scale travel and rollback together. The captured speed still owns the exit.
 var ride_speed := signf(speed) * length / LoopPath.RIDE_SECONDS * float(ball.tuning.effective.loop_speed_multiplier)
 progress = clampf(progress + ride_speed * dt, 0.0, length)
 var sample := LoopPath.sample(item, progress)
 var point := Vector2(sample.x, sample.z) + loop_entry_offset * (1.0 - smoothstep(0.0, LoopPath.LEAD * size_value, progress))
 state.transform = Transform2D(0.0, point)
 state.linear_velocity = Vector2.ZERO
 state.angular_velocity = 0.0
 ball.ramp_height = sample.y
 ball.track_frame = LoopPath.local_frame(progress / size_value, item.properties.direction == "clockwise").rotated(Vector3.UP, -deg_to_rad(float(item.rotation_degrees)))
 ball.track_speed = ride_speed
 ball.has_track_frame = true
 var completed := progress >= length
 if not completed and (speed >= 0.0 or progress > 0.0): return
 var direction := Objects.forward(item) * signf(speed)
 if not Contact.release_clear(ball, _saved_mask, point, direction):
  if completed: speed = -absf(speed)
  else: ball.teleport_to(ball.serve_position, Vector2.ZERO, true)
  return
 var outgoing := direction * absf(speed)
 leave_ramp()
 state.linear_velocity = outgoing
 ball._previous_step_velocity = outgoing
 reentry_time = 0.2
 if completed and scoring_active and (not scoring_allowed.is_valid() or scoring_allowed.call()):
  var award := int(item.properties.ring_reward)
  if not item.rings_paid and award > 0:
   item.rings_paid = true
   mechanic_rings.emit(&"loop", item.object_id, award)
  if item.properties.completion_score > 0:
   mechanic_score.emit(&"loop", item.object_id, int(item.properties.completion_score))

func _exit_clear(point: Vector2) -> bool:
 var shape := CircleShape2D.new()
 shape.radius = ball.radius + 0.1
 var query := PhysicsShapeQueryParameters2D.new()
 query.shape = shape
 query.transform = Transform2D(0.0, point)
 query.collision_mask = _saved_mask
 query.exclude = [ball.get_rid()]
 return ball.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

static func slingshot_active(item: Dictionary, start: Vector2, motion: Vector2, normal: Vector2) -> bool:
 var facing := Objects.forward(item)
 return (start - Vector2(item.position)).dot(facing) > 0.0 and motion.dot(facing) < -0.001 and normal.dot(facing) > 0.99

func drop_target(item: Dictionary, target: Dictionary) -> void:
 if target.down or not scoring_active: return
 target.down = true
 drop_target_event.emit(str(item.object_id), str(target.object_id), &"hit", item.targets.size())
 mechanic_score.emit(&"switch", target.object_id, 25)
 for other: Dictionary in item.targets:
  if not other.down: return
 item.complete = true
 item.reset_remaining = float(item.properties.reset_delay)
 drop_target_event.emit(str(item.object_id), "", &"completed", item.targets.size())
 complete_feature(&"switch_bank", item.object_id, int(item.properties.completion_bonus))

func tick_drop_bank(item: Dictionary, dt: float) -> void:
 for target: Dictionary in item.targets:
  target.retraction = move_toward(float(target.retraction), 1.0 if target.down else 0.0, dt * 8.0)
 if not scoring_active or not item.complete or float(item.properties.reset_delay) <= 0.0: return
 item.reset_remaining = maxf(0.0, float(item.reset_remaining) - dt)
 if item.reset_remaining > 0.0: return
 # Never restore collision around an overlapping ball.
 if is_instance_valid(ball) and not ball.on_ramp:
  for target: Dictionary in item.targets:
   if not Contact.capsule_hit(ball.position, Vector2.ZERO, target.position, Objects.forward(item), float(item.properties.target_size) * 0.5 - 4.0, ball.radius + 6.0).is_empty(): return
 item.complete = false
 for target: Dictionary in item.targets: target.down = false
 drop_target_event.emit(str(item.object_id), "", &"reset", item.targets.size())
