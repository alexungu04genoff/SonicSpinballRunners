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
	if app.page=="battle" and app.view.scenery and not app.view.scenery.camera:
		await app.view.scenery.board_ready
	await create_timer(.48).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(output.path_join("native-"+label+".png"))

func expect(condition,detail):
	if not condition:
		failed=true
		push_error(detail)

func mouse_button(at: Vector2,pressed: bool):
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_LEFT
	event.position=at
	event.global_position=at
	event.pressed=pressed
	root.push_input(event,true)

func tap(at: Vector2):
	mouse_button(at,true)
	mouse_button(at,false)
	await process_frame
	await process_frame

func point_at(at: Vector2):
	var motion=InputEventMouseMotion.new()
	motion.position=at
	motion.global_position=at
	root.push_input(motion,true)

func check_prints():
	var stage=app.box(app,0,0,1440,900,app.INK,0)
	stage.z_index=52
	var scenes={}
	for buddy in app.catalog.values():
		var loan=app.resolve("loan-"+buddy.id)
		var key=buddy.design.setting+"/"+buddy.design.motif
		expect(not scenes.has(key),"Duplicate Buddy illustration: "+key)
		scenes[key]=true
		expect(loan.family==buddy.design.family and app.FAMILIES.has(loan.family),"Loan edition for "+buddy.id)
	expect(scenes.size()==100,"Every Buddy needs art direction")
	# Pre-update copies can share an edition. The scenery must follow the subject.
	for id in ["rc_helicopter","birdie","merlina"]:
		var saved={"id":id,"family":"coast","layout":"regular","finish":"standard"}
		var face=app.card(stage,saved,0,0,245)
		var setting={"rc_helicopter":"airfield","birdie":"meadow","merlina":"castle"}[id]
		expect(face.scenery.design.setting==setting and face.film==null and saved.family=="coast","Original print and Buddy scenery for "+id)
		face.free()
	var colors=["72f6b6","59d8ff","e29cff","ffda4e","ffda4e"]
	for i in 5:
		var stock=app.resolve("loan-"+["cheese","wizard_chao","chip","king_arthur","merlina"][i])
		var regular_height=0.0
		for row in 2:
			if row:
				stock=stock.duplicate()
				stock.finish=["holographic","metallic","rainbow","secret","holographic"][i]
				stock.layout="full_art"
			var card=app.card(stage,stock,28+i*280,44+435*row,260)
			card.set_process(false)
			expect(card.scenery.design==app.catalog[stock.id].design,"Finish preserves scenery")
			if row:
				expect(card.film!=null and card.portrait.size.y>regular_height,"Full Art framing and foil")
			else:
				regular_height=card.portrait.size.y
				expect(card.film==null,"Standard rarity treatment must leave foil off")
			expect(card.border.get_theme_stylebox("panel").bg_color==Color(colors[i]),"Rarity stays visible across finishes")
	await shot("card-art")
	var hidden=app.card(stage,{"back":true},0,0,245)
	expect(hidden.border==null and hidden.portrait==null and hidden.scenery==null and hidden.film==null,"Unrevealed cards give no rarity or finish hints")
	stage.queue_free()

func check_battle_print(preferred,uid):
	# A starter can show an owned foil. A custom deck keeps its chosen print.
	app.go("battle","banks")
	var table=app.view
	expect(table.board_refs[1]==preferred and table.on_table[1].film!=null,"Starter uses the binder display print")
	expect(table.slot_icons[4].key=="ui_target","Open opponent lane uses the attack icon")
	var refs=app.decks()[0].refs.duplicate()
	refs[refs.find("loan-cheese")]=uid
	app.data.decks.append({"name":"Foil test","refs":refs})
	app.data.selected=app.starters.size()
	var reduced=app.data.reduced
	app.data.reduced=true
	app.go("battle","try:cheese")
	if visual:
		await shot("still-table")
		var sky = app.view.scenery
		expect(sky != null and not sky.can_process() and sky.output.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Reduced motion holds the board")
	var still=app.view.hand_cards[0]
	still.highlight(true)
	expect(still.film!=null and not still.is_processing(),"Reduced motion keeps a static foil")
	app.data.reduced=reduced
	app.go("battle","try:cheese")
	table=app.view
	var card=table.hand_cards[0]
	expect(card.face.get_theme_stylebox("panel").bg_color==Color("72f6b6"),"Foil in hand keeps its Common border")
	expect(table.hand_refs[0]==uid and card.film!=null,"Hand shows the chosen foil")
	expect(table.slot_icons[1].key=="ui_add","Friendly lane uses the plus icon")
	var orbot=table.on_table[0]
	expect(orbot.backdrop.get_theme_stylebox("panel").bg_color.is_equal_approx(Color(app.catalog.orbot.accent)),"Orbot retains his own color")
	expect(card.backdrop.get_theme_stylebox("panel").bg_color.is_equal_approx(Color(app.catalog.cheese.accent)),"Cheese retains his own color under the foil")
	var face_transform=card.face.get_global_transform()
	var portrait_transform=card.portrait.get_global_transform()
	var stat_positions=table.detail_stats.map(func(n):return n.get_parent().global_position)
	expect(table.details.visible and table.detail_stats.all(func(n):return n.text.is_empty()),"Idle stat row shows the symbols without numbers")
	var center=table.hand_rect(0).get_center()
	point_at(center)
	point_at(center+Vector2(45,-25))
	await shot("foil-hand")
	expect(card.highlighted and table.detail_finish.text==app.finish_name(app.resolve(uid)),"Hover identifies the finish")
	expect(card.face.get_global_transform()==face_transform and card.portrait.get_global_transform()==portrait_transform,"Hover leaves the entire printed face stationary")
	expect(table.detail_stats.map(func(n):return n.get_parent().global_position)==stat_positions and table.detail_stats.all(func(n):return not n.text.is_empty()),"Hover fills the same stat row in place")
	if visual and root.has_focus() and not reduced:
		expect(card.lift>.5 and card.tilt.x>.3 and card.film.get_shader_parameter("lamp").x>.3,"Hover raises the shadow and tracks foil light across the face")
	var grip=center+Vector2(45,-25)
	mouse_button(grip,true)
	point_at(grip+Vector2(2,1))
	expect(card.face.get_global_transform()==face_transform,"Tiny hand movements during clicks leave the card in place")
	expect(table.hit(Vector2(720,368)).is_empty(),"No hidden placement target above an empty slot")
	var drop=table.lane_rect(0,1).get_center()
	point_at(drop)
	expect(card.face.global_position.is_equal_approx(face_transform.origin+drop-grip),"Drag follows the grab point even over a legal slot")
	mouse_button(drop,false)
	await process_frame
	expect(table.board_refs[1]==uid and table.on_table[1].film!=null,"Played Buddy retains its foil")
	expect(table.on_table[1].scale==Vector2.ONE,"Placement keeps the stats at their printed size")
	await shot("foil-table")
	app.data.decks.pop_back()
	app.data.selected=0

func lesson():
	await tap(Vector2(1055,368))
	expect(app.scenario=="tutorial","First play loads the tutorial")
	if app.scenario!="tutorial": return
	var table=app.view
	await shot("tutorial")
	var background = table.scenery
	if visual:
		expect(background != null and background.zone=="green_hill" and background.ledge.has_node("BigTheCat"),"The lesson opens on Green Hill with Froggy and Big")
		expect(background.world.size.y==480 and background.mouse_filter==Control.MOUSE_FILTER_IGNORE,"CRT stays under the UI and never takes clicks")
	await tap(Vector2(632,741))
	await shot("tutorial-place")
	await tap(Vector2(522,482))
	await tap(Vector2(918,500))
	await tap(Vector2(918,234))
	await create_timer(.48).timeout
	expect(table.game.players[1].rings==5 and table.lesson_index==2,"Straight shot")
	if visual: expect(table.scenery==background and background.elapsed>0,"A shot keeps the same camera running")
	app.data.speed=0
	await tap(Vector2(1240,779))
	for i in 12:
		if table.game.turn==3:break
		await process_frame
	app.data.speed=650
	await tap(Vector2(720,762))
	await tap(Vector2(720,503))
	await tap(Vector2(521,501))
	expect(table.lesson_index==6 and table.chosen.has("lane"),"Ready for final bank")
	await shot("tutorial-bank")
	await tap(Vector2(963,38))
	expect(is_instance_valid(app.overlay),"Tutorial glossary opens from the top bar")
	await shot("keywords")
	await tap(Vector2(1096,108))
	await shot("terms")
	await tap(Vector2(1209,783))
	await tap(Vector2(720,235))
	await create_timer(.55).timeout
	await shot("tutorial-clear")
	expect(table.game.winner==0 and app.data.played==0 and app.data.get("tutorial_done",false),"Tutorial clears separately")
	app.load_profile(true)
	app.play_match()
	expect(app.scenario=="" and app.page=="battle","Next play starts a real match")

func check():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	expect(app.data.lab and app.guest and app.catalog.size()==100,"Guest profile")
	expect(app.heavy==app.theme.get_font("font","RaceHeading") and app.regular==app.theme.default_font,"Main game fonts")
	expect(not FileAccess.file_exists("res://art/ui_title_scene.png") and not FileAccess.file_exists("res://art/feature.wav"),"No legacy scene art or sounds")
	expect(not FileAccess.file_exists("res://cues.gd") and not app.has_method("sound"),"Card play stays silent")
	await shot("home")
	await check_prints()
	await lesson()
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
	await check_battle_print(c.uid,app.active_pack+"-0")
	app.go("history","best")
	await process_frame
	app.go("lab")
	app.view.unlock(false)
	await shot("binder")
	app.go("decks")
	await shot("decks")
	app.go("battle","banks")
	await tap(app.view.lane_rect(0,0).get_center())
	point_at(app.view.lane_rect(1,1).get_center())
	expect(app.view.chosen.get("lane")==0 and app.view.hovered.get("lane")==1 and app.view.game.players[1].rings==12,"Preview a bank without firing")
	await shot("battle")
	app.go("battle")
	await shot("first-turn")
	var table=app.view
	expect(table.find_children("*","Button",true,false).all(func(b):return b.text!="Show me"),"No hint button during a match")
	expect(table.find_children("*","Label",true,false).all(func(l):return l.text!="RINGS" and l.text!="★"),"Compact scores without extra labels or card backs")
	var hand=table.game.players[0].hand
	var index=hand.find_custom(func(id):return app.catalog[id].stats.cost==1)
	await tap(table.hand_rect(index).get_center())
	point_at(table.lane_rect(0,1).get_center())
	expect(table.chosen.get("hand")==index and hand.size()==4,"Preview the first placement")
	await shot("placement")
	await tap(table.lane_rect(0,1).get_center())
	expect(hand.size()==3 and table.game.players[0].board[1]!=null,"Click to place in the middle")
	await shot("after-play")
	if visual:
		var selected = app.data.selected
		var previous = app.last_zone
		app.data.selected = 2
		table.start()
		await shot("rematch")
		expect(app.last_zone!=previous and table.scenery and not table.scenery.has_froggy and not table.scenery.ledge.has_node("BigTheCat"),"A Double Loop rematch changes the zone and leaves the fishing ledge to the local prop")
		app.data.selected = selected
	var prior_settings=app.data.settings.duplicate(true)
	app.go("home")
	app.quick_cheats()
	await shot("quick-cheats")
	app.bonus_pack(false)
	expect(app.view.p.prints.all(func(c):return c.finish=="holographic") and app.view.p.revealed.is_empty(),"Sealed holographic pack")
	await app.view.tear()
	await app.view.reveal(2)
	await shot("holo")
	app.view.reveal_all()
	await shot("five-holos")
	app.bonus_pack(true)
	var prints=app.view.p.prints
	expect(prints.filter(func(c):return c.finish=="rainbow").size()==4 and prints.filter(func(c):return c.finish=="secret").size()==1,"Jackpot pack")
	expect(app.data.settings==prior_settings and app.one_shot.is_empty(),"Single-pack overrides cleared")
	app.view.reveal_all()
	app.test_pack()
	expect(app.view.p.prints.all(func(c):return c.id=="cheese"),"Custom roster restored")
	app.view.reveal_all()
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
