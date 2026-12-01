extends SceneTree
## Capture the requested player camera view of the running Prototype Act.
const OUTPUT := "res://experiments/emerald_coast_texture_choices/"

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var session = load("res://scenes/prototype_run.tscn").instantiate()
	session.settings_path = "user://emerald-coast-review-settings.cfg"
	root.add_child(session)
	current_scene = session
	var deadline := Time.get_ticks_msec() + 150000
	while not is_instance_valid(session.game) or not session.game.started:
		if Time.get_ticks_msec() > deadline:
			push_error("The authored Act did not open.")
			quit(1)
			return
		await process_frame
	var game = session.game
	var theme_id: String = game.active.plan.theme
	if theme_id not in ["emerald_coast","egg_fleet"] or ("--theme="+theme_id) not in OS.get_cmdline_user_args():
		push_error("Unexpected theme in the active Act.")
		quit(1)
		return
	var p = game.presentation
	game.auto_launch_time = -1.0
	game.hud.hide()
	session.overlay.hide()
	game.fps_label.hide()
	Engine.time_scale = 0.0
	var args := OS.get_cmdline_user_args()
	if "--landmark-crown" in args or "--ride-crown" in args:
		var landmark := "--landmark-crown" in args
		var document = game.active.document
		var objects: Array = document.decor_slots if landmark else document.gameplay_objects
		var target_id := "731761aaba27a82c1b4dbb60d93cfb31" if landmark else "tall_right"
		var focus := Vector3.INF
		var radius := 1.0
		var heading := Vector2.ZERO
		for item: Dictionary in objects:
			if item.get("slot_id" if landmark else "object_id") == target_id:
				var angle := deg_to_rad(float(item.rotation_degrees))
				if landmark:
					focus = p.map_point(item.position + game.active.plan.offset, 1.27)
					heading = Vector2.DOWN.rotated(angle)
				else:
					var path := preload("res://scripts/authored_act/loop_path.gd")
					var size := float(item.properties.scale)
					var crest := path.sample(item, path.LENGTH * size * 0.5)
					radius = path.RADIUS * size * p.SCALE
					focus = p.map_point(Vector2(crest.x, crest.z) + game.active.plan.offset, radius)
					heading = Vector2.RIGHT.rotated(angle)
				break
		if not focus.is_finite():
			push_error("The selected Act does not contain the requested loop.")
			quit(1)
			return
		# Hold the live scene for an oblique detail of the crown and the opening below.
		session.set_process(false)
		paused = true
		p.set_camera_preset(TablePresentation.CameraPreset.DRAMATIC_PINBALL)
		if heading.x > 0.0 and landmark: heading = -heading
		heading = heading.rotated(0.32)
		var sight := Vector3(heading.x, .64, heading.y).normalized()
		p.camera.look_at_from_position(focus + sight * radius * 3.95, focus, Vector3.UP)
		p.camera.reset_physics_interpolation()
		game._process(0.0)
		await capture("landmark-crown" if landmark else "ride-crown")
		paused = false
		session.set_process(true)
	else:
		p.set_camera_preset(TablePresentation.CameraPreset.REAL_PINBALL)
		p.reset_camera(game.ball.position)
		game._process(0.0)
		await capture("gameplay")
		var bounds: Rect2 = game.active.bounds()
		var target := Vector2(lerpf(bounds.position.x,bounds.end.x,.86),lerpf(bounds.position.y,bounds.end.y,.73))
		p.set_camera_preset(TablePresentation.CameraPreset.WIDE_PINBALL)
		p.reset_camera(target)
		game._process(0.0)
		await capture("grass-and-pier")
		if "--shore-detail" in args:
			# The streaming recipe preserves mesh resources even when node names change.
			var focus := Vector3.INF
			for part: Node in game.active.nodes:
				if part is MeshInstance3D and part.mesh != null and part.mesh.resource_name=="Emerald Coast Orca":
					focus = part.to_global(part.mesh.get_aabb().get_center())+Vector3(-.38,-.03,-.20)
					break
			if not focus.is_finite():
				push_error("Could not locate the orca in this Act.")
				quit(1)
				return
			session.set_process(false)
			paused = true
			p.set_camera_preset(TablePresentation.CameraPreset.DRAMATIC_PINBALL)
			p.camera.look_at_from_position(focus+Vector3(-.45,2.45,3.7),focus,Vector3.UP)
			p.camera.reset_physics_interpolation()
			game._process(0.0)
			await capture("jetty-detail")
			paused=false
			session.set_process(true)
	game.hud.show()
	session.overlay.show()
	Engine.time_scale = 1.0
	print("Captured Prototype ", game.active.plan.theme, " from ", OS.get_cmdline_user_args())
	quit()

func capture(label: String) -> void:
	for frame in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var output := OUTPUT
	if "--coast-refined" in OS.get_cmdline_user_args():
		output = "res://experiments/emerald_coast_texture_refined/"
	elif "--theme=egg_fleet" in OS.get_cmdline_user_args():
		output = "res://test-results/decor-models/egg-fleet-"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.get_base_dir()))
	var error := root.get_texture().get_image().save_png(output + label + ".png")
	if error != OK:
		push_error("Could not write " + label)
		quit(1)
