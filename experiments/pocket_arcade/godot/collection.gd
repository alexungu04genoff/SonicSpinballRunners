extends Control

const DeckBuilder = preload("res://deck_builder.gd")
const INK := Color("0a162b")
const PAPER := Color("e6f1ff")
const GOLD := Color("ffda45")
const AQUA := Color("70e1ff")
const COVERS := ["7848d6", "175ebe", "dbcfa8", "502979", "353845", "209a83"]
const DESKS := ["bb7743", "164d66", "638d57", "865563"]
const KINDS := ["One per Buddy", "All copies", "Favorites", "In decks", "Full Art"]
const ORDERS := ["Latest finds", "Collector no.", "Name", "Energy"]
const FINISHES := ["All surfaces", "Standard", "Metallic", "Holographic", "Rainbow", "Secret"]
const TIERS := ["All rarities", "Common", "Rare", "Epic", "Legendary"]

var app
var prefs: Dictionary
var pages: Control
var groups := {}
var membership := {}
var search := ""
var spread := 0
var closed := false
var deck_editor
var decal_anchor := Vector2.ZERO
var dragging_decal := false


func setup(host):
	app = host
	size = Vector2(1440, 900)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if app.page == "decks":
		deck_editor = DeckBuilder.new()
		add_child(deck_editor)
		deck_editor.setup(self)
		return
	prefs = app.data.get("album", {}) if app.data.get("album") is Dictionary else {}
	app.data.album = prefs
	for c in app.data.cards:
		if not groups.has(c.id):
			groups[c.id] = []
		groups[c.id].append(c)
	for d in app.data.decks:
		for uid in d.refs:
			if not membership.has(uid):
				membership[uid] = []
			membership[uid].append(d.name)
	for key in ["cover", "desk", "set", "kind", "order", "finish", "rarity", "sleeve", "decal", "spread"]:
		if not prefs.get(key) is float and not prefs.get(key) is int:
			prefs[key] = 0
		prefs[key] = maxi(0, int(prefs[key]))
	closed = groups.is_empty()
	spread = int(prefs.get("spread", 0))
	build_desk()


func _draw():
	if not app or app.page != "binder":
		return
	var desk := Color(DESKS[prefs.desk % DESKS.size()])
	draw_rect(Rect2(0, 80, 1440, 820), desk)
	for i in range(160):
		var y := 80.0 + i * 5.2
		if prefs.desk % DESKS.size() == 0:
			var grain := PackedVector2Array()
			for j in range(49):
				grain.append(Vector2(j * 30, y + sin(i * 3.2 + j * 0.4) * 2.8))
			draw_polyline(grain, Color(0.35, 0.13, 0.02, 0.12), 1.6)
		elif i % 8 == 0:
			draw_line(Vector2(0,y), Vector2(1440,y), Color("ffffff18"))
			draw_line(Vector2(i*10,80), Vector2(i*10,900), Color("ffffff18"))
		if i % 28 == 0:
			draw_line(Vector2(0,y), Vector2(1440,y), Color("00000021"), 3)


func field(parent, x, y, w, items, selected, callback):
	return app.choose(parent, items, selected, x, y, w, 42, callback)


func entry(parent, x, y, w, hint, value, callback):
	var line := LineEdit.new()
	parent.add_child(line)
	line.position = Vector2(x, y)
	line.add_theme_font_size_override("font_size", 17)
	line.max_length = 36
	line.text = value
	line.placeholder_text = hint
	line.clear_button_enabled = true
	line.size = Vector2(w, 42)
	line.text_changed.connect(callback)
	return line


func glass(parent, x, y, w, h, color, radius = 8):
	var p = app.box(parent, x, y, w, h, color, radius)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func clear_layer(layer):
	for child in layer.get_children():
		layer.remove_child(child)
		child.queue_free()


func build_desk():
	glass(self, 35, 112, 294, 751, Color("21163660"), 24)
	glass(self, 29, 104, 294, 751, PAPER, 24)
	app.txt(self, "MY BINDER", 44, 120, 262, 45, 30, INK)
	var standard := 0
	for id in groups:
		if app.catalog[id].number <= 52:
			standard += 1
	for i in 2:
		var n = [standard, groups.size()][i]
		var total = [52, 100][i]
		app.txt(self, ["Standard", "Pilot"][i], 54, 177+i*49, 120, 26, 17, INK, false)
		app.txt(self, "%d / %d" % [n,total], 210, 177+i*49, 85, 26, 17, INK)
		glass(self, 54, 207+i*49, 238, 8, Color("d3cddd"), 4)
		if n:
			glass(self, 54, 207+i*49, 238.0*n/total, 8, Color("147e7d"), 4)
	app.txt(self, "%d physical copies" % app.data.cards.size(), 45, 270, 262, 26, 16, INK)
	entry(self, 53, 307, 245, "Buddy, no. or print ID", search, _search)
	var lists := [["Pilot • 100", "Standard • 52"], KINDS, ORDERS, FINISHES, TIERS]
	var keys := ["set", "kind", "order", "finish", "rarity"]
	for i in lists.size():
		var key = keys[i]
		prefs[key] = clampi(prefs[key], 0, lists[i].size()-1)
		field(self, 53, 359+i*49, 245, lists[i], prefs[key], _filter.bind(key))
	app.txt(self, "PERSONALIZE", 53, 611, 245, 30, 17, INK)
	for i in COVERS.size():
		app.btn(self, "•" if i == prefs.cover else "", 53+i*42, 646, 35, 34, _set_cover.bind(i), Color(COVERS[i]), 18)
	app.btn(self, "Desk", 53, 699, 115, 40, _cycle.bind("desk", DESKS.size()), AQUA, 16)
	app.btn(self, "Sleeves", 181, 699, 117, 40, _cycle.bind("sleeve", 3), AQUA, 16)
	app.btn(self, "Sticker", 53, 750, 115, 40, _cycle.bind("decal", 5), PAPER, 16)
	app.btn(self, "Cover", 181, 750, 117, 40, _toggle_cover, GOLD, 16)
	app.btn(self, "Booster packs", 53, 801, 245, 40, app.go.bind("packs"), GOLD, 17)
	pages = Control.new()
	add_child(pages)
	pages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	refresh()


func _filter(index, key):
	prefs[key] = index
	_search(search)
	app.persist()


func _search(text):
	search = text.strip_edges().to_lower()
	spread = 0
	closed = false
	refresh()


func _cycle(key, count):
	prefs[key] = (int(prefs[key])+1) % count
	if key == "decal":
		closed = true
	if key == "sleeve":
		closed = false
		app.toast(["Glossy sleeves", "Matte sleeves", "Dark sleeves"][prefs.sleeve])
	queue_redraw()
	refresh()
	app.persist()


func _set_cover(index):
	prefs.cover = index
	closed = true
	clear_layer(self)
	build_desk()
	app.persist()


func _toggle_cover():
	closed = not closed
	refresh()


func _turn(offset):
	spread += offset
	refresh()
	app.persist()


func shortcut(key):
	if key not in [KEY_PAGEUP, KEY_PAGEDOWN]:
		return
	var delta := 1 if key == KEY_PAGEDOWN else -1
	if deck_editor:
		deck_editor._turn(delta)
	elif closed:
		_toggle_cover()
	else:
		_turn(delta)


func _matches(c):
	var buddy = app.catalog[c.id]
	var text := "%s %s %03d %s" % [buddy.name, c.id, buddy.number, c.uid]
	if not search.is_empty() and not text.to_lower().contains(search):
		return false
	if prefs.finish and c.get("finish", "standard") != FINISHES[prefs.finish].to_lower():
		return false
	if prefs.rarity and buddy.rarity != TIERS[prefs.rarity]:
		return false
	match prefs.kind:
		2: return c.get("favorite", false)
		3: return membership.has(c.uid)
		4: return c.get("layout") == "full_art"
	return true


func _prints() -> Array:
	var result := []
	var used := {}
	var limit := 52 if prefs.set else 100
	for i in range(app.data.cards.size()-1, -1, -1):
		var c = app.data.cards[i]
		if app.catalog[c.id].number > limit or not _matches(c):
			continue
		if prefs.kind == 0:
			if used.has(c.id):
				continue
			used[c.id] = true
			for copy in groups[c.id]:
				if not _matches(copy):
					continue
				if copy.get("favorite", false):
					c = copy
				if copy.get("preferred", false):
					c = copy
					break
		result.append(c)
	if prefs.kind == 0 and not prefs.finish and not prefs.rarity and search.is_empty() and prefs.order in [0,1]:
		for id in app.catalog:
			if app.catalog[id].number <= limit and not used.has(id):
				result.append({"id":id})
	match prefs.order:
		1: result.sort_custom(func(a,b): return app.catalog[a.id].number < app.catalog[b.id].number)
		2: result.sort_custom(func(a,b): return app.catalog[a.id].name < app.catalog[b.id].name)
		3: result.sort_custom(func(a,b): return app.catalog[a.id].stats.cost < app.catalog[b.id].stats.cost)
	return result


func refresh():
	clear_layer(pages)
	var cover := Color(COVERS[prefs.cover % COVERS.size()])
	if closed:
		show_cover(cover)
		return
	var prints := _prints()
	var count := maxi(1, ceili(prints.size() / 18.0))
	spread = clampi(spread, 0, count-1)
	prefs.spread = spread
	glass(pages, 362, 119, 1046, 690, Color("21163683"), 27)
	glass(pages, 355, 107, 1046, 690, cover.darkened(0.35), 27)
	glass(pages, 355, 103, 1046, 690, cover, 27)
	for i in 4:
		glass(pages, 1394, 179+i*132, 26, 96, [GOLD, AQUA, Color("ff697b"), Color("73bafa")][i])
	for side in 2:
		var x := 371 + side*515
		var tint := Color("27334d") if prefs.sleeve == 2 else Color("c7d7f0")
		glass(pages, x, 122, 498, 660, tint.darkened(0.35), 12)
		glass(pages, x, 118, 498, 657, tint, 12)
		for j in 9:
			var index := spread*18 + side*9+j
			var card = prints[index] if index < prints.size() else {}
			_pocket(card, x+12+side*22+(j%3)*154, 127+int(j/3.0)*211)
		app.txt(pages, "POCKET  •  %02d" % (spread*2+side+1), x+159, 756, 180, 19, 13, Color("7487ab"))
	for i in 3:
		var y := 200+i*241
		glass(pages, 838, y-5, 23, 27, INK, 12)
		glass(pages, 894, y-5, 23, 27, INK, 12)
		glass(pages, 841, y, 72, 21, Color("606782"), 10)
		glass(pages, 841, y, 72, 14, Color("c3ccda"), 8)
		glass(pages, 845, y+1, 64, 5, Color.WHITE, 3)
	if prints.is_empty() or app.data.cards.is_empty():
		glass(pages, 546, 390, 653, 114, PAPER, 12)
		var hint := "Open a booster to start your collection." if app.data.cards.is_empty() else "No copies match these filters."
		app.txt(pages, hint, 555, 404, 635, 37, 22, INK)
		app.btn(pages, "Booster packs", 786, 449, 176, 42, app.go.bind("packs"), GOLD)
	app.btn(pages, "‹   Previous", 582, 817, 163, 53, _turn.bind(-1)).disabled = spread == 0
	glass(pages, 761, 817, 233, 53, INK, 15)
	app.txt(pages, "Spread %d / %d" % [spread+1, count], 761, 817, 233, 53, 19)
	app.btn(pages, "Next   ›", 1010, 817, 163, 53, _turn.bind(1)).disabled = spread+1 >= count


func _pocket(c, x, y):
	glass(pages, x, y, 150, 207, Color("ffffff43"), 7)
	glass(pages, x+2, y+2, 146, 202, Color("18285231"), 6)
	if c.has("uid"):
		app.card(pages, c, x+6, y+7, 138)
		if prefs.sleeve == 0:
			glass(pages, x+3, y+2, 144, 16, Color("ffffff36"), 3)
		var n: int = groups[c.id].size()
		if n > 1 and prefs.kind == 0:
			glass(pages, x+103, y+74, 44, 27, INK)
			app.txt(pages, "×%d" % n, x+103, y+74, 44, 27, 16)
		if c.get("favorite",false):
			glass(pages, x+1, y+3, 32, 29, GOLD)
			app.txt(pages, "★", x+1, y+3, 32, 29, 19, INK)
		var hit := Button.new()
		hit.flat = true
		hit.position = Vector2(x, y)
		hit.size = Vector2(150,207)
		hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		hit.tooltip_text = "%s  •  %s\n%s" % [app.catalog[c.id].name, c.uid, ", ".join(membership.get(c.uid, []))]
		hit.pressed.connect(app.inspect.bind(c.uid))
		pages.add_child(hit)
	elif c.has("id"):
		app.txt(pages, "%03d" % app.catalog[c.id].number, x, y+76, 150, 53, 27, Color("67749a"))
	glass(pages, x+2, y+1, 146, 4, Color("ffffff99"), 2)


func show_cover(color):
	glass(pages, 612, 122, 548, 687, Color("21163675"), 26)
	glass(pages, 598, 111, 548, 687, color.darkened(0.4), 26)
	glass(pages, 608, 104, 541, 684, color, 26)
	glass(pages, 624, 117, 25, 649, Color("ffffff48"), 12)
	glass(pages, 672, 146, 421, 117, INK, 21)
	app.txt(pages, "POCKET   •   ARCADE", 680, 155, 406, 31, 20, GOLD)
	app.txt(pages, "BUDDY BINDER", 676, 187, 412, 63, 40)
	glass(pages, 691, 284, 385, 383, color.lightened(0.5), 188)
	glass(pages, 706, 299, 355, 353, INK, 176)
	if not app.data.cards.is_empty():
		app.card(pages, app.data.cards.back(), 771, 318, 223)
	else:
		app.txt(pages, "★", 709, 313, 345, 328, 200, GOLD)
	glass(pages, 1098, 102, 27, 690, INK, 10)
	glass(pages, 1104, 102, 4, 690, Color("ffffff35"), 2)
	var lid := Button.new()
	lid.position = Vector2(606, 108)
	lid.size = Vector2(540, 675)
	lid.flat = true
	lid.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	lid.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	lid.pressed.connect(_toggle_cover)
	pages.add_child(lid)
	var mark = glass(pages, 971, 578, 102, 102, GOLD, 51)
	if typeof(prefs.get("decal_x")) in [TYPE_INT, TYPE_FLOAT] and typeof(prefs.get("decal_y")) in [TYPE_INT, TYPE_FLOAT]:
		mark.position = Vector2(prefs.decal_x, prefs.decal_y).clamp(Vector2(650,115), Vector2(994,672))
	mark.mouse_filter = Control.MOUSE_FILTER_STOP
	mark.mouse_default_cursor_shape = Control.CURSOR_DRAG
	mark.tooltip_text = "Drag the sticker anywhere on the cover."
	mark.gui_input.connect(_move_sticker.bind(mark))
	app.txt(mark, ["★", "♥", "×4", "01", "♦"][prefs.decal % 5], 1, 0, 100, 102, 43, INK)
	glass(pages, 696, 697, 376, 51, PAPER, 10)
	app.txt(pages, "%d / 100   •   SERIES 01" % groups.size(), 696, 697, 376, 51, 22, INK)
	app.btn(pages, "Open binder", 737, 820, 274, 55, _toggle_cover, GOLD, 22)


func _move_sticker(event, mark):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging_decal = event.pressed
		decal_anchor = event.position
		if not dragging_decal:
			prefs.decal_x = mark.position.x
			prefs.decal_y = mark.position.y
			app.persist()
	elif event is InputEventMouseMotion and dragging_decal:
		mark.position = (mark.position + event.position - decal_anchor).clamp(Vector2(650,115), Vector2(994,672))
