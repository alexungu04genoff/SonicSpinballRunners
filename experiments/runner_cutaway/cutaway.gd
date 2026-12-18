extends MeshInstance3D
## Opt-in camera experiment. A small off-axis view looks past foreground geometry
## into the same live world. Only occluded pixels use its color.
const Terrain = preload("res://scripts/rendering/terrain_faces.gd")
const COVER_LAYER := 1 << 19
const COVER_ROLES := ["terrain_upper", "terrain_walls", "terrain_ledges", "decor", "foliage"]
const OUTER_RADII := 4.0
const CLEARANCE_RADII := 1.35
var inset := SubViewport.new()
var detail := Camera3D.new()
var footprint := SubViewport.new()
var surface := ShaderMaterial.new()
var camera: Camera3D
var subject: Node3D
var radius: float

func attach(game: Node) -> void:
 camera = game.presentation.camera
 subject = game.character.spin_root
 radius = game.ball.radius * TablePresentation.SCALE
 layers = COVER_LAYER
 cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 extra_cull_margin = 100.0
 mesh = QuadMesh.new()
 surface.shader = preload("res://experiments/runner_cutaway/cutaway.gdshader")
 surface.set_shader_parameter("outer_radii", OUTER_RADII)
 surface.render_priority = 110
 material_override = surface
 camera.add_child(self)
 # Skip whole gameplay objects, even if a theme adds decorative parts to them.
 var protected := {}
 for ring in game.presentation.ring_visuals: protected[ring] = true
 for bumper in game.presentation.bumper_visuals.values(): protected[bumper] = true
 _mark_cover(game.active.visual, protected)
 inset.size = Vector2i(224, 224)
 inset.msaa_3d = game.view.msaa_3d
 inset.transparent_bg = true
 add_child(inset)
 detail.cull_mask = camera.cull_mask & ~COVER_LAYER
 inset.add_child(detail)
 surface.set_shader_parameter("reveal", inset.get_texture())
 _build_footprint(game.active)

func _mark_cover(node: Node, protected: Dictionary) -> void:
 if protected.has(node): return
 if node is GeometryInstance3D and _is_cover(node): node.layers = COVER_LAYER
 for child in node.get_children(): _mark_cover(child, protected)

func _is_cover(item: GeometryInstance3D) -> bool:
 var geometry := Terrain.mesh_of(item)
 if not geometry or not geometry.get_surface_count(): return false
 for i in geometry.get_surface_count():
  var mat := item.material_override
  if not mat and item is MeshInstance3D: mat = item.get_active_material(i)
  if not mat: mat = geometry.surface_get_material(i)
  if not mat or mat.get_meta("atmosphere_hue", "") not in COVER_ROLES: return false
 return true

func _build_footprint(act: RefCounted) -> void:
 # The deck extends under the walls. Clip the reveal to the actual base of
 # each obstacle, including curved outlines and thin open-wall ribbons.
 footprint.disable_3d = true
 footprint.transparent_bg = true
 footprint.size = Vector2i(192, 192)
 add_child(footprint)
 for item: Dictionary in act.runtime.terrain:
  var contours := [item.points] if item.closed else Geometry2D.offset_polyline(item.points, act.document.cell_size * 0.02, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)
  for outline: PackedVector2Array in contours:
   var polygon := Polygon2D.new()
   polygon.polygon = outline
   footprint.add_child(polygon)
 surface.set_shader_parameter("footprint", footprint.get_texture())

func refresh() -> void:
 # The review holds the simulation still. Redraw only on a new placement.
 var target := subject.global_position
 var local := camera.to_local(target)
 var depth := -local.z
 var front_distance := depth - radius * CLEARANCE_RADII
 if front_distance <= camera.near or not camera.current or not subject.is_visible_in_tree():
  surface.set_shader_parameter("extent", Vector2.ZERO)
  return
 var window := Vector2(camera.get_viewport().size)
 var center := camera.unproject_position(target)
 var pixels := camera.unproject_position(target + camera.global_basis.x * radius).distance_to(center)
 var span := radius * 12.0
 var scale_px := footprint.size.x * TablePresentation.SCALE / span
 var origin := Vector2(target.x, target.z) - Vector2.ONE * span * 0.5
 footprint.canvas_transform = Transform2D(0.0, Vector2.ONE * scale_px, 0.0, -origin * scale_px / TablePresentation.SCALE)
 surface.set_shader_parameter("map_bounds", Vector3(origin.x, origin.y, span))
 var diameter := 2.0 * radius * OUTER_RADII
 detail.global_transform = camera.global_transform
 if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
  detail.global_position += camera.global_basis * Vector3(local.x, local.y, 0)
  detail.set_orthogonal(diameter, camera.near, camera.far)
 else:
  # Match the source rays at the near plane, including an off-center Ball.
  var ratio := camera.near / depth
  detail.set_frustum(diameter * ratio, Vector2(local.x, local.y) * ratio, camera.near, camera.far)
 surface.set_shader_parameter("front_distance", front_distance)
 surface.set_shader_parameter("center", center / window)
 surface.set_shader_parameter("extent", Vector2.ONE * (pixels * OUTER_RADII) / window)
 footprint.render_target_update_mode = SubViewport.UPDATE_ONCE
 inset.render_target_update_mode = SubViewport.UPDATE_ONCE
