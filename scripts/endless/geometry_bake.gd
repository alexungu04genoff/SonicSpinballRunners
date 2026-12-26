extends Resource
## Derived data only. Never owns or edits the authored document.
const VERSION := 9
const ScenerySettings := preload("res://scripts/themes/scenery_settings.gd")
const DEPENDENCIES := ["res://scripts/presentation.gd", "res://scripts/themes/themed_presentation.gd",
 "res://scripts/themes/terrain_border.gd", "res://scripts/endless/template_presenter.gd",
 "res://scripts/authored_act/act_runtime_compiler.gd", "res://scripts/act_dimensions.gd",
 "res://scripts/authored_act/rail_rings.gd"]
@export var version := VERSION
@export var source_fingerprint := ""
@export var scenery_fingerprint := ""
@export var pipeline_fingerprint := ""
@export var theme_id := ""
@export var geometry_job_count := 0
@export var collisions: Array = []
## Only intersected placements need replacement contours. A fully cut wall has none.
@export var carved_terrain: Dictionary = {}
@export var physics_validated := false
@export var visual_recipe: Resource
@export var environment: Environment
@export var light: Dictionary = {}
@export var kind := "act"
@export var surface_detail := "flat"
@export var preload_materials: Array[Material] = []
@export var preload_recipe: Resource
@export var retirement_dependencies: Array[Resource] = []

static func path_for(act_path: String, theme: String) -> String:
 return act_path.get_basename() + ".bake/" + theme + ".res"

static func pipeline_hash(theme: String) -> String:
 var content := str(VERSION) + str(Engine.get_version_info().hex)
 var pending: Array = DEPENDENCIES + ["res://scripts/themes/" + theme + "_theme.gd",
  "res://scripts/endless/visual_recipe.gd", "res://scripts/endless/geometry_bake.gd",
  "res://scripts/endless/bake_assets.gd", "res://scripts/endless/static_batches.gd",
  "res://scripts/endless/template_builder.gd",
  "res://scripts/endless/warm_manifest.gd", "res://scripts/endless/resource_retirement.gd",
  "res://scripts/pinball_models.gd", "res://scripts/authored_act/mechanics_presentation.gd"]
 var visited := {}
 var references := RegEx.create_from_string("res://[^\"'\\s]+")
 var includes := RegEx.create_from_string('#include\\s+"([^\"]+)"')
 while not pending.is_empty():
  var path: String = pending.pop_back()
  # Scanning this script also finds the asset-root prefix used below. Only
  # actual asset references and their subdirectories belong in a bake.
  if visited.has(path) or path in ["res://", "res://assets/"]: continue
  # Each Act has its own source fingerprint. Changing the published roster
  # must not invalidate unrelated Acts' presentation and validation receipts.
  if path == "res://scripts/endless/endless_plan.gd": continue
  # The base presenter mentions its default theme; only the selected theme's
  # generators and assets participate in this bake.
  if path.ends_with("_theme.gd") and path != "res://scripts/themes/" + theme + "_theme.gd": continue
  visited[path] = true
  if path.begins_with("res://assets/") and DirAccess.dir_exists_absolute(path):
   # A checkout can leave empty directories behind after removing a Zone.
   # Walk each directory once and fingerprint only the files it contributes.
   visited[path] = null
   for file: String in DirAccess.get_files_at(path):
    if not file.ends_with(".import"): pending.append(path.path_join(file))
   for directory: String in DirAccess.get_directories_at(path): pending.append(path.path_join(directory))
  elif FileAccess.file_exists(path):
   if path.get_extension() in ["gd", "gdshader", "gdshaderinc"]:
    var source := FileAccess.get_file_as_string(path).replace("\r", "")
    visited[path] = source.sha256_text()
    for found: RegExMatch in references.search_all(source): pending.append(found.get_string())
    for found: RegExMatch in includes.search_all(source): pending.append(path.get_base_dir().path_join(found.get_string(1)))
   elif path.get_extension() in ["tres", "md"]:
    visited[path] = FileAccess.get_file_as_string(path).replace("\r\n", "\n").sha256_text()
   else:
    visited[path] = FileAccess.get_sha256(path)
 var paths := visited.keys()
 paths.sort()
 for path: String in paths:
  if visited[path] != null: content += path + str(visited[path])
 return content.sha256_text()

func matches(document: Resource, theme: String, fingerprint := "") -> bool:
 var scenery := ScenerySettings.signature(document.resource_path, theme)
 return not scenery.is_empty() and scenery_fingerprint == scenery and matches_geometry(document, theme, fingerprint)

func matches_geometry(document: Resource, theme: String, fingerprint := "") -> bool:
 return kind == "act" and source_fingerprint == document.fingerprint() and matches_pipeline(theme, fingerprint)

func matches_pipeline(theme: String, fingerprint := "") -> bool:
 return version == VERSION and theme_id == theme and pipeline_fingerprint == (pipeline_hash(theme) if fingerprint.is_empty() else fingerprint)

static func theme_path(theme: String) -> String:
 return "res://data/endless/themes.bake/" + theme + ".res"

func has_validated_collisions(document: Resource) -> bool:
 if not physics_validated: return false
 var contour_count: int = document.placements.size()
 for index: Variant in carved_terrain:
  if not index is int or index < 0 or index >= document.placements.size(): return false
  var contours: Variant = carved_terrain[index]
  if not contours is Array: return false
  for points: Variant in contours:
   if not points is PackedVector2Array or points.size() < 2: return false
  contour_count += contours.size() - 1
 if collisions.size() != contour_count: return false
 for pieces: Variant in collisions:
  if not pieces is Array or pieces.is_empty(): return false
  for piece: Variant in pieces:
   if not piece is Dictionary or not piece.get("shape") is Shape2D or not piece.get("transform") is Transform2D: return false
 return true
