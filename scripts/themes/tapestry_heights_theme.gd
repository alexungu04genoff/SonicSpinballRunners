extends "res://scripts/themes/theme_definition.gd"
## Collisionless mountain workshops and the approved woven court.
const Workshop := preload("res://scripts/decor/tapestry_heights_decor.gd")
const Valley := preload("res://scripts/decor/tapestry_valley.gd")
const Route := preload("res://scripts/themes/stardust_speedway.gdshader")
const Contour := preload("res://scripts/themes/egg_fleet_selected_materials.gd")
const Contact := preload("res://scripts/authored_act/teleporter.gd")
const MechanicsVisual := preload("res://scripts/authored_act/mechanics_presentation.gd")
enum Chart { FLOOR, BORDER, WALL, FACADE, TREAD, GUARD, LOOP_SIDE, BANK }
const WALL_PERIOD := .80
const FACADE_PERIOD := 2.45
const PANEL_WIDTH := .75
var _shop := Workshop.new()
var _valley := Valley.new(_shop)
var _sky := Sky.new()
var _ramp := {}
var _track := {}

func _init() -> void:
	theme_id = "tapestry_heights"
	display_name = "Tapestry Heights"
	edge_trim_color = Color("b76c47")
	var flax := ShaderMaterial.new()
	flax.resource_name = "Tapestry Heights 1A"
	flax.shader = preload("res://scripts/themes/tapestry_floor.gdshader")
	flax.set_shader_parameter("artwork",Workshop.texture("1A"))
	flax.set_shader_parameter("flower",Workshop.texture("1A-inlay"))
	flax.set_shader_parameter("panel_width",PANEL_WIDTH)
	floor_material = flax
	top_material = _surface("5A",Chart.FLOOR,1.50)
	top_material.set_shader_parameter("shadow_ink",Color("c7a6eb"))
	top_material.set_shader_parameter("light_ink",Color("ffecca"))
	top_material.set_shader_parameter("finish",.88)
	floor_border_width = 7.
	top_border_width = 4.5
	floor_border_material = _surface("2A",Chart.BORDER,.61)
	top_border_material = _surface("6B",Chart.BORDER,.53)
	side_material = _surface("3A",Chart.WALL,WALL_PERIOD)
	cliff_material = _surface("9A",Chart.FACADE,FACADE_PERIOD)
	cliff_material.set_meta("contour_facade",true)
	var deck := _surface("7A",Chart.TREAD,1.56)
	deck.set_meta("surface_distance_uv",true)
	var guard := _surface("8A",Chart.GUARD,.64)
	guard.set_meta("route_strip_uv",true)
	var wall := _surface("3A",Chart.LOOP_SIDE,1.42)
	var cap := _surface("4B",Chart.LOOP_SIDE,.40)
	var bank := _surface("3A",Chart.BANK,WALL_PERIOD)
	for mat: Material in [wall,cap]: mat.set_meta("full_width_strip_uv",true)
	for mat: Material in [deck,wall,bank]: mat.set_meta("atmosphere_hue","ramps")
	for mat: Material in [guard,cap]: mat.set_meta("atmosphere_hue","terrain_borders")
	var support: Material = _shop.finishes["10B"]
	_ramp = {"deck":deck,"edge":guard,"border":guard,"fascia":guard,"support":support,"accent":_shop.finishes.cut}
	_track = {"profile":&"bridge","track":deck,"crown":deck,"wall":wall,"trim":cap,
		"ramp_trim":guard,"ramp_wall":bank,"support":support}
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("76a7db")
	sky_mat.sky_horizon_color = Color("cedee6")
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky_mat.ground_bottom_color = Color("8ba3bb")
	sky_mat.sun_angle_max = 0.
	_sky.sky_material = sky_mat
	_sky.radiance_size = Sky.RADIANCE_SIZE_32

func _surface(id: String, chart: Chart, period: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.resource_name = "Tapestry Heights "+id
	if chart==Chart.TREAD:
		mat.shader = preload("res://scripts/themes/amber_archive_tread.gdshader")
	else:
		mat.shader = Route
		mat.set_shader_parameter("chart",chart)
	mat.set_shader_parameter("artwork",Workshop.texture(id))
	mat.set_shader_parameter("period",period)
	if chart in [Chart.WALL,Chart.FACADE]:
		mat.set_shader_parameter("wall_panel",Workshop.texture("3A"))
		mat.set_shader_parameter("coping",Workshop.texture("4B"))
	return mat

func wrap_wall_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
	return Contour.wrap_contour(mesh,outline,1,WALL_PERIOD)

func wrap_facade_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
	return Contour.wrap_contour(mesh,outline,0,FACADE_PERIOD)

func create_decor(_p: Node3D) -> RefCounted:
	return _shop

func ramp_materials() -> Dictionary:
	return _ramp.duplicate()

func terrain_track_style() -> Dictionary:
	return _track.duplicate()

func configure_environment(p: Node3D) -> void:
	p._world_environment.environment.background_mode = Environment.BG_SKY
	p._world_environment.environment.sky = _sky
	if not is_instance_valid(p.terrain_root): return
	var floor_mesh: MeshInstance3D = p.terrain_root.get_node_or_null("AuthoredPlayfieldFloor/GrassCap")
	if floor_mesh and not floor_mesh.has_meta("woven_apron"):
		_weave_aprons(p,floor_mesh)
		floor_mesh.set_meta("woven_apron",true)
	# These are the existing cosmetic material instances; hit animations own their state colors.
	var dye := {"rubber":"aa4458","face":"358985","trim":"d5a25e","mark":"f7e3b5","paddle":"bf7763","base":"695041"}
	for key: String in dye:
		var mat: ShaderMaterial = p._pinball_materials.get(key)
		if mat:
			mat.set_shader_parameter("paint",Color(dye[key]))
			if key in ["paddle","base"]:
				mat.set_shader_parameter("surface_art",Workshop.texture("10B"))

func _weave_aprons(p: Node3D, surface: MeshInstance3D) -> void:
	var outline: PackedVector2Array = p.authored_floor_outline
	if outline.size()<3: return
	var bounds := Rect2(outline[0],Vector2.ZERO)
	for v: Vector2 in outline: bounds = bounds.expand(v)
	# The outer petals span 91% of a panel. Reserve their radius around every foreground object.
	var pitch: float = PANEL_WIDTH/p.SCALE
	var clearance := pitch*.455+1.
	var pads: Array[Rect2] = []
	for ring: MeshInstance3D in p.ring_visuals:
		pads.append(Rect2(p.unmap_point(ring.position),Vector2.ZERO).grow(7.))
	for pivot: Node3D in p.flipper_visuals:
		var bb := SceneryLayout.group_bounds(pivot)
		pads.append(_canvas_box(bb,p.SCALE).grow(p.authored_cell_size*.30))
	for pivot: Node3D in p.bumper_visuals.values():
		pads.append(_canvas_box(SceneryLayout.group_bounds(pivot),p.SCALE))
	for child in p.get_children():
		if child is MechanicsVisual:
			for actor in child.get_children():
				if actor is Node3D: pads.append(_canvas_box(SceneryLayout.group_bounds(actor),p.SCALE))
	var grid := Vector2i((bounds.size/(pitch*2.)).ceil()).max(Vector2i.ONE)
	var layout := Image.create_empty(grid.x,grid.y,false,Image.FORMAT_RGBA8)
	layout.fill(Color.BLACK)
	var perimeter := outline.duplicate()
	perimeter.append(outline[0])
	for y in grid.y:
		for x in grid.x:
			# Keep the four-panel cadence. Slide a flower a few warp ends to clear nearby Rings.
			var start := posmod(x+y,4)
			var block := bounds.position+Vector2(x,y)*pitch*2.
			var seat := _flower_seat(p,block,pitch,clearance,start,outline,perimeter,pads)
			if seat.is_finite():
				layout.set_pixel(x,y,Color(seat.x/255.,seat.y/255.,1.))
	var localized: ShaderMaterial = surface.get_active_material(0).duplicate()
	localized.set_shader_parameter("first_panel",bounds.position*p.SCALE)
	localized.set_shader_parameter("inlay_layout",ImageTexture.create_from_image(layout))
	surface.material_override = localized

func _flower_seat(p: Node3D, block: Vector2, pitch: float, clearance: float, start: int, outline: PackedVector2Array, perimeter: PackedVector2Array, pads: Array[Rect2]) -> Vector2:
	for attempt in 4:
		var i := (start+attempt)%4
		var origin := Vector2(8+16*(i%2),8+16*(i/2))
		for nudge: Vector2 in [Vector2.ZERO,Vector2(4,0),Vector2(-4,0),Vector2(0,4),Vector2(0,-4),Vector2(4,4),Vector2(-4,-4),Vector2(4,-4),Vector2(-4,4)]:
			var offset := origin+nudge
			if offset.x<8 or offset.y<8 or offset.x>24 or offset.y>24: continue
			if _open_cloth(p,block+offset*(pitch/16.),clearance,outline,perimeter,pads): return offset
	return Vector2.INF

func _open_cloth(p: Node3D, center: Vector2, radius: float, outline: PackedVector2Array, perimeter: PackedVector2Array, pads: Array[Rect2]) -> bool:
	if not Geometry2D.is_point_in_polygon(center,outline) or Contact.near_outline(center,perimeter,false,radius):
		return false
	for pad in pads:
		if center.distance_squared_to(center.clamp(pad.position,pad.end))<radius*radius: return false
	for area: PackedVector2Array in p.authored_terrain_polygons:
		if Contact.near_outline(center,area,true,radius): return false
	for path: PackedVector2Array in p.authored_open_paths:
		if Contact.near_outline(center,path,false,radius): return false
	return true

func _canvas_box(box: AABB, scale_factor: float) -> Rect2:
	return Rect2(Vector2(box.position.x,box.position.z)/scale_factor,Vector2(box.size.x,box.size.z)/scale_factor)

func build_edges(p: Node3D) -> void:
	var layout := scenery_layout(p)
	var stations := [{"side":-1,"at":.16,"prop":"sail_mill"},{"side":1,"at":.39,"prop":"drum_winder"},
		{"side":-1,"at":.63,"prop":"master_loom"},{"side":1,"at":.85,"prop":"drying_rack"}]
	for plan: Dictionary in layout.plans(stations):
		var terrace := _valley.local_terrace(plan.prop)
		terrace.rotation.y = float(plan.side)*-.35
		p.scenery_root.add_child(terrace)
		if not layout.place_group(p,terrace,plan.side,plan.at,12.,-.28):
			terrace.free()
	p.scenery_group_count = layout.occupied.size()

func build_background(p: Node3D) -> void:
	_valley.build(p)
