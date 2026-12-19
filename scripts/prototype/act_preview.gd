extends PanelContainer
## A read-only view of the authored table. Only the inspected Act is loaded.
const Art = preload("res://scripts/prototype/menu_style.gd")
const Document = preload("res://scripts/act_editor/act_geometry.gd")
const Objects = preload("res://scripts/act_editor/gameplay_preview.gd")
var path := ""
var document: Resource
var layout := BoxContainer.new()
var map := Control.new()
var title := Label.new()
var difficulty := Label.new()
var description := Label.new()

func _init() -> void:
 name = "ActPreview"
 var style := StyleBoxFlat.new()
 style.bg_color = Color("122440")
 style.set_corner_radius_all(14)
 style.set_content_margin_all(18)
 add_theme_stylebox_override("panel", style)
 add_child(layout)
 layout.add_theme_constant_override("separation", 14)
 layout.alignment = BoxContainer.ALIGNMENT_CENTER
 layout.add_child(map)
 map.mouse_filter = MOUSE_FILTER_IGNORE
 map.clip_contents = true
 map.draw.connect(_draw_board)
 map.resized.connect(map.queue_redraw)
 var copy := VBoxContainer.new()
 copy.size_flags_horizontal = SIZE_EXPAND_FILL
 copy.alignment = BoxContainer.ALIGNMENT_CENTER
 copy.add_theme_constant_override("separation", 6)
 layout.add_child(copy)
 var heading := HBoxContainer.new()
 copy.add_child(heading)
 heading.add_child(title)
 title.size_flags_horizontal = SIZE_EXPAND_FILL
 title.theme_type_variation = &"RaceHeading"
 title.add_theme_font_size_override("font_size", 22)
 title.add_theme_color_override("font_color", Art.GOLD)
 title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 heading.add_child(difficulty)
 difficulty.add_theme_font_size_override("font_size", 16)
 difficulty.add_theme_color_override("font_color", Art.CYAN)
 difficulty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
 copy.add_child(description)
 description.add_theme_color_override("font_color", Color("d3e2fb"))
 description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func fit(width: float, height: float) -> void:
 layout.vertical = width >= 760
 custom_minimum_size.x = clampf(width * 0.37, 290, 420) if layout.vertical else 0.0
 var side := 88.0 if width < 550 else 112.0
 # Keep the board and instructions together on taller screens.
 var map_height := clampf(height - 390, 96, custom_minimum_size.x - 16) if layout.vertical else side
 map.custom_minimum_size = Vector2(0 if layout.vertical else side, map_height)
 title.add_theme_font_size_override("font_size", 18 if width < 550 else 22)
 description.add_theme_font_size_override("font_size", 14 if width < 550 else 16)
 var compact := not layout.vertical or height < 620
 description.max_lines_visible = 4 if compact else -1
 description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if compact else TextServer.OVERRUN_NO_TRIMMING
 visible = (layout.vertical or height >= 550) and width >= 385

func inspect(next: String) -> void:
 if path == next and document != null: return
 path = next
 title.text = path.get_file().get_basename().to_upper()
 title.tooltip_text = title.text
 document = Document.load_document(path).document if ResourceLoader.exists(path) else null
 difficulty.text = document.difficulty_label() if document else ""
 description.text = "Preview unavailable." if document == null else document.design_thesis.strip_edges()
 description.tooltip_text = description.text
 description.visible = not description.text.is_empty()
 map.queue_redraw()

func _draw_board() -> void:
 if not document: return
 var extent: Vector2 = document.terrain_bounds().size
 var space := map.size - Vector2.ONE * 16
 var zoom := minf(space.x / extent.x, space.y / extent.y)
 if zoom <= 0.0: return
 var origin := (map.size - extent * zoom) * 0.5
 var bounds := Rect2(origin, extent * zoom)
 map.draw_rect(bounds, Art.INK)
 for placement: Dictionary in document.placements:
  var at: Vector2 = Document.SHAPES.placement_position(placement)
  var points := Document.SHAPES.transformed_points(placement)
  for i in points.size():
   points[i] = origin + (at + points[i]) * document.cell_size * zoom
  if Document.SHAPES.definition_for_placement(placement).closed:
   if not Geometry2D.triangulate_polygon(points).is_empty():
    map.draw_colored_polygon(points, Color("234779"))
   points.append(points[0])
  map.draw_polyline(points, Color("538fcb"), 1.5, true)
 for trail: Dictionary in document.ring_trails:
  for point in Document.RINGS.positions(trail):
   map.draw_circle(origin + point * zoom, maxf(1.6, 5 * zoom), Art.GOLD, true, -1, true)
 for item: Dictionary in document.gameplay_objects:
  Objects.draw_object(map, item, origin + item.position * zoom, zoom, document.cell_size, false, false, false)
 var goal: Vector2 = origin + document.goal_center() * zoom
 map.draw_arc(goal, maxf(4, document.goal_diameter_cells * document.cell_size * zoom * 0.5), 0, TAU, 48, Art.GOLD, 3, true)
 map.draw_rect(bounds, Color("4978ac"), false, 1.5, true)
