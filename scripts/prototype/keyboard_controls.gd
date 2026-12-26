extends VBoxContainer
signal changed
const Bindings = preload("res://scripts/prototype/pc_bindings.gd")
const Art = preload("res://scripts/prototype/menu_style.gd")
const Xbox = Bindings.Xbox
const PAD_HINT := "Hold B or press Esc to cancel. Hold X or press Delete to clear."
const AXIS_NEUTRAL := 0.3
const AXIS_CAPTURE := 0.65
var bindings: Bindings
var scheme := OptionButton.new()
var xbox_scheme := OptionButton.new()
var xbox_buttons := {}
var buttons := {}
var notice := Label.new()
var listening := ""
var listening_xbox := false
var captured_key: Key = KEY_NONE
var held_axes := {}
var hold := Timer.new()
var held_button: InputEventJoypadButton

func configure(value: Bindings) -> void:
 bindings = value
 add_theme_constant_override("separation", 9)
 var scheme_row := _row()
 _label(scheme_row, "Keyboard scheme")
 for preset: String in Bindings.PRESETS: scheme.add_item(preset)
 scheme.add_item("Custom")
 scheme.set_item_disabled(scheme.item_count - 1, true)
 scheme_row.add_child(scheme)
 scheme.size_flags_horizontal = SIZE_EXPAND_FILL
 scheme.custom_minimum_size.y = 42
 scheme.accessibility_name = "Keyboard scheme"
 scheme.item_selected.connect(func(index: int):
  _stop_capture()
  _save(Bindings.PRESETS[scheme.get_item_text(index)]))
 var xbox_row := _row()
 _label(xbox_row, "Xbox scheme")
 xbox_row.add_child(xbox_scheme)
 xbox_scheme.size_flags_horizontal = SIZE_EXPAND_FILL
 xbox_scheme.custom_minimum_size.y = 42
 xbox_scheme.accessibility_name = "Xbox scheme"
 for title in ["Classic", "Trigger flippers", "Custom"]: xbox_scheme.add_item(title)
 xbox_scheme.set_item_disabled(2, true)
 xbox_scheme.item_selected.connect(func(index: int):
  _stop_capture()
  _save_xbox(Xbox.DEFAULT if index == 0 else Xbox.trigger_layout()))
 var heading := _row()
 for title: String in ["ACTION", "KEYBOARD", "XBOX"]:
  var caption := _label(heading, title)
  caption.theme_type_variation = &"RaceHeading"
  caption.add_theme_color_override("font_color", Art.GOLD)
  caption.custom_minimum_size.y = 34
 for action: String in Bindings.LABELS:
  var row := _row()
  _label(row, Bindings.LABELS[action])
  buttons[action] = _binding_button(row, action, false)
  xbox_buttons[action] = _binding_button(row, action, true)
  Art.link_row([buttons[action], xbox_buttons[action]])
 hold.one_shot = true
 hold.wait_time = 0.65
 hold.timeout.connect(func():
  if held_button.button_index == JOY_BUTTON_B: _stop_capture()
  else: _choose_xbox(""))
 add_child(hold)
 notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 notice.add_theme_color_override("font_color", Art.GOLD)
 notice.add_theme_font_size_override("font_size", 19)
 notice.item_rect_changed.connect(_reveal_notice)
 add_child(notice)
 notice.hide()
 var help := Label.new()
 help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 help.text = "Hold Launch as power rises and falls. Release at the peak for maximum speed.\nRetry costs a Ball in Challenge. Shift + camera cycles backward. Esc pauses. F11 toggles fullscreen."
 help.add_theme_font_size_override("font_size", 19)
 help.add_theme_color_override("font_color", Color("b8cce8"))
 help.add_theme_constant_override("line_spacing", 4)
 add_child(help)
 visibility_changed.connect(func():
  if not is_visible_in_tree():
   held_axes.clear()
   _stop_capture())
 _sync()

func _binding_button(row: Control, action: String, xbox: bool) -> Button:
 var button := Button.new()
 row.add_child(button)
 button.theme_type_variation = &"SetupChoice"
 button.custom_minimum_size.y = 40
 button.size_flags_horizontal = SIZE_EXPAND_FILL
 button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
 button.pressed.connect(_listen.bind(action, xbox))
 button.focus_exited.connect(func():
  if listening == action and listening_xbox == xbox: _stop_capture())
 return button

func _reveal_notice() -> void:
 if not notice.is_visible_in_tree(): return
 var parent := get_parent()
 while parent and not parent is ScrollContainer: parent = parent.get_parent()
 if parent: parent.ensure_control_visible.call_deferred(notice)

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
 xbox_scheme.select(0 if bindings.xbox == Xbox.DEFAULT else (1 if bindings.xbox == Xbox.trigger_layout() else 2))
 for action: String in buttons:
  var key := Bindings.key_name(bindings.keys[action])
  buttons[action].text = key
  buttons[action].accessibility_name = "%s keyboard: %s" % [Bindings.LABELS[action], key]
  var control: String = bindings.xbox[action]
  xbox_buttons[action].text = "Unassigned" if control.is_empty() else control
  xbox_buttons[action].accessibility_name = "%s Xbox: %s" % [Bindings.LABELS[action], xbox_buttons[action].text]

func _choose_xbox(control: String) -> void:
 var warning := Xbox.conflict(listening, control, bindings.xbox, Bindings.LABELS)
 if not warning.is_empty():
  notice.text = warning + " Try another input. " + PAD_HINT
  return
 var mapping := bindings.xbox.duplicate()
 mapping[listening] = control
 _stop_capture()
 _save_xbox(mapping)

func _save_xbox(mapping: Dictionary) -> void:
 var error := bindings.save_xbox(mapping)
 _sync()
 if error == OK:
  changed.emit()
 else:
  notice.text = "Could not save Xbox settings (%s)." % error_string(error)
  notice.show()

func _listen(action: String, xbox: bool) -> void:
 var cancel := listening == action and listening_xbox == xbox
 _stop_capture()
 if cancel: return
 listening = action
 listening_xbox = xbox
 var button: Button = xbox_buttons[action] if xbox else buttons[action]
 button.grab_focus()
 move_child(notice, button.get_parent().get_index() + 1)
 button.text = "Press a button…" if xbox else "Press a key…"
 if xbox:
  notice.text = "Press a button, pull a trigger or move a stick for %s. " % Bindings.LABELS[action] + PAD_HINT
 else:
  notice.text = "Press a new key for %s. Cancel with Esc or the controller’s B button." % Bindings.LABELS[action]
 button.accessibility_name = notice.text
 notice.show()

func _stop_capture() -> void:
 listening = ""
 listening_xbox = false
 hold.stop()
 held_button = null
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
 if not is_visible_in_tree(): return
 if event is InputEventJoypadMotion:
  _axis_input(event)
  return
 if event is InputEventJoypadButton and not listening.is_empty():
  get_viewport().set_input_as_handled()
  if listening_xbox: _button_input(event)
  elif event.is_action_pressed("ui_cancel"): _stop_capture()
  return
 if not event is InputEventKey: return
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
 if listening_xbox:
  if code == KEY_DELETE: _choose_xbox("")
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

func _button_input(event: InputEventJoypadButton) -> void:
 # B and X remain bindable on a tap. Holding either invokes its prompt shortcut.
 if held_button:
  if event.pressed or held_button.device != event.device or held_button.button_index != event.button_index: return
  hold.stop()
  held_button = null
 elif not event.pressed: return
 elif event.button_index in [JOY_BUTTON_B, JOY_BUTTON_X]:
  held_button = event
  hold.start()
  return
 var control: Variant = Xbox.BUTTONS.find_key(event.button_index)
 if control != null: _choose_xbox(control)

func _axis_input(event: InputEventJoypadMotion) -> void:
 # Ignore a stick still held from menu navigation, then swallow the captured
 # deflection until it returns to neutral so it cannot move focus or resume play.
 var axis := Vector2i(event.device, event.axis)
 var magnitude := absf(event.axis_value)
 if not listening.is_empty() or held_axes.get(axis, false): get_viewport().set_input_as_handled()
 if magnitude < AXIS_NEUTRAL:
  held_axes.erase(axis)
 elif listening.is_empty():
  if not held_axes.has(axis): held_axes[axis] = false
 elif listening_xbox and not held_button and magnitude >= AXIS_CAPTURE and not held_axes.has(axis):
  held_axes[axis] = true
  var control: Variant = Xbox.AXES.find_key([event.axis, int(signf(event.axis_value))])
  if control != null: _choose_xbox(control)
