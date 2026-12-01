extends RefCounted
## Approved albedos shared by ordinary Act play and the existing theme baker.
const DIRECTORY := "res://assets/textures/egg_fleet/selected/"
const SHADER = preload("res://scripts/themes/egg_fleet_selected.gdshader")
const IDS := ["1B", "2E", "3D", "4A", "5D", "6E", "7D", "8E", "9A", "10A", "11E", "12B", "13A", "14E", "15A"]
const WALL_REPEAT := 0.78
const HULL_REPEAT := 3.12
static var textures: Dictionary = {}

static func texture(id: String) -> Texture2D:
 if not textures.has(id):
  textures[id] = preload("res://scripts/themes/dreamcast_textures.gd").texture(DIRECTORY + id + ".png")
 return textures[id]

static func surface(id: String, mapping: int, repeat_size: Vector2, role := "terrain_walls", red_structure := false) -> ShaderMaterial:
 var result := ShaderMaterial.new()
 result.resource_name = "Egg Fleet " + id + " albedo"
 result.shader = SHADER
 result.set_shader_parameter("albedo_texture", texture(id + "-red" if red_structure else id))
 result.set_shader_parameter("cap_texture", texture("4A-red"))
 result.set_shader_parameter("mapping", mapping)
 result.set_shader_parameter("repeat_size", repeat_size)
 result.set_meta("egg_fleet_selected", true)
 result.set_meta("egg_fleet_material_id", id)
 result.set_meta("egg_fleet_colorway", "red structure" if red_structure else "original")
 result.set_meta("atmosphere_hue", role)
 if mapping == 5: result.set_meta("contour_facade", true)
 if mapping == 6: result.set_meta("route_strip_uv", true)
 if mapping == 3: result.set_meta("surface_distance_uv", true)
 preload("res://scripts/atmosphere/surface_controls.gd").prepare(result)
 return result

static func wrap_contour(mesh: ArrayMesh, outline: PackedVector2Array, surface_index: int, period: float) -> ArrayMesh:
 # Rechart existing triangles, including consolidated hull faces and clearance cuts.
 # One contour segment owns each triangle, so the closure never interpolates
 # backwards across the entire perimeter. Positions, indices and normals survive.
 var points := outline.duplicate()
 if Geometry2D.is_polygon_clockwise(points): points.reverse()
 var segments: Array[Dictionary] = []
 var bounds := Rect2(points[0] * 0.01, Vector2.ZERO) if not points.is_empty() else Rect2()
 var perimeter := 0.0
 for i in points.size():
  var a := points[i] * 0.01
  var b := points[(i + 1) % points.size()] * 0.01
  var span := a.distance_to(b)
  if span <= 0.000001: continue
  segments.append({"a": a, "b": b, "distance": perimeter, "tangent": (b - a) / span})
  bounds = bounds.expand(a).expand(b)
  perimeter += span
 if segments.is_empty(): return mesh
 # Index the long axis so dense facade triangles only inspect nearby edges.
 # Each bin includes an extra bin-width on both sides. A hit closer than
 # that margin is globally nearest, including across bin boundaries.
 var axis := Vector2.AXIS_X if bounds.size.x > bounds.size.y else Vector2.AXIS_Y
 var bin_count := clampi(ceili(segments.size() / 8.0), 1, 1024)
 var bin_width: float = bounds.size[axis] / bin_count
 var origin: float = bounds.position[axis]
 var bins: Array[Array] = []
 for i in bin_count: bins.append([])
 for i in segments.size():
  var a: Vector2 = segments[i].a
  var b: Vector2 = segments[i].b
  var first := maxi(0, floori((minf(a[axis], b[axis]) - origin) / bin_width) - 1)
  var last := mini(bin_count - 1, floori((maxf(a[axis], b[axis]) - origin) / bin_width) + 1)
  for bin in range(first, last + 1): bins[bin].append(i)
 var all_segments := range(segments.size())
 var fit := maxf(1.0, roundf(perimeter / period)) * period / perimeter
 var arrays := mesh.surface_get_arrays(surface_index)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
 var coordinates := PackedVector2Array()
 coordinates.resize(vertices.size())
 var count := vertices.size() if indices.is_empty() else indices.size()
 for triangle in range(0, count, 3):
  var ids := PackedInt32Array()
  var center := Vector2.ZERO
  for j in 3:
   var index := triangle + j if indices.is_empty() else indices[triangle + j]
   ids.append(index)
   center += Vector2(vertices[index].x, vertices[index].z) / 3.0
  var bin := clampi(floori((center[axis] - origin) / bin_width), 0, bin_count - 1)
  var segment := _nearest_segment(center, segments, bins[bin], bin_width * bin_width)
  if segment.is_empty():
   segment = _nearest_segment(center, segments, all_segments, INF)
  for index: int in ids:
   var point := Vector2(vertices[index].x, vertices[index].z)
   coordinates[index] = Vector2((float(segment.distance) + (point - Vector2(segment.a)).dot(segment.tangent)) * fit, vertices[index].y)
 arrays[Mesh.ARRAY_TEX_UV] = coordinates
 var result := ArrayMesh.new()
 for i in mesh.get_surface_count():
  result.add_surface_from_arrays(mesh.surface_get_primitive_type(i), arrays if i == surface_index else mesh.surface_get_arrays(i))
  result.surface_set_material(i, mesh.surface_get_material(i))
 return result

static func _nearest_segment(center: Vector2, segments: Array[Dictionary], candidates: Array, limit_squared: float) -> Dictionary:
 var nearest := {}
 for index: int in candidates:
  var edge := segments[index]
  var closest := Geometry2D.get_closest_point_to_segment(center, edge.a, edge.b)
  var gap := center.distance_squared_to(closest)
  if gap < limit_squared:
   nearest = edge
   limit_squared = gap
 return nearest
