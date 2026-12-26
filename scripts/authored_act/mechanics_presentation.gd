extends Node3D
## Collisionless pinball visuals; theme materials never alter the shared rail geometry.
const Print = preload("res://scripts/authored_act/hardware_print.gd")
const Hardware := preload("res://scripts/atmosphere/hardware_palette.gd")
const RailPath = preload("res://scripts/authored_act/rail_path.gd")
const Gimmicks = preload("res://scripts/authored_act/gimmick_models.gd")
const BuzzModel = preload("res://scripts/enemies/buzz_bomber_model.gd")
var table: TablePresentation
var spinners: Array[Dictionary] = []
var fields: Array[Dictionary] = []
var gimmicks: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var elapsed := 0.0

func build(presenter: TablePresentation, runtime: Dictionary, live := true) -> void:
 table = presenter
 name = "AuthoredPinballVisuals"
 process_mode = Node.PROCESS_MODE_PAUSABLE
 for descriptor: Dictionary in runtime.objects:
  if not descriptor.has("mechanic"): continue
  var item: Dictionary = descriptor.mechanic
  match item.type:
   "sonic_loop": preload("res://scripts/authored_act/loop_visual.gd").build(table, self, item)
   "teleporter": gimmicks.append(preload("res://scripts/authored_act/teleporter.gd").build(table, self, item))
   "buzz_bomber": enemies.append(BuzzModel.build(table, self, item))
   "spinner": _spinner(item)
   "magnetic_field": _field(item)
   "elevated_rail": await _rail(item)
   "launch_tube", "moving_bumper", "score_chute", "drop_target_bank", "slingshot", "one_way_gate", "switch_target", "wall_switch", "spring", "lane_barrier", "diverter", "dash_panel":
    var entry := Gimmicks.build(table, self, item)
    if item.type == "launch_tube": await _tube_lane(entry)
    if item.type == "moving_bumper": table.bumper_visuals[descriptor.body.get_instance_id()] = entry.puck
    gimmicks.append(entry)
    Gimmicks.update(entry)

 if live: bind_models(runtime.get("mechanics"))

func bind_models(mechanics: Node) -> void:
 for entry: Dictionary in enemies: BuzzModel.bind(entry, table)
 if mechanics and gimmicks.any(func(entry): return entry.kind == "teleporter"):
  if not mechanics.traversal_event.is_connected(_on_traversal):
   mechanics.traversal_event.connect(_on_traversal)

func _on_traversal(kind: StringName, id: String, phase: StringName) -> void:
 if kind != &"teleporter" or phase != &"used": return
 for entry: Dictionary in gimmicks:
  if entry.kind == "teleporter" and entry.item.object_id == id:
   entry.transfer = .35
   break

func _spinner(item: Dictionary) -> void:
 var frame := Node3D.new()
 frame.name = "Thunderwing"
 frame.position = table.map_point(item.position, .18)
 frame.rotation.y = -deg_to_rad(float(item.rotation_degrees))
 add_child(frame)
 var width := float(item.properties.width) * table.SCALE
 var unit := minf(1.0, width / .4)
 var blue := Hardware.material(table, "spinner_frame", Print.BLUE)
 var gold := Hardware.material(table, "spinner_accent", Print.GOLD)
 var red := Hardware.material(table, "spinner_paddle", Print.RED)
 var ink := Print.enamel(table,Print.INK)
 for side: float in [-1, 1]:
  var x := side * width * .5
  Gimmicks._box(table,frame,Vector3(.034*unit,.17,.052),Vector3(x,-.084,0),blue,"Stanchion")
  Gimmicks._disc(table,frame,.044*unit,.034,Vector3(x,-.16,0),ink,"Anchor",8)
  Gimmicks._box(table,frame,Vector3(.049,.064,.073)*unit,Vector3(x,-.008,0),red,"Journal")
  var bearing := Gimmicks._disc(table,frame,.045*unit,.066*unit,Vector3(x,0,0),gold,"Bearing",10)
  bearing.rotation.z = PI*.5
  var cap := Gimmicks._disc(table,frame,.026*unit,.012*unit,Vector3(x+side*.037*unit,0,0),ink,"Nut",8)
  cap.rotation.z = PI*.5
 Gimmicks._box(table, frame, Vector3(width, .02 * unit, .02 * unit), Vector3.ZERO,
     Hardware.fixed(table, "spinner_crossbar"), "Axle")
 var paddle := Node3D.new()
 frame.add_child(paddle)
 var span := width - .083 * unit
 var depth := minf(.178, span*.56)
 var outline := PackedVector2Array([Vector2(-.5,-.25),Vector2(-.28,-.38),Vector2(-.14,-.38),
     Vector2(0,-.55), Vector2(.14,-.38),Vector2(.28,-.38),Vector2(.5,-.25),Vector2(.42,0),
     Vector2(.5,.25),Vector2(.28,.38),Vector2(.14,.38),Vector2(0,.55),Vector2(-.14,.38),
     Vector2(-.28,.38),Vector2(-.5,.25),Vector2(-.42,0)])
 for i in outline.size(): outline[i] *= Vector2(span, depth) / table.SCALE
 var shell := table._prism(outline,.016*unit,red,red)
 for side: float in [-1,1]:
  var face := Node3D.new()
  paddle.add_child(face)
  if side < 0: face.rotation.x = PI
  table.mesh_node(shell, null, Vector3.ZERO, face)
  Print.label(table,face,Vector3.UP*.017*unit,Vector2(span*.9,depth*.83),Print.WING)
 Gimmicks.Shadows.combine(frame, table.has_method("stream_checkpoint"))
 spinners.append({"item": item, "paddle": paddle})

func _field(item: Dictionary) -> void:
 var center := Node3D.new()
 center.position = table.map_point(item.position, 0.018)
 add_child(center)
 var repel: bool = item.properties.mode == "repel"
 var color := Color("f68b6f") if repel else Color("a68ef5")
 var material := table.material(color, 0.65)
 material.albedo_color.a = 0.2
 material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 Hardware.protect(material)
 var radius := float(item.properties.radius) * table.SCALE
 var ring := TorusMesh.new()
 ring.inner_radius = maxf(0.01, radius - .024)
 ring.outer_radius = radius
 ring.rings = 48
 ring.ring_segments = 6
 table.mesh_node(ring, material, Vector3.ZERO, center)
 # Keep the authored 20% opacity on every field surface.
 # Direction comes from shape and emission, leaving the playfield visible.
 var glow := table.material(color.lightened(.23), 2.2)
 glow.albedo_color.a = 0.2
 glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
 Hardware.protect(glow)
 var size := clampf(radius * .105, .055, .15)
 # A signed hub and traveling chevrons distinguish attraction from repulsion.
 Gimmicks._disc(table, center, size*.67, .014, Vector3.ZERO, material, "Pole", 10)
 Gimmicks._box(table, center, Vector3(size*.82,.008,.018), Vector3.UP*.012, glow, "Polarity")
 if repel: Gimmicks._box(table, center, Vector3(.018,.008,size*.82), Vector3.UP*.012, glow, "Positive")
 var arcs := Node3D.new()
 center.add_child(arcs)
 var chevron := PackedVector2Array([Vector2(-.42,-.57),Vector2(.05,-.57),Vector2(.54,0),
     Vector2(.05,.57),Vector2(-.42,.57),Vector2(.06,0)])
 for i in chevron.size(): chevron[i] *= size / table.SCALE
 var arrow := table._prism(chevron,.006,glow,glow)
 for i in 6:
  var marker := table.mesh_node(arrow, glow, Vector3.ZERO, arcs)
  marker.rotation.y = -i * TAU / 6.0 + (0.0 if repel else PI)
 for mesh: Node in center.find_children("*", "GeometryInstance3D", true, false):
  mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 fields.append({"arcs": arcs, "radius": radius, "repel": repel})

func _tube_lane(entry: Dictionary) -> void:
 var path: Dictionary = entry.path
 var width_pixels := float(entry.item.properties.width)
 var width := width_pixels * table.SCALE
 # Continue the same textured strip under the plunger. Extend the sampled
 # entrance tangent so curved lanes and the animated ball keep their original path.
 var deck_path := path.duplicate(true)
 var rear := width_pixels * preload("res://scripts/authored_act/launch_tube_visual.gd").DECK_REAR_WIDTHS
 deck_path.points.insert(0, path.points[0] - RailPath.tangent(path, 0.0) * rear)
 for i in deck_path.lengths.size(): deck_path.lengths[i] += rear
 deck_path.lengths.insert(0, 0.0)
 deck_path.length += rear
 await _set_strip_edges(deck_path, width_pixels)
 var style := table.ramp_materials()
 style.deck = Hardware.ramp_material(table, style.deck, "deck")
 await _ramp_lane(entry.root, deck_path, width, 0.0, 0.012, style)
 if entry.item.properties.presentation == "tunnel":
  await _set_strip_edges(path, width_pixels)
  var spring_line := float(entry.hub_height) - 0.012
  for facet in 6:
   var a := PI * facet / 6.0
   var b := PI * (facet + 1) / 6.0
   var edges := Vector2(-cos(a), -cos(b)) * 0.5
   var heights := Vector2.ONE * spring_line + Vector2(sin(a), sin(b)) * width * 0.5
   await _rail_strip(entry.root, path, width, 0.0, edges, heights, style.deck, "TunnelRoof")

func _ramp_lane(root: Node3D, path: Dictionary, width: float, peak: float, thickness: float, style: Dictionary) -> void:
 # Three meshes keep a readable deck, edge trim and real fascia/underside.
 # All vertices follow the same elevation samples used by the physical ball.
 await _rail_strip(root, path, width, peak, Vector2(-0.5, 0.5), Vector2.ZERO, style.deck, "Deck")
 for side: float in [-1.0, 1.0]:
  if table.has_method("stream_checkpoint"): await table.stream_checkpoint()
  var border: Material = style.get("border", style.edge)
  await _rail_strip(root, path, width, peak, Vector2(side * 0.44, side * 0.54), Vector2(0.035, 0.035), border if border != null else style.edge, "EdgeCap", border != null and style.has("border"))
  await _rail_strip(root, path, width, peak, Vector2(side * 0.54, side * 0.54), Vector2(-thickness, 0.035), style.get("fascia", style.support), "Fascia")
  await _rail_strip(root, path, width, peak, Vector2(side * 0.44, side * 0.44), Vector2(0.0, 0.035), style.edge, "InnerEdge")

func _set_strip_edges(path: Dictionary, width_pixels: float) -> void:
 # Bound the inside offset by local bend radius so wide strips cannot fold
 # over themselves. This is visual edging only; the authoritative route is unchanged.
 var inside := PackedFloat32Array()
 for i in path.points.size():
  if table.has_method("stream_checkpoint"): await table.stream_checkpoint()
  var factor := 0.0
  if i > 0 and i < path.points.size() - 1:
   var incoming: Vector2 = path.points[i] - path.points[i - 1]
   var outgoing: Vector2 = path.points[i + 1] - path.points[i]
   var turn := incoming.angle_to(outgoing)
   if absf(turn) > 0.0001:
    var radius := (incoming.length() + outgoing.length()) * 0.5 / absf(turn)
    factor = signf(turn) * minf(1.0, radius * 0.8 / (width_pixels * 0.54))
  inside.append(factor)
 path["inside_edge_scale"] = inside

func _rail(item: Dictionary) -> void:
 var path: Dictionary = item.path.duplicate()
 var width := float(item.properties.width) * table.SCALE
 var peak := float(item.properties.height)
 await _set_strip_edges(path, float(item.properties.width))
 if path.get("terrain_ramp", false):
  await _terrain_ramp(item, path, width, peak)
  return
 var style := table.ramp_materials()
 style.deck = Hardware.ramp_material(table, style.deck, "deck")
 style.accent = Hardware.ramp_material(table, style.accent, "accent")
 var thickness := preload("res://scripts/act_dimensions.gd").RAMP_DECK_THICKNESS_PIXELS * table.SCALE
 var root := Node3D.new()
 root.name = "ElevatedRail_" + str(item.get("object_id", "route"))
 add_child(root)
 await _ramp_lane(root, path, width, peak, thickness, style)
 await _rail_strip(root, path, width, peak, Vector2(0.54, -0.54), Vector2(-thickness, -thickness), style.support, "Underside")
 # Slim paired timber/metal/stone posts leave the lane center visually open.
 var distance := 50.0
 while distance < float(path.length) - 35.0:
  if table.has_method("stream_checkpoint"): await table.stream_checkpoint()
  var height := maxf(0.0, RailPath.height(path, distance, peak) * table.SCALE + TablePresentation.ROUTE_DECK_HEIGHT - thickness)
  if height > 0.06:
   var tangent := RailPath.tangent(path, distance)
   var across := Vector2(-tangent.y, tangent.x)
   var edge_index := clampi(path.lengths.bsearch(distance), 0, path.points.size() - 1)
   var edge_scale: float = path.inside_edge_scale[edge_index]
   var post := _capped_post(path, distance, peak, height, 0.045)
   for side: float in [-1.0, 1.0]:
    if table.has_method("stream_checkpoint"): await table.stream_checkpoint()
    var post_offset := side * float(item.properties.width) * 0.46
    if side * edge_scale > 0.0: post_offset *= absf(edge_scale)
    var support := table.mesh_node(post, style.support, table.map_point(RailPath.sample(path, distance) + across * post_offset, height / 2.0), root)
    support.rotation.y = -tangent.angle()
  distance += 80.0
 # Match the flipper chevron. Both shoulders follow the rise and bend,
 # including short approaches where clamping the tip flattens the emblem.
 var marker := SurfaceTool.new()
 marker.begin(Mesh.PRIMITIVE_TRIANGLES)
 var reach := minf(16.0,float(path.length)*.15)
 var outline := PackedVector3Array()
 for vertex: Vector2 in [Vector2(-.21,.30),Vector2(0,.61),Vector2(.21,.30),Vector2(.21,.61),Vector2(0,1),Vector2(-.21,.61)]:
  if table.has_method("stream_checkpoint"): await table.stream_checkpoint()
  var d := reach*vertex.y
  var tangent := RailPath.tangent(path, d)
  var point := RailPath.sample(path, d) + Vector2(-tangent.y, tangent.x) * vertex.x * float(item.properties.width)
  outline.append(table.map_point(point, RailPath.height(path, d, peak)*table.SCALE+TablePresentation.ROUTE_DECK_HEIGHT+.004))
 for index: int in [0,5,1,1,5,4,1,4,3,1,3,2]:
  marker.add_vertex(outline[index])
 marker.generate_normals()
 var arrow := table.mesh_node(marker.commit(), style.accent, Vector3.ZERO, root)
 arrow.name = "EntryArrow"
 # Keep the sloped marker's original normals; small rigid posts share local cells.
 if not "--profile-original-rail-shadows" in OS.get_cmdline_user_args():
  preload("res://scripts/authored_act/gimmick_shadows.gd").combine(root, table.has_method("stream_checkpoint"), [arrow], 2.0)

func _capped_post(path: Dictionary, distance: float, peak: float, height: float, stem: float) -> ArrayMesh:
 # Share one mesh across the pair. The cap follows the slope along the deck,
 # while the narrow shaft stays upright and leaves the lower lane visible.
 var depth := minf(stem * 0.8, height * 0.25)
 var span := maxf(stem, minf(stem * 3.2, height * 1.5))
 var reach := span * 0.5 / table.SCALE
 var rise := RailPath.height(path, distance + reach, peak) - RailPath.height(path, distance - reach, peak)
 var pitch := Basis(Vector3.BACK, atan2(rise * table.SCALE, span))
 var shaft := BoxMesh.new()
 shaft.size = Vector3(stem, height - depth * 0.5, stem)
 var cap := BoxMesh.new()
 cap.size = Vector3(span, depth, stem * 1.4)
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.append_from(shaft, 0, Transform3D(Basis.IDENTITY, Vector3.DOWN * depth * 0.25))
 surface.append_from(cap, 0, Transform3D(pitch, Vector3.UP * height * 0.5 - pitch.y * depth * 0.5))
 if height > stem*3.0:
  var foot := BoxMesh.new()
  foot.size = Vector3(stem*1.65,stem*.72,stem*1.45)
  surface.append_from(foot,0,Transform3D(Basis.IDENTITY,Vector3.DOWN*(height-foot.size.y)*.5))
 return surface.commit()

func _terrain_ramp(item: Dictionary, path: Dictionary, width: float, peak: float) -> void:
 var root := Node3D.new()
 root.name = "TerrainRamp_" + str(item.object_id)
 add_child(root)
 var style := table.terrain_ramp_materials()
 var profile: StringName = style.get("profile", &"cliff")
 var toe := 0.61
 if profile == &"glacier": toe = 0.69
 if profile in [&"masonry", &"cabinet", &"bridge"]: toe = 0.56
 if profile == &"bridge": path["stringer_depth"] = width * 0.21
 await _rail_strip(root, path, width, peak, Vector2(-0.5, 0.5), Vector2.ZERO, style.deck, "Deck")
 for side: float in [-1.0, 1.0]:
  # The verge follows the camber. A shallow battered face anchors it to the floor.
  await _rail_strip(root, path, width, peak, Vector2(side * 0.5, side * 0.56), Vector2(0, -0.012), style.trim, "Verge", true)
  await _rail_strip(root, path, width, peak, Vector2(side * 0.56, side * toe), Vector2(-0.012, 0), style.wall, "Bank")
 if profile == &"bridge":
  await _rail_strip(root, path, width, peak, Vector2(toe, -toe), Vector2.ZERO, style.support, "Soffit")
  for fraction: float in [0.33, 0.67]:
   var distance := fraction * float(path.length)
   var point := RailPath.sample(path, distance)
   var tangent := RailPath.tangent(path, distance)
   var shoulder := Vector2(-tangent.y, tangent.x) * float(item.properties.width) * 0.42
   var height := RailPath.height(path, distance, peak) * table.SCALE - float(path.stringer_depth)
   if height <= 0.0: continue
   var post := _capped_post(path, distance, peak, height, width * 0.13)
   for side: float in [-1.0, 1.0]:
    var support := table.mesh_node(post, style.support, table.map_point(point + shoulder * side, height * 0.5), root)
    support.rotation.y = -tangent.angle()

func _rail_strip(parent: Node3D, path: Dictionary, width: float, peak: float, edges: Vector2, offsets: Vector2, material: Material, label: String, contour_texture := false) -> void:
 contour_texture = contour_texture or bool(material.get_meta("route_strip_uv",false))
 var tread_stations := PackedFloat32Array()
 if label in ["Deck", "TunnelRoof"] and (material.has_meta("playing_card_lane") or material.get_meta("surface_distance_uv", false)):
  # Printed cards use the length over the crest, including the change in height.
  tread_stations.append(0.0)
  var previous_height := 0.0
  for i in range(1, path.points.size()):
   var height := RailPath.height(path, path.lengths[i], peak)
   var span: float = path.lengths[i] - path.lengths[i - 1]
   tread_stations.append(tread_stations[-1] + Vector2(span, height - previous_height).length() * table.SCALE)
   previous_height = height
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in path.points.size() - 1:
  if table.has_method("stream_checkpoint"): await table.stream_checkpoint()
  var corners: Array[Vector3] = []
  var uvs: Array[Vector2] = []
  var bank_elevation := PackedVector2Array()
  for index: int in [i, i + 1]:
   if table.has_method("stream_checkpoint"): await table.stream_checkpoint()
   var distance: float = path.lengths[index]
   var tangent := RailPath.tangent(path, distance)
   var side := Vector3(-tangent.y, 0, tangent.x)
   var center := table.map_point(path.points[index], RailPath.height(path, distance, peak) * table.SCALE + TablePresentation.ROUTE_DECK_HEIGHT)
   var edge_scale: float = path.inside_edge_scale[index]
   var left := edges.x * absf(edge_scale) if edges.x * edge_scale > 0.0 else edges.x
   var right := edges.y * absf(edge_scale) if edges.y * edge_scale > 0.0 else edges.y
   corners.append(center + side * width * left + Vector3.UP * offsets.x)
   corners.append(center + side * width * right + Vector3.UP * offsets.y)
   if label == "Bank":
    corners[-1].y = maxf(0.0, corners[-2].y - float(path.get("stringer_depth", INF)))
    for y: float in [corners[-2].y, corners[-1].y]:
     bank_elevation.append(Vector2(distance * table.SCALE, y))
     uvs.append(Vector2(distance * table.SCALE, corners[-2].y - y))
    continue
   if not tread_stations.is_empty():
    var face_uv := Vector2(tread_stations[-1] / width, tread_stations[index])
    uvs.append(face_uv)
    uvs.append(face_uv)
    continue
   if label == "Soffit":
    var bottom := maxf(0.0, center.y - TablePresentation.ROUTE_DECK_HEIGHT - float(path.stringer_depth))
    corners[-2].y = bottom
    corners[-1].y = bottom
   uvs.append(Vector2(width * edges.x, distance * table.SCALE))
   uvs.append(Vector2(width * edges.y, distance * table.SCALE))
  var order := [0, 1, 2, 1, 3, 2] if label in ["Bank", "Verge"] and edges.x < 0.0 else [0, 2, 1, 1, 2, 3]
  for vertex: int in order:
   if table.has_method("stream_checkpoint"): await table.stream_checkpoint()
   # Edge artwork follows distance along the route and spans the complete trim.
   # Geometry and the normalized full-deck UV2 used by panel/card decks stay intact.
   surface.set_uv(Vector2(uvs[vertex].y / 0.48, float(vertex % 2)) if contour_texture else uvs[vertex])
   if label == "Bank": surface.set_uv2(bank_elevation[vertex])
   else:
    var across := (edges.x if vertex % 2 == 0 else edges.y) + 0.5
    var station := uvs[vertex].y / width if not tread_stations.is_empty() else uvs[vertex].y
    surface.set_uv2(Vector2(across, station))
   surface.add_vertex(corners[vertex])
 surface.generate_normals()
 # Edge winding reverses on the opposite side; both faces must remain visible.
 var double_sided: Material = material.duplicate()
 if double_sided is BaseMaterial3D: double_sided.cull_mode = BaseMaterial3D.CULL_DISABLED
 var strip := table.mesh_node(surface.commit(), double_sided, Vector3.ZERO, parent)
 strip.name = label
 strip.set_meta("rail_surface", label)


func _process(delta: float) -> void:
 elapsed += delta
 for entry: Dictionary in enemies: BuzzModel.update(entry, elapsed, table)
 for entry: Dictionary in gimmicks: Gimmicks.update(entry, delta)
 for entry: Dictionary in spinners: entry.paddle.rotation.x = float(entry.item.angle)
 for field: Dictionary in fields:
  for i in field.arcs.get_child_count():
   var phase := fposmod(elapsed * 0.4 + float(i) / 6, 1.0)
   if not field.repel: phase = 1.0 - phase
   var angle: float = i * TAU / 6.0
   field.arcs.get_child(i).position = Vector3(cos(angle), 0.012, sin(angle)) * float(field.radius) * lerpf(0.2, 0.88, phase)
