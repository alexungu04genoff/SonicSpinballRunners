extends SceneTree
## Small geometry contracts: reusable sunflower, family budgets, valid winding.
const Flower = preload("res://scripts/decor/sunflower_meshes.gd")
const Density = preload("res://scripts/presentation_density.gd")
const Detail = preload("res://scripts/endless/visual_detail.gd")
var checks := 0
var failures := 0

func check(value: bool, message: String) -> void:
 checks += 1
 if not value:
  failures += 1
  push_error(message)

func triangles(mesh: Mesh) -> int:
 return mesh.get_faces().size() / 3

func valid_flat_faces(mesh: Mesh, surface := 0) -> bool:
 var arrays := mesh.surface_get_arrays(surface)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
 var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
 if normals.size() != vertices.size(): return false
 if indices.is_empty():
  for i in vertices.size(): indices.append(i)
 for i in range(0, indices.size(), 3):
  var a := indices[i]
  var b := indices[i + 1]
  var c := indices[i + 2]
  var face := (vertices[c] - vertices[a]).cross(vertices[b] - vertices[a])
  if not face.is_finite() or face.length_squared() < 0.000000000001: return false
  for vertex: int in [a, b, c]:
   if not normals[vertex].is_finite() or face.normalized().dot(normals[vertex]) < 0.99: return false
 return true

func _initialize() -> void:
 var total := 0
 for part: String in ["stem", "leaf", "petal", "center"]:
  var mesh: Mesh = Flower.get_part(part)
  check(mesh == Flower.get_part(part), "Flower patches share " + part)
  total += triangles(mesh) * (8 if part == "petal" else 1)
  var arrays := mesh.surface_get_arrays(0)
  var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
  var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
  check(normals.size() == vertices.size(), "Every flower vertex has a normal")
  var valid := true
  for index in range(0, indices.size(), 3):
   var a: int = indices[index]
   var b: int = indices[index + 1]
   var c: int = indices[index + 2]
   var face := (vertices[c] - vertices[a]).cross(vertices[b] - vertices[a])
   valid = valid and face.is_finite() and face.length_squared() > 0.000000000001
   valid = valid and face.dot(normals[a] + normals[b] + normals[c]) > 0.0
  check(valid, "Flower has finite nondegenerate clockwise faces: " + part)
 check(total <= 100, "Complete eight-petal sunflower stays below 100 triangles")
 check(triangles(Density.sphere(1.0, Density.Family.TINY)) <= 48, "Tiny spheres cannot inherit scenery/hardware density")
 check(triangles(Detail.primitive(Flower.get_part("stem"))) == triangles(Flower.get_part("stem")), "Bake retains deliberate tiny stem geometry")
 var torus := TorusMesh.new()
 torus.rings = Density.RING_SIDES
 torus.ring_segments = Density.RING_TUBE_SIDES
 check(triangles(torus) <= 160, "Ordinary Rings stay within calibrated silhouette budget")
 var presentation = preload("res://scripts/themes/themed_presentation.gd").new()
 presentation.set_theme_definition(preload("res://scripts/themes/theme_registry.gd").create("green_hill"))
 var loop: Node3D = presentation.decor_skin.factory.call("turf_loop")
 var soil: Mesh = loop.get_node("CheckerCliff").mesh
 var valid_cliff := true
 for normal: Vector3 in soil.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
  valid_cliff = valid_cliff and normal.y <= 0.721
 check(valid_cliff, "Horizontal loop faces use turf, never the vertical facade projection")
 var valid_uv := true
 for node: MeshInstance3D in loop.get_children():
  var arrays := node.mesh.surface_get_arrays(0)
  var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
  for uv: Vector2 in coords: valid_uv = valid_uv and uv.is_finite()
  for i in range(0, coords.size(), 3):
   valid_uv = valid_uv and absf((coords[i + 1] - coords[i]).cross(coords[i + 2] - coords[i])) > 0.00000001
 check(valid_uv, "Loop texture triangles retain finite, nonzero surface area")
 var running_surface: ShaderMaterial = loop.get_node("ContinuousTurfTrack").material_override
 check(running_surface.get_shader_parameter("world_mapping") == false, "Upright loop turf uses its unwrapped surface rather than top-down projection")
 loop.free()
 var compact: Node3D = presentation.decor_skin.build_coastal_loop()
 var compact_bounds: AABB = presentation.theme_definition.SceneryLayout.group_bounds(compact)
 check(compact_bounds.size.x < 2.3 and compact_bounds.size.y > 1.9, "Coastal loop shortens approaches while retaining the full upright loop")
 var grounded_tips := true
 var tip_count := 0
 for vertex: Vector3 in compact.get_node("ContinuousTurfTrack").mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
  if absf(vertex.x) > 1.11:
   tip_count += 1
   grounded_tips = grounded_tips and absf(vertex.y) < 0.00001
 check(tip_count >= 4 and grounded_tips, "Loop approaches meet the island without raised end caps")
 compact.free()
 for island: Vector4 in [Vector4(1.8, 1.3, 0.72, 0.70), Vector4(1.7, 0.7, 0.90, 0.88), Vector4(1.5, 1.8, 0.72, 1.06), Vector4(1.1, 0.95, 0.90, 0.70)]:
  var cliff: ArrayMesh = presentation.theme_definition._offshore_cliff(island.x, island.y, island.z, island.w)
  var arrays := cliff.surface_get_arrays(0)
  var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
  var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
  var square_density := valid_flat_faces(cliff)
  for i in range(0, vertices.size(), 6):
   var width := (vertices[i].distance_to(vertices[i + 5]) + vertices[i + 1].distance_to(vertices[i + 2])) * 0.5
   var horizontal_repeat := width / absf(coords[i + 2].x - coords[i].x)
   var vertical_repeat := island.y / absf(coords[i].y - coords[i + 1].y)
   square_density = square_density and absf(horizontal_repeat / vertical_repeat - 1.0) < 0.05
  check(square_density, "Offshore checker repeats match horizontal and vertical world size: " + str(island))
 var rock: Node3D = presentation.decor_skin.factory.call("small_rock")
 var rock_mesh: Mesh = rock.get_child(0).mesh
 check(triangles(rock_mesh) <= 64 and valid_flat_faces(rock_mesh), "Chipped rocks retain a small, finite, outward flat-shaded mesh")
 rock.free()
 var ice := preload("res://scripts/decor/ice_cap_decor.gd").new(null)
 var bough: Mesh = ice.primitive("bough")
 check(triangles(bough) <= 32 and valid_flat_faces(bough), "Snow boughs retain a small, finite, outward flat-shaded mesh")
 check(bough == ice.primitive("bough"), "Snow and foliage reuse the same branch geometry")
 var fleet := preload("res://scripts/decor/egg_fleet_decor.gd").new()
 for part: String in ["collar", "engine_steel", "engine_trim"]:
  var mesh: Mesh = fleet.primitive(part)
  check(valid_flat_faces(mesh), "Engine part has finite, outward flat faces: " + part)
  check(mesh == fleet.primitive(part), "Engine pods reuse " + part)
 check(triangles(fleet.primitive("engine_steel")) == 2 * triangles(fleet.primitive("collar")) + 6 * triangles(fleet.primitive("box")), "Steel assembly keeps both collars and all six blades")
 var twins := fleet.build_variant("twin_engines")
 check(twins.find_children("*", "MeshInstance3D", true, false).size() <= 31, "Rear detail stays within the original twin engine instance count")
 twins.free()
 var coast := preload("res://scripts/themes/theme_registry.gd").create("emerald_coast")
 var arch: Node3D = coast.create_decor(null).factory.call("sea_arch")
 for part: MeshInstance3D in arch.get_children():
  check(valid_flat_faces(part.mesh), "Both limestone and grass retain finite, flat faces")
 arch.free()
 var station := preload("res://scripts/themes/theme_registry.gd").create("space_colony_ark")
 var dock: RefCounted = station.create_decor(null)
 for size: String in ["small","medium","large","landmark"]:
  var variants: Array = dock.variants_for({"slot_type":size,"placement_hint":"either"})
  check(variants.size() >= (4 if size=="medium" else 3), "ARK supports the authored indices for " + size)
  for variant: String in variants:
   var prop: MeshInstance3D = dock.slot_model(size,variant)
   var copy: MeshInstance3D = dock.slot_model(size,variant)
   var valid := prop.mesh == copy.mesh and prop.mesh.get_surface_count() > 0
   for surface in prop.mesh.get_surface_count():
    valid = valid and valid_flat_faces(prop.mesh,surface)
   check(valid, "Shared ARK mesh with valid flat faces on every finish: " + variant)
   prop.free()
   copy.free()
 presentation.free()
 print("GEOMETRY_DENSITY | flower_triangles=%d checks=%d failures=%d" % [total, checks, failures])
 quit(1 if failures else 0)
