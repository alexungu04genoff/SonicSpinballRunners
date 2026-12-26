@tool
extends EditorPlugin
## Enabled only inside the export snapshot, never in the user's editor project.
var exporter: EditorExportPlugin

class SourceAssets extends EditorExportPlugin:
 const ACTS := "res://data/acts/Authored"
 const BANK := "res://data/endless/assets.bake/"
 const CHECKS := ["prototype_package_regression.gd", "runtime_models_regression.gd",
  "prototype_appearance_fixture.gd", "render_profile_support.gd"]
 var playtest := false
 var bakes := {}

 func _get_name() -> String:
  return "PrototypeSourceAssets"

 func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
  playtest = ProjectSettings.get_setting("application/run/main_scene") == "res://scenes/prototype_run.tscn"
  bakes.clear()
  if playtest:
   var boards := DirAccess.get_files_at(ACTS)
   for theme: String in preload("res://scripts/themes/theme_roster.gd").IDS:
    _include_bake("res://data/endless/themes.bake/" + theme + ".res")
    for board in boards:
     if board.ends_with(".tres"):
      _include_bake(ACTS.path_join(board.get_basename() + ".bake/" + theme + ".res"))
  # GLTFDocument reads the original bytes, including mesh extras and animation tracks.
  # The .gdignore prevents the editor from converting these to imported scenes.
  var models := "res://assets/models"
  for actor in DirAccess.get_directories_at(models):
   var directory := models.path_join(actor)
   for filename in DirAccess.get_files_at(directory):
    if filename.get_extension() in ["glb", "png"]:
     var source := directory.path_join(filename)
     add_file(source, FileAccess.get_file_as_bytes(source), false)

 func _include_bake(path: String) -> void:
  if bakes.has(path) or not FileAccess.file_exists(path): return
  bakes[path] = true
  for dependency in ResourceLoader.get_dependencies(path):
   var target := dependency.rsplit("::", true, 1)[-1]
   if target.begins_with(BANK): _include_bake(target)

 # Godot writes compressed resources (RSCC) in 4 KiB blocks. Each board loads
 # as a unit, so use one Zstd block to share repeated geometry across the Act.
 func _pack_board(data: PackedByteArray) -> PackedByteArray:
  var magic := "RSCC".to_ascii_buffer()
  if data.size() < 24 or data.slice(0, 4) != magic or data.slice(-4) != magic or data.decode_u32(4) != FileAccess.COMPRESSION_ZSTD:
   return data
  var block_size := data.decode_u32(8)
  var size := data.decode_u32(12)
  if block_size != 4096 or size <= block_size or size > 16 * 1024 * 1024: return data
  var blocks := 1 + floori(float(size) / block_size)
  var offset := 16 + 4 * blocks
  if offset >= data.size() - 4: return data
  var raw := PackedByteArray()
  for i in blocks:
   var end := offset + data.decode_u32(16 + 4 * i)
   if end > data.size() - 4: return data
   raw.append_array(data.slice(offset, end).decompress(block_size, FileAccess.COMPRESSION_ZSTD))
   offset = end
  if offset != data.size() - 4 or raw.size() != size: return data
  var compressed := raw.compress(FileAccess.COMPRESSION_ZSTD)
  if compressed.is_empty() or compressed.size() + 24 >= data.size(): return data
  var header := data.slice(0, 20)
  # RSCC stores floor(size / block_size) + 1 lengths, including an empty tail.
  header.encode_u32(8, size + 1)
  header.encode_u32(16, compressed.size())
  return header + compressed + magic

 func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
  if playtest and path.ends_with(".res") and path.contains(".bake/"):
   if bakes.has(path):
    if path.begins_with(BANK): return
    add_file(path, _pack_board(FileAccess.get_file_as_bytes(path)), false)
   skip()
   return
  if playtest and path.begins_with("res://tests/"):
   if path.get_file() not in CHECKS: skip()
   return
  if playtest and path.begins_with("res://experiments/") and path.ends_with(".png"):
   # Emerald Coast loads both swatch sets by name at runtime.
   if not path.match("res://experiments/emerald_coast_texture_*/swatches/*.png"): skip()
   return
  # Bake validation hashes original PNGs and the hardware print SVGs.
  # Keep those bytes alongside Godot's imported textures.
  if path.match("res://assets/textures/hardware/*.svg") or (path.begins_with("res://assets/") and path.ends_with(".png")):
   add_file(path, FileAccess.get_file_as_bytes(path), false)

func _enter_tree() -> void:
 exporter = SourceAssets.new()
 add_export_plugin(exporter)

func _exit_tree() -> void:
 remove_export_plugin(exporter)
