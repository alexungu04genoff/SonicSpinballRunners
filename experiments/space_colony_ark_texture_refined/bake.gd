extends SceneTree
## Render the approved structural patterns at twice the target resolution.
const HERE := "res://experiments/space_colony_ark_texture_refined/"
const TILES := {
	"1A": Vector2i(512, 512), "2A": Vector2i(512, 96), "3A": Vector2i(512, 224),
	"4A": Vector2i(512, 80), "5A": Vector2i(512, 512), "6A": Vector2i(512, 80),
	"7B": Vector2i(256, 256), "8B": Vector2i(512, 96), "9A": Vector2i(512, 224),
	"10B": Vector2i(512, 512), "11B": Vector2i(960, 352),
}

func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	print("ARK albedos on screen ", root.current_screen, " at ", DisplayServer.screen_get_position(root.current_screen))
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(HERE + "albedo.gdshader")
	var material := ShaderMaterial.new()
	material.shader = shader
	var art := ColorRect.new()
	art.material = material
	viewport.add_child(art)
	var preview := TextureRect.new()
	preview.texture = viewport.get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var output := ProjectSettings.globalize_path(HERE + "albedos")
	DirAccess.make_dir_recursive_absolute(output)
	for id: String in TILES:
		var size: Vector2i = TILES[id]
		viewport.size = size * 2
		art.size = Vector2(viewport.size)
		material.set_shader_parameter("role", id.left(-1).to_int())
		for frame in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		var tile := viewport.get_texture().get_image()
		tile.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		if tile.save_png(output.path_join(id + ".png")) != OK:
			push_error("Could not save " + id)
			quit(1)
			return
	quit()
