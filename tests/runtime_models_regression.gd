extends SceneTree
## Exercise the same raw model loaders in a checkout and in the finished PCK.
const Assets = preload("res://experiments/visual_lab/runners_sonic_assets.gd")
const Sage = preload("res://experiments/visual_lab/sage/gameplay_actor.gd")
const Badnik = preload("res://scripts/enemies/runners_badnik.gd")
const Wildlife = preload("res://scripts/decor/island_flicky.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
 call_deferred("run")

func run() -> void:
 var surface := ShaderMaterial.new()
 surface.shader = preload("res://experiments/visual_lab/spin_ball.gdshader")
 for id: String in Assets.CURLS:
  var poses := Assets.load_set(Assets.poses_path(id), surface, id)
  check(not poses.is_empty() and poses.roll.mesh.get_meta("bake", {}).get("runners_source_radius", 0.0) > 0.0 and poses.tricks.size() == 3, id + " roll and tricks")
  var fit: Dictionary = poses.roll.mesh.get_meta("bake", {}) if poses.has("roll") else {}
  if poses.has("roll"): poses.roll.free()
  if poses.has("trailing_tails"): poses.trailing_tails.free()
  var rig := Assets.animated_scene(id)
  var player := rig.find_child("AnimationPlayer", true, false) as AnimationPlayer if rig else null
  check(player != null and player.has_animation(Assets.BOOST[id]), id + " animated rig")
  var clips := [Assets.DASH_RING[id], Assets.BOOST[id]]
  if Assets.FLIGHT_CLIPS.has(id): clips.append(Assets.FLIGHT_CLIPS[id])
  if Assets.POWER_DIVE.has(id): clips.append(Assets.POWER_DIVE[id])
  for clip: String in clips:
   check(player != null and player.has_animation(clip) and fit.get("preview_centers", {}).has(clip), id + " animation and placement data for " + clip)
  if rig: rig.free()
 var sage := Sage.new()
 root.add_child(sage)
 sage.prepare_gameplay()
 check(sage.animated, "Sage animated rig and study clips")
 sage.free()
 for id: String in Badnik.STYLES:
  var body := Node3D.new()
  var entry := {"item": {"skin": id, "direction": 1.0}, "body": body}
  var bound := Badnik.bind(entry)
  if bound: Badnik.advance(entry, true, 0.1)
  check(bound and entry.player.is_playing(), id + " animated patrol")
  body.free()
 for id: String in Wildlife.SPECIES:
  var visitor := Wildlife.new()
  visitor.species = id
  visitor.bind_model()
  check(visitor.player != null and visitor.player.has_animation(Wildlife.CLIP), id + " animal idle")
  visitor.free()
 var fishing := preload("res://scripts/decor/fishing_visitor.gd").new()
 fishing.setup(true)
 check(fishing._frog != null and fishing._breath >= 0 and fishing._blink >= 0, "Froggy has both idle shapes in the runtime package")
 if fishing._frog != null:
  fishing._process(3.2)
  check(fishing._frog.get_blend_shape_value(fishing._blink) > 0.9, "Froggy blinks during his idle loop")
 fishing.free()
 var guests := "res://assets/models/guests/"
 for model in ["eggmobile", "bomb", "metal"]:
  var document := GLTFDocument.new()
  var state := Assets.read_state(guests + model + ".glb", document)
  var rig := document.generate_scene(state, 60.0, false, false) if state else null
  check(rig != null and not rig.find_children("*", "MeshInstance3D", true, false).is_empty(), model + " preview")
  if rig: rig.free()
 var metal := Assets.static_meshes(guests + "metal_runners_poses.glb")
 check(metal.has_all(["ms_jump_ball_loop", "ms_jump_trick", "ms_jump_trick_02", "ms_jump_trick_03"])
  and Image.load_from_file(guests + "metal_runners_poses.png") != null, "Metal Sonic preview poses and spin texture")
 print("RESULT | Runtime models | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)

func check(ok: bool, label: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error("Missing or unusable model: " + label)
