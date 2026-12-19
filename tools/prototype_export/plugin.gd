@tool
extends EditorPlugin
## Enabled only inside the export snapshot, never in the user's editor project.
var exporter: EditorExportPlugin

class SourceAssets extends EditorExportPlugin:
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

 func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
  # Godot exports imported textures, but bake validation hashes original PNGs.
  # Keep both representations so the packaged pipeline verifies identically.
  if path.begins_with("res://assets/") and path.ends_with(".png"):
   add_file(path, FileAccess.get_file_as_bytes(path), false)

func _enter_tree() -> void:
 exporter = SourceAssets.new()
 add_export_plugin(exporter)

func _exit_tree() -> void:
 remove_export_plugin(exporter)
