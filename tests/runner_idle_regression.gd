extends SceneTree
## Validate the saved menu rigs without a display or the local source bundles.
const Preview = preload("res://scripts/prototype/runner_preview.gd")
const HOVERING := ["silver", "metal_sonic", "charmy", "sage", "eggman"]
var failures := 0
var checks := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error("Idle preview | " + label)

func run() -> void:
 for id: String in CharacterSpecials.CHARACTERS:
  var scene := load(Preview.RIG_PATH % id) as PackedScene
  check(scene != null, "Missing " + id)
  if scene == null: continue
  var actor: Node3D = scene.instantiate()
  root.add_child(actor)
  check(actor.has_meta("portrait_camera") and actor.get_meta("portrait_size", 0.0) > 0.0, "Camera for " + id)
  check(actor.find_children("*", "AnimationPlayer", true, false).is_empty(), "No gameplay clips for " + id)
  var motion := Preview.Motion.new(actor, id)
  motion.sample(0.0)
  if id == "chaos":
   var initial: Vector3 = actor.focus
   motion.sample(1.0)
   check(not actor.gameplay and not actor.focus.is_equal_approx(initial), "Chaos keeps the studio water idle")
  else:
   var rig := motion.rig
   var head := rig.find_bone("Head")
   var start := rig.get_bone_global_pose(head)
   var foot := rig.find_bone("Foot_L")
   var planted := rig.get_bone_global_pose(foot) if foot >= 0 else Transform3D.IDENTITY
   motion.sample(motion.timing.x * 0.4)
   check(not start.is_equal_approx(rig.get_bone_global_pose(head)), "Head movement for " + id)
   if id not in HOVERING:
    check(foot >= 0 and rig.get_bone_global_pose(foot).is_equal_approx(planted), "Planted foot for " + id)
   if Preview.Motion.LIDS.has(id):
    check(not motion.eyes.is_empty(), "Eye material for " + id)
   motion.sample(motion.timing.y + 0.085)
   for eye in motion.eyes:
    check(eye.get_shader_parameter("blink") > 0.99, "Blink for " + id)
   if id == "marine":
    check(rig.get_bone_pose_scale(rig.find_bone("Wink_L")).x > 0.9, "Marine closes her eyes")
   motion.sample(0.0)
   check(start.is_equal_approx(rig.get_bone_global_pose(head)), "Returning to the first pose for " + id)
  actor.free()
 print("RESULT | Runner idles | ", checks, " checks | ", failures, " failures")
 quit(0 if failures == 0 else 1)
