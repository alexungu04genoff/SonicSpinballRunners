extends Control
## Screen art sits behind the interactive containers and never captures input.
const TITLE = preload("res://assets/ui/runners/title.png")
const FACES = preload("res://assets/ui/runners/faces.png")
const LINEUP = preload("res://assets/ui/runners/lineup.png")
const TEAM_COUNT := 7
const SETUP_WIDTH := 520.0
const MAX_SETUP_WIDTH := 800.0
const INK := Color("0a162b")
const CYAN := Color("70e1ff")
const GOLD := Color("ffda45")
const TEAM_COLORS := {
 "sonic": Color("70baff"), "dark": Color("bf9aff"), "rose": Color("ff94c8"),
 "chaotix": Color("a6e66c"), "eggman": Color("ff7975"), "sol_future": Color("ffd057"),
 "ancients": Color("53e5d1"),
}
static var faces := {}
static var portraits := {}
var screen := "results"

# Reserve the same space for the illustration and the menu, even during resize.
static func setup_width(width: float) -> float:
 if width < 900.0: return clampf(width - 48.0, 0.0, MAX_SETUP_WIDTH)
 return clampf(width - SETUP_WIDTH, SETUP_WIDTH, MAX_SETUP_WIDTH)

static func setup_left(width: float) -> float:
 if width < 900.0: return 0.0
 var panel := setup_width(width)
 return minf(width * 0.74 - panel * 0.5, width - panel - 36.0)

static func atmosphere_label(title: String) -> String:
 return title.trim_suffix(" · Authored")

# Wide controls above or below a row can win Godot's spatial focus search.
# Keep horizontal movement in display order, even when the row wraps.
static func link_row(controls: Array) -> void:
 for i in controls.size():
  var control: Control = controls[i]
  control.focus_neighbor_left = control.get_path_to(controls[maxi(0, i - 1)])
  control.focus_neighbor_right = control.get_path_to(controls[mini(i + 1, controls.size() - 1)])

static func group_choice(button: Button, group: ButtonGroup) -> void:
 button.theme_type_variation = &"SetupChoice"
 button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 button.toggle_mode = true
 button.button_group = group

static func runner_stage(view: Vector2) -> Rect2:
 var left := setup_left(view.x)
 if left == 0: return Rect2()
 var width := left - clampf(view.x * 0.20 - 156.0, 24.0, 106.0)
 var height := minf(348.0, minf(view.y * 0.40, width * 0.74))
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
  message.add_theme_font_size_override("font_size", clampi(int(size.y / 32), 20, 28))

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

class TypeIcon extends TextureRect:
 const ICONS := {
  "speed": preload("res://assets/ui/runners/types/speed.svg"),
  "fly": preload("res://assets/ui/runners/types/fly.svg"),
  "power": preload("res://assets/ui/runners/types/power.svg"),
 }
 const COLORS := {"speed": Color("4cafff"), "fly": Color("ffbf30"), "power": Color("ff5966")}
 const SIDE := 32.0
 var kind := ""

 func _init() -> void:
  custom_minimum_size = Vector2.ONE * SIDE
  expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
  size_flags_vertical = Control.SIZE_SHRINK_CENTER
  mouse_filter = Control.MOUSE_FILTER_IGNORE

 func show_type(next: String, charged := false) -> void:
  if kind != next:
   kind = next
   texture = ICONS.get(kind)
  self_modulate = Color.WHITE if charged else COLORS.get(kind, Color.WHITE)

class PauseButton extends Button:
 var show_buddies := false

 func _draw() -> void:
  var center := size * 0.5
  var tint := GOLD if button_pressed else (CYAN if is_hovered() else Color.WHITE)
  if show_buddies:
   center.y -= 8
   draw_string(get_theme_font("font"), Vector2(0, size.y - 7), "Buddies", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, tint)
  for offset in [-9, 3]:
   draw_rect(Rect2(center + Vector2(offset, -11), Vector2(6, 22)), tint)

static func face(character: String) -> Texture2D:
 return _runner_art(character, FACES, 96, faces)

static func portrait(character: String) -> Texture2D:
 return _runner_art(character, LINEUP, 384, portraits)

static func _runner_art(character: String, atlas: Texture2D, cell: int, cache: Dictionary) -> Texture2D:
 if not cache.has(character):
  # Both atlases use the full roster order, including in limited playtest builds.
  var index := CharacterSpecials.CHARACTERS.keys().find(character)
  if index < 0: return null
  var image := AtlasTexture.new()
  image.atlas = atlas
  image.region = Rect2(index % TEAM_COUNT * cell, floori(float(index) / TEAM_COUNT) * cell, cell, cell)
  image.filter_clip = true
  cache[character] = image
 return cache[character]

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
 elif screen in ["paused", "draft"]:
  # Let the frozen table show through both in-run overlays.
  draw_rect(Rect2(Vector2.ZERO, size), Color("06122966") if screen == "draft" else Color("061229b8"))
 else:
  # Carry the menu track through the results.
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
 draw_polygon(PackedVector2Array([Vector2.ZERO, top, bottom, Vector2(0, size.y)]),
  PackedColorArray([Color("127af9"), Color("1046c9"), INK, Color("102663")]))
 # Follow the angled seam with two rows of finish-line checks.
 var step := (bottom - top).normalized() * clampf(radius * 0.066, 9, 16)
 var across := Vector2.RIGHT * step.length()
 for i in ceili(size.y / step.y) + 1:
  var at := top + step * i - across * (1 + i % 2)
  draw_colored_polygon([at, at + step, at + step + across, at + across], Color("70e1ff26"))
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
 draw_circle(center + Vector2.DOWN * radius * 0.06, radius * 1.04, Color("071d5a99"), true, -1, true)
 draw_circle(center, radius, Color("1975ef"), true, -1, true)
 draw_arc(center, radius * 0.936, -0.79, 4.12, 144, Color("ff9c18"), radius * 0.05, true)
 draw_arc(center, radius, -0.79, 4.12, 144, GOLD, radius * 0.085, true)
 draw_arc(center, radius, 4.25, 4.81, 32, CYAN, radius * 0.085, true)
 draw_circle(center + Vector2.from_angle(-1.13) * radius, radius * 0.091, Color.WHITE, true, -1, true)
 draw_colored_polygon(PackedVector2Array([top, Vector2(size.x, 0), size, bottom]), INK)
 draw_line(top, bottom, Color("377cef"), 2, true)
 var logo_width := minf(split * 0.57, size.y * 0.35)
 var logo_size := TITLE.get_size() * (logo_width / TITLE.get_width())
 draw_texture_rect(TITLE, Rect2(Vector2(center.x, size.y * 0.132) - logo_size * 0.5, logo_size), false)
