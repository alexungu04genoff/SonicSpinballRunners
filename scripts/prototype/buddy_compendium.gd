extends VBoxContainer
## A read-only view of the same portraits, tiers and effects used by the draft.
const Collection = preload("res://scripts/prototype/buddy_collection.gd")
const Catalog = Collection.Catalog
const Cards = preload("res://scripts/prototype/buddy_cards.gd")
const Art = preload("res://scripts/prototype/menu_style.gd")
const MUTED := Color("b8cce8")
const HINTS := {
 "challenge": "Challenge mode only.",
 "later_challenge": "Challenge mode with at least two Acts left, or Endless Challenge.",
 "last_ball_bumper": "Challenge mode with bumpers still ahead.",
 "enemy": "An upcoming Act has enemies.",
 "bumper": "An upcoming Act has bumpers.",
 "ring": "Can appear if a remaining Act has physical Rings.",
 "completion": "An upcoming Act awards a bonus for finishing a rack, bank, Spinner Goal or Lane Set.",
 "lane": "An upcoming Act has lanes that award points.",
 "switch": "An upcoming Act has scoring floor or wall switches.",
 "impact": "A Speed or Power runner with bumpers or enemies ahead.",
 "impact_targets": "An upcoming Act has bumpers or enemies.",
 "link": "An upcoming Act supports a Ring Link.",
 "spinner_tick": "An upcoming Act has a Spinner that awards points per tick.",
 "four_switches": "One board has four scoring switches. GateDash qualifies in the full rotation.",
 "ring_rack": "An upcoming Act has a scoring Bonus Rack. GateDash qualifies in the full rotation.",
 "loop": "An upcoming Act has a Loop that awards points.",
 "rail": "A rail and a combo builder share an upcoming board.",
 "drop_bank": "An upcoming Act has a scoring Drop Target Bank.",
 "spring": "An upcoming Act has a Spring.",
 "three_bumpers": "An upcoming board has at least three bumpers.",
 "spinner_goal": "An upcoming Act has a Spinner with a scoring goal.",
 "three_racks": "Three Bonus Racks remain, or one in Endless. GateDash qualifies in Endless.",
 "lane_set": "An upcoming Act awards a bonus for lighting every lane in a set.",
 "tier_four": "An upcoming Act supports a ×4 combo.",
 "switch_bank": "An upcoming Act has a scoring Switch Bank.",
 "max_enemy": "An upcoming board has enemies and supports a ×4 combo.",
 "score_chute": "An upcoming Act has a Score Chute.",
 "ring_bumper": "Rings and a bumper share an upcoming board.",
 "tier_two": "An upcoming Act supports a ×2 combo.",
 "ring_bumper_enemy": "Rings, bumpers and enemies share an upcoming board.",
 "future_pick": "Enough drafts remain to use an extra Buddy slot."
}

var book: Collection
var tabs: GridContainer
var spread: BoxContainer
var shelf: ScrollContainer
var grid: GridContainer
var detail: PanelContainer
var portrait: TextureRect
var frame: PanelContainer
var copy: VBoxContainer
var selected := ""
var numbers := {}
var tiles := {}
var filters := {}
var shown := Catalog.ENTRIES.size()
var compact := false

static func mark_new(image: TextureRect) -> void:
 var tag := Label.new()
 tag.name = "NewBuddy"
 tag.text = "NEW"
 tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
 tag.add_theme_color_override("font_color", Art.INK)
 tag.add_theme_font_size_override("font_size", 14)
 var patch := Cards.box(Art.GOLD, Color.TRANSPARENT, 0, 5)
 patch.content_margin_left = 6
 patch.content_margin_right = 6
 tag.add_theme_stylebox_override("normal", patch)
 image.add_child(tag)
 tag.position = Vector2(-4, -4)

func _line(parent: Control, text: String, height: int, tint := Color.WHITE) -> Label:
 var label := Label.new()
 label.text = text
 label.set_meta("point_size", height)
 label.add_theme_font_size_override("font_size", height)
 label.add_theme_color_override("font_color", tint)
 label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 parent.add_child(label)
 return label

func open(collection: Collection) -> void:
 if book: return
 book = collection
 name = "BuddyCompendium"
 add_theme_constant_override("separation", 14)
 _progress()
 if Catalog.pilot_enabled:
  _line(self, "Buddy Pilot · 100 Buddies · Collection progress stays in this playtest.", 16, Art.GOLD)
 if not book.error.is_empty(): _line(self, book.error, 17, Color("ffac73"))
 tabs = GridContainer.new()
 tabs.add_theme_constant_override("h_separation", 8)
 tabs.add_theme_constant_override("v_separation", 6)
 add_child(tabs)
 spread = BoxContainer.new()
 spread.add_theme_constant_override("separation", 18)
 add_child(spread)
 shelf = ScrollContainer.new()
 shelf.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 shelf.size_flags_horizontal = SIZE_EXPAND_FILL
 shelf.follow_focus = true
 spread.add_child(shelf)
 var margin := MarginContainer.new()
 for edge in ["top", "bottom", "left", "right"]: margin.add_theme_constant_override("margin_" + edge, 5)
 margin.size_flags_horizontal = SIZE_EXPAND_FILL
 shelf.add_child(margin)
 grid = GridContainer.new()
 grid.add_theme_constant_override("h_separation", 8)
 grid.add_theme_constant_override("v_separation", 8)
 margin.add_child(grid)
 _profile()
 var group := ButtonGroup.new()
 var tiers := Catalog.DRAW_WEIGHTS.keys()
 tiers.push_front("")
 for tier: String in tiers:
  var total := Catalog.ENTRIES.size()
  if not tier.is_empty():
   total = 0
   for id: String in Catalog.ENTRIES:
    if Catalog.gameplay_rarity(id) != tier: continue
    total += 1
    _tile(id, tier)
  var tab := Button.new()
  Art.group_choice(tab, group)
  var color: Color = Cards.COLORS.get(tier, Art.CYAN)
  tab.set_meta("count", "%d/%d" % [book.count(tier), total])
  tab.add_theme_font_size_override("font_size", 17)
  tab.add_theme_color_override("font_color", color)
  tab.add_theme_color_override("font_pressed_color", Art.INK)
  tab.add_theme_stylebox_override("normal", Cards.box(Color("1d3253")))
  tab.add_theme_stylebox_override("pressed", Cards.box(color))
  tab.add_theme_stylebox_override("hover_pressed", Cards.box(color.lightened(0.1)))
  tab.custom_minimum_size.y = 42
  tab.pressed.connect(_filter.bind(tier))
  filters[tier] = tab
  tabs.add_child(tab)
 Art.link_row(filters.values())
 filters[""].button_pressed = true
 resized.connect(_fit)
 get_viewport().size_changed.connect(_fit)
 _fit()
 _select(book.latest if tiles.has(book.latest) else tiles.keys()[0])
 shelf.ensure_control_visible.call_deferred(tiles[selected])

func _progress() -> void:
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation", 16)
 add_child(row)
 var fraction := book.completion()
 var caption := "%d / %d collected" % [book.count(), Catalog.ENTRIES.size()]
 var total := _line(row, caption if fraction < 1.0 else "Collection complete!", 21, Art.GOLD)
 total.autowrap_mode = TextServer.AUTOWRAP_OFF
 var progress := ProgressBar.new()
 progress.max_value = Catalog.ENTRIES.size()
 progress.value = book.count()
 progress.show_percentage = false
 progress.accessibility_name = caption
 progress.add_theme_stylebox_override("background", Cards.box(Color("243957")))
 progress.add_theme_stylebox_override("fill", Cards.box(Art.GOLD))
 progress.custom_minimum_size.y = 12
 progress.size_flags_horizontal = SIZE_EXPAND_FILL
 progress.size_flags_vertical = SIZE_SHRINK_CENTER
 row.add_child(progress)
 _line(row, "%d%%" % floori(100.0 * book.count() / Catalog.ENTRIES.size()), 21, Art.GOLD).autowrap_mode = TextServer.AUTOWRAP_OFF

func _tile(id: String, tier: String) -> void:
 var known := book.levels.has(id)
 var number := tiles.size() + 1
 numbers[id] = number
 var tile := Button.new()
 tiles[id] = tile
 tile.name = "Slot%02d" % number
 tile.size_flags_horizontal = SIZE_EXPAND_FILL
 tile.mouse_default_cursor_shape = CURSOR_POINTING_HAND
 var title: String = Catalog.ENTRIES[id].name if known else "Undiscovered"
 tile.accessibility_name = "No. %02d · %s · %s" % [number, title, tier]
 tile.tooltip_text = tile.accessibility_name
 var tint: Color = Cards.COLORS[tier]
 var base := tint.lerp(Color.WHITE, 0.62) if known else Color("203550")
 var border := tint if known else Color("334d6b")
 tile.toggle_mode = true
 tile.add_theme_stylebox_override("normal", Cards.box(base, border, 2))
 tile.add_theme_stylebox_override("hover", Cards.box(base.lightened(0.16), tint, 2))
 var selected_style := Cards.box(tint if known else Color("375577"), Art.GOLD, 3)
 tile.add_theme_stylebox_override("pressed", selected_style)
 tile.add_theme_stylebox_override("hover_pressed", selected_style)
 Cards.focus_frame(tile)
 tile.focus_entered.connect(_select.bind(id))
 tile.pressed.connect(_select.bind(id))
 grid.add_child(tile)
 var image := Art.icon(Cards.portrait_texture(Catalog.portrait_path(id)), Vector2.ZERO)
 image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 if not known: image.self_modulate = Color.BLACK
 tile.add_child(image)
 image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
 var label := _line(tile, "%02d" % number, 12, Art.INK if known else tint)
 label.autowrap_mode = TextServer.AUTOWRAP_OFF
 label.position = Vector2(5, 1)

func _fit() -> void:
 var narrow := size.x < 790
 var height := get_viewport_rect().size.y
 compact = narrow or height < 780
 spread.vertical = narrow
 for tier: String in filters:
  var title := "All" if tier.is_empty() else tier
  var tab: Button = filters[tier]
  tab.text = title + ("\n" if narrow else "   ") + str(tab.get_meta("count"))
  tab.add_theme_font_size_override("font_size", 13 if size.x < 510 else 17)
 tabs.columns = 3 if size.x < 396 else 5
 detail.custom_minimum_size.x = 0 if narrow else floorf(size.x * 0.35)
 var width := size.x if narrow else size.x - detail.custom_minimum_size.x - 18
 # Fit the roster on desktop and give smaller tiers larger portraits.
 grid.columns = mini(ceili(sqrt(shown * 1.35)), maxi(4, int((width - 10) / (60 if compact else 72))))
 var side := clampf(floorf((width - 10) / grid.columns) - 8, 46, 224)
 if narrow: side = minf(side, 52 if shown > grid.columns else 120)
 # Follow the visible reading order even across row breaks and the scroll boundary.
 var portraits := tiles.values().filter(func(tile): return tile.visible)
 Art.link_row(portraits + [detail])
 for i in portraits.size():
  var tile: Button = portraits[i]
  tile.custom_minimum_size.y = side
  tile.focus_neighbor_top = tile.get_path_to(portraits[i - grid.columns]) if i >= grid.columns else NodePath()
  tile.focus_neighbor_bottom = tile.get_path_to(portraits[i + grid.columns] if i + grid.columns < shown else detail)
 shelf.custom_minimum_size.y = side * 2 + 19 if narrow else clampf(height - 275, 330, 550)
 if narrow and shown <= grid.columns: shelf.custom_minimum_size.y = side + 10
 frame.custom_minimum_size.y = 86 if narrow else clampf(height * 0.24, 140, 236)
 copy.add_theme_constant_override("separation", 3 if compact else 6)
 for label: Label in copy.get_children(): _size_line(label)
 if not selected.is_empty() and tiles[selected].visible:
  _link_selection()
  shelf.ensure_control_visible.call_deferred(tiles[selected])

func _link_selection() -> void:
 var tile: Button = tiles[selected]
 detail.focus_neighbor_left = detail.get_path_to(tile)
 detail.focus_neighbor_top = detail.get_path_to(tile)
 for tab: Button in filters.values():
  tab.focus_neighbor_bottom = tab.get_path_to(tile) if tab.get_index() + tabs.columns >= tabs.get_child_count() else NodePath()

func _filter(tier: String) -> void:
 var first := ""
 var first_known := ""
 shown = 0
 for id: String in tiles:
  var tile: Button = tiles[id]
  tile.visible = tier.is_empty() or tier == Catalog.gameplay_rarity(id)
  if not tile.visible: continue
  shown += 1
  if first.is_empty(): first = id
  if first_known.is_empty() and book.levels.has(id): first_known = id
 _fit()
 if not tiles[selected].visible: _select(first if first_known.is_empty() else first_known)
 shelf.ensure_control_visible.call_deferred(tiles[selected])

func _profile() -> void:
 detail = PanelContainer.new()
 detail.size_flags_vertical = SIZE_SHRINK_BEGIN
 detail.focus_mode = FOCUS_ALL
 detail.accessibility_name = "Buddy details"
 detail.focus_entered.connect(func(): detail.get_theme_stylebox("panel").border_color = Color.WHITE)
 detail.focus_exited.connect(func(): detail.get_theme_stylebox("panel").border_color = Cards.COLORS[Catalog.gameplay_rarity(selected)])
 spread.add_child(detail)
 var stack := VBoxContainer.new()
 stack.add_theme_constant_override("separation", 12)
 detail.add_child(stack)
 frame = PanelContainer.new()
 stack.add_child(frame)
 portrait = Art.icon(null, Vector2.ZERO)
 portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 frame.add_child(portrait)
 copy = VBoxContainer.new()
 copy.add_theme_constant_override("separation", 6)
 stack.add_child(copy)

func _size_line(label: Label) -> void:
 var point_size: int = label.get_meta("point_size")
 if compact: point_size -= 5 if point_size >= 24 else 2
 label.add_theme_font_size_override("font_size", point_size)

func _select(id: String) -> void:
 tiles[id].set_pressed_no_signal(true)
 if id == selected: return
 if not selected.is_empty(): tiles[selected].set_pressed_no_signal(false)
 selected = id
 _link_selection()
 var info := Catalog.definition(id)
 var known := book.levels.has(id)
 var tint: Color = Cards.COLORS[info.rarity]
 var box := Cards.box(Color("152944"), tint, 2)
 box.set_content_margin_all(15)
 detail.add_theme_stylebox_override("panel", box)
 var mat := Cards.box(tint.lerp(Color.WHITE, 0.67) if known else Color("294567"))
 mat.set_content_margin_all(14)
 frame.add_theme_stylebox_override("panel", mat)
 portrait.texture = Cards.portrait_texture(info.art_path)
 portrait.self_modulate = Color.WHITE if known else Color.BLACK
 for node in copy.get_children(): node.free()
 _line(copy, "No. %02d    /    %s" % [numbers[id], info.rarity.to_upper()], 16, tint)
 var heading := _line(copy, info.name if known else "Undiscovered", 26)
 heading.theme_type_variation = &"RaceHeading"
 if not known:
  _line(copy, "Offers are random. Pick this Buddy in a draft to reveal its effects.", 18, MUTED)
  _line(copy, "DRAFT ELIGIBILITY", 16, Art.GOLD)
  _line(copy, _hint(id), 18)
 else:
  for index in info.max_level:
   var level := "LEVEL %d" % (index + 1)
   if info.consumable: level = "ONE-SHOT"
   elif info.extra_slots > 0: level = "SLOT EXPANSION"
   elif info.max_level > 1:
    level += "   ·   Reached" if book.levels[id] > index else "   ·   Upgrade"
   _line(copy, level, 16, Art.GOLD if book.levels[id] > index else MUTED)
   _line(copy, info.descriptions[index], 18)
 for label: Label in copy.get_children(): _size_line(label)

static func _hint(id: String) -> String:
 if id == "lock_on_cartridge": return "An equipped Buddy has an eligible fixed score bonus that costs no Balls."
 if id == "dreamcast": return "An equipped Buddy has an eligible fixed score bonus."
 return HINTS.get(Catalog.ENTRIES[id].get("requires", ""), "No specific Act features required.")
