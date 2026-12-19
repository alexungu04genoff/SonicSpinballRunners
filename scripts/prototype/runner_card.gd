extends BoxContainer
## Shared runner artwork for selection and the final scoreboard.
const Art = preload("res://scripts/prototype/menu_style.gd")
const LINEUP = preload("res://assets/ui/runners/lineup.png")
const CELL := 288
const COLUMNS := 5
var in_setup := false
var type_icon := Art.TypeIcon.new()

func _ready() -> void:
 $Details/Ability.add_child(type_icon)
 $Details/Ability.move_child(type_icon, 0)

func layout_setup(stage: Rect2, compact: bool) -> void:
 in_setup = true
 vertical = stage.has_area()
 var alignment := HORIZONTAL_ALIGNMENT_CENTER if vertical else HORIZONTAL_ALIGNMENT_LEFT
 $Details/RunnerName.horizontal_alignment = alignment
 $Details/Team.horizontal_alignment = alignment
 $Details/Ability.alignment = BoxContainer.ALIGNMENT_CENTER if vertical else BoxContainer.ALIGNMENT_BEGIN
 $Details/Ability/Name.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
 $Details/Ability/Name.autowrap_mode = TextServer.AUTOWRAP_OFF
 add_theme_constant_override("separation", 12 if not vertical else roundi(stage.size.y * 0.13))
 var title_size := 28 if compact else 34
 if vertical:
  title_size = clampi(int(stage.size.x * 0.13), 32, 54)
  $Portrait.custom_minimum_size = Vector2(0, stage.size.y)
  custom_minimum_size = Vector2(stage.size.x, 0)
  position = stage.position
  size = custom_minimum_size
 else:
  custom_minimum_size = Vector2(0, 100 if compact else 125)
  $Portrait.custom_minimum_size = Vector2(custom_minimum_size.y, 0)
 $Details/RunnerName.add_theme_font_size_override("font_size", title_size)
 queue_redraw()

func show_runner(id: String, points := -1) -> void:
 var definition: CharacterDefinition = CharacterSpecials.CHARACTERS[id]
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
 type_icon.show_type(definition.character_type)
 $Details/Ability/Name.text = definition.type_action.label()
 $Details/Team.text = definition.team_label
 $Details/Score.visible = points >= 0
 $Details/Score/Points.text = str(points) if points >= 0 else ""

func _draw() -> void:
 if in_setup: return
 var center: Vector2 = $Portrait.get_rect().get_center()
 var radius := minf($Portrait.size.x, size.y) * 0.47
 draw_circle(center, radius, Color("2072ef"), true, -1, true)
 draw_arc(center, radius, -0.79, 4.12, 96, Art.GOLD, 5, true)
