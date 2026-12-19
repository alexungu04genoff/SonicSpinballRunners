extends HBoxContainer
## Shared runner artwork for selection and the final scoreboard.
const Art = preload("res://scripts/prototype/menu_style.gd")
const LINEUP = preload("res://assets/ui/runners/lineup.png")
const MEDALLION = preload("res://assets/ui/runners/star_medallion.png")
const CELL := 288
const COLUMNS := 5
var accent := Color.WHITE

func set_compact(compact: bool) -> void:
 custom_minimum_size.y = 114 if compact else 144
 $Details/RunnerName.add_theme_font_size_override("font_size", 28 if compact else 36)

func show_runner(id: String, points := -1) -> void:
 var definition: CharacterDefinition = CharacterSpecials.CHARACTERS[id]
 accent = definition.color
 queue_redraw()
 var index := Art.FACE_IDS.find(id)
 if index >= 0:
  var image := AtlasTexture.new()
  image.atlas = LINEUP
  image.region = Rect2((index % COLUMNS) * CELL, floori(float(index) / COLUMNS) * CELL, CELL, CELL)
  image.filter_clip = true
  $Portrait.texture = image
 else:
  $Portrait.texture = Art.guest_portrait(id)
 $Details/RunnerName.text = definition.display_name.to_upper()
 $Details/Ability.visible = points < 0
 $Details/Ability/Badge.texture = Art.TYPE_BADGES[definition.character_type]
 $Details/Ability/Name.text = definition.type_action.label()
 $Details/Team.text = definition.team_label
 $Details/Score.visible = points >= 0
 $Details/Score/Points.text = str(points) if points >= 0 else ""

func _draw() -> void:
 var art_width: float = $Portrait.size.x
 draw_rect(Rect2(Vector2.ZERO, size), Color("113686"))
 var pattern_size := Vector2(size.x * 0.62, size.x * 0.62 * Art.PATTERN.get_height() / Art.PATTERN.get_width())
 draw_texture_rect(Art.PATTERN, Rect2(size - pattern_size, pattern_size), false, Color(1, 1, 1, 0.32))
 var top := Vector2(art_width + 20, 0)
 var bottom := Vector2(art_width - 12, size.y)
 draw_colored_polygon(PackedVector2Array([Vector2.ZERO, top, bottom, Vector2(0, size.y)]), Color.from_hsv(accent.h, 0.76, 0.92))
 draw_line(top, bottom, accent.lightened(0.35), 5, true)
 var diameter := minf(art_width, size.y) * 0.98
 var medallion_size := Vector2.ONE * diameter
 draw_texture_rect(MEDALLION, Rect2((Vector2(art_width, size.y) - medallion_size) / 2.0, medallion_size), false)
