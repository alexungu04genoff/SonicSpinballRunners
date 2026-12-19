class_name PlaygroundInput
extends Node
## Gameplay reads this adapter. A future touch UI can supply the same fields.
signal launch_requested
signal reset_requested
signal pause_requested
signal debug_requested
signal special_requested
signal camera_requested
const CLASSIC_KEYS := {
 "left_flipper": KEY_Z, "right_flipper": KEY_C, "steer_left": KEY_LEFT, "steer_right": KEY_RIGHT,
 "launch": KEY_X, "special": KEY_SPACE, "reset_ball": KEY_R, "pause": KEY_ENTER, "camera": KEY_V,
}
var steering: float = 0.0
var raw_steering: float = 0.0
var steering_block_reason: String = ""
var left_held: bool = false
var right_held: bool = false
var input_blocked: bool = false
var virtual_enabled: bool = false
var virtual_steering: float = 0.0
var virtual_left: bool = false
var virtual_right: bool = false
var virtual_launch: bool = false
var _axis_directions := {}
var _axis_pressed := false

func launch_held() -> bool:
 return virtual_launch if virtual_enabled else Input.is_action_pressed("launch")

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_ALWAYS
 _key_action("left_flipper", [CLASSIC_KEYS.left_flipper], JOY_BUTTON_LEFT_SHOULDER)
 _key_action("right_flipper", [CLASSIC_KEYS.right_flipper], JOY_BUTTON_RIGHT_SHOULDER)
 _key_action("steer_left", [CLASSIC_KEYS.steer_left])
 _key_action("steer_right", [CLASSIC_KEYS.steer_right])
 _key_action("special", [CLASSIC_KEYS.special], JOY_BUTTON_A)
 _key_action("pause", [CLASSIC_KEYS.pause, KEY_KP_ENTER, KEY_ESCAPE], JOY_BUTTON_START)
 _key_action("launch", [CLASSIC_KEYS.launch], JOY_BUTTON_X)
 _key_action("reset_ball", [CLASSIC_KEYS.reset_ball], JOY_BUTTON_BACK)
 _key_action("toggle_debug", [KEY_F1])
 _key_action("cycle_camera", [])
 for direction: int in [-1, 1]:
  var event := InputEventJoypadMotion.new()
  event.axis = JOY_AXIS_LEFT_X
  event.axis_value = float(direction)
  InputMap.action_add_event("steer_left" if direction < 0 else "steer_right", event)

func _key_action(action: String, keys: Array[Key], button: int = -1) -> void:
 if InputMap.has_action(action):
  return
 InputMap.add_action(action, 0.18)
 for key: Key in keys:
  var event := InputEventKey.new()
  event.physical_keycode = key
  InputMap.action_add_event(action, event)
 if button >= 0:
  var joy := InputEventJoypadButton.new()
  joy.button_index = button as JoyButton
  InputMap.action_add_event(action, joy)

func _physics_process(_delta: float) -> void:
 # Record input before deadzone/UI suppression so telemetry can explain a zero command.
 raw_steering = clampf(virtual_steering, -1.0, 1.0) if virtual_enabled else clampf(Input.get_action_raw_strength("steer_right") - Input.get_action_raw_strength("steer_left"), -1.0, 1.0)
 steering_block_reason = "Paused" if get_tree().paused else ("Editing a numeric field" if input_blocked else "")
 if get_tree().paused or input_blocked:
  steering = 0.0
  left_held = false
  right_held = false
  return
 steering = raw_steering if virtual_enabled else Input.get_axis("steer_left", "steer_right")
 left_held = virtual_left if virtual_enabled else Input.is_action_pressed("left_flipper")
 right_held = virtual_right if virtual_enabled else Input.is_action_pressed("right_flipper")

func _input(event: InputEvent) -> void:
 if not event is InputEventJoypadMotion: return
 # A held trigger or stick sends multiple samples. Emit one command per deflection,
 # while continuous steering and flipper state still come directly from Input.
 var axis := Vector2i(event.device, event.axis)
 var previous: int = _axis_directions.get(axis, 0)
 var direction := int(signf(event.axis_value)) if absf(event.axis_value) >= 0.5 else 0
 _axis_pressed = direction != 0 and direction != previous
 if _axis_pressed: _axis_directions[axis] = direction
 elif absf(event.axis_value) < 0.3: _axis_directions.erase(axis)

func _unhandled_input(event: InputEvent) -> void:
 var motion := event is InputEventJoypadMotion
 if motion and not _axis_pressed: return
 if event.is_action_pressed("pause", false, motion):
  pause_requested.emit()
 elif event.is_action_pressed("toggle_debug"):
  debug_requested.emit()
 elif not input_blocked and not get_tree().paused:
  if event.is_action_pressed("cycle_camera", false, motion):
   camera_requested.emit()
  elif event.is_action_pressed("launch", false, motion):
   launch_requested.emit()
  elif event.is_action_pressed("reset_ball", false, motion):
   reset_requested.emit()
  elif event.is_action_pressed("special", false, motion):
   special_requested.emit()
