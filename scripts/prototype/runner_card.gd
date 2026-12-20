extends BoxContainer
## Shared runner artwork for selection and the final scoreboard.
const Art = preload("res://scripts/prototype/menu_style.gd")
const Preview = preload("res://scripts/prototype/runner_preview.gd")
var in_setup := false
var type_icon := Art.TypeIcon.new()
var preview: Preview

func _ready() -> void:
 $Details/Ability.add_child(type_icon)
 $Details/Ability.move_child(type_icon, 0)
 if DisplayServer.get_name() != "headless":
  preview = Preview.new()
  $Portrait.add_child(preview)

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
 if vertical:
  $Portrait.custom_minimum_size = Vector2(0, stage.size.y)
  custom_minimum_size = Vector2(stage.size.x, 0)
  position = stage.position
  _fit_title()
 else:
  custom_minimum_size = Vector2(0, 100 if compact else 125)
  $Portrait.custom_minimum_size = Vector2(custom_minimum_size.y, 0)
  $Details/RunnerName.add_theme_font_size_override("font_size", 28 if compact else 34)
 queue_redraw()

func _fit_title() -> void:
 var title: Label = $Details/RunnerName
 var width := custom_minimum_size.x
 var full := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
 var scale_to_fit := width * 0.76 / maxf(full, 1)
 title.add_theme_font_size_override("font_size", mini(clampi(int(width * 0.13), 32, 54), floori(54 * scale_to_fit)))
 reset_size.call_deferred()

func show_runner(id: String, points := -1) -> void:
 var definition: CharacterDefinition = CharacterSpecials.CHARACTERS[id]
 $Portrait.texture = Art.portrait(id)
 if preview: preview.select(id)
 $Details/RunnerName.text = definition.display_name.to_upper()
 if in_setup and vertical: _fit_title()
 $Details/Ability.visible = points < 0
 type_icon.show_type(definition.character_type)
 $Details/Ability/Name.text = definition.type_action.label()
 $Details/Team.text = definition.team_label
 $Details/Team.add_theme_color_override("font_color", Art.TEAM_COLORS.get(definition.team.id, Art.GOLD))
 $Details/Score.visible = points >= 0
 $Details/Score/Points.text = str(points) if points >= 0 else ""

func _draw() -> void:
 if in_setup: return
 var center: Vector2 = $Portrait.get_rect().get_center()
 var radius := minf($Portrait.size.x, size.y) * 0.47
 draw_circle(center, radius, Color("2072ef"), true, -1, true)
 draw_arc(center, radius, -0.79, 4.12, 96, Art.GOLD, 5, true)
