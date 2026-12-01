extends SceneTree
## Matched real-Prototype evidence for backend diagnosis. No saved art/settings writes.
const Fixture := preload("res://tests/prototype_appearance_fixture.gd")
const Options := preload("res://scripts/rendering_options.gd")
const Weather := preload("res://scripts/atmosphere/weather.gd")
const Report := preload("res://tests/render_profile_support.gd")
const ACT := "res://data/acts/Experiments/atmosphere_review.tres"
var output := "res://test-results/backend"
var theme := "ice_cap"
var variant := "default"
var study := false
var profile := false
var low_power := false
var compare_response := false
var failures := 0
var checks := 0
var frames := []

func _initialize() -> void:
 Engine.time_scale = 0.0
 run.call_deferred()

func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(message)

func capture(fixture: RefCounted, label: String, section := 3) -> void:
 var g: Node = fixture.game
 var p: Node = g.presentation
 var bg: Node = g.backgrounds[0].layer
 p.table_bounds = Rect2(0, section * 600, 600, 600)
 p.overview_focus = Vector2(300, section * 600 + 300)
 p.overview_zoom = 1.0
 p.reset_camera()
 bg.follow(p.camera, g.view.size, 1.0)
 for i in 12: await process_frame
 await RenderingServer.frame_post_draw
 var path := label + ("-classic" if section == 3 else "-scoring") + ".png"
 check(root.get_texture().get_image().save_png(output.path_join(path)) == OK, "Save " + path)
 var env: Environment = p._world_environment.environment
 frames.append({"image": path, "state": fixture.state(), "sun_energy": p._key_light.light_energy,
  "sun_color": str(p._key_light.light_color), "sun_upward": p._key_light.global_basis.z.y,
  "sun_shadows": p._key_light.shadow_enabled, "exposure": env.tonemap_exposure,
  "tonemapper": env.tonemap_mode, "ambient_energy": env.ambient_light_energy,
  "ambient_color": str(env.ambient_light_color), "glow": env.glow_enabled,
  "fog": env.fog_enabled, "ssao": env.ssao_enabled,
  "retro": g.retro_filter.selected_effects.duplicate(), "world_size": str(g.view.size),
  "world_msaa": g.view.msaa_3d, "world_screen_space_aa": g.view.screen_space_aa,
  "world_scale": g.view.scaling_3d_scale,
  "composite_hdr_2d": g._composite_view.use_hdr_2d, "world_hdr_2d": g.view.use_hdr_2d})

func run() -> void:
 for arg: String in OS.get_cmdline_user_args():
  if arg.begins_with("--output="): output = arg.trim_prefix("--output=")
  if arg.begins_with("--theme="): theme = arg.trim_prefix("--theme=")
  if arg.begins_with("--variant="): variant = arg.trim_prefix("--variant=")
  if arg == "--ablation": study = true
  if arg == "--profile": profile = true
  if arg == "--low-power": low_power = true
  if arg == "--compare-response": compare_response = true
 check(DisplayServer.get_name() != "headless", "Capture requires real rendering")
 check(root.current_screen != DisplayServer.get_primary_screen(), "Launch on the non-primary monitor")
 print("BACKEND_DISPLAY ", root.current_screen, " ", DisplayServer.screen_get_position(root.current_screen))
 if failures: quit(1); return
 DirAccess.make_dir_recursive_absolute(output)
 root.gui_disable_input = true
 Options.settings_path = output.path_join("isolated-graphics.cfg")
 check(Options.update_quality(Options.preset("low") if low_power else Options.defaults(), false) == OK, "Isolated quality")
 check(Options.set_pixel_profile(0 if low_power else 4, 75 if low_power else 100, 0) == OK, "Matched pixels without unsupported FXAA")
 var f := Fixture.new()
 if not await f.open(self, ACT, theme, output, variant, "production"):
  check(false, f.error)
  await f.close()
  quit(1)
  return
 var g: Node = f.game
 var bg: Node = g.backgrounds[0].layer
 var atm: RefCounted = bg.atmosphere
 var env: Environment = g.presentation._world_environment.environment
 g.hud.hide()
 f.session.overlay.hide()
 g.presentation.set_camera_preset(TablePresentation.CameraPreset.WIDE_PINBALL)
 g.presentation.set_camera_follow(false)
 for cam: Camera3D in [g.presentation.camera, bg.camera]:
  Weather.apply_surface(cam, atm.values, true, cam == g.presentation.camera)
  var quad := cam.get_node_or_null("WeatherSurface")
  if quad: quad.material_override.set_shader_parameter("still_time", 4.0)
 Weather.apply_air(g._composite_view, atm.values, false, true)
 var air: CanvasLayer = g._composite_view.get_node_or_null("WeatherAir")
 if air: air.material.set_shader_parameter("still_time", 4.0)
 await capture(f, "production")
 await capture(f, "production", 2)
 g.retro_filter.set_effects([])
 await capture(f, "off")
 if compare_response:
  g.retro_filter.set_effects(g.retro_filter.settings.default_effects)
  await capture(f, "repeat")
  set_response(f, false)
  await capture(f, "uncorrected")
  await capture(f, "uncorrected", 2)
  set_response(f, true)
  await capture(f, "restored")
  g.retro_filter.set_effects([])
 if profile:
  g.retro_filter.set_effects(g.retro_filter.settings.default_effects)
  await measure_response(f)
 if study:
  var sun: DirectionalLight3D = g.presentation._key_light
  sun.shadow_enabled = false
  await capture(f, "no-shadows")
  sun.shadow_enabled = true
  var ao := env.ssao_enabled
  env.ssao_enabled = false
  await capture(f, "no-ssao")
  env.ssao_enabled = ao
  var glow := env.glow_enabled
  env.glow_enabled = false
  bg.environment.environment.glow_enabled = false
  await capture(f, "no-glow")
  env.glow_enabled = glow
  bg.environment.environment.glow_enabled = glow
  var exposure := env.tonemap_exposure
  env.tonemap_exposure = 1.0
  bg.environment.environment.tonemap_exposure = 1.0
  await capture(f, "unit-exposure")
  env.tonemap_exposure = exposure
  bg.environment.environment.tonemap_exposure = exposure
  var transform_values := {}
  for material: Material in atm.bindings.materials.values() + atm.bindings.scenery_materials.values():
   if not material is ShaderMaterial or transform_values.has(material): continue
   var saved := {}
   for key: String in ["atmosphere_hue", "atmosphere_saturation", "atmosphere_brightness", "atmosphere_ranges_enabled", "atmosphere_edge_adjustment", "atmosphere_edge_ranges_enabled"]:
    saved[key] = material.get_shader_parameter(key)
    var neutral: Variant = false if key.ends_with("enabled") else (0.0 if key.ends_with("hue") else 1.0)
    if key == "atmosphere_edge_adjustment": neutral = Vector3(0, 1, 1)
    material.set_shader_parameter(key, neutral)
   transform_values[material] = saved
  await capture(f, "no-transforms")
  for material: ShaderMaterial in transform_values:
   for key: String in transform_values[material]: material.set_shader_parameter(key, transform_values[material][key])
  atm.bindings.apply(0.0)
  await capture(f, "no-emission")
  atm.bindings.apply(float(atm.values.get("emission", 1.0)))
  for cam: Camera3D in [g.presentation.camera, bg.camera]:
   var surface := cam.get_node_or_null("WeatherSurface")
   if surface: surface.hide()
  await capture(f, "no-surface-weather")
  for cam: Camera3D in [g.presentation.camera, bg.camera]:
   var surface := cam.get_node_or_null("WeatherSurface")
   if surface: surface.show()
  var fog := env.fog_enabled
  env.fog_enabled = false
  bg.environment.environment.fog_enabled = false
  for cam: Camera3D in [g.presentation.camera, bg.camera]:
   for child in cam.get_children():
    if child is GeometryInstance3D: child.hide()
  if air: air.hide()
  await capture(f, "no-fog-weather")
  env.fog_enabled = fog
 check(f.still_current(), "Source/bake remained current")
 check(f.authority_error().is_empty(), f.authority_error())
 verify_lighting_blend(f)
 FileAccess.open(output.path_join("manifest.json"), FileAccess.WRITE).store_string(JSON.stringify({
  "complete": failures == 0, "checks": checks, "receipt": f.receipt, "quality": Options.quality(),
  "pixel_profile": Options.pixel_profile(), "frames": frames}, "  "))
 await f.close()
 print("BACKEND_CAPTURE_COMPLETE ", theme, " ", variant, " failures=", failures)
 quit(1 if failures else 0)

func verify_lighting_blend(fixture: RefCounted) -> void:
 var g: Node = fixture.game
 var atm: RefCounted = g.backgrounds[0].layer.atmosphere
 var original: Dictionary = atm.lighting.duplicate(true)
 var state: Dictionary = fixture.state()
 var incoming := {"values": atm.values.duplicate(true), "lighting": original.duplicate(true),
  "environment": atm.environment.duplicate()}
 incoming.environment.ambient_light_energy *= .5
 incoming.lighting.light_color = Color(.62, .8, 1)
 incoming.lighting.light_energy *= 1.4
 incoming.lighting.shadow_enabled = false
 # Exercise the actual production blend without building another Act or
 # changing the authored plan. Only the data read by _blend_lighting is needed.
 g.backgrounds[1] = {"layer": {"atmosphere": incoming}}
 for weight: float in [0.0, .25, .75, 1.0, .25, 0.0]:
  g._last_atmosphere_blend = Vector3(-1, -1, -1)
  g._blend_lighting(0, 1, weight)
  var light: DirectionalLight3D = g.presentation._key_light
  var environment: Environment = g.presentation._world_environment.environment
  var authored: Color = original.light_color.lerp(incoming.lighting.light_color, weight)
  var expected := authored
  if RenderingServer.get_current_rendering_method() == "gl_compatibility" and light.shadow_enabled:
   expected = preload("res://scripts/rendering/compatibility_lighting.gd").sun_color(environment,
    authored, light.light_energy, light.global_basis.z.y)
  check(light.light_color.is_equal_approx(expected), "Blend response uses the current authored inputs exactly once")
 check(atm.lighting == original, "Backend response never mutates authored lighting snapshots")
 check(fixture.state() == state, "Lighting response preserves camera and gameplay state")
 g.backgrounds.erase(1)
 g._last_atmosphere_blend = Vector3(-1, -1, -1)
 g._blend_lighting(0, 0, 0.0)

func measure_response(fixture: RefCounted) -> void:
 var g: Node = fixture.game
 var views: Array = root.find_children("*", "SubViewport", true, false)
 views.append(root)
 for view: Viewport in views: RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(), true)
 Engine.max_fps = 0
 DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
 var results := []
 for enabled in [false, true, true, false, false, true]:
  set_response(fixture, enabled)
  for frame in 90: await process_frame
  var gpu := []
  var cpu := []
  var wall := []
  var draws := []
  var previous := Time.get_ticks_usec()
  for frame in 240:
   await RenderingServer.frame_post_draw
   var now := Time.get_ticks_usec()
   wall.append((now - previous) / 1000.0)
   previous = now
   var gpu_ms := 0.0
   var cpu_ms := 0.0
   for view: Viewport in views:
    if view is SubViewport and view.render_target_update_mode == SubViewport.UPDATE_DISABLED: continue
    var rid := view.get_viewport_rid()
    gpu_ms += RenderingServer.viewport_get_measured_render_time_gpu(rid)
    cpu_ms += RenderingServer.viewport_get_measured_render_time_cpu(rid)
   gpu.append(gpu_ms)
   cpu.append(cpu_ms)
   draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
  results.append({"enabled": enabled, "gpu": Report.timing(gpu), "render_cpu": Report.timing(cpu),
   "frame": Report.timing(wall), "draw_calls_min": draws.min(), "draw_calls_max": draws.max()})
  print("BACKEND_PROFILE ", JSON.stringify(results[-1]))
 FileAccess.open(output.path_join("performance.json"), FileAccess.WRITE).store_string(JSON.stringify({
  "renderer": Report.metadata(), "state": fixture.state(), "quality": Options.quality(),
  "pixel_profile": Options.pixel_profile(), "samples": results}, "  "))

func set_response(fixture: RefCounted, enabled: bool) -> void:
 var g: Node = fixture.game
 var atm: RefCounted = g.backgrounds[0].layer.atmosphere
 var materials := {}
 for material: Material in atm.bindings.materials.values() + atm.bindings.scenery_materials.values():
  if material is ShaderMaterial: materials[material] = true
 for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
  if node.material_override is ShaderMaterial: materials[node.material_override] = true
 for material: ShaderMaterial in materials:
  material.set_shader_parameter("compatibility_color_response", enabled)
 var sun: DirectionalLight3D = g.presentation._key_light
 sun.light_color = atm.lighting.light_color
 if enabled:
  preload("res://scripts/rendering/compatibility_lighting.gd").apply(g.presentation._world_environment.environment,
   sun, atm.lighting.light_color)
