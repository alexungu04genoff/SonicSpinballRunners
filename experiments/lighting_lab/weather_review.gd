extends SceneTree
## Matched Prototype captures and warmed, stationary-camera timings.
const Weather := preload("res://scripts/atmosphere/weather.gd")
const OUT := "res://test-results/atmosphere-weather/"
var game: Node
var zone: String
var backdrop: Node
var base: Dictionary
var views: Array[Viewport] = []

func _initialize() -> void:
 run.call_deferred()

func frames(count: int) -> void:
 for i in count: await process_frame

func apply_case(id: String) -> void:
 var values := base.duplicate()
 for spec: Array in Weather.FIELDS:
  var key: String = spec[1]
  values[key] = 1.0 if id == "stack" or id == key.get_slice("/", 1) else 0.0
 backdrop.atmosphere.values = values
 Weather.apply_surface(backdrop.camera, values)
 game._last_atmosphere_blend = Vector3(-1,-1,-1)
 game._blend_lighting(0,0,0.0)

func still_time(value: float) -> void:
 for camera: Camera3D in [game.presentation.camera, backdrop.camera]:
  var quad: MeshInstance3D = camera.get_node_or_null("WeatherSurface")
  if quad != null: quad.material_override.set_shader_parameter("still_time", value)
 var air: CanvasLayer = game._composite_view.get_node_or_null("WeatherAir")
 if air != null: air.material.set_shader_parameter("still_time", value)

func photograph(id: String) -> void:
 apply_case(id)
 var camera: Camera3D = game.presentation.camera
 var point: Vector2 = Vector2(game.view.size)*.5
 var center: Vector3 = Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(point),camera.project_ray_normal(point))
 var t := 3.8
 if id == "ship": t = fposmod(center.x-4.0,8.0)/.55
 if id == "birds": t = fposmod(center.x-2.15,4.3)/.44
 still_time(t)
 if id == "thunder":
  game._composite_view.get_node("WeatherAir").material.set_shader_parameter("flash",.91)
 await frames(4)
 await RenderingServer.frame_post_draw
 var path := OUT.path_join(zone).path_join(id + ".png")
 var error := root.get_texture().get_image().save_png(path)
 if error != OK: push_error("Weather capture failed: " + path)

func median(values: Array) -> float:
 values.sort()
 return (float(values[(values.size()-1)/2])+float(values[values.size()/2]))*.5

func measure(id: String) -> Dictionary:
 apply_case(id)
 still_time(-1.0)
 await frames(8)
 var wall := []
 var render_cpu := []
 var render_gpu := []
 var begin := Time.get_unix_time_from_system()
 var previous := Time.get_ticks_usec()
 var storm := id in ["thunder","stack"]
 var heard_rumble := false
 var air = game._composite_view.get_node_or_null("WeatherAir")
 if storm:
  air.process_mode = Node.PROCESS_MODE_ALWAYS
  air.lightning()
 while wall.size() < 30 or Time.get_unix_time_from_system()-begin < (3.6 if storm else 1.2):
  await process_frame
  if storm and air.rumble.playing: heard_rumble = true
  var now := Time.get_ticks_usec()
  wall.append((now-previous)/1000.0)
  previous = now
  var cpu := 0.0
  var gpu := 0.0
  for view: Viewport in views:
   cpu += RenderingServer.viewport_get_measured_render_time_cpu(view.get_viewport_rid())
   gpu += RenderingServer.viewport_get_measured_render_time_gpu(view.get_viewport_rid())
  render_cpu.append(cpu)
  render_gpu.append(gpu)
 return {"case":id,"start":begin,"end":Time.get_unix_time_from_system(),"frames":wall.size(),
  "frame_ms":median(wall),"viewport_cpu_ms":median(render_cpu),"viewport_gpu_ms":median(render_gpu),"rumble_played":heard_rumble}

func run() -> void:
 for argument in OS.get_cmdline_user_args():
  if argument.begins_with("--theme="): zone = argument.trim_prefix("--theme=")
 if zone.is_empty() or DisplayServer.get_name() == "headless":
  push_error("Use a graphical renderer and specify a theme.")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(OUT.path_join(zone))
 var session = load("res://scenes/prototype_run.tscn").instantiate()
 root.add_child(session)
 current_scene = session
 var deadline := Time.get_ticks_msec()+180000
 while not is_instance_valid(session.game) or not session.game.started:
  if Time.get_ticks_msec()>deadline:
   push_error("Prototype did not start")
   quit(1)
   return
  await process_frame
 game = session.game
 backdrop = game.backgrounds[0].layer
 base = backdrop.atmosphere.values.duplicate(true)
 paused = true
 game.hud.hide()
 session.overlay.hide()
 Engine.max_fps = 0
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 views.assign([backdrop.view,game.view,game._composite_view])
 for view in views: RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(),true)
 await frames(18)
 var cases := ["off"]
 for spec: Array in Weather.FIELDS: cases.append(str(spec[1]).get_slice("/",1))
 cases.append("stack")
 if "--refresh-storm" in OS.get_cmdline_user_args():
  for id: String in ["thunder","stack"]: await photograph(id)
 else:
  for id: String in cases: await photograph(id)
 print("WEATHER CAPTURES | ",zone)
 var timings := []
 if "--profile-effects" in OS.get_cmdline_user_args():
  for i in cases.size():
   if i > 0 and i%5 == 0: timings.append(await measure("off"))
   timings.append(await measure(cases[i]))
 else:
  for id: String in ["off","stack","off"]: timings.append(await measure(id))
 var file := FileAccess.open(OUT.path_join(zone).path_join("timings.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify({"theme":zone,"world":str(game.view.size),"output":str(root.size),
  "retro":game.retro_filter.display_name(),"gpu":RenderingServer.get_video_adapter_name(),"timings":timings},"  "))
 file.close()
 print("WEATHER REVIEW COMPLETE | ",zone)
 quit()
