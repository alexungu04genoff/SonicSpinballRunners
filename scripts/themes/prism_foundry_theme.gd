extends "res://scripts/themes/theme_definition.gd"
## The glassworks uses the authored terrain and route UVs shared by Play Act and Prototype.
const ART := "res://assets/textures/prism_foundry/"
const Glassworks := preload("res://scripts/decor/prism_foundry_decor.gd")
const RouteShader := preload("res://scripts/themes/stardust_speedway.gdshader")
const Contour := preload("res://scripts/themes/egg_fleet_selected_materials.gd")
enum Chart { FLOOR, BORDER, WALL, FACADE, TREAD, GUARD, LOOP_SIDE, BANK }
const WALL_PERIOD := 0.80
const FACADE_PERIOD := 3.2
var _decor: Glassworks
var _ramp := {}
var _track := {}
var _sky := Sky.new()

func _init() -> void:
 theme_id = "prism_foundry"
 display_name = "Prism Foundry"
 edge_trim_color = Color("c57d49")
 floor_material = _surface("1B", Chart.FLOOR, 2.04)
 floor_material.set_shader_parameter("shadow_ink", Color("adb1fa"))
 floor_material.set_shader_parameter("light_ink", Color("bafffc"))
 floor_material.set_shader_parameter("finish", 0.59)
 top_material = _surface("5A", Chart.FLOOR, 1.36)
 top_material.set_shader_parameter("shadow_ink", Color("98e6fa"))
 top_material.set_shader_parameter("finish", 0.44)
 floor_border_width = 7.0
 top_border_width = 4.5
 floor_border_material = _surface("2A", Chart.BORDER, 0.52)
 top_border_material = _surface("6B", Chart.BORDER, 0.48)
 side_material = _surface("3A", Chart.WALL, WALL_PERIOD)
 cliff_material = _surface("9A", Chart.FACADE, FACADE_PERIOD)
 cliff_material.set_meta("contour_facade", true)
 var tread := _surface("7A", Chart.TREAD, 1.55)
 tread.set_meta("surface_distance_uv", true)
 var guard := _surface("8B", Chart.GUARD, 0.65)
 guard.set_meta("route_strip_uv", true)
 var bank := _surface("3B", Chart.BANK, WALL_PERIOD)
 var loop_wall := _surface("3B", Chart.LOOP_SIDE, WALL_PERIOD * 2.0)
 var cap := _surface("4A", Chart.LOOP_SIDE, WALL_PERIOD * 0.5)
 for mat: Material in [cap, loop_wall]: mat.set_meta("full_width_strip_uv", true)
 for mat: Material in [tread, bank, loop_wall]: mat.set_meta("atmosphere_hue", "ramps")
 for mat: Material in [guard, cap]: mat.set_meta("atmosphere_hue", "terrain_borders")
 var support := material(Color("99684b"))
 _ramp = {"deck": tread, "edge": guard, "border": guard, "fascia": guard, "support": support, "accent": support}
 _track = {"profile": &"bridge", "track": tread, "crown": tread, "wall": loop_wall, "trim": cap,
  "ramp_trim": guard, "ramp_wall": bank, "support": support}
 _decor = Glassworks.new()
 var paint := ProceduralSkyMaterial.new()
 paint.sky_top_color = Color("5899db")
 paint.sky_horizon_color = Color("bfdfed")
 paint.ground_horizon_color = paint.sky_horizon_color
 paint.ground_bottom_color = Color("628c9c")
 paint.sun_angle_max = 0.0
 _sky.sky_material = paint
 _sky.radiance_size = Sky.RADIANCE_SIZE_32

static func _texture(id: String) -> Texture2D:
 return preload("res://scripts/themes/dreamcast_textures.gd").texture(ART + id + ".png")

func _surface(id: String, chart: Chart, period: float) -> ShaderMaterial:
 var mat := ShaderMaterial.new()
 mat.resource_name = "Prism Foundry " + id
 mat.shader = RouteShader
 mat.set_shader_parameter("chart", chart)
 mat.set_shader_parameter("artwork", _texture(id))
 mat.set_shader_parameter("period", period)
 if chart in [Chart.WALL, Chart.FACADE]:
  mat.set_shader_parameter("coping", _texture("4A"))
  mat.set_shader_parameter("wall_panel", _texture("3A"))
 return mat

func wrap_wall_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return Contour.wrap_contour(mesh, outline, 1, WALL_PERIOD)

func wrap_facade_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return Contour.wrap_contour(mesh, outline, 0, FACADE_PERIOD)

func create_decor(_presentation: Node3D) -> RefCounted:
 return _decor

func configure_environment(p: Node3D) -> void:
 var env: Environment = p._world_environment.environment
 env.background_mode = Environment.BG_SKY
 env.sky = _sky

func terrain_track_style() -> Dictionary:
 return _track.duplicate()

func ramp_materials() -> Dictionary:
 return _ramp.duplicate()

func build_edges(p: Node3D) -> void:
 var layout := scenery_layout(p)
 var stations := [{"side": -1, "at": 0.23, "prop": "crucible_hoist"}, {"side": 1, "at": 0.47, "prop": "ribbon_bridge"},
  {"side": -1, "at": 0.77, "prop": "pipe_junction"}, {"side": 1, "at": 0.87, "prop": "furnace"}]
 for station: Dictionary in layout.plans(stations):
  var prop := _decor.model(station.prop)
  prop.rotation.y = float(station.side) * 0.20
  p.scenery_root.add_child(prop)
  if layout.place_group(p, prop, station.side, station.at, 16.0, -0.10):
   var foot := _decor.model("quay_foot")
   var footprint := prop.get_aabb()
   foot.scale = Vector3(footprint.size.x+0.12,6.45,footprint.size.z+0.12)
   foot.position = Vector3(footprint.get_center().x,footprint.position.y,footprint.get_center().z)
   prop.add_child(foot)
  else: prop.free()
 p.scenery_group_count = layout.occupied.size()

func build_background(p: Node3D) -> void:
 var bounds: Rect2 = p.table_bounds
 var root := Node3D.new()
 root.name = "CoolingCanalDistrict"
 root.position = p.map_point(bounds.get_center())
 p.scenery_root.add_child(root)
 # The shared scenery viewport follows successive courts upstream and downstream.
 var bays := maxi(5,ceili(bounds.size.y*p.SCALE/22.0)+2)
 root.add_child(_decor.canal_district((bays+1)*11.0,maxf(36.0,bounds.size.x*p.SCALE*0.5+24.0)))
 for i in range(-bays,bays+1):
  if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
  var z := i*11.0
  var phase := posmod(i,3)
  var west := _decor.bank_x(-1,z)
  var east := _decor.bank_x(1,z+4.0)
  var kiln: String = ["casting_hall","furnace","annealing_tower"][phase]
  var setback := .85 if posmod(i, 2) else 0.0
  _workshop(root,kiln,Vector3(west-2.85-setback,Glassworks.WEST_QUAY,z),1.12 if phase == 0 else 1.65,-.25+.36*setback)
  var cold: String = ["glasshouse","drawing_mill","glasshouse"][phase]
  _workshop(root,cold,Vector3(east+3.0,Glassworks.EAST_QUAY,z+4.0),1.22+.16*phase,.12-.27*setback)
  if phase != 1:
   _workshop(root,"drawing_mill",Vector3(east+6.85,Glassworks.EAST_QUAY,z-0.45),1.10,0.22)
   var sluice_z := z+1.00
   _workshop(root,"spillway",Vector3(_decor.bank_x(1,sluice_z),Glassworks.EAST_QUAY,sluice_z),1.0,0.0)
  if phase == 1:
   _workshop(root,"crucible_hoist",Vector3(west-1.42,Glassworks.WEST_QUAY,z+3.3),1.06,0.5)
  if posmod(i,2) == 0:
   var crossing := z-4.1
   var a := _decor.bank_x(-1,crossing)-0.58
   var b := _decor.bank_x(1,crossing)+0.58
   var bridge := _decor.model("prism_span")
   bridge.transform = Transform3D(Basis(Vector3((b-a)/6.0,(Glassworks.EAST_QUAY-Glassworks.WEST_QUAY)/6.0,0),
    Vector3.UP,Vector3.BACK),Vector3((a+b)*0.5,(Glassworks.WEST_QUAY+Glassworks.EAST_QUAY)*0.5,crossing))
   root.add_child(bridge)
  if phase == 2:
   _workshop(root,"cooling_aqueduct",Vector3(east+8.8,Glassworks.EAST_QUAY,z+1.5),1.82,-0.6)
  else:
   _workshop(root,"annealing_tower",Vector3(west-7.9,Glassworks.WEST_QUAY,z-2.1),1.56+.52*setback,0.42)

func _workshop(root: Node3D, id: String, at: Vector3, size: float, yaw: float) -> void:
 var prop := _decor.model(id)
 prop.position = at
 prop.rotation.y = yaw
 prop.scale = Vector3.ONE*size
 root.add_child(prop)
