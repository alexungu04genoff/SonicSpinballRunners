extends Control
## Screen art sits behind the interactive containers and never captures input.
const TITLE = preload("res://assets/ui/runners/title.png")
const FACES = preload("res://assets/ui/runners/faces.png")
const FACE_IDS := ["sonic", "tails", "knuckles", "amy", "shadow", "blaze", "rouge", "big", "cream", "sage"]
const GUEST_FACES := {
 "metal_sonic": Rect2(88, 65, 116, 116), "emerl": Rect2(110, 80, 85, 85),
 "chaos": Rect2(88, 51, 110, 110), "eggman": Rect2(110, 60, 104, 104),
}
# Symmetric padding around each 88 px crop equalizes visible area across the
# different silhouettes. Keep the texture cells intact for crisp small icons.
const FACE_PADDING := [4, 4, 0, 0, 6, 8, 10, 4, 9, 21]
const SETUP_WIDTH := 520.0
const INK := Color("0a162b")
const CYAN := Color("70e1ff")
const GOLD := Color("ffda45")
static var faces := {}
var screen := "results"

# Reserve the same space for the illustration and the menu, even during resize.
static func setup_left(width: float) -> float:
 if width < 900.0: return 0.0
 return minf(width * 0.74 - SETUP_WIDTH * 0.5, width - SETUP_WIDTH - 36.0)

static func atmosphere_label(title: String) -> String:
 return title.trim_suffix(" · Authored")

static func runner_stage(view: Vector2) -> Rect2:
 var left := setup_left(view.x)
 if left == 0: return Rect2()
 var width := left - clampf(view.x * 0.20 - 156.0, 24.0, 106.0)
 var height := minf(332.0, minf(view.y * 0.40, width * 0.74))
 var center := Vector2(width * 0.5, view.y * 0.465)
 return Rect2(center - Vector2(width, height) * 0.5, Vector2(width, height))

class LoadingScreen extends ColorRect:
 var message := Label.new()

 func _ready() -> void:
  color = INK
  set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
  message.add_theme_constant_override("line_spacing", 6)
  message.mouse_filter = Control.MOUSE_FILTER_IGNORE
  add_child(message)
  message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  message.anchor_top = 0.67
  message.offset_left = 24
  message.offset_right = -24
  resized.connect(_fit)
  _fit()
  visibility_changed.connect(func(): set_process(is_visible_in_tree()))

 func _fit() -> void:
  message.add_theme_font_size_override("font_size", clampi(int(size.y / 35), 17, 24))

 func _process(_delta: float) -> void:
  queue_redraw()

 func _draw() -> void:
  # The ball signals activity. Only the loader knows which Act is ready.
  var center := size * Vector2(0.5, 0.41)
  var radius := minf(size.x * 0.31, size.y * 0.19)
  var angle := Time.get_ticks_msec() * 0.0036
  draw_circle(center, radius, Color("123478"), true, -1, true)
  draw_arc(center, radius, 0, TAU, 144, Color("2154a4"), radius * 0.055, true)
  draw_arc(center, radius, angle - 2.45, angle - 1.86, 24, CYAN, radius * 0.055, true)
  draw_arc(center, radius, angle - 1.73, angle - 0.17, 60, GOLD, radius * 0.055, true)
  draw_circle(center + Vector2.from_angle(angle) * radius, radius * 0.09, Color.WHITE, true, -1, true)
  var extent := TITLE.get_size() * (radius * 1.62 / TITLE.get_width())
  draw_texture_rect(TITLE, Rect2(center - extent * 0.5, extent), false)

class TypeIcon extends Control:
 var kind := ""
 var tint := CYAN

 func _init() -> void:
  custom_minimum_size = Vector2(24, 24)
  size_flags_vertical = Control.SIZE_SHRINK_CENTER
  mouse_filter = Control.MOUSE_FILTER_IGNORE

 func show_type(next: String, color := CYAN) -> void:
  if kind == next and tint == color: return
  kind = next
  tint = color
  queue_redraw()

 func _draw() -> void:
  match kind:
   "speed":
    for x in [3, 12]:
     draw_polyline(PackedVector2Array([Vector2(x, 4), Vector2(x + 7, 12), Vector2(x, 20)]), tint, 4, true)
   "fly":
    # The leading edge and three swept feathers form one wing.
    draw_colored_polygon(PackedVector2Array([Vector2(2, 13), Vector2(4, 10), Vector2(23, 3),
     Vector2(20, 9), Vector2(9, 12), Vector2(19, 11), Vector2(16, 15),
     Vector2(8, 16), Vector2(14, 17), Vector2(10, 21), Vector2(5, 21), Vector2(2, 18)]), tint)
   "power":
    draw_rect(Rect2(1, 10, 22, 4), tint)
    for x in [3, 16]:
     draw_rect(Rect2(x, 5, 5, 14), tint)

class PauseButton extends Button:
 func _draw() -> void:
  var center := size * 0.5
  var tint := GOLD if button_pressed else (CYAN if is_hovered() else Color.WHITE)
  for offset in [-9, 3]:
   draw_rect(Rect2(center + Vector2(offset, -11), Vector2(6, 22)), tint)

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
  image.region = Rect2(index * 96 + 4, 4, 88, 88)
  var pad := Vector2.ONE * float(FACE_PADDING[index])
  image.margin = Rect2(pad, pad * 2)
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
 if screen == "menu":
  _draw_title()
 elif screen == "paused":
  draw_rect(Rect2(Vector2.ZERO, size), Color("061229b8"))
 else:
  # Carry the menu track through the draft and results without crowding the card.
  draw_rect(Rect2(Vector2.ZERO, size), Color("102663"))
  var radius := minf(size.x, size.y) * 0.42
  var center := Vector2(size.x * 0.08, size.y * 0.15)
  draw_circle(center, radius, Color("124bc3"), true, -1, true)
  draw_arc(center, radius, 0, PI, 96, GOLD, radius * 0.045, true)
  draw_arc(size, radius, PI, PI * 1.5, 64, Color("2154a4"), radius * 0.045, true)

func _draw_title() -> void:
 var stage := runner_stage(size)
 draw_rect(Rect2(Vector2.ZERO, size), INK)
 if not stage.has_area(): return
 var center := stage.get_center()
 var radius := stage.size.y * 0.55
 var split := stage.size.x
 var slant := minf(size.y * 0.075, (setup_left(size.x) - split) * 0.65)
 var top := Vector2(split + slant, 0)
 var bottom := Vector2(split - slant, size.y)
 var sky := Color("135ee7")
 var base := Color("102663")
 draw_polygon(PackedVector2Array([Vector2.ZERO, top, bottom, Vector2(0, size.y)]),
  PackedColorArray([sky, Color("124bc3"), INK, base]))
 # A single loop of track frames the selected runner. Its tangent runs off
 # the left edge so it stays clear of the controls at every aspect ratio.
 for offset: float in [0.0, 0.11, 0.22]:
  var rail := radius * (1.15 + offset)
  var end := center + Vector2.from_angle(2.17) * rail
  var start := end - Vector2(0.826, 0.564) * split
  var tint := Color(0.38, 0.8, 1, 0.22 - offset * 0.60)
  draw_line(start, end, tint, 2, true)
  draw_arc(center, rail, -2.57, 1.03, 112, tint, 2, true)
  draw_arc(center, rail, 2.05, 2.17, 8, tint, 2, true)
 draw_circle(center, radius, Color("2072ef"), true, -1, true)
 draw_arc(center, radius, -0.79, 4.12, 144, GOLD, radius * 0.085, true)
 draw_arc(center, radius, 4.25, 4.81, 32, CYAN, radius * 0.085, true)
 draw_circle(center + Vector2.from_angle(-1.13) * radius, radius * 0.091, Color.WHITE, true, -1, true)
 draw_colored_polygon(PackedVector2Array([top, Vector2(size.x, 0), size, bottom]), INK)
 draw_line(top, bottom, Color("2154a4"), 2, true)
 var logo_width := minf(split * 0.57, size.y * 0.35)
 var logo_size := TITLE.get_size() * (logo_width / TITLE.get_width())
 draw_texture_rect(TITLE, Rect2(Vector2(center.x, size.y * 0.132) - logo_size * 0.5, logo_size), false)
