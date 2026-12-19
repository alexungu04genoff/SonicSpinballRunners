extends PanelContainer
## Context help is a sibling of the scroll view. It must not move or select a card.
const Terms = preload("res://scripts/prototype/mechanic_terms.gd")
const Cards = preload("res://scripts/prototype/buddy_cards.gd")
const GAP := 10.0
const PAD := 14
var copy := Terms.description(16)
var source: Control
var avoid: Control
var topics: Array[String] = []

func _init() -> void:
 name = "KeywordHelp"
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 z_index = 12
 var box := Cards.box(Color("10223e"), Color("4987ab"), 1, 12)
 box.set_content_margin_all(PAD)
 box.shadow_size = 8
 box.shadow_color = Color("00000055")
 add_theme_stylebox_override("panel", box)
 add_child(copy)
 hide()
 set_process(false)

func watch(control: Control, terms: Array[String], effect := "") -> void:
 if terms.is_empty(): return
 # Suppress the native tooltip only while the richer explanation is under the pointer.
 var original := control.tooltip_text
 control.mouse_entered.connect(func():
  control.tooltip_text = ""
  display(control, terms, null, effect))
 control.mouse_exited.connect(func():
  control.tooltip_text = original
  dismiss(control))
 control.visibility_changed.connect(func():
  if not control.is_visible_in_tree(): dismiss(control))
 # Let ScrollContainer bring the focused control into view before placing help.
 control.focus_entered.connect(_show_focused.bind(control, terms, effect), CONNECT_DEFERRED)
 control.focus_exited.connect(dismiss.bind(control))

func _show_focused(control: Control, terms: Array[String], effect: String) -> void:
 if is_instance_valid(control) and control.has_focus(): display(control, terms, null, effect)

func display(control: Control, terms: Array[String], reserved: Control = null, effect := "") -> void:
 if terms.is_empty() or not is_instance_valid(control) or not control.is_visible_in_tree(): return
 source = control
 avoid = reserved
 topics = Terms.related(terms)
 var width := get_parent_control().size.x
 var pixels := 14 if width < 600 or get_parent_control().size.y < 650 else 16
 var span := minf(width - 24, 510 if topics.size() > 1 else 405)
 custom_minimum_size.x = span
 copy.size.x = span - PAD * 2
 copy.add_theme_font_size_override("normal_font_size", pixels)
 copy.add_theme_font_size_override("bold_font_size", pixels)
 copy.clear()
 if not effect.is_empty():
  Terms.highlight(copy, effect)
  copy.newline()
 for term in topics:
  if term != topics.front(): copy.newline()
  copy.push_bold()
  copy.push_color(Color("ffda45"))
  copy.add_text(term)
  copy.pop()
  copy.pop()
  Terms.highlight(copy, "   " + Terms.definition(term), [term], true)
 copy.accessibility_name = copy.get_parsed_text()
 reset_size()
 show()
 set_process(true)
 _process(0.0)

func dismiss(control: Control = null) -> void:
 if control and source != control: return
 hide()
 source = null
 avoid = null
 set_process(false)

func _process(_delta: float) -> void:
 if not is_instance_valid(source) or not source.is_visible_in_tree():
  dismiss()
  return
 var surface := get_parent_control()
 var area := source.get_global_rect()
 if not surface.get_global_rect().intersects(area):
  dismiss()
  return
 area.position -= surface.global_position
 var limit := surface.size - size - Vector2.ONE * GAP
 var at := Vector2(area.get_center().x - size.x * 0.5, area.position.y - size.y - GAP)
 if is_instance_valid(avoid):
  # Keep both the runner grid and its original description visible.
  at.x = area.end.x - size.x
  if avoid.position.x >= size.x + GAP * 2 and area.position.y > maxf(size.y, avoid.size.y) + GAP * 2:
   at.x = avoid.position.x - size.x - GAP
  elif avoid.get_global_rect().get_center().y < source.get_global_rect().get_center().y:
   at.y = area.end.y + GAP
 elif at.y < GAP and area.end.y + GAP <= limit.y:
  at.y = area.end.y + GAP
 elif at.y < GAP and area.position.x >= size.x + GAP * 2:
  at = Vector2(area.position.x - size.x - GAP, area.position.y)
 elif at.y < GAP and area.end.x + GAP <= limit.x:
  at = Vector2(area.end.x + GAP, area.position.y)
 position = at.clamp(Vector2.ONE * GAP, limit.max(Vector2.ONE * GAP)).round()
