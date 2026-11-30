extends SceneTree
## Matched Prototype captures and warmed, stationary-camera timings.
const Weather := preload("res://scripts/atmosphere/weather.gd")
const OUT := "res://test-results/atmosphere-weather/"
const MOVIE_FPS := 24
var game: Node
var zone: String
var backdrop: Node
var base: Dictionary
var views: Array[Viewport] = []

func _initialize() -> void:
 run.call_deferred()

func frames(count: int) -> void:
 for i in count: await process_frame

func apply_case(id: String, overrides := {}) -> void:
 var values := base.duplicate()
 for spec: Array in Weather.FIELDS:
  var key: String = spec[1]
  values[key] = 1.0 if id in ["stack","custom_stack"] or id == key.get_slice("/", 1) else 0.0
  values[key+"/fade_seconds"] = 0.0
  if id == "custom_stack":
   values[key+"/frequency"] = 1.65
   values[key+"/size"] = 1.3
   values[key+"/variation"] = .8
   values[key+"/hue"] = -25.
   values[key+"/sparseness"] = .4
   values[key+"/opacity"] = .8
   values[key+"/falloff"] = 1.6
   values[key+"/fade_seconds"] = 2.
 values.merge(overrides,true)
 backdrop.atmosphere.values = values
 Weather.apply_surface(backdrop.camera, values, false, false)
 game._last_atmosphere_blend = Vector3(-1,-1,-1)
 game._blend_lighting(0,0,0.0)

func still_time(value: float) -> void:
 for camera: Camera3D in [game.presentation.camera, backdrop.camera]:
  var quad: MeshInstance3D = camera.get_node_or_null("WeatherSurface")
  if quad != null: quad.material_override.set_shader_parameter("still_time", value)
 var air: CanvasLayer = game._composite_view.get_node_or_null("WeatherAir")
 if air != null: air.material.set_shader_parameter("still_time", value)

func subject_time(id: String) -> float:
 var camera: Camera3D = game.presentation.camera
 var point: Vector2 = Vector2(game.view.size)*.5
 var center: Vector3 = Plane(Vector3.UP,0).intersects_ray(camera.project_ray_origin(point),camera.project_ray_normal(point))
 var t := 3.8
 if id == "ship": t = fposmod(center.x-4.0,8.0)/.55
 if id == "birds": t = fposmod(center.x-2.15,4.3)/.44
 return t

func photograph(id: String, overrides := {}, suffix := "") -> void:
 apply_case(id, overrides)
 var t := subject_time(id)
 still_time(t)
 if id == "thunder":
  game._composite_view.get_node("WeatherAir").material.set_shader_parameter("flash",.91)
 await frames(4)
 await RenderingServer.frame_post_draw
 var path := OUT.path_join(zone).path_join(id + suffix + ".png")
 var error := root.get_texture().get_image().save_png(path)
 if error != OK: push_error("Weather capture failed: " + path)

func record_movie(id: String, show_fade := false) -> void:
 var tuning := {}
 if show_fade: tuning = {"weather/leaves/hue":-25.,"weather/leaves/size":1.5,"weather/leaves/gust_fade":0.,"weather/leaves/fade_seconds":2.}
 apply_case(id,tuning)
 var directory := OUT.path_join(zone).path_join("motion")
 DirAccess.make_dir_recursive_absolute(directory)
 var name := id+"-fade" if show_fade else id
 var stream := FileAccess.open(directory.path_join(name + ".mjpg"),FileAccess.WRITE)
 if stream == null:
  push_error("Cannot write movie frames for " + id)
  quit(1)
  return
 var duration := 8 if id == "heat" else 4
 var start := subject_time(id)
 if id == "ship": start = fposmod(start-2.0,8.0/.55)
 if id == "birds": start = fposmod(start-2.0,4.3/.44)
 var air = game._composite_view.get_node_or_null("WeatherAir")
 if id == "thunder": air.material.set_shader_parameter("bolt_seed",73.0)
 for index in duration*MOVIE_FPS:
  var elapsed := float(index)/MOVIE_FPS
  if show_fade and index == MOVIE_FPS:
   tuning["weather/leaves/opacity"] = 0.0
   apply_case(id,tuning)
  if show_fade and index > MOVIE_FPS and air.get_node("WeatherFade").is_processing():
   air.get_node("WeatherFade")._process(1.0/MOVIE_FPS)
  still_time(start+elapsed)
  if id == "thunder":
   var age := elapsed-.5
   var flash := clampf(age/.08,0.,1.) if age < .08 else pow(clampf(1.-(age-.08)/.55,0.,1.),2.)
   air.material.set_shader_parameter("flash",flash)
  await process_frame
  await RenderingServer.frame_post_draw
  var frame := root.get_texture().get_image()
  frame.resize(480,338,Image.INTERPOLATE_BILINEAR)
  stream.store_buffer(frame.save_jpg_to_buffer(.92))
 stream.close()
 print("WEATHER MOVIE | ",zone," | ",id)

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
 var storm := id in ["thunder","stack","custom_stack"]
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
 if "--leaf-opacity" in OS.get_cmdline_user_args():
  var tuning := {"weather/leaves/hue":-25., "weather/leaves/size":1.65, "weather/leaves/gust_fade":0.0}
  await photograph("leaves",tuning,"-solid")
  tuning["weather/leaves/edge_opacity"] = .1
  await photograph("leaves",tuning,"-soft-edge")
  tuning["weather/leaves/center_opacity"] = .15
  tuning["weather/leaves/edge_opacity"] = 1.
  await photograph("leaves",tuning,"-soft-center")
  tuning["weather/leaves/center_opacity"] = 1.
  tuning["weather/leaves/screen_center_opacity"] = 0.
  await photograph("leaves",tuning,"-clear-screen")
  await record_movie("leaves",true)
  quit()
  return
 if "--refresh-puddles" in OS.get_cmdline_user_args():
  await photograph("ripples")
  await record_movie("ripples")
  await photograph("stack")
  if zone == "green_hill":
   await photograph("leaves", {"weather/leaves/hue":-25., "weather/leaves/size":1.35, "weather/leaves/variation":.8}, "-gold")
   await photograph("petals", {"weather/petals/sparseness":.85, "weather/petals/variation":.85}, "-sparse")
 elif "--movies" in OS.get_cmdline_user_args():
  for id: String in cases:
   await photograph(id)
   if id not in ["off","stack"]: await record_movie(id)
 elif "--refresh-storm" in OS.get_cmdline_user_args():
  for id: String in ["thunder","stack"]: await photograph(id)
 elif "--benchmark-only" not in OS.get_cmdline_user_args():
  for id: String in cases: await photograph(id)
 if "--benchmark-only" not in OS.get_cmdline_user_args(): print("WEATHER CAPTURES | ",zone)
 var timings := []
 if "--profile-effects" in OS.get_cmdline_user_args():
  for i in cases.size():
   if i > 0 and i%5 == 0: timings.append(await measure("off"))
   timings.append(await measure(cases[i]))
 else:
  for id: String in ["off","stack","off"]: timings.append(await measure(id))
 if "--benchmark-only" in OS.get_cmdline_user_args():
  timings.append(await measure("custom_stack"))
  timings.append(await measure("off"))
 var file := FileAccess.open(OUT.path_join(zone).path_join("timings.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify({"theme":zone,"world":str(game.view.size),"output":str(root.size),
  "retro":game.retro_filter.display_name(),"gpu":RenderingServer.get_video_adapter_name(),"timings":timings},"  "))
 file.close()
 print("WEATHER REVIEW COMPLETE | ",zone)
 quit()
