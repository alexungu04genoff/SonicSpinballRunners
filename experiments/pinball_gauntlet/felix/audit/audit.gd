extends "res://experiments/pinball_gauntlet/felix/play.gd"
## Read-only observers. Keep the controller, physics assembly and game lifecycle unchanged.
const Tube = preload("res://scripts/authored_act/launch_tube.gd")
const MAX_SHOTS := 500
const MAX_LAUNCHES := 150
const MAX_FORECASTS := 2000
const STEP := 0.09 # First sweep in Playtest Bro._flight_cost.
var audit := {"launches":[], "shots":[], "forecasts":[], "changed_controls":0, "discarded":0}
var launch := {}
var angles := {}
var prior := Vector2.ZERO
var shot := {}
var prediction := {}
var events := {}
var serial := 0
var position_10 := Vector2.ZERO

func vec(v: Vector2) -> Array:
 return [v.x,v.y]

func begin() -> void:
 super.begin()
 angles.clear()
 launch = {}
 shot = {}
 prediction = {}
 if obs.slot == 1:
  game.ball.physical_impact.connect(func(_body,_normal,_speed): events["impact"] = true)
  game.specials.special_activated.connect(func(_id): events["special"] = true)
  game.ball.traversal_launched.connect(func(_source,_v): events["traversal"] = true)
 for tube: Node in game.active.runtime.launch_tubes:
  tube.exited.connect(on_exit.bind(tube))
 for pad: PlaygroundFlipper in game.active.runtime.flippers:
  pad.shot_fired.connect(on_shot.bind(pad))

func on_exit(point: Vector2, velocity: Vector2, tube: Node) -> void:
 if launch.is_empty(): return
 var expected: Vector2 = tube.global_transform.basis_xform(Tube.Path.tangent(tube.path,tube.path.length)).normalized()
 launch.merge({"exit_position":vec(point), "expected":vec(expected), "exit_velocity":vec(velocity),
  "exit_speed":velocity.length(), "angle":rad_to_deg(velocity.angle()),
  "error_deg":rad_to_deg(expected.angle_to(velocity)) if not velocity.is_zero_approx() else null})
 launch.status = "exit"
 launch.exit_tick = ticks

func on_shot(contact: Vector2, impulse: Vector2, fraction: float, pad: PlaygroundFlipper) -> void:
 events["flipper"] = true
 if audit.shots.size() >= MAX_SHOTS: return
 # This callback is synchronous inside PlaygroundBall._apply_flipper_strike,
 # after the top-up and before fields, upward limiting and Special guidance.
 var body := PhysicsServer2D.body_get_direct_state(game.ball.get_rid())
 var assisted := body.linear_velocity
 var omega: float = (pad.rotation - angles.get(pad, pad.rotation)) * HZ
 shot = {"slot":obs.slot, "tick":ticks, "side":"left" if pad.side > 0 else "right",
  "prior":vec(prior), "incoming":vec(assisted - impulse / game.ball.mass), "mass":game.ball.mass,
  "fraction":fraction, "angle":rad_to_deg(pad.rotation), "omega":rad_to_deg(omega),
  "contact":vec(contact), "pivot":vec(pad.global_position), "impulse":vec(impulse),
  "tier":game.scorecraft.multiplier, "radius":game.ball.radius,
  "upward_setting":game.tuning.effective.flipper_upward_speed_limit,
  "upward_limit":float(game.tuning.effective.flipper_upward_speed_limit) * sqrt(game.ball.radius / PlaygroundBall.RADIUS),
  "assisted":vec(assisted), "result":null}
 audit.shots.append(shot)

func delivered() -> void:
 if not shot.is_empty():
  shot.result = vec(game.ball.linear_velocity)
  shot = {}
 if not launch.is_empty() and launch.status == "exit":
  launch["next_velocity"] = vec(game.ball.linear_velocity)
  launch = {}

func observe() -> void:
 delivered()
 var ball: PlaygroundBall = game.ball
 prior = ball.linear_velocity
 for pad: PlaygroundFlipper in game.active.runtime.flippers: angles[pad] = pad.rotation
 var tube: Node = ball.launch_tube
 if is_instance_valid(tube) and not launch.is_empty():
  if tube.phase == Tube.Phase.OUTBOUND and not launch.has("release_speed"):
   launch.charge = tube.charge
   launch.release_speed = tube.speed
   launch.release_tick = ticks
  # Capture the cause on entry. Even a blocked exit travels back below path.length.
  if tube.phase == Tube.Phase.RETURNING and not launch.rollback:
   launch.status = "weak" if tube.distance < tube.path.length else "blocked"
   launch.rollback = true
   launch["rollback_tick"] = ticks
   launch["turn_distance"] = tube.distance
  if tube.phase == Tube.Phase.DOCKED and launch.rollback:
   launch["redocked"] = ticks
   launch = {}
 compare_prediction(ball)
 var count: int = player.launches
 var old_clock: float = player.aim_clock
 super.observe()
 if player.launches > count and audit.launches.size() < MAX_LAUNCHES:
  launch = {"slot":obs.slot, "tick":ticks-1, "intent":player._next_charge,
   "controller_charge":tube.charge, "charge":null, "status":"pending", "rollback":false}
  audit.launches.append(launch)
 # Take a snapshot only when Bro just ran the forecast. Re-evaluate the
 # selected first query against the same read-only world before physics runs.
 if player.aim_clock > old_clock and not is_instance_valid(tube) and not ball.freeze and not ball.serve_pending and prediction.is_empty() and audit.forecasts.size() < MAX_FORECASTS:
  start_prediction(ball)

func start_prediction(ball: PlaygroundBall) -> void:
 var axis: float = game.controls.virtual_steering
 var v := ball.linear_velocity
 var steering := ball.steering_contribution
 var next := PlaygroundBall.steering_step(steering,axis,game.tuning.effective,STEP,v.x)
 var gravity := float(ProjectSettings.get_setting("physics/2d/default_gravity")) * ball.gravity_scale
 var query := PhysicsTestMotionParameters2D.new()
 var hit := PhysicsTestMotionResult2D.new()
 query.from = Transform2D(0.0, ball.global_position)
 query.motion = (v + Vector2(next - steering, gravity * STEP)) * STEP
 var collision := PhysicsServer2D.body_test_motion(ball.get_rid(),query,hit)
 var move := hit.get_travel() + hit.get_collision_normal() * 0.2 if collision else query.motion
 prediction = {"slot":obs.slot,"tick":ticks-1,"axis":axis,"collision":collision,"predicted":vec(ball.global_position + move)}
 serial = ball.transfer_serial
 events.clear()

func compare_prediction(ball: PlaygroundBall) -> void:
 if prediction.is_empty(): return
 var age: int = ticks - prediction.tick
 # The input router has consumed the preceding virtual request.
 if not is_equal_approx(game.controls.steering, prediction.axis):
  audit.changed_controls += 1
  prediction = {}
  return
 if ball.on_ramp: events["ramp"] = true
 if ball.in_loop: events["loop"] = true
 if ball.transfer_serial != serial: events["transfer"] = true
 if game.specials.homing_remaining > 0 or game.specials.smash_remaining > 0 or game.specials.flight_remaining > 0:
  events["special"] = true
 if age == 10: position_10 = ball.global_position
 if age != 11: return
 # 90 ms lies 80% of the way from tick 10 to tick 11.
 var actual := position_10.lerp(ball.global_position,STEP * HZ - 10.0)
 var p: Array = prediction.predicted
 prediction.merge({"actual":vec(actual),"error":actual.distance_to(Vector2(p[0],p[1])),
  "mechanic":not events.is_empty(), "events":events.keys()})
 audit.forecasts.append(prediction)
 prediction = {}

func record(result: Dictionary) -> bool:
 delivered()
 if not prediction.is_empty(): audit.discarded += 1
 row["audit"] = audit
 return super.record(result)
