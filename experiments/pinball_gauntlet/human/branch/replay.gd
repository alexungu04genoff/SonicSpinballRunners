extends "res://scripts/diagnostics/playtest_bro.gd"
## Deliver a stored input tape. No feedback from Ball state changes this schedule.
var tape: Array
var index := 0

func play(game: Node, _delta: float) -> void:
 var x: Array = tape[index]
 index += 1
 var c: PlaygroundInput = game.controls
 c.virtual_left = x[0]
 c.virtual_right = x[1]
 c.virtual_steering = str(x[2]).hex_decode().decode_double(0)
 c.virtual_launch = x[3]
 if x[4]: c.launch_requested.emit()
 if x[5]: c.special_requested.emit()
 if x[6]: c.reset_requested.emit()
 # Only for Felix's independent charge receipt counter.
 if is_instance_valid(game.ball.launch_tube) and game.ball.launch_tube.phase == Tube.Phase.CHARGING and not c.virtual_launch:
  launches += 1
