extends RefCounted

## Each pictured Buddy is a starter with the named ability.
const ABILITIES := [
	["Bounce Boost", "orbot", "When this Buddy fires a Bumper shot, add 1 extra damage."],
	["Center", "chao", "Play this Buddy in the middle lane to give it 1 extra HP."],
	["Cover", "hero_chaos", "When played, shield each ally already next to this Buddy."],
	["Haste", "cyan_wisp", "This Buddy can fire on the turn you play it."],
	["Side", "froggy", "Fire from the left or right lane to deal 1 extra damage."],
	["Comeback", "wizard_chao", "Deal 1 extra damage while you have fewer Rings than your rival."],
	["Bounce Assist", "cheese", "When a teammate bounces a shot off this Buddy, add 1 extra damage."],
	["Rescue", "chip", "When played, restore 2 of your Rings, up to 12."],
	["Scout", "dreamcast", "When played, draw another card if your deck has one left."],
	["Shield", "cubot", "Start with a shield. It stops one whole shot, then breaks."],
	["Smash", "dark_chaos", "Deal 1 extra damage to a defending Buddy. No bonus against Rings."],
	["Face", "ricky", "Deal 1 extra damage when hitting your rival’s Rings."]
]

const TABLE := [
	["Rings", "12", "Start with 12. Take your rival’s last Ring to win."],
	["Energy", "ui_energy", "The blue crystal shows the card’s cost. Energy refills each turn."],
	["Attack", "ui_attack", "The spin symbol shows how much damage a shot deals before bonuses."],
	["Health", "ui_health", "The red heart shows how much damage a Buddy can still take."],
	["Ready", "GO", "This Buddy can fire once this turn. Pick it to see targets."],
	["Rest", "…", "This Buddy can still block and help bounce a Bumper shot. It can fire next turn."],
	["Straight", "↑", "Fire into the lane directly opposite your Buddy."],
	["Bumper", "+1", "Aim above a neighboring Buddy. The Ball bounces off them for 1 extra damage."],
	["Defender", "DEF", "A rival Buddy in the target lane takes the whole shot. No damage spills through."],
	["Open lane", "ui_target", "Aim at the crossed swords in an empty lane to take Rings directly."],
	["Knockout", "KO", "At zero HP a Buddy leaves the table. The next shot can hit the open lane."],
	["Round", "12", "One turn each. After 12 rounds, more Rings wins. Equal totals draw."]
]


static func show(app, back: Callable = Callable()) -> void:
	_page(app, back, true)


static func _page(app, back: Callable, abilities: bool) -> void:
	var panel = app.popup(1250, 782)
	app.txt(panel, "KEYWORDS", 38, 21, 390, 58, 38, app.GOLD, false)
	app.btn(panel, "Buddy abilities", 617, 23, 264, 55,
		_page.bind(app, back, true), app.MINT if abilities else app.BLUE, 21)
	app.btn(panel, "At the table", 895, 23, 259, 55,
		_page.bind(app, back, false), app.BLUE if abilities else app.MINT, 21)

	var entries := ABILITIES if abilities else TABLE
	for i in entries.size():
		var entry = entries[i]
		var x := 34 if i < 6 else 635
		var row = app.box(panel, x, 101 + (i % 6) * 96, 581, 88, app.BLUE, 15)
		var accent: Color = app.MINT if abilities else app.GOLD
		if abilities:
			app.box(row, 10, 10, 68, 68, app.PAPER, 34)
			app.portrait(row, entry[1], 15, 15, 58)
		elif entry[1].begins_with("ui_"):
			app.picture(row,entry[1],11,12,65,65)
		else:
			app.box(row, 12, 14, 62, 60, accent, 15)
			app.txt(row, entry[1], 12, 14, 62, 60, 22, app.INK)
		app.txt(row, entry[0], 91, 4, 475, 32, 24, accent, false)
		var description=app.txt(row, entry[2], 91, 31, 475, 56, 17, app.PAPER, false)
		description.add_theme_constant_override("line_spacing", -2)

	app.txt(panel, "Orbot bounces off Cheese  •  2 attack + 1 Bumper + 1 Bounce Boost + 1 Bounce Assist = 5 damage",
		40, 696, 943, 57, 18, app.PAPER, false)
	if back.is_valid():
		app.btn(panel, "‹   Back", 1005, 693, 210, 59, func():
			app.close_popup()
			back.call(), app.MINT, 22)
	else:
		app.btn(panel, "Done", 1005, 693, 210, 59, app.close_popup, app.MINT, 22)
