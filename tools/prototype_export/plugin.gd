@tool
extends EditorPlugin
## Enabled only inside the export snapshot, never in the user's editor project.
var exporter: EditorExportPlugin

class SourceAssets extends EditorExportPlugin:
 const THEMES := preload("res://scripts/themes/theme_roster.gd").IDS
 # Match these review folders exactly. Emerald Coast loads its nested swatches in game.
 const REVIEW_FOLDERS := [
  "aquarium_texture_refined/final_review",
  "aquarium_texture_refined/phase3",
  "aquarium_texture_refined/phase3/red-gold-border",
  "aquarium_texture_refined/phase3/views",
  "emerald_coast_texture_choices",
  "emerald_coast_texture_refined",
  "ice_texture_refined/review",
  "rooftop_lighting/screenshots",
  "rooftop_lighting/texture-ideas-fresh",
  "rooftop_lighting/texture-phase1-clean",
  "rooftop_lighting/texture-phase2-clean",
  "rooftop_lighting/texture-vote-reset",
 ]

 func _get_name() -> String:
  return "PrototypeSourceAssets"

 func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
  # GLTFDocument reads the original bytes, including mesh extras and animation tracks.
  # The .gdignore prevents the editor from converting these to imported scenes.
  var models := "res://assets/models"
  for actor in DirAccess.get_directories_at(models):
   var directory := models.path_join(actor)
   for filename in DirAccess.get_files_at(directory):
    if filename.get_extension() in ["glb", "png"]:
     var source := directory.path_join(filename)
     add_file(source, FileAccess.get_file_as_bytes(source), false)
  preserve_texture_directories("res://assets/textures")

 func preserve_texture_directories(directory: String) -> void:
  # A bake fingerprints texture directory names, even when only import metadata
  # remains. The PCK derives its directories from files. Keep the existing sidecars
  # for removed textures so those directories survive export too.
  var files := DirAccess.get_files_at(directory)
  var children := DirAccess.get_directories_at(directory)
  if files.is_empty() and children.is_empty():
   # Use export-only metadata to represent an empty leaf in the PCK.
   add_file(directory.path_join("directory.import"), "; Empty texture directory\n".to_utf8_buffer(), false)
  for filename in files:
   if filename.ends_with(".import"):
    var path := directory.path_join(filename)
    if not FileAccess.file_exists(path.trim_suffix(".import")):
     add_file(path, FileAccess.get_file_as_bytes(path), false)
  for child in children:
   preserve_texture_directories(directory.path_join(child))

 func _unused_bake(path: String) -> bool:
  var directory := path.get_base_dir()
  if directory == "res://data/endless/themes.bake":
   return path.get_file().get_basename() not in THEMES
  # A renamed or removed board can leave an entire directory of cached themes.
  if directory.ends_with(".bake") and directory.get_base_dir() == "res://data/acts/Authored":
   var board := directory.trim_suffix(".bake") + ".tres"
   return not FileAccess.file_exists(board) or path.get_file().get_basename() not in THEMES
  return false

 func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
  if path.ends_with(".res") and _unused_bake(path):
   skip()
   return
  if path.begins_with("res://experiments/") and path.ends_with(".png"):
   var folder := path.get_base_dir().trim_prefix("res://experiments/")
   if folder in REVIEW_FOLDERS and ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/prototype_run.tscn":
    skip()
   return
  # Godot exports imported textures, but bake validation hashes original PNGs.
  # Keep both representations so the packaged pipeline verifies identically.
  if path.begins_with("res://assets/") and path.ends_with(".png"):
   add_file(path, FileAccess.get_file_as_bytes(path), false)

func _enter_tree() -> void:
 exporter = SourceAssets.new()
 add_export_plugin(exporter)

func _exit_tree() -> void:
 remove_export_plugin(exporter)
