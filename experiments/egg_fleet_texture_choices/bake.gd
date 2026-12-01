extends SceneTree
## Phase 1 albedo sketches, following the Rooftop SubViewport-to-PNG workflow.
## No game scene, theme registration, original assets, or response maps are loaded.
const OUTPUT := "res://experiments/egg_fleet_texture_choices/"
const ITEMS := [1, 2, 3, 8, 9, 10, 11, 12, 13, 14, 15]

func _initialize() -> void:
 call_deferred("run")

func run() -> void:
 if DisplayServer.get_name() == "headless":
  push_error("Albedo generation requires the graphical renderer.")
  quit(1)
  return
 for screen in DisplayServer.get_screen_count():
  print("DISPLAY | ", screen, " | ", DisplayServer.screen_get_position(screen))
 root.title = "Egg Fleet - Phase 1 albedo sketches"
 var viewport := SubViewport.new()
 viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 root.add_child(viewport)
 var swatch := ColorRect.new()
 viewport.add_child(swatch)
 var shader := Shader.new()
 shader.code = FileAccess.get_file_as_string(OUTPUT + "patterns.gdshader")
 var material := ShaderMaterial.new()
 material.shader = shader
 swatch.material = material
 var preview := TextureRect.new()
 preview.texture = viewport.get_texture()
 preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 preview.size = Vector2(640, 360)
 preview.position = Vector2(30, 30)
 root.add_child(preview)
 var only := ""
 for argument in OS.get_cmdline_user_args():
  if argument.begins_with("--only="): only=argument.trim_prefix("--only=")
 for item in ITEMS:
  var size := Vector2i(384,384)
  if item in [2,8,13,15]: size=Vector2i(512,128)
  elif item in [3,9,11]: size=Vector2i(512,256)
  elif item==10: size=Vector2i(256,512)
  viewport.size=size
  swatch.size=Vector2(size)
  for option in 2:
   var id: String = str(item)+["A","B"][option]
   if not only.is_empty() and only != id: continue
   material.set_shader_parameter("item",item)
   material.set_shader_parameter("option",option)
   for frame in 3: await process_frame
   await RenderingServer.frame_post_draw
   var filename: String = id+".png"
   var result := viewport.get_texture().get_image().save_png(OUTPUT+filename)
   if result != OK:
    push_error("Could not save " + filename)
    quit(1)
    return
   print("ALBEDO | ",filename)
 print("Phase 1 albedo generation complete. Roles 4/5/6/7 reuse hull/deck/trim families.")
 viewport.queue_free()
 quit()
