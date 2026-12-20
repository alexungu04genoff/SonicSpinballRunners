extends PanelContainer
## One manual decision and one notebook per Zone, appearance and pass.
signal jump(zone_id: String, variant_id: String)
signal changed
const Book = preload("review_book.gd")
const Registry = Book.Catalog.Registry
const Art = preload("res://scripts/prototype/menu_style.gd")
const COLORS := [Color("c2d6ef"), Color("ffac73"), Color("6cf0bb")]
const MARKS := ["–", "!", "✓"]
var book := Book.new()
var zone: String = Registry.IDS[0]
var variant := "default"
var stage := 0
var selection := ""
var overview := PanelContainer.new()
var notes := TextEdit.new()
var state := OptionButton.new()
var saved: Label
var title: Label
var progress: Label
var hint: Label
var notes_toggle: Button
var insert: Button
var confirmation := VBoxContainer.new()
var confirm_text: Label
var note_box := VBoxContainer.new()
var choices := VBoxContainer.new()
var passes: Array[Button] = []
var tabs: Array[Button] = []
var matrix := GridContainer.new()
var totals: Array[Label] = []
var _loading := false

func _label(container: Control, text: String, tint := Color.WHITE, size := 16) -> Label:
 var label := Label.new()
 label.text = text
 label.modulate = tint
 label.add_theme_font_size_override("font_size", size)
 container.add_child(label)
 return label

func _button(container: Control, caption: String, callback: Callable) -> Button:
 var button := Button.new()
 button.text = caption
 button.add_theme_font_size_override("font_size", 15)
 button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
 button.pressed.connect(callback)
 container.add_child(button)
 return button

func _row(container: Control) -> HBoxContainer:
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 6)
 container.add_child(row)
 return row

func _box(panel: PanelContainer) -> VBoxContainer:
 var style := StyleBoxFlat.new()
 style.bg_color = Color("122440")
 style.set_content_margin_all(14)
 style.set_corner_radius_all(10)
 panel.add_theme_stylebox_override("panel", style)
 var box := VBoxContainer.new()
 box.add_theme_constant_override("separation", 7)
 panel.add_child(box)
 return box

func _pass_tabs(row: Control, list: Array[Button]) -> void:
 for i in Book.PASSES.size():
  var button := _button(row, "%d · %s" % [i + 1, Book.PASSES[i]], set_pass.bind(i))
  button.toggle_mode = true
  button.theme_type_variation = &"SetupChoice"
  button.size_flags_horizontal = SIZE_EXPAND_FILL
  list.append(button)

func _ready() -> void:
 custom_minimum_size.x = 328
 var box := _box(self)
 var top := _row(box)
 title = _label(top, "", Art.GOLD, 19)
 title.size_flags_horizontal = SIZE_EXPAND_FILL
 title.clip_text = true
 _button(top, "All Zones", show_overview)
 _pass_tabs(_row(box), passes)
 hint = _label(box, "", Color("a6c5e1"), 14)
 hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 progress = _label(box, "", Art.CYAN, 15)
 choices.add_theme_constant_override("separation", 3)
 box.add_child(choices)
 _label(box, "Appearance status", Color("adc9e8"), 15)
 state.fit_to_longest_item = false
 state.add_theme_font_size_override("font_size", 16)
 for label: String in Book.STATUSES: state.add_item(label)
 state.item_selected.connect(_choose_status)
 box.add_child(state)
 box.add_child(confirmation)
 confirmation.hide()
 confirm_text = _label(confirmation, "", Art.GOLD, 16)
 confirm_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 var reminder := _label(confirmation, "Check scenery, decor, terrain, mechanics and effects across the whole appearance.", Color.WHITE, 15)
 reminder.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 var buttons := _row(confirmation)
 _button(buttons, "Cancel", _cancel)
 _button(buttons, "Approve appearance", _approve).size_flags_horizontal = SIZE_EXPAND_FILL
 note_box.size_flags_vertical = SIZE_EXPAND_FILL
 box.add_child(note_box)
 var heading := _row(note_box)
 notes_toggle = _button(heading, "▾  Notes", _toggle_notes)
 notes_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
 notes_toggle.add_theme_color_override("font_color", Art.GOLD)
 notes_toggle.size_flags_horizontal = SIZE_EXPAND_FILL
 insert = _button(heading, "+ Selection", _insert)
 insert.tooltip_text = "Insert the current model and action into these notes."
 notes.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
 notes.size_flags_vertical = SIZE_EXPAND_FILL
 notes.custom_minimum_size.y = 82
 notes.add_theme_font_size_override("font_size", 16)
 notes.text_changed.connect(_edit)
 note_box.add_child(notes)
 saved = _label(box, "", Color("abc6df"), 14)
 saved.tooltip_text = ProjectSettings.globalize_path(book.path)
 _saved()
 _build_overview()
 if book.last.get("collapsed", false): _toggle_notes()
 set_pass(0)

func _build_overview() -> void:
 overview.hide()
 var box := _box(overview)
 var header := _row(box)
 _label(header, "VISUAL REVIEW", Art.GOLD, 23).size_flags_horizontal = SIZE_EXPAND_FILL
 _pass_tabs(header, tabs)
 _button(header, "Back  ·  Esc", overview.hide)
 var legend := _row(box)
 for i in Book.STATUSES.size():
  var label := _label(legend, "", COLORS[i], 17)
  label.size_flags_horizontal = SIZE_EXPAND_FILL
  totals.append(label)
 _label(box, "Choose an appearance to inspect it. Hover for notes. Only a manual status change counts as reviewed.", Color("adc9e8"), 15)
 var scroll := ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.size_flags_vertical = SIZE_EXPAND_FILL
 box.add_child(scroll)
 matrix.size_flags_horizontal = SIZE_EXPAND_FILL
 matrix.add_theme_constant_override("h_separation", 6)
 matrix.add_theme_constant_override("v_separation", 5)
 scroll.add_child(matrix)

func _toggle_notes() -> void:
 notes.visible = not notes.visible
 insert.visible = notes.visible
 notes_toggle.text = "▾  Notes" if notes.visible else "▸  Notes"
 changed.emit()

func _choose_status(index: int) -> void:
 var old := Book.STATUSES.find(book.record(zone, variant, stage).status)
 if index == 2 and old != index:
  state.select(old)
  var appearance: String = book.combinations[zone][variant].name.trim_suffix(" · Authored")
  confirm_text.text = "Approve %s / %s for pass %d?" % [title.text, appearance, stage + 1]
  note_box.hide()
  confirmation.show()
 else:
  _cancel()
  _edit()

func _cancel() -> void:
 confirmation.hide()
 note_box.show()

func _approve() -> void:
 if not confirmation.visible: return
 _cancel()
 state.select(2)
 _edit()

func _insert() -> void:
 notes.grab_focus()
 notes.set_caret_line(notes.get_line_count() - 1)
 notes.set_caret_column(notes.get_line(notes.get_caret_line()).length())
 if not notes.text.is_empty() and not notes.text.ends_with("\n"): notes.insert_text_at_caret("\n")
 notes.insert_text_at_caret(selection + " — ")

func _edit() -> void:
 if _loading: return
 var data := book.record(zone, variant, stage)
 if notes.text == data.notes and Book.STATUSES[state.selected] == data.status: return
 book.update(zone, variant, stage, state.selected, notes.text)
 saved.text = "Saving…"
 _update_rows()
 changed.emit()

func _saved() -> void:
 saved.text = "Saved locally" if book.error.is_empty() else book.error
 saved.modulate = Color("abc6df") if book.error.is_empty() else COLORS[1]

func set_pass(index: int) -> void:
 stage = index
 for i in passes.size():
  passes[i].set_pressed_no_signal(i == index)
  tabs[i].set_pressed_no_signal(i == index)
 hint.text = "Check clipping, scale, readability and lighting." if stage == 0 else "Refine color, materials, placement and detail."
 _read()
 if overview.visible: show_overview()
 changed.emit()

func select(zone_id: String, variant_id: String) -> void:
 if zone == zone_id and variant == variant_id: return
 zone = zone_id
 variant = variant_id
 _read()

func _read() -> void:
 _cancel()
 _loading = true
 var data := book.record(zone, variant, stage)
 notes.text = data.notes
 notes.clear_undo_history()
 notes.placeholder_text = "Describe any issues here…" if stage == 0 else "Optional refinements…"
 state.select(Book.STATUSES.find(data.status))
 title.text = Registry.NAMES[Registry.IDS.find(zone)]
 _loading = false
 _update_rows()

func _update_rows() -> void:
 var counts := book.counts(stage, zone)
 progress.text = "%d / %d appearances reviewed   ·   %d flagged" % [counts[1] + counts[2], book.combinations[zone].size(), counts[1]]
 state.add_theme_color_override("font_color", COLORS[state.selected])
 if choices.get_child_count() != book.combinations[zone].size():
  for child in choices.get_children(): child.free()
  for i in book.combinations[zone].size():
   var button := _button(choices, "", _select_index.bind(i))
   button.alignment = HORIZONTAL_ALIGNMENT_LEFT
   button.clip_text = true
   button.toggle_mode = true
 for i in choices.get_child_count():
  var id: String = book.combinations[zone].keys()[i]
  _appearance(choices.get_child(i), zone, id)

func _select_index(index: int) -> void:
 var id: String = book.combinations[zone].keys()[index]
 _jump(zone, id)

func _jump(zone_id: String, variant_id: String) -> void:
 overview.hide()
 jump.emit(zone_id, variant_id)
 _update_rows()

func _appearance(button: Button, zone_id: String, variant_id: String) -> void:
 var data := book.record(zone_id, variant_id, stage)
 var index := Book.STATUSES.find(data.status)
 var caption: String = book.combinations[zone_id][variant_id].name.trim_suffix(" · Authored")
 button.text = "%s   %s" % [MARKS[index], caption]
 button.tooltip_text = caption + "   /   " + data.status + ("\n" + data.notes if not data.notes.is_empty() else "")
 button.set_pressed_no_signal(zone_id == zone and variant_id == variant)
 for key in ["font_color", "font_pressed_color", "font_hover_pressed_color"]:
  button.add_theme_color_override(key, COLORS[index])

func show_overview() -> void:
 _cancel()
 for child in matrix.get_children(): child.free()
 var counts := book.counts(stage)
 for i in totals.size(): totals[i].text = "%s   %s    %d" % [MARKS[i], Book.STATUSES[i], counts[i]]
 var columns := 0
 for id: String in book.combinations: columns = maxi(columns, book.combinations[id].size())
 matrix.columns = columns + 1
 for id: String in book.combinations:
  var color := Art.GOLD if zone == id else Color.WHITE
  _label(matrix, Registry.NAMES[Registry.IDS.find(id)], color, 15).custom_minimum_size.x = 165
  for key: String in book.combinations[id]:
   var button := _button(matrix, "", _jump.bind(id, key))
   button.size_flags_horizontal = SIZE_EXPAND_FILL
   button.toggle_mode = true
   button.clip_text = true
   button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
   button.alignment = HORIZONTAL_ALIGNMENT_LEFT
   _appearance(button, id, key)
  for i in columns - book.combinations[id].size(): matrix.add_child(Control.new())
 overview.show()
