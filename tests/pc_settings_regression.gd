extends "res://tests/prototype_act_playtest_regression.gd"
## Covers the player-facing menu, saved bindings, and their live gameplay actions.
const Options = preload("res://scripts/rendering_options.gd")
const ACT := "res://data/acts/Experiments/Side to Side.tres"

func tap(code: Key) -> void:
 for pressed in [true, false]:
  var event := InputEventKey.new()
  event.physical_keycode = code
  event.keycode = code
  event.pressed = pressed
  root.push_input(event, true)

func select_xbox(editor: Control, action: String, control: String) -> void:
 var picker: OptionButton = editor.xbox_pickers[action]
 for i in picker.item_count:
  if picker.get_item_metadata(i) == control:
   picker.select(i)
   picker.item_selected.emit(i)
   return
 check(false, "Xbox picker offers %s" % control)

func pad_button(code: JoyButton) -> void:
 for pressed in [true, false]:
  var event := InputEventJoypadButton.new()
  event.device = 2
  event.button_index = code
  event.pressed = pressed
  root.push_input(event, true)

func right_stick(value: float) -> void:
 var event := InputEventJoypadMotion.new()
 event.device = 2
 event.axis = JOY_AXIS_RIGHT_X
 event.axis_value = value
 root.push_input(event, true)

func run() -> void:
 var temp := "user://pc-settings-%d" % Time.get_ticks_usec()
 Options.settings_path = temp + "-graphics.cfg"
 session = Session.new()
 session.settings_path = temp + ".cfg"
 root.add_child(session)
 var panel: Control = session.setup_menu.advanced
 var opener: Button
 for button: Button in session.setup_menu.footer.get_children():
  if button.text == "Controls": opener = button
 opener.pressed.emit()
 var editor: Control = panel.controls.get_child(0)
 check(editor.is_visible_in_tree() and panel.controls_tab.button_pressed, "Controls opens the keyboard settings tab")
 editor.scheme.item_selected.emit(1)
 check(editor.bindings.keys.steer_left == KEY_A, "Split keyboard installs its preset")
 editor.buttons.launch.pressed.emit()
 tap(KEY_A)
 check("Steer left" in editor.notice.text and editor.bindings.keys.launch == KEY_K, "Conflict names the action and preserves both keys")
 tap(KEY_F11)
 check("Fullscreen" in editor.notice.text, "Fixed shortcut names its owner")
 tap(KEY_ESCAPE)
 check(editor.listening.is_empty() and panel.visible, "Escape cancels capture and keeps the tab open")
 editor.buttons.launch.pressed.emit()
 tap(KEY_H)
 check(editor.scheme.get_item_text(editor.scheme.selected) == "Custom", "Successful remap selects Custom")
 var loaded := Session.Bindings.new()
 loaded.load_from(session.settings_path)
 check(loaded.keys.launch == KEY_H and loaded.keys.steer_left == KEY_A, "Fresh load restores the custom scheme")
 editor.xbox_scheme.item_selected.emit(1)
 check(editor.bindings.xbox.left_flipper == "LT" and editor.bindings.xbox.right_flipper == "RT", "Trigger layout replaces both bumpers")
 select_xbox(editor, "launch", "LT")
 check("Left flipper" in editor.notice.text and editor.xbox_pickers.launch.text == "X", "Xbox conflict names the action and restores the picker")
 select_xbox(editor, "camera", "Right stick →")
 select_xbox(editor, "pause", "Y")
 loaded.load_from(session.settings_path)
 check(editor.xbox_scheme.selected == 2 and loaded.xbox.camera == "Right stick →" and loaded.xbox.pause == "Y" and loaded.keys.launch == KEY_H, "Both custom layouts survive reload independently")
 for button: Button in panel.tabs.get_children():
  if button.text == "Options": button.pressed.emit()
 var graphics: Control = panel.options.get_child(-1)
 var view := SubViewport.new()
 root.add_child(view)
 Options.register_view(view)
 graphics.profile.picker.item_selected.emit(0)
 graphics.pickers.scale_percent.item_selected.emit(0)
 graphics.pickers.msaa.item_selected.emit(0)
 check(is_equal_approx(view.scaling_3d_scale, 0.75) and view.msaa_3d == Viewport.MSAA_DISABLED, "Graphics controls update the live 3D viewport")
 var config := ConfigFile.new()
 check(config.load(Options.settings_path) == OK and config.get_value("rendering", "scale_percent") == 75 and graphics.profile.picker.selected == graphics.profile.picker.item_count - 1, "Individual setting persists and marks profile Custom")
 graphics.profile.picker.item_selected.emit(0)
 check(graphics.pickers.scale_percent.selected == 2, "Selecting a graphics preset refreshes the individual settings")
 view.free()
 session.configure_act_test(ACT)
 session._show_menu()
 await session.start_run()
 if await wait_started():
  var event := InputEventKey.new()
  event.physical_keycode = KEY_H
  check(event.is_action("launch") and session.game.launch_key_name == Session.Bindings.key_name(KEY_H), "Gameplay action and launch hint use the saved key")
  event.physical_keycode = KEY_K
  check(not event.is_action("launch"), "Old preset key no longer launches")
  check(InputMap.action_get_events("launch").any(func(e): return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_X), "Rebinding preserves gamepad launch")
  var trigger := InputEventJoypadMotion.new()
  trigger.device = 2
  trigger.axis = JOY_AXIS_TRIGGER_LEFT
  trigger.axis_value = 0.9
  check(trigger.is_action_pressed("left_flipper", false, true), "Trigger flippers accept another Xbox controller")
  var camera_before: int = session.game.presentation.camera_preset
  right_stick(0.7)
  var camera_after: int = session.game.presentation.camera_preset
  right_stick(0.92)
  check(camera_before != camera_after and camera_after == session.game.presentation.camera_preset, "One stick deflection cycles the camera once")
  right_stick(0.0)
  right_stick(-0.9)
  check(camera_after == session.game.presentation.camera_preset, "Opposite stick direction leaves camera alone")
  right_stick(0.0)
  pad_button(JOY_BUTTON_Y)
  await process_frame
  await process_frame
  var pause_editor: Control
  for node in session.overlay_root.find_children("*", "", true, false):
   if node is Session.KeyboardControls: pause_editor = node
   if node is Button and node.text == "Controls": node.pressed.emit()
  select_xbox(pause_editor, "launch", "B")
  var pad_launch := InputEventJoypadButton.new()
  pad_launch.device = 2
  pad_launch.button_index = JOY_BUTTON_B
  check(paused and pad_launch.is_action("launch") and session.game.launch_pad_name == "B", "Pause applies the selected Xbox button to gameplay and its prompt")
  select_xbox(pause_editor, "launch", "")
  check(not pad_launch.is_action("launch") and pause_editor.bindings.keys.launch == KEY_H, "Unassigning frees the Xbox input and preserves the keyboard binding")
  pause_editor.xbox_scheme.item_selected.emit(0)
  check(pause_editor.bindings.xbox == Session.Bindings.Xbox.DEFAULT and not trigger.is_action("left_flipper"), "Classic restores the default controller mapping")
  pause_editor.buttons.pause.pressed.emit()
  tap(KEY_P)
  pause_editor.buttons.camera.pressed.emit()
  tap(KEY_M)
  check(paused and session.pc_bindings.keys.pause == KEY_P, "Capturing keys in Pause keeps the run paused")
  tap(KEY_P)
  await process_frame
  var camera: int = session.game.presentation.camera_preset
  tap(KEY_M)
  check(not paused and camera != session.game.presentation.camera_preset, "Custom pause and camera bindings work during the same run")
 else:
  check(false, "Configured Act starts")
 await session._close_run()
 session.free()
 DirAccess.remove_absolute(temp + ".cfg")
 DirAccess.remove_absolute(Options.settings_path)
 print("PC SETTINGS | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
