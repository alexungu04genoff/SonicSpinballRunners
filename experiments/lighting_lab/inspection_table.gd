extends "res://scripts/themes/themed_presentation.gd"
## Free inspection belongs to Atmosphere Lab. Follow and Frame Act restore
## the selected play camera and the normal floor-anchored overview.
var yaw := 0.0
var elevation := 0.0
var pivot_height := 0.0

func set_camera_follow(enabled: bool) -> void:
 if enabled: _reset_orbit()
 super.set_camera_follow(enabled)

func set_camera_preset(index: int) -> void:
 # Rebuilding an Act or theme reapplies the same preset.
 if index != camera_preset: _reset_orbit()
 super.set_camera_preset(index)

func _reset_orbit() -> void:
 yaw = 0.0
 elevation = 0.0
 pivot_height = 0.0

func _configure_camera() -> void:
 super._configure_camera()
 if camera_follow_enabled or elevation == 0.0: return
 var pivot := map_point(camera_focus, pivot_height)
 _camera_offset = Vector3(0, sin(elevation), cos(elevation)).rotated(Vector3.UP, yaw) * _camera_offset.length()
 camera.position = pivot + _camera_offset
 camera.look_at(pivot)

func handle_overview_input(event: InputEvent) -> bool:
 if camera_follow_enabled or not is_instance_valid(camera) or not camera.current: return false
 if event is InputEventMouseMotion:
  if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
   if elevation == 0.0: elevation = asin(clampf(_camera_offset.normalized().y, -1.0, 1.0))
   yaw = wrapf(yaw - event.relative.x * .007, -PI, PI)
   elevation = clampf(elevation - event.relative.y * .007, deg_to_rad(3), deg_to_rad(89))
   _configure_camera()
   return true
  if event.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
   if elevation == 0.0:
    event.button_mask |= MOUSE_BUTTON_MASK_MIDDLE
    return super.handle_overview_input(event)
   _translate_view(_at_pivot_depth(event.position - event.relative) - _at_pivot_depth(event.position))
   return true
 if elevation != 0.0 and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
  var anchor := _at_pivot_depth(event.position)
  var direction := 1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
  overview_zoom = clampf(overview_zoom * pow(1.15, direction * event.factor), .25, 20.0)
  _configure_camera()
  _translate_view(anchor - _at_pivot_depth(event.position))
  return true
 return super.handle_overview_input(event)

# Near the horizon a floor ray can point into the sky. Use the plane through
# the orbit pivot so vertical pans and cursor zoom remain finite at any angle.
func _at_pivot_depth(screen: Vector2) -> Vector3:
 return camera.project_position(screen, _camera_offset.length())

func _translate_view(delta: Vector3) -> void:
 pivot_height += delta.y
 camera_focus += unmap_point(delta)
 overview_focus = camera_focus
 camera_target = camera_focus
 camera.position = map_point(camera_focus, pivot_height) + _camera_offset
