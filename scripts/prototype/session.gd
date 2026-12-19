extends Control
## Player-facing session flow; the run uses the shared authored streaming engine.
const Run = preload("res://scripts/prototype/zone_run.gd")
const Telemetry = preload("res://scripts/prototype/run_telemetry.gd")
const Archive = preload("res://scripts/prototype/telemetry_archive.gd")
const Sounds = preload("res://scripts/prototype/score_sounds.gd")
const Art = preload("res://scripts/prototype/menu_style.gd")
const BuddyCards = preload("res://scripts/prototype/buddy_cards.gd")
const BankBar = preload("res://scripts/prototype/buddy_bank_bar.gd")
const RunnerCard = preload("res://scenes/ui/runner_card.tscn")
const RosterGuide = preload("res://scripts/prototype/roster_guide.gd")
const Bindings = preload("res://scripts/prototype/pc_bindings.gd")
const KeyboardControls = preload("res://scripts/prototype/keyboard_controls.gd")
const Profile = Run.RunPlan.Configuration.Profile
const SETTINGS_PATH := "user://prototype_settings.cfg"
const EXPORT_DEFAULTS_PATH := "res://data/prototype_export_defaults.cfg"
const CHALLENGE_RECORDS := "two_zone_challenge_records"
const PRACTICE_RECORDS := "two_zone_practice_records"
var game: Node
var overlay: CanvasLayer
var overlay_root: Control
var panel_scroll: ScrollContainer
var state := "menu"
var transitioning := false
var selected_character := "sonic"
var sound_enabled := true
var practice_mode := false
var pc_bindings := Bindings.new()
var best_score := 0
var best_seconds := 0.0
var practice_best_score := 0
var practice_best_seconds := 0.0
var endless_best_score := 0
var settings_path := "user://player_settings.cfg" if Profile.player_run() else SETTINGS_PATH
var last_summary: Dictionary = {}
var last_run_configuration: RefCounted
var copy_status: Label
var available_act_paths: Array = []
var run_configuration: RefCounted
var setup_menu: VBoxContainer
var start_button: Button
var pause_resume_button: Button
var pause_camera_picker: OptionButton
var spin_lab: PanelContainer
var start_spin_lab := false
var archive_directory := Archive.DIRECTORY
var archive_attempted := false
var archive_result := {}
var last_export := {}
var last_json := ""
var archive_status: Label
var run_feel: TextEdit
var archived_json := ""
var note_timer: Timer

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_ALWAYS
 if get_parent() == get_tree().root: preload("res://scripts/rendering/play_window.gd").fit_to_display(get_window())
 get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
 get_tree().auto_accept_quit = false
 get_tree().root.close_requested.connect(_quit)
 for action in [&"ui_accept", &"ui_cancel"]:
  if InputMap.action_get_events(action).any(func(event): return event is InputEventJoypadButton): continue
  var binding := InputEventJoypadButton.new()
  binding.device = -1 # Accept menu actions from any connected controller.
  binding.button_index = JOY_BUTTON_A if action == &"ui_accept" else JOY_BUTTON_B
  InputMap.action_add_event(action, binding)
 note_timer = Timer.new()
 note_timer.one_shot = true
 note_timer.wait_time = 0.6
 note_timer.timeout.connect(_flush_run_feel)
 add_child(note_timer)
 available_act_paths = Run.RunPlan.StreamPlan.ROTATION_PATHS.duplicate() if Profile.player_run() else Run.RunPlan.source_paths()
 if run_configuration == null: run_configuration = Run.RunPlan.Configuration.new(available_act_paths)
 if Profile.player_run() and not run_configuration.single_act_test:
  run_configuration.endless = true
  run_configuration.selected_theme_ids = Profile.theme_ids()
 var settings := ConfigFile.new()
 pc_bindings.load_from(settings_path)
 var settings_loaded := settings.load(settings_path) == OK
 if not settings_loaded and FileAccess.file_exists(EXPORT_DEFAULTS_PATH):
  settings_loaded = settings.load(EXPORT_DEFAULTS_PATH) == OK
 if settings_loaded and not run_configuration.single_act_test:
  run_configuration.read_preferences(settings, available_act_paths)
  var saved := str(settings.get_value("player", "character", "sonic"))
  if saved in Run.RunPlan.Configuration.Profile.character_ids(): selected_character = saved
  sound_enabled = bool(settings.get_value("player", "sound", true))
  practice_mode = bool(settings.get_value("player", "practice", false))
  # Retain existing completion records across run setups and course versions.
  practice_best_score = maxi(0, int(settings.get_value(PRACTICE_RECORDS, "score", 0)))
  practice_best_seconds = maxf(0.0, float(settings.get_value(PRACTICE_RECORDS, "seconds", 0.0)))
  best_score = maxi(0, int(settings.get_value(CHALLENGE_RECORDS, "score", 0)))
  endless_best_score = maxi(0, int(settings.get_value("endless_challenge", "score", 0)))
  best_seconds = maxf(0.0, float(settings.get_value(CHALLENGE_RECORDS, "seconds", 0.0)))
 if selected_character not in Run.RunPlan.Configuration.Profile.character_ids():
  selected_character = Run.RunPlan.Configuration.Profile.character_ids()[0]
 overlay = CanvasLayer.new()
 overlay.layer = 40
 add_child(overlay)
 var arguments := OS.get_cmdline_user_args()
 start_spin_lab = "--spin-lab" in arguments
 if start_spin_lab:
  selected_character = "sonic"
  for id: String in CharacterSpecials.CHARACTER_IDS:
   if "--character=" + id in arguments: selected_character = id
  preload("res://scripts/diagnostics/shadow_review.gd").position_review_window(get_window())
 var act_argument := arguments.find("--act")
 if act_argument >= 0 and act_argument + 1 < arguments.size():
  var preview_path := ""
  for argument: String in arguments:
   if argument.begins_with("--atmosphere-preview="): preview_path = argument.trim_prefix("--atmosphere-preview=")
  configure_act_test(arguments[act_argument + 1], preview_path)
  for argument: String in arguments:
   if argument.begins_with("--theme="): run_configuration.selected_theme_ids = [argument.trim_prefix("--theme=")]
   if not start_spin_lab and argument.begins_with("--character="):
    var requested := argument.trim_prefix("--character=")
    if requested in Run.RunPlan.Configuration.Profile.character_ids(): selected_character = requested
  start_run.call_deferred()
  return
 _show_menu()

func configure_act_test(path: String, preview_path := "") -> void:
 run_configuration = Run.RunPlan.Configuration.new([path])
 run_configuration.single_act_test = true
 run_configuration.zone_count = 1
 if run_configuration.atmosphere_overrides.is_empty(): run_configuration.selected_theme_ids = ["green_hill"]
 if not preview_path.is_empty():
  var loaded := preload("res://scripts/atmosphere/playtest_snapshot.gd").read_preview(preview_path)
  run_configuration.atmosphere_preview_error = loaded.error
  if loaded.error.is_empty():
   run_configuration.atmosphere_preview = loaded.preview
   run_configuration.selected_theme_ids = [loaded.preview.theme]
   run_configuration.atmosphere_overrides.clear()
 practice_mode = true

func _save_settings() -> void:
 if run_configuration.single_act_test: return # Authoring tests do not overwrite normal run preferences or records.
 var settings := ConfigFile.new()
 settings.load(settings_path) # Preserve records from previous course versions.
 run_configuration.write_preferences(settings, available_act_paths)
 settings.set_value("player", "character", selected_character)
 settings.set_value("player", "sound", sound_enabled)
 settings.set_value("player", "practice", practice_mode)
 settings.set_value(PRACTICE_RECORDS, "score", practice_best_score)
 settings.set_value(PRACTICE_RECORDS, "seconds", practice_best_seconds)
 settings.set_value(CHALLENGE_RECORDS, "score", best_score)
 settings.set_value(CHALLENGE_RECORDS, "seconds", best_seconds)
 settings.set_value("endless_challenge", "score", endless_best_score)
 if settings.save(settings_path) != OK: push_warning("Could not save prototype preferences.")

func _camera_settings_path() -> String:
 # Editor playtests remember their view separately from normal player settings.
 return settings_path.get_basename() + "-act-camera.cfg" if run_configuration.single_act_test else settings_path

func _read_play_camera() -> int:
 var settings := ConfigFile.new()
 var fallback := TablePresentation.CameraPreset.DRAMATIC_PINBALL
 if settings.load(_camera_settings_path()) != OK: return fallback
 var saved: Variant = settings.get_value("player", "camera_preset", fallback)
 return saved if saved is int and saved in Run.PLAY_CAMERAS else fallback

func _save_play_camera(preset: int) -> void:
 var path := _camera_settings_path()
 var settings := ConfigFile.new()
 var error := settings.load(path)
 if error != OK and error != ERR_FILE_NOT_FOUND:
  push_warning("Could not read camera preferences: " + error_string(error))
  return
 settings.set_value("player", "camera_preset", preset)
 if settings.save(path) != OK: push_warning("Could not save camera preference.")

func _replace_overlay(next: Control) -> void:
 if is_instance_valid(overlay_root):
  # A button in this panel may still be emitting pressed. Retire it after dispatch.
  overlay_root.hide()
  overlay_root.process_mode = Node.PROCESS_MODE_DISABLED
  overlay_root.queue_free()
 overlay_root = next
 overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 overlay.add_child(overlay_root)

func _show_loading(message: String) -> void:
 state = "loading"
 var loading := Art.LoadingScreen.new()
 loading.message.text = message
 _replace_overlay(loading)

func _panel(title: String, subtitle: String) -> VBoxContainer:
 _replace_overlay(Control.new())
 var backdrop := Art.new()
 backdrop.screen = state
 overlay_root.add_child(backdrop)
 var scroll := ScrollContainer.new()
 panel_scroll = scroll
 scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.follow_focus = true
 overlay_root.add_child(scroll)
 var center := CenterContainer.new()
 center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 center.size_flags_vertical = Control.SIZE_EXPAND_FILL
 scroll.add_child(center)
 var card := PanelContainer.new()
 var menu := state == "menu"
 card.theme_type_variation = &"SetupPanel" if menu else &"MenuCard"
 center.add_child(card)
 var stack := VBoxContainer.new()
 stack.add_theme_constant_override("separation", 10)
 card.add_child(stack)
 var header := _label(stack, title, 38 if menu else 34, Color.WHITE)
 header.theme_type_variation = &"RaceHeading"
 var fit_panel := func():
  var width := scroll.get_parent_control().size.x
  if menu:
   var left := Art.setup_left(width)
   scroll.offset_left = maxf(0, left - 12)
   scroll.offset_right = left + Art.setup_width(width) + 12 - width if left > 0 else 0.0
   var height := scroll.get_parent_control().size.y
   header.visible = height >= (600 if left > 0 else 680) or run_configuration.single_act_test
   # On narrow screens the runner card shares the column with the controls.
   var available := height if left > 0 else height - 125
   stack.add_theme_constant_override("separation", clampi(int((available - 540) / 12), 7, 18))
  card.custom_minimum_size.x = Art.setup_width(width) if menu else clampf(width - 48.0, 0.0, 600.0)
 overlay_root.resized.connect(fit_panel)
 fit_panel.call()
 if not subtitle.is_empty(): _label(stack, subtitle, 18)
 return stack

func _label(parent: Node, text: String, size := 18, color := Color("d2e6ed")) -> Label:
 var label := Label.new()
 label.text = text
 label.add_theme_font_size_override("font_size", size)
 label.add_theme_color_override("font_color", color)
 parent.add_child(label)
 return label

func _action(parent: Node, text: String, callback: Callable, focus := false) -> Button:
 var button := Button.new()
 button.text = text
 button.custom_minimum_size.y = 42
 button.pressed.connect(callback)
 parent.add_child(button)
 if focus: button.call_deferred("grab_focus")
 return button

func _add_runner_picker(stack: VBoxContainer) -> void:
 var card := RunnerCard.instantiate()
 stack.add_child(card)
 var surface := overlay_root
 var guide := RosterGuide.new(surface, Profile.character_ids())
 stack.add_child(guide)
 var fit_picker := func():
  var stage := Art.runner_stage(surface.size)
  var parent := surface if stage.has_area() else stack
  if card.get_parent() != parent:
   card.reparent(parent, false)
   if parent == stack: stack.move_child(card, 1)
  card.layout_setup(stage, surface.size.y < 700)
  guide.fit(surface.size.y, Art.setup_width(surface.size.x), 0.0 if stage.has_area() else card.custom_minimum_size.y)
 card.show_runner(selected_character)
 var group := ButtonGroup.new()
 for id: String in guide.slots:
  if id.is_empty():
   var gap := Control.new()
   gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
   guide.roster.add_child(gap)
   continue
  var definition: CharacterDefinition = CharacterSpecials.CHARACTERS[id]
  var button := Button.new()
  button.name = id
  button.theme_type_variation = &"SetupChoice"
  button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  button.add_theme_constant_override("icon_max_width", 62)
  button.icon = Art.face(id)
  button.expand_icon = true
  if not button.icon: button.text = definition.display_name.left(1)
  button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
  button.accessibility_name = definition.selection_label
  button.tooltip_text = definition.selection_label + "\n" + definition.description
  button.toggle_mode = true
  button.button_group = group
  button.button_pressed = id == selected_character
  guide.roster.add_child(button)
  if button.button_pressed: button.call_deferred("grab_focus")
  button.pressed.connect(func():
   if selected_character == id: return
   selected_character = id
   card.show_runner(id)
   _save_settings())
 surface.resized.connect(fit_picker)
 fit_picker.call()

func _add_modes(stack: VBoxContainer) -> void:
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 10)
 stack.add_child(row)
 var group := ButtonGroup.new()
 for practice: bool in [false, true]:
  var mode := Button.new()
  mode.name = "Practice" if practice else "Challenge"
  mode.theme_type_variation = &"SetupChoice"
  mode.toggle_mode = true
  mode.button_group = group
  mode.custom_minimum_size.y = 68
  mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  row.add_child(mode)
  var copy := VBoxContainer.new()
  copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
  copy.alignment = BoxContainer.ALIGNMENT_CENTER
  copy.add_theme_constant_override("separation", 0)
  mode.add_child(copy)
  copy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  var title := _label(copy, mode.name.to_upper(), 20, Color.WHITE)
  title.theme_type_variation = &"RaceHeading"
  title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  var budget := _label(copy, "Unlimited Balls" if practice else "3 Balls per Act", 16, Color("c9e8ff"))
  budget.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  mode.accessibility_name = "%s, %s" % [mode.name, budget.text]
  mode.toggled.connect(func(active: bool):
   title.add_theme_color_override("font_color", Color("081e52") if active else Color.WHITE)
   budget.add_theme_color_override("font_color", Color("081e52") if active else Color("c9e8ff"))
   if active and practice_mode != practice:
    practice_mode = practice
    _save_settings())
  mode.button_pressed = practice_mode == practice

func _show_menu() -> void:
 state = "menu"
 var testing: bool = run_configuration.single_act_test
 var stack := _panel("ACT TEST" if testing else "RUN SETUP", "")
 _add_runner_picker(stack)
 _add_modes(stack)
 var goal := _label(stack, "Reach the target, hit the Goal Ring, then choose a Buddy.", 16, Color("b8cce8"))
 goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 var sound := CheckButton.new()
 sound.text = "Scoring sounds"
 sound.button_pressed = sound_enabled
 sound.toggled.connect(func(value: bool): sound_enabled = value; _save_settings())
 if testing:
  _label(stack, run_configuration.selected_act_paths[0].get_file(), 18)
  if not run_configuration.atmosphere_preview.is_empty():
   _label(stack, "Lab atmosphere: " + Art.atmosphere_label(run_configuration.atmosphere_preview.get("name", "Preview")), 16)
  var themes := OptionButton.new()
  for id: String in Run.RunPlan.Configuration.Profile.theme_ids():
   themes.add_item(Run.RunPlan.Configuration.Registry.NAMES[Run.RunPlan.Configuration.Registry.IDS.find(id)])
   themes.set_item_metadata(themes.item_count - 1, id)
   if id == run_configuration.selected_theme_ids[0]: themes.select(themes.item_count - 1)
  themes.tooltip_text = "Changing theme clears the current Lab atmosphere preview."
  themes.item_selected.connect(func(index: int):
   run_configuration.selected_theme_ids = [themes.get_item_metadata(index)]
   run_configuration.atmosphere_preview.clear()
  )
  stack.add_child(themes)
 start_button = _action(stack, "Play", start_run)
 start_button.theme_type_variation = &"SetupPlay"
 start_button.custom_minimum_size.y = 62
 var footer: HBoxContainer
 if not testing:
  setup_menu = preload("res://scripts/prototype/run_setup_menu.gd").new()
  stack.add_child(setup_menu)
  setup_menu.changed.connect(_save_settings)
  setup_menu.configure(run_configuration, available_act_paths, start_button)
  setup_menu.advanced.reparent(overlay_root, false)
  setup_menu.advanced.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  setup_menu.advanced.options.add_child(sound)
  setup_menu.advanced.controls.add_child(_keyboard_controls())
  footer = setup_menu.footer
  start_button.reparent(setup_menu, false)
  setup_menu.move_child(start_button, footer.get_index())
  setup_menu.advanced.visibility_changed.connect(_settings_visibility_changed.bind(setup_menu))
 else:
  stack.add_child(sound)
  footer = HBoxContainer.new()
 var graphics_parent: Node = stack if testing else setup_menu.advanced.options
 graphics_parent.add_child(preload("res://scripts/prototype/graphics_controls.gd").new())
 if testing: stack.add_child(footer)
 footer.add_theme_constant_override("separation", 8)
 if testing:
  _add_controls(footer, stack)
 else:
  var controls_button := _action(footer, "Controls", func():
   setup_menu.advanced.show()
   setup_menu.advanced.controls_tab.button_pressed = true
   setup_menu.advanced.controls_tab.pressed.emit()
   setup_menu.advanced.controls_tab.grab_focus())
  controls_button.theme_type_variation = &"SetupSecondary"
  controls_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 var quit_button := _action(footer, "Quit", _quit)
 quit_button.theme_type_variation = &"SetupSecondary"
 quit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _settings_visibility_changed(menu: Control) -> void:
 if menu != setup_menu or not menu.is_inside_tree() or not overlay_root.is_visible_in_tree(): return
 panel_scroll.visible = not menu.advanced.visible
 if panel_scroll.visible: menu.customize.grab_focus()

func _reveal_below(section: Control, opener: Control) -> void:
 if not section.is_visible_in_tree(): return
 # Wait for the expanded container to lay out before scrolling its opener into view.
 await get_tree().process_frame
 if not is_instance_valid(section) or not section.is_visible_in_tree(): return
 panel_scroll.scroll_vertical += maxi(0, roundi(opener.global_position.y - panel_scroll.global_position.y) - 12)

func _keyboard_controls() -> VBoxContainer:
 var editor := KeyboardControls.new()
 editor.configure(pc_bindings)
 editor.changed.connect(_apply_controls)
 return editor

func _apply_controls() -> void:
 if is_instance_valid(game) and is_instance_valid(game.controls):
  Bindings.apply(pc_bindings.keys)
  Bindings.Xbox.apply(pc_bindings.xbox)
  game.camera_cycle_key = pc_bindings.keys.camera
  game.launch_key_name = Bindings.key_name(pc_bindings.keys.launch)
  game.launch_pad_name = pc_bindings.xbox.launch

func _add_controls(button_row: Container, panel: Container) -> void:
 var help := _keyboard_controls()
 var button := _action(button_row, "Controls", func(): help.visible = not help.visible)
 help.visibility_changed.connect(_reveal_below.bind(help, button))
 if state == "menu": button.theme_type_variation = &"SetupSecondary"
 button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 help.hide()
 panel.add_child(help)

func _add_exit_actions(stack: VBoxContainer) -> void:
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 8)
 stack.add_child(row)
 for button: Button in [_action(row, "Return to menu", return_to_menu), _action(row, "Quit", _quit)]:
  button.theme_type_variation = &"SetupSecondary"
  button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func start_run() -> void:
 if state == "menu" and is_instance_valid(start_button) and start_button.disabled: return
 await _start_configured_run(run_configuration, selected_character, practice_mode)

func _start_configured_run(configuration: RefCounted, character_id: String, practice: bool, replay_seed: Variant = null) -> void:
 if transitioning: return
 var configuration_error: String = configuration.validation_error()
 if not configuration_error.is_empty():
  var stack := _panel("RUN COULD NOT START", configuration_error)
  _action(stack, "Quit", _quit, true)
  return
 transitioning = true
 _show_loading("Loading the first Act…")
 await _close_run("restarted")
 archive_attempted = false
 archive_result = {}
 last_summary = {}
 last_run_configuration = null
 last_export = {}
 last_json = ""
 archived_json = ""
 game = Run.new()
 game.initial_play_camera = _read_play_camera()
 game.play_camera_changed.connect(_save_play_camera)
 game.run_configuration = Run.RunPlan.Configuration.new(configuration.selected_act_paths)
 game.run_configuration.atmosphere_overrides = configuration.atmosphere_overrides.duplicate(true)
 game.run_configuration.zone_count = configuration.zone_count
 game.run_configuration.endless = configuration.endless
 game.run_configuration.selected_theme_ids = configuration.selected_theme_ids.duplicate()
 game.run_configuration.single_act_test = configuration.single_act_test
 game.run_configuration.single_act_use_bakes = configuration.single_act_use_bakes
 game.run_configuration.atmosphere_preview = configuration.atmosphere_preview.duplicate(true)
 game.replay_seed = replay_seed
 game.character_id = character_id
 game.practice_mode = practice
 game.completed.connect(_on_completed)
 game.draft_started.connect(_on_draft_started)
 add_child(game)
 _apply_controls()
 if is_instance_valid(game.controls):
  game.controls.camera_requested.connect(func():
   if state == "playing" and not game.finished and not game.drafting: game.step_play_camera(1))
 game.tree_exiting.connect(Bindings.apply.bind(Bindings.CLASSIC))
 game.tree_exiting.connect(Bindings.Xbox.apply.bind(Bindings.Xbox.DEFAULT))
 var sounds := Sounds.new()
 sounds.enabled = sound_enabled
 sounds.game = game
 game.add_child(sounds)
 overlay_root.hide()
 state = "playing"
 transitioning = false

func _close_run(reason := "returned_to_menu") -> void:
 _close_spin_lab()
 _flush_run_feel()
 if is_instance_valid(game):
  if not archive_attempted: _archive_run(game.run_summary(false, reason))
  await game.prepare_to_close()
  game.free()
  game = null
 get_tree().paused = false

func return_to_menu() -> void:
 if transitioning: return
 var abandoned := is_instance_valid(game) and not archive_attempted
 if state == "error" and abandoned and not game.started: abandoned = false
 transitioning = true
 _show_loading("Finishing the current run…")
 await _close_run()
 if abandoned: _on_completed(last_summary)
 else: _show_menu()
 transitioning = false

func _show_pause() -> void:
 state = "paused"
 var stack := _panel("PAUSED", "%s · %d points" % [game.act_title(game.active), game.score])
 pause_resume_button = _action(stack, "Resume", func(): game.toggle_pause(), true)
 pause_resume_button.theme_type_variation = &"PrimaryButton"
 _add_buddy_roster(stack)
 pause_camera_picker = OptionButton.new()
 pause_camera_picker.custom_minimum_size.y = 42
 for preset: int in Run.PLAY_CAMERAS:
  pause_camera_picker.add_item("Camera · " + TablePresentation.CAMERA_NAMES[preset], preset)
 pause_camera_picker.select(pause_camera_picker.get_item_index(game.presentation.camera_preset))
 pause_camera_picker.item_selected.connect(func(index: int):
  game.select_play_camera(pause_camera_picker.get_item_id(index)))
 stack.add_child(pause_camera_picker)
 _add_controls(stack, stack)
 if _can_inspect_character(): _action(stack, "%s spin preview   [F8]" % game.character_id.capitalize(), _open_spin_lab)
 _action(stack, "Restart run", start_run)
 _add_exit_actions(stack)

func _can_inspect_character() -> bool:
 if Profile.player_run(): return false
 if not is_instance_valid(game) or not game.started: return false
 if game.finished or game.closing or game.drafting or game.loading_boundary or is_instance_valid(game.transfer): return false
 var pose = game.combo_celebration.character_pose
 return is_instance_valid(pose.runners_roll) or is_instance_valid(pose.sage)

func _open_spin_lab() -> void:
 if not _can_inspect_character() or is_instance_valid(spin_lab): return
 if not get_tree().paused: game.toggle_pause()
 if not get_tree().paused: return
 state = "spin_lab"
 overlay_root.hide()
 spin_lab = preload("res://experiments/visual_lab/sonic_spin_lab.gd").new()
 spin_lab.game = game
 spin_lab.resume_requested.connect(_resume_spin_lab)
 overlay.add_child(spin_lab)

func _close_spin_lab() -> void:
 if not is_instance_valid(spin_lab): return
 spin_lab.finish()
 spin_lab.hide()
 spin_lab.process_mode = Node.PROCESS_MODE_DISABLED
 spin_lab.queue_free()
 spin_lab = null

func _resume_spin_lab() -> void:
 _close_spin_lab()
 state = "playing"
 if get_tree().paused: game.toggle_pause()

func _add_buddy_roster(stack: VBoxContainer) -> void:
 var owned: Run.Buddies = game.buddies
 var heading := HBoxContainer.new()
 heading.custom_minimum_size.y = 31
 stack.add_child(heading)
 var count := owned.persistent_slots()
 var caption := _label(heading, "Your Buddies   ·   %d / %d slots" % [count, Run.Buddies.PERSISTENT_CAP], 18, Color.WHITE)
 caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 var toggle := Button.new()
 toggle.name = "BuddySlots"
 toggle.text = "Details"
 toggle.visible = not owned.levels.is_empty()
 toggle.accessibility_name = "Buddy effects and contributions"
 toggle.toggle_mode = true
 toggle.custom_minimum_size = Vector2(94, 31)
 toggle.add_theme_font_size_override("font_size", 15)
 toggle.add_theme_stylebox_override("normal", BuddyCards.box(Color("192b48")))
 toggle.add_theme_stylebox_override("hover", BuddyCards.box(Color("29456b")))
 toggle.add_theme_stylebox_override("pressed", BuddyCards.box(Color("335782")))
 BuddyCards.focus_frame(toggle)
 heading.add_child(toggle)
 var slots := GridContainer.new()
 slots.name = "EquippedBuddies"
 slots.add_theme_constant_override("h_separation", 10)
 slots.add_theme_constant_override("v_separation", 8)
 stack.add_child(slots)
 var remove := _remove_buddy if state == "draft" else Callable()
 for id: String in owned.levels:
  if not Run.Buddies.CATALOG[id].persistent: continue
  var entry := Run.Buddies.Catalog.definition(id)
  slots.add_child(BuddyCards.slot(entry, owned.levels[id], buddy_portrait(entry), remove))
 for i in Run.Buddies.PERSISTENT_CAP - count:
  slots.add_child(BuddyCards.slot({}, 0, null))
 var fit_slots := func():
  var width := overlay_root.size.x
  slots.columns = 5 if width >= 680 else (3 if width >= 450 else 2)
  slots.custom_minimum_size.x = minf(816, maxf(0, width - 84))
 overlay_root.resized.connect(fit_slots)
 fit_slots.call()
 var list := VBoxContainer.new()
 list.name = "BuddyRoster"
 list.hide()
 stack.add_child(list)
 toggle.toggled.connect(list.set_visible)
 if owned.levels.is_empty():
  _label(list, "Your first pick comes after clearing an Act.", 16)
 for id: String in owned.levels:
  var entry: Dictionary = Run.Buddies.CATALOG[id]
  var level: int = owned.levels[id]
  var stats := PackedStringArray([Run.Buddies.Catalog.gameplay_rarity(id)])
  if entry.persistent: stats.append("Level %d" % level)
  var status := owned.progress(id)
  if not status.is_empty(): stats.append(status)
  if owned.contributions.has(id) or entry.effects[0].id in ["score_percent", "copy", "amplify", "category"]:
   stats.append("%+d points this run" % int(owned.contributions.get(id, 0)))
  for effect: Dictionary in entry.effects:
   match effect.id:
    "enemy_rings", "physical_ring_cadence": stats.append("%d virtual Rings" % int(owned.run_counters.get("virtual_rings:" + id, 0)))
    "rescue": stats.append("Rescue used" if owned.rescues_used.has(id) else "Rescue ready")
    "next_act_balls": stats.append("Next Act" if owned.next_act_balls > 0 else "Used")
  var title := _label(list, "%s   ·   %s" % [entry.name, " · ".join(stats)], 17, Color("ffe07a"))
  title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  var detail := _label(list, str(entry.descriptions[level - 1]).replace("\n", " "), 15)
  detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _remove_buddy(id: String) -> void:
 if transitioning or not is_instance_valid(game) or state != "draft": return
 if not game.remove_buddy(id): return
 _refresh_draft(0)

func _reroll_buddies(surface: Control) -> void:
 if transitioning or not is_instance_valid(game) or state != "draft" or surface != overlay_root: return
 var price: int = game.buddies.reroll_cost()
 if game.reroll_buddies(): _refresh_draft(-price)

func _refresh_draft(change: int) -> void:
 var expanded := (overlay_root.find_child("BuddySlots", true, false) as Button).button_pressed
 var choices := {}
 if change == 0:
  for option: OptionButton in overlay_root.find_children("BuddyChoice", "OptionButton", true, false):
   choices[option.get_meta("buddy_id")] = _card_option(option)
 _show_draft(game.results.back(), game.buddies.draft_cards(), choices, change, change < 0)
 var details := overlay_root.find_child("BuddySlots", true, false) as Button
 details.button_pressed = expanded and details.visible

static func buddy_portrait(offer: Dictionary) -> TextureRect:
 var portrait := Art.icon(BuddyCards.portrait_texture(offer.art_path), Vector2(120, 110))
 portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 return portrait

func _on_draft_started(act_result: Dictionary, offers: Array[Dictionary]) -> void:
 _show_draft(act_result, offers, {}, game.buddies.act_counters.get("rings_deposited", 0))

func _show_draft(act_result: Dictionary, offers: Array[Dictionary], selections: Dictionary, change: int, reveal := true) -> void:
 state = "draft"
 var next: Dictionary = game.pending_act.plan
 var next_theme: String = game.library.themes[next.theme].display_name
 var stack := _panel("CHOOSE A BUDDY", "%s · Act %d · Next target %d" % [next_theme, next.act + 1, Run.RunPlan.target(next.sequence)])
 var buddy_points: int = Run.Buddies.total(act_result.buddy_contributions)
 var earned := _label(stack, "Act cleared   %d points + %d from Team  %+d from Buddies = %d" % [act_result.normal_score, act_result.team_contributions.score, buddy_points, act_result.score], 17)
 earned.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 var bank := BankBar.new()
 stack.add_child(bank)
 bank.setup(game.buddies, change, _reroll_buddies.bind(overlay_root))
 _add_buddy_roster(stack)
 # In a stacked draft, focusing the last action scrolls past the whole roster.
 var focus_roster: bool = (overlay_root.size.x < 768 or overlay_root.size.y < 640) and not game.buddies.levels.is_empty()
 if focus_roster: stack.find_child("BuddySlots", true, false).call_deferred("grab_focus")
 var cards := GridContainer.new()
 cards.name = "BuddyOffers"
 cards.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 cards.add_theme_constant_override("h_separation", 12)
 cards.add_theme_constant_override("v_separation", 12)
 stack.add_child(cards)
 if change < 0:
  cards.modulate.a = 0.35
  cards.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(cards, "modulate:a", 1.0, 0.18)
 var portraits: Array[TextureRect] = []
 var has_choice := false
 for i in offers.size():
  var offer: Dictionary = offers[i]
  var picker: OptionButton
  if offer.has("options"):
   picker = OptionButton.new()
   picker.name = "BuddyChoice"
   picker.set_meta("buddy_id", offer.id)
   picker.accessibility_name = "Copy target" if offer.id == "lock_on_cartridge" else "Bonus category"
   picker.fit_to_longest_item = false
   picker.clip_text = true
   picker.add_theme_font_size_override("font_size", 15)
   for key: String in offer.options:
    picker.add_item(offer.options[key])
    picker.set_item_metadata(picker.item_count - 1, key)
    if selections.get(offer.id, "") == key: picker.select(picker.item_count - 1)
  var locked: bool = offer.needs_slot
  var button := _action(cards, "", _pick_card.bind(str(offer.id), picker), not focus_roster and not locked and not has_choice)
  has_choice = has_choice or not locked
  button.disabled = locked
  if locked: button.focus_mode = Control.FOCUS_NONE
  BuddyCards.style_offer(button, offer.rarity)
  button.name = "Buddy_" + str(offer.id)
  var status := "Upgrade Buddy" if offer.acquired else ("No slot needed" if offer.consumable else "Uses 1 Buddy slot")
  if locked: status = "Use − above to free a slot"
  var row := VBoxContainer.new()
  row.mouse_filter = Control.MOUSE_FILTER_IGNORE
  row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  row.offset_left = 14
  row.offset_right = -14
  row.offset_top = 12
  row.offset_bottom = -12
  row.add_theme_constant_override("separation", 6)
  button.add_child(row)
  var portrait := buddy_portrait(offer)
  var mat := BuddyCards.mat(portrait, offer.rarity)
  row.add_child(mat)
  if reveal and offer.rarity == "Legendary": BuddyCards.reveal_legendary(mat)
  portraits.append(portrait)
  var copy := VBoxContainer.new()
  copy.alignment = BoxContainer.ALIGNMENT_CENTER
  copy.add_theme_constant_override("separation", 2)
  copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
  row.add_child(copy)
  var name_label := _label(copy, offer.name, 21, Color("ffe07a"))
  name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  var tier := "ONE-SHOT" if offer.consumable else "LEVEL %d" % offer.level
  var level := _label(copy, offer.rarity.to_upper() + "   ·   " + tier, 14, BuddyCards.COLORS[offer.rarity])
  level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  var timing := _label(copy, "", 15)
  timing.name = "BuddyTiming"
  timing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  var update_timing := func():
   var when: String = game.buddies.offer_timing(offer.id, _card_option(picker))
   timing.visible = not when.is_empty()
   timing.text = when
   timing.add_theme_color_override("font_color", Color("94eaca") if when == "Next Act" else Color("ffce99"))
   button.tooltip_text = "%s · %s · %s" % [offer.name, offer.rarity, status]
   if timing.visible: button.tooltip_text += "\n" + when
   button.accessibility_name = button.tooltip_text.replace("\n", ". ") + ". " + str(offer.description).replace("\n", " ")
  update_timing.call()
  if picker: picker.item_selected.connect(func(_index: int): update_timing.call())
  var description := _label(copy, str(offer.description).replace("\n", " "), 16)
  description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  if picker: copy.add_child(picker)
  var example: Dictionary = game.buddies.score_example(offer.id, _card_option(picker))
  if not example.is_empty():
   var preview := _label(copy, _preview_text(example), 15, Color("ffe07a"))
   preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
   preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
   if picker:
    picker.item_selected.connect(func(_index: int):
     preview.text = _preview_text(game.buddies.score_example(offer.id, _card_option(picker))))
  var slot := _label(row, status, 14, Color("ffc19f") if locked else Color("8fe9b1"))
  slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
  slot.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
  slot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 var footer := BoxContainer.new()
 footer.add_theme_constant_override("separation", 12)
 stack.add_child(footer)
 if not has_choice:
  var message := "No eligible Buddies · Continue" if offers.is_empty() else "Keep current Buddies · Continue"
  var keep := _action(footer, message, _choose_buddy.bind(""), not focus_roster)
  keep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 _action(footer, "Return to menu", return_to_menu).size_flags_horizontal = Control.SIZE_EXPAND_FILL
 var fit_cards := func():
  var available := maxf(1, overlay_root.size.x - 84)
  footer.vertical = available < 490
  stack.add_theme_constant_override("separation", 6 if overlay_root.size.y < 740 else 10)
  var gap := cards.get_theme_constant("h_separation")
  cards.columns = clampi(floori((available + gap) / (220.0 + gap)), 1, maxi(1, offers.size()))
  var width := minf(408 if cards.columns == 1 else 264, floorf((available - gap * (cards.columns - 1)) / cards.columns))
  var height := _offer_height(cards.columns, width)
  var compact := height < 342
  for i in portraits.size():
   portraits[i].custom_minimum_size.y = 60 if compact else 100
   var button := cards.get_child(i) as Button
   var row := button.get_child(0) as VBoxContainer
   row.add_theme_constant_override("separation", 4 if compact else 6)
   button.custom_minimum_size = Vector2(width, maxf(height, row.get_combined_minimum_size().y + 24))
 overlay_root.resized.connect(fit_cards)
 fit_cards.call()
 for button: Button in cards.get_children():
  var row := button.get_child(0) as VBoxContainer
  var fit_height := func():
   button.custom_minimum_size.y = maxf(row.get_combined_minimum_size().y + 24, _offer_height(cards.columns, button.custom_minimum_size.x))
  row.minimum_size_changed.connect(fit_height)
  fit_height.call()

func _offer_height(columns: int, width: float) -> float:
 if columns == 1: return 220
 return 280 if columns < 3 or width < 250 or overlay_root.size.y < 800 else 342

func _card_option(picker: OptionButton) -> String:
 return str(picker.get_item_metadata(picker.selected)) if picker != null else ""

func _preview_text(example: Dictionary) -> String:
 var team_bonus: int = game.specials.definition.team.score_bonus(Scorecraft.score_category(str(example.kind)), 100)
 return "100-point %s\n%d now  →  %d with Buddy" % [str(example.kind).replace("_", " "), example.before + team_bonus, example.after + team_bonus]

func _pick_card(id: String, picker: OptionButton) -> void:
 _choose_buddy(id, _card_option(picker))

func _choose_buddy(id: String, selection := "") -> void:
 if transitioning or not is_instance_valid(game) or not game.choose_buddy(id, selection): return
 state = "playing"
 overlay_root.hide()

func _on_completed(summary: Dictionary) -> void:
 _archive_run(summary)
 var endless: bool = summary.run_configuration.get("endless", false)
 if endless and not summary.practice and summary.termination_reason == "out_of_balls":
  endless_best_score = maxi(endless_best_score, int(summary.score))
 if summary.won and not run_configuration.single_act_test:
  if summary.practice:
   practice_best_score = maxi(practice_best_score, int(summary.score))
   if practice_best_seconds <= 0.0 or float(summary.seconds) < practice_best_seconds: practice_best_seconds = float(summary.seconds)
  else:
   best_score = maxi(best_score, int(summary.score))
   if best_seconds <= 0.0 or float(summary.seconds) < best_seconds: best_seconds = float(summary.seconds)
 _save_settings()
 state = "results"
 var stack := _panel("RUN COMPLETE" if summary.won else ("OUT OF BALLS" if last_export.termination_reason == "out_of_balls" else "RUN ABANDONED"), "")
 stack.add_theme_constant_override("separation", 7)
 var card := RunnerCard.instantiate()
 stack.add_child(card)
 card.show_runner(summary.character, summary.score)
 var stats := HFlowContainer.new()
 stats.add_theme_constant_override("h_separation", 18)
 stack.add_child(stats)
 _label(stats, "PRACTICE" if summary.practice else "CHALLENGE", 17)
 _label(stats, "TIME  " + _time_text(summary.seconds), 17)
 _label(stats, "%d %s LOST" % [summary.drains, "BALL" if summary.drains == 1 else "BALLS"], 17)
 var details := VBoxContainer.new()
 details.add_theme_constant_override("separation", 7)
 _action(stack, "Run details" if Profile.player_run() else "Run details & feedback", func(): details.visible = not details.visible)
 stack.add_child(details)
 details.hide()
 _label(details, "Run seed: %d" % summary.seed, 16)
 var scroll := ScrollContainer.new()
 scroll.custom_minimum_size.y = minf(180.0, get_viewport_rect().size.y * 0.21)
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 details.add_child(scroll)
 var act_rows := VBoxContainer.new()
 act_rows.add_theme_constant_override("separation", 12)
 act_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.add_child(act_rows)
 for act: Dictionary in summary.acts:
  var data: Dictionary = act.telemetry
  var target_time := "not reached" if data.time_to_target_seconds == null else _time_text(data.time_to_target_seconds)
  var goal_time := "not reached" if data.time_target_to_goal_seconds == null else "+" + _time_text(data.time_target_to_goal_seconds)
  var act_line := _label(act_rows, "ZONE %d · ACT %d · %s%s\n%d / %d · target %s · goal %s · total %s · Buddies %+d" % [act.zone, act.zone_act, act.title, " · NOT CLEARED" if not act.cleared else "", act.score, act.target, target_time, goal_time, _time_text(data.total_time_seconds), data.final_buddy_score], 16)
  act_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  var drafts: Array = summary.get("buddy_drafts", [])
  if act.act <= drafts.size():
   var draft: Dictionary = drafts[act.act - 1]
   var line := _label(act_rows, _draft_result(draft), 15, Color("94eaca"))
   line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 _label(details, "Scoring: %d base / combo / special + %d from Team  %+d from Buddies" % [summary.normal_score, summary.team_contributions.score, Run.Buddies.total(summary.buddy_contributions)], 17)
 for id: String in summary.buddies:
  var level := " · One-shot" if not Run.Buddies.CATALOG[id].persistent else " Lv.%d" % summary.buddies[id]
  _label(act_rows, "%s%s: %+d points" % [Run.Buddies.CATALOG[id].name, level, int(summary.buddy_contributions.get(id, 0))], 17, Color("8fe9b1"))
 if summary.has("buddy_state"):
  for id: String in summary.buddy_state.get("removed", {}):
   _label(act_rows, "%s · Removed at Lv.%d · %+d points" % [Run.Buddies.CATALOG[id].name, summary.buddy_state.removed[id], int(summary.buddy_contributions.get(id, 0))], 17)
  var state_label := _label(details, summary.buddy_state.summary, 15)
  state_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  _label(details, "Buddy virtual Rings: %d · Emergency rescues: %d" % [summary.buddy_state.run.get("virtual_rings", 0), summary.buddy_state.run.get("rescues", 0)], 16)
 if endless:
  var cleared: int = summary.acts.filter(func(act): return act.cleared).size()
  var record := "" if summary.practice else "   ·   Best score  %d" % endless_best_score
  _label(stack, "Endless   ·   Acts cleared  %d%s" % [cleared, record], 18, Color("8fe9b1"))
 elif not run_configuration.single_act_test:
  _label(stack, "%s best (all setups): %d" % ["Practice" if summary.practice else "Challenge", practice_best_score if summary.practice else best_score], 18, Color("8fe9b1"))
 if not Profile.player_run(): _add_feedback(details)
 var run_actions := HBoxContainer.new()
 run_actions.add_theme_constant_override("separation", 10)
 stack.add_child(run_actions)
 if summary.started:
  var replay := _action(run_actions, "Replay same course", _start_configured_run.bind(last_run_configuration, summary.character, summary.practice, summary.seed), true)
  replay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 var new_run := _action(run_actions, "New run", start_run, not summary.started)
 new_run.theme_type_variation = &"PrimaryButton"
 new_run.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 _add_exit_actions(stack)

func _draft_result(draft: Dictionary) -> String:
 var actions := PackedStringArray()
 var spent := 0
 for hand: Dictionary in draft.hands:
  spent += int(hand.price)
  for removal: Dictionary in hand.removed:
   actions.append("Removed " + Run.Buddies.CATALOG[removal.id].name)
 if draft.hands.size() > 1:
  actions.append("%d %s · %d Rings spent" % [draft.hands.size() - 1, "reroll" if draft.hands.size() == 2 else "rerolls", spent])
 if draft.outcome == "picked":
  var item: Dictionary = Run.Buddies.CATALOG[draft.pick.id]
  actions.append("Picked " + item.name + (" Lv.%d" % draft.pick.level if item.persistent else ""))
 else:
  actions.append("Kept roster" if draft.outcome == "kept" else "Left during draft")
 return " · ".join(actions)

func _add_feedback(details: VBoxContainer) -> void:
 _label(details, "Run feel (optional)", 16)
 run_feel = TextEdit.new()
 run_feel.name = "RunFeel"
 run_feel.placeholder_text = "How did this run feel? What felt fun, frustrating, too easy or confusing?"
 run_feel.custom_minimum_size.y = 100
 run_feel.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
 run_feel.text = str(last_export.get("run_feel", ""))
 run_feel.text_changed.connect(func(): _set_run_feel(run_feel.text))
 details.add_child(run_feel)
 archive_status = _label(details, "Telemetry saved: " + str(archive_result.path).get_file() if archive_result.get("error", "").is_empty() else str(archive_result.error), 14)
 if not archive_result.get("error", "").is_empty(): details.show()
 archive_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 _action(details, "Open telemetry folder", _open_telemetry_folder)
 _action(details, "Copy run data", _copy_run_data)
 copy_status = _label(details, "", 14, Color("8fe9b1"))
 copy_status.hide()

func _archive_run(summary: Dictionary) -> void:
 if archive_attempted: return
 archive_attempted = true
 last_run_configuration = game.run_configuration
 last_summary = summary.duplicate(true)
 last_summary["ended_at_local"] = Time.get_datetime_string_from_system(false)
 last_export = Telemetry.export_run(last_summary)
 last_json = JSON.stringify(last_export, "  ", false, true)
 archive_result = Archive.save(last_json, last_export, archive_directory)
 if archive_result.error.is_empty(): archived_json = last_json
 if not archive_result.error.is_empty(): push_warning(archive_result.error)

func _set_run_feel(text: String) -> void:
 last_export["run_feel"] = text
 last_summary["run_feel"] = text
 last_json = JSON.stringify(last_export, "  ", false, true)
 note_timer.start()

func _flush_run_feel() -> void:
 if is_instance_valid(note_timer): note_timer.stop()
 if last_json == archived_json or archive_result.get("path", "").is_empty(): return
 var result := Archive.update_notes(archive_result.path, archived_json, last_json)
 if result.error.is_empty():
  archived_json = last_json
  if is_instance_valid(archive_status): archive_status.text = "Telemetry saved (including run feel)"
 else:
  if is_instance_valid(archive_status): archive_status.text = result.error
  push_warning(result.error)

func run_data_json() -> String:
 return last_json if not last_json.is_empty() else JSON.stringify(Telemetry.export_run(last_summary), "  ", false, true)

func _open_telemetry_folder() -> void:
 var error := DirAccess.make_dir_recursive_absolute(archive_directory)
 if error == OK: error = OS.shell_open(ProjectSettings.globalize_path(archive_directory))
 if error != OK:
  archive_status.text = "Could not open telemetry folder: " + ProjectSettings.globalize_path(archive_directory)
  push_warning(archive_status.text)

func _copy_run_data() -> void:
 if state != "results" or last_summary.is_empty(): return
 _flush_run_feel()
 DisplayServer.clipboard_set(run_data_json())
 copy_status.text = "Run data copied"
 copy_status.show()

static func _time_text(seconds: float) -> String:
 return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]

func _process(_delta: float) -> void:
 if transitioning or not is_instance_valid(game): return
 var error: String = game.last_source_error
 if error.is_empty() and is_instance_valid(game.library): error = game.library.error
 if not error.is_empty() and state != "error":
  state = "error"
  var stack := _panel("RUN INTERRUPTED" if game.started else "RUN COULD NOT START", "")
  var explanation := _label(stack, error)
  explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  _action(stack, "Return to menu", return_to_menu, true)
  _action(stack, "Quit", _quit)
  return
 if not game.started or game.finished or game.loading_boundary: return
 if start_spin_lab and state == "playing":
  start_spin_lab = false
  _open_spin_lab()
  return
 if state == "spin_lab" and not get_tree().paused:
  _resume_spin_lab()
  return
 if get_tree().paused and state == "playing": _show_pause()
 elif not get_tree().paused and state == "paused":
  state = "playing"
  overlay_root.hide()

func _input(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo:
  if state == "spin_lab" and event.keycode in [KEY_F8, KEY_ESCAPE]:
   get_viewport().set_input_as_handled()
   _resume_spin_lab()
   return
  if state in ["playing", "paused"] and event.keycode == KEY_F8 and _can_inspect_character():
   get_viewport().set_input_as_handled()
   _open_spin_lab()
   return
 if not event is InputEventKey or state not in ["playing", "paused"] or not is_instance_valid(game) or not game.started: return
 var code: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
 if code in [pc_bindings.keys.pause, KEY_KP_ENTER]:
  var focus := get_viewport().gui_get_focus_owner()
  if code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and state == "paused" and focus != null and focus != pause_resume_button and overlay_root.is_ancestor_of(focus): return
  # Give pause priority over UI accept during gameplay.
  get_viewport().set_input_as_handled()
  if event.pressed and not event.echo: game.toggle_pause()

func _unhandled_key_input(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
  get_viewport().set_input_as_handled()

func _quit() -> void:
 if transitioning: return
 transitioning = true
 await _close_run("quit")
 get_tree().quit()
