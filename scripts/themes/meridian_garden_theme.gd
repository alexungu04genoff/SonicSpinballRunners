extends "res://scripts/themes/theme_definition.gd"
## Original Zone material review on the normal Prototype Act renderer.
const ART := "res://assets/textures/meridian_garden/"
const Decor := preload("res://scripts/decor/meridian_garden_decor.gd")
# This existing albedo chart handles contour strips, full-width treads and merged facades.
const ROUTE_SHADER := preload("res://scripts/themes/stardust_speedway.gdshader")
const Contour := preload("res://scripts/themes/egg_fleet_selected_materials.gd")
const WALL_PERIOD := 0.80
const FACADE_PERIOD := 3.20
enum Chart { FLOOR, BORDER, WALL, FACADE, TREAD, GUARD, LOOP_SIDE, BANK }
var _decor: Decor
var _deck: Material
var _guard: Material
var _loop_wall: Material
var _cap: Material
var _bank: Material
var _support: Material
var _sky := Sky.new()

func _init() -> void:
 theme_id = "meridian_garden"
 display_name = "Meridian Garden"
 edge_trim_color = Color("ba895e")
 floor_material = _surface("1B", Chart.FLOOR, 2.40)
 floor_material.set_shader_parameter("shadow_ink", Color("b8e4df"))
 floor_material.set_shader_parameter("light_ink", Color("eefddc"))
 floor_material.set_shader_parameter("finish", 0.89)
 top_material = _surface("5A", Chart.FLOOR, 1.60)
 top_material.set_shader_parameter("shadow_ink", Color("79beb5"))
 top_material.set_shader_parameter("finish", 0.58)
 floor_border_width = 7.0
 top_border_width = 4.0
 floor_border_material = _surface("2B", Chart.BORDER, 0.44)
 top_border_material = _surface("6A", Chart.BORDER, 0.34)
 side_material = _surface("3A", Chart.WALL, WALL_PERIOD)
 cliff_material = _surface("9A", Chart.FACADE, FACADE_PERIOD)
 cliff_material.set_meta("contour_facade", true)
 _deck = _surface("7A", Chart.TREAD, 1.65)
 _deck.set_meta("surface_distance_uv", true)
 _guard = _surface("8B", Chart.GUARD, 0.64)
 _guard.set_meta("route_strip_uv", true)
 _loop_wall = _surface("3A", Chart.LOOP_SIDE, WALL_PERIOD * 2.0)
 _cap = _surface("4A", Chart.LOOP_SIDE, WALL_PERIOD * 0.5)
 _bank = _surface("3A", Chart.BANK, WALL_PERIOD)
 for mat: Material in [_loop_wall, _cap]: mat.set_meta("full_width_strip_uv", true)
 for mat: Material in [_deck, _loop_wall, _bank]: mat.set_meta("atmosphere_hue", "ramps")
 for mat: Material in [_guard, _cap]: mat.set_meta("atmosphere_hue", "terrain_borders")
 _support = material(Color("8e7253"))
 _decor = Decor.new(_texture("10A"), _texture("11B"), _texture("12B"))
 var sky_paint := ProceduralSkyMaterial.new()
 sky_paint.sky_top_color = Color("7ea9cf")
 sky_paint.sky_horizon_color = Color("c9dcd2")
 sky_paint.ground_horizon_color = Color("c9dcd2")
 sky_paint.ground_bottom_color = Color("759787")
 sky_paint.sun_angle_max = 0.0
 _sky.sky_material = sky_paint
 _sky.radiance_size = Sky.RADIANCE_SIZE_32

func _texture(id: String) -> Texture2D:
 return preload("res://scripts/themes/dreamcast_textures.gd").texture(ART + id + ".png")

func _surface(id: String, chart: Chart, period: float) -> ShaderMaterial:
 var mat := ShaderMaterial.new()
 mat.resource_name = "Meridian Garden " + id
 mat.shader = ROUTE_SHADER
 mat.set_shader_parameter("artwork", _texture(id))
 mat.set_shader_parameter("chart", chart)
 mat.set_shader_parameter("period", period)
 if chart in [Chart.WALL, Chart.FACADE]:
  mat.set_shader_parameter("wall_panel", _texture("3A"))
  mat.set_shader_parameter("coping", _texture("4A"))
 return mat

func wrap_wall_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return Contour.wrap_contour(mesh, outline, 1, WALL_PERIOD)

func wrap_facade_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return Contour.wrap_contour(mesh, outline, 0, FACADE_PERIOD)

func create_decor(_presentation: Node3D) -> RefCounted:
 return _decor

func ramp_materials() -> Dictionary:
 return {"deck": _deck, "edge": _guard, "border": _guard, "fascia": _guard,
  "support": _support, "accent": _support}

func terrain_track_style() -> Dictionary:
 return {"profile": &"bridge", "track": _deck, "crown": _deck, "wall": _loop_wall,
  "trim": _cap, "ramp_trim": _guard, "ramp_wall": _bank, "support": _support}

func configure_environment(p: Node3D) -> void:
 var env: Environment = p._world_environment.environment
 env.background_mode = Environment.BG_SKY
 env.sky = _sky

func build_edges(p: Node3D) -> void:
 var layout := scenery_layout(p)
 var root := Node3D.new()
 root.name = "MeridianGardenBorders"
 p.scenery_root.add_child(root)
 var arrangements := [{"side": -1, "at": 0.19, "prop": "dial_bed"}, {"side": 1, "at": 0.51, "prop": "seedpod_cup"},
  {"side": -1, "at": 0.84, "prop": "root_pillar"}]
 for plan: Dictionary in layout.plans(arrangements):
  var garden := _decor.model(plan.prop)
  root.add_child(garden)
  garden.rotation.y = float(plan.side) * 0.35
  garden.scale = Vector3.ONE * layout.varied("bed/" + str(plan.id), 1.10, 0.12)
  if layout.place_group(p, garden, plan.side, plan.at, 8.0, -0.22):
   var foot := _decor.model("garden_foot")
   var footprint := garden.get_aabb()
   foot.scale = Vector3(footprint.size.x+0.14,6.15/garden.scale.y,footprint.size.z+0.14)
   foot.position = Vector3(footprint.get_center().x,footprint.position.y,footprint.get_center().z)
   garden.add_child(foot)
  else: garden.free()
 p.scenery_group_count = layout.occupied.size()

func build_background(p: Node3D) -> void:
 var bounds: Rect2 = p.table_bounds
 var root := Node3D.new()
 root.name = "MeridianObservatoryPark"
 root.position = p.map_point(bounds.get_center())+Vector3.DOWN*5.25
 p.scenery_root.add_child(root)
 var bays := maxi(4,ceili(bounds.size.y*p.SCALE/28.0)+2)
 root.add_child(_decor.park_floor(Vector2(maxf(80.0,bounds.size.x*p.SCALE+54.0),(bays+1)*28.0)))
 # Both sides open onto the north-south meridian. The eastern courts sit half a bay downstream.
 for i in range(-bays,bays+1):
  if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
  var z := i*14.0
  var phase := posmod(i,3)
  var recess := posmod(i, 2) == 1
  var west := Vector3(-5.85-0.42*phase,0,z-2.0)
  var east := Vector3(5.5+0.25*phase+(1.1 if recess else 0.0),0,z+7.5)
  var court: String = ["clock_parterre","lily_court","garden_terrace"][phase]
  _garden(root,court,west,1.18 if phase != 2 else 1.65,0.12*phase)
  court = ["lily_court","clock_parterre","clock_spring"][phase]
  _garden(root,court,east,1.42 if recess else 1.14,.28 if recess else -.34)
  _garden(root,"fern_grove",west+Vector3(-1.35,0,4.90),1.20+0.16*(phase%2),0.60+i)
  _garden(root,"fern_grove",east+Vector3(1.40,0,-4.43),1.08+0.15*phase,2.1-i)
  _garden(root,"herb_border",Vector3(-2.70-.26*phase,0,z+8.22),1.08,.32-.23*phase)
  _garden(root,"herb_border",Vector3(2.89,0,z+1.26),.90 if recess else 1.16,PI+.16)
  if phase == 1:
   _garden(root,"garden_terrace",Vector3(10.3,0,z+1.3),1.64,1.0)
  else:
   _garden(root,"sighting_arch",Vector3(-10.0,0,z+4.0),1.22,PI*0.42)
  _garden(root,"fern_grove",Vector3(11.9,0,z+7.0),1.72,i*1.14)
  _garden(root,"fern_grove",Vector3(-12.2,0,z-2.6),1.48,i*0.82)

func _garden(root: Node3D, id: String, at: Vector3, size: float, yaw: float) -> void:
 var prop := _decor.model(id)
 prop.position = at
 prop.scale = Vector3.ONE*size
 prop.rotation.y = yaw
 root.add_child(prop)
