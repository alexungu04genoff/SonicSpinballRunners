extends SceneTree
## Native fullscreen views of the actual baked Prototype, not a prop mockup.
const OUT := "res://test-results/atmosphere-showcase/"
var label := "review"

func _initialize() -> void:
 run.call_deferred()

func shot(name: String) -> void:
 for frame in 8: await process_frame
 await RenderingServer.frame_post_draw
 var result := root.get_texture().get_image().save_png(OUT+label+"-"+name+".png")
 if result != OK: push_error("Screenshot failed: "+name)

func run() -> void:
 for arg: String in OS.get_cmdline_user_args():
  if arg.begins_with("--label="): label = arg.trim_prefix("--label=")
 var session = load("res://scenes/prototype_run.tscn").instantiate()
 session.settings_path = "user://atmosphere-showcase-review.cfg"
 root.add_child(session)
 session.run_configuration.single_act_use_bakes = true
 current_scene = session
 var deadline := Time.get_ticks_msec()+180000
 while not is_instance_valid(session.game) or not session.game.started:
  if Time.get_ticks_msec()>deadline:
   push_error("Review Act did not start")
   quit(1)
   return
  await process_frame
 var game = session.game
 var p = game.presentation
 print("REVIEW_LOADED | ",game.active.plan.theme,"/",game.active.plan.atmosphere.id," | ",root.size)
 game.hud.hide()
 session.overlay.hide()
 game.fps_label.hide()
 paused = true
 session.set_process(false)
 for camera: Camera3D in [p.camera,game.backgrounds[0].layer.camera]:
  var weather = camera.get_node_or_null("WeatherSurface")
  if weather != null: weather.material_override.set_shader_parameter("still_time",4.0)
 var air = game._composite_view.get_node_or_null("WeatherAir")
 if air != null: air.material.set_shader_parameter("still_time",4.0)
 p.set_camera_preset(TablePresentation.CameraPreset.WIDE_PINBALL)
 p.set_camera_follow(false)
 # Fit one familiar court, keeping the normal camera angle and full scenery.
 var original_bounds: Rect2 = p.table_bounds
 for section in 4:
  p.table_bounds = Rect2(0,section*600,600,600)
  p.overview_focus = Vector2(300,section*600+300)
  p.overview_zoom = 1.0
  p.reset_camera()
  await shot(["traversal","routing","scoring","classic"][section])
 p.table_bounds = original_bounds
 p.overview_focus = original_bounds.get_center()
 p.set_camera_preset(TablePresentation.CameraPreset.TOP_DOWN)
 p.reset_camera()
 await shot("overview")
 print("REVIEW_COMPLETE | ",label," | 4 courts + whole Act")
 quit()
