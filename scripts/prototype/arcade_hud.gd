extends Control
## Display-only counters share a translucent backdrop and leave the table clear.
const Art = preload("res://scripts/prototype/menu_style.gd")
const PLATE_COLOR := Color("0d2868c4")
const ACTION_WIDTH := 266.0
const ACTION_ORIGIN := Vector2(15, -75)
const ACTION_TRACK := Rect2(13, 39, ACTION_WIDTH - 33, 9)
var rings: Label
var lives: Label
var progress: Label
var message: Label
var score: Label
var act_name: Label
var variant: Label
var location_width := 0.0
var portrait: TextureRect
var portrait_letter: Label
var charge := 0.0
var charged := false
var target_progress := 0.0
var action_icon := Art.TypeIcon.new()
var action_name: Label
var action_status: Label
var plate_width := 250.0
var displayed_character := ""

func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 rings = _label(Vector2(62, 16), 27)
 portrait = Art.icon(Art.face("sonic"), Vector2(41, 41))
 portrait.position = Vector2(154, 16)
 add_child(portrait)
 portrait_letter = _label(Vector2(163, 21), 20)
 lives = _label(Vector2(198, 20), 23)
 var caption := _label(Vector2(25, 52), 17)
 caption.theme_type_variation = &"RaceHeading"
 caption.text = "SCORE"
 caption.add_theme_color_override("font_color", Art.GOLD)
 score = _label(Vector2(104, 47), 22)
 progress = _label(Vector2(25, 82), 14)
 progress.theme_type_variation = &"RaceHeading"
 progress.add_theme_color_override("font_color", Color("ddf4ff"))
 message = _label(Vector2(18, 111), 16)
 message.add_theme_constant_override("outline_size", 4)
 message.add_theme_color_override("font_color", Color("ffe564"))
 add_child(action_icon)
 action_icon.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
 action_icon.offset_left = ACTION_ORIGIN.x + ACTION_TRACK.position.x
 action_icon.offset_top = ACTION_ORIGIN.y + roundf((ACTION_TRACK.position.y - Art.TypeIcon.SIDE) * 0.5)
 action_name = _label(Vector2.ZERO, 18)
 action_status = _label(Vector2.ZERO, 15)
 action_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
 for line: Label in [action_name, action_status]:
  line.theme_type_variation = &"RaceHeading"
  line.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
 action_name.offset_left = action_icon.offset_left + Art.TypeIcon.SIDE + 4
 action_name.offset_top = -68
 action_status.offset_right = ACTION_ORIGIN.x + ACTION_TRACK.end.x
 action_status.offset_left = action_status.offset_right - 67
 action_status.offset_top = -66
 act_name = _label(Vector2.ZERO, 21)
 variant = _label(Vector2.ZERO, 15)
 variant.theme_type_variation = &"RaceHeading"
 variant.add_theme_color_override("font_color", Art.GOLD)
 for line: Label in [act_name, variant]:
  line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
  line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 resized.connect(_layout_location)

func show_location(title: String, theme_name: String, atmosphere: String) -> void:
 act_name.text = title
 variant.text = "%s  ·  %s" % [theme_name, Art.atmosphere_label(atmosphere)]
 _layout_location()

func _layout_location() -> void:
 var width := 0.0
 for line: Label in [act_name, variant]:
  var font := line.get_theme_font("font")
  width = maxf(width, font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, line.get_theme_font_size("font_size")).x)
 # Keep long custom titles clear of the special meter.
 location_width = minf(ceilf(width) + 6.0, maxf(0.0, size.x - ACTION_WIDTH - 76.0))
 for line: Label in [act_name, variant]:
  line.size.x = location_width
  line.position = Vector2(size.x - 27.0 - location_width, size.y - (70.0 if line == act_name else 43.0))
 queue_redraw()

func _label(at: Vector2, font_size: int) -> Label:
 var label := Label.new()
 label.position = at
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 label.theme_type_variation = &"RaceTitle"
 label.add_theme_font_size_override("font_size", font_size)
 add_child(label)
 return label

func update_values(character: String, balls: String, amount: float, target_fraction: float) -> void:
 var definition: CharacterDefinition = CharacterSpecials.CHARACTERS[character]
 if character != displayed_character:
  displayed_character = character
  portrait.texture = Art.face(character)
  portrait_letter.text = "" if portrait.texture else definition.display_name.left(1)
  portrait_letter.add_theme_color_override("font_color", definition.color)
  action_name.text = definition.type_action.action_name
 portrait.position.x = maxf(154, rings.position.x + rings.get_minimum_size().x + 12)
 portrait_letter.position.x = portrait.position.x + 9
 lives.position.x = portrait.position.x + 44
 lives.text = "× " + balls
 var content_right := maxf(lives.position.x + lives.get_minimum_size().x, progress.position.x + progress.get_minimum_size().x)
 content_right = maxf(content_right, score.position.x + score.get_minimum_size().x)
 # Leave space for four-digit Act scores so pickups don't move the end of the bar.
 var width := maxf(286, content_right + 20)
 var value := clampf(amount / definition.meter_capacity, 0.0, 1.0)
 var meets_cost := amount >= definition.meter_cost
 action_icon.show_type(definition.character_type, meets_cost)
 var charge_changed := charged != meets_cost or not is_equal_approx(charge, value)
 if action_status.text.is_empty() or charge_changed:
  action_status.text = "READY" if meets_cost else "%d%%" % clampi(floori(amount * 100.0 / definition.meter_capacity), 0, 100)
  action_status.add_theme_color_override("font_color", Art.GOLD if meets_cost else Art.CYAN)
 if (target_progress >= 1.0) != (target_fraction >= 1.0):
  progress.add_theme_color_override("font_color", Color("081e52") if target_fraction >= 1.0 else Color("ddf4ff"))
 if charge_changed or not is_equal_approx(width, plate_width) or not is_equal_approx(target_progress, target_fraction):
  charge = value
  charged = meets_cost
  plate_width = width
  target_progress = target_fraction
  queue_redraw()

func _draw() -> void:
 # Short angled plates leave the middle of the table free for play.
 draw_colored_polygon(PackedVector2Array([Vector2(15, 15), Vector2(plate_width, 15), Vector2(plate_width - 8, 78), Vector2(15, 78)]), PLATE_COLOR)
 draw_arc(Vector2(40, 36), 12, 0, TAU, 48, Art.GOLD, 5, true)
 var full := target_progress >= 1.0
 draw_rect(Rect2(15, 78, plate_width - 23, 26), Art.GOLD if full else Color("081e52ed"))
 var track := Rect2(15, 104, plate_width - 23, 5)
 draw_rect(track, Color("385a82"))
 if target_progress > 0.0:
  draw_rect(Rect2(track.position, Vector2(track.size.x * target_progress, track.size.y)), Color("ff9212") if full else Art.GOLD)
 if location_width > 0.0 and not act_name.text.is_empty():
  var corner := size - Vector2(15, 15)
  var left := corner.x - location_width - 30.0
  draw_colored_polygon(PackedVector2Array([Vector2(left + 8, corner.y - 60), corner + Vector2(0, -60), corner, Vector2(left, corner.y)]), PLATE_COLOR)
 _draw_action_bar()

func _draw_action_bar() -> void:
 var tint := Art.GOLD if charged else Art.CYAN
 draw_set_transform(ACTION_ORIGIN + Vector2(0, size.y))
 draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(ACTION_WIDTH, 0),
  Vector2(ACTION_WIDTH - 8, 60), Vector2(0, 60)]), PLATE_COLOR)
 draw_rect(ACTION_TRACK, Color("071632"))
 if charge > 0.0: draw_rect(Rect2(ACTION_TRACK.position, Vector2(ACTION_TRACK.size.x * charge, ACTION_TRACK.size.y)), tint)
