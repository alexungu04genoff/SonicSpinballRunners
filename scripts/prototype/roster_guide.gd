extends MarginContainer
## Keep the headings outside the selectable grid. The grid owns tile placement,
## including rounding when the available width does not divide evenly.
signal runner_selected(id: String)
const Art = preload("res://scripts/prototype/menu_style.gd")
const Help = preload("res://scripts/prototype/keyword_help.gd")

class Heading extends Button:
 var caption: String
 var title: String
 var effect: String
 var accent: Color
 var stacked := false
 var type_id := ""

 func _init(label: String, heading: String, detail: String, tint: Color) -> void:
  caption = label
  title = heading
  effect = detail
  accent = tint
  theme_type_variation = &"SetupSecondary"
  mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
  accessibility_name = heading
  accessibility_description = detail

 func _draw() -> void:
  var font := get_theme_font("font")
  var tint := Art.INK if is_pressed() else accent
  if not type_id.is_empty():
   var pixels := 18 if size.y >= 52 else 16
   var line := font.get_height(pixels)
   var side := clampf(size.y - line - 1, 0.0, Art.TypeIcon.SIDE)
   var origin := ((size - Vector2(side, side + line)) * 0.5).round()
   draw_texture_rect(Art.TypeIcon.ICONS[type_id], Rect2(origin, Vector2.ONE * side), false, tint)
   var baseline := origin.y + side + font.get_ascent(pixels)
   draw_string(font, Vector2(0, baseline).round(), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, pixels, Art.INK if is_pressed() else Color("e2ecfe"))
   return
  var pixels := 17 if stacked else 18
  var text_line := caption if stacked else caption + "  ⓘ"
  while pixels > 10 and font.get_string_size(text_line, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > size.x - 2:
   pixels -= 1
  var baseline := (size.y + font.get_ascent(pixels) - font.get_descent(pixels)) * 0.5
  if stacked: draw_string(font, Vector2(0, 17), "ⓘ", HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, tint)
  draw_string(font, Vector2(0, roundf(baseline) + (9 if stacked else 0)), text_line, HORIZONTAL_ALIGNMENT_CENTER, size.x, pixels, tint)

var roster := GridContainer.new()
var headings := Control.new()
var teams: Array[Heading] = []
var types: Array[Heading] = []
var panel := PanelContainer.new()
var style := StyleBoxFlat.new()
var title := Label.new()
var detail := Help.Terms.description(19)
var keywords := Help.new()
var active: Heading
var pinned := false
var inline_height := 0.0

func _init(surface: Control, ids: Array, selected: String) -> void:
 roster.name = "RunnerRoster"
 roster.accessibility_name = "Choose a runner"
 add_child(roster)
 headings.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(headings)
 var columns := {}
 var rows := {}
 for id: String in ids:
  var runner: CharacterDefinition = CharacterSpecials.CHARACTERS[id]
  var team := runner.team
  var action := runner.type_action
  if not columns.has(team):
   columns[team] = teams.size()
   var heading := "Team %s · %s" % [team.display_name, team.passive_description()]
   var tint: Color = Art.TEAM_COLORS.get(team.id, Art.GOLD)
   teams.append(_heading("TeamInfo_" + team.id, team.display_name, heading, _bonus_detail(team), tint))
  if not rows.has(action):
   rows[action] = types.size()
   var kind := action.type_id()
   var button := _heading("TypeInfo_" + kind, action.type_name(), action.label(), action.description, Art.TypeIcon.COLORS[kind])
   button.type_id = kind
   button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
   types.append(button)
 roster.columns = teams.size()
 # A playtest can enable just part of a team. Keep those rows and columns
 # aligned even when the profile lists runners in a different order.
 var slots: Array[String] = []
 slots.resize(teams.size() * types.size())
 for id: String in ids:
  var runner: CharacterDefinition = CharacterSpecials.CHARACTERS[id]
  slots[rows[runner.type_action] * roster.columns + columns[runner.team]] = id
 var group := ButtonGroup.new()
 for id: String in slots:
  if id.is_empty():
   var gap := Control.new()
   gap.size_flags_horizontal = SIZE_EXPAND_FILL
   roster.add_child(gap)
   continue
  var runner: CharacterDefinition = CharacterSpecials.CHARACTERS[id]
  var button := Button.new()
  button.name = id
  Art.group_choice(button, group)
  button.add_theme_constant_override("icon_max_width", 62)
  button.icon = Art.face(id)
  button.expand_icon = true
  button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
  button.accessibility_name = runner.selection_label
  button.tooltip_text = runner.display_name + " · " + runner.type_action.label() + "\n" + runner.description
  button.pressed.connect(runner_selected.emit.bind(id))
  roster.add_child(button)
  if id == selected:
   button.button_pressed = true
   button.call_deferred("grab_focus")
 roster.sort_children.connect(_align_headings)
 _build_panel(surface)

func _bonus_detail(team: TeamDefinition) -> String:
 if team.special_charge_bonus_percent > 0.0:
  return "A Ring that usually gives you 5 charge now gives you %s." % String.num(5.0 * (1.0 + team.special_charge_bonus_percent), 2)
 if team.combo_duration_bonus_percent > 0.0:
  var window: float = preload("res://data/scorecraft.tres").combo_window
  return "You get %s seconds between combo hits instead of %s." % [String.num(window * (1.0 + team.combo_duration_bonus_percent), 2), String.num(window, 2)]
 match team.score_category:
  "enemy": return "If an enemy comes back, beat it again for another bonus."
  "gimmick": return "Try a group of linked targets. These gimmicks pay extra for each hit and for finishing the set."
  "physical_ring": return "Pick up physical Rings on the board to score extra points. Virtual Rings don’t count."
  "bumper": return "Even if you hit the same bumper again, you still get the bonus."
 return "Your score bonus turns a 100-point hit into %d points." % (100 + team.score_bonus("bumper", 100))

func _heading(id: String, caption: String, heading: String, effect: String, tint: Color) -> Heading:
 var button := Heading.new(caption, heading, effect, tint)
 button.name = id
 headings.add_child(button)
 button.mouse_entered.connect(func():
  if not pinned: _show_info(button))
 button.mouse_exited.connect(func():
  if active == button and not pinned: _dismiss())
 button.focus_entered.connect(_show_info.bind(button))
 button.focus_exited.connect(func():
  if active == button: _dismiss())
 button.pressed.connect(func():
  if active == button and pinned: _dismiss()
  else:
   _show_info(button)
   pinned = true)
 return button

func fit(view_height: float, width: float, card_height: float) -> void:
 inline_height = card_height
 var available := view_height - inline_height
 var compact := available < 680 or width < 520
 var gap := 5 if compact else 7
 var left := 70 if width < 550 else 84
 var stacked := (width - left + gap) / teams.size() - gap < 92
 add_theme_constant_override("margin_top", 50 if stacked else 37)
 add_theme_constant_override("margin_left", left)
 roster.add_theme_constant_override("h_separation", gap)
 roster.add_theme_constant_override("v_separation", gap)
 var height := clampi(roundi((available - 445) / 5.0), 44 if inline_height > 0 and available >= 550 else 38, 64)
 for tile: Control in roster.get_children():
  tile.custom_minimum_size.y = height
 for button in teams: button.stacked = stacked
 _dismiss()
 roster.queue_sort()

func _align_headings() -> void:
 var top := get_theme_constant("margin_top")
 var left := get_theme_constant("margin_left")
 for i in teams.size():
  var tile := roster.get_child(i) as Control
  teams[i].position = Vector2(tile.position.x, -top)
  teams[i].size = Vector2(tile.size.x, top - 4)
  teams[i].queue_redraw()
 for i in types.size():
  var tile := roster.get_child(i * roster.columns) as Control
  types[i].position = Vector2(-left, tile.position.y)
  types[i].size = Vector2(left - 5, tile.size.y)
  types[i].queue_redraw()

func _build_panel(surface: Control) -> void:
 panel.name = "RunnerInfo"
 panel.z_index = 10
 panel.hide()
 style.bg_color = Color("11233f")
 style.set_border_width_all(2)
 style.set_corner_radius_all(10)
 style.shadow_color = Color("00000055")
 style.shadow_size = 8
 panel.add_theme_stylebox_override("panel", style)
 var copy := VBoxContainer.new()
 copy.alignment = BoxContainer.ALIGNMENT_CENTER
 copy.add_theme_constant_override("separation", 6)
 title.add_theme_font_size_override("font_size", 20)
 title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 copy.add_child(title)
 copy.add_child(detail)
 panel.add_child(copy)
 for control: Control in [panel, copy, title, detail]:
  control.mouse_filter = Control.MOUSE_FILTER_IGNORE
 surface.add_child(panel)
 surface.add_child(keywords)
 panel.minimum_size_changed.connect(panel.reset_size)
 visibility_changed.connect(_dismiss)
 _dismiss()

func _show_info(button: Heading) -> void:
 active = button
 pinned = false
 var grid := _grid_rect()
 var compact := grid.position.y < 182
 var padding := 7 if compact or inline_height > 0 else 15
 # Use the empty part of the header on desktop. A short header needs
 # the whole line, and the shortest windows only have room on the left.
 var width := minf(480, grid.size.x)
 if inline_height > 0:
  # Cover the selected runner's text while keeping the portrait visible.
  width = grid.size.x - inline_height + 20
 elif grid.position.y < 110:
  width = minf(width, grid.position.x - 32)
 elif compact or grid.size.x - width < 270:
  width = grid.size.x
 style.set_content_margin_all(padding)
 style.border_color = button.accent
 # Give both labels a wrapping width before measuring their first line.
 panel.custom_minimum_size = Vector2(width, inline_height)
 title.size.x = width - padding * 2
 detail.size.x = width - padding * 2
 title.text = button.title
 title.add_theme_color_override("font_color", button.accent)
 var terms := Help.Terms.highlight(detail, button.effect, [] if button.type_id.is_empty() else ["Enemy", "Bumper"])
 panel.reset_size()
 panel.show()
 set_process(true)
 set_process_input(true)
 _process(0.0)
 keywords.display(self, terms, panel)

func _grid_rect() -> Rect2:
 var grid := get_global_rect()
 grid.position -= panel.get_parent_control().global_position
 return grid

func _process(_delta: float) -> void:
 var grid := _grid_rect()
 var limit := panel.get_parent_control().size - panel.size - Vector2(12, 12)
 var at := Vector2(grid.end.x - panel.size.x, grid.position.y - panel.size.y - 8)
 if at.y < 8:
  if grid.position.x >= panel.size.x + 24:
   at = Vector2(grid.position.x - panel.size.x - 16, 12)
  else:
   at.y = grid.end.y + 8
 panel.position = at.clamp(Vector2(12, 12), limit).round()

func _input(event: InputEvent) -> void:
 if event.is_action_pressed("ui_cancel"):
  get_viewport().set_input_as_handled()
  _dismiss()
 elif event is InputEventMouseButton and event.pressed and not active.get_global_rect().has_point(event.position):
  if panel.get_global_rect().has_point(event.position) or (keywords.visible and keywords.get_global_rect().has_point(event.position)):
   get_viewport().set_input_as_handled()
  _dismiss()

func _dismiss() -> void:
 active = null
 pinned = false
 if is_instance_valid(panel): panel.hide()
 if is_instance_valid(keywords): keywords.dismiss()
 set_process(false)
 set_process_input(false)
