extends RefCounted
## Small material mockups for the vote. The same glass swatch colors both the lens and its emission.

func finish(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = 0.45
	return material

func part(parent: Node3D, mesh: Mesh, material: Material, center: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = center
	parent.add_child(instance)
	return instance

func cylinder(parent: Node3D, material: Material, center: Vector3, bottom: float, top: float, height: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 0
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	part(parent, mesh, material, center)

func tube(parent: Node3D, material: Material, start: Vector3, end: Vector3, radius: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 8
	mesh.rings = 0
	mesh.bottom_radius = radius
	mesh.top_radius = radius
	mesh.height = start.distance_to(end)
	var instance := part(parent, mesh, material, (start + end) / 2.0)
	instance.quaternion = Quaternion(Vector3.UP, (end - start).normalized())

func block(parent: Node3D, material: Material, center: Vector3, size: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	part(parent, mesh, material, center)

func cup(parent: Node3D, center: Vector3, glass: Material, brass: Material, gold: Material) -> void:
	cylinder(parent, brass, center + Vector3.DOWN * 0.19, 0.078, 0.143, 0.09)
	cylinder(parent, glass, center, 0.130, 0.195, 0.32)
	cylinder(parent, gold, center + Vector3.UP * 0.165, 0.207, 0.202, 0.036)
	cylinder(parent, brass, center + Vector3.UP * 0.207, 0.189, 0.065, 0.055)
	cylinder(parent, gold, center + Vector3.UP * 0.250, 0.040, 0.009, 0.045)

func fixture(twin: bool, swatch: Image) -> Node3D:
	var root := Node3D.new()
	var enamel := finish(Color("235658"), 0.16)
	var brass := finish(Color("b4813e"), 0.46)
	var gold := finish(Color("edbd68"), 0.45)
	var glass := finish(Color("676057"))
	glass.albedo_texture = ImageTexture.create_from_image(swatch)
	glass.emission_enabled = true
	glass.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	glass.emission = Color.WHITE
	glass.emission_texture = glass.albedo_texture
	glass.emission_energy_multiplier = 0.96
	var stem := enamel if twin else brass
	cylinder(root, enamel, Vector3(0, 0.08, 0), 0.205, 0.185, 0.16)
	cylinder(root, brass, Vector3(0, 0.194, 0), 0.170, 0.098, 0.07)
	cylinder(root, stem, Vector3(0, 1.03, 0), 0.081, 0.061, 1.61)
	for y: float in [0.34, 1.46, 1.80]:
		cylinder(root, gold, Vector3(0, y, 0), 0.096, 0.096, 0.041)
	if twin:
		block(root, enamel, Vector3(0, 2.03, 0), Vector3(0.13, 0.47, 0.13))
		block(root, brass, Vector3(0, 2.31, 0), Vector3(1.34, 0.075, 0.15))
		for side: int in [-1, 1]:
			var x := 0.52 * side
			tube(root, enamel, Vector3(0, 1.83, 0), Vector3(x * 0.67, 2.29, 0), 0.035)
			block(root, enamel, Vector3(x, 2.256, 0), Vector3(0.42, 0.080, 0.35))
			block(root, glass, Vector3(x, 2.045, 0), Vector3(0.345, 0.346, 0.27))
			block(root, brass, Vector3(x, 1.857, 0), Vector3(0.384, 0.047, 0.31))
			for y: float in [2.002, 2.110]:
				block(root, enamel, Vector3(x, y, 0), Vector3(0.365, 0.020, 0.286))
	else:
		for side: int in [-1, 1]:
			var x := 0.48 * side
			tube(root, brass, Vector3(0, 1.66, 0), Vector3(x * 0.72, 1.84, 0), 0.052)
			tube(root, gold, Vector3(x * 0.72, 1.84, 0), Vector3(x, 1.96, 0), 0.053)
			cup(root, Vector3(x, 2.12, 0), glass, brass, gold)
		cylinder(root, brass, Vector3(0, 1.99, 0), 0.075, 0.065, 0.33)
		cup(root, Vector3(0, 2.36, 0), glass, brass, gold)
	return root

func render(window: Window, twin: bool, swatch: Image) -> Image:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(528, 480)
	viewport.world_3d = World3D.new()
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	window.add_child(viewport)
	var post := fixture(twin, swatch)
	viewport.add_child(post)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("171b2b").srgb_to_linear()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("ccdae9")
	environment.ambient_light_energy = 0.56
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.glow_enabled = true
	environment.glow_intensity = 0.50
	environment.glow_hdr_threshold = 0.88
	viewport.world_3d.environment = environment
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-38, -34, 0)
	key.light_energy = 0.95
	post.add_child(key)
	var spill := OmniLight3D.new()
	spill.position = Vector3(0, 2.14, 0.39)
	spill.light_color = Color("ffcd82")
	spill.light_energy = 0.85
	spill.omni_range = 1.6
	post.add_child(spill)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.89
	camera.environment = environment
	viewport.add_child(camera)
	camera.position = Vector3(2.1, 2.42, 7.6)
	camera.look_at(Vector3(0, 1.31, 0))
	camera.make_current()
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.free()
	return image
