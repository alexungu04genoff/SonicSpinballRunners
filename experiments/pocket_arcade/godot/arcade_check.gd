extends SceneTree
# Run only through check-native.ps1, with isolated user storage and output.
var app
var visual=false
var output
var failed=false

func _initialize():
	output=OS.get_environment("POCKET_REVIEW")
	visual="--visual" in OS.get_cmdline_user_args()
	if output.is_empty() or not OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(output.replace("\\","/").to_lower()+"/"):
		printerr("Set APPDATA to a fresh folder inside POCKET_REVIEW.")
		quit(1)
		return
	if visual:
		for i in DisplayServer.get_screen_count(): print("Godot display ",i," at ",DisplayServer.screen_get_position(i))
		var screen = DisplayServer.window_get_current_screen()
		if screen==DisplayServer.get_primary_screen():
			printerr("Review disabled on primary display.")
			quit(1)
			return
	call_deferred("check")

func shot(label):
	await process_frame
	await process_frame
	if not visual: return
	await create_timer(.48).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join("native-"+label+".png"))

func expect(condition,detail):
	if not condition:
		failed=true
		push_error(detail)

func check():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	expect(app.data.lab and app.felix and app.catalog.size()==100,"Felix profile")
	await shot("home")
	app.go("lab")
	app.view.stock()
	expect(app.data.packs.size()==5,"Waiting pile")
	await shot("lab")
	app.view.lift("p2")
	await shot("sealed")
	var test=app.view
	test.create("p2")
	test.create("p2")
	test.create("p2")
	test.create("p2")
	expect(test.p.run.zones==30 and app.data.packs.size()==5,"Same secured pack")
	test.open_screen()
	await test.tear()
	expect(app.data.cards.is_empty(),"Unrevealed cards stay concealed")
	await app.view.reveal(2)
	await app.view.reveal(0)
	var contents=app.view.p.prints.duplicate(true)
	app.load_profile(true)
	app.go("open")
	expect(app.data.cards.size()==2 and app.active_pack=="p2" and app.view.p.revealed.size()==2,"Resume mid-open")
	expect(app.view.p.prints==contents,"Original prints after restore")
	await app.view.reveal(0)
	expect(app.data.cards.size()==2 and is_instance_valid(app.overlay),"Inspect without duplicating")
	app.close_popup()
	app.view.reveal_all()
	expect(app.data.cards.size()==5,"One complete pack")
	await shot("pulls")
	app.go("lab")
	var cfg=app.view.cfg
	cfg.merge({"controlled":true,"runner":"Cream","zones":30,"special":"Exceptional","roster":["cheese"]},true)
	app.view.desk()
	await shot("cheats")
	app.test_pack()
	await app.view.tear()
	await app.view.reveal(0)
	await shot("spotlight")
	app.view.reveal_all()
	await process_frame
	var click=InputEventMouseButton.new()
	click.button_index=MOUSE_BUTTON_RIGHT
	click.pressed=true
	click.position=Vector2(185,360)
	root.push_input(click,true)
	expect(app.resolve(app.active_pack+"-0").get("favorite",false),"Right-click favorite")
	var c=app.data.cards.back()
	expect(c.id=="cheese" and c.layout=="full_art","Controlled pack")
	app.inspect(c.uid)
	app.mark(c.uid,"favorite")
	app.mark(c.uid,"preferred")
	await shot("certificate")
	app.go("history","best")
	await process_frame
	app.go("lab")
	app.view.unlock(false)
	await shot("binder")
	app.go("decks")
	await shot("decks")
	app.go("battle","banks")
	app.view.chosen={"side":0,"lane":0}
	app.view.hovered={"side":1,"lane":1}
	app.view.update_hint()
	app.view.overlay.queue_redraw()
	await shot("battle")
	app.go("history")
	await shot("history")
	app.load_profile(false)
	expect(app.data.cards.is_empty() and app.data.packs.size()==1,"No sandbox spill")
	var run={"telemetry_format_version":6,"character":"cream","run_seed":809,"won":true,"mode":"challenge","acts":[],"buddy_drafts":[{"outcome":"picked","pick":{"id":"chip","level":1},"after_act":1}]}
	for i in 21: run.acts.append({"cleared":true})
	app.read_json(JSON.stringify(run),true)
	app.read_json(JSON.stringify(run),true)
	expect(app.data.packs.size()==2 and app.data.runs.size()==1,"Duplicate claim")
	app.load_profile(true)
	expect(app.data.cards.size()>=100 and app.resolve(c.uid).favorite,"Favorite persistence")
	app.data.mode="instant"
	app.data.settings={"zones":14,"controlled":false}
	app.go("lab")
	for i in 50:
		app.test_pack()
		await process_frame
	expect(app.data.cards.size()>=350 and app.data.packs.filter(func(pack):return pack.revealed.size()==5).size()>=50,"Fifty-pack endurance")
	var n=app.data.cards.size()
	app.load_profile(true)
	expect(app.data.cards.size()==n,"Endurance reload")
	app.go("home")
	app.feedback()
	await process_frame
	print("Pocket Arcade verification ", "FAILED" if failed else "passed", " / ", n, " native instances.")
	quit(int(failed))
