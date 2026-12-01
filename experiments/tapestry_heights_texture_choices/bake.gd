extends SceneTree
## Authoring-only albedos. Each proposed pattern uses a fixed design space.
const HERE := "res://experiments/tapestry_heights_texture_choices/"

func _initialize() -> void:
	render_tiles.call_deferred()

func render_tiles() -> void:
	print("Tapestry Heights swatches on screen ", root.current_screen, " at ", DisplayServer.screen_get_position(root.current_screen))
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
	var materials: Array = JSON.parse_string(FileAccess.get_file_as_string(HERE + "materials.json"))
	for entry: Dictionary in materials:
		var size := Vector2i(entry.size[0], entry.size[1])
		view.size = size * 2
		rect.size = Vector2(view.size)
		paint.set_shader_parameter("role", int(entry.id))
		paint.set_shader_parameter("extent", Vector2(size))
		for second: bool in [false, true]:
			paint.set_shader_parameter("second", second)
			var id := str(int(entry.id)) + ("B" if second else "A")
			var variants := [false, true] if int(entry.id) == 1 else [false]
			for inlay: bool in variants:
				paint.set_shader_parameter("floor_inlay", inlay)
				await process_frame
				await RenderingServer.frame_post_draw
				var tile := view.get_texture().get_image()
				tile.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
				var name := id + ("-inlay" if inlay else "") + ".png"
				if tile.save_png(folder.path_join(name)) != OK:
					push_error("Cannot save " + name)
					quit(1)
					return
	print("Rendered ", materials.size() * 2, " material choices and both optional floor inlays.")
	quit()
