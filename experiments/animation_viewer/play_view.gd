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
