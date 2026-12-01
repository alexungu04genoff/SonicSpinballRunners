extends SceneTree
## Render the selected albedos from their editable recipes and fit the lens to its post.
const HERE := "res://experiments/stardust_speedway_texture_refined/"
const PICKS := "res://experiments/stardust_speedway_texture_choices/selections.json"
const PostStudy := preload("res://experiments/stardust_speedway_texture_choices/post_study.gd")

func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	print("Stardust albedos on screen ", root.current_screen, " at ", DisplayServer.screen_get_position(root.current_screen))
	root.title = "Stardust Speedway | Selected albedos"
	var viewport := SubViewport.new()
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(HERE + "albedo.gdshader")
	var material := ShaderMaterial.new()
	material.shader = shader
	var face := ColorRect.new()
	face.material = material
	viewport.add_child(face)
	var preview := TextureRect.new()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture = viewport.get_texture()
	root.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var folder := ProjectSettings.globalize_path(HERE + "albedos")
	DirAccess.make_dir_recursive_absolute(folder)
	var picks: Array = JSON.parse_string(FileAccess.get_file_as_string(PICKS))
	for pick: Dictionary in picks:
		var id: String = pick.id
		var size := Vector2i(pick["size"][0], pick["size"][1])
		viewport.size = size * 2
		face.size = Vector2(viewport.size)
		material.set_shader_parameter("role", id.left(-1).to_int())
		await process_frame
		await RenderingServer.frame_post_draw
		var tile := viewport.get_texture().get_image()
		tile.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		if tile.save_png(folder.path_join(id + ".png")) != OK:
			push_error("Could not save " + id)
			quit(1)
			return
		if id == "10B":
			var post: Image = await PostStudy.new().render(root, true, tile)
			if post.save_png(HERE + "10B-post.png") != OK:
				push_error("Could not save the selected lamp study")
				quit(1)
				return
	quit()
