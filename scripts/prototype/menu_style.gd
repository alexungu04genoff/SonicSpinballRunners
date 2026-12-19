extends Control
## Screen art sits behind the interactive containers and never captures input.
const TITLE_SCENE = preload("res://assets/ui/runners/title_scene.png")
const TITLE = preload("res://assets/ui/runners/title.png")
const SKY = preload("res://assets/ui/runners/sky.png")
const PATTERN = preload("res://assets/ui/runners/result_pattern.png")
const CORNER = preload("res://assets/ui/runners/corner.png")
const FLAG = preload("res://assets/ui/runners/flag.png")
const GIFT = preload("res://assets/ui/runners/gift.png")
const TROPHY = preload("res://assets/ui/runners/trophy.png")
const SETTINGS = preload("res://assets/ui/runners/settings.png")
const PLAY = preload("res://assets/ui/runners/play.png")
const PAUSE = preload("res://assets/ui/runners/pause.png")
const STOPWATCH = preload("res://assets/ui/runners/stopwatch.png")
const SCORE_DIGITS = preload("res://assets/ui/runners/score_digits.fnt")
const TYPE_BADGES := {
 "speed": preload("res://assets/ui/runners/speed.png"),
 "fly": preload("res://assets/ui/runners/fly.png"),
 "power": preload("res://assets/ui/runners/power.png"),
}
const FACES = preload("res://assets/ui/runners/faces.png")
const FACE_IDS := ["sonic", "tails", "knuckles", "amy", "shadow", "blaze", "rouge", "big", "cream", "sage"]
const GUEST_FACES := {
 "metal_sonic": Rect2(88, 65, 116, 116), "emerl": Rect2(110, 80, 85, 85),
 "chaos": Rect2(88, 51, 110, 110), "eggman": Rect2(110, 60, 104, 104),
}
const SETUP_WIDTH := 580.0
static var faces := {}
var screen := "loading"

# Reserve the same space for the illustration and the menu, even during resize.
static func setup_left(width: float) -> float:
 if width < 900.0: return 0.0
 return minf(width * 0.75 - SETUP_WIDTH * 0.5, width - SETUP_WIDTH - 32.0)

class Heading extends HBoxContainer:
 func _draw() -> void:
  # A short finish flag, cut on the same bias as the lettering.
  var right := size.x - 3.0
  var tip := minf(size.x - 28, get_minimum_size().x + 12)
  var columns := clampi(floori((right - tip - 10) / 13), 0, 8)
  for row in 3:
   for col in columns:
    if (col + row) % 2 == 0: continue
    var p := Vector2(right - col * 13 - row * 3, 5 + row * 13)
    var across := Vector2(-13, 0)
    var down := Vector2(-3, 13)
    draw_colored_polygon(PackedVector2Array([p, p + across, p + across + down, p + down]), Color("2862bf"))
  draw_rect(Rect2(0, size.y + 2, size.x, 3), Color("ffcf27"))
  var edge := Vector2(0, size.y)
  draw_colored_polygon(PackedVector2Array([edge, edge + Vector2(tip, 0), edge + Vector2(tip - 6, 6), edge + Vector2(0, 6)]), Color("fc3340"))

static func face(character: String) -> Texture2D:
 if GUEST_FACES.has(character):
  if not faces.has(character):
   var portrait := guest_portrait(character)
   if portrait:
    var crop := AtlasTexture.new()
    crop.atlas = portrait
    crop.region = GUEST_FACES[character]
    crop.filter_clip = true
    faces[character] = crop
  return faces.get(character)
 var index := FACE_IDS.find(character)
 if index < 0: return null
 if not faces.has(character):
  var image := AtlasTexture.new()
  image.atlas = FACES
  image.region = Rect2(index * 96, 0, 96, 96)
  image.filter_clip = true
  faces[character] = image
 return faces[character]

static func guest_portrait(character: String) -> Texture2D:
 var path := "res://assets/ui/runners/guests/%s.png" % character
 return load(path) if ResourceLoader.exists(path) else null

static func icon(texture: Texture2D, dimensions: Vector2) -> TextureRect:
 var view := TextureRect.new()
 view.texture = texture
 view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 view.custom_minimum_size = dimensions
 view.mouse_filter = Control.MOUSE_FILTER_IGNORE
 return view

func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 resized.connect(queue_redraw)

func _draw() -> void:
 if screen == "paused":
  draw_rect(Rect2(Vector2.ZERO, size), Color(0.025, 0.06, 0.18, 0.66))
  return
 if screen == "draft":
  _draw_buddy_backdrop()
  return
 if screen == "menu":
  _draw_title()
  return
 draw_rect(Rect2(Vector2.ZERO, size), Color("1553a4"))
 var sky_size := maxf(size.x * 0.5, size.y * 0.65)
 var sky_rect := Rect2(Vector2.ZERO, Vector2.ONE * sky_size)
 var sky_tint := Color(0.68, 0.87, 1, 0.6)
 draw_texture_rect(SKY, sky_rect, false, sky_tint)
 draw_set_transform(Vector2(sky_size * 2, 0), 0.0, Vector2(-1, 1))
 draw_texture_rect(SKY, sky_rect, false, sky_tint)
 draw_set_transform(Vector2.ZERO)
 var stripe := PackedVector2Array([Vector2(0, size.y * 0.64), Vector2(size.x, size.y * 0.36), Vector2(size.x, size.y), Vector2(0, size.y)])
 draw_colored_polygon(stripe, Color("1049a4"))
 var pattern_height := size.x * PATTERN.get_height() / PATTERN.get_width()
 draw_texture_rect(PATTERN, Rect2(0, size.y - pattern_height, size.x, pattern_height), false, Color(1, 1, 1, 0.7))
 var decor_size := CORNER.get_size() * minf(1.35, size.y / 650)
 draw_texture_rect(CORNER, Rect2(size - decor_size, decor_size), false)

func _draw_title() -> void:
 draw_rect(Rect2(Vector2.ZERO, size), Color("1245bd"))
 var left := setup_left(size.x)
 var split := left if left > 0 else size.x * 0.45
 var tile := maxf(42.0, size.y / 12.0)
 draw_set_transform(Vector2.ZERO, -0.10)
 for row in ceili((size.y + split * 0.1) / tile):
  for col in range(row % 2 - 2, ceili(split / tile) + 4, 2):
   draw_rect(Rect2(col * tile, row * tile, tile, tile), Color("184dc7"))
 draw_set_transform(Vector2.ZERO)
 if left > 0:
  # The leading runner's shoes end at x = 454 in the source illustration.
  var art_scale := minf((left - 16) / 454.0, size.y * 0.72 / TITLE_SCENE.get_height())
  var extent := TITLE_SCENE.get_size() * art_scale
  var top := (size.y - extent.y) * 0.74
  # Crop the blue borders on a diagonal without distorting the illustration.
  var corners := PackedVector2Array([Vector2(0, 0.105), Vector2(1, 0), Vector2(1, 0.895), Vector2(0, 1)])
  var points := PackedVector2Array()
  for uv in corners: points.append(Vector2(0, top) + uv * extent)
  draw_colored_polygon(points, Color.WHITE, corners, TITLE_SCENE)
  draw_line(points[0], points[1], Color("218cff"), 5, true)
  draw_line(points[2], points[3], Color("218cff"), 5, true)
  var logo_width := minf(left * 0.84, size.y * 0.61)
  var logo_size := TITLE.get_size() * (logo_width / TITLE.get_width())
  draw_texture_rect(TITLE, Rect2(Vector2((left - logo_width) * 0.5, maxf(18, top - logo_size.y * 0.72)), logo_size), false)
 var rail_top := Vector2(split + size.y * 0.26, 0)
 var rail_bottom := Vector2(split - size.y * 0.035, size.y)
 draw_colored_polygon(PackedVector2Array([rail_top, Vector2(size.x, 0), size, rail_bottom]), Color("092976"))
 draw_line(rail_top, rail_bottom, Color("248fff"), 9, true)
 var stamp := CORNER.get_size() * minf(1.5, size.y / 650.0)
 draw_texture_rect(CORNER, Rect2(size - stamp, stamp), false)

func _draw_buddy_backdrop() -> void:
 draw_rect(Rect2(Vector2.ZERO, size), Color("c5e3fc"))
 var side := minf(size.x, size.y)
 var center := Vector2(0.055, 0.085) * side
 var radius := 0.18 * side
 var rim := 0.04 * side
 draw_arc(center + Vector2(0.007, 0.012) * side, radius, 0, TAU, 96, Color("d18a3d"), rim, true)
 draw_arc(center, radius, 0, TAU, 96, Color("f0b747"), rim, true)
 draw_arc(center, radius + rim * 0.24, -0.5, 0.65, 24, Color("ffe396"), rim * 0.16, true)

 var left := Vector2(0, size.y * 0.95)
 var right := Vector2(size.x, size.y * 0.55)
 draw_colored_polygon(PackedVector2Array([left, right, size, Vector2(0, size.y)]), Color("295aaf"))
 var gap := Vector2(0, side * 0.014)
 draw_line(left - gap, right - gap, Color("7ba8dc"), side * 0.006, true)

 var tile := side * 0.035
 var corner := size - Vector2(8, 2) * tile
 for row in 2:
  for pair in 4:
   var cell := Vector2(pair * 2 + row, row)
   draw_rect(Rect2(corner + cell * tile, Vector2.ONE * tile), Color("477ac3"))
