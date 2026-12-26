extends RefCounted
## One authored object owns both endpoints. Exit offsets and angle rotate with it.
const Objects = preload("res://scripts/act_editor/gameplay_objects.gd")
const Contact = preload("res://scripts/authored_act/gimmick_geometry.gd")
const SPEED_CAP := 2400.0

static func near_outline(point: Vector2, points: PackedVector2Array, closed: bool, radius: float) -> bool:
 if closed and Geometry2D.is_point_in_polygon(point, points): return true
 for i in (points.size() if closed else points.size() - 1):
  if point.distance_to(Geometry2D.get_closest_point_to_segment(point, points[i], points[(i + 1) % points.size()])) <= radius: return true
 return false

static func hardware_clear(point: Vector2, radius: float, objects: Array, cell_size: float, own_loop: Dictionary = {}) -> bool:
 for item: Dictionary in objects:
  var props := Objects.properties(item)
  if item.type == "sonic_loop":
   if not own_loop.is_empty() and item.get("object_id", "") == own_loop.get("object_id", "") and item.position == own_loop.position: continue
   var local := (point - Vector2(item.position)).rotated(-deg_to_rad(float(item.rotation_degrees)))
   for bank in Objects.LoopPath.ground_banks(props):
    if near_outline(local, bank, true, radius): return false
   continue
  if item.type in ["teleporter", "launch_tube", "score_chute", "magnetic_field", "elevated_rail", "spinner", "switch_target", "wall_switch", "dash_panel", "buzz_bomber"]: continue
  if item.type in ["left_flipper", "right_flipper"]:
   var length := Objects.flipper_length(item, cell_size)
   var side := 1.0 if item.type == "left_flipper" else -1.0
   for step in 13:
    var angle := deg_to_rad(float(item.rotation_degrees)) - side * 0.8 * step / 12.0
    var tip := Vector2(item.position) + Vector2.from_angle(angle) * length
    if Geometry2D.get_closest_point_to_segment(point, item.position, tip).distance_to(point) <= radius + cell_size * Objects.Dimensions.FLIPPER_RADIUS_CELLS + length * 0.8 / 24.0: return false
  elif item.type == "lane_barrier":
   for post: Vector2 in Objects.world_posts(item):
    if point.distance_to(post) <= radius + float(props.post_radius): return false
  elif item.type == "diverter":
   if point.distance_to(item.position) <= radius + float(props.length) * 0.5 + 4.0: return false
  else:
   var local := (point - Vector2(item.position)).rotated(-deg_to_rad(float(item.rotation_degrees)))
   if near_outline(local, Objects.local_points(item, cell_size), true, radius): return false
 return true

static func validation_error(runtime: Dictionary, bounds: Rect2, radius: float) -> String:
 for item: Dictionary in runtime.mechanics.items:
  if item.type != "teleporter": continue
  var exit := Objects.teleporter_exit(item)
  if not bounds.grow(-radius - 2.0).has_point(exit): return "Teleporter %s: exit must keep the whole ball inside the Act." % item.object_id
  for terrain: Dictionary in runtime.terrain:
   if near_outline(exit, terrain.points, terrain.closed, radius + 2.0): return "Teleporter %s: exit overlaps terrain. Move the OUT marker into clear space." % item.object_id
  if not hardware_clear(exit, radius + 2.0, runtime.objects, runtime.cell_size): return "Teleporter %s: exit overlaps gameplay hardware or a flipper sweep." % item.object_id
 return ""

const Print = preload("res://scripts/authored_act/hardware_print.gd")

static func build(table: TablePresentation, parent: Node3D, item: Dictionary) -> Dictionary:
 var docks := []
 var ink := Print.enamel(table, Print.INK)
 var steel := Print.enamel(table, Print.STEEL)
 var gold := Print.enamel(table, Print.GOLD)
 var ivory := Print.enamel(table, Print.PEARL)
 for endpoint in 2:
  var at: Vector2 = item.position if endpoint == 0 else Objects.teleporter_exit(item)
  var color := Color("ea65ed") if endpoint == 0 else Color("21e6d1")
  var paint := Print.enamel(table, color)
  var radius := (float(item.properties.radius) if endpoint == 0 else 10.0) * table.SCALE
  var dock := Node3D.new()
  dock.name = "TeleporterEntrance" if endpoint == 0 else "TeleporterExit"
  dock.position = table.map_point(at)
  dock.scale = Vector3.ONE * radius
  parent.add_child(dock)
  var hub := table.cylinder(.82,.11)
  hub.radial_segments = 12
  table.mesh_node(hub,ink,Vector3.UP*.06,dock)
  var well := TorusMesh.new()
  well.rings = 12
  well.ring_segments = 4
  well.inner_radius = .49
  well.outer_radius = .76
  table.mesh_node(well,paint,Vector3.UP*.112,dock)
  var rotor := Node3D.new()
  dock.add_child(rotor)
  var fins := []
  var blade := table.cylinder(.48,.16)
  blade.radial_segments = 6
  var stripe := BoxMesh.new()
  stripe.size = Vector3(.43,.025,.095)
  for i in 3:
   var pivot := Node3D.new()
   pivot.rotation.y = TAU * i / 3.0
   rotor.add_child(pivot)
   var fin := Node3D.new()
   fin.position = Vector3(0,.213,.885)
   fin.scale.x = 1.24
   pivot.add_child(fin)
   table.mesh_node(blade,steel,Vector3.ZERO,fin)
   var inset := table.mesh_node(blade,paint,Vector3.UP*.066,fin)
   inset.scale = Vector3(.78,.45,.75)
   table.mesh_node(stripe,ivory,Vector3.UP*.111,fin)
   fins.append(fin)
  var bow := Node3D.new()
  bow.position.y = .445
  dock.add_child(bow)
  var ring := TorusMesh.new()
  ring.inner_radius = .47
  ring.outer_radius = .659
  ring.rings = 10
  ring.ring_segments = 4
  table.mesh_node(ring,gold,Vector3.ZERO,bow)
  for side: float in [-1,1]:
   table.mesh_node(table.cylinder(.114,.178),ivory,Vector3.RIGHT*.565*side,bow)
  docks.append({"root": dock, "rotor": rotor, "fins": fins, "bow": bow})
  if endpoint == 1:
   var direction := Objects.teleporter_direction(item)
   var arrow := Print.label(table,parent,table.map_point(at+direction*20,.02),Vector2(.146,.115),
       Print.CHEVRON,color,"TeleporterExitDirection")
   arrow.rotation.y = -direction.angle() - PI*.5
 var entry := {"item": item, "kind": "teleporter", "docks": docks, "transfer": 0.0, "phase": 0.0}
 animate(entry, 0)
 return entry

static func animate(entry: Dictionary, delta: float) -> void:
 entry.transfer = maxf(0, entry.transfer - delta)
 var open := smoothstep(.0,.28,entry.transfer)
 entry.phase = fposmod(entry.phase + delta * (.85 + 6.0 * open), TAU)
 for i in entry.docks.size():
  var dock: Dictionary = entry.docks[i]
  var angle := float(entry.phase) * (1 if i == 0 else -1)
  dock.rotor.rotation.y = angle
  dock.bow.rotation = Vector3(.53*(1.0-open),-angle,0)
  for fin: Node3D in dock.fins: fin.rotation.x = -.17 - open*.44
