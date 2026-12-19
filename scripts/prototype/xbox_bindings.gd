extends RefCounted
## Xbox controls use Godot's standard controller mapping, independent of device ID.
const BUTTONS := {
 "A": JOY_BUTTON_A, "B": JOY_BUTTON_B, "X": JOY_BUTTON_X, "Y": JOY_BUTTON_Y,
 "LB": JOY_BUTTON_LEFT_SHOULDER, "RB": JOY_BUTTON_RIGHT_SHOULDER,
 "View": JOY_BUTTON_BACK, "Menu": JOY_BUTTON_START,
 "Left stick click": JOY_BUTTON_LEFT_STICK, "Right stick click": JOY_BUTTON_RIGHT_STICK,
 "D-pad left": JOY_BUTTON_DPAD_LEFT, "D-pad right": JOY_BUTTON_DPAD_RIGHT,
 "D-pad up": JOY_BUTTON_DPAD_UP, "D-pad down": JOY_BUTTON_DPAD_DOWN,
}
const AXES := {
 "LT": [JOY_AXIS_TRIGGER_LEFT, 1], "RT": [JOY_AXIS_TRIGGER_RIGHT, 1],
 "Left stick ←": [JOY_AXIS_LEFT_X, -1], "Left stick →": [JOY_AXIS_LEFT_X, 1],
 "Left stick ↑": [JOY_AXIS_LEFT_Y, -1], "Left stick ↓": [JOY_AXIS_LEFT_Y, 1],
 "Right stick ←": [JOY_AXIS_RIGHT_X, -1], "Right stick →": [JOY_AXIS_RIGHT_X, 1],
 "Right stick ↑": [JOY_AXIS_RIGHT_Y, -1], "Right stick ↓": [JOY_AXIS_RIGHT_Y, 1],
}
const DEFAULT := {"left_flipper": "LB", "right_flipper": "RB", "steer_left": "Left stick ←",
 "steer_right": "Left stick →", "launch": "X", "special": "A", "reset_ball": "View",
 "pause": "Menu", "camera": ""}

static func trigger_layout() -> Dictionary:
 var layout := DEFAULT.duplicate()
 layout.left_flipper = "LT"
 layout.right_flipper = "RT"
 return layout

static func conflict(action: String, control: String, mapping: Dictionary, labels: Dictionary) -> String:
 if control.is_empty(): return ""
 if not BUTTONS.has(control) and not AXES.has(control): return "Unknown Xbox control."
 for other: String in mapping:
  if other != action and mapping[other] == control:
   return "%s is already bound to %s." % [control, labels[other]]
 return ""

static func apply(mapping: Dictionary) -> void:
 for action: String in mapping:
  var input_action := "cycle_camera" if action == "camera" else action
  if not InputMap.has_action(input_action): continue
  Input.action_release(input_action)
  for existing in InputMap.action_get_events(input_action):
   if existing is InputEventJoypadButton or existing is InputEventJoypadMotion:
    InputMap.action_erase_event(input_action, existing)
  var control: String = mapping[action]
  if control.is_empty(): continue
  var event: InputEvent
  if BUTTONS.has(control):
   var button := InputEventJoypadButton.new()
   button.button_index = BUTTONS[control]
   event = button
  else:
   var motion := InputEventJoypadMotion.new()
   motion.axis = AXES[control][0]
   motion.axis_value = AXES[control][1]
   event = motion
  event.device = -1
  InputMap.action_add_event(input_action, event)
