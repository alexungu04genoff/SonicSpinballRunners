extends SceneTree
## Phase 2 albedo-only authoring, following the established Rooftop/Aquarium bake.
## Re-evaluates structural artwork at 2x resolution, then downsamples to the target.
const OUTPUT := "res://experiments/egg_fleet_texture_refined/"

func _initialize() -> void:
 call_deferred("run")

func run() -> void:
 if DisplayServer.get_name()=="headless":
  push_error("Albedo authoring requires the graphical renderer.")
  quit(1)
  return
 for screen in DisplayServer.get_screen_count():
  print("DISPLAY | ",screen," | ",DisplayServer.screen_get_position(screen))
 root.title="Egg Fleet - selected Phase 2 albedos"
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OUTPUT+"materials.json"))
 var viewport:=SubViewport.new()
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(viewport)
 var swatch:=ColorRect.new()
 viewport.add_child(swatch)
 var shader:=Shader.new()
 shader.code=FileAccess.get_file_as_string(OUTPUT+"albedo.gdshader")
 var material:=ShaderMaterial.new()
 material.shader=shader
 swatch.material=material
 var preview:=TextureRect.new()
 preview.texture=viewport.get_texture()
 preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 preview.size=Vector2(640,360)
 preview.position=Vector2(30,30)
 root.add_child(preview)
 var only:=""
 var red_structure := "--red-structure" in OS.get_cmdline_user_args()
 material.set_shader_parameter("red_structure", red_structure)
 for argument in OS.get_cmdline_user_args():
  if argument.begins_with("--only="):only=argument.trim_prefix("--only=")
 for entry:Dictionary in manifest.materials:
  var id:String=entry.id
  if not only.is_empty() and not id in only.split(","):continue
  if red_structure:
   if int(entry.item) not in [3, 4, 5]: continue
   id += "-red"
  var size:=Vector2i(int(entry.size[0]),int(entry.size[1]))
  viewport.size=size*2
  swatch.size=Vector2(viewport.size)
  material.set_shader_parameter("item",int(entry.item))
  for frame in 3:await process_frame
  await RenderingServer.frame_post_draw
  var picture:=viewport.get_texture().get_image()
  picture.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
  picture.convert(Image.FORMAT_RGB8)
  if picture.save_png(OUTPUT+id+".png")!=OK:
   push_error("Could not save "+id)
   quit(1)
   return
  print("ALBEDO | ",id," | ",size)
 print("Albedos generated. No material maps or original sketches modified.")
 viewport.queue_free()
 quit()
