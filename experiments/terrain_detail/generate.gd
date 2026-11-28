extends SceneTree
## Paint selected large playfield surfaces at their final resolution.
const TARGETS := [
 ["ice_cap/selected/1A.png", 1024], ["ice_cap/selected/5A.png", 1024],
 ["egg_fleet/selected/1B.png", 512], ["aquarium_park/selected/1-mixed-floor.png", 512]]

func _initialize() -> void:
 generate.call_deferred()

func generate() -> void:
 if DisplayServer.get_name() == "headless":
  push_error("Texture authoring needs a graphical renderer.")
  quit(1)
  return
 var out := "res://assets/textures/dreamcast/"
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--output="): out = arg.trim_prefix("--output=")
 var view := SubViewport.new()
 view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var brush := ShaderMaterial.new()
 brush.shader = preload("res://experiments/terrain_detail/paint.gdshader")
 var canvas := ColorRect.new()
 canvas.material = brush
 view.add_child(canvas)
 for i in TARGETS.size():
  var path: String = TARGETS[i][0]
  var size: int = TARGETS[i][1]
  if i != 2:
   var guide := Image.load_from_file(ProjectSettings.globalize_path("res://assets/textures/"+path))
   if guide == null or guide.is_empty():
    push_error("Cannot open the guide for "+path)
    quit(1)
    return
   brush.set_shader_parameter("guide",ImageTexture.create_from_image(guide))
  brush.set_shader_parameter("surface",i)
  view.size = Vector2i(size,size)*2
  canvas.size = Vector2(view.size)
  for frame in 3: await process_frame
  await RenderingServer.frame_post_draw
  var art := view.get_texture().get_image()
  art.resize(size,size,Image.INTERPOLATE_LANCZOS)
  art.convert(Image.FORMAT_RGB8)
  var dest := out.path_join(path)
  DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
  if art.save_png(dest) != OK:
   push_error("Cannot save "+dest)
   quit(1)
   return
  print("PAINTED | ",dest," | ", art.get_size())
 quit()
