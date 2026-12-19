extends SceneTree
## Offline image authoring. This does not bake Acts or run a capture/test suite.
const ROOT := "res://experiments/dreamcast_texture_pass/"
const OUTPUT := "res://assets/textures/dreamcast/"
const REVIEW_OUTPUT := "res://test-results/dreamcast-texture-review/all-pairs/native-size/"

func _initialize() -> void:
 call_deferred("generate")

func generate() -> void:
 if DisplayServer.get_name() == "headless":
  push_error("Texture authoring requires the graphical renderer.")
  quit(1)
  return
 root.title = "Dreamcast texture artwork"
 for screen in DisplayServer.get_screen_count():
  print("DISPLAY | ", screen, " | ", DisplayServer.screen_get_position(screen))
 var entries: Array = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "materials.json"))
 var viewport := SubViewport.new()
 viewport.transparent_bg = true
 viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 root.add_child(viewport)
 var swatch := ColorRect.new()
 viewport.add_child(swatch)
 var shader := Shader.new()
 shader.code = FileAccess.get_file_as_string(ROOT + "albedo.gdshader")
 var material := ShaderMaterial.new()
 material.shader = shader
 swatch.material = material
 var preview := TextureRect.new()
 preview.texture = viewport.get_texture()
 preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 preview.size = Vector2(640, 400)
 preview.position = Vector2(20, 20)
 root.add_child(preview)
 var only := PackedStringArray()
 var size_study := "--size-study" in OS.get_cmdline_user_args()
 for argument in OS.get_cmdline_user_args():
  if argument.begins_with("--only="): only = argument.trim_prefix("--only=").split(",")
 for entry: Dictionary in entries:
  if not only.is_empty() and entry.theme not in only and entry.source not in only: continue
  var source := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/" + str(entry.source)))
  if source == null or source.is_empty():
   push_error("Missing texture source: " + str(entry.source))
   quit(1)
   return
  var design_size := Vector2i(int(entry.size[0]), int(entry.size[1]))
  var size := design_size
  if size_study:
   # Green Hill uses its original-size artwork. Shared maps have no source bitmap.
   if entry.theme == "green_hill": continue
   size = design_size * 2 if entry.get("neutral", false) else source.get_size()
   if size == design_size: continue
  viewport.size = size * 2
  swatch.size = Vector2(viewport.size)
  material.set_shader_parameter("source_texture", ImageTexture.create_from_image(source))
  material.set_shader_parameter("material_kind", int(entry.kind))
  material.set_shader_parameter("variant", int(entry.get("variant", 0)))
  material.set_shader_parameter("neutral", bool(entry.get("neutral", false)))
  material.set_shader_parameter("tile_size", Vector2(design_size))
  for frame in 3: await process_frame
  await RenderingServer.frame_post_draw
  var result := viewport.get_texture().get_image()
  result.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
  result.convert(Image.FORMAT_RGBA8 if source.detect_alpha() != Image.ALPHA_NONE else Image.FORMAT_RGB8)
  var target := (REVIEW_OUTPUT if size_study else OUTPUT) + str(entry.get("output", entry.source))
  DirAccess.make_dir_recursive_absolute(target.get_base_dir())
  if result.save_png(target) != OK:
   push_error("Cannot save " + target)
   quit(1)
   return
  print("TEXTURE | ", target, " | ", size)
 print("Texture artwork generated. Original images, lighting and CRT unchanged.")
 quit()
