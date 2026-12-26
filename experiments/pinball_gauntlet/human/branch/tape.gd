extends "res://experiments/pinball_gauntlet/felix/play.gd"
## Record a controller once, then start a fresh Challenge per open-loop branch.
const Hands = preload("res://experiments/pinball_gauntlet/human/hands.gd")
const Replay = preload("res://experiments/pinball_gauntlet/human/branch/replay.gd")
var edges := [false,false,false]
var tape := []
var states := []

func begin() -> void:
 super.begin()
 if obs.slot == 1:
  game.controls.launch_requested.connect(func(): edges[0] = true)
  game.controls.special_requested.connect(func(): edges[1] = true)
  game.controls.reset_requested.connect(func(): edges[2] = true)
  if row.replay:
   player = Replay.new()
   player.tape = row.commands
   row.erase("commands")
  elif row.profile != "original":
   player = Hands.new(row.style)
   player.configure(row)
 if not row.replay and row.profile != "original":
  player.start_act(Hands.counters())

func observe() -> void:
 var b: PlaygroundBall = game.ball
 var c: PlaygroundInput = game.controls
 if obs.slot == 1:
  # Full precision binary digest of observed state immediately before each input.
  var state := [ticks,b.global_position,b.linear_velocity,b.angular_velocity,b.transfer_serial,
   game.score,game.act_score,game.scorecraft.multiplier,game.ball_number,game.balls_remaining,
   game.exit_unlocked,obs.shots,obs.specials,c.left_held,c.right_held,c.steering,b.serve_pending]
  if is_instance_valid(b.launch_tube):
   state.append_array([b.launch_tube.phase,b.launch_tube.charge,b.launch_tube.distance])
  for pad: PlaygroundFlipper in game.active.runtime.flippers:
   state.append_array([pad.rotation,pad.held,pad.swing_remaining,pad.struck_this_swing])
  for obj: Dictionary in game.active.runtime.objects:
   if obj.type == "moving_bumper": state.append(obj.body.global_position)
  var hash_state := HashingContext.new()
  hash_state.start(HashingContext.HASH_SHA256)
  hash_state.update(var_to_bytes(state))
  states.append(hash_state.finish().hex_encode())
  if obs.ticks % 10 != 0: sample()
 edges = [false,false,false]
 super.observe()
 # Preserve the continuous axis exactly across the JSON round trip.
 var axis := PackedByteArray()
 axis.resize(8)
 axis.encode_double(0,c.virtual_steering)
 tape.append([c.virtual_left,c.virtual_right,axis.hex_encode(),c.virtual_launch,edges[0],edges[1],edges[2]])

func record(result: Dictionary) -> bool:
 row.tape = tape
 row.states = states
 return super.record(result)
