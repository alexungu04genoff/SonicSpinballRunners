extends SceneTree
## Emerald Coast Phase 1. Render editable albedo sketches through the Rooftop SubViewport workflow.
const HERE := "res://experiments/emerald_coast_texture_choices/"

func _initialize() -> void:
	call_deferred("render_choices")

func render_choices() -> void:
	print("Emerald Coast authoring screen ", root.current_screen, " at ", DisplayServer.screen_get_position(root.current_screen))
	var viewport := SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var swatch := ColorRect.new()
	viewport.add_child(swatch)
	var refine := "--refine" in OS.get_cmdline_user_args()
	var shader: Shader = load("res://experiments/emerald_coast_texture_refined/selected.gdshader" if refine else HERE + "patterns.gdshader")
	var material := ShaderMaterial.new()
	material.shader = shader
	swatch.material = material
	var preview := TextureRect.new()
	preview.texture = viewport.get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(preview)
	var output := "res://experiments/emerald_coast_texture_refined/swatches/" if refine else HERE + "swatches/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var selected := Array(OS.get_cmdline_user_args())
	if refine:
		selected = JSON.parse_string(FileAccess.get_file_as_string(HERE + "selections.json")).selected.values()
	for role in range(1,13):
		var size := Vector2i(256, 256)
		if role in [2,4,6,8]:
			size.y = 64
		elif role in [3,9]:
			size.y = 128
		elif role == 12:
			size = Vector2i(512,128)
		if refine and role != 12: size *= 2
		viewport.size = size * 2
		swatch.size = Vector2(viewport.size)
		material.set_shader_parameter("role",role)
		for choice in 3:
			var id := str(role) + "ABC".substr(choice,1)
			if not selected.is_empty() and not selected.has(id):
				continue
			if not refine: material.set_shader_parameter("choice",choice)
			for frame in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			var pixels := viewport.get_texture().get_image()
			pixels.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
			if pixels.save_png(output + id + ".png") != OK:
				push_error("Could not save " + id)
				quit(1)
				return
	print("Emerald Coast colour sketches rendered.")
	quit()
