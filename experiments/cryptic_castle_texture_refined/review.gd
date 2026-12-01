extends SceneTree
## Render the actual shared slot meshes and the outer-court set at two camera angles.
const ROOT := "res://experiments/cryptic_castle_texture_refined/"
const Castle := preload("res://scripts/decor/cryptic_castle_decor.gd")
const Court := preload("res://scripts/decor/cryptic_castle_courtyard.gd")
const Existing := preload("res://scripts/decor/tapestry_heights_decor.gd")
const IDS := ["1A","2A","3A","4B","5A","6B","7B","8A","9B","10B","11A","12A","13A","6B-emission"]
var output := OS.get_environment("TEMP").path_join("cryptic-castle-art-review")
var viewport: SubViewport
var stage: Node3D
var camera: Camera3D
var environment: Environment

func _initialize() -> void:
	render.call_deferred()

func _light(color: Color, strength: float, angle: Vector3, shadows: bool) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.light_color = color
	light.light_energy = strength
	light.rotation_degrees = angle
	light.shadow_enabled = shadows
	light.directional_shadow_max_distance = 55
	stage.add_child(light)
	return light

func _save(path: String) -> void:
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var frame := viewport.get_texture().get_image()
	if frame.save_png(path)!=OK:
		push_error("Cannot save "+path)
		quit(1)

func render() -> void:
	if DirAccess.make_dir_recursive_absolute(output)!=OK:
		quit(1)
		return
	var textures := {}
	for id: String in IDS:
		var image := Image.load_from_file(ProjectSettings.globalize_path(ROOT+"swatches/"+id+".png"))
		if image==null or image.is_empty():
			push_error("Missing material "+id)
			quit(1)
			return
		image.generate_mipmaps()
		textures[id] = ImageTexture.create_from_image(image)
	var castle := Castle.new(textures)
	viewport = SubViewport.new()
	viewport.size = Vector2i(430,300)
	viewport.world_3d = World3D.new()
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	stage = Node3D.new()
	viewport.add_child(stage)
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("39323e")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c2bdd4")
	environment.ambient_light_energy = .83
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.glow_enabled = true
	environment.glow_intensity = .65
	environment.glow_bloom = .07
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	viewport.world_3d.environment = environment
	var key := _light(Color("ffe7bf"),1.23,Vector3(-44,-27,0),true)
	var fill := _light(Color("d9b4e7"),.49,Vector3(-23,145,0),false)
	camera = Camera3D.new()
	stage.add_child(camera)
	camera.current = true
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var existing := Existing.new()
	var dimensions := {}
	for tier: String in Castle.SLOTS:
		dimensions[tier] = {"castle":{},"tapestry":{}}
		for id: String in Existing.SLOTS[tier]:
			var other: MeshInstance3D = existing.slot_model(tier,id)
			dimensions[tier].tapestry[id] = _dimensions(other)
			other.free()
		for id: String in Castle.SLOTS[tier]:
			var node: MeshInstance3D = castle.slot_model(tier,id)
			dimensions[tier].castle[id] = _dimensions(node)
			stage.add_child(node)
			var target := node.transform*node.get_aabb().get_center()
			camera.size = {"small":.52,"medium":.98,"large":1.55,"landmark":2.80}[tier]
			camera.position = target+Vector3(.44,.30,1.0)*5.
			camera.look_at(target)
			await _save(output.path_join(id+".png"))
			node.free()
	var notes := FileAccess.open(output.path_join("dimensions.json"),FileAccess.WRITE)
	notes.store_string(JSON.stringify(dimensions,"  "))
	notes.close()
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/decor/cryptic_castle_sky.gdshader")
	mat.set_shader_parameter("storm",textures["13A"])
	sky.sky_material = mat
	environment.sky = sky
	environment.background_mode = Environment.BG_SKY
	environment.background_energy_multiplier = .72
	environment.ambient_light_color = Color("b8aaca")
	environment.ambient_light_energy = .41
	key.light_color = Color("ffd2a5")
	key.light_energy = .81
	key.rotation_degrees = Vector3(-30,31,0)
	fill.light_color = Color("b59cc9")
	fill.light_energy = .25
	environment.fog_enabled = true
	environment.fog_density = .020
	environment.fog_light_color = Color("644151")
	environment.fog_light_energy = .53
	environment.fog_sky_affect = .08
	stage.add_child(Court.new(castle).build())
	viewport.size = Vector2i(1440,840)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 52
	camera.position = Vector3(1.05,3.15,10.7)
	camera.look_at(Vector3(-.2,2.4,-5.7))
	await _save(ProjectSettings.globalize_path(ROOT+"pumpkin-bridge.png"))
	camera.position = Vector3(9.8,11.0,14.4)
	camera.look_at(Vector3(-.8,.0,-3.0))
	await _save(ProjectSettings.globalize_path(ROOT+"outer-court.png"))
	camera.position = Vector3(3.2,1.05,2.56)
	camera.look_at(Vector3(.81,-.14,1.70))
	camera.fov = 34
	await _save(output.path_join("ember-slots.png"))
	print("Rendered all 13 slot models and two courtyard views on display ",root.current_screen," at ",DisplayServer.screen_get_position(root.current_screen))
	quit()

func _dimensions(node: MeshInstance3D) -> Array:
	var size := (node.transform*node.get_aabb()).size
	return [snappedf(size.x,.001),snappedf(size.y,.001),snappedf(size.z,.001)]
