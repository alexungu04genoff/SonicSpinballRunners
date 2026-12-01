extends SceneTree
## Render the selected patterns at final resolution from the procedural source.
const ROOT := "res://experiments/cryptic_castle_texture_refined/"
const SOURCE := "res://experiments/cryptic_castle_texture_choices/patterns.gdshader"
const TILES := {
	"1A":Vector2i(512,512), "2A":Vector2i(512,128), "3A":Vector2i(512,384),
	"4B":Vector2i(512,128), "5A":Vector2i(512,512), "6B":Vector2i(512,128),
	"7B":Vector2i(256,512), "8A":Vector2i(512,192), "9B":Vector2i(256,256),
	"10B":Vector2i(512,256), "11A":Vector2i(224,256), "12A":Vector2i(192,256),
	"13A":Vector2i(1024,410), "6B-emission":Vector2i(512,128)}

func _initialize() -> void:
	render_tiles.call_deferred()

func render_tiles() -> void:
	var folder := ProjectSettings.globalize_path(ROOT+"swatches")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		push_error("Cannot create " + folder)
		quit(1)
		return
	var view := SubViewport.new()
	view.disable_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var program := Shader.new()
	program.code = FileAccess.get_file_as_string(SOURCE)
	var mat := ShaderMaterial.new()
	mat.shader = program
	mat.set_shader_parameter("refined",true)
	var rect := ColorRect.new()
	rect.material = mat
	view.add_child(rect)
	for id: String in TILES:
		var selection := id.get_slice("-",0)
		view.size = TILES[id]*2
		rect.size = Vector2(view.size)
		mat.set_shader_parameter("role",selection.left(-1).to_int())
		mat.set_shader_parameter("second",selection.ends_with("B"))
		mat.set_shader_parameter("emission_mask",id.ends_with("emission"))
		await process_frame
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		if id=="12A": image.fix_alpha_edges()
		image.resize(TILES[id].x,TILES[id].y,Image.INTERPOLATE_LANCZOS)
		if image.save_png(folder.path_join(id+".png")) != OK:
			push_error("Cannot save " + id)
			quit(1)
			return
	print("Saved selected castle materials on display ",root.current_screen," at ",DisplayServer.screen_get_position(root.current_screen))
	quit()
