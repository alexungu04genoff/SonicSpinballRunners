extends VBoxContainer
## Run setup lives inside the session's existing scroll panel.
signal changed
signal validation_frame
signal validation_draw
const Plan = preload("res://scripts/prototype/run_plan.gd")
const Registry = preload("res://scripts/themes/theme_registry.gd")
const Bake = preload("res://scripts/endless/geometry_bake.gd")
var configuration: RefCounted
var paths: Array
var start_button: Button
var reason: Label
var validation_progress: ProgressBar
var recheck_button: Button
var zones: ZonePicker
var advanced := preload("res://scripts/prototype/run_settings.gd").new()
var theme_checks := advanced.theme_checks
var act_checks := advanced.act_checks
var run_length: Label
var footer: HBoxContainer
var customize: Button
var settings_opener: Button
var bake_errors := {}
var theme_fingerprints := {}
var theme_validity := {}
var generation := 0
var checking := false
var inspect_bakes := OS.has_feature("editor")
var _previous_bake: Resource

class ZonePicker extends HBoxContainer:
 signal value_changed(count: int)
 var value: int:
  get: return group.get_pressed_button().get_meta("zone_count")
  set(count): get_child(7 if count == 0 else clampi(count, 1, 7) - 1).button_pressed = true
 var group := ButtonGroup.new()

 func _init(count: int) -> void:
  size_flags_horizontal = Control.SIZE_EXPAND_FILL
  add_theme_constant_override("separation", 8)
  for number in [1, 2, 3, 4, 5, 6, 7, 0]:
   var button := Button.new()
   button.set_meta("zone_count", number)
   button.text = "Endless" if number == 0 else str(number)
   button.accessibility_name = "Endless run" if number == 0 else ("1 Zone" if number == 1 else "%d Zones" % number)
   button.toggle_mode = true
   button.button_group = group
   button.theme_type_variation = &"SetupChoice"
   button.custom_minimum_size = Vector2(28 if number > 0 else 96, 46)
   button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
   add_child(button)
   button.toggled.connect(func(active: bool):
    if active: value_changed.emit(number))
  value = count

func _ready() -> void:
 RenderingServer.frame_post_draw.connect(_after_draw)

func _process(_delta: float) -> void:
 validation_frame.emit()

func _after_draw() -> void:
 validation_draw.emit()

func configure(value: RefCounted, available: Array, start: Button) -> void:
 configuration = value
 paths = available
 start_button = start
 add_theme_constant_override("separation", 12)
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 12)
 add_child(row)
 var title := Label.new()
 title.text = "ZONES"
 title.theme_type_variation = &"RaceHeading"
 title.add_theme_font_size_override("font_size", 17)
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 row.add_child(title)
 zones = ZonePicker.new(0 if configuration.endless else configuration.zone_count)
 add_child(zones)
 run_length = Label.new()
 run_length.custom_minimum_size.x = 67
 run_length.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
 run_length.add_theme_color_override("font_color", Color("b8cce8"))
 run_length.add_theme_font_size_override("font_size", 16)
 row.add_child(run_length)
 zones.value_changed.connect(func(count: int):
  configuration.endless = count == 0
  if count > 0: configuration.zone_count = count
  _changed())
 advanced.configure(configuration, paths)
 advanced.selection_changed.connect(_changed)
 advanced.variants_changed.connect(changed.emit)
 advanced.reset_requested.connect(_reset)
 add_child(advanced)
 reason = _label("")
 reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 reason.add_theme_color_override("font_color", Color("b8cce8"))
 reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 reason.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 validation_progress = ProgressBar.new()
 validation_progress.show_percentage = false
 validation_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
 reason.add_child(validation_progress)
 validation_progress.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
 validation_progress.offset_top = -7
 recheck_button = Button.new()
 recheck_button.text = "Recheck Act data"
 recheck_button.theme_type_variation = &"SetupChoice"
 recheck_button.custom_minimum_size.y = 40
 recheck_button.pressed.connect(func():
  bake_errors.clear()
  theme_fingerprints.clear()
  theme_validity.clear()
  _changed())
 add_child(recheck_button)
 footer = HBoxContainer.new()
 add_child(footer)
 customize = Button.new()
 customize.text = "Settings"
 customize.theme_type_variation = &"SetupSecondary"
 customize.custom_minimum_size.y = 42
 customize.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 customize.pressed.connect(open_settings.bind(customize, 0))
 footer.add_child(customize)
 _changed()

func open_settings(opener: Button, index: int) -> void:
 settings_opener = opener
 advanced.show()
 advanced.select_tab(index)

func _label(text: String) -> Label:
 var label := Label.new()
 label.text = text
 add_child(label)
 return label

func _reset() -> void:
 configuration.zone_count = 2
 configuration.endless = Plan.Configuration.Profile.player_run()
 zones.value = 0 if configuration.endless else configuration.zone_count
 for id: String in theme_checks:
  theme_checks[id].set_pressed_no_signal(configuration.endless or id in Plan.Configuration.Profile.default_themes())
 configuration.atmosphere_overrides.clear()
 for check: CheckBox in act_checks.values(): check.set_pressed_no_signal(true)
 _changed()

func _changed() -> void:
 run_length.text = "∞ Acts" if configuration.endless else "%d Acts" % (configuration.zone_count * Plan.ACTS_PER_ZONE)
 configuration.selected_theme_ids = []
 configuration.selected_act_paths = []
 for id: String in Registry.IDS:
  if theme_checks.has(id) and theme_checks[id].button_pressed: configuration.selected_theme_ids.append(id)
 for path: String in paths:
  if act_checks.has(path) and act_checks[path].button_pressed: configuration.selected_act_paths.append(path)
 advanced.refresh()
 changed.emit()
 generation += 1
 start_button.disabled = true
 # Reserve Play's slot so validation never moves the controls under the cursor.
 start_button.hide()
 reason.custom_minimum_size.y = start_button.custom_minimum_size.y
 recheck_button.hide()
 var error: String = configuration.validation_error()
 validation_progress.visible = error.is_empty()
 validation_progress.value = 0
 reason.show()
 reason.add_theme_color_override("font_color", Color("b8cce8") if error.is_empty() else Color("ffda45"))
 reason.text = error if not error.is_empty() else "Checking selected Acts…"
 if not checking: _validate(generation)

func _validate(ticket: int) -> void:
 start_button.disabled = true
 checking = true
 var error: String = configuration.validation_error()
 var documents: Array = []
 if error.is_empty():
  for path: String in configuration.selected_act_paths:
   var loaded: Dictionary = Plan.Document.load_document(path)
   if loaded.document == null:
    error = loaded.error
    break
   documents.append(loaded.document)
  if error.is_empty(): error = Plan.pool_error(documents)
 # Match the diagnostic authoring builder used by EndlessGame. Normal runs
 # still validate every selected bake before enabling Play.
 var from_source := OS.has_feature("editor") and "--no-bakes" in OS.get_cmdline_user_args()
 if error.is_empty() and not from_source:
  var selected_paths: Array = configuration.selected_act_paths.duplicate()
  var selected_themes: Array = configuration.selected_theme_ids.duplicate()
  var checked := 0
  var total := selected_paths.size() * selected_themes.size()
  validation_progress.max_value = total
  for theme: String in selected_themes:
   for index in selected_paths.size():
    var path: String = selected_paths[index]
    checked += 1
    var key := theme + ":" + path
    if not bake_errors.has(key):
     validation_progress.value = checked - 1
     reason.text = "Checking Act data · %d / %d" % [checked, total]
     if inspect_bakes: await validation_frame
     if is_queued_for_deletion(): return
     if ticket != generation:
      _validate(generation)
      return
     # Check every theme against the same freshly loaded pool for this ticket.
     bake_errors[key] = await _bake_error(path, theme, documents[index])
     if is_queued_for_deletion(): return
     if ticket != generation:
      _validate(generation)
      return
    if not bake_errors[key].is_empty():
     error = bake_errors[key]
     recheck_button.visible = inspect_bakes
     break
   if not error.is_empty(): break
 _previous_bake = null
 checking = false
 validation_progress.hide()
 reason.custom_minimum_size.y = 0
 reason.text = error if not error.is_empty() else run_length.text
 reason.visible = not error.is_empty()
 reason.add_theme_color_override("font_color", Color("ffda45") if reason.visible else Color("b8cce8"))
 start_button.disabled = not error.is_empty()
 start_button.show()

func _bake_error(path: String, theme: String, document: Resource = null) -> String:
 var message := "Baked data missing or outdated for %s / %s. Run Bake Prototype.cmd." % [path.get_file(), theme.replace("_", " ")]
 if not OS.has_feature("editor") or ProjectSettings.has_setting("playtest/themes"): message = "Level data is missing. Please use a fresh copy of the game."
 if not ResourceLoader.exists(Bake.theme_path(theme)) or not ResourceLoader.exists(Bake.path_for(path, theme)): return message
 # Export verifies every bake in the immutable package. Loading all their meshes
 # and textures again here delays Play and discards them before the run starts.
 # The runtime loader still validates each requested bake before using it.
 # Editable projects retain the full inspection to catch stale authoring data.
 if not inspect_bakes: return ""
 if not theme_fingerprints.has(theme):
  theme_fingerprints[theme] = Bake.pipeline_hash(theme)
 var fingerprint: String = theme_fingerprints[theme]
 if not theme_validity.has(theme):
  var background: Resource = await _read_bake(Bake.theme_path(theme))
  theme_validity[theme] = background is Bake and background.kind == "theme" and background.matches_pipeline(theme, fingerprint) and background.visual_recipe != null and background.visual_recipe.has_warm_manifest() and background.preload_recipe != null and background.preload_recipe.has_warm_manifest()
 if not theme_validity[theme]: return message
 if document == null: document = Plan.Document.load_document(path).document
 var baked: Resource = await _read_bake(Bake.path_for(path, theme))
 if document == null or not baked is Bake or not baked.matches(document, theme, fingerprint) or not baked.has_validated_collisions(document) or baked.visual_recipe == null or not baked.visual_recipe.has_warm_manifest(): return message
 return ""

func _read_bake(path: String) -> Resource:
 var result: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
 # Adjacent Acts share external meshes and textures. Keep the last bake alive
 # until its successor has loaded, then release the final one after the scan.
 if checking: _previous_bake = result
 if DisplayServer.get_name() != "headless": await validation_draw
 return result
