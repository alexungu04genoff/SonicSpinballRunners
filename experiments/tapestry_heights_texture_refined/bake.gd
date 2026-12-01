extends SceneTree
## Offline albedo authoring. Feature sizes belong to the shader's design space.
const ROOT := "res://experiments/tapestry_heights_texture_refined/"

func _initialize() -> void:
	render_selected.call_deferred()

func render_selected() -> void:
	var folder := ProjectSettings.globalize_path(ROOT + "swatches")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("Cannot create " + folder)
		quit(1)
		return
	var view := SubViewport.new()
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var program := Shader.new()
	program.code = FileAccess.get_file_as_string(ROOT + "selected.gdshader")
	var paint := ShaderMaterial.new()
	paint.shader = program
	var rect := ColorRect.new()
	rect.material = paint
	view.add_child(rect)
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "materials.json"))
	for entry: Dictionary in entries:
		var id := String(entry.id)
		var size := Vector2i(entry.size[0], entry.size[1])
		view.size = size * 2
		rect.size = Vector2(view.size)
		paint.set_shader_parameter("role", id.left(-1).to_int())
		var versions := ["", "-inlay"] if id == "1A" else [""]
		for suffix: String in versions:
			paint.set_shader_parameter("inlay", suffix == "-inlay")
			await process_frame
			await RenderingServer.frame_post_draw
			var tile := view.get_texture().get_image()
			tile.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
			if tile.save_png(folder.path_join(id + suffix + ".png")) != OK:
				push_error("Cannot write " + id + suffix)
				quit(1)
				return
	print("Exported all fourteen selections, including plain and patterned 1A, on screen ", root.current_screen, " at ", DisplayServer.screen_get_position(root.current_screen))
	quit()
