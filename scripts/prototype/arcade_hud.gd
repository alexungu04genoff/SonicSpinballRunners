extends Control
## Display-only counters share a translucent backdrop and leave the table clear.
const Art = preload("res://scripts/prototype/menu_style.gd")
const PLATE_COLOR := Color("0d2868c4")
const ACTION_WIDTH := 266.0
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
var _froggy_cameo: Panel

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
 action_icon.offset_left = 22
 action_icon.offset_top = -71
 action_name = _label(Vector2.ZERO, 18)
 action_status = _label(Vector2.ZERO, 15)
 action_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
 for line: Label in [action_name, action_status]:
  line.theme_type_variation = &"RaceHeading"
  line.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
 action_name.offset_left = action_icon.offset_left + Art.TypeIcon.SIDE + 6
 action_name.offset_top = -68
 action_status.offset_left = ACTION_WIDTH - 72
 action_status.offset_right = ACTION_WIDTH - 5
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
 if is_instance_valid(_froggy_cameo):
  _froggy_cameo.hide()
  _froggy_cameo.queue_free()
 act_name.text = title
 variant.text = "%s  ·  %s" % [theme_name, Art.atmosphere_label(atmosphere)]
 _layout_location()

## Big celebrates the lane bonus already on the receipt. Keep the table and
## the combo cut-in clear by appearing just above the Special meter.
func show_froggy_cameo(points: int) -> void:
 const Cards = preload("res://scripts/prototype/buddy_cards.gd")
 const Catalog = preload("res://scripts/prototype/buddy_catalog.gd")
 var card := Panel.new()
 _froggy_cameo = card
 card.name = "BigAndFroggy"
 card.mouse_filter = Control.MOUSE_FILTER_IGNORE
 card.process_mode = Node.PROCESS_MODE_PAUSABLE
 card.add_theme_stylebox_override("panel", Cards.box(Color("192257f5"), Color("b09aff"), 2, 12))
 add_child(card)
 card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
 card.size = Vector2(260, 66)
 card.position = Vector2(-260, size.y - 151)
 var big := Art.icon(Art.face("big"), Vector2(68, 68))
 var froggy := Art.icon(Cards.portrait_texture(Catalog.PORTRAITS + "froggy.png"), Vector2(54, 54))
 for icon: TextureRect in [big, froggy]:
  icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
  card.add_child(icon)
 big.position = Vector2(3, -4)
 froggy.position = Vector2(199, 5)
 var title := _label(Vector2(75, 4), 22, card)
 var bonus := _label(Vector2(75, 35), 16, card)
 title.text = "FROGGY!"
 title.add_theme_color_override("font_color", Art.GOLD)
 bonus.text = "Lane +%d" % points
 var slide := card.create_tween()
 slide.tween_property(card, "position:x", 15.0, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
 slide.tween_interval(1.55)
 slide.tween_property(card, "modulate:a", 0.0, 0.24)
 slide.tween_callback(card.queue_free)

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

func _label(at: Vector2, font_size: int, parent: Control = self) -> Label:
 var label := Label.new()
 label.position = at
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 label.theme_type_variation = &"RaceTitle"
 label.add_theme_font_size_override("font_size", font_size)
 parent.add_child(label)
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
 draw_set_transform(Vector2(15, size.y - 75))
 draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(ACTION_WIDTH, 0),
  Vector2(ACTION_WIDTH - 8, 60), Vector2(0, 60)]), PLATE_COLOR)
 var track := Rect2(13, 39, ACTION_WIDTH - 33, 9)
 draw_rect(track, Color("071632"))
 if charge > 0.0: draw_rect(Rect2(track.position, Vector2(track.size.x * charge, track.size.y)), tint)
