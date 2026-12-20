extends SubViewport
## Keep a full-size, non-rendering Prototype camera. The cards crop its projection
## at the Ball, so changing layout never fits a mesh or changes its apparent size.
const Run = preload("res://scripts/prototype/zone_run.gd")
const Dimensions = preload("res://scripts/act_dimensions.gd")
var table := Run.StreamPresentation.new()
var camera := Camera3D.new()
var anchor := Vector3.ZERO
var local_ball := Vector3.ZERO
var span := 0.0
var diameter := 0.0

func _ready() -> void:
 own_world_3d = true
 render_target_update_mode = SubViewport.UPDATE_DISABLED
 table.process_mode = Node.PROCESS_MODE_DISABLED
 table.authored_mode = true
 table.ball = PlaygroundBall.new()
 table.ball.radius = table.authored_cell_size * Dimensions.BALL_RADIUS_CELLS
 table.table_bounds = ActGeometry.new().terrain_bounds()
 table.camera = camera
 add_child(table)
 table.add_child(camera)
 camera.make_current()
 anchor = Vector3.UP * table.ball_height()
 diameter = 2.0 * table.ball.radius * table.SCALE

func _exit_tree() -> void:
 table.ball.free()

func configure(view_size: Vector2, preset: int) -> void:
 size = Vector2i(view_size).maxi(2)
 table.camera_preset = preset
 Run.configure_play_camera(table)
 local_ball = camera.to_local(anchor)
 span = camera.size if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else -2.0 * local_ball.z * tan(deg_to_rad(camera.fov) * 0.5)

func crop(output: Camera3D, basis: Basis, base: Vector3, focus: Vector3, height: float, zoom: float) -> void:
 var fraction := height / float(size.y) / zoom
 if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
  output.transform = Transform3D(basis, focus + basis.z * 4.0)
  output.set_orthogonal(span * fraction, 0.01, 20.0)
 else:
  # Offset the crop to follow the action. Preserve perspective when an actor
  # rises above the table, including the full lift of a Power dive.
  output.transform = Transform3D(basis, base - basis * local_ball)
  var center := output.to_local(focus)
  var offset := Vector2(center.x, center.y) * camera.near / -center.z
  output.set_frustum(-span * fraction * camera.near / local_ball.z, offset, camera.near, camera.far)

## Large pieces can span more than a full play camera. Back up for clearance
## and compensate with the frustum so the grid still measures the focus plane.
func inspect(output: Camera3D, view: Basis, bounds: AABB, pan: Vector2, area: Vector2, zoom: float, fit: bool) -> float:
 var focus := bounds.get_center()
 var ortho := camera.projection == Camera3D.PROJECTION_ORTHOGONAL
 var radius := bounds.size.length() * 0.5
 var center := local_ball + view.inverse() * Vector3.UP * (focus.y - anchor.y)
 var distance := maxf(-center.z, radius * 2.2) if fit else maxf(0.1, -center.z)
 var fit_distance := distance
 var span_at_focus := span if ortho else span * maxf(0.2, center.z / local_ball.z)
 if fit:
  var extent := Vector2.ZERO
  for i in 8:
   var point := view.inverse() * (bounds.get_endpoint(i) - focus)
   var xy := Vector2(point.x, point.y)
   if not ortho:
    xy = (xy * distance + Vector2(center.x, center.y) * point.z) / (distance - point.z)
   extent = extent.max(xy.abs())
  var scale := area / (extent.maxf(0.001) * 2.0)
  # For a full Act, move in as the user zooms. Otherwise the fog still
  # belongs to a distant overview even at a close-up of a single spring.
  if not ortho: distance = maxf(-center.z, fit_distance / maxf(1.0, zoom))
  zoom *= minf(scale.x, scale.y) * 0.84 * span_at_focus / size.y
 var height := span_at_focus * area.y / size.y / zoom
 var offset := Vector2(pan.x, -pan.y) * diameter
 if ortho:
  output.transform = Transform3D(view, focus + view * Vector3(-offset.x, -offset.y, distance))
  output.set_orthogonal(height, 0.01, maxf(180.0, distance + radius + 1.0))
 else:
  # Slide along the deck when panning a court. The focus stays at play
  # depth when following a long Act from its launch lane to its goal.
  if radius > 3.0 and absf(view.z.y) > 0.1:
   focus -= view.x * offset.x + (view.y - view.z * view.y.y / view.z.y) * offset.y
   offset = Vector2.ZERO
  output.transform = Transform3D(view, focus - view * Vector3(center.x, center.y, -distance))
  var crop_center := Vector2(center.x, center.y) - offset
  output.set_frustum(height * camera.near / distance, crop_center * camera.near / distance, camera.near, maxf(180.0, distance + radius + 1.0))
 return diameter * area.y / height
