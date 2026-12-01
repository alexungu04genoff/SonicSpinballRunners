extends SceneTree
## Authoring-only color studies. The tile coordinates also establish the proposed wrap direction.

const HERE := "res://experiments/meridian_garden_texture_choices/"
const REFINED := "res://experiments/meridian_garden_texture_refined/"
const SIZES := [
	Vector2i(320, 320), Vector2i(384, 72), Vector2i(432, 160), Vector2i(384, 72),
	Vector2i(320, 320), Vector2i(384, 72), Vector2i(320, 224), Vector2i(384, 72),
	Vector2i(432, 192), Vector2i(384, 168), Vector2i(320, 192), Vector2i(320, 192),
]

func _initialize() -> void:
	render_tiles.call_deferred()

func render_tiles() -> void:
	print("Meridian Garden authoring screen ", root.current_screen, " at ", DisplayServer.screen_get_position(root.current_screen))
	root.title = "Meridian Garden · Original Zone · Material studies"
	var target := SubViewport.new()
	target.disable_3d = true
	target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(target)
	var program := Shader.new()
	var selected := Array(OS.get_cmdline_user_args())
	var refine := selected.has("--refine")
	selected.erase("--refine")
	var source_dir := REFINED if refine else HERE
	var materials: Array = []
	if refine:
		materials = JSON.parse_string(FileAccess.get_file_as_string(REFINED + "materials.json"))
	program.code = FileAccess.get_file_as_string(REFINED + "selected.gdshader" if refine else HERE + "patterns.gdshader")
	var paint := ShaderMaterial.new()
	paint.shader = program
	var tile := ColorRect.new()
	tile.material = paint
	target.add_child(tile)
	var preview := TextureRect.new()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture = target.get_texture()
	root.add_child(preview)
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var folder := ProjectSettings.globalize_path(source_dir + "swatches")
	DirAccess.make_dir_recursive_absolute(folder)
	for index in SIZES.size():
		var size: Vector2i = SIZES[index]
		var ids := [str(index + 1) + "A", str(index + 1) + "B"]
		if refine:
			var entry: Dictionary = materials[index]
			size = Vector2i(entry.width, entry.height)
			ids = [entry.id]
		target.size = size * 2
		tile.size = Vector2(target.size)
		paint.set_shader_parameter("role", index + 1)
		if not refine:
			paint.set_shader_parameter("tile_size", Vector2(size))
		for id: String in ids:
			if not selected.is_empty() and not selected.has(id): continue
			if not refine:
				paint.set_shader_parameter("second", id.ends_with("B"))
			await process_frame
			await RenderingServer.frame_post_draw
			var picture := target.get_texture().get_image()
			picture.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
			if picture.save_png(folder.path_join(id + ".png")) != OK:
				push_error("Could not save " + id)
				quit(1)
				return
			print("Rendered ", id, " at ", size)
	quit()
