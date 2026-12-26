extends SceneTree
## Run outside the package with --main-pack in an isolated Windows profile.
## Compare the shipped scenes against the source atmosphere catalogues.
var app
var failed := false
var total_looks := 0

func _initialize():
	var review := OS.get_environment("POCKET_REVIEW").replace("\\", "/").to_lower()
	var profile := OS.get_user_data_dir().replace("\\", "/").to_lower()
	if review.is_empty() or not profile.begins_with(review + "/") or FileAccess.file_exists("user://sandbox.json"):
		push_error("A clean profile under POCKET_REVIEW is required.")
		quit(1)
		return
	create_timer(260).timeout.connect(func(): push_error("Workshop verification timeout"); quit(1))
	check.call_deferred()

func expect(condition, label):
	if not condition:
		push_error(label)
		failed = true

func check():
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	expect(app.page == "home" and app.data.lab and not app.guest, "Boot into the sandbox without a tutorial gate")
	expect(app.nav.find_children("*", "Button", true, false).any(func(b): return b.text == "Playtest Data"), "Playtest data button")
	for path in ["playtest.gd", "arcade_check.gd", "guest.txt", "addons/playtest_export/plugin.gd", "addons/playtest_export/Skyline.manifest"]:
		expect(not FileAccess.file_exists("res://" + path), "Unexpected packaged file " + path)
	expect(app.catalog.size() == 100 and app.asset("emerl") != null, "100 Buddies and Emerl")
	for id in app.catalog:
		expect(FileAccess.file_exists("res://art/%s.png" % id) and app.asset(id) != null, "Missing portrait " + id)
	await check_pointer()
	check_sandbox()
	await check_scenery()
	if not failed:
		print("Felix Bumper verification passed / 100 portraits + Emerl / 16 environments / %d atmospheres" % total_looks)
	quit(int(failed))

func tap(at: Vector2):
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = root.get_final_transform() * at
		event.global_position = event.position
		root.push_input(event, false)
	await process_frame
	await process_frame

func check_pointer():
	# Inject raw window-space taps, including the Retina letterbox offset.
	# This validates the scale transform; physical trackpad behavior needs a Mac.
	for size in [Vector2i(1280, 800), Vector2i(2560, 1600), Vector2i(3024, 1964), Vector2i(3456, 2234)]:
		root.size = size
		app.go("home")
		await process_frame
		await tap(Vector2(1055, 368))
		expect(app.page == "battle" and app.scenario.is_empty(), "Start match at " + str(size))
		var table = app.view
		var hand = table.game.players[0].hand
		var index = hand.find_custom(func(id): return app.catalog[id].stats.cost == 1)
		await tap(table.hand_rect(index).get_center())
		await tap(table.lane_rect(0, 1).get_center())
		expect(hand.size() == 3 and table.game.players[0].board[1] != null, "Tap to place at " + str(size))
	app.go("home")

func check_sandbox():
	app.play_match()
	expect(app.page == "battle" and app.scenario.is_empty() and app.view.RIVAL == "Emerl", "Instant match versus Emerl")
	app.go("battle", "tutorial")
	expect(app.view.game.players[1].rings == 7, "Workshop lesson")
	for style in ["casual", "aggressive", "defensive", "trickster"]:
		app.data.rival = style
		app.play_match()
		expect(app.view.game.players.size() == 2, "Emerl style " + style)
	for scenario in ["banks", "shield", "try:cheese"]:
		app.go("battle", scenario)
		expect(app.view.game.players[0].energy == 5, "Battle cheat " + scenario)
	app.go("lab")
	app.view.unlock(false)
	expect(app.page == "binder" and app.view.groups.size() == 100, "Unlock all 100 and inspect binder")
	app.go("decks")
	var editor = app.view.deck_editor
	editor.copy_deck()
	editor.save_button.pressed.emit()
	expect(app.data.decks.size() == 1 and app.deck_ids().size() == 12, "Save a custom deck")
	app.go("lab")
	app.data.mode = "instant"
	for finish in app.FINISHES:
		app.data.settings.merge({"controlled":true, "rarity":"Legendary", "finish":finish, "layout":"full_art"}, true)
		app.test_pack()
		expect(app.view.p.revealed.size() == 5, "Open a controlled pack")
		for card in app.view.p.prints:
			expect(app.catalog[card.id].rarity == "Legendary" and card.finish == finish and card.layout == "full_art", "Force rarity and finish " + finish)
	app.bonus_pack(false)
	expect(app.view.p.prints.all(func(c): return c.finish == "holographic"), "Holographic pack")
	app.bonus_pack(true)
	expect(app.view.p.prints.filter(func(c): return c.finish == "rainbow").size() == 4 and app.view.p.prints.any(func(c): return c.finish == "secret"), "Jackpot pack")
	app.data.feedback = {"notes":"Verification"}
	expect(app.persist(), "Save profile")
	app.load_profile(true)
	expect(app.data.cards.size() == 135 and app.data.decks.size() == 1 and app.data.feedback.notes == "Verification", "Restore cards, decks and feedback")
	app.go("home")

func check_scenery():
	var sky = app.match_skyline()
	expect(sky != null and sky.Zones.IDS.size() == 16, "Embedded Skyline")
	var source := OS.get_environment("POCKET_SOURCE").path_join("data/atmospheres")
	for zone in sky.Zones.IDS:
		var config := ConfigFile.new()
		expect(config.load(source.path_join(zone + ".cfg")) == OK, "Atmosphere source " + zone)
		var expected := []
		for id in config.get_sections():
			if config.get_value(id, "name", "").ends_with(" · Authored"):
				expected.append(id)
		var board = load("res://skyline/%s.scn" % zone).instantiate()
		var looks: Array = board.get_meta("looks")
		board.free()
		expect(not expected.is_empty() and looks.size() == expected.size(), "Atmosphere count " + zone)
		for i in looks.size():
			var id = looks[i].id
			expect(id in expected, "Unexpected atmosphere " + zone + "/" + id)
			expected.erase(id)
			var view = sky.new()
			root.add_child(view)
			view.show_zone(zone, i == 0, false, i)
			await view.board_ready
			expect(view.camera and view.variant == id and view.ledge, "Mount board " + zone + "/" + id)
			if i == 0:
				expect(view.ledge.has_node("BigTheCat"), "Froggy cameo " + zone)
			view.queue_free()
			await process_frame
			total_looks += 1
		print("Checked ", zone, " / ", looks.size(), " atmospheres")
