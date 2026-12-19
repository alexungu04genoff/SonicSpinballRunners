extends Control
## Display-only counters use the character and Ring sprites from the Runners HUD.
const Art = preload("res://scripts/prototype/menu_style.gd")
const RING = preload("res://assets/ui/runners/ring.png")
const GAUGE = preload("res://assets/ui/runners/gauge.png")
const GAUGE_SCALE := 0.84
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
var action_badge: TextureRect
var plate_width := 250.0
var displayed_character := ""

func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 _icon(RING, Vector2(24, 21), Vector2(33, 33))
 rings = _label(Vector2(64, 22), 27)
 rings.add_theme_font_override("font", Art.SCORE_DIGITS)
 rings.add_theme_constant_override("outline_size", 0)
 portrait = _icon(Art.face("sonic"), Vector2(154, 16), Vector2(41, 41))
 portrait_letter = _label(Vector2(163, 21), 20)
 lives = _label(Vector2(198, 20), 23)
 var caption := _label(Vector2(25, 52), 17)
 caption.theme_type_variation = &"RaceHeading"
 caption.text = "SCORE"
 caption.add_theme_color_override("font_color", Color("ffdf47"))
 score = _label(Vector2(104, 51), 25)
 score.add_theme_font_override("font", Art.SCORE_DIGITS)
 score.add_theme_constant_override("outline_size", 0)
 progress = _label(Vector2(25, 82), 14)
 progress.theme_type_variation = &"RaceLabel"
 progress.add_theme_constant_override("outline_size", 0)
 progress.add_theme_color_override("font_color", Color("ddf4ff"))
 message = _label(Vector2(18, 111), 16)
 message.add_theme_color_override("font_color", Color("ffe564"))
 action_badge = Art.icon(null, Vector2(56, 56))
 add_child(action_badge)
 action_badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
 action_badge.offset_left = 15
 action_badge.offset_top = -70
 action_badge.offset_right = 71
 action_badge.offset_bottom = -14
 act_name = _label(Vector2.ZERO, 21)
 variant = _label(Vector2.ZERO, 15)
 variant.theme_type_variation = &"RaceLabel"
 variant.add_theme_color_override("font_color", Color("ffdf47"))
 for line: Label in [act_name, variant]:
  line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
  line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
  line.add_theme_constant_override("outline_size", 0)
 resized.connect(_layout_location)

func show_location(title: String, theme_name: String, atmosphere: String) -> void:
 act_name.text = title
 variant.text = "%s  ·  %s" % [theme_name, atmosphere]
 _layout_location()

func _layout_location() -> void:
 var width := 0.0
 for line: Label in [act_name, variant]:
  var font := line.get_theme_font("font")
  width = maxf(width, font.get_string_size(line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, line.get_theme_font_size("font_size")).x)
 # Keep long custom titles clear of the special meter.
 location_width = minf(ceilf(width) + 6.0, maxf(0.0, size.x - 375.0))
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
 label.add_theme_constant_override("outline_size", 4)
 add_child(label)
 return label

func _icon(texture: Texture2D, at: Vector2, dimensions: Vector2) -> TextureRect:
 var image := Art.icon(texture, dimensions)
 image.position = at
 add_child(image)
 return image

func update_values(character: String, balls: String, amount: float, target_fraction: float) -> void:
 var definition: CharacterDefinition = CharacterSpecials.CHARACTERS[character]
 if character != displayed_character:
  displayed_character = character
  portrait.texture = Art.face(character)
  portrait_letter.text = "" if portrait.texture else definition.display_name.left(1)
  portrait_letter.add_theme_color_override("font_color", definition.color)
  action_badge.texture = Art.TYPE_BADGES[definition.character_type]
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
 if (target_progress >= 1.0) != (target_fraction >= 1.0):
  progress.add_theme_color_override("font_color", Color("081e52") if target_fraction >= 1.0 else Color("ddf4ff"))
 if charged != meets_cost or not is_equal_approx(charge, value) or not is_equal_approx(width, plate_width) or not is_equal_approx(target_progress, target_fraction):
  charge = value
  charged = meets_cost
  plate_width = width
  target_progress = target_fraction
  queue_redraw()

func _draw() -> void:
 # Short angled plates leave the middle of the table free for play.
 draw_colored_polygon(PackedVector2Array([Vector2(15, 15), Vector2(plate_width, 15), Vector2(plate_width - 8, 78), Vector2(15, 78)]), Color("0d2868c4"))
 draw_rect(Rect2(15, 12, plate_width - 15, 4), Color("ffdd39"))
 draw_colored_polygon(PackedVector2Array([Vector2(15, 11), Vector2(108, 11), Vector2(102, 17), Vector2(15, 17)]), Color("fc3340"))
 var full := target_progress >= 1.0
 draw_rect(Rect2(15, 78, plate_width - 23, 26), Color("ffdf47") if full else Color("081e52ed"))
 var track := Rect2(15, 104, plate_width - 23, 5)
 draw_rect(track, Color("385a82"))
 if target_progress > 0.0:
  draw_rect(Rect2(track.position, Vector2(track.size.x * target_progress, track.size.y)), Color("ff9212") if full else Color("ffdf47"))
 if location_width > 0.0 and not act_name.text.is_empty():
  var corner := size - Vector2(15, 15)
  var left := corner.x - location_width - 30.0
  draw_colored_polygon(PackedVector2Array([Vector2(left + 8, corner.y - 60), corner + Vector2(0, -60), corner, Vector2(left, corner.y)]), Color("081e52e6"))
  draw_rect(Rect2(left, corner.y - 3, corner.x - left, 3), Color("ffdd39"))
  draw_rect(Rect2(corner - Vector2(52, 4), Vector2(52, 5)), Color("fc3340"))
 # Draw behind the original sprite in its native coordinates. Its track and end lamp are transparent.
 var origin := Vector2(68, size.y - 14 - GAUGE.get_height() * GAUGE_SCALE)
 draw_set_transform(origin, 0.0, Vector2.ONE * GAUGE_SCALE)
 var start := Vector2(34, 42)
 var lamp := Vector2(276, 42)
 draw_rect(Rect2(20, 28, 270, 28), Color("132442"))
 if charge > 0.0:
  draw_line(start, start.lerp(lamp, charge), Color("ffcb29") if charged else Color("21dfff"), 10, true)
 if charged:
  draw_circle(lamp, 8, Color("fff3a1"), true, -1, true)
 draw_texture(GAUGE, Vector2.ZERO)
