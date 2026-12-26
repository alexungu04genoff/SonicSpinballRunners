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

func pad_event(code: JoyButton, pressed: bool) -> void:
 var event := InputEventJoypadButton.new()
 event.device = 2
 event.button_index = code
 event.pressed = pressed
 root.push_input(event, true)

func pad_button(code: JoyButton) -> void:
 pad_event(code, true)
 pad_event(code, false)

func pad_axis(axis: JoyAxis, value: float) -> void:
 var event := InputEventJoypadMotion.new()
 event.device = 2
 event.axis = axis
 event.axis_value = value
 root.push_input(event, true)

func listen_xbox(editor: Control, action: String) -> void:
 editor.xbox_buttons[action].grab_focus()
 pad_button(JOY_BUTTON_A)
 check(editor.listening == action and editor.listening_xbox and editor.notice.visible, "Confirm prompts for a new Xbox input for " + action)

func run() -> void:
 var temp := "user://pc-settings-%d" % Time.get_ticks_usec()
 Options.settings_path = temp + "-graphics.cfg"
 session = Session.new()
 session.settings_path = temp + ".cfg"
 root.add_child(session)
 var panel: Control = session.setup_menu.advanced
 var buddies: Button = session.overlay_root.find_child("OpenCompendium", true, false)
 var runner := session.overlay_root.find_child("RunnerCard", true, false) as Control
 session.setup_menu.customize.grab_focus()
 pad_button(JOY_BUTTON_DPAD_RIGHT)
 check(buddies.has_focus(), "Right from Settings reaches Buddies")
 pad_button(JOY_BUTTON_A)
 var book: Control = session.overlay_root.find_child("BuddyCompendium", true, false)
 check(book.tiles[book.selected].has_focus() and not runner.is_visible_in_tree(), "Buddies opens on the selected portrait with the runner hidden")
 pad_button(JOY_BUTTON_B)
 check(buddies.has_focus() and runner.is_visible_in_tree(), "Back from the Compendium restores the opener and runner")
 var keywords: Button = session.overlay_root.find_child("OpenKeywords", true, false)
 keywords.pressed.emit()
 var index: Control = session.overlay_root.find_child("KeywordIndex", true, false)
 for category: Button in index.get_child(0).get_children():
  category.button_pressed = true
  category.pressed.emit()
  await process_frame
  var topics: Dictionary = Session.Terms.GROUPS[category.text]
  var entries := index.get_child(1).get_children()
  check(entries.size() == topics.size() and entries.all(func(entry): return entry.accessibility_name.contains(Session.Terms.definition(entry.get_child(0).get_child(0).text))), "Reference lists all terms for " + category.text)
 pad_button(JOY_BUTTON_B)
 check(keywords.has_focus() and not index.is_visible_in_tree(), "Controller Back returns from Keywords to setup")
 var opener: Button = session.setup_menu.customize
 opener.pressed.emit()
 panel.select_tab(3)
 var physics: Control = panel.physics.get_child(0)
 physics.sliders.bumper_boost.value = 25
 physics.combo.button_pressed = true
 var settings := ConfigFile.new()
 check(physics.is_visible_in_tree() and settings.load(session.settings_path) == OK and settings.get_value("run_setup", "physics").bumper_boost == 25, "Physics tab saves the selected boost")
 var tuned := PhysicsTuning.resolve(PhysicsTuning.BALANCED, {}, [physics.Physics.modifier(session.run_configuration.physics, 3)])
 check(is_equal_approx(tuned.bumper_rebound_multiplier, 0.75) and is_equal_approx(tuned.loop_speed_multiplier, 2.4) and tuned.gravity_scale == PhysicsTuning.BALANCED.gravity_scale, "Combo speed scales boosts from the base profile and leaves gravity alone")
 panel.select_tab(panel.controls_tab.get_index())
 var editor: Control = panel.controls.get_child(0)
 check(editor.is_visible_in_tree() and panel.controls_tab.button_pressed, "Settings provides keyboard controls")
 pad_button(JOY_BUTTON_RIGHT_SHOULDER)
 check(panel.themes.is_visible_in_tree() and panel.tabs.get_child(0).has_focus(), "Right bumper wraps from Controls to Themes")
 pad_button(JOY_BUTTON_RIGHT_SHOULDER)
 var order: Array = session.run_configuration.selected_act_paths.duplicate()
 check(panel.acts.is_visible_in_tree() and panel.act_preview.document != null, "Opening Acts shows a live board preview")
 var second := panel.act_grid.get_child(1) as CheckBox
 second.grab_focus()
 check(second.text == "Board 2" and panel.act_preview.title.text == "BOARD 2", "Acts use numeric display order and preview follows focus")
 for frame in 3: await process_frame
 var preview: Control = panel.act_preview
 check(preview.difficulty.text == preview.document.difficulty_label(), "Preview uses the saved board difficulty")
 check(not preview.description.text.is_empty() and preview.description.size.y >= preview.description.get_line_height(), "Board notes have room for visible text")
 check(session.run_configuration.selected_act_paths == order, "Previewing leaves the saved course order intact")
 pad_button(JOY_BUTTON_LEFT_SHOULDER)
 check(panel.themes.is_visible_in_tree(), "Left bumper returns to Themes from the board list")
 pad_button(JOY_BUTTON_B)
 check(not panel.visible and opener.has_focus(), "Cancel returns focus to Settings")
 opener.pressed.emit()
 panel.select_tab(panel.controls_tab.get_index())
 editor.scheme.item_selected.emit(1)
 check(editor.bindings.keys.steer_left == KEY_A, "Split keyboard installs its preset")
 editor.buttons.launch.grab_focus()
 tap(KEY_ENTER)
 check(editor.listening == "launch" and not editor.listening_xbox, "Enter starts capture without binding itself")
 tap(KEY_A)
 check("Steer left" in editor.notice.text and editor.bindings.keys.launch == KEY_K, "Conflict names the action and preserves both keys")
 tap(KEY_F11)
 check("Fullscreen" in editor.notice.text, "Fixed shortcut names its owner")
 tap(KEY_ESCAPE)
 check(editor.listening.is_empty() and panel.visible, "Escape cancels capture and keeps the tab open")
 editor.buttons.launch.pressed.emit()
 tap(KEY_H)
 check(editor.scheme.get_item_text(editor.scheme.selected) == "Custom", "Successful remap selects Custom")
 tap(KEY_ENTER)
 pad_button(JOY_BUTTON_B)
 check(editor.listening.is_empty() and panel.visible, "B cancels a keyboard prompt without leaving Settings")
 var loaded := Session.Bindings.new()
 loaded.load_from(session.settings_path)
 check(loaded.keys.launch == KEY_H and loaded.keys.steer_left == KEY_A, "Fresh load restores the custom scheme")
 editor.xbox_scheme.item_selected.emit(1)
 check(editor.bindings.xbox.left_flipper == "LT" and editor.bindings.xbox.right_flipper == "RT", "Trigger layout replaces both bumpers")
 pad_button(JOY_BUTTON_DPAD_RIGHT)
 check(editor.xbox_buttons.launch.has_focus(), "Right reaches the Xbox binding on the same row")
 for frame in 4: await process_frame
 for down in [true, false]:
  var click := InputEventMouseButton.new()
  click.position = editor.xbox_buttons.launch.get_global_rect().get_center()
  click.button_index = MOUSE_BUTTON_LEFT
  click.pressed = down
  root.push_input(click, true)
 check(editor.listening_xbox and editor.listening == "launch", "Clicking a binding prompts for input")
 tap(KEY_ESCAPE)
 check(panel.visible and editor.listening.is_empty() and editor.xbox_buttons.launch.text == "X", "Escape restores the old Xbox input")
 pad_button(JOY_BUTTON_A)
 pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.9)
 pad_axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
 check("Left flipper" in editor.notice.text and editor.bindings.xbox.launch == "X" and editor.listening == "launch", "Xbox conflict names the action and keeps listening")
 pad_button(JOY_BUTTON_RIGHT_SHOULDER)
 check(panel.controls.is_visible_in_tree() and editor.bindings.xbox.launch == "RB", "A bumper rebinds without switching tabs")
 listen_xbox(editor, "launch")
 pad_button(JOY_BUTTON_DPAD_UP)
 check(editor.xbox_buttons.launch.has_focus() and editor.bindings.xbox.launch == "D-pad up", "D-pad capture preserves menu focus")
 listen_xbox(editor, "launch")
 pad_button(JOY_BUTTON_X)
 check(editor.bindings.xbox.launch == "X", "Tap X binds the button")
 pad_axis(JOY_AXIS_RIGHT_X, 0.8)
 listen_xbox(editor, "camera")
 pad_axis(JOY_AXIS_RIGHT_X, 0.98)
 pad_axis(JOY_AXIS_RIGHT_X, 0.0)
 pad_axis(JOY_AXIS_LEFT_Y, 0.22)
 check(editor.listening == "camera" and editor.bindings.xbox.camera == "", "Held sticks and drift cannot claim a binding")
 pad_axis(JOY_AXIS_RIGHT_X, -0.85)
 pad_axis(JOY_AXIS_RIGHT_X, 0.0)
 check(editor.bindings.xbox.camera == "Right stick ←", "Capture preserves the stick direction")
 listen_xbox(editor, "camera")
 tap(KEY_DELETE)
 check(editor.xbox_buttons.camera.text == "Unassigned", "Delete frees a controller input")
 listen_xbox(editor, "camera")
 pad_axis(JOY_AXIS_RIGHT_X, 0.85)
 pad_axis(JOY_AXIS_RIGHT_X, 0.0)
 listen_xbox(editor, "pause")
 pad_event(JOY_BUTTON_B, true)
 await create_timer(0.75).timeout
 pad_event(JOY_BUTTON_B, false)
 check(editor.listening.is_empty() and editor.bindings.xbox.pause == "Menu" and panel.visible, "Holding B cancels without closing Settings")
 listen_xbox(editor, "pause")
 pad_button(JOY_BUTTON_Y)
 loaded.load_from(session.settings_path)
 check(editor.xbox_scheme.selected == 2 and loaded.xbox.camera == "Right stick →" and loaded.xbox.pause == "Y" and loaded.keys.launch == KEY_H, "Both custom layouts survive reload independently")
 for button: Button in panel.tabs.get_children():
  if button.text == "Options": button.pressed.emit()
 var graphics: Control = panel.options.get_child(-1)
 check(graphics.crt_on_ui.is_visible_in_tree() and graphics.crt_on_ui.button_pressed and session.crt_layer.layer > 1024, "Video defaults to CRT on menus, the HUD and popups")
 graphics.crt_on_ui.button_pressed = false
 var saved := ConfigFile.new()
 check(saved.load(session.settings_path) == OK and saved.get_value("player", "crt_on_ui", true) == false
  and session.crt_layer.layer < session.overlay.layer, "Video saves the playfield-only choice and clears the menu immediately")
 graphics.crt_on_ui.button_pressed = true
 check(session.crt_layer.layer > 1024, "Turning the UI effect back on covers embedded menus")
 graphics.crt_on_ui.button_pressed = false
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
 check(not graphics.crt_on_ui.button_pressed and not session.crt_layer.include_ui, "3D quality presets leave the UI choice intact")
 view.free()
 session.configure_act_test(ACT)
 session._show_menu()
 for label in ["Options", "Controls"]:
  var shortcut: Button
  for button: Button in session.overlay_root.find_children("*", "Button", true, false):
   if button.text == label and button.is_visible_in_tree(): shortcut = button
  check(is_instance_valid(shortcut), "Act test has a %s shortcut" % label)
  if not shortcut: continue
  shortcut.pressed.emit()
  check(session.page_back.has_focus() and not session.panel_scroll.visible, "Act test opens %s with Back focused" % label)
  pad_button(JOY_BUTTON_B)
  check(shortcut.has_focus() and session.panel_scroll.visible, "Cancel returns to the Act test %s shortcut" % label)
 await session.start_run()
 if await wait_started():
  var display = session.game.retro_filter
  check(display.is_enabled(display.Preset.CRT) and display.world_view.size.y == 480 and display.crt_layer.visible
   and display.crt_layer.layer > 0 and display.crt_layer.layer < session.game.hud.layer, "Playfield-only CRT retains the 480-line world below the HUD")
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
  pad_axis(JOY_AXIS_RIGHT_X, 0.7)
  var camera_after: int = session.game.presentation.camera_preset
  pad_axis(JOY_AXIS_RIGHT_X, 0.92)
  check(camera_before != camera_after and camera_after == session.game.presentation.camera_preset, "One stick deflection cycles the camera once")
  pad_axis(JOY_AXIS_RIGHT_X, 0.0)
  pad_axis(JOY_AXIS_RIGHT_X, -0.9)
  check(camera_after == session.game.presentation.camera_preset, "Opposite stick direction leaves camera alone")
  pad_axis(JOY_AXIS_RIGHT_X, 0.0)
  pad_button(JOY_BUTTON_Y)
  await process_frame
  await process_frame
  var pause_editor: Control
  var pause_controls: Button
  var pause_keywords: Button = session.overlay_root.find_child("OpenKeywords", true, false)
  pause_keywords.pressed.emit()
  check(paused and session.page_back.has_focus() and not session.panel_scroll.visible, "Keywords keeps play paused")
  tap(KEY_ESCAPE)
  check(paused and pause_keywords.has_focus() and session.panel_scroll.visible, "Closing Keywords returns to the paused menu")
  for node in session.overlay_root.find_children("*", "", true, false):
   if node is Session.KeyboardControls: pause_editor = node
   if node is Button and node.text == "Controls": pause_controls = node
  pause_controls.pressed.emit()
  check(paused and pause_editor.is_visible_in_tree() and not session.panel_scroll.visible, "Control mapping occupies its own paused page")
  tap(KEY_ESCAPE)
  check(paused and session.panel_scroll.visible and pause_controls.has_focus(), "Back leaves the game paused and restores focus")
  pause_controls.pressed.emit()
  listen_xbox(pause_editor, "launch")
  pad_button(JOY_BUTTON_B)
  var pad_launch := InputEventJoypadButton.new()
  pad_launch.device = 2
  pad_launch.button_index = JOY_BUTTON_B
  check(paused and pad_launch.is_action("launch") and session.game.launch_pad_name == "B", "Pause applies the selected Xbox button to gameplay and its prompt")
  listen_xbox(pause_editor, "launch")
  pad_event(JOY_BUTTON_X, true)
  await create_timer(0.75).timeout
  pad_event(JOY_BUTTON_X, false)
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
 check(not session.crt_layer.include_ui, "Closing a run preserves the playfield-only choice")
 session.free()
 DirAccess.remove_absolute(temp + ".cfg")
 DirAccess.remove_absolute(Options.settings_path)
 print("PC SETTINGS | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
