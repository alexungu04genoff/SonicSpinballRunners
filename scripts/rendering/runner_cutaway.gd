extends MeshInstance3D
## Look past foreground geometry into the same live world. Only occluded
## pixels use the small inset camera, and the 2D Ball remains authoritative.
const Terrain = preload("res://scripts/rendering/terrain_faces.gd")
const MechanicsVisual = preload("res://scripts/authored_act/mechanics_presentation.gd")
const COVER_LAYER := 1 << 19
const DECOR_LAYER := 1 << 18
const UPPER_HEIGHT := TablePresentation.RAIL_HEIGHT + TablePresentation.RAIL_CAP_HEIGHT
const COVER_ROLES := ["terrain_upper", "terrain_walls", "terrain_ledges", "decor", "foliage"]
const OUTER_RADII := 6.0
const CLEARANCE_RADII := 1.35

class ActCover extends Node2D:
 var boxes: Array[AABB] = []
 var raised_props: Array[AABB] = []
 var bounds := AABB()

 func include(box: AABB) -> void:
  bounds = box if boxes.is_empty() else bounds.merge(box)
  boxes.append(box)

 func may_cover(start: Vector3, end: Vector3) -> bool:
  if bounds.intersects_segment(start, end) == null: return false
  for box in boxes:
   if box.intersects_segment(start, end) != null: return true
  return false

var covers: Dictionary[RefCounted, ActCover] = {}
var inset := SubViewport.new()
var detail := Camera3D.new()
var upper := SubViewport.new()
var upper_camera := Camera3D.new()
var footprint := SubViewport.new()
var surface := ShaderMaterial.new()
var camera: Camera3D
var subject: Node3D
var radius: float
var last_mask_origin := Vector2.INF

func attach(game: Node) -> void:
 camera = game.presentation.camera
 subject = game.character.spin_root
 radius = game.ball.radius * TablePresentation.SCALE
 # Follow the final camera and character transforms for this frame.
 process_mode = Node.PROCESS_MODE_PAUSABLE
 process_priority = 100
 visible = false
 layers = DECOR_LAYER
 cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 extra_cull_margin = 100.0
 mesh = QuadMesh.new()
 surface.shader = preload("res://scripts/rendering/runner_cutaway.gdshader")
 surface.set_shader_parameter("outer_radii", OUTER_RADII)
 surface.set_shader_parameter("upper_height", UPPER_HEIGHT)
 surface.render_priority = 110
 material_override = surface
 camera.add_child(self)
 _setup_view(inset, detail, COVER_LAYER | DECOR_LAYER, "reveal")
 _setup_view(upper, upper_camera, DECOR_LAYER, "under_decor")
 footprint.disable_3d = true
 footprint.render_target_update_mode = SubViewport.UPDATE_DISABLED
 footprint.transparent_bg = true
 footprint.size = Vector2i(288, 288)
 add_child(footprint)
 surface.set_shader_parameter("footprint", footprint.get_texture())

func _setup_view(view: SubViewport, lens: Camera3D, exclude: int, parameter: String) -> void:
 view.size = Vector2i(336, 336)
 view.render_target_update_mode = SubViewport.UPDATE_DISABLED
 view.msaa_3d = camera.get_viewport().msaa_3d
 view.transparent_bg = true
 add_child(view)
 lens.cull_mask = camera.cull_mask & ~exclude
 view.add_child(lens)
 surface.set_shader_parameter(parameter, view.get_texture())

func sync_acts(resident: Array) -> void:
 # The runner can see across a join before either Act changes ownership.
 for act: RefCounted in covers.keys():
  if act not in resident:
   covers[act].hide()
   covers[act].queue_free()
   covers.erase(act)
 for act: RefCounted in resident:
  if covers.has(act): continue
  var cover := ActCover.new()
  covers[act] = cover
  footprint.add_child(cover)
  # Skip whole gameplay objects, including any decorative parts of a bumper.
  var protected := {}
  for i: int in act.recipe.rings: protected[act.nodes[i]] = true
  for i: int in act.recipe.bumpers.values(): protected[act.nodes[i]] = true
  _mark_tracks(act, protected, cover)
  _mark_cover(act.visual, protected, cover)
  _build_footprint(act, cover)
 last_mask_origin = Vector2.INF

func _mark_tracks(act: RefCounted, protected: Dictionary, cover: ActCover) -> void:
 # Baked scenes strip node names. Loops retain their Act-local origin, and
 # ramp decks retain their surface tag. Launch tubes also have a flat Deck.
 var loops: Array[Vector3] = []
 for item: Dictionary in act.document.gameplay_objects:
  if item.type == "sonic_loop":
   loops.append(TablePresentation.map_point(item.position, TablePresentation.ROUTE_DECK_HEIGHT))
 for binding: Dictionary in act.recipe.animations:
  if binding.script != MechanicsVisual: continue
  for branch: Node3D in act.nodes[binding.index].get_children():
   if branch.has_meta("object_id"): continue
   var track := loops.any(func(origin: Vector3): return origin.is_equal_approx(branch.position))
   for child in branch.get_children():
    if child.get_meta("rail_surface", "") == "Deck": track = true
   if not track: continue
   # The shell, trim, underside and supports must disappear together from
   # both inset cameras, even when they use wall or untagged materials.
   _mark_cover(branch, protected, cover, true)
   protected[branch] = true

func _mark_cover(node: Node, protected: Dictionary, cover: ActCover, prop := false) -> void:
 if protected.has(node): return
 # Authored pedestals and islands can reuse terrain materials. Keep the
 # complete slot together, and fall back to material roles for batched meshes.
 prop = prop or node.has_meta("decor_slot_id")
 if node is GeometryInstance3D:
  var role := "decor" if prop else _cover_role(node)
  if not role.is_empty():
   if role in ["decor", "foliage"]:
    node.layers = DECOR_LAYER
    var box: AABB = node.global_transform * node.get_aabb()
    cover.include(box.grow(radius * 2.0))
    if box.end.y > UPPER_HEIGHT:
     cover.raised_props.append(box.grow(radius * (OUTER_RADII + 1.0)))
   else:
    node.layers = COVER_LAYER
 for child in node.get_children(): _mark_cover(child, protected, cover, prop)

func _cover_role(item: GeometryInstance3D) -> String:
 var geometry := Terrain.mesh_of(item)
 if not geometry: return ""
 var role := ""
 for i in geometry.get_surface_count():
  var mat := item.material_override
  if not mat and item is MeshInstance3D: mat = item.get_active_material(i)
  if not mat: mat = geometry.surface_get_material(i)
  role = mat.get_meta("atmosphere_hue", "") if mat else ""
  if role not in COVER_ROLES: return ""
 return role

func _build_footprint(act: RefCounted, cover: ActCover) -> void:
 # The deck extends under the walls. Clip the reveal to the actual base of
 # each obstacle, including curved outlines and thin open-wall ribbons.
 for item: Dictionary in act.runtime.terrain:
  var contours := [item.points] if item.closed else Geometry2D.offset_polyline(item.points, act.document.cell_size * 0.02, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
  for outline: PackedVector2Array in contours:
   if outline.size() < 3: continue
   var polygon := Polygon2D.new()
   polygon.polygon = outline
   cover.add_child(polygon)
   # Use each authored contour, not the combined mesh spanning the entire Act.
   var box := AABB(TablePresentation.map_point(outline[0]), Vector3.UP * UPPER_HEIGHT)
   for point in outline: box = box.expand(TablePresentation.map_point(point))
   cover.include(box.grow(radius * CLEARANCE_RADII))

func _process(_delta: float) -> void:
 refresh()

func _may_cover(target: Vector3, eye: Vector3) -> bool:
 for act: RefCounted in covers:
  if act.visual.visible and covers[act].may_cover(target, eye): return true
 return false

func _near_raised_prop(target: Vector3, eye: Vector3) -> bool:
 for act: RefCounted in covers:
  if not act.visual.visible: continue
  for box in covers[act].raised_props:
   if box.intersects_segment(target, eye) != null: return true
 return false

func _align_view(lens: Camera3D, local: Vector3, diameter: float) -> void:
 lens.global_transform = camera.global_transform
 if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
  lens.global_position += camera.global_basis * Vector3(local.x, local.y, 0)
  lens.set_orthogonal(diameter, camera.near, camera.far)
 else:
  # Match the source rays at the near plane, including an off-center Ball.
  var ratio := camera.near / -local.z
  lens.set_frustum(diameter * ratio, Vector2(local.x, local.y) * ratio, camera.near, camera.far)

func refresh() -> void:
 if not camera.current or not subject.is_visible_in_tree():
  hide()
  return
 var target := subject.global_position
 var local := camera.to_local(target)
 var front_distance := -local.z - radius * CLEARANCE_RADII
 var eye := camera.global_position
 if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
  eye = target + camera.global_basis.z * camera.far
 visible = front_distance > camera.near and _may_cover(target, eye)
 if not visible: return
 var window := Vector2(camera.get_viewport().size)
 var center := camera.unproject_position(target)
 var pixels := camera.unproject_position(target + camera.global_basis.x * radius).distance_to(center)
 var diameter := 2.0 * radius * OUTER_RADII
 var span := diameter * 1.5
 var origin := Vector2(target.x, target.z) - Vector2.ONE * span * 0.5
 if origin != last_mask_origin:
  last_mask_origin = origin
  var scale_px := footprint.size.x * TablePresentation.SCALE / span
  footprint.canvas_transform = Transform2D(0.0, Vector2.ONE * scale_px, 0.0, -origin * scale_px / TablePresentation.SCALE)
  surface.set_shader_parameter("map_bounds", Vector3(origin.x, origin.y, span))
  footprint.render_target_update_mode = SubViewport.UPDATE_ONCE
 _align_view(detail, local, diameter)
 # A raised prop can project across the wall foot. Only there do we need
 # another view of the original upper surface with the prop removed.
 var raised := _near_raised_prop(target, eye)
 surface.set_shader_parameter("raised_decor", raised)
 if raised:
  _align_view(upper_camera, local, diameter)
  upper.render_target_update_mode = SubViewport.UPDATE_ONCE
 surface.set_shader_parameter("front_distance", front_distance)
 surface.set_shader_parameter("center", center / window)
 surface.set_shader_parameter("extent", Vector2.ONE * (pixels * OUTER_RADII) / window)
 inset.render_target_update_mode = SubViewport.UPDATE_ONCE
