extends RefCounted
## Read-only Act observer. Nothing here is an input to the controller.
const Buddies = preload("res://scripts/prototype/buddies.gd")
var bins := []
var losses := []
var safety := {}
var rescues := {}
var stock := {}
var paddles := []
var combo := 1
var last_tier := 1
var ball_number := 0
var balls_left := 0
var retries := 0
var at_risk := 0
var start_y := 0.0
var connected := false
var outside := 0

func begin(game: Node, obs: Dictionary) -> void:
 for i in 4:
  bins.append({"ticks":0, "steered":0, "speed_sum":0.0, "points":0, "shots":0,
   "drains":0, "retries":0, "drops":0, "cashouts":0, "opps":0, "hits":0,
   "escaped":0, "lost":0, "open":0})
 obs.exposure = bins
 obs.losses = losses
 obs.safety = safety
 ball_number = game.ball_number
 balls_left = game.balls_remaining
 combo = game.scorecraft.multiplier
 last_tier = combo
 rescues = game.buddies.rescues_used.duplicate()
 for id: String in game.buddies.levels:
  for effect: Dictionary in Buddies.CATALOG[id].effects:
   if effect.id == "rescue":
    var limit := int(effect.values[int(game.buddies.levels[id]) - 1])
    stock[id] = limit - int(game.buddies.rescues_used.get(id, 0))
   elif id == "jade_wisp":
    stock[id] = int(not game.buddies.run_counters.has(id))
  if stock.has(id): safety[id] = {"ready":stock[id] > 0, "opps":0, "used":0}
 game.scorecraft.score_awarded.connect(_award)
 game.scorecraft.combo_changed.connect(_change)
 game.scorecraft.combo_ended.connect(_end)
 for pad: PlaygroundFlipper in game.active.runtime.flippers:
  pad.shot_fired.connect(_shot)
  var tips := PackedVector2Array()
  for i in 5:
   var angle := lerpf(pad.rest_angle(), pad.active_angle(), i / 4.0)
   tips.append(pad.global_position + Vector2.from_angle(angle) * pad.length)
  var axis := Vector2.from_angle(pad.rest_angle())
  paddles.append({"pad":pad, "tips":tips, "normal":Vector2(axis.y, -axis.x) * pad.side})

func _award(details: Dictionary) -> void:
 # Attribute to the visible combo at the award, even for flat payouts.
 bins[combo - 1].points += int(details.total)

func _change(_chain: int, tier: int) -> void:
 if tier < combo: bins[combo - 1].drops += 1
 combo = tier

func _end(reason: String, _chain: int, tier: int) -> void:
 if reason == "Expired": bins[tier - 1].drops += 1
 if reason == "Homing finish": bins[tier - 1].cashouts += 1
 combo = 1

func _shot(_contact: Vector2, _impulse: Vector2, _fraction: float) -> void:
 bins[combo - 1].shots += 1
 if at_risk and not connected:
  bins[at_risk - 1].hits += 1
  connected = true

func _resolve(outcome: String) -> void:
 if at_risk: bins[at_risk - 1][outcome] += 1
 at_risk = 0

func _loss(game: Node, obs: Dictionary) -> void:
 if game.ball_number != ball_number:
  var retry: bool = game.retries > retries
  bins[last_tier - 1]["retries" if retry else "drains"] += 1
  _resolve("open" if retry else "lost")
  var refund := false
  var rescue := ""
  var last := balls_left == 1
  var lit: bool = game.exit_unlocked
  if stock.get("jade_wisp", 0) > 0 and not lit:
   safety.jade_wisp.opps += 1
   if game.buddies.act_counters.has("jade_wisp"):
    refund = true
    safety.jade_wisp.used += 1
    stock.jade_wisp -= 1
  if last and not refund:
   for id: String in stock:
    if id == "jade_wisp" or stock[id] <= 0: continue
    safety[id].opps += 1
    if int(game.buddies.rescues_used.get(id, 0)) > int(rescues.get(id, 0)):
     rescue = id
     safety[id].used += 1
     rescues[id] = int(rescues.get(id, 0)) + 1
     stock[id] -= 1
     break
  losses.append({"tick":obs.ticks, "tier":last_tier, "retry":retry, "last":last,
   "refund":refund, "rescue":rescue, "lit":lit})
  ball_number = game.ball_number
  retries = game.retries
 balls_left = game.balls_remaining

func _in_sweep(ball: PlaygroundBall) -> bool:
 # Use the authored stroke envelope regardless of the controller's actual buttons.
 for item: Dictionary in paddles:
  var pad: PlaygroundFlipper = item.pad
  if not pad.enabled: continue
  var p := ball.global_position
  var extent := pad.radius + ball.radius * (1.0 + 9.0 / PlaygroundBall.RADIUS)
  if p.distance_squared_to(pad.global_position) > (pad.length + extent) ** 2: continue
  if (p - pad.global_position).dot(item.normal) < 0: continue
  for tip: Vector2 in item.tips:
   var closest := Geometry2D.get_closest_point_to_segment(p, pad.global_position, tip)
   if p.distance_squared_to(closest) <= extent * extent: return true
 return false

func observe(game: Node, obs: Dictionary) -> void:
 _loss(game, obs)
 var ball: PlaygroundBall = game.ball
 if game.controls.input_blocked or ball.serve_pending or ball.freeze or ball.on_ramp or ball.in_loop:
  _resolve("open")
  return
 last_tier = game.scorecraft.multiplier
 var bin: Dictionary = bins[last_tier - 1]
 bin.ticks += 1
 bin.speed_sum += ball.linear_velocity.length()
 if not is_zero_approx(ball.steering_impulse_applied): bin.steered += 1
 var near := _in_sweep(ball)
 if at_risk:
  outside = 0 if near else outside + 1
  if outside >= 3 and ball.global_position.y < start_y - ball.radius * 2.0:
   _resolve("escaped")
  elif outside >= 120:
   _resolve("open")
 elif near and ball.linear_velocity.y > 0.0:
  bin.opps += 1
  at_risk = last_tier
  start_y = ball.global_position.y
  connected = false
  outside = 0

func record(game: Node, obs: Dictionary) -> void:
 _loss(game, obs)
 _resolve("escaped" if obs.cleared else "open")
 game.scorecraft.score_awarded.disconnect(_award)
 game.scorecraft.combo_changed.disconnect(_change)
 game.scorecraft.combo_ended.disconnect(_end)
 for item: Dictionary in paddles:
  item.pad.shot_fired.disconnect(_shot)
