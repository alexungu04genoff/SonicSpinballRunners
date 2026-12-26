extends SceneTree
## Run the real board and scrub both branches of the camera path without a save.
const Cruise = preload("res://experiments/skyline_cruiser/cruiser.gd")
const Path = Cruise.Path
var failures := 0

func _initialize() -> void:
 run.call_deferred()

func check(ok: bool, message: String) -> void:
 if not ok:
  failures += 1
  push_error(message)

func run() -> void:
 var board: Cruise = preload("res://experiments/skyline_cruiser/cruiser.tscn").instantiate()
 root.add_child(board)
 board.stopped = true
 var camera := board.presentation.camera
 check(not board.runtime.root.is_inside_tree() and not board.presentation.ball.is_inside_tree(), "Physics must remain inactive")
 check(board.has_froggy == ("--froggy" in OS.get_cmdline_user_args()), "Deck handoff")
 check(board.presentation.decor_warnings.is_empty(), "Scenery should fit the Act")
 var markers := board.presentation.find_children("RingInlay*", "MeshInstance3D", true, false)
 check(markers.size() == 13, "Full arc of decorative markers in the side view")
 var rings := board.presentation.ring_visuals
 check(not rings.is_empty() and rings.all(func(ring): return is_zero_approx(ring.basis.y.y)), "Standing rings before the first tick")
 check(board.retro.uses_480p() and board.retro.crt_layer.visible, "Baseline display effects")
 var closeups: Array[Transform3D] = []
 for froggy in [true, false]:
  board.set_froggy(froggy)
  check(board.spot.visitor.visible == froggy and is_instance_valid(board.spot.medium) != froggy, "One occupant on the ledge")
  board.seek(0)
  var start := camera.transform
  var previous := start
  var continuous := true
  var close_frames := 0
  for i in range(1, int(Path.PERIOD * 60) + 1):
   var seconds := float(i) / 60.0
   board.seek(seconds)
   var current := camera.transform
   if not current.is_finite() or current.origin.distance_to(previous.origin) > 0.025 or current.basis.z.angle_to(previous.basis.z) > 0.003:
    continuous = false
   if seconds >= Path.ARRIVE and seconds < Path.DEPART and current.origin.distance_to(board.spot.position) < 3.0:
    close_frames += 1
   if seconds == Path.TURN: check(current.origin.z < start.origin.z - 25.0, "Cross the full board")
   if seconds > Path.TURN and current.origin.distance_to(board.spot.position) < 5.0:
    continuous = false
   previous = current
  check(close_frames == 600, "Ten seconds at the ledge")
  check(continuous and camera.transform.is_equal_approx(start), "Smooth return to the opening shot")
  board.seek(34.0)
  closeups.append(camera.transform)
 check(closeups[0].origin.x < closeups[1].origin.x and closeups[0].basis.z.y > closeups[1].basis.z.y, "Pull back and tilt up for the sunset")
 board.free()
 print("Skyline Cruiser · two 150-second passes · %d failures" % failures)
 quit(int(failures > 0))
