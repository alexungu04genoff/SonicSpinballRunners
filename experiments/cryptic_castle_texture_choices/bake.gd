extends SceneTree
## Authoring bake for the Cryptic Castle material vote.

const HERE := "res://experiments/cryptic_castle_texture_choices/"

func _initialize() -> void:
	render_tiles.call_deferred()

func render_tiles() -> void:
	print("Baking on display ", root.current_screen, " at ", DisplayServer.screen_get_position(root.current_screen))
	var folder := ProjectSettings.globalize_path(HERE + "swatches")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("Cannot create " + folder)
		quit(1)
		return
	var view := SubViewport.new()
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var program := Shader.new()
	program.code = FileAccess.get_file_as_string(HERE + "patterns.gdshader")
	var paint := ShaderMaterial.new()
	paint.shader = program
	var rect := ColorRect.new()
	rect.material = paint
	view.add_child(rect)
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string(HERE + "materials.json"))
	for entry: Dictionary in entries:
		var size := Vector2i(entry.size[0], entry.size[1])
		view.size = size * 2
		rect.size = Vector2(view.size)
		paint.set_shader_parameter("role", int(entry.id))
		for second: bool in [false, true]:
			paint.set_shader_parameter("second", second)
			await process_frame
			await RenderingServer.frame_post_draw
			var tile := view.get_texture().get_image()
			tile.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
			var name := str(int(entry.id)) + ("B.png" if second else "A.png")
			if tile.save_png(folder.path_join(name)) != OK:
				push_error("Cannot save " + name)
				quit(1)
				return
	print("Saved ", entries.size() * 2, " Cryptic Castle studies.")
	quit()
