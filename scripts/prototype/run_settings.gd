extends ColorRect
## Full-window run settings. The roster order used for generation stays independent of the display groups.
signal selection_changed
signal variants_changed
signal reset_requested
const Art = preload("res://scripts/prototype/menu_style.gd")
const Roster = preload("res://scripts/themes/theme_roster.gd")
const ERAS := {
 "Classic": ["green_hill", "casino_night", "stardust_speedway", "ice_cap"],
 "Adventure": ["emerald_coast", "crazy_gadget", "egg_fleet", "cryptic_castle"],
 "Modern": ["crisis_city", "rooftop_run", "aquarium_park", "chaos_island"],
 "Originals": ["meridian_garden", "prism_foundry", "amber_archive", "tapestry_heights"],
}
const MUTED := Color("b8cce8")
const CHECKED = preload("res://assets/ui/runners/selection/checked.svg")
const UNCHECKED = preload("res://assets/ui/runners/selection/unchecked.svg")
var configuration: RefCounted
var theme_checks := {}
var theme_buttons := {}
var act_checks := {}
var variant_buttons := {}
var selected_theme := ""
var random_description := ""
var options := VBoxContainer.new()
var controls := VBoxContainer.new()
var controls_tab: Button
var content := VBoxContainer.new()
var header := HBoxContainer.new()
var tabs := HBoxContainer.new()
var themes := BoxContainer.new()
var acts := BoxContainer.new()
var act_preview := preload("res://scripts/prototype/act_preview.gd").new()
var theme_list := VBoxContainer.new()
var variant_panel := VBoxContainer.new()
var variant_scroll: ScrollContainer
var variants := GridContainer.new()
var act_grid := GridContainer.new()
var theme_title: Label
var game_name: Label
var selection: Label
var summary: Label
var random_button: Button
var all_button: Button
var done: Button
var reset: Button
var active_tab := 0

func select_tab(index: int) -> void:
 var tab := tabs.get_child(index) as Button
 tab.button_pressed = true
 tab.pressed.emit()
 tab.grab_focus()

func configure(config: RefCounted, paths: Array) -> void:
 configuration = config
 color = Art.INK
 z_index = 1
 hide()
 add_child(content)
 content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 content.add_child(header)
 header.add_theme_constant_override("separation", 36)
 var title := _label(header, "RUN SETTINGS", 32, Color.WHITE, true)
 title.size_flags_horizontal = SIZE_EXPAND_FILL
 done = _button(header, "Done", hide)
 done.theme_type_variation = &"PrimaryButton"
 done.custom_minimum_size = Vector2(114, 42)
 tabs.add_theme_constant_override("separation", 10)
 tabs.size_flags_horizontal = SIZE_EXPAND_FILL
 tabs.size_flags_stretch_ratio = 2.0
 content.add_child(tabs)
 var group := ButtonGroup.new()
 var options_page := VBoxContainer.new()
 var controls_page := VBoxContainer.new()
 var pages := [themes, acts, options_page, controls_page]
 for i in pages.size():
  var page: Container = pages[i]
  content.add_child(page)
  page.size_flags_vertical = SIZE_EXPAND_FILL
  page.visible = i == 0
  var tab := _button(tabs, ["Themes", "Acts", "Options", "Controls"][i], func():
   active_tab = i
   for item: Container in pages: item.visible = item == page
   reset.visible = page == themes or page == acts
   if page == acts and act_preview.path.is_empty() and act_grid.get_child_count():
    act_preview.inspect(act_grid.get_child(0).get_meta("act_path")))
  tab.theme_type_variation = &"SetupChoice"
  tab.size_flags_horizontal = SIZE_EXPAND_FILL
  tab.custom_minimum_size.y = 42
  tab.toggle_mode = true
  tab.button_group = group
  tab.button_pressed = i == 0
  if page == controls_page: controls_tab = tab
 scroll_page(options_page, options)
 scroll_page(controls_page, controls)
 _build_themes()
 _build_acts(paths)
 options.add_theme_constant_override("separation", 12)
 _label(options, "AUDIO", 17, Art.GOLD, true)
 var footer := HBoxContainer.new()
 content.add_child(footer)
 reset = _button(footer, "Reset run setup", reset_requested.emit)
 reset.theme_type_variation = &"SetupSecondary"
 reset.custom_minimum_size = Vector2(158, 36)
 summary = _label(footer, "", 16)
 summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
 summary.size_flags_horizontal = SIZE_EXPAND_FILL
 summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 resized.connect(_fit)
 _fit()

func _fit() -> void:
 var side := maxf((size.x - 1120.0) * 0.5, 16.0)
 var gap := clampf((size.y - 440) * 0.03, 8, 24)
 content.offset_left = side
 content.offset_right = -side
 content.offset_top = gap
 content.offset_bottom = -gap
 content.add_theme_constant_override("separation", int(gap))
 var width := size.x - side * 2
 # Keep all four eras visible on a desktop. The tabs get their own line on narrow displays.
 var tab_parent: BoxContainer = header if width >= 1020 else content
 if tabs.get_parent() != tab_parent:
  tabs.reparent(tab_parent)
  tab_parent.move_child(tabs, 1)
 var split := clampf(width * 0.32, 240, 360)
 themes.vertical = width < 565
 theme_list.custom_minimum_size.x = 0 if themes.vertical else split
 theme_list.size_flags_vertical = SIZE_EXPAND_FILL if themes.vertical else SIZE_FILL
 theme_list.size_flags_stretch_ratio = 0.68 if themes.vertical else 1.0
 variant_panel.size_flags_vertical = SIZE_EXPAND_FILL
 variant_panel.add_theme_constant_override("separation", 4 if themes.vertical else 8)
 var gutter := clampi(int(width * 0.038), 16, 44)
 themes.add_theme_constant_override("separation", gutter)
 variants.columns = 2 if width - split - gutter >= 560 else 1
 for button: Button in variant_buttons.values():
  button.custom_minimum_size.y = 44 if themes.vertical else 60
 acts.vertical = width < 760
 act_preview.fit(width, size.y)
 var list_width := width - act_preview.custom_minimum_size.x - 24
 act_grid.columns = clampi(floori(list_width / 190.0), 1, 3)

func _label(parent: Node, title: String, points: int, tint := MUTED, heading := false) -> Label:
 var label := Label.new()
 label.text = title
 if heading: label.theme_type_variation = &"RaceHeading"
 label.add_theme_font_size_override("font_size", points)
 label.add_theme_color_override("font_color", tint)
 parent.add_child(label)
 return label

func _button(parent: Node, title: String, action: Callable) -> Button:
 var button := Button.new()
 button.text = title
 button.pressed.connect(action)
 parent.add_child(button)
 return button

static func scroll_page(parent: Container, body: Container) -> ScrollContainer:
 var scroll := ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical = SIZE_EXPAND_FILL
 scroll.follow_focus = true
 parent.add_child(scroll)
 # Keep the focus outline inside the clip and separate rows from the thumb.
 var padding := MarginContainer.new()
 padding.size_flags_horizontal = SIZE_EXPAND_FILL
 for edge in ["left", "top", "bottom"]:
  padding.add_theme_constant_override("margin_" + edge, 4)
 padding.add_theme_constant_override("margin_right", 14)
 scroll.add_child(padding)
 padding.add_child(body)
 return scroll

func _bulk_actions(parent: Container, title: String, checks: Dictionary) -> void:
 var row := HBoxContainer.new()
 parent.add_child(row)
 row.add_theme_constant_override("separation", 8)
 _label(row, title, 17, Color.WHITE, true).size_flags_horizontal = SIZE_EXPAND_FILL
 for value in [true, false]:
  var button := _button(row, "All" if value else "None", func():
   for check: CheckBox in checks.values(): check.set_pressed_no_signal(value)
   selection_changed.emit())
  button.custom_minimum_size = Vector2(54, 34)
  button.accessibility_name = ("Select all " if value else "Clear all ") + title.to_lower()

func _check() -> CheckBox:
 var check := CheckBox.new()
 check.add_theme_icon_override("checked", CHECKED)
 check.add_theme_icon_override("unchecked", UNCHECKED)
 check.add_theme_constant_override("h_separation", 12)
 check.mouse_default_cursor_shape = CURSOR_POINTING_HAND
 return check

func _build_themes() -> void:
 themes.add_child(theme_list)
 theme_list.add_theme_constant_override("separation", 10)
 _bulk_actions(theme_list, "THEMES", theme_checks)
 var rows := VBoxContainer.new()
 rows.add_theme_constant_override("separation", 3)
 scroll_page(theme_list, rows)
 var group := ButtonGroup.new()
 for id: String in configuration.Profile.theme_ids():
  var check := _check()
  check.button_pressed = id in configuration.selected_theme_ids
  check.toggled.connect(func(active: bool):
   if active: select_theme(id)
   selection_changed.emit())
  theme_checks[id] = check
 for era: String in ERAS:
  var ids: Array = ERAS[era].filter(func(id): return theme_checks.has(id))
  if ids.is_empty(): continue
  var heading := _label(rows, era.to_upper(), 15, Art.GOLD, true)
  heading.custom_minimum_size.y = 29
  heading.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
  for id: String in ids:
   var index := Roster.IDS.find(id)
   var row := HBoxContainer.new()
   row.add_theme_constant_override("separation", 8)
   rows.add_child(row)
   var check: CheckBox = theme_checks[id]
   check.accessibility_name = "Include " + Roster.NAMES[index]
   check.tooltip_text = check.accessibility_name
   row.add_child(check)
   var button := _button(row, Roster.NAMES[index], select_theme.bind(id))
   button.toggle_mode = true
   button.button_group = group
   button.theme_type_variation = &"SetupChoice"
   button.add_theme_font_size_override("font_size", 16)
   button.custom_minimum_size.y = 32
   button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
   button.size_flags_horizontal = SIZE_EXPAND_FILL
   button.tooltip_text = Roster.GAMES[index] + " · Choose variants"
   theme_buttons[id] = button
 themes.add_child(variant_panel)
 variant_panel.size_flags_horizontal = SIZE_EXPAND_FILL
 variant_panel.add_theme_constant_override("separation", 8)
 theme_title = _label(variant_panel, "", 23, Color.WHITE, true)
 theme_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 game_name = _label(variant_panel, "", 16)
 game_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 var actions := HBoxContainer.new()
 actions.add_theme_constant_override("separation", 8)
 variant_panel.add_child(actions)
 random_button = _button(actions, "Random", _set_pool.bind([]))
 all_button = _button(actions, "All variants", func(): _set_pool(variant_buttons.keys()))
 for button in [random_button, all_button]:
  button.toggle_mode = true
  button.theme_type_variation = &"SetupChoice"
  button.custom_minimum_size = Vector2(118, 40)
  button.add_theme_font_size_override("font_size", 16)
 selection = _label(variant_panel, "", 16)
 selection.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 variants.add_theme_constant_override("h_separation", 12)
 variants.add_theme_constant_override("v_separation", 12)
 variant_scroll = scroll_page(variant_panel, variants)

func _build_acts(paths: Array) -> void:
 acts.add_theme_constant_override("separation", 24)
 var list := VBoxContainer.new()
 list.size_flags_horizontal = SIZE_EXPAND_FILL
 list.size_flags_vertical = SIZE_EXPAND_FILL
 list.add_theme_constant_override("separation", 12)
 acts.add_child(list)
 acts.add_child(act_preview)
 _bulk_actions(list, "ACTS", act_checks)
 _label(list, "Choose at least three Acts for the rotation.", 16).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 scroll_page(list, act_grid)
 act_grid.add_theme_constant_override("h_separation", 10)
 act_grid.add_theme_constant_override("v_separation", 10)
 # Keep selection and seed order stable while displaying Board 2 before Board 10.
 var ordered := paths.duplicate()
 ordered.sort_custom(func(a: String, b: String): return a.get_file().naturalnocasecmp_to(b.get_file()) < 0)
 for path: String in paths: act_checks[path] = _check()
 for path: String in ordered:
  var check: CheckBox = act_checks[path]
  check.set_meta("act_path", path)
  check.theme_type_variation = &"ActChoice"
  check.text = path.get_file().get_basename()
  if not configuration.Profile.player_run(): check.tooltip_text = path
  check.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
  check.button_pressed = path in configuration.selected_act_paths
  check.size_flags_horizontal = SIZE_EXPAND_FILL
  check.custom_minimum_size.y = 46
  act_grid.add_child(check)
  check.focus_entered.connect(act_preview.inspect.bind(path))
  check.mouse_entered.connect(act_preview.inspect.bind(path))
  check.toggled.connect(func(_value: bool): selection_changed.emit())

func refresh() -> void:
 var enabled: Array = configuration.selected_theme_ids
 for id: String in theme_buttons: theme_buttons[id].disabled = id not in enabled
 var count: int = configuration.selected_act_paths.size()
 summary.text = "%d %s  ·  %d Acts" % [enabled.size(), "theme" if enabled.size() == 1 else "themes", count]
 if enabled.is_empty(): summary.text = "Select at least one theme."
 elif count < 3: summary.text = "Select at least three Acts."
 summary.add_theme_color_override("font_color", Art.GOLD if enabled.is_empty() or count < 3 else MUTED)
 if selected_theme not in enabled:
  select_theme("" if enabled.is_empty() else enabled[0])
 else:
  _refresh_pool()

# Use the table palette when the recipe inherits its lighting.
func _palette(values: Dictionary) -> Texture2D:
 var colors := PackedColorArray()
 for keys: Array in [["sky/sky_top_color", "palette/ground_color", "env/background_color", "palette/hardware_base"],
   ["sky/sky_horizon_color", "env/fog_light_color", "env/ambient_light_color", "palette/hardware_face"],
   ["sun/light_color", "palette/hardware_paddle"]]:
  for key: String in keys:
   if values.get(key) is Color:
    colors.append(values[key])
    break
 if colors.is_empty(): return null
 var gradient := Gradient.new()
 gradient.colors = PackedColorArray([Color.TRANSPARENT, Color.TRANSPARENT])
 for i in colors.size():
  var start := 0.18 + 0.8 * i / colors.size()
  var end := 0.12 + 0.8 * (i + 1) / colors.size()
  gradient.add_point(start - 0.015, Color(colors[i], 0))
  gradient.add_point(start, colors[i])
  gradient.add_point(end, colors[i])
  gradient.add_point(end + 0.015, Color(colors[i], 0))
 var icon := GradientTexture2D.new()
 icon.width = 64
 icon.height = 28
 icon.fill_to = Vector2(1.0, 0.16)
 icon.gradient = gradient
 return icon

func select_theme(id: String) -> void:
 if id == selected_theme and not id.is_empty(): return
 selected_theme = id
 for node in variants.get_children():
  variants.remove_child(node)
  node.queue_free()
 variant_buttons.clear()
 if id.is_empty():
  theme_title.text = "SELECT A THEME"
  game_name.text = "Enable a theme to choose variants."
  selection.text = ""
  random_button.hide()
  all_button.hide()
  return
 random_button.show()
 all_button.show()
 theme_buttons[id].button_pressed = true
 var index := Roster.IDS.find(id)
 theme_title.text = Roster.NAMES[index].to_upper()
 game_name.text = Roster.GAMES[index]
 var records: Array = configuration.Variants.new().authored_records(id)
 var weighted := records.filter(func(record: Dictionary): return record.enabled and record.weight > 0)
 random_description = "Random uses the saved weights. Select variants to choose your own rotation."
 if weighted.size() <= 1:
  var only: Dictionary = records[0] if weighted.is_empty() else weighted[0]
  random_description = "Random uses only %s. Choose All variants for equal odds." % Art.atmosphere_label(only.name)
 for record: Dictionary in records:
  var title := Art.atmosphere_label(record.name)
  var button := _button(variants, title, _toggle_variant.bind(record.id))
  button.toggle_mode = true
  button.theme_type_variation = &"VariantChoice"
  button.icon = _palette(record.values)
  button.alignment = HORIZONTAL_ALIGNMENT_LEFT
  button.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
  button.custom_minimum_size.y = 44 if themes.vertical else 60
  button.size_flags_horizontal = SIZE_EXPAND_FILL
  button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
  button.tooltip_text = title
  variant_buttons[record.id] = button
 variant_scroll.scroll_vertical = 0
 _refresh_pool()

func _toggle_variant(id: String) -> void:
 var ids: Array = configuration.selected_variants(selected_theme)
 if id in ids: ids.erase(id)
 else: ids.append(id)
 _set_pool(ids)

func _set_pool(ids: Array) -> void:
 configuration.set_variants(selected_theme, ids)
 _refresh_pool()
 variants_changed.emit()

func _refresh_pool() -> void:
 var ids: Array = configuration.selected_variants(selected_theme)
 for id: String in variant_buttons: variant_buttons[id].set_pressed_no_signal(id in ids)
 random_button.set_pressed_no_signal(ids.is_empty())
 all_button.set_pressed_no_signal(ids.size() == variant_buttons.size())
 if ids.is_empty(): selection.text = random_description
 elif ids.size() == 1: selection.text = "1 variant selected  ·  Used every time this theme appears."
 else: selection.text = "%d variants selected  ·  Each has an equal chance per Zone." % ids.size()

func _unhandled_input(event: InputEvent) -> void:
 if not is_visible_in_tree(): return
 if event.is_action_pressed("ui_cancel"):
  get_viewport().set_input_as_handled()
  hide()
 elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
  var step := 1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1
  select_tab(posmod(active_tab + step, tabs.get_child_count()))
  get_viewport().set_input_as_handled()
