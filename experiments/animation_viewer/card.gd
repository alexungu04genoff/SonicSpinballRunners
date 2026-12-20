extends Control
## Every stage uses the same full-window camera projection at gameplay scale.
const Runner = preload("runner.gd")
const Visitors = preload("visitors.gd")
const Art = preload("res://scripts/prototype/menu_style.gd")
const Stage = preload("res://scripts/prototype/portrait_stage.gd")
const PlayView = preload("play_view.gd")
var reference: PlayView
var stage: Stage
var actor: Node3D
var id: String
var action: String
var title: String
var detail: String
var selected := false
var hovered := false
var guides := true
var zoom := 1.0
var individual_zoom := false
var angles := Vector2.ZERO
var pan := Vector2.ZERO
var pixels_per_ball := 0.0
var unavailable := false
var box := StyleBoxFlat.new()
var image_area: Rect2
var solo := false

func _ready() -> void:
 mouse_default_cursor_shape = Control.CURSOR_CROSS
 clip_contents = true
 box.set_corner_radius_all(10)
 mouse_entered.connect(func(): hovered = true; queue_redraw())
 mouse_exited.connect(func(): hovered = false; queue_redraw())
 resized.connect(frame)

func mount() -> void:
 stage = Stage.new(128)
 add_child(stage)
 actor = Runner.new() if id in CharacterSpecials.CHARACTERS else Visitors.new()
 stage.add_child(actor)
 actor.prepare(id, reference.camera)
 stage.camera.make_current()
 choose(action)
 frame()

func choose(key: String) -> void:
 action = key
 unavailable = id != "eggman" and key == "pose4"
 if actor:
  actor.visible = not unavailable
  if not unavailable: actor.select(key)
  unavailable = unavailable or actor.missing
 if unavailable: detail = "No fourth pose" if key == "pose4" else "Model unavailable"
 queue_redraw()

func frame() -> void:
 image_area = Rect2(4, 28, maxf(1, size.x - 8), maxf(1, size.y - 54))
 if stage:
  # Pixel-round the backing texture and its draw rectangle together. Even
  # narrow roster cards retain a square pixel aspect at fractional DPI.
  var density := maxf(1.0, get_viewport().get_screen_transform().get_scale().x)
  stage.size = Vector2i((image_area.size * density).round()).maxi(2)
  image_area.size = Vector2(stage.size) / density
  aim()
 queue_redraw()

func aim() -> void:
 if not stage or unavailable: return
 pixels_per_ball = reference.size.y * reference.diameter * zoom / reference.span
 var view := Basis(Vector3.UP, angles.x) * Basis(Vector3.RIGHT, -angles.y)
 var offset := view.x * pan.x - view.y * pan.y
 var base := reference.anchor
 if actor is Runner: base += TablePresentation.map_point(actor.ball.position)
 reference.crop(stage.camera, view, base, actor.focus - offset * reference.diameter, image_area.size.y, zoom)
 stage.render_target_update_mode = SubViewport.UPDATE_ONCE

func sample(seconds: float) -> void:
 if actor and not unavailable:
  var last: String = actor.source
  actor.sample(seconds)
  if solo and actor.source != last: queue_redraw()
  aim()

func _draw() -> void:
 box.bg_color = Color("193454") if selected else (Color("1a304b") if hovered else Color("122440"))
 box.set_border_width_all(2 if selected else 1)
 box.border_color = Art.GOLD if selected else (Art.CYAN if hovered else Color("294565"))
 draw_style_box(box, Rect2(Vector2.ZERO, size))
 var font := get_theme_default_font()
 var x := 11.0
 if CharacterSpecials.CHARACTERS.has(id):
  var kind: String = CharacterSpecials.CHARACTERS[id].character_type
  draw_texture_rect(Art.TypeIcon.ICONS[kind], Rect2(x, 6, 19, 19), false, Art.TypeIcon.COLORS[kind])
  x += 24
 draw_string(font, Vector2(x, 22), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - x - 6, 17, Art.GOLD if selected else Color.WHITE)
 if not actor or unavailable:
  draw_string(font, Vector2(0, size.y * 0.52), detail if unavailable else "Loading…", HORIZONTAL_ALIGNMENT_CENTER, size.x, 15, Color("93abc6"))
  return
 if guides and pixels_per_ball > 0.0:
  var center := image_area.get_center() + pan * pixels_per_ball
  var lines := Color("78b7e9", 0.17)
  for axis in 2:
   var cursor := image_area.position[axis] + fposmod(center[axis] - pixels_per_ball * 0.5 - image_area.position[axis], pixels_per_ball)
   while cursor < image_area.end[axis]:
    var a := image_area.position
    var b := image_area.end
    a[axis] = cursor
    b[axis] = cursor
    draw_line(a, b, lines, 1)
    cursor += pixels_per_ball
 draw_texture_rect(stage.get_texture(), image_area, false)
 var caption := detail
 if solo: caption += "   /   " + actor.source
 if individual_zoom: caption = "%d%%   ·   %s" % [roundi(zoom * 100), caption]
 draw_string(font, Vector2(0, size.y - 9), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x - 2, 15, Art.CYAN if selected else Color("bdd2e7"))
