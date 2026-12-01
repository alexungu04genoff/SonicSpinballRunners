extends SceneTree
## Additional Phase 1 albedo ideas. Writes only D/E PNGs in this directory.
const OUTPUT := "res://experiments/egg_fleet_texture_choices/round2/"

func _initialize() -> void:
 call_deferred("run")

func run() -> void:
 if DisplayServer.get_name() == "headless":
  push_error("Use a graphical renderer for albedo generation.")
  quit(1)
  return
 for screen in DisplayServer.get_screen_count():
  print("DISPLAY | ",screen," | ",DisplayServer.screen_get_position(screen))
 root.title="Egg Fleet - additional Phase 1 choices"
 var viewport:=SubViewport.new()
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(viewport)
 var swatch:=ColorRect.new()
 viewport.add_child(swatch)
 var shader:=Shader.new()
 shader.code=FileAccess.get_file_as_string(OUTPUT+"patterns.gdshader")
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
 for argument in OS.get_cmdline_user_args():
  if argument.begins_with("--only="):only=argument.trim_prefix("--only=")
 for item in range(1,16):
  for option in 2:
   var id:String=str(item)+["D","E"][option]
   if not only.is_empty() and not id in only.split(","):continue
   var size:=Vector2i(384,384)
   if item in [2,4,6,8,13]:size=Vector2i(512,128)
   elif item in [3,9,11]:size=Vector2i(512,256)
   elif item in [7,10]:size=Vector2i(256,512)
   elif item==15:size=Vector2i(512,192) if option==0 else Vector2i(192,512)
   viewport.size=size
   swatch.size=Vector2(size)
   material.set_shader_parameter("item",item)
   material.set_shader_parameter("option",option)
   for frame in 3:await process_frame
   await RenderingServer.frame_post_draw
   if viewport.get_texture().get_image().save_png(OUTPUT+id+".png")!=OK:
    push_error("Could not save "+id)
    quit(1)
    return
   print("ALBEDO | ",id)
 print("Additional Phase 1 albedo generation complete. Original A/B artwork preserved.")
 viewport.queue_free()
 quit()
