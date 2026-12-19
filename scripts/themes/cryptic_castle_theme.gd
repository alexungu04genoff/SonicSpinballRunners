extends "res://scripts/themes/theme_definition.gd"
## Selected GameCube-inspired castle materials in the shared authored Act renderer.
const Castle := preload("res://scripts/decor/cryptic_castle_decor.gd")
const Court := preload("res://scripts/decor/cryptic_castle_courtyard.gd")
const Textures := preload("res://scripts/themes/dreamcast_textures.gd")
const Route := preload("res://scripts/themes/stardust_speedway.gdshader")
const Contour := preload("res://scripts/themes/egg_fleet_selected_materials.gd")
const ART := "res://assets/textures/cryptic_castle/"
const IDS := ["1A","2A","3A","4B","5A","6B","7B","8A","9B","10B","11A","12A","13A","6B-emission"]
enum Chart { FLOOR, BORDER, WALL, FACADE, TREAD, GUARD, LOOP_SIDE, BANK }
const WALL_PERIOD := .80
const FACADE_PERIOD := 1.55
var _textures := {}
var _castle: Castle
var _sky := Sky.new()
var _ramp := {}
var _track := {}

func _init() -> void:
	theme_id = "cryptic_castle"
	display_name = "Cryptic Castle"
	edge_trim_color = Color("98795e")
	for id: String in IDS:
		_textures[id] = Textures.texture(ART + id + ".png")
	_castle = Castle.new(_textures)
	floor_material = _surface("1A",Chart.FLOOR,1.86)
	floor_material.set_shader_parameter("shadow_ink",Color("a988c4"))
	floor_material.set_shader_parameter("light_ink",Color("eae1ff"))
	floor_material.set_shader_parameter("finish",0.92)
	top_material = _surface("5A",Chart.FLOOR,1.24)
	top_material.set_shader_parameter("shadow_ink",Color("ad91b4"))
	top_material.set_shader_parameter("light_ink",Color("ffdda5"))
	floor_border_material = _surface("2A",Chart.BORDER,.79)
	top_border_material = _surface("6B",Chart.BORDER,.72)
	floor_border_width = 7.0
	top_border_width = 5.2
	side_material = _surface("3A",Chart.WALL,WALL_PERIOD)
	cliff_material = _surface("9B",Chart.FACADE,FACADE_PERIOD)
	cliff_material.set_meta("contour_facade",true)
	var deck := _surface("7B",Chart.TREAD,1.54)
	var guard := _surface("8A",Chart.GUARD,.79)
	var wall := _surface("3A",Chart.LOOP_SIDE,1.3)
	var cap := _surface("4B",Chart.LOOP_SIDE,.64)
	var bank := _surface("3A",Chart.BANK,WALL_PERIOD)
	deck.set_meta("surface_distance_uv",true)
	guard.set_meta("route_strip_uv",true)
	for mat: Material in [wall,cap]: mat.set_meta("full_width_strip_uv",true)
	for mat: Material in [deck,wall,bank]: mat.set_meta("atmosphere_hue","ramps")
	for mat: Material in [guard,cap]: mat.set_meta("atmosphere_hue","terrain_borders")
	var support: Material = _castle.finishes.umber
	_ramp = {"deck":deck,"edge":guard,"border":guard,"fascia":guard,"support":support,"accent":_castle.finishes.brass}
	_track = {"profile":&"bridge","track":deck,"crown":deck,"wall":wall,"trim":cap,
		"ramp_trim":guard,"ramp_wall":bank,"support":support}
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = preload("res://scripts/decor/cryptic_castle_sky.gdshader")
	sky_mat.set_shader_parameter("storm",_textures["13A"])
	_sky.sky_material = sky_mat
	_sky.radiance_size = Sky.RADIANCE_SIZE_32

func _surface(id: String, chart: Chart, period: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.resource_name = "Cryptic Castle "+id
	if id=="6B":
		mat.shader = preload("res://scripts/themes/cryptic_castle_embers.gdshader")
		mat.set_shader_parameter("apertures",_textures["6B-emission"])
	elif chart==Chart.TREAD:
		mat.shader = preload("res://scripts/themes/amber_archive_tread.gdshader")
	else:
		mat.shader = Route
		mat.set_shader_parameter("chart",chart)
		if chart in [Chart.WALL,Chart.FACADE]:
			mat.set_shader_parameter("wall_panel",_textures["3A"])
			mat.set_shader_parameter("coping",_textures["4B"])
	mat.set_shader_parameter("artwork",_textures[id])
	mat.set_shader_parameter("period",period)
	return mat

func wrap_wall_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
	return Contour.wrap_contour(mesh,outline,1,WALL_PERIOD)

func wrap_facade_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
	return Contour.wrap_contour(mesh,outline,0,FACADE_PERIOD)

func create_decor(_p: Node3D) -> RefCounted:
	return _castle

func ramp_materials() -> Dictionary:
	return _ramp.duplicate()

func terrain_track_style() -> Dictionary:
	return _track.duplicate()

func configure_environment(p: Node3D) -> void:
	var env: Environment = p._world_environment.environment
	env.background_mode = Environment.BG_SKY
	env.sky = _sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_color = Color("c4b8cb")
	env.ambient_light_energy = .58
	env.background_energy_multiplier = .70
	env.fog_enabled = true
	env.fog_density = .014
	env.fog_light_color = Color("705366")
	env.fog_light_energy = .56
	env.fog_sky_affect = .08
	p._key_light.light_color = Color("ffe0b9")
	p._key_light.light_energy = 1.04

func build_edges(p: Node3D) -> void:
	var layout := scenery_layout(p)
	var court := Court.new(_castle)
	var stations := [{"side":-1,"at":.14,"prop":"graveyard_yew"},{"side":1,"at":.37,"prop":"crypt_chapel"},
		{"side":-1,"at":.65,"prop":"watchfire_belfry"},{"side":1,"at":.85,"prop":"pumpkin_lantern"}]
	for station: Dictionary in layout.plans(stations):
		var prop := _castle.model(station.prop)
		prop.rotation.y = float(station.side)*-.25
		var box := prop.get_aabb()
		var ledge := MeshInstance3D.new()
		var b := Court.Builder.new(_castle.finishes)
		court.island(b,Vector3(box.get_center().x,0,box.get_center().z),box.size.x+.30,box.size.z+.30,"1A")
		ledge.mesh = b.finish("edge terrace")
		ledge.mesh.resource_name = "Cryptic Castle edge terrace"
		prop.add_child(ledge)
		p.scenery_root.add_child(prop)
		if not layout.place_group(p,prop,station.side,station.at,16.0,-.20):
			prop.free()
	p.scenery_group_count = layout.occupied.size()

func build_background(p: Node3D) -> void:
	var builder := Court.new(_castle)
	var court := builder.build()
	court.position = p.map_point(p.table_bounds.get_center()) + Vector3(0,-5.7,15.0)
	court.rotation.y = -.56
	p.scenery_root.add_child(court)
	# The shared background runs the length of the four courts. Its lower gallery
	# joins the cemetery and chapel at their existing landing heights.
	var gallery := Node3D.new()
	gallery.name = "OuterWardGallery"
	gallery.position = court.position
	p.scenery_root.add_child(gallery)
	var b := Court.Builder.new(_castle.finishes)
	var west := court.basis*Vector3(-5,-.72,1.8)
	var east := court.basis*Vector3(6.6,.24,-1.5)
	for s: int in [-1,1]:
		var landing := west if s<0 else east
		var mid := Vector3(s*(5.6 if s<0 else 6.7),-.64,7.8+s)
		var low := Vector3(s*(4.8 if s<0 else 5.9),-1.10,15.2+s)
		builder.island(b,mid,3.9,4.0,"3A")
		builder.island(b,low,5.1,4.6,"1A")
		builder.bridge(b,landing,mid,1.13,2)
		builder.bridge(b,mid,low,1.20,3)
		builder.curtain(b,low+Vector3(s*1.7,0,-1.2),low+Vector3(s*1.7,0,1.35),.71)
		for stop: Array in [[mid,"watchfire_belfry" if s<0 else "crypt_chapel",1.24],
				[low,"lantern_keep" if s<0 else "graveyard_yew",1.43]]:
			var prop := _castle.model(stop[1])
			prop.position = stop[0]
			prop.rotation.y = s*-.32
			prop.scale *= float(stop[2])
			gallery.add_child(prop)
	builder.bridge(b,Vector3(-4.8,-1.10,14.2),Vector3(5.9,-1.10,16.2),1.01,4,false,true)
	var mesh := MeshInstance3D.new()
	mesh.mesh = b.finish("outer ward")
	mesh.mesh.resource_name = "Cryptic Castle outer ward"
	gallery.add_child(mesh)
