extends "res://experiments/pinball_gauntlet/trials.gd"
## Replay a known first stall. This observer runs after Bro's physics_frame
## callback and before PlaygroundInput consumes its virtual steering command.

class Probe extends Node:
 const STROKE := 72 # 0.6 s at 120 Hz
 const WINDOW := 180
 var game: Node
 var pulse: bool
 var flag_tick: int
 var tick := -1
 var origin: Vector2
 var evidence := {}
 var previous_command := 0.0

 func _physics_process(_delta: float) -> void:
  if not is_instance_valid(game) or not game.started or game.closing: return
  var controls: PlaygroundInput = game.controls
  if not controls.virtual_enabled: return
  tick += 1
  if tick < flag_tick: return
  var ball: PlaygroundBall = game.ball
  var age := tick - flag_tick
  if age == 0:
   origin = ball.position
   evidence = {
    "start": {"tick":tick, "ball":game.ball_number, "x":origin.x, "y":origin.y,
     "vx":ball.linear_velocity.x, "vy":ball.linear_velocity.y, "radius":ball.radius,
     "score":game.act_score, "axis":controls.virtual_steering},
    "max_px":0.0, "crossed_at":null, "observed":0, "reset":false,
    "commands":0, "changed":0, "delivered":0
   }
  if game.ball_number != evidence.start.ball or ball.serve_pending or is_instance_valid(game.transfer):
   evidence.reset = true
   set_physics_process(false)
   return
  if previous_command != 0.0 and controls.steering == previous_command:
   evidence.delivered += 1
  previous_command = 0.0
  evidence.observed = age
  var distance := origin.distance_to(ball.position)
  evidence.max_px = maxf(evidence.max_px, distance)
  if distance > 3.0 * ball.radius and evidence.crossed_at == null:
   evidence.crossed_at = age
  if age == WINDOW:
   set_physics_process(false)
   return
  if pulse and age < 2 * STROKE and not controls.input_blocked and not ball.on_ramp and not ball.in_loop:
   previous_command = -1.0 if age < STROKE else 1.0
   if controls.virtual_steering != previous_command: evidence.changed += 1
   controls.virtual_steering = previous_command
   evidence.commands += 1

func trial(parent: Node, job: Dictionary) -> Dictionary:
 var probe := Probe.new()
 probe.pulse = job.pulse
 probe.flag_tick = int(job.flag[0])
 probe.process_mode = Node.PROCESS_MODE_ALWAYS
 probe.process_physics_priority = -100
 parent.add_child(probe)
 parent.child_entered_tree.connect(func(node: Node): probe.game = node, CONNECT_ONE_SHOT)
 var row := await super.trial(parent, job)
 if not row.is_empty(): row["probe"] = probe.evidence
 probe.free()
 return row
