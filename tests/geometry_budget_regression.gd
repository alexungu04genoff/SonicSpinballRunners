extends SceneTree
## Offline inventory of shipped geometry. Requires current Prototype and Endless
## bakes by default. A release snapshot can check only its staged Prototype
## Acts with --prototype-only. Use --characters-only for a quick roster check.
const Bake = preload("res://scripts/endless/geometry_bake.gd")
const Plan = preload("res://scripts/prototype/run_plan.gd")
const Endless = preload("res://scripts/endless/endless_plan.gd")
const Doc = preload("res://scripts/act_editor/act_geometry.gd")
const Themes = preload("res://scripts/themes/theme_roster.gd")
const Assets = preload("res://experiments/visual_lab/runners_sonic_assets.gd")
const Presenter = preload("res://experiments/visual_lab/sonic_presenter.gd")
const Sage = preload("res://experiments/visual_lab/sage/gameplay_actor.gd")
const Lab = preload("res://scripts/prototype/lab_character.gd")
const Eggmobile = preload("res://experiments/character_reels/eggmobile_presenter.gd")
const Badnik = preload("res://scripts/enemies/runners_badnik.gd")
const Wildlife = preload("res://scripts/decor/island_flicky.gd")
const ACT_LIMIT := 100_000
const CHARACTER_LIMIT := 2_500
const BADNIK_LIMIT := 1_000
const ANIMAL_LIMIT := 220
var failures := 0
var acts := 0

func _initialize() -> void:
 run.call_deferred()

func fail(label: String) -> void:
 push_error("Geometry budget | " + label)
 failures += 1

func triangles(mesh: Mesh) -> int:
 if not mesh:
  fail("Missing mesh")
  return 0
 var total := 0
 for i in mesh.get_surface_count():
  var mode := Mesh.PRIMITIVE_TRIANGLES
  var count: int
  if mesh is ArrayMesh:
   mode = mesh.surface_get_primitive_type(i)
   count = mesh.surface_get_array_index_len(i)
   if count <= 0: count = mesh.surface_get_array_len(i)
  else:
   var arrays := mesh.surface_get_arrays(i)
   var indices = arrays[Mesh.ARRAY_INDEX]
   count = indices.size() if indices != null and not indices.is_empty() else arrays[Mesh.ARRAY_VERTEX].size()
  if mode == Mesh.PRIMITIVE_TRIANGLES: total += int(count / 3)
  elif mode == Mesh.PRIMITIVE_TRIANGLE_STRIP: total += maxi(0, count - 2)
 return total

func recipe_triangles(recipe: Resource) -> int:
 var total := 0
 var cache := {}
 for record: Dictionary in recipe.records:
  var node: Node = record.scene.instantiate()
  var mesh: Mesh = node.mesh if node is MeshInstance3D else record.get("instance_mesh")
  if mesh and node.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
   if not cache.has(mesh): cache[mesh] = triangles(mesh)
   # Static batches store one 3D transform per twelve floats.
   var copies := int(record.instance_buffer.size() / 12) if record.has("instance_buffer") else 1
   total += int(cache[mesh]) * copies
  node.free()
 return total

func check_zone(id: String, documents: Dictionary) -> void:
 var stamp := Bake.pipeline_hash(id)
 var theme = ResourceLoader.load(Bake.theme_path(id), "", ResourceLoader.CACHE_MODE_IGNORE)
 if not theme or not theme.matches_pipeline(id, stamp) or not theme.visual_recipe:
  fail("Missing or stale backdrop for " + id)
  return
 var backdrop := recipe_triangles(theme.visual_recipe)
 var peak := 0
 for path: String in documents:
  var act = ResourceLoader.load(Bake.path_for(path, id), "", ResourceLoader.CACHE_MODE_IGNORE)
  if not act or not act.matches(documents[path], id, stamp) or not act.visual_recipe:
   fail("Missing or stale bake for %s / %s" % [id, path])
   continue
  var local := recipe_triangles(act.visual_recipe)
  var total := local + backdrop
  if local == 0 or total > ACT_LIMIT: fail("%s / %s = %d" % [id, path, total])
  peak = maxi(peak, total)
  acts += 1
 print("ZONE | %s | peak=%d | backdrop=%d" % [id, peak, backdrop])

func model_triangles(model: Node) -> int:
 if not model:
  fail("Missing model")
  return 0
 var total := 0
 for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
  if part.mesh and part.is_visible_in_tree(): total += triangles(part.mesh)
 return total

func runner_peak(id: String) -> int:
 var rig := Assets.animated_scene(id)
 if not rig: return 0
 root.add_child(rig)
 var peak := model_triangles(rig)
 if peak == 0: fail("Empty motion rig for " + id)
 if id == "silver": peak += 2 * triangles(QuadMesh.new())
 rig.free()
 var meshes := Assets.static_meshes(Assets.poses_path(id))
 var curl := triangles(meshes.get(Assets.CURLS[id]))
 if id == "tails": curl += triangles(meshes.get("tl_roll_tails"))
 peak = maxi(peak, curl)
 for clip: String in Assets.trick_names(id):
  peak = maxi(peak, triangles(meshes.get(clip)))
 # The same shell can overlap a roll, trick or animated pose during a fade.
 return peak + triangles(Presenter.spin_shell(1.0))

func check_marine_face(rig: Node3D) -> void:
 # A clip can still play after simplification removes its entire expression.
 # Check that every expression bone retains weighted vertices in the game GLB.
 var body: MeshInstance3D = rig.body
 var arrays := body.mesh.surface_get_arrays(0)
 var assigned := {}
 for i in arrays[Mesh.ARRAY_BONES].size():
  if arrays[Mesh.ARRAY_WEIGHTS][i] <= 0.0: continue
  var bind: int = arrays[Mesh.ARRAY_BONES][i]
  var bone := body.skin.get_bind_bone(bind)
  if bone < 0: bone = rig.skeleton.find_bone(body.skin.get_bind_name(bind))
  assigned[bone] = true
 for id: int in rig.features:
  if not assigned.has(id): fail("Missing Marine expression " + str(rig.skeleton.get_bone_name(id)))

func character_peak(id: String) -> int:
 if Assets.CURLS.has(id): return runner_peak(id)
 var peak := 0
 if id == "eggman":
  var egg := Eggmobile.new()
  egg.add_child(egg.art)
  for file in ["eggmobile", "bomb"]:
   var model := egg.load_model("res://assets/models/guests/%s.glb" % file)
   if model:
    root.add_child(model)
    peak += model_triangles(model)
    model.free()
   else: fail("Missing " + file)
  egg.free()
 elif id == "sage":
  var sage := Sage.new()
  root.add_child(sage)
  sage.prepare_gameplay()
  if sage.animated:
   sage.play("Hover", true)
   sage.sample(sage.morph_duration * 0.5)
   for fragment in sage.fragments: fragment.show()
   peak = model_triangles(sage)
  sage.free()
 else:
  var actor := Lab.new()
  root.add_child(actor)
  if actor.prepare(id):
   if actor.chaos:
    # Reserve every drop, even when the spray is between frames.
    for clip in [Lab.Chaos.Clip.IDLE, Lab.Chaos.Clip.GLIDE, Lab.Chaos.Clip.STRIKE, Lab.Chaos.Clip.SPHERE, Lab.Chaos.Clip.SPRING]:
     actor.chaos.sample(clip, 0.35)
     for drop in actor.chaos.drops: drop.show()
     for bubble in actor.chaos.bubbles: bubble.show()
     peak = maxi(peak, model_triangles(actor))
   else:
    peak = model_triangles(actor) + triangles(Presenter.spin_shell(1.0))
    if id == "marine": check_marine_face(actor.rig)
  actor.free()
 return peak

func check_support_model(actor: Node3D, id: String, limit: int) -> void:
 var cost := model_triangles(actor)
 print("SUPPORT | %s | triangles=%d | limit=%d" % [id, cost, limit])
 if cost <= 0 or cost > limit: fail("%s = %d" % [id, cost])
 actor.free()

func check_support_cast() -> void:
 for id: String in Badnik.STYLES:
  var body := Node3D.new()
  root.add_child(body)
  var entry := {"item": {"skin": id, "direction": 1.0}, "body": body}
  if Badnik.bind(entry): Badnik.advance(entry, true, 0.1)
  else: fail("Cannot bind " + id)
  check_support_model(body, id, BADNIK_LIMIT)
 for id: String in Wildlife.SPECIES:
  var animal := Wildlife.new()
  root.add_child(animal)
  animal.species = id
  animal.bind_model()
  check_support_model(animal, id, ANIMAL_LIMIT)

func run() -> void:
 for id: String in CharacterSpecials.CHARACTERS:
  var cost := character_peak(id)
  print("CHARACTER | %s | peak=%d" % [id, cost])
  if cost <= 0 or cost > CHARACTER_LIMIT: fail("%s = %d" % [id, cost])
 check_support_cast()
 var args := OS.get_cmdline_user_args()
 if "--characters-only" not in args:
  var paths: Array = Plan.source_paths()
  var themes: Array = Themes.IDS
  if "--prototype-only" in args:
   themes = Array(Plan.Configuration.Profile.theme_ids())
  else:
   paths.append_array(Endless.PATHS)
  var documents := {}
  for path: String in paths: documents[path] = Doc.load_document(path).document
  for theme: String in themes:
   check_zone(theme, documents)
   await process_frame
  if acts != paths.size() * themes.size() or acts == 0: fail("Incomplete Act matrix")
 print("RESULT | Geometry budgets | %d characters | %d Act pairs | %d failures" % [CharacterSpecials.CHARACTERS.size(), acts, failures])
 quit(1 if failures else 0)
