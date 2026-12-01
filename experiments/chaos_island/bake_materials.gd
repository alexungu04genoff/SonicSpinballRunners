extends SceneTree
## Render the three aligned maps of each Chaos Island surface in Compatibility.
const NAMES := ["rope_basalt", "vault_paving", "cut_masonry", "ash_binding", "ledge_coping", "column_face", "rail_ceramic", "contact_guard", "weathered_stone"]
const DIRECTORY := "res://assets/textures/chaos_island/"

func _initialize() -> void:
 bake.call_deferred()

func bake() -> void:
 if RenderingServer.get_current_rendering_method() != "gl_compatibility" or DisplayServer.get_name() == "headless":
  push_error("Use graphical Compatibility for linear 8-bit texture authoring.")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(DIRECTORY)
 var viewport := SubViewport.new()
 viewport.size = Vector2i(512,512)
 viewport.disable_3d = true
 root.add_child(viewport)
 var paint := ShaderMaterial.new()
 paint.shader = preload("res://experiments/chaos_island/paint.gdshader")
 var rect := ColorRect.new()
 rect.size = viewport.size
 rect.material = paint
 viewport.add_child(rect)
 for family in NAMES.size():
  paint.set_shader_parameter("family",family)
  var maps := 1 if family==8 else (3 if family>=6 else 2)
  for channel in maps:
   paint.set_shader_parameter("output_map",channel)
   viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
   await process_frame
   await RenderingServer.frame_post_draw
   var art := viewport.get_texture().get_image()
   art.convert(Image.FORMAT_RGB8)
   var path := DIRECTORY + str(NAMES[family]) + str(["","_normal","_response"][channel]) + ".png"
   if art.save_png(path) != OK:
    push_error("Could not write " + path)
    quit(1)
    return
 quit()
