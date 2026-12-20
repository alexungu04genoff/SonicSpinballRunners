extends SceneTree
## Validate saved menu rigs headlessly and exercise live switches with a display.
const Preview = preload("res://scripts/prototype/runner_preview.gd")
const Chaos = preload("res://experiments/visual_lab/chaos/actor.gd")
const HOVERING := ["silver", "metal_sonic", "charmy", "sage", "eggman"]
var failures := 0
var checks := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error("Idle preview | " + label)

func wait_for_portrait(preview: Preview, id: String) -> void:
 var deadline := Time.get_ticks_msec() + 10000
 while preview.texture == null and Time.get_ticks_msec() < deadline:
  await process_frame
 check(preview.texture != null and preview.active == id and preview.get_parent_control().self_modulate.a == 0,
  "Only the live preview is shown after drawing " + id)

func check_switch() -> void:
 var still := TextureRect.new()
 root.add_child(still)
 var preview := Preview.new()
 still.add_child(preview)
 preview.select("rouge")
 await wait_for_portrait(preview, "rouge")
 preview.select("cream")
 check(preview.texture == null and still.self_modulate.a == 1, "Only Cream's still is drawn while loading")
 preview._reveal("rouge")
 check(preview.texture == null and still.self_modulate.a == 1, "Ignore a late Rouge frame")
 await wait_for_portrait(preview, "cream")
 for id: String in ["chaos", "rouge", "cream"]:
  preview.select(id)
  await process_frame
 await wait_for_portrait(preview, "cream")
 still.free()

func check_water_idle(gameplay: bool) -> void:
 # Track every vertex because the head and feet stay smooth even when a
 # tendril flips. Include the transition across the idle loop boundary.
 var frames := roundi(Chaos.LENGTHS[Chaos.Clip.IDLE] * 60.0)
 var previous := PackedVector3Array()
 var largest_step := 0.0
 for frame in frames + 1:
  var pose := Chaos.Pose.new()
  pose.skin.gameplay = gameplay
  pose.build(TAU * (frame % frames) / frames, 0, 0, 0, 0, 0)
  var points := pose.skin.vertices
  if not previous.is_empty():
   for i in points.size():
    largest_step = maxf(largest_step, points[i].distance_to(previous[i]))
  previous = points
 check(largest_step < 0.02, "Chaos idle vertex step %f (gameplay=%s)" % [largest_step, gameplay])

func run() -> void:
 if DisplayServer.get_name() != "headless": await check_switch()
 check_water_idle(false)
 check_water_idle(true)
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
   if id == "emerl":
    for t in [0.0, 1.0, 2.8, 3.75, 5.25]:
     motion.sample(t)
     var face := rig.global_transform * rig.get_bone_global_pose(head)
     var left := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Foot_L")).origin)
     var right := rig.to_global(rig.get_bone_global_pose(rig.find_bone("Foot_R")).origin)
     check(absf(face.origin.x - (left.x + right.x) * .5) < .01 and face.basis.x.dot(Vector3.RIGHT) > .996,
      "Emerl faces forward over a centered stance")
   if id == "marine":
    check(rig.get_bone_pose_scale(rig.find_bone("Wink_L")).x > 0.9, "Marine closes her eyes")
    for t in [0.0, 0.75, 2.4, 3.75, 5.25]:
     motion.sample(t)
     var face := rig.global_transform * rig.get_bone_global_pose(head)
     var chest := rig.global_transform * rig.get_bone_global_pose(rig.find_bone("Spine1"))
     check(absf(face.origin.x - chest.origin.x) < 0.001 and face.basis.x.is_equal_approx(Vector3.RIGHT),
      "Marine faces forward over her collar throughout the idle")
     for side in ["R", "L"]:
      var wrist := rig.get_bone_global_pose(rig.find_bone("Hand_" + side)).origin
      var shoulder := rig.get_bone_global_pose(rig.find_bone("UpperArm_" + side)).origin
      check(wrist.y < shoulder.y - 0.025, "No raised hand in Marine's portrait")
   motion.sample(0.0)
   check(start.is_equal_approx(rig.get_bone_global_pose(head)), "Returning to the first pose for " + id)
  actor.free()
 print("RESULT | Runner idles | ", checks, " checks | ", failures, " failures")
 quit(0 if failures == 0 else 1)
