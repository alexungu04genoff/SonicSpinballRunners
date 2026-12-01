extends SceneTree
## Render the editable Phase 1 recipes to PNG using the project's graphical SubViewport workflow.

const HERE := "res://experiments/stardust_speedway_texture_choices/"
const PostStudy := preload("res://experiments/stardust_speedway_texture_choices/post_study.gd")
const SIZES := [
	Vector2i(256, 256), Vector2i(384, 64), Vector2i(384, 144), Vector2i(384, 64),
	Vector2i(256, 256), Vector2i(384, 64), Vector2i(256, 256), Vector2i(384, 64),
	Vector2i(384, 176), Vector2i(256, 64), Vector2i(384, 144), Vector2i(512, 176),
]

func _initialize() -> void:
	call_deferred("bake")

func bake() -> void:
	var screen := root.current_screen
	print("Authoring display ", screen, " at ", DisplayServer.screen_get_position(screen))
	root.title = "Stardust Speedway | Material choices"
	var viewport := SubViewport.new()
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var shader := Shader.new()
	shader.code = FileAccess.get_file_as_string(HERE + "patterns.gdshader")
	var material := ShaderMaterial.new()
	material.shader = shader
	var swatch := ColorRect.new()
	swatch.material = material
	viewport.add_child(swatch)
	var preview := TextureRect.new()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture = viewport.get_texture()
	root.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var folder := ProjectSettings.globalize_path(HERE + "swatches")
	DirAccess.make_dir_recursive_absolute(folder)
	var picks := OS.get_cmdline_user_args()
	for index in SIZES.size():
		var role := index + 1
		var size: Vector2i = SIZES[index]
		viewport.size = size * 2
		swatch.size = Vector2(viewport.size)
		material.set_shader_parameter("role", role)
		for letter: String in ["A", "B"]:
			var id := str(role) + letter
			if role == 10 and picks.has(id + "-post"):
				var saved := Image.load_from_file(folder.path_join(id + ".png"))
				if not await save_post(folder, id, letter == "B", saved): return
				continue
			if not picks.is_empty() and not picks.has(id): continue
			material.set_shader_parameter("option_b", letter == "B")
			await process_frame
			await RenderingServer.frame_post_draw
			var tile := viewport.get_texture().get_image()
			tile.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
			if tile.save_png(folder.path_join(id + ".png")) != OK:
				push_error("Could not save " + id)
				quit(1)
				return
			if role == 10:
				if not await save_post(folder, id, letter == "B", tile): return
	quit()

func save_post(folder: String, id: String, twin: bool, glass: Image) -> bool:
	var post: Image = await PostStudy.new().render(root, twin, glass)
	if post.save_png(folder.path_join(id + "-post.png")) == OK: return true
	push_error("Could not save the post study for " + id)
	quit(1)
	return false
