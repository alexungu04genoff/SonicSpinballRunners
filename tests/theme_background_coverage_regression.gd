extends SceneTree
## Shared far scenery must reach both sides of every court in a tall Act.
const Registry := preload("res://scripts/themes/theme_registry.gd")
class Preview extends TablePresentation:
 var scenery_root := Node3D.new()
 func _init() -> void:
  table_bounds = Rect2(0, 0, 600, 1800)
  add_child(scenery_root)
 func _process(_delta: float) -> void: pass

var failures := 0

func _initialize() -> void: run.call_deferred()

func run() -> void:
 for id: String in Registry.IDS:
  var preview := Preview.new()
  root.add_child(preview)
  var theme := Registry.create(id)
  await theme.build_background(preview)
  var coverage := [0, 0, 0, 0, 0, 0, 0, 0]
  var lights := 0
  for node: Node in preview.scenery_root.find_children("*", "", true, false):
   if node is Light3D: lights += 1
   if node is CollisionObject3D or node is CollisionObject2D:
    fail(id + ": background acquired a collision object")
   if node is MeshInstance3D and node.mesh != null:
    var box: AABB = node.global_transform * node.mesh.get_aabb()
    if node.mesh is ArrayMesh and (box.size.x > 16.0 or box.size.z > 16.0):
     # A single surface in the valley or courtyard can span several courts.
     # Test its actual facets against the same size, height and side limits.
     var faces: PackedVector3Array = node.mesh.get_faces()
     var world: Transform3D = node.global_transform
     for i in range(0, faces.size(), 3):
      var facet := AABB(world * faces[i], Vector3.ZERO)
      count_box(facet.expand(world * faces[i+1]).expand(world * faces[i+2]), coverage)
    else:
     count_box(box, coverage)
   elif node is MultiMeshInstance3D and node.multimesh != null:
    var transforms: Array = node.multimesh.get_meta("offline_transforms", [])
    for transform: Transform3D in transforms:
     count_box(node.global_transform * transform * node.multimesh.mesh.get_aabb(), coverage)
  for count: int in coverage:
   if count == 0: fail(id + ": scenery ends before a court/side band: " + str(coverage))
  var expected_lights := 2 if id in ["casino_night", "aquarium_park"] else 0
  # The two fixed witchfire bowls have short-range lights in the original court.
  if id == "cryptic_castle":
   expected_lights = 2
   for lamp: Node in preview.scenery_root.find_children("*", "Light3D", true, false):
    if not lamp is OmniLight3D or lamp.omni_range > 1.651 or lamp.light_energy > .851:
     fail(id + ": unexpected courtyard light or increased witchfire budget")
  if lights != expected_lights: fail(id + ": changed background light budget")
  print("THEME_BACKGROUND | ", id, " | four courts, both sides=", coverage, " lights=", lights)
  preview.free()
 print("THEME_BACKGROUND_RESULT | failures=", failures)
 quit(1 if failures else 0)

func count_box(box: AABB, coverage: Array) -> void:
 # Exclude the broad sea/street planes, clouds and low snow particles. Those
 # formerly concealed a missing city/landform field in geometry-only audits.
 if box.size.y < 0.15 or box.size.z > 16.0 or box.size.x > 16.0: return
 if box.end.y < -6.0 or box.position.y > 5.0: return
 box.position.z -= 12.0 # zone_backdrop.configure() upstream translation.
 for court in 4:
  # A narrow margin accommodates offshore gaps and the tilted gameplay view.
  if box.end.z < court * 6.0 - 2.0 or box.position.z > (court + 1) * 6.0 + 2.0: continue
  if box.end.x < 0.0: coverage[court * 2] += 1
  if box.position.x > 6.0: coverage[court * 2 + 1] += 1

func fail(message: String) -> void:
 failures += 1
 push_error(message)
