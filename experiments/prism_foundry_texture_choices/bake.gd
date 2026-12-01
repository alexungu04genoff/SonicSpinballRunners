extends SceneTree
## Render sketches by default. Pass --refine after -- for the selected albedos.

const HERE := "res://experiments/prism_foundry_texture_choices/"
const REFINED := "res://experiments/prism_foundry_texture_refined/"
const SIZES := [
	Vector2i(320, 320), Vector2i(384, 80), Vector2i(384, 184), Vector2i(384, 72),
	Vector2i(320, 320), Vector2i(384, 72), Vector2i(320, 224), Vector2i(384, 88),
	Vector2i(384, 192), Vector2i(320, 192), Vector2i(320, 192), Vector2i(384, 128),
	Vector2i(320, 192),
]

func _initialize() -> void:
	render_swatches.call_deferred()

func render_swatches() -> void:
	print("Foundry authoring screen ", root.current_screen, " at ", DisplayServer.screen_get_position(root.current_screen))
	root.title = "Prism Foundry · Material studies"
	var target := SubViewport.new()
	target.disable_3d = true
	target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(target)
	var program := Shader.new()
	var requested := Array(OS.get_cmdline_user_args())
	var refine := requested.has("--refine")
	requested.erase("--refine")
	var entries: Array = []
	if refine:
		entries = JSON.parse_string(FileAccess.get_file_as_string(REFINED + "materials.json"))
		target.transparent_bg = true
		program.code = FileAccess.get_file_as_string(REFINED + "selected.gdshader")
	else:
		program.code = FileAccess.get_file_as_string(HERE + "patterns.gdshader")
		for i in SIZES.size():
			for letter: String in ["A", "B"]:
				entries.append({"id": str(i + 1) + letter, "width": SIZES[i].x, "height": SIZES[i].y})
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
	var folder := ProjectSettings.globalize_path((REFINED if refine else HERE) + "swatches")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("Cannot create foundry swatch directory")
		quit(1)
		return
	for entry: Dictionary in entries:
		var id: String = entry.id
		if not requested.is_empty() and not requested.has(id):
			continue
		var size := Vector2i(entry.width, entry.height)
		target.size = size * 2
		tile.size = target.size
		paint.set_shader_parameter("design_size", Vector2(size))
		paint.set_shader_parameter("role", id.left(-1).to_int())
		paint.set_shader_parameter("option_b", id.ends_with("B"))
		await process_frame
		await RenderingServer.frame_post_draw
		var picture := target.get_texture().get_image()
		if refine and (id == "11A" or id == "12A"):
			picture.fix_alpha_edges()
		picture.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		if picture.save_png(folder.path_join(id + ".png")) != OK:
			push_error("Cannot save foundry swatch " + id)
			quit(1)
			return
	quit()
