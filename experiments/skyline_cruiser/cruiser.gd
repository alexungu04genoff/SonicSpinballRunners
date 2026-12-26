extends Control
## An isolated presentation of the authored board, with no active pinball simulation.
const Path = preload("res://experiments/skyline_cruiser/camera_path.gd")
const Themes = preload("res://scripts/themes/theme_registry.gd")
const Weather = preload("res://scripts/atmosphere/weather.gd")
const ACT := "res://data/acts/Demo Skyline.tres"
const SUNSETS := {"green_hill": "GH2", "rooftop_run": "empire_city"}

var theme_id := "green_hill"
var has_froggy := false
var elapsed := 0.0
var stopped := false
var document: Resource
var runtime: Dictionary
var presentation := preload("res://scripts/themes/themed_presentation.gd").new()
var spot := preload("res://scripts/decor/fishing_spot.gd").new()
var atmosphere := preload("res://scripts/atmosphere/runtime.gd").new()
var retro := preload("res://scripts/retro/retro_filter.gd").new()
var view := SubViewport.new()
var models := Node.new()

func _ready() -> void:
 Engine.max_fps = 60
 get_window().title = "Pocket Arcade · Skyline Cruiser"
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--theme=") and arg.trim_prefix("--theme=") in Themes.IDS:
   theme_id = arg.trim_prefix("--theme=")
  if arg == "--froggy": has_froggy = true
 var container := SubViewportContainer.new()
 add_child(container)
 container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 container.stretch = true
 container.mouse_filter = Control.MOUSE_FILTER_IGNORE
 view.own_world_3d = true
 preload("res://scripts/rendering_options.gd").register_view(view)
 container.add_child(view)
 view.add_child(presentation)
 presentation.add_child(spot)
 add_child(retro)
 var error := _build_board()
 if not error.is_empty():
  push_error(error)
  set_process(false)
  get_tree().quit(1)
  return
 set_froggy(has_froggy)
 _light_board()
 retro.attach(container, view)
 RenderingServer.frame_post_draw.connect(_report_ready, CONNECT_ONE_SHOT)

func _report_ready() -> void:
 print("Skyline Cruiser · %s · %s · %s" % [theme_id, "Fishing" if has_froggy else "Sunset", retro.display_name()])

func _build_board() -> String:
 var loaded := preload("res://scripts/act_editor/act_geometry.gd").load_document(ACT)
 if loaded.document == null: return loaded.error
 document = loaded.document
 # The standard visual builder needs the authored bodies as data. Keep them
 # outside the scene tree so no input, collision or scoring callbacks run.
 var tuning := PhysicsTuning.new()
 var controls := PlaygroundInput.new()
 var ball := PlaygroundBall.new()
 var rings := RingField.new()
 for model in [tuning, controls, ball, rings]:
  models.add_child(model)
 ball.tuning = tuning
 ball.controls = controls
 runtime = AuthoredActRuntimeCompiler.compile(document, tuning, controls, ball)
 if not runtime.error.is_empty(): return runtime.error
 models.add_child(runtime.root)
 rings.ball = ball
 rings.tuning = tuning
 rings.rings = RingField.document_records(document, "skyline")
 rings.ring_radius = document.cell_size * preload("res://scripts/act_dimensions.gd").RING_RADIUS_CELLS
 presentation.ball = ball
 presentation.ring_field = rings
 presentation.flippers = runtime.flippers
 # The side view shows the entire arc. Match the spacing of the adjacent hill.
 presentation.loop_marker_count = 13
 # Leave the ring silhouettes clear of the near rim throughout the side pan.
 presentation.loop_marker_inset_cells = 0.2
 presentation.set_theme_definition(Themes.create(theme_id))
 presentation.build_authored(runtime, PlayfieldData.from_authored(document, runtime).bounds, document.cell_size)
 presentation.set_process(false)
 # Stand toruses upright before the first tick, even when opened for a paused still.
 presentation.ring_spin_phase = PI * 0.5
 presentation._spin_rings(0.0)
 presentation.ball_visual.hide()
 presentation.camera.projection = Camera3D.PROJECTION_PERSPECTIVE
 return ""

func _exit_tree() -> void:
 models.free()

func _light_board() -> void:
 var variants := preload("res://scripts/atmosphere/variants.gd").new()
 var recipe := variants.choose(theme_id, 0, 0, SUNSETS.get(theme_id, "default"), true)
 # Aim the sunset along this camera's sightline on a private copy of the look.
 recipe.values["sun_pitch"] = -2.6
 recipe.values["sun_yaw"] = -105.0
 if theme_id == "green_hill":
  recipe.values.merge({
   "env/ambient_light_energy": 0.88, "env/ambient_light_color": Color("fff1ed"),
   "sky/sky_curve": 0.42, "sky/sun_angle_max": 6.0,
   "palette/ocean_deep": Color("904866"), "palette/ocean_wave": Color("d77668"),
   "palette/ocean_reflection": Color("ffc984"), "palette/ocean_sun_width": 0.135,
   "palette/ocean_sun_strength": 0.75
  }, true)
 var world := presentation._world_environment
 atmosphere.configure(theme_id, recipe, world.environment, presentation._key_light)
 world.environment = atmosphere.environment
 atmosphere.attach(presentation, true)
 preload("res://scripts/atmosphere/directional_fog.gd").apply(presentation.camera, atmosphere.values)
 Weather.apply_surface(presentation.camera, atmosphere.values, true)
 Weather.apply_air(view, atmosphere.values, false, true)

func set_froggy(enabled: bool) -> void:
 has_froggy = enabled
 spot.enter(document, runtime, Vector2.ZERO, presentation.theme_definition, enabled, false)
 seek(elapsed)

func seek(seconds: float) -> void:
 elapsed = fposmod(seconds, Path.PERIOD)
 Path.apply(presentation.camera, elapsed, spot.position, has_froggy)

func _process(delta: float) -> void:
 if stopped: return
 seek(elapsed + delta)
 presentation._spin_rings(delta)

func _unhandled_key_input(event: InputEvent) -> void:
 if not event.pressed or event.echo: return
 match event.keycode:
  KEY_SPACE: stopped = not stopped
  KEY_LEFT: seek(elapsed - 5.0)
  KEY_RIGHT: seek(elapsed + 5.0)
  KEY_HOME: seek(0.0)
  KEY_J: seek(Path.ARRIVE - 8.0)
  KEY_F: set_froggy(not has_froggy)
  KEY_ESCAPE: get_tree().quit()
