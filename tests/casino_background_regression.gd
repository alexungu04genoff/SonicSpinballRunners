extends SceneTree
## The canonical streamed city must cover a tall Act after its upstream offset.
class Preview extends Node3D:
 const SCALE := 0.01
 var table_bounds := Rect2(0, 0, 600, 1800)
 var scenery_root := Node3D.new()
 func _init() -> void: add_child(scenery_root)
 func map_point(point: Vector2) -> Vector3: return Vector3(point.x * SCALE, 0, point.y * SCALE)

class AuditedTheme extends "res://scripts/themes/casino_night_theme.gd":
 var overlaps := 0
 func _batch_background(city: Node3D, scheduler: Node = null) -> void:
  var frontage: Array[Rect2] = []
  var hotels: Array[Rect2] = []
  for child: Node3D in city.get_children():
   if not child.name.begins_with("CityFrontage") and not child.name.begins_with("CityHotel"): continue
   var bounds := SceneryLayout.group_bounds(child)
   var footprint := Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))
   if child.name.begins_with("CityFrontage"): frontage.append(footprint.grow(0.30))
   else: hotels.append(footprint)
  for landmark: Rect2 in frontage:
   for hotel: Rect2 in hotels:
    if landmark.intersects(hotel): overlaps += 1
  await super._batch_background(city, scheduler)

var failures := 0

func _initialize() -> void: run.call_deferred()

func run() -> void:
 var preview := Preview.new()
 root.add_child(preview)
 var theme := AuditedTheme.new()
 await theme.build_background(preview)
 if theme.overlaps > 0:
  failures += 1
  push_error("Hotel rows overlap the casino frontage clearance")
 var coverage := [0, 0, 0, 0, 0, 0, 0, 0]
 var lights := 0
 for node: Node in preview.find_children("*", "", true, false):
  if node is Light3D: lights += 1
  if node is CollisionObject3D or node is CollisionObject2D:
   failures += 1
   push_error("Casino background must remain collisionless")
  if node is MeshInstance3D and node.mesh != null:
   count_point(node.global_transform * node.mesh.get_aabb().get_center(), coverage)
  elif node is MultiMeshInstance3D and node.multimesh != null:
   var transforms: Array = node.multimesh.get_meta("offline_transforms", [])
   for transform: Transform3D in transforms:
    count_point(node.global_transform * transform * node.multimesh.mesh.get_aabb().get_center(), coverage)
 for index in coverage.size():
  if coverage[index] < 2:
   failures += 1
   push_error("Missing city coverage in court/side band " + str(index))
 if lights != 2:
  failures += 1
  push_error("Casino background must retain only its two existing fill lights")
 print("CASINO_BACKGROUND | four courts, both sides: ", coverage, " | hotel/frontage overlaps=", theme.overlaps, " lights=", lights, " failures=", failures)
 preview.free()
 quit(1 if failures else 0)

func count_point(point: Vector3, coverage: Array) -> void:
 # Same shared-backdrop translation as zone_backdrop.configure().
 point.z -= 12.0
 if point.y < -5.6 or point.z < 0.0 or point.z >= 24.0: return
 if point.x >= 0.0 and point.x <= 6.0: return
 var band := int(point.z / 6.0) * 2 + (0 if point.x < 0.0 else 1)
 coverage[band] += 1
