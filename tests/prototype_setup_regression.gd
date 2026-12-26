extends SceneTree
const Session = preload("res://scripts/prototype/session.gd")
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")

func check(value: bool, label: String) -> void:
 checks += 1
 if value: print("PASS | ", label)
 else: failures += 1; push_error("FAIL | " + label)

func settle(session: Control) -> void:
 var deadline := Time.get_ticks_msec() + 120000
 while session.setup_menu.checking and Time.get_ticks_msec() < deadline: await process_frame
 check(not session.setup_menu.checking, "Bake validation completes")

func confirm_choice(button: Button) -> void:
 button.grab_focus()
 for pressed: bool in [true, false]:
  var confirm := InputEventJoypadButton.new()
  confirm.button_index = JOY_BUTTON_A
  confirm.pressed = pressed
  root.push_input(confirm, true)

func run() -> void:
 var session := Session.new()
 session.settings_path = "user://prototype-setup-regression.cfg"
 DirAccess.remove_absolute(session.settings_path)
 root.add_child(session)
 await settle(session)
 var setup: VBoxContainer = session.setup_menu
 var roster := session.overlay_root.find_child("RunnerRoster", true, false)
 var card := session.overlay_root.find_child("RunnerCard", true, false)
 for id: String in Session.Run.RunPlan.Configuration.Profile.character_ids():
  var tile := roster.get_node(id) as Button
  tile.button_pressed = true
  tile.pressed.emit()
  var definition: CharacterDefinition = CharacterSpecials.CHARACTERS[id]
  var shows_runner: bool = tile.icon != null and card.get_node("Portrait").texture != null and session.selected_character == id
  check(shows_runner and card.get_node("Details/Ability/Name").text == definition.type_action.label(),
   "Roster portrait selects %s and shows the right ability" % definition.display_name)
 var tails: Button = roster.get_node("tails")
 confirm_choice(tails)
 check(session.selected_character == "tails" and tails.button_pressed, "Controller confirm activates the focused runner")
 var saved_runner: String = session.selected_character
 var default_themes := Session.Run.RunPlan.Configuration.Profile.theme_ids()
 check(not session.start_button.disabled and session.run_configuration.zone_count == 2 and session.run_configuration.selected_theme_ids == default_themes and session.run_configuration.selected_act_paths == session.available_act_paths, "Fresh menu defaults and valid bakes enable Start")
 var challenge: Button = session.overlay_root.find_child("Challenge", true, false)
 var practice: Button = session.overlay_root.find_child("Practice", true, false)
 check(challenge.button_pressed and not practice.button_pressed and setup.zones.value == 2, "Fresh menu marks Challenge and two Zones")
 confirm_choice(practice)
 check(session.practice_mode and practice.button_pressed and not challenge.button_pressed, "Controller confirm switches to Practice")
 confirm_choice(setup.zones.get_child(6))
 check(setup.zones.value == 7 and session.run_configuration.zone_count == 7 and setup.run_length.text == "21 Acts", "The seventh numbered choice sets a 21-Act run")
 check(setup.theme_checks.keys() == Session.Run.RunPlan.Configuration.Profile.theme_ids() and setup.act_checks.keys() == session.available_act_paths, "Menu discovers the production catalogue")
 var panel: Control = setup.advanced
 check(panel.theme_buttons.keys().size() == setup.theme_checks.size() and panel.theme_buttons.has_all(setup.theme_checks.keys()), "The eras cover every available theme")
 confirm_choice(setup.customize)
 await process_frame
 check(panel.is_visible_in_tree() and panel.size == session.overlay_root.size and not session.panel_scroll.visible, "Settings replace the main menu across the full window")
 confirm_choice(panel.theme_buttons.rooftop_run)
 var night: Button = panel.variant_buttons.spagonia_night
 night.grab_focus()
 check(night.icon != null and night.tooltip_text == night.text and panel.game_name.text == "Sonic Unleashed", "Swatches preserve the game name and existing tooltip on focus")
 confirm_choice(panel.theme_buttons.green_hill)
 check(panel.all_button.button_pressed and panel.variant_buttons.values().all(func(button: Button): return button.button_pressed), "Fresh setup highlights every authored Green Hill variant")
 confirm_choice(panel.random_button)
 check(session.run_configuration.selected_variants("green_hill").is_empty(), "Random clears the explicit selection")
 confirm_choice(panel.variant_buttons.default)
 confirm_choice(panel.variant_buttons.GH1)
 check(session.run_configuration.selected_variants("green_hill") == ["GH1", "default"], "Controller confirm enables two variants for a theme")
 confirm_choice(panel.done)
 check(not panel.visible and session.panel_scroll.visible and setup.customize.has_focus(), "Done returns focus to Settings")
 # Exercise the exhaustive diagnostic path separately from normal Play.
 setup.inspect_bakes = true
 setup._recheck()
 check(setup.checking and setup.reason.is_visible_in_tree() and "1 / " in setup.reason.text and session.start_button.disabled, "Rechecking a cold Act shows progress before Play can be used")
 if DisplayServer.get_name() != "headless":
  await process_frame
  await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png("res://test-results/prototype-run-setup.png")
 for checkbox: CheckBox in setup.theme_checks.values(): checkbox.set_pressed_no_signal(false)
 setup._changed()
 check(session.start_button.disabled and "theme" in setup.reason.text, "Select none themes disables Start with reason")
 await session.start_run()
 check(session.game == null and session.state == "menu", "Invalid menu cannot start through direct action")
 await settle(session)
 check(setup.reason.visible and "theme" in setup.reason.text and session.start_button.disabled, "An older check cannot enable a superseded selection")
 setup.theme_checks.green_hill.set_pressed_no_signal(true)
 for count in 3:
  var index := 0
  for checkbox: CheckBox in setup.act_checks.values():
   checkbox.set_pressed_no_signal(index < count)
   index += 1
  setup._changed()
  check(session.start_button.disabled and "3 Acts" in setup.reason.text, "%d Acts disables Start with reason" % count)
 for checkbox: CheckBox in setup.act_checks.values(): checkbox.set_pressed_no_signal(true)
 setup.zones.value = 7
 setup._changed()
 await settle(session)
 check(not session.start_button.disabled and "21 Acts" in setup.reason.text, "Seven-Zone configuration is ready")
 setup.bake_errors["green_hill:" + str(session.available_act_paths[0])] = "Outdated Act data"
 setup._changed()
 check(setup.recheck_button.is_visible_in_tree() and session.start_button.disabled, "An outdated bake exposes the recovery action")
 setup.recheck_button.pressed.emit()
 await settle(session)
 check(not setup.recheck_button.visible and not session.start_button.disabled, "Recheck reads the bakes again and enables the same selection")
 var expected: Dictionary = session.run_configuration.snapshot()
 session.free()
 session = Session.new()
 session.settings_path = "user://prototype-setup-regression.cfg"
 root.add_child(session)
 await settle(session)
 check(session.run_configuration.snapshot() == expected, "Actual session reload restores setup")
 check(session.setup_menu.advanced.variant_buttons.default.button_pressed and session.setup_menu.advanced.variant_buttons.GH1.button_pressed, "Reload highlights each saved variant")
 check(session.practice_mode and session.overlay_root.find_child("Practice", true, false).button_pressed and session.setup_menu.zones.value == 7, "Reload marks the saved mode and length")
 check(session.selected_character == saved_runner and session.overlay_root.find_child("RunnerRoster", true, false).get_node(saved_runner).button_pressed, "Reload restores the selected runner and its marked tile")
 var reset: Button
 for button: Node in session.setup_menu.advanced.find_children("*", "Button", true, false):
  if button.text == "Reset run setup": reset = button
 reset.pressed.emit()
 await settle(session)
 check(session.run_configuration.zone_count == 2 and session.run_configuration.selected_theme_ids == default_themes and session.run_configuration.selected_act_paths == session.available_act_paths, "Reset restores defaults")
 check(session.setup_menu.zones.value == 2 and session.setup_menu.run_length.text == "6 Acts", "Reset restores the highlighted Zone count and Act total")
 check(session.setup_menu.advanced.all_button.button_pressed and not session.setup_menu.advanced.random_button.button_pressed, "Reset restores All variants")
 for theme: String in default_themes:
  var ids := Session.Run.RunPlan.Configuration.Variants.new().authored_records(theme).map(func(record: Dictionary): return record.id)
  ids.sort()
  check(session.run_configuration.selected_variants(theme) == ids, "Reset selects exactly the authored variants for " + theme)
 check(not session.setup_menu.reason.visible, "Successful validation clears the status")
 session.setup_menu.zones.value = 3
 check(not session.setup_menu.checking and not session.start_button.disabled and "9 Acts" in session.setup_menu.run_length.text, "Changing length reuses the validated pool immediately")
 # Full all-theme validation uses existing bakes only, with no builder present.
 for checkbox: CheckBox in session.setup_menu.theme_checks.values(): checkbox.set_pressed_no_signal(true)
 session.setup_menu.inspect_bakes = true
 session.setup_menu._recheck()
 await settle(session)
 check(not session.start_button.disabled, "Every production Act/theme combination has valid offline data")
 session.free()
 DirAccess.remove_absolute("user://prototype-setup-regression.cfg")
 # Let renderer cleanup finish before shutting down the test process.
 for i in 5: await process_frame
 print("RESULT | Prototype setup | %d checks | %d failures" % [checks, failures])
 quit(1 if failures else 0)
