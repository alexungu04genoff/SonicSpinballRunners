extends SceneTree
## A fixed material display for comparing ARK atmospheres before level integration.
const HERE := "res://experiments/space_colony_ark_texture_refined/"
const PRESETS := "res://data/atmospheres/space_colony_ark.cfg"
const Atmosphere := preload("res://scripts/atmosphere/runtime.gd")
const Variants := preload("res://scripts/atmosphere/variants.gd")
const Theme := preload("res://scripts/themes/space_colony_ark_theme.gd")
const SKY_SHADER := Theme.SKY_SHADER
const LENS_SHADER := Theme.LENS_SHADER
var viewport := SubViewport.new()
var display := Node3D.new()
var sun := DirectionalLight3D.new()
var env := Environment.new()
var textures := {}
var lens_materials: Array[ShaderMaterial] = []
var lenses := Shader.new()
var metal := StandardMaterial3D.new()

func _initialize() -> void:
	call_deferred("render_atmospheres")

func read_texture(id: String) -> Texture2D:
	if not textures.has(id):
		var path := ProjectSettings.globalize_path(HERE + "albedos/" + id + ".png")
		var pixels := Image.load_from_file(path)
		if pixels == null:
			push_error("Cannot read albedo " + path)
			return null
		pixels.generate_mipmaps()
		textures[id] = ImageTexture.create_from_image(pixels)
	return textures[id]

func face(id: String, center: Vector3, right: Vector3, up: Vector3, repeats: Vector2) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(right.length(), up.length())
	var surface := MeshInstance3D.new()
	surface.mesh = quad
	right = right.normalized()
	up = up.normalized()
	surface.transform = Transform3D(Basis(right, up, right.cross(up)), center)
	if id in ["6A", "8B", "9A"]:
		var mat := ShaderMaterial.new()
		mat.shader = lenses
		mat.set_shader_parameter("surface", read_texture(id))
		mat.set_shader_parameter("repeats", repeats)
		mat.set_shader_parameter("amber_glass", id != "8B")
		lens_materials.append(mat)
		surface.material_override = mat
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = read_texture(id)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.uv1_scale = Vector3(repeats.x, repeats.y, 1.0)
		mat.roughness = 0.82
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		surface.material_override = mat
	display.add_child(surface)

func block(center: Vector3, size: Vector3) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	var body := MeshInstance3D.new()
	body.mesh = shape
	body.material_override = metal
	body.position = center
	display.add_child(body)

func station_bay(center: Vector3, width: float, height: float, depth: float, window_rows: int) -> void:
	block(center, Vector3(width,height,depth))
	var front := center + Vector3.BACK * (depth/2.0+0.015)
	var side := center + Vector3.RIGHT * (width/2.0+0.015)
	face("9A", front, Vector3.RIGHT*width, Vector3.UP*height, Vector2(maxf(1.0,roundf(width/3.8)),window_rows))
	face("3A", side, Vector3.FORWARD*depth, Vector3.UP*height, Vector2(1,window_rows))
	block(center + Vector3.UP*(height/2.0+0.09),Vector3(width+0.22,0.18,depth+0.22))

func asteroid(center: Vector3, size: Vector3, turn: float) -> void:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 11
	sphere.rings = 5
	var arrays := sphere.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var n := points[i].normalized()
		points[i] *= 1.0 + 0.14*sin(n.dot(Vector3(3,5,4))+turn) + 0.09*cos(n.dot(Vector3(-6,3,1)))
	arrays[Mesh.ARRAY_VERTEX] = points
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = read_texture("10B")
	stone.roughness = 1.0
	var body := MeshInstance3D.new()
	body.mesh = shape
	body.material_override = stone
	body.position = center
	body.scale = size
	body.rotation = Vector3(0.2,turn,turn*0.35)
	display.add_child(body)

func arrange() -> void:
	metal.albedo_color = Color("495166")
	metal.roughness = 0.86
	lenses.code = LENS_SHADER
	# The main street runs along Z. Offset the higher deck to show the cap and vertical hull.
	block(Vector3(0,-0.52,1.4),Vector3(12.8,1.0,11.8))
	face("1A",Vector3(0,0,1.4),Vector3.RIGHT*12.8,Vector3.FORWARD*11.8,Vector2(4,4))
	face("3A",Vector3(0,-0.52,7.32),Vector3.RIGHT*12.8,Vector3.UP,Vector2(5,1))
	face("2A",Vector3(0,0.016,6.93),Vector3.RIGHT*12.8,Vector3.FORWARD*0.66,Vector2(4,1))
	block(Vector3(-3.10,0.86,-2.28),Vector3(6.18,1.74,5.35))
	face("5A",Vector3(-3.10,1.74,-2.28),Vector3.RIGHT*6.18,Vector3.FORWARD*5.35,Vector2(3,3))
	face("3A",Vector3(-3.10,0.85,0.42),Vector3.RIGHT*6.18,Vector3.UP*1.65,Vector2(2,1))
	face("3A",Vector3(0.008,0.85,-2.28),Vector3.FORWARD*5.35,Vector3.UP*1.65,Vector2(2,1))
	face("4A",Vector3(-3.10,1.59,0.441),Vector3.RIGHT*6.18,Vector3.UP*0.28,Vector2(3,1))
	face("6A",Vector3(-3.10,1.755,0.22),Vector3.RIGHT*6.18,Vector3.FORWARD*0.34,Vector2(3,1))
	# Dark transverse treads and cyan guard lenses carry the selected Generations ramp treatment.
	var slope := Vector3(0,1.64,-7.55)
	var foot := Vector3(3.35,0.05,4.30)
	var ramp_center := foot + slope*0.5
	face("7B",ramp_center,Vector3.RIGHT*2.85,slope,Vector2(1,3))
	for edge in [-1.0,1.0]:
		var center := ramp_center + Vector3(float(edge)*1.45,0.22,0)
		face("8B",center,slope,Vector3.UP*0.44,Vector2(3,1))
		face("4A",center+Vector3.UP*0.22,slope,Vector3.LEFT*0.17,Vector2(6,1))
	station_bay(Vector3(-4.20,3.04,-3.70),3.70,2.55,2.48,2)
	station_bay(Vector3(-4.36,4.86,-3.72),2.54,1.01,1.94,1)
	station_bay(Vector3(3.20,0.86,-5.14),4.82,1.73,2.22,1)
	station_bay(Vector3(-1.40,1.04,-10.5),3.60,3.72,2.35,2)
	asteroid(Vector3(-9.0,4.1,-6.5),Vector3(2.3,1.7,1.85),0.8)
	asteroid(Vector3(4.0,5.5,-11.5),Vector3(1.4,1.7,1.3),2.1)
	asteroid(Vector3(6.2,4.8,-13.0),Vector3(0.95,0.68,0.74),3.4)

func render_atmospheres() -> void:
	print("ARK lighting on screen ",root.current_screen," at ",DisplayServer.screen_get_position(root.current_screen))
	var presets := ConfigFile.new()
	if presets.load(PRESETS) != OK:
		push_error("Cannot load " + PRESETS)
		quit(1)
		return
	var records: Array[Dictionary] = []
	for section in presets.get_sections():
		if section != "format":
			records.append({"id":section, "name":presets.get_value(section,"name"), "enabled":presets.get_value(section,"enabled"),
				"weight":presets.get_value(section,"weight"), "values":presets.get_value(section,"values")})
	var error := Variants.validate("space_colony_ark",records)
	if not error.is_empty():
		push_error(error)
		quit(1)
		return
	viewport.size = Vector2i(1136,512)
	viewport.world_3d = World3D.new()
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(display)
	display.add_child(sun)
	sun.directional_shadow_max_distance = 48.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.background_mode = Environment.BG_SKY
	var sky_code := Shader.new()
	sky_code.code = SKY_SHADER
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = sky_code
	sky_mat.set_shader_parameter("panorama",read_texture("11B"))
	sky_mat.set_shader_parameter("panorama_region",Vector4(0,0.23,1,0.77))
	env.sky = Sky.new()
	env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky.sky_material = sky_mat
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	viewport.world_3d.environment = env
	arrange()
	var camera := Camera3D.new()
	camera.position = Vector3(7.7,4.9,12.2)
	display.add_child(camera)
	camera.look_at(Vector3(-0.7,1.55,-1.4))
	camera.fov = 40
	camera.current = true
	var monitor := TextureRect.new()
	monitor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	monitor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	monitor.texture = viewport.get_texture()
	root.add_child(monitor)
	monitor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var output := ProjectSettings.globalize_path(HERE + "atmospheres")
	DirAccess.make_dir_recursive_absolute(output)
	for record: Dictionary in records:
		Atmosphere.apply_properties(record.values,env,sun)
		for material in lens_materials:
			material.set_shader_parameter("emission_scale",record.values.get("emission",1.0))
		for frame in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		var filename := "earthrise" if record.id == "default" else str(record.id)
		if viewport.get_texture().get_image().save_png(output.path_join(filename + ".png")) != OK:
			push_error("Unable to save " + str(record.id))
			quit(1)
			return
	quit()
