extends RefCounted
## Physical keyboard positions. Display labels follow the player's keyboard layout.
const CLASSIC := PlaygroundInput.CLASSIC_KEYS
const Xbox = preload("res://scripts/prototype/xbox_bindings.gd")
const SPLIT := {
 "left_flipper": KEY_J, "right_flipper": KEY_L, "steer_left": KEY_A, "steer_right": KEY_D,
 "launch": KEY_K, "special": KEY_SPACE, "reset_ball": KEY_R, "pause": KEY_ENTER, "camera": KEY_V,
}
const PRESETS := {"Classic": CLASSIC, "Split keyboard": SPLIT}
const LABELS := {
 "left_flipper": "Left flipper", "right_flipper": "Right flipper", "steer_left": "Steer left",
 "steer_right": "Steer right", "launch": "Launch", "special": "Special", "reset_ball": "Retry",
 "pause": "Pause", "camera": "Cycle camera",
}
const RESERVED := {KEY_ESCAPE: "Pause / Back", KEY_KP_ENTER: "Pause", KEY_TAB: "Menu navigation",
 KEY_F1: "Debug", KEY_F3: "Stats", KEY_F4: "Filters", KEY_F8: "Spin preview", KEY_F11: "Fullscreen"}
var keys := CLASSIC.duplicate()
var xbox := Xbox.DEFAULT.duplicate()
var settings_path: String

static func key_name(code: Key) -> String:
 if DisplayServer.get_name() == "headless": return OS.get_keycode_string(code)
 var local := DisplayServer.keyboard_get_keycode_from_physical(code)
 return OS.get_keycode_string(code if local == KEY_NONE else local)

func conflict(action: String, code: Key, mapping: Dictionary) -> String:
 if RESERVED.has(code): return "%s is used by %s." % [key_name(code), RESERVED[code]]
 for other: String in mapping:
  if other != action and mapping[other] == code:
   return "%s is already bound to %s." % [key_name(code), LABELS[other]]
 var typing_key := code >= KEY_SPACE and code <= KEY_ASCIITILDE
 var keypad := code >= KEY_KP_0 and code <= KEY_KP_9
 var navigation := code in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_ENTER, KEY_BACKSPACE, KEY_DELETE, KEY_HOME, KEY_END, KEY_PAGEUP, KEY_PAGEDOWN]
 if not (typing_key or keypad or navigation):
  return "Choose a letter, number, arrow, or another single typing key."
 return ""

func load_from(path: String) -> void:
 settings_path = path
 var settings := ConfigFile.new()
 if settings.load(path) != OK: return
 _read_xbox(settings)
 var saved: Variant = settings.get_value("controls", "keyboard", {})
 if not saved is Dictionary: return
 var candidate := CLASSIC.duplicate()
 for action: String in candidate:
  if saved.has(action): candidate[action] = saved[action]
 for action: String in candidate:
  if not candidate[action] is int or not conflict(action, candidate[action], candidate).is_empty(): return
 keys = candidate

func _read_xbox(settings: ConfigFile) -> void:
 var saved: Variant = settings.get_value("controls", "xbox", {})
 if not saved is Dictionary: return
 var candidate := Xbox.DEFAULT.duplicate()
 for action: String in candidate:
  if saved.has(action): candidate[action] = saved[action]
 for action: String in candidate:
  if not candidate[action] is String or not Xbox.conflict(action, candidate[action], candidate, LABELS).is_empty(): return
 xbox = candidate

func save(mapping: Dictionary) -> Error:
 var error := _write_mapping("keyboard", mapping)
 if error == OK: keys = mapping.duplicate()
 return error

func save_xbox(mapping: Dictionary) -> Error:
 var error := _write_mapping("xbox", mapping)
 if error == OK: xbox = mapping.duplicate()
 return error

func _write_mapping(device: String, mapping: Dictionary) -> Error:
 var settings := ConfigFile.new()
 var error := settings.load(settings_path)
 if error not in [OK, ERR_FILE_NOT_FOUND]: return error
 settings.set_value("controls", device, mapping)
 return settings.save(settings_path)

static func apply(mapping: Dictionary) -> void:
 # The gameplay router owns the actions and their controller events.
 for action: String in mapping:
  if action == "camera" or not InputMap.has_action(action): continue
  Input.action_release(action)
  for event in InputMap.action_get_events(action):
   if event is InputEventKey: InputMap.action_erase_event(action, event)
  var codes := [mapping[action]]
  if action == "pause": codes.append_array([KEY_KP_ENTER, KEY_ESCAPE])
  for code: Key in codes:
   var key := InputEventKey.new()
   key.physical_keycode = code
   InputMap.action_add_event(action, key)
