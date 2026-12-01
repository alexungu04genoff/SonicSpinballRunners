extends SceneTree
## Review saved manual appearances through the same baked Act and production Retro renderer.
const Fixture := preload("res://tests/prototype_appearance_fixture.gd")
const Variants := preload("res://scripts/atmosphere/variants.gd")
const ACT := "res://data/acts/Experiments/atmosphere_review.tres"
const OUT := "res://test-results/crisis-city/atmosphere-expansion/"
const IDS := ["default","westopolis","sunset_heights","after_the_sirens","ashfall_morning","null_space","chaotic_inferno"]
const WEIGHTS := [40,14,14,12,9,6,5]

func _initialize() -> void:
 Engine.time_scale = 0.0
 run.call_deferred()

func run() -> void:
 if root.current_screen == DisplayServer.get_primary_screen() and DisplayServer.get_screen_count() > 1:
  push_error("Use the secondary display for the Crisis City review.")
  quit(1)
  return
 var catalog := Variants.new()
 var records := catalog.read("crisis_city")
 if not catalog.error.is_empty() or records.size() != IDS.size():
  push_error("Invalid saved catalog: "+catalog.error)
  quit(1)
  return
 var options := preload("res://scripts/rendering_options.gd")
 var low_power := "--graphics-profile=low" in OS.get_cmdline_user_args()
 var output := OUT.path_join("low-power") if low_power else OUT
 DirAccess.make_dir_recursive_absolute(output)
 options.settings_path = output.path_join("graphics.cfg")
 if not low_power: options.set_pixel_profile(4,100)
 var selected := PackedStringArray(IDS)
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--appearance="): selected = arg.trim_prefix("--appearance=").split(",")
 for i in IDS.size():
  var id: String = IDS[i]
  var variant := catalog.choose("crisis_city",18,0,id)
  if variant.id != id or variant.weight != WEIGHTS[i] or variant.enabled != (i == 0):
   push_error("Incorrect manual selection or rotation: "+id)
   quit(1)
   return
  if id not in selected: continue
  var folder := output.path_join(id)
  DirAccess.make_dir_recursive_absolute(folder)
  var fixture := Fixture.new()
  Engine.time_scale = 0.0
  if not await fixture.open(self,ACT,"crisis_city",folder,id,"production"):
   push_error(fixture.error)
   await fixture.close()
   quit(1)
   return
  if fixture.receipt.atmosphere.id != id or fixture.receipt.atmosphere.values != variant.values:
   push_error("Prototype loaded the wrong saved appearance: "+id)
   quit(1)
   return
  var game := fixture.game
  var p: Node3D = game.presentation
  if is_instance_valid(game.ball.launch_tube):
   game.ball.launch_tube.detach()
   game.ball.freeze = true
   game._update_hud(0)
  var views := {}
  for label: String in ["A","B","C"]:
   var target := Vector2(290.6235,2287.805) if label=="A" else Vector2(232.5386,1385.609)
   if label=="C": target = Vector2(290.6235,1087.805)
   game.ball.position = target
   p.set_camera_preset(TablePresentation.CameraPreset.REAL_PINBALL if label=="A" else TablePresentation.CameraPreset.WIDE_PINBALL)
   p.camera_settings.zoom = .6 if label=="C" else 1.0
   p.set_camera_follow(label!="C")
   if label=="C":
    var bounds: Rect2 = game.active.document.terrain_bounds()
    p.overview_focus = Vector2(bounds.get_center().x,bounds.size.y*.49)
    p.overview_zoom = 1.14
   p.reset_camera(target)
   p._process(0.0)
   if label=="C":
    var focus: Vector3 = p.map_point(p.overview_focus)
    p.camera.position = focus + Vector3(-5.3,4.35,9.7)
    p.camera.look_at(focus+Vector3(1.8,-.25,-3.3),Vector3.UP)
    p.camera.fov = 69.0
   game._process(0.0)
   for frame in 12: await process_frame
   await RenderingServer.frame_post_draw
   if root.get_texture().get_image().save_png(folder.path_join(label+".png")) != OK:
    push_error("Capture failed for "+id+"/"+label)
    quit(1)
    return
   views[label] = {"target":str(target),"transform":str(p.camera.global_transform),"fov":p.camera.fov}
  # Run real weather timers, native surface motion and the air layer with a fixed camera.
  var air: Node = game._composite_view.get_node_or_null("WeatherAir")
  for fade: Node in root.find_children("WeatherFade","",true,false):
   fade.process_mode = Node.PROCESS_MODE_ALWAYS
  if is_instance_valid(air): air.process_mode = Node.PROCESS_MODE_ALWAYS
  Engine.time_scale = 1.0
  var strip := []
  var offsets := []
  var start := Time.get_ticks_msec()
  for frame in 14:
   await create_timer(.30,true,false,true).timeout
   await RenderingServer.frame_post_draw
   var im := root.get_texture().get_image()
   im.resize(480,320,Image.INTERPOLATE_LANCZOS)
   strip.append(im)
   offsets.append(Time.get_ticks_msec()-start)
  var motion := Image.create_empty(480*7,320*2,false,strip[0].get_format())
  for i_frame in strip.size():
   motion.blit_rect(strip[i_frame],Rect2i(0,0,480,320),Vector2i((i_frame%7)*480,(i_frame/7)*320))
  if motion.save_png(folder.path_join("motion.png")) != OK:
   push_error("Motion capture failed for "+id)
   quit(1)
   return
  var manifest := fixture.receipt.duplicate(true)
  manifest["pixel_profile"] = options.pixel_profile()
  if is_instance_valid(air):
   var controller := air.get_node_or_null("WeatherFade")
   if controller != null:
    manifest["weather_clock"] = controller.clock
    manifest["air_effects"] = controller.current.duplicate()
   manifest["thunder_timer"] = is_instance_valid(air.interval)
   manifest["thunder_audio"] = is_instance_valid(air.rumble) and air.rumble.stream != null
  var wet_surface := p.camera.get_node_or_null("WeatherSurface") as MeshInstance3D
  if wet_surface != null and wet_surface.material_override is ShaderMaterial:
   manifest["surface_shader"] = wet_surface.material_override.shader.resource_path
  manifest["views"] = views
  manifest["motion_milliseconds"] = offsets
  manifest["weather_layers"] = root.find_children("WeatherFade","",true,false).size()
  var file := FileAccess.open(folder.path_join("manifest.json"),FileAccess.WRITE)
  file.store_string(JSON.stringify(manifest,"  "))
  file.close()
  await fixture.close()
  paused = false
  print("APPEARANCE_REVIEW | ",id," | A B C and motion")
 print("EXPANSION_REVIEW_COMPLETE")
 quit()
