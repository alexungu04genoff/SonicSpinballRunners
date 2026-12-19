extends "res://scripts/themes/theme_definition.gd"
## Selected Stardust albedos for the same authored geometry used by Play Act.
const ART := "res://assets/textures/stardust_speedway/"
const SURFACE := preload("res://scripts/themes/stardust_speedway.gdshader")
const Decor := preload("res://scripts/decor/stardust_speedway_decor.gd")
const WALL_PERIOD := 0.80
const FACADE_PERIOD := 3.20
enum Chart { FLOOR, BORDER, WALL, FACADE, TREAD, GUARD, LOOP_SIDE, BANK }
const SKY_CODE := """
shader_type sky;
#include "res://scripts/atmosphere/hue.gdshaderinc"
uniform sampler2D city : source_color, filter_linear_mipmap, repeat_enable;
void sky() {
 vec2 uv = vec2(SCREEN_UV.x * 0.64 + POSITION.x * 0.012, clamp(SCREEN_UV.y, 0.002, 0.998));
 COLOR = atmosphere_shift(textureLod(city, uv, 0.0).rgb * 0.72);
}
"""
var _decor: Decor
var _sky := Sky.new()
var _tread: Material
var _guard: Material
var _loop_side: Material
var _loop_trim: Material
var _bank: Material
var _support: Material

func _init() -> void:
 theme_id = "stardust_speedway"
 display_name = "Stardust Speedway"
 edge_trim_color = Color("c99350")
 floor_material = _surface("1A", Chart.FLOOR, 3.2)
 floor_material.set_shader_parameter("shadow_ink", Color("bdcaff"))
 floor_material.set_shader_parameter("light_ink", Color("ffedb9"))
 floor_material.set_shader_parameter("finish", 0.56)
 top_material = _surface("5B", Chart.FLOOR, 1.28)
 top_material.set_shader_parameter("shadow_ink", Color("ec9de8"))
 top_material.set_shader_parameter("finish", 0.47)
 floor_border_material = _surface("2A", Chart.BORDER, 0.48)
 top_border_material = _surface("6A", Chart.BORDER, 0.48)
 floor_border_width = 6.0
 top_border_width = 4.0
 side_material = _surface("3A", Chart.WALL, WALL_PERIOD)
 cliff_material = _surface("9B", Chart.FACADE, FACADE_PERIOD)
 cliff_material.set_meta("contour_facade", true)
 _tread = _surface("7B", Chart.TREAD, 1.20)
 _tread.set_meta("surface_distance_uv", true)
 _guard = _surface("8A", Chart.GUARD, 0.64)
 _guard.set_meta("route_strip_uv", true)
 _loop_side = _surface("3A", Chart.LOOP_SIDE, WALL_PERIOD)
 _loop_trim = _surface("4A", Chart.LOOP_SIDE, WALL_PERIOD * 0.5)
 for mat: Material in [_loop_side, _loop_trim]: mat.set_meta("full_width_strip_uv", true)
 _bank = _surface("3A", Chart.BANK, WALL_PERIOD)
 for mat: Material in [_tread, _loop_side, _bank]: mat.set_meta("atmosphere_hue", "ramps")
 for mat: Material in [_guard, _loop_trim]: mat.set_meta("atmosphere_hue", "terrain_borders")
 _support = material(Color("285257"))
 _decor = Decor.new(_texture("10B"), _texture("9B"), _texture("11A"), _texture("5B"))
 var panorama := _shader_material(SKY_CODE)
 panorama.set_shader_parameter("city", _texture("12A"))
 panorama.set_meta("atmosphere_hue", "background")
 _sky.sky_material = panorama
 _sky.radiance_size = Sky.RADIANCE_SIZE_32

func _texture(id: String) -> Texture2D:
 return load(ART + id + ".png")

func _surface(id: String, chart: Chart, period: float) -> ShaderMaterial:
 var mat := ShaderMaterial.new()
 mat.resource_name = "Stardust Speedway " + id
 mat.shader = SURFACE
 mat.set_shader_parameter("artwork", _texture(id))
 mat.set_shader_parameter("chart", chart)
 mat.set_shader_parameter("period", period)
 if chart in [Chart.WALL, Chart.FACADE]:
  mat.set_shader_parameter("coping", _texture("4A"))
  mat.set_shader_parameter("wall_panel", _texture("3A"))
 return mat

func create_decor(_presentation: Node3D) -> RefCounted:
 return _decor

func configure_environment(p: Node3D) -> void:
 var env: Environment = p._world_environment.environment
 env.background_mode = Environment.BG_SKY
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 env.sky = _sky

func ramp_materials() -> Dictionary:
 return {"deck": _tread, "edge": _guard, "border": _guard, "fascia": _guard,
  "support": _support, "accent": _support}

func terrain_track_style() -> Dictionary:
 return {"profile": &"bridge", "track": _tread, "crown": _tread, "wall": _loop_side,
  "trim": _loop_trim, "ramp_trim": _guard, "ramp_wall": _bank, "support": _support}

func _distances(points: PackedVector2Array, period: float) -> PackedFloat32Array:
 var stations := PackedFloat32Array([0.0])
 for i in points.size():
  stations.append(stations[-1] + points[i].distance_to(points[(i + 1) % points.size()]) * TablePresentation.SCALE)
 var perimeter := stations[-1]
 var fit := maxf(1.0, roundf(perimeter / period)) * period / maxf(perimeter, 0.00001)
 for i in stations.size(): stations[i] *= fit
 return stations

func wall_distances(points: PackedVector2Array) -> PackedFloat32Array:
 return _distances(points, FACADE_PERIOD)

func wrap_wall_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 var points := outline.duplicate()
 if Geometry2D.is_polygon_clockwise(points): points.reverse()
 var stations := _distances(points, WALL_PERIOD)
 var arrays := mesh.surface_get_arrays(1)
 var coordinates := PackedVector2Array()
 # The prism emits each side as two independent triangles in contour order.
 for i in points.size():
  for j in [0, 1, 0, 1, 1, 0]:
   coordinates.append(Vector2(stations[i + j], 0.0))
 arrays[Mesh.ARRAY_TEX_UV] = coordinates
 var wrapped := ArrayMesh.new()
 for i in mesh.get_surface_count():
  wrapped.add_surface_from_arrays(mesh.surface_get_primitive_type(i), arrays if i == 1 else mesh.surface_get_arrays(i))
  wrapped.surface_set_material(i, mesh.surface_get_material(i))
 return wrapped

func build_edges(p: Node3D) -> void:
 var layout := scenery_layout(p)
 var length: float = p.table_bounds.size.y * p.SCALE
 var count := clampi(roundi(length * layout.density / 7.0), 2, 12)
 var root := Node3D.new()
 root.name = "SpeedwayLampposts"
 p.scenery_root.add_child(root)
 # Keep the twin lanterns near play height, along the actual Act silhouette.
 layout.primary_count = count * 2
 for side: int in [-1, 1]:
  for i in count:
   if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
   var group := Node3D.new()
   var foot := _decor.model("plinth")
   foot.scale = Vector3(0.65, 1.0, 0.70)
   foot.position.y = -0.66
   group.add_child(foot)
   var post := _decor.model("post")
   post.position.y = 0.034
   post.scale = Vector3.ONE * 0.48
   group.add_child(post)
   root.add_child(group)
   var fraction := (i + (0.38 if side < 0 else 0.62)) / count
   if not layout.place_group(p, group, side, fraction, 4.0, 0.02): group.free()
 p.scenery_group_count = layout.occupied.size()

func build_background(p: Node3D) -> void:
 var root := Node3D.new()
 root.name = "OrganDistrict"
 p.scenery_root.add_child(root)
 var bounds: Rect2 = p.table_bounds
 var center: Vector3 = p.map_point(bounds.get_center())
 var edge: float = bounds.size.x*p.SCALE*0.5
 # The streamed shared backdrop sits upstream of the Act. Cover all four courts.
 var section := 7.8
 var count := ceili(maxf(72.0,bounds.size.y*p.SCALE)/section)
 var start := center.z-count*section*0.5
 var west := ["speaker_works","chorus_hall","pump_gallery","speaker_works","pump_gallery","signal_exchange"]
 var east := ["pump_gallery","speaker_works","signal_exchange","chorus_hall","speaker_works","pump_gallery"]
 # A much deeper city supplies parallax through the trestles and gaps between terraces.
 _district_piece(root,"lower_city",Vector3(center.x,-9.6,center.z),Vector3(edge*2.0+42.0,0.28,count*section+16.0))
 for side: int in [-1, 1]:
  # Connected stacks at street level, a sunken rail in front, stepped roofs farther out.
  var outer_x := center.x+side*(edge+7.7)
  _district_piece(root,"rail_podium",Vector3(outer_x,-5.95,center.z),Vector3(7.5,1.35,count*section+5.0))
  for i in count:
   if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
   var phase := (i + (2 if side > 0 else 0)) % 6
   var z := start+(i+0.5)*section
   var setback: float = [0.35,1.30,1.55,0.60,0.0,0.85][phase]
   var y: float = [-4.25,-4.65,-4.30,-4.85,-4.60,-4.40][phase]
   var yard := Vector3(center.x+side*(edge+3.45+setback),y,z+side*0.65)
   # The inner frontage steps in and out along a continuous lower shelf.
   _district_piece(root,"rail_podium",yard,Vector3(4.05,1.8,section+0.10))
   var plant: String = (west if side < 0 else east)[i%6]
   # Emphasise pairs of pipes in the skyline, with a low workshop in between.
   var height: float = [1.18,1.31,.84,1.05,1.24,.91][phase]
   var yaw := (PI if side > 0 else 0.0) + (.12 * side if phase in [1,4] else 0.0)
   _district_piece(root,plant,yard+Vector3(-side*0.30,0,-1.15),Vector3(1.04,height,1.14),yaw)
   if i % 2 == (0 if side < 0 else 1):
    var projector := yard+Vector3(-side*1.50,0,2.48)
    _district_piece(root,"projector",projector,Vector3.ONE)
    var shaft := _decor.searchlight()
    shaft.position = projector+Vector3.UP*0.62
    root.add_child(shaft)
   var outer := Vector3(outer_x+side*(0.6 if phase%2 else -0.5),-5.92,z+1.62*side)
   _district_piece(root,"terrace_block",outer,Vector3(1.42,1.08+0.16*((phase+floori(i/3.0))%4),1.14),PI if phase%2 else 0.0)
   if phase in [0,3]:
    _district_piece(root,"signal_exchange",outer+Vector3(side*2.15,0,-2.14),Vector3(1.14,1.32,1.04))
 # The entire right-of-way occupies the open street between the two terrace banks.
 var rail := Curve3D.new()
 var offsets := [-0.92,-0.65,0.64,0.94,0.58,-0.76]
 var handle := Vector3.BACK*section*0.36
 for i in range(count+1):
  rail.add_point(Vector3(center.x+edge*float(offsets[i%offsets.size()]),-3.10,start+i*section),-handle,handle)
 root.add_child(_decor.viaduct(rail,-9.6))

func _district_piece(root: Node3D, id: String, at: Vector3, size: Vector3, yaw := 0.0) -> void:
 var prop := _decor.model(id)
 prop.position = at
 prop.scale = size
 prop.rotation.y = yaw
 root.add_child(prop)

