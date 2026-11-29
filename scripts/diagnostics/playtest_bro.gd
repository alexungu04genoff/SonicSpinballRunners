extends RefCounted
## A feedback player. All actions go through the same input adapter as a human.
const Tube = preload("res://scripts/authored_act/launch_tube.gd")
const Objects = preload("res://scripts/act_editor/gameplay_objects.gd")
const AIM_INTERVAL := 0.14
var attempt := 0
var aim := Vector2.INF
var aim_clock := 0.0
var hold_left := 0.0
var hold_right := 0.0
var special_clock := 0.0
var dock_ticks := 0
var launches := 0
var retries := 0
var intention := "Waiting for the serve"
var _next_charge := 0.0
var _last_anchor := Vector2.INF
var _idle_time := 0.0
var _last_score := -1
var _dry_time := 0.0
var _goal_time := 0.0
var _planned_axis := 0.0
var _shots := RandomNumberGenerator.new()
var _strike_bias := 0.0
var _lead_bias := 0.0
var _catch_fraction := 0.0

func start_attempt(index: int, run_seed: int) -> void:
 attempt = index
 # The first three tries cover the usual shots. Longer searches sample other timings.
 if index >= 3:
  _shots.seed = hash([run_seed, index])
  _strike_bias = _shots.randf_range(-0.18, 0.18)
  _lead_bias = _shots.randf_range(-0.15, 0.35)
  _catch_fraction = _shots.randf_range(0.55, 0.96)

func play(game: Node, delta: float) -> void:
 var controls: PlaygroundInput = game.controls
 var ball: PlaygroundBall = game.ball
 controls.virtual_enabled = true
 controls.virtual_left = false
 controls.virtual_right = false
 controls.virtual_launch = false
 controls.virtual_steering = 0.0
 if controls.input_blocked or is_instance_valid(game.transfer):
  _reset_approach()
  return
 if is_instance_valid(ball.launch_tube) and ball.launch_tube.contained:
  _plunge(ball.launch_tube, controls)
  return
 dock_ticks = 0
 if ball.serve_pending:
  intention = "Serving"
  if not ball.release_pending: controls.launch_requested.emit()
  return
 if ball.on_ramp or ball.in_loop:
  intention = "Riding the track"
  _reset_approach()
  return
 if ball.position.distance_to(_last_anchor) > ball.radius * 1.5 or game.act_score != _last_score:
  _last_anchor = ball.position
  _idle_time = 0.0
 _idle_time += delta
 _dry_time = 0.0 if game.act_score != _last_score else _dry_time + delta
 _last_score = game.act_score
 if game.exit_unlocked: _goal_time += delta
 if _idle_time > 6.0:
  retries += 1
  _reset_approach()
  controls.reset_requested.emit()
  return
 # Explore other lines when a lit Goal remains out of reach, or on a later trial.
 var explore := _goal_time > 8.0 or attempt >= 2
 aim_clock -= delta
 if aim_clock <= 0.0:
  aim_clock = AIM_INTERVAL
  aim = _choose_aim(game, explore)
  if explore: _planned_axis = _forecast_steering(game)
 # First try allows natural bank shots. Subsequent serves vary timing and aim.
 var variation: int = (attempt + game.ball_number - 1 + int(_goal_time / 9.0)) % 3
 if explore:
  controls.virtual_steering = _planned_axis
 elif variation != 0 or game.exit_unlocked or _dry_time > 5.0:
  var error_x := aim.x - (ball.position.x + 0.32 * ball.linear_velocity.x)
  if absf(error_x) > ball.radius:
   controls.virtual_steering = clampf(error_x / (ball.radius * 4.0), -1.0, 1.0)
 hold_left = maxf(0.0, hold_left - delta)
 hold_right = maxf(0.0, hold_right - delta)
 for pad: PlaygroundFlipper in game.active.runtime.flippers:
  if not pad.enabled or pad.held: continue
  var near := Geometry2D.get_closest_point_to_segment(ball.position, pad.global_position, pad.tip())
  var offset := ball.position - near
  var fraction := near.distance_to(pad.global_position) / pad.length
  var face := pad.strike_direction(fraction)
  var strike_fraction: float = [0.38, 0.25, 0.50][variation] + _strike_bias
  if fraction < strike_fraction and _idle_time < 0.45: continue
  if offset.dot(face) < -ball.radius * 0.25 or ball.linear_velocity.dot(face) > ball.radius: continue
  var lead: float = ([0.43, 0.7, 0.2][variation] + _lead_bias) * ball.radius
  if offset.length() > ball.radius + pad.radius + lead: continue
  if pad.side > 0.0: hold_left = 0.055
  else: hold_right = 0.055
 controls.virtual_left = hold_left > 0.0
 controls.virtual_right = hold_right > 0.0
 special_clock -= delta
 if special_clock <= 0.0 and game.specials.ready_to_use():
  special_clock = 0.6
  var use_special: bool = not game.exit_unlocked
  if explore and game.exit_unlocked:
   var goal: Vector2 = game.active.runtime.goal_ring.center
   if is_instance_valid(game.specials.target):
    use_special = game.specials.target.global_position.distance_to(goal) + ball.radius < ball.position.distance_to(goal)
   elif game.specials.action.kind == TypeAction.Kind.FLY:
    use_special = ball.linear_velocity.y > 0.0 and goal.y < ball.position.y
  if use_special: controls.special_requested.emit()

func _reset_approach() -> void:
 _last_anchor = Vector2.INF
 _idle_time = 0.0
 aim_clock = 0.0
 hold_left = 0.0
 hold_right = 0.0

func _plunge(tube: Node, controls: PlaygroundInput) -> void:
 _reset_approach()
 if tube.phase == Tube.Phase.DOCKED:
  # Release once on docking, including a weak shot or a return on the same Ball.
  if tube.require_release:
   dock_ticks = 0
   return
  dock_ticks += 1
  if dock_ticks == 1:
   var spec: Dictionary = tube.properties
   var threshold := sqrt(2.0 * float(spec.resistance) * float(tube.path.length))
   var minimum := clampf(inverse_lerp(spec.min_speed, spec.max_speed, threshold), 0.0, 1.0)
   var strength: float = [0.82, 1.0, 0.4][(attempt + launches) % 3]
   if attempt >= 3: strength = _shots.randf_range(0.1, 1.0)
   _next_charge = lerpf(minimum, 1.0, strength)
  controls.virtual_launch = true
  intention = "Charging the plunger"
 elif tube.phase == Tube.Phase.CHARGING:
  controls.virtual_launch = tube.charge < _next_charge
  if not controls.virtual_launch:
   launches += 1
   dock_ticks = 0
 else:
  intention = "Following the launch lane"

func _choose_aim(game: Node, explore: bool) -> Vector2:
 var ball: PlaygroundBall = game.ball
 var pos := ball.position
 var velocity := ball.linear_velocity
 var cell: float = game.active.document.cell_size
 var goal: Vector2 = game.active.runtime.goal_ring.center
 var target := goal
 var best := INF
 var gravity := maxf(1.0, float(ProjectSettings.get_setting("physics/2d/default_gravity")) * float(game.tuning.effective.gravity_scale))
 var rise := pow(minf(0.0, velocity.y), 2.0) / (2.0 * gravity)
 if explore and game.exit_unlocked and pos.distance_to(goal) < cell * 2.0 and pos.y - goal.y < rise + cell:
  intention = "Finishing the Goal shot"
  return goal
 # On a falling approach, feed a hittable section of the best available paddle.
 if velocity.y >= 0.0:
  for pad: PlaygroundFlipper in game.active.runtime.flippers:
   if not pad.enabled: continue
   var reach := 0.9 if explore and goal.y < pad.global_position.y - 2.0 * cell else 0.75
   if _catch_fraction > 0.0: reach = _catch_fraction
   var catch_point := pad.global_position + Vector2.from_angle(pad.rest_angle()) * pad.length * reach
   var depth := catch_point.y - pos.y
   if depth < -ball.radius or depth > cell * 2.2: continue
   var arrival := (sqrt(velocity.y * velocity.y + 2.0 * gravity * maxf(0.0, depth)) - velocity.y) / gravity
   var cost := absf(pos.x + velocity.x * arrival - catch_point.x) + 0.3 * absf(depth)
   if cost < best:
    best = cost
    target = catch_point
  if best < cell * 3.5:
   intention = "Lining up a flipper return"
   return target
 best = INF
 if game.exit_unlocked and (pos.y - goal.y <= rise + 2.0 * cell or (explore and int(_goal_time / 7.0) % 3 == 2)):
  intention = "Aiming at the Goal Ring"
  return goal
 var predicted := pos + velocity * 0.22
 intention = "Looking for a scoring shot"
 for item: Dictionary in game.active.runtime.objects:
  var point: Vector2 = item.position
  var weight := 1.0
  var route_cost := 0.0
  match item.type:
   "spring", "dash_panel", "elevated_rail", "sonic_loop", "teleporter":
    weight = 0.55 if game.exit_unlocked else 1.15
    if explore and game.exit_unlocked:
     var exit_point := point + Objects.forward(item) * cell * 2.0
     if item.type == "elevated_rail":
      var rail_points: PackedVector2Array = item.mechanic.path.points
      exit_point = rail_points[-1]
      point = rail_points[0]
     elif item.type == "teleporter":
      exit_point = Objects.teleporter_exit(item)
     route_cost = exit_point.distance_to(goal) * 0.45
   "buzz_bomber":
    if not item.mechanic.alive: continue
    point = item.mechanic.position
    weight = 0.76
   "round_bumper", "triangle_bumper", "moving_bumper", "spinner", "score_chute", "lane_barrier":
    weight = 0.88
   "wall_switch", "switch_target":
    if item.mechanic.active: continue
    if explore:
     for bank: Dictionary in game.active.runtime.mechanics.banks:
      if not bank.get("complete", false) and item.mechanic.object_id in bank.members:
       weight = 0.5
       break
   "drop_target_bank":
    if item.mechanic.complete: continue
   _: continue
  if game.exit_unlocked and weight > 0.55: continue
  var cost := predicted.distance_to(point) * weight + route_cost
  if point.y < pos.y - rise - cell: cost += cell * 2.0
  if cost < best:
   best = cost
   target = point
   intention = "Aiming for " + item.type.replace("_", " ")
 if game.exit_unlocked: return target
 for ring: Dictionary in game.ring_field.rings:
  if not ring.active or ring.get("rail_id", "") != "": continue
  var distance := predicted.distance_to(ring.position) * 1.45
  if distance < best:
   best = distance
   target = ring.position
   intention = "Following a ring trail"
 return target

func _forecast_steering(game: Node) -> float:
 # Sweep the live ball shape from hypothetical poses. These queries only read the world.
 var query := PhysicsTestMotionParameters2D.new()
 var hit := PhysicsTestMotionResult2D.new()
 var best := INF
 var choice := 0.0
 for axis: float in [0.0, -1.0, 1.0]:
  var cost := _flight_cost(game, axis, query, hit)
  if cost < best:
   best = cost
   choice = axis
 return choice

func _flight_cost(game: Node, axis: float, query: PhysicsTestMotionParameters2D, hit: PhysicsTestMotionResult2D) -> float:
 const STEP := 0.09
 var ball: PlaygroundBall = game.ball
 var stats: Dictionary = game.tuning.effective
 var point := ball.global_position
 var speed := ball.linear_velocity
 var steering := ball.steering_contribution
 var gravity := float(ProjectSettings.get_setting("physics/2d/default_gravity")) * ball.gravity_scale
 var gutter: float = game.active.document.red_gutter_bounds().end.y + game.active.plan.offset.y
 var closest := INF
 for step in 8:
  var next_steering := PlaygroundBall.steering_step(steering, axis, stats, STEP, speed.x)
  speed += Vector2(next_steering - steering, gravity * STEP)
  steering = next_steering
  query.from = Transform2D(0.0, point)
  query.motion = speed * STEP
  var next := point + query.motion
  if PhysicsServer2D.body_test_motion(ball.get_rid(), query, hit):
   var normal := hit.get_collision_normal()
   next = point + hit.get_travel() + normal * 0.2
   if speed.dot(normal) < 0.0:
    speed -= normal * speed.dot(normal) * (1.0 + float(stats.wall_restitution))
   steering = 0.0
  closest = minf(closest, Geometry2D.get_closest_point_to_segment(aim, point, next).distance_to(aim))
  point = next
  if point.y >= gutter: return closest + ball.radius * 12.0
 return closest + 0.3 * point.distance_to(aim)
