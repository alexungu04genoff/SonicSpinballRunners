extends "res://scripts/themes/theme_definition.gd"
## Collisionless fossil canyon built around the authored route.
const Quarry := preload("res://scripts/decor/amber_archive_decor.gd")
const Route := preload("res://scripts/themes/stardust_speedway.gdshader")
const Contour := preload("res://scripts/themes/egg_fleet_selected_materials.gd")
enum Chart { FLOOR, BORDER, WALL, FACADE, TREAD, GUARD, LOOP_SIDE, BANK }
const WALL_PERIOD := 0.80
const FACADE_PERIOD := 3.2
var _decor := Quarry.new()
var _ramp := {}
var _track := {}
var _sky := Sky.new()

func _init() -> void:
 theme_id = "amber_archive"
 display_name = "Amber Archive"
 edge_trim_color = Color("ac7552")
 floor_material = _surface("1A", Chart.FLOOR, 1.95)
 floor_material.set_shader_parameter("shadow_ink", Color("e6ad99"))
 floor_material.set_shader_parameter("light_ink", Color("fff3db"))
 floor_material.set_shader_parameter("finish", 0.90)
 top_material = _surface("5B", Chart.FLOOR, 1.30)
 top_material.set_shader_parameter("shadow_ink", Color("e79178"))
 top_material.set_shader_parameter("finish", 0.56)
 floor_border_width = 7.0
 top_border_width = 4.5
 floor_border_material = _surface("2B", Chart.BORDER, 0.57)
 top_border_material = _surface("6B", Chart.BORDER, 0.54)
 side_material = _surface("3B", Chart.WALL, WALL_PERIOD)
 cliff_material = _surface("9A", Chart.FACADE, FACADE_PERIOD)
 cliff_material.set_meta("contour_facade", true)
 var deck := _surface("7B", Chart.TREAD, 1.50)
 deck.set_meta("surface_distance_uv", true)
 var guard := _surface("8A", Chart.GUARD, 0.64)
 guard.set_meta("route_strip_uv", true)
 var wall := _surface("3B", Chart.LOOP_SIDE, 1.60)
 var cap := _surface("4B", Chart.LOOP_SIDE, 0.40)
 var bank := _surface("3B", Chart.BANK, WALL_PERIOD)
 for mat: Material in [wall, cap]: mat.set_meta("full_width_strip_uv", true)
 for mat: Material in [deck, wall, bank]: mat.set_meta("atmosphere_hue", "ramps")
 for mat: Material in [guard, cap]: mat.set_meta("atmosphere_hue", "terrain_borders")
 var support := material(Color("86634f"))
 _ramp = {"deck": deck, "edge": guard, "border": guard, "fascia": guard, "support": support, "accent": support}
 _track = {"profile": &"bridge", "track": deck, "crown": deck, "wall": wall, "trim": cap,
  "ramp_trim": guard, "ramp_wall": bank, "support": support}
 var paint := ProceduralSkyMaterial.new()
 paint.sky_top_color = Color("759fcc")
 paint.sky_horizon_color = Color("ead0ac")
 paint.ground_horizon_color = paint.sky_horizon_color
 paint.ground_bottom_color = Color("947568")
 paint.sun_angle_max = 0.0
 _sky.sky_material = paint
 _sky.radiance_size = Sky.RADIANCE_SIZE_32

func _surface(id: String, chart: Chart, period: float) -> ShaderMaterial:
 var mat := ShaderMaterial.new()
 mat.resource_name = "Amber Archive " + id
 if chart == Chart.TREAD:
  mat.shader = preload("res://scripts/themes/amber_archive_tread.gdshader")
 else:
  mat.shader = Route
  mat.set_shader_parameter("chart", chart)
 mat.set_shader_parameter("artwork", Quarry.texture(id))
 mat.set_shader_parameter("period", period)
 if chart in [Chart.WALL, Chart.FACADE]:
  mat.set_shader_parameter("wall_panel", Quarry.texture("3B"))
  mat.set_shader_parameter("coping", Quarry.texture("4B"))
 return mat

func wrap_wall_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return Contour.wrap_contour(mesh, outline, 1, WALL_PERIOD)

func wrap_facade_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return Contour.wrap_contour(mesh, outline, 0, FACADE_PERIOD)

func create_decor(_presentation: Node3D) -> RefCounted:
 return _decor

func ramp_materials() -> Dictionary:
 return _ramp.duplicate()

func terrain_track_style() -> Dictionary:
 return _track.duplicate()

func configure_environment(p: Node3D) -> void:
 p._world_environment.environment.background_mode = Environment.BG_SKY
 p._world_environment.environment.sky = _sky

func build_edges(p: Node3D) -> void:
 var layout := scenery_layout(p)
 var stations := [{"side": -1, "at": 0.16, "prop": "fossil_skull"}, {"side": 1, "at": 0.39, "prop": "amber_display"},
  {"side": -1, "at": 0.66, "prop": "quarry_hoist"}, {"side": 1, "at": 0.86, "prop": "sapphire_cluster"}]
 for station: Dictionary in layout.plans(stations):
  var prop := _decor.model(station.prop)
  prop.rotation.y = float(station.side) * 0.28
  p.scenery_root.add_child(prop)
  if layout.place_group(p, prop, station.side, station.at, 12.0, -0.15):
   var footing := _decor.model("rock_foot")
   var box := prop.get_aabb()
   footing.scale = Vector3(box.size.x + 0.18, 5.85, box.size.z + 0.18)
   footing.position = Vector3(box.get_center().x, box.position.y, box.get_center().z)
   prop.add_child(footing)
  else: prop.free()
 p.scenery_group_count = layout.occupied.size()

func build_background(p: Node3D) -> void:
 var bounds: Rect2 = p.table_bounds
 var root := Node3D.new()
 root.name = "ArchiveExcavation"
 root.position = p.map_point(bounds.get_center())
 p.scenery_root.add_child(root)
 var bays := maxi(5, ceili(bounds.size.y * p.SCALE / 26.0) + 2)
 root.add_child(_decor.canyon((bays + 1) * 13.0, maxf(34.0, bounds.size.x * p.SCALE * 0.5 + 24.0)))
 for i in range(-bays, bays + 1):
  if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
  var z := i * 13.0
  var phase := posmod(i, 4)
  var west := _decor.bank_x(-1,z)
  var east := _decor.bank_x(1,z + 3.2)
  if phase in [0,2]:
   var by_bridge := phase == 2
   _place(root,"rib_corridor",Vector3(west - 1.75,Quarry.BENCH,z),1.10 if by_bridge else 1.35,-.18 if by_bridge else .12)
   _place(root,"archive_hall",Vector3(east + 4.65,Quarry.RIM,z + 3.2),1.52 if by_bridge else 1.22,-1.06)
  else:
   _place(root,"quarry_hoist",Vector3(west - 1.12,Quarry.BENCH,z),1.20,-0.23)
   _place(root,"specimen_crate",Vector3(west - 2.45,Quarry.BENCH,z + 1.3),1.11,0.32)
   var exhibit := "amber_monolith" if phase == 1 else "fossil_skull"
   _place(root,exhibit,Vector3(east + 1.65,Quarry.BENCH,z + 3.2),1.24,-0.50)
  _place(root,"sapphire_cluster",Vector3(west - 4.55,Quarry.RIM,z - 2.6),1.55 + 0.27*phase,0.77*i)
  _place(root,"cycad_bed",Vector3(east + 1.45,Quarry.BENCH,z - 0.9),1.15+.16*phase,0.55*i)
  if phase == 3:
   _place(root,"cycad_bed",Vector3(east + .98,Quarry.BENCH,z - 2.44),.84,-.45)
  if phase == 2:
   var crossing := z + 4.65
   var left := _decor.bank_x(-1,crossing) - 0.42
   var right := _decor.bank_x(1,crossing) + 0.42
   var bridge := _decor.model("dig_bridge")
   bridge.scale.x = (right - left) / 4.0
   bridge.position = Vector3((left + right) * 0.5, Quarry.BENCH, crossing)
   root.add_child(bridge)
  if phase == 0:
   _place(root,"petrified_trunk",Vector3(_decor.bank_x(0,z),Quarry.BASIN,z - 2.2),1.65,0.62)
  # High, uneven mesa silhouettes sit behind the inhabited shelves.
  var side := -1 if phase in [0,3] else 1
  var mesa := _decor.model("rock_foot")
  mesa.position = Vector3(_decor.bank_x(side,z)+side*(11.7+0.6*phase),-0.8+0.44*phase,z-2.0)
  mesa.scale = Vector3(4.0+0.34*phase,4.0,5.6+0.85*phase)
  mesa.rotation.y = side*0.23
  root.add_child(mesa)

func _place(root: Node3D, id: String, at: Vector3, size: float, yaw: float) -> void:
 var prop := _decor.model(id)
 prop.position = at
 prop.scale = Vector3.ONE * size
 prop.rotation.y = yaw
 root.add_child(prop)
