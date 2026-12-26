extends VBoxContainer
## Run setup lives inside the session's existing scroll panel.
signal changed
const Art = preload("res://scripts/prototype/menu_style.gd")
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
var theme_hint := Button.new()
var footer: HBoxContainer
var customize: Button
var settings_opener: Button
var bake_errors := {}
var theme_fingerprints := {}
var theme_validity := {}
var generation := 0
var checking := false
# Session retains only the last successful selection, never an Act or a mesh.
var validated_pool := {}
var inspect_bakes := OS.has_feature("editor") and "--inspect-bakes" in OS.get_cmdline_user_args()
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
   Art.group_choice(button, group)
   button.custom_minimum_size = Vector2(28 if number > 0 else 96, 46)
   add_child(button)
   button.toggled.connect(func(active: bool):
    if active: value_changed.emit(number))
  value = count

func _fit_spacing() -> void:
 add_theme_constant_override("separation", 5 if get_viewport_rect().size.y < 660 else 12)

func configure(value: RefCounted, available: Array, start: Button) -> void:
 configuration = value
 paths = available
 start_button = start
 get_viewport().size_changed.connect(_fit_spacing)
 _fit_spacing()
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 12)
 add_child(row)
 var title := Label.new()
 title.text = "ZONES"
 title.theme_type_variation = &"RaceHeading"
 title.add_theme_font_size_override("font_size", 20)
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 row.add_child(title)
 theme_hint.flat = true
 theme_hint.add_theme_color_override("font_color", Color("ffda45"))
 theme_hint.add_theme_font_size_override("font_size", 15)
 theme_hint.pressed.connect(open_settings.bind(theme_hint, 0))
 row.add_child(theme_hint)
 zones = ZonePicker.new(0 if configuration.endless else configuration.zone_count)
 add_child(zones)
 run_length = Label.new()
 run_length.custom_minimum_size.x = 67
 run_length.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
 run_length.add_theme_color_override("font_color", Color("b8cce8"))
 run_length.add_theme_font_size_override("font_size", 19)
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
 reason = Label.new()
 add_child(reason)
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
 recheck_button.pressed.connect(_recheck)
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

func _recheck() -> void:
 validated_pool.clear()
 bake_errors.clear()
 theme_fingerprints.clear()
 theme_validity.clear()
 _changed()

func _reset() -> void:
 var settings := ConfigFile.new()
 if FileAccess.file_exists(Plan.Configuration.EXPORT_DEFAULTS_PATH):
  settings.load(Plan.Configuration.EXPORT_DEFAULTS_PATH)
 configuration.endless = Plan.Configuration.Profile.player_run()
 configuration.read_preferences(settings, paths)
 for id: String in theme_checks:
  theme_checks[id].set_pressed_no_signal(id in configuration.selected_theme_ids)
 for path: String in act_checks: act_checks[path].set_pressed_no_signal(path in configuration.selected_act_paths)
 # Changing the Zone count also saves the selections and starts validation.
 var count: int = 0 if configuration.endless else configuration.zone_count
 if zones.value == count: _changed()
 else: zones.value = count

func _changed() -> void:
 run_length.text = "∞ Acts" if configuration.endless else "%d Acts" % (configuration.zone_count * Plan.ACTS_PER_ZONE)
 configuration.selected_theme_ids = []
 configuration.selected_act_paths = []
 for id: String in Registry.IDS:
  if theme_checks.has(id) and theme_checks[id].button_pressed: configuration.selected_theme_ids.append(id)
 var remaining: int = theme_checks.size() - configuration.selected_theme_ids.size()
 theme_hint.visible = remaining > 0
 if not theme_hint.visible and settings_opener == theme_hint: settings_opener = customize
 theme_hint.text = "⚠  Add %d more %s" % [remaining, "theme" if remaining == 1 else "themes"]
 theme_hint.tooltip_text = "Open Settings to choose more Zone themes and their atmospheres."
 for path: String in paths:
  if act_checks.has(path) and act_checks[path].button_pressed: configuration.selected_act_paths.append(path)
 advanced.refresh()
 changed.emit()
 generation += 1
 var error: String = configuration.validation_error()
 recheck_button.hide()
 var same_pool: bool = validated_pool.get("acts") == configuration.selected_act_paths \
  and validated_pool.get("themes") == configuration.selected_theme_ids
 if same_pool and not checking and not inspect_bakes and error.is_empty():
  _finish_validation("")
  return
 if not inspect_bakes:
  _validate(generation, error)
  return
 start_button.disabled = true
 # Reserve Play's slot so validation never moves the controls under the cursor.
 start_button.hide()
 reason.custom_minimum_size.y = start_button.custom_minimum_size.y
 validation_progress.visible = error.is_empty()
 validation_progress.value = 0
 reason.show()
 reason.add_theme_color_override("font_color", Color("b8cce8") if error.is_empty() else Color("ffda45"))
 reason.text = error if not error.is_empty() else "Checking selected Acts…"
 if not checking: _validate(generation, error)

func _validate(ticket: int, error: String) -> void:
 start_button.disabled = true
 checking = true
 var documents: Array = []
 if error.is_empty():
  for path: String in configuration.selected_act_paths:
   var loaded: Dictionary = Plan.Document.load_document(path)
   if loaded.document == null:
    error = loaded.error
    break
   documents.append(loaded.document)
  if error.is_empty(): error = Plan.pool_error(documents)
 # Normal setup checks availability. The streaming library validates each
 # requested bake before use, including its source, scenery and collisions.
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
     if inspect_bakes:
      validation_progress.value = checked - 1
      reason.text = "Checking Act data · %d / %d" % [checked, total]
      await get_tree().process_frame
      if is_queued_for_deletion(): return
      if ticket != generation:
       _validate(generation, configuration.validation_error())
       return
     # Check every theme against the same freshly loaded pool for this ticket.
     bake_errors[key] = await _bake_error(path, theme, documents[index])
     if is_queued_for_deletion(): return
     if ticket != generation:
      _validate(generation, configuration.validation_error())
      return
    if not bake_errors[key].is_empty():
     error = bake_errors[key]
     recheck_button.visible = OS.has_feature("editor")
     break
   if not error.is_empty(): break
 if error.is_empty():
  validated_pool.acts = configuration.selected_act_paths.duplicate()
  validated_pool.themes = configuration.selected_theme_ids.duplicate()
 _finish_validation(error)

func _finish_validation(error: String) -> void:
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
 # Reserve the exhaustive graphics scan for diagnostics. A normal menu
 # would discard every mesh and texture before starting the run.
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
 if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
 return result
