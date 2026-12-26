extends SceneTree
## Offline board study. Run from the Spinball project so the Act renderer,
## models and atmosphere controls are available without shipping them in Felix.
const Registry = preload("res://scripts/themes/theme_registry.gd")
const Presentation = preload("res://scripts/themes/themed_presentation.gd")
const Runtime = preload("res://scripts/atmosphere/runtime.gd")
const Fog = preload("res://scripts/atmosphere/directional_fog.gd")
const Weather = preload("res://scripts/atmosphere/weather.gd")
const Lights = preload("rooftop_lighting.gd")
const Route = preload("board_route.gd")
const CATALOGUE := "res://experiments/pocket_arcade/godot/catalog.json"
const SECONDS := 60
const FPS := 30
const OVERLAP := 45
var output := ""
var args := OS.get_cmdline_user_args()

func _initialize() -> void:
	_review.call_deferred()

func _review() -> void:
	var headless := DisplayServer.get_name() == "headless"
	if not headless and DisplayServer.window_get_current_screen() == DisplayServer.get_primary_screen():
		push_error("Run visual checks on the second monitor.")
		quit(1)
		return
	output = OS.get_environment("POCKET_REVIEW")
	if output.is_empty():
		output = ProjectSettings.globalize_path("res://test-results/pocket-arcade/board")
	if not headless and DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(1)
		return
	var starters: Array = JSON.parse_string(FileAccess.get_file_as_string(CATALOGUE)).starters
	var deck: Array = starters[2 if "--double-loop" in args else 0].ids
	var catalogue := Lights.Variants.new()
	var count := 0
	for theme: String in Registry.IDS:
		var records := catalogue.authored_records(theme)
		if not catalogue.error.is_empty():
			push_error(theme + ": " + catalogue.error)
			quit(1)
			return
		for record in records:
			var before := record.duplicate(true)
			var preset := Lights.for_background(record) if theme == Lights.THEME else record.duplicate(true)
			if record != before or not Lights.Variants._valid_values(theme, preset.values):
				push_error("Invalid board atmosphere " + theme + "/" + record.id)
				quit(1)
				return
			count += 1
			if headless:
				continue
			var key: String = theme + "_" + record.id
			var selected: bool = key in args or ("--zones" in args and record.id == "default") or (
				"--rooftop" in args and theme == Lights.THEME) or (args.is_empty() and key == "rooftop_run_default")
			if selected and not await _capture(theme, preset, deck, key):
				push_error("Could not capture " + key)
				quit(1)
				return
	print("Checked %d authored atmospheres across %d themes." % [count, Registry.IDS.size()])
	quit()

func _capture(theme: String, preset: Dictionary, deck: Array, key: String) -> bool:
	seed(18)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.size = Vector2i(1440, 822)
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var p := Presentation.new()
	view.add_child(p)
	p.set_process(false)
	var zone := Registry.create(theme)
	p.set_theme_definition(zone)
	p._initialize_terrain_skin()
	p._world_environment = WorldEnvironment.new()
	p._world_environment.environment = Environment.new()
	# Themes such as Egg Fleet inherit the shared TablePresentation lighting.
	var world := p._world_environment.environment
	world.background_mode = Environment.BG_COLOR
	world.background_color = Color("08121e")
	world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.ambient_light_color = Color("a6d1ed")
	world.ambient_light_energy = .45
	p.add_child(p._world_environment)
	p._key_light = DirectionalLight3D.new()
	p._key_light.rotation_degrees = Vector3(-50, -30, 0)
	p._key_light.light_energy = 1.15
	p.add_child(p._key_light)
	p.table_bounds = Rect2(-700, -1130, 1400, 1200)
	zone.configure_environment(p)
	if theme == Lights.THEME:
		await _skyline(p.scenery_root, zone)
	else:
		await zone.build_background(p)
	var route := Route.new()
	if not await route.build(p, deck):
		view.free()
		return false
	var atmosphere := Runtime.new()
	atmosphere.configure(theme, preset, p._world_environment.environment, p._key_light)
	p._world_environment.environment = atmosphere.environment
	atmosphere.attach(p.scenery_root, true, true)
	atmosphere.attach(p.terrain_root)
	p.camera = Camera3D.new()
	p.add_child(p.camera)
	p.camera.fov = 43
	Fog.apply(p.camera, atmosphere.values)
	Weather.apply_surface(p.camera, atmosphere.values)
	Weather.apply_air(view, atmosphere.values, false, true)
	var air := view.get_node_or_null("WeatherAir")
	if air != null and air.rumble != null:
		air.rumble.volume_linear = 0
	print("Board ", key, " / models ", route.used.size(), " / visitor ", "froggy" in deck)
	route.seek(0)
	for i in 20:
		await RenderingServer.frame_post_draw
	var result := await _frames(view, route, key)
	view.free()
	await process_frame
	return result

func _frames(view: SubViewport, route: Route, key: String) -> bool:
	var movie := "--movie" in args
	var frames := FPS * SECONDS if movie else 8
	var folder := output.path_join(key)
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return false
	# Extra matching motion lets the movie dissolve world-space texture phases
	# at the seam without changing any of the Act shaders.
	for i in frames + (OVERLAP if movie else 1):
		route.seek(float(i) / frames)
		await RenderingServer.frame_post_draw
		var frame := view.get_texture().get_image()
		if movie:
			if frame.save_jpg(folder.path_join("%04d.jpg" % i), .98) != OK:
				return false
		if i % (frames / 8) == 0:
			if frame.save_png(folder.path_join("view%d.png" % (8 * i / frames))) != OK:
				return false
	return true

func _skyline(city: Node3D, zone: RefCounted) -> void:
	var art = zone._library
	# Repeat a deterministic district, including its outlying houses and hills,
	# so the nearby track passes faster than the horizon at a constant speed.
	for segment in range(-1, 3):
		var origin := segment * Route.PERIOD
		var rng := RandomNumberGenerator.new()
		rng.seed = 160
		for row in 4:
			var z := -4.5 - 4.1 * row
			for i in 8:
				var x := origin + i * 3.0 + 1.23 * (row % 2) + rng.randf_range(-.28, .28)
				var base := -4.2 + row * .43
				var h := rng.randf_range(2.2, 4.44)
				var anchor := Vector3(x, base, z + rng.randf_range(-.52, .52))
				var size := Vector3(rng.randf_range(2.02, 2.72), h, 2.26)
				var turn := rng.randf_range(-.28, .28)
				if x < -11 or x > 56:
					continue
				zone._house(city, anchor, size, i + row)
				city.get_child(-1).rotation.y = turn
				if row == 2 and i in [1, 6]:
					var clock: Node3D = art.build_variant("clock_tower")
					city.add_child(clock)
					clock.position = Vector3(x, base + h - .3, z)
		for i in 5:
			var hill = art.piece(city, "sphere", "shutter",
				Vector3(origin + i * 4.8, -2.8, -29 + sin(i) * 1.5),
				Vector3(5.4, 5.14 + 1.28 * cos(i * 2.2), 3.7))
			hill.rotation.z = sin(i * 1.65) * .38
			hill.material_override = zone._haze_material(Color("5780a0"))
		art.balloon(city, Vector3(origin + 4.6, 4.87, -11.2), .61, 1)
		art.balloon(city, Vector3(origin + 10.1, 3.2, -15), .33, 2)
		art.balloon(city, Vector3(origin + 19.2, 3.98, -5.3), .53, 0)
		art.balloon(city, Vector3(origin + 21.5, 3.27, -9), .34, 1)
	await zone._batch_city(city)
