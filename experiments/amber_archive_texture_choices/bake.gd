extends SceneTree
## Render the color studies with the same canvas and downsampling as the other Original Zones.

const HERE := "res://experiments/amber_archive_texture_choices/"
const REFINED := "res://experiments/amber_archive_texture_refined/"
const SIZES := [
	Vector2i(320, 320), Vector2i(384, 72), Vector2i(432, 192), Vector2i(384, 72),
	Vector2i(320, 320), Vector2i(384, 72), Vector2i(320, 224), Vector2i(384, 88),
	Vector2i(384, 224), Vector2i(320, 224), Vector2i(320, 160), Vector2i(320, 160),
	Vector2i(224, 256), Vector2i(320, 192), Vector2i(320, 224),
]

func _initialize() -> void:
	render_tiles.call_deferred()

func render_tiles() -> void:
	print("Amber Archive swatches on screen ", root.current_screen, " at ", DisplayServer.screen_get_position(root.current_screen))
	var refine := "--refine" in OS.get_cmdline_user_args()
	var source_dir := REFINED if refine else HERE
	var folder := ProjectSettings.globalize_path(source_dir + "swatches")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("Cannot create " + folder)
		quit(1)
		return
	var view := SubViewport.new()
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var program := Shader.new()
	program.code = FileAccess.get_file_as_string(source_dir + ("selected.gdshader" if refine else "patterns.gdshader"))
	var paint := ShaderMaterial.new()
	paint.shader = program
	var rect := ColorRect.new()
	rect.material = paint
	view.add_child(rect)
	var materials: Array = []
	if refine:
		materials = JSON.parse_string(FileAccess.get_file_as_string(REFINED + "materials.json"))
	else:
		for index in SIZES.size():
			var size: Vector2i = SIZES[index]
			for letter: String in ["A", "B"]:
				materials.append({"id": str(index + 1) + letter, "width": size.x, "height": size.y})
	for entry: Dictionary in materials:
		var id: String = entry.id
		var size := Vector2i(entry.width, entry.height)
		view.size = size * 2
		rect.size = Vector2(view.size)
		paint.set_shader_parameter("role", id.left(-1).to_int())
		paint.set_shader_parameter("extent", Vector2(size))
		paint.set_shader_parameter("second", id.ends_with("B"))
		await process_frame
		await RenderingServer.frame_post_draw
		var tile := view.get_texture().get_image()
		tile.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		if tile.save_png(folder.path_join(id + ".png")) != OK:
			push_error("Cannot save " + id)
			quit(1)
			return
	print("Rendered ", materials.size(), " swatches in ", source_dir)
	quit()
