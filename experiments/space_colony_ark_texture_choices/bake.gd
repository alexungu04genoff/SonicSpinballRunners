extends SceneTree
## Phase 1 albedo sketches. Run with the Compatibility renderer.
const HERE := "res://experiments/space_colony_ark_texture_choices/"

func _initialize() -> void:
	call_deferred("render_swatches")

func render_swatches() -> void:
	var screen := root.current_screen
	print("ARK authoring display ", screen, " at ", DisplayServer.screen_get_position(screen))
	root.title = "Space Colony ARK | Texture studies"
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var rect := ColorRect.new()
	var material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(HERE + "patterns.gdshader")
	material.shader = shader
	rect.material = material
	viewport.add_child(rect)
	var preview := TextureRect.new()
	preview.texture = viewport.get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var output := ProjectSettings.globalize_path(HERE + "swatches")
	DirAccess.make_dir_recursive_absolute(output)
	var selected := OS.get_cmdline_user_args()
	for role in range(1, 12):
		var size := Vector2i(256, 256)
		if role in [2, 4, 6, 8]:
			size = Vector2i(384, 64)
		elif role in [3, 9]:
			size = Vector2i(384, 160)
		elif role == 11:
			size = Vector2i(480, 176)
		viewport.size = size * 2
		rect.size = Vector2(viewport.size)
		material.set_shader_parameter("role", role)
		for option in 2:
			var id := "%d%s" % [role, ["A", "B"][option]]
			if not selected.is_empty() and not selected.has(id):
				continue
			material.set_shader_parameter("variant", option)
			for frame in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			var tile := viewport.get_texture().get_image()
			tile.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
			if tile.save_png(output.path_join(id + ".png")) != OK:
				push_error("Unable to save " + id)
				quit(1)
				return
	quit()
