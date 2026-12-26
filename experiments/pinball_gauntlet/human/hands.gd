extends "res://experiments/pinball_gauntlet/policies.gd"
## Perception, commitment and execution are separate. No scene references in pending commands.
const HZ := 120
var settings: Dictionary
var variant: String
var clock := 0
var eye := {}
var next_look := 0
var next_choice := 0
var next_steer := 0
var next_special := 0
var next_flip := 0
var left_end := 0
var right_end := 0
var launch_end := 0
var axis := 0.0
var scheduled_axis := 0.0
var steering_due := 0
var queue := []
var stats := {}
var flips := RandomNumberGenerator.new()
var aiming := RandomNumberGenerator.new()
var actions := RandomNumberGenerator.new()
var plunger := RandomNumberGenerator.new()

func configure(job: Dictionary) -> void:
 start_attempt(3, int(job.seed))
 settings = job.params
 variant = job.variant
 var streams := [flips, aiming, actions, plunger]
 for i in streams.size(): streams[i].seed = hash(["hands-v1", int(job.seed), i])

static func counters() -> Dictionary:
 return {"observations":0,"decisions":0,"flips":0,"misses":0,"panic":0,"early_release":0,
  "long_hold":0,"steers":0,"over":0,"forgot":0,"plans":[],"delivered":0,"reversals":0,
  "delay_sum":0,"jitter_sum":0,"anticipated":0,"special_plans":0,"cancelled":0,"dropped_logs":0}

func start_act(report: Dictionary) -> void:
 stats = report
 clock = 0
 launch_end = 0
 next_special = 0
 clear_inputs()

func clear_inputs() -> void:
 stats.cancelled += queue.size()
 queue.clear()
 eye = {}
 next_look = clock
 next_choice = clock
 next_steer = clock
 next_flip = clock
 left_end = clock
 right_end = clock
 axis = 0.0
 scheduled_axis = 0.0
 steering_due = clock - 1
 _reset_approach()

func reaction(rng: RandomNumberGenerator) -> int:
 return ceili(rng.randf_range(settings.low, settings.high) * HZ / 1000.0)

func variation(rng: RandomNumberGenerator) -> int:
 return roundi(rng.randf_range(-settings.jitter, settings.jitter) * HZ / 1000.0)

func plan(kind: String, seen: int, due: int, delay: int) -> Dictionary:
 var cmd := {"kind":kind,"seen":seen,"decided":clock,"due":due,"delivered":null,"delay":delay,
  "jitter":0,"predicted":null,"side":"","error":"","hold":0,"shot":null}
 if stats.plans.size() < 1400: stats.plans.append(cmd)
 else: stats.dropped_logs += 1
 return cmd

func play(game: Node, delta: float) -> void:
 step(game, delta)
 clock += 1

func step(game: Node, delta: float) -> void:
 var c: PlaygroundInput = game.controls
 var ball: PlaygroundBall = game.ball
 var isolated := variant in ["delay","timing","fixed"]
 if isolated:
  # Leave Bro's non-flipper commands intact in the timing ablations.
  super.play(game, delta)
 else:
  c.virtual_steering = 0.0
  c.virtual_launch = false
 c.virtual_left = false
 c.virtual_right = false
 if c.input_blocked or is_instance_valid(game.transfer) or is_instance_valid(ball.launch_tube) or ball.serve_pending:
  clear_inputs()
  if not isolated and not c.input_blocked and not is_instance_valid(game.transfer):
   if is_instance_valid(ball.launch_tube): plunge_by_time(ball.launch_tube,c)
   elif not ball.release_pending: c.launch_requested.emit()
  return
 if clock >= next_look:
  next_look = clock + int(settings.visual)
  look(game, isolated)
 if clock >= next_choice and not eye.is_empty():
  next_choice = clock + int(settings.decision)
  stats.decisions += 1
  if not eye.track:
   if clock >= next_flip and not eye.pad.is_empty(): decide_flip(eye, isolated)
   if not isolated:
    if eye.reset:
     var wait := reaction(actions)
     queue.append(plan("retry",eye.tick,clock+wait,wait))
     _idle_time = 0.0
     eye.reset = false
    if eye.steer and clock >= next_steer and variant != "no_steer": decide_steering(eye)
    if eye.special and clock >= next_special: decide_special(eye)
 deliver(c, isolated)

func plunge_by_time(tube: Node, c: PlaygroundInput) -> void:
 if tube.phase == Tube.Phase.DOCKED:
  # Bro chooses an intended strength once. Commit to a duration before charging.
  _plunge(tube,c)
  if not c.virtual_launch: return
  var jitter := roundi(variation(plunger) * float(settings.launch))
  var hold := maxi(1, ceili(_next_charge * float(tube.properties.charge_seconds) * HZ) + jitter)
  launch_end = clock + hold
  var cmd := plan("launch",clock,launch_end,0)
  cmd.jitter = jitter
  cmd.hold = hold
  cmd.intent = _next_charge
 elif tube.phase == Tube.Phase.CHARGING:
  c.virtual_launch = clock < launch_end
  if not c.virtual_launch:
   launches += 1
   dock_ticks = 0
   if not stats.plans.is_empty() and stats.plans.back().kind == "launch" and stats.plans.back().due == clock:
    stats.plans.back().delivered = clock

func look(game: Node, isolated: bool) -> void:
 stats.observations += 1
 var b: PlaygroundBall = game.ball
 eye = {"tick":clock,"track":b.on_ramp or b.in_loop,"pad":{},"steer":false,"reset":false,"special":false}
 if eye.track: return
 if not isolated:
  var dt := float(settings.visual) / HZ
  if b.position.distance_to(_last_anchor) > b.radius * 1.5 or game.act_score != _last_score:
   _last_anchor = b.position
   _idle_time = 0.0
  _idle_time += dt
  _dry_time = 0.0 if game.act_score != _last_score else _dry_time + dt
  _last_score = game.act_score
  if game.exit_unlocked: _goal_time += dt
  eye.reset = _idle_time > 6.0
  if clock >= next_steer and variant != "no_steer":
   aim = _choose_aim(game,true)
   eye.axis = _forecast_steering(game)
   eye.steer = true
  if clock >= next_special and game.specials.ready_to_use():
   var goal: Vector2 = game.active.runtime.goal_ring.center
   eye.special = not game.exit_unlocked
   if game.exit_unlocked:
    if is_instance_valid(game.specials.target):
     eye.special = game.specials.target.global_position.distance_to(goal) + b.radius < b.position.distance_to(goal)
    elif game.specials.action.kind == TypeAction.Kind.FLY:
     eye.special = b.linear_velocity.y > 0.0 and goal.y < b.position.y
   if style == "guard" and b.linear_velocity.y <= 0.0: eye.special = false
   if style == "rush" and not game.exit_unlocked: eye.special = false
 if clock >= next_flip:
  eye.pad = approach(game)

func approach(game: Node) -> Dictionary:
 # Estimate the first crossing of a visible paddle face. Ballistic extrapolation
 # ignores walls, future input and fields. A rebound cannot edit a pending press.
 var b: PlaygroundBall = game.ball
 var v := b.linear_velocity
 var g := float(ProjectSettings.get_setting("physics/2d/default_gravity")) * b.gravity_scale
 var limit := float(game.tuning.effective.max_downward_speed)
 var horizon := 0 if variant == "delay" else ceili(float(settings.high) * HZ / 1000.0) + int(settings.decision) + 7
 if variant == "fixed": horizon = 50
 var best := {}
 for pad: PlaygroundFlipper in game.active.runtime.flippers:
  if not pad.enabled or pad.held: continue
  var start := b.global_position - pad.global_position
  if start.y > pad.length + b.radius: continue
  var along := Vector2.from_angle(pad.rotation)
  var normal := pad.strike_direction(0.5)
  var reach := b.radius + pad.radius + b.radius * clampf(0.42 + _lead_bias,0.12,0.85)
  var cap_time := maxf(0.0,(limit - v.y) / maxf(g,0.01))
  for k in range(0,horizon + 1,2):
   if not best.is_empty() and k >= best.eta: break
   var t := float(k) / HZ
   var fall := minf(t, cap_time)
   var point := start + Vector2(v.x * t, v.y * fall + 0.5 * g * fall * fall + limit * (t - fall))
   var depth := point.dot(normal)
   if depth < -b.radius * 0.25: break
   if depth > reach: continue
   if Vector2(v.x,minf(limit,v.y + g * t)).dot(normal) > b.radius: continue
   var fraction := point.dot(along) / pad.length
   if fraction < clampf(0.32 + _strike_bias,0.1,0.6) or fraction > 1.15: continue
   if point.distance_to(along * minf(fraction,1.0) * pad.length) > reach: continue
   best = {"eta":k,"side":"left" if pad.side > 0 else "right"}
   break
 return best

func decide_flip(view: Dictionary, isolated: bool) -> void:
 var latency := reaction(flips)
 var jitter := variation(flips)
 var target: int = view.tick + view.pad.eta
 var due := maxi(clock + latency, target + jitter)
 if variant == "delay": due = clock + latency + maxi(0,jitter)
 var cmd := plan("flip",view.tick,due,latency)
 cmd.jitter = jitter
 cmd.predicted = target
 cmd.side = view.pad.side
 cmd.hold = 7
 stats.flips += 1
 if view.pad.eta > 0: stats.anticipated += 1
 stats.jitter_sum += absi(jitter)
 stats.delay_sum += latency
 if not isolated and flips.randf() * 100.0 < settings.error:
  cmd.error = ["miss","miss","panic","early_release","long_hold"][flips.randi_range(0,4)]
  match cmd.error:
   "miss": stats.misses += 1
   "panic": stats.panic += 1
   "early_release":
    stats.early_release += 1
    cmd.hold = 3
   "long_hold":
    stats.long_hold += 1
    cmd.hold = 19
 next_flip = due + int(cmd.hold) + 3
 if cmd.error != "miss": queue.append(cmd)

func decide_steering(view: Dictionary) -> void:
 next_steer = clock + maxi(12,int(settings.decision))
 if view.axis == scheduled_axis: return
 var latency := reaction(aiming)
 var reverse: bool = view.axis * scheduled_axis < 0
 if reverse:
  latency += int(settings.counter)
  stats.reversals += 1
 var due := maxi(clock + latency,steering_due + 1)
 var cmd := plan("steer",view.tick,due,latency)
 cmd.intended = view.axis
 var noise := float(settings.steering)
 cmd.axis = clampf(float(view.axis) * (1.0 - aiming.randf_range(0,noise)), -1.0,1.0)
 if reverse and aiming.randf() * 100.0 < settings.error:
  cmd.axis = view.axis
  cmd.error = "over"
  stats.over += 1
  # Persist in the new direction for a minimum of 150 ms.
  steering_due = due + 17
 else: steering_due = due
 scheduled_axis = view.axis
 stats.steers += 1
 queue.append(cmd)

func decide_special(view: Dictionary) -> void:
 var wait := reaction(actions)
 var cmd := plan("special",view.tick,clock+wait,wait)
 stats.special_plans += 1
 next_special = clock + 72
 if actions.randf() * 100.0 < settings.forget:
  cmd.error = "forgot"
  stats.forgot += 1
  next_special += 120
 else: queue.append(cmd)

func deliver(c: PlaygroundInput, isolated: bool) -> void:
 for i in range(queue.size()-1,-1,-1):
  var cmd: Dictionary = queue[i]
  if cmd.due > clock: continue
  cmd.delivered = clock
  queue.remove_at(i)
  match cmd.kind:
   "flip":
    stats.delivered += 1
    if cmd.side == "left" or cmd.error == "panic": left_end = clock + int(cmd.hold)
    if cmd.side == "right" or cmd.error == "panic": right_end = clock + int(cmd.hold)
   "special": c.special_requested.emit()
   "retry":
    retries += 1
    c.reset_requested.emit()
   "steer": axis = cmd.axis
 if not isolated: c.virtual_steering = axis
 c.virtual_left = clock < left_end
 c.virtual_right = clock < right_end
