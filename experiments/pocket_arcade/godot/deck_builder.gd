extends Control

const INK := Color("0a162b")
const PAPER := Color("e6f1ff")
const GOLD := Color("ffda45")
const AQUA := Color("70e1ff")
const LIMIT := 15

# Only the binder or a loan ticket can supply a card. Drop targets receive
# the instance ID, so two copies of one Buddy can occupy different slots.
class CardTarget:
	extends Button
	var editor
	var uid := ""
	var slot := -1

	func _get_drag_data(_at_position):
		if slot >= 0 or uid in editor.refs:
			return null
		var preview := Control.new()
		editor.app.card(preview, editor.copies[uid], -60, -84, 120)
		set_drag_preview(preview)
		return uid

	func _can_drop_data(_at_position, data):
		return slot >= 0 and data is String and editor.copies.has(data) and not data in editor.refs

	func _drop_data(_at_position, data):
		editor.put(data, slot)

	func _gui_input(event):
		if uid.is_empty():
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			editor.app.inspect(uid)
			accept_event()
		elif event is InputEventKey and event.pressed and event.keycode == KEY_I:
			editor.app.inspect(uid)
			accept_event()


var ui
var app
var copies := {}
var refs := []
var pending := ""
var index := 0
var changed := false
var picker: OptionButton
var title: LineEdit
var tip: Label
var shelf: Control
var slots: Control
var save_button: Button
var play_button: Button
var query := ""
var filters := [0,0,0,0]
var skills := ["All abilities"]
var types := ["All Types", "Speed", "Fly", "Power"]
var sheet := 0


func setup(host):
	ui = host
	app = ui.app
	size = Vector2(1440,900)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(app.data.cards.size()-1, -1, -1):
		var copy = app.data.cards[i]
		copies[copy.uid] = copy
	for id in app.catalog.keys() if app.data.lab else app.loaners:
		var uid = "loan-" + id
		copies[uid] = app.resolve(uid)
	for buddy in app.catalog.values():
		if not skills.has(buddy.stats.ability):
			skills.append(buddy.stats.ability)
	app.txt(self, "MY DECKS", 35, 101, 209, 58, 34, GOLD, false)
	picker = ui.field(self, 254, 109, 409, ["Choose a deck"], 0, select_deck)
	app.btn(self, "New deck", 679, 108, 141, 45, new_deck, AQUA)
	app.btn(self, "Make copy", 835, 108, 145, 45, copy_deck, PAPER)
	app.txt(self, "Drag to a slot   •   Right-click to inspect", 995, 104, 418, 50, 18)
	ui.glass(self, 30, 176, 810, 696, PAPER, 20)
	ui.glass(self, 861, 176, 548, 696, PAPER, 20)
	ui.entry(self, 48, 194, 187, "Find a Buddy", "", _find)
	var options := [["All cards", "Owned", "Loaners"], ["All costs", 1, 2, 3, 4, 5], types, skills]
	for i in options.size():
		ui.field(self, [245,379,504,641][i], 194, [123,115,126,180][i], options[i], 0, _filter.bind(i))
	title = ui.entry(self, 885, 194, 496, "Deck name", "", _rename)
	tip = app.txt(self, "", 880, 239, 510, 45, 16, INK)
	save_button = app.btn(self, "Save deck", 885, 794, 219, 55, _commit.bind(false), AQUA)
	play_button = app.btn(self, "Play now", 1119, 794, 262, 55, _commit.bind(true), GOLD, 21)
	shelf = Control.new()
	slots = Control.new()
	add_child(shelf)
	add_child(slots)
	select_deck(app.data.selected)


func select_deck(i):
	var decks = app.decks()
	if i < 0 or i >= decks.size():
		return
	index = i
	refs = decks[index].refs.duplicate()
	title.text = decks[index].name
	pending = ""
	changed = false
	_update_picker()
	draw_lists()


func _update_picker():
	picker.clear()
	for deck in app.decks():
		var starter = picker.item_count < app.starters.size()
		picker.add_item(("Starter  •  " if starter else "") + deck.name)
	if index < 0:
		picker.add_item("Unsaved deck")
		picker.select(picker.item_count-1)
	else:
		picker.select(index)


func new_deck():
	refs = []
	title.text = "New deck"
	_draft()


func copy_deck():
	title.text = title.text.left(29) + " • Copy"
	_draft()


func _draft():
	index = -1
	changed = true
	pending = ""
	_update_picker()
	draw_lists()
	title.grab_focus()
	title.select_all()


func _rename(_text):
	changed = true
	_validate()


func _find(text):
	query = text.strip_edges().to_lower()
	sheet = 0
	draw_shelf()


func _filter(choice, field):
	filters[field] = choice
	sheet = 0
	draw_shelf()


func _turn(offset):
	sheet += offset
	draw_shelf()


func _matches(uid):
	var b = app.catalog[copies[uid].id]
	var stats = b.stats
	if filters[0] and uid.begins_with("loan-") != (filters[0] == 2):
		return false
	if filters[1] and filters[1] != stats.cost:
		return false
	if filters[2] and types[filters[2]] != stats.type:
		return false
	if filters[3] and skills[filters[3]] != stats.ability:
		return false
	return query.is_empty() or ("%s %s %03d %s" % [b.name, b.id, b.number, uid]).to_lower().contains(query)


func _target(parent, uid, slot, x, y, w, h):
	var button := CardTarget.new()
	button.editor = self
	button.uid = uid
	button.slot = slot
	button.flat = true
	button.position = Vector2(x,y)
	button.size = Vector2(w,h)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if not uid.is_empty():
		var c = copies[uid]
		var buddy = app.catalog[c.id]
		button.tooltip_text = "%s  •  %s\n%s  •  %s\n%s" % [buddy.name, uid, buddy.stats.type, buddy.stats.ability, buddy.stats.text]
	button.pressed.connect(_click.bind(uid, slot))
	parent.add_child(button)


func _click(uid, slot):
	if slot >= 0 and not pending.is_empty():
		put(pending, slot)
	elif uid in refs:
		refs.erase(uid)
		_edit()
	elif not uid.is_empty():
		if uid == pending:
			pending = ""
			draw_lists()
		elif refs.size() < 12:
			put(uid, refs.size())
		else:
			pending = uid
			draw_lists()


func put(uid, slot):
	if not copies.has(uid) or uid in refs or slot < 0 or slot >= 12:
		return
	if slot < refs.size():
		refs[slot] = uid
	else:
		refs.append(uid)
	_edit()


func _edit():
	if index >= 0 and index < app.starters.size() and title.text == app.starters[index].name:
		title.text = title.text.left(29) + " • Copy"
	pending = ""
	changed = true
	draw_lists()


func draw_shelf():
	ui.clear_layer(shelf)
	var list := copies.keys().filter(_matches)
	var count := maxi(1, ceili(list.size()/float(LIMIT)))
	sheet = clampi(sheet, 0, count-1)
	app.txt(shelf, "%d matching cards    •    Page %d / %d" % [list.size(),sheet+1,count], 51, 248, 445, 38, 17, INK, false)
	app.btn(shelf, "‹   Previous", 584, 247, 123, 38, _turn.bind(-1), PAPER, 15).disabled = sheet == 0
	app.btn(shelf, "Next   ›", 719, 247, 102, 38, _turn.bind(1), PAPER, 15).disabled = sheet+1 >= count
	if list.is_empty():
		app.txt(shelf, "No matches. Try a different filter.", 62, 491, 732, 45, 23, INK)
	for i in mini(list.size()-sheet*LIMIT, LIMIT):
		var uid = list[sheet*LIMIT+i]
		var card = copies[uid]
		var stats = app.catalog[card.id].stats
		var x := 47+(i%5)*156
		var y := 296+int(i/5.0)*188
		var fill := GOLD if uid == pending else AQUA if uid in refs else Color("e6dfc9")
		ui.glass(shelf, x, y, 147, 181, fill)
		app.card(shelf, card, x+20, y+5, 107)
		var caption = "%d/%d  %s" % [stats.atk, stats.hp, stats.ability]
		app.txt(shelf, caption, x+2, y+154, 143, 25, 14, INK)
		ui.glass(shelf, x+2, y+2, 30, 30, INK, 15)
		app.txt(shelf, str(int(stats.cost)), x+2, y+2, 30, 30, 17, AQUA)
		if uid in refs or not uid.begins_with("loan-"):
			ui.glass(shelf, x+115, y+3, 29, 27, GOLD)
			app.txt(shelf, "✓" if uid in refs else "★", x+115, y+3, 29, 27, 16, INK)
		_target(shelf, uid, -1, x, y, 147, 181)


func draw_lists():
	draw_shelf()
	ui.clear_layer(slots)
	var curve := [0,0,0,0,0]
	var team := [0,0,0]
	for i in 12:
		var x := 885+(i%2)*253
		var y := 285+int(i/2.0)*68
		var uid = refs[i] if i < refs.size() else ""
		ui.glass(slots, x, y, 244, 61, INK if pending.is_empty() else Color("29556e"))
		if not copies.has(uid):
			app.txt(slots, "+     Slot %02d" % (i+1), x, y, 244, 61, 17, Color("97b5cc"))
		else:
			var b = app.catalog[copies[uid].id]
			var d = b.stats
			curve[int(d.cost)-1] += 1
			team[types.find(d.type)-1] += 1
			app.portrait(slots, b.id, x+4, y+6, 48)
			var label = app.txt(slots, b.name, x+58, y+4, 157, 26, 16, PAPER, false)
			label.clip_text = true
			label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			app.txt(slots, "%d E  •  %d/%d  •  %s" % [d.cost,d.atk,d.hp,d.ability], x+58, y+31, 170, 24, 14, AQUA, false)
			app.txt(slots, "×" if pending.is_empty() else "↔", x+212, y+4, 28, 26, 17, GOLD)
		_target(slots, uid, i, x, y, 244, 61)
	app.txt(slots, "%d / 12    •    Speed %d    Fly %d    Power %d" % [refs.size(),team[0],team[1],team[2]], 882, 696, 502, 32, 18, INK)
	for i in 5:
		ui.glass(slots, 886+i*100, 737, 95, 37, Color("c9e6d9"))
		app.txt(slots, "%d E  × %d" % [i+1,curve[i]], 886+i*100, 737, 95, 37, 16, INK)
	_validate()


func _validate():
	var seen := {}
	for uid in refs:
		if copies.has(uid):
			seen[uid] = true
	var legal := seen.size() == 12 and refs.size() == 12 and not title.text.strip_edges().is_empty()
	save_button.disabled = not legal
	play_button.disabled = not legal
	play_button.text = "Save & play" if changed else "Play now"
	save_button.text = "Save deck" if changed else "Select deck"
	if not pending.is_empty():
		tip.text = "Choose a slot for " + app.catalog[copies[pending].id].name + "."
	elif title.text.strip_edges().is_empty():
		tip.text = "Name this deck to save it."
	elif not legal:
		tip.text = "Add %d more. Each copy can be used once." % (12-seen.size())
	elif not changed and index >= 0 and index < app.starters.size():
		tip.text = app.starters[index].description
	else:
		tip.text = "Ready to play. Select a slot to remove its card."


func _commit(play):
	_validate()
	if save_button.disabled:
		return
	if changed:
		var deck := {"name":title.text.strip_edges(), "refs":refs.duplicate()}
		if index < app.starters.size():
			index = app.starters.size()+app.data.decks.size()
			app.data.decks.append(deck)
		else:
			app.data.decks[index-app.starters.size()] = deck
	app.data.selected = index
	if not app.persist():
		return
	if play:
		app.go("battle")
	else:
		select_deck(index)
		app.toast("Deck selected.")
