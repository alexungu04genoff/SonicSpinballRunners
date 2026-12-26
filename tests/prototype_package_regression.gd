extends SceneTree
## Run against the exported PCK, so imported assets cannot hide missing source fingerprints.
const Run = preload("res://scripts/prototype/zone_run.gd")
const Bake = preload("res://scripts/endless/geometry_bake.gd")
const ActDocument = preload("res://scripts/act_editor/act_geometry.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
 check(ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/prototype_run.tscn", "Package starts at the player menu")
 var paths := Run.RunPlan.source_paths()
 check(paths.size() >= Run.RunPlan.ACTS_PER_ZONE, "Packaged authored folder contains a playable authored pool")
 if Run.RunPlan.Configuration.Profile.player_run():
  var rotation := Run.RunPlan.StreamPlan.ROTATION_PATHS
  check(paths.size() == rotation.size() and paths.all(func(path): return path in rotation), "Player package contains exactly the curated rotation")
  for path: String in paths:
   var document: Resource = ActDocument.load_document(path).document
   check(document.goal_position is Vector2 and document.goal_position != document.spawn_position, "Explicit Goal Ring away from the launch point: " + path)
   var ring := preload("res://scripts/prototype/goal_ring.gd").new()
   ring.configure(document, Vector2.ZERO)
   var a := ring.center - Vector2.RIGHT * (ring.radius + 10.0)
   var b := ring.center + Vector2.RIGHT * (ring.radius + 10.0)
   check(not ring.crossed(a, b, 0.0), "Locked Goal rejects crossing: " + path)
   ring.set_unlocked(true)
   check(ring.center == document.goal_position and ring.crossed(a, b, 0.0), "Unlocked Goal accepts crossing: " + path)
   ring.free()
 for theme_id: String in Run.RunPlan.Configuration.Profile.theme_ids():
  var fingerprint := Bake.pipeline_hash(theme_id)
  var theme = load(Bake.theme_path(theme_id))
  check(theme is Bake and theme.matches_pipeline(theme_id, fingerprint), "Packaged theme matches its source assets and pipeline: " + theme_id)
  check(theme is Bake and theme.kind == "theme" and theme.visual_recipe != null and theme.visual_recipe.has_warm_manifest() and theme.preload_recipe != null and theme.preload_recipe.has_warm_manifest(), "Packaged theme retains presentation and material warm-up metadata: " + theme_id)
  for path: String in paths:
   var loaded := ActDocument.load_document(path)
   check(loaded.document != null, "Packaged authored Act loads: " + path)
   if loaded.document == null: continue
   var baked = load(Bake.path_for(path, theme_id))
   check(baked is Bake and baked.matches(loaded.document, theme_id, fingerprint), "Packaged Act fingerprints match: " + path + " / " + theme_id)
   check(baked is Bake and baked.has_validated_collisions(loaded.document) and baked.visual_recipe != null and baked.visual_recipe.has_warm_manifest(), "Packaged Act retains validated collisions, presentation and warm-up metadata: " + path)
   var rings := preload("res://scripts/ring_field.gd").document_records(loaded.document, "package")
   check(baked is Bake and baked.visual_recipe != null and baked.visual_recipe.rings.size() == rings.size(), "Baked floor and rail ring counts match runtime: " + path + " / " + theme_id)
 print("RESULT | Prototype package | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)

func check(value: bool, label: String) -> void:
 checks += 1
 if value: print("PASS | ", label)
 else:
  failures += 1
  push_error("FAIL | " + label)
