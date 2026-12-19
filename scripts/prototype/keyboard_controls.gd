extends VBoxContainer
signal changed
const Bindings = preload("res://scripts/prototype/pc_bindings.gd")
const Art = preload("res://scripts/prototype/menu_style.gd")
const GAMEPAD := {"left_flipper": "LB", "right_flipper": "RB", "steer_left": "Left stick ←",
 "steer_right": "Left stick →", "launch": "X", "special": "A", "reset_ball": "Back / View",
 "pause": "Menu / Start", "camera": "Pause menu"}
var bindings: Bindings
var scheme := OptionButton.new()
var buttons := {}
var notice := Label.new()
var listening := ""
var captured_key: Key = KEY_NONE

func configure(value: Bindings) -> void:
 bindings = value
 add_theme_constant_override("separation", 6)
 var scheme_row := _row()
 _label(scheme_row, "Keyboard scheme")
 for preset: String in Bindings.PRESETS: scheme.add_item(preset)
 scheme.add_item("Custom")
 scheme.set_item_disabled(scheme.item_count - 1, true)
 scheme_row.add_child(scheme)
 scheme.size_flags_horizontal = SIZE_EXPAND_FILL
 scheme.accessibility_name = "Keyboard scheme"
 scheme.item_selected.connect(func(index: int):
  _stop_capture()
  _save(Bindings.PRESETS[scheme.get_item_text(index)]))
 var heading := _row()
 for title: String in ["ACTION", "KEYBOARD", "GAMEPAD"]:
  var caption := _label(heading, title)
  caption.theme_type_variation = &"RaceHeading"
  caption.add_theme_color_override("font_color", Art.GOLD)
  caption.custom_minimum_size.y = 34
 for action: String in Bindings.LABELS:
  var row := _row()
  _label(row, Bindings.LABELS[action])
  var button := Button.new()
  buttons[action] = button
  row.add_child(button)
  button.theme_type_variation = &"SetupChoice"
  button.custom_minimum_size.y = 36
  button.size_flags_horizontal = SIZE_EXPAND_FILL
  button.pressed.connect(_listen.bind(action))
  _label(row, GAMEPAD[action]).add_theme_color_override("font_color", Color("b8cce8"))
 notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 notice.add_theme_color_override("font_color", Art.GOLD)
 add_child(notice)
 notice.hide()
 var help := Label.new()
 help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 help.text = "Hold and release Launch at a plunger. Retry costs a Ball in Challenge.\nShift + camera cycles backward. Esc pauses. F11 toggles fullscreen."
 help.add_theme_font_size_override("font_size", 16)
 add_child(help)
 visibility_changed.connect(func():
  if not is_visible_in_tree(): _stop_capture())
 _sync()

func _row() -> HBoxContainer:
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 16)
 add_child(row)
 return row

func _label(row: HBoxContainer, title: String) -> Label:
 var label := Label.new()
 label.text = title
 label.size_flags_horizontal = SIZE_EXPAND_FILL
 row.add_child(label)
 return label

func _sync() -> void:
 scheme.select(scheme.item_count - 1)
 for i in scheme.item_count - 1:
  if bindings.keys == Bindings.PRESETS[scheme.get_item_text(i)]: scheme.select(i)
 for action: String in buttons:
  var key := Bindings.key_name(bindings.keys[action])
  buttons[action].text = key
  buttons[action].accessibility_name = "%s: %s" % [Bindings.LABELS[action], key]

func _listen(action: String) -> void:
 _stop_capture()
 listening = action
 var row: Control = buttons[action].get_parent()
 move_child(notice, row.get_index() + 1)
 buttons[action].text = "Press a key…"
 notice.text = "Press a new key for %s. Esc cancels." % Bindings.LABELS[action]
 notice.show()

func _stop_capture() -> void:
 listening = ""
 notice.hide()
 _sync()

func _save(mapping: Dictionary) -> void:
 var error := bindings.save(mapping)
 _sync()
 if error == OK:
  changed.emit()
 else:
  notice.text = "Could not save keyboard settings (%s)." % error_string(error)
  notice.show()

func _input(event: InputEvent) -> void:
 if not is_visible_in_tree() or not event is InputEventKey: return
 var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
 if captured_key == code and (event.echo or not event.pressed):
  get_viewport().set_input_as_handled()
  if not event.pressed: captured_key = KEY_NONE
  return
 if listening.is_empty(): return
 get_viewport().set_input_as_handled()
 if not event.pressed or event.echo: return
 captured_key = code
 if code == KEY_ESCAPE:
  _stop_capture()
  return
 if event.ctrl_pressed or event.alt_pressed or event.shift_pressed or event.meta_pressed:
  notice.text = "Press a single key without modifiers. Esc cancels."
  return
 var warning := bindings.conflict(listening, code, bindings.keys)
 if not warning.is_empty():
  notice.text = warning + " Choose another key or press Esc."
  return
 var mapping := bindings.keys.duplicate()
 mapping[listening] = code
 _stop_capture()
 _save(mapping)
