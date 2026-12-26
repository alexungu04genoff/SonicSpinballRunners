extends "res://scripts/diagnostics/playtest_bro.gd"
## Preserve Bro's perception, aim forecast, stroke detection and retry path.
## All differences below are controller decisions. The baseline uses Bro directly.
var style: String

func _init(id: String) -> void:
 style = id

func start_attempt(index: int, run_seed: int) -> void:
 super.start_attempt(index, run_seed)
 if style == "guard":
  _strike_bias -= 0.14
  _lead_bias += 0.22
  _catch_fraction = minf(_catch_fraction, 0.66)
 elif style == "chase":
  _strike_bias += 0.09
  _lead_bias -= 0.09
  _catch_fraction = maxf(_catch_fraction, 0.84)

func _plunge(tube: Node, controls: PlaygroundInput) -> void:
 super._plunge(tube, controls)
 if dock_ticks != 1 or tube.phase != Tube.Phase.DOCKED: return
 if style == "guard":
  _next_charge *= 0.85
 elif style == "chase":
  _next_charge = lerpf(_next_charge, 1.0, 0.67)
 elif style == "rush":
  _next_charge = lerpf(_next_charge, 1.0, 0.35)

func play(game: Node, delta: float) -> void:
 var falling: bool = game.ball.linear_velocity.y > 0.0
 # Reserve charged actions for recovery, or save them for the sprint.
 if (style == "guard" and not falling) or (style == "rush" and not game.exit_unlocked):
  special_clock = maxf(special_clock, 2.0 * delta)
 super.play(game, delta)
 if style == "rush" and game.exit_unlocked:
  aim_clock = minf(aim_clock, 0.065)

func _choose_aim(game: Node, explore: bool) -> Vector2:
 var ball: PlaygroundBall = game.ball
 var cell: float = game.active.document.cell_size
 var target := super._choose_aim(game, explore)
 if style == "guard" and ball.linear_velocity.y > 0.0:
  var best := INF
  for pad: PlaygroundFlipper in game.active.runtime.flippers:
   if not pad.enabled: continue
   var catch_point := pad.global_position + Vector2.from_angle(pad.rest_angle()) * pad.length * _catch_fraction
   var depth := catch_point.y - ball.position.y
   if depth < -ball.radius or depth > 4.5 * cell: continue
   var cost := absf(catch_point.x - ball.position.x - 0.17 * ball.linear_velocity.x) + 0.45 * depth
   if cost < best:
    best = cost
    target = catch_point
 if style == "chase" and (not game.exit_unlocked or (_goal_time < 5.0 and game.scorecraft.multiplier > 1)):
  var predicted := ball.position + 0.18 * ball.linear_velocity
  var best := cell * 3.2
  for ring: Dictionary in game.ring_field.rings:
   if not ring.active or ring.get("rail_id", "") != "": continue
   var cost := predicted.distance_to(ring.position)
   if cost < best:
    best = cost
    target = ring.position
 if style == "rush" and game.exit_unlocked:
  # Score and gate state are independent. Check the Goal lane for closed
  # switches before aiming straight at a Goal that may still be screened.
  var goal: Vector2 = game.active.runtime.goal_ring.center
  var mechanics: Node = game.active.runtime.mechanics
  for bank: Dictionary in mechanics.banks:
   for gate: String in bank.gates:
    var shutter: Dictionary = mechanics.by_id[gate]
    if shutter.open or shutter.position.distance_to(goal) > cell * 1.75: continue
    for key: String in bank.members:
     if not mechanics.by_id[key].active: return mechanics.by_id[key].position
  if ball.linear_velocity.y < 0.0 or ball.position.distance_to(goal) < cell * 3.0: return goal
 return target
