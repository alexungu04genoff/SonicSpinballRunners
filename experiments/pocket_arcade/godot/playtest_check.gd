extends SceneTree
## Run by package.ps1 with a clean profile against the embedded Windows pack.
var app
var failed := false
var visual := false

func _initialize():
	visual = DisplayServer.get_name()!="headless"
	if visual and DisplayServer.window_get_current_screen()==DisplayServer.get_primary_screen():
		quit(1)
		return
	var sandbox := OS.get_environment("POCKET_REVIEW").replace("\\","/").to_lower()
	if sandbox.is_empty() or not OS.get_user_data_dir().replace("\\","/").to_lower().begins_with(sandbox+"/"):
		push_error("Use an isolated playtest profile.")
		quit(1)
		return
	run.call_deferred()

func check(ok: bool, message: String):
	if not ok:
		failed = true
		push_error(message)

func tap(x: int,y: int):
	for down in [true,false]:
		var click=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=Vector2(x,y)
		click.global_position=click.position
		click.pressed=down
		root.push_input(click,true)
	await process_frame
	await process_frame

func capture(label):
	if not visual: return
	await process_frame
	await RenderingServer.frame_post_draw
	var filename=OS.get_environment("POCKET_REVIEW").path_join("playtest-"+label+".png")
	root.get_texture().get_image().save_png(filename)

func check_crt(scene):
	check(scene!=null,"Missing live board")
	if not scene: return
	var deadline=Time.get_ticks_msec()+90000
	while Time.get_ticks_msec()<deadline:
		if scene.camera and not app.has_node("BoardLoading"): break
		await process_frame
	check(scene.camera!=null and not app.has_node("BoardLoading"),"Board did not mount or loader did not clear")
	if not scene.camera: return
	var crt=scene.output.find_child("RetroCRT",true,false)
	check(scene.world.size.y==480 and crt!=null and crt.visible,"Expected a visible 480p CRT pass")
	if crt:
		check(crt.material.get_shader_parameter("raster_lines")==480 and crt.material.get_shader_parameter("scanline_strength")>0,"CRT scanlines are disabled")
		print("CRT / ",scene.zone," / ",scene.world.size," / ",crt.material.get_shader_parameter("scanline_strength"))

func check_decks():
	var roster={}
	check(app.starters.size()==10 and app.catalog.size()==100,"Unexpected catalogue size")
	var rng=RandomNumberGenerator.new()
	rng.seed=1234
	var rules=preload("res://bank_rules.gd").new(app.catalog)
	var turns=0
	for i in app.starters.size():
		var ids=app.starters[i].ids
		check(ids.size()==12 and ids.any(func(id):return app.catalog[id].stats.cost==1),"Bad opening hand")
		for id in ids:
			roster[id]=true
			check(ids.count(id)==1 and app.asset(id)!=null,"Invalid card or portrait "+id)
		for j in app.starters.size():
			var game=rules.create(ids,app.starters[j].ids,i*100+j)
			for step in 168:
				if game.winner!=null: break
				var move=rules.bot(rules.view(game),"casual",rng)
				check(not rules.apply(game,move).is_empty(),"Illegal bot action")
			turns+=game.turn
			check(game.winner!=null,"Unfinished match")
	check(roster.size()==100,"The premades must showcase all 100 Buddies")
	print("100 deck pairings complete / %.2f turns" % (turns/100.0))

func check_retry(entry):
	var table=app.view
	check(table.lesson_focus()==table.hand_rect(0),"First card highlighted")
	await tap(456,762)
	check(table.lesson_focus()==table.lane_rect(0,0),"Suggested lane highlighted")
	await capture("place")
	await tap(918,501)
	check(table.game.players[0].board[2]!=null and not table.guide.scripted,"Alternative placement must be legal")
	check(table.lesson_focus()==table.end_button.get_rect(),"End turn highlighted")
	var landed=table.on_table[2]
	check(landed.travel!=null,"Normal motion must animate the placement")
	await create_timer(.30).timeout
	check(landed.position.is_equal_approx(table.lane_rect(0,2).position) and landed.scale==Vector2.ONE,"Card must settle in the chosen lane at its printed size")
	await capture("end")
	var previous=table.last
	await tap(1328,38)
	check(app.page=="home" and not app.data.tutorial_done,"Save & exit must keep the tutorial gate")
	app.free()
	app=entry.instantiate()
	root.add_child(app)
	app.go("battle")
	table=app.view
	await check_crt(table.scenery)
	check(table.game.players[0].board[2]!=null and not table.guide.scripted,"Resume a non-scripted board")
	check(table.last==previous and not previous.is_empty(),"Last move must match the resumed board")
	app.data.reduced=true
	app.data.speed=0
	table.rng.seed=1234
	# Passing even while moves are available should eventually lose.
	for frame in 200:
		if table.game.winner!=null: break
		if not table.game.active: table.pass_turn()
		await process_frame
	check(table.game.winner==1 and not app.data.tutorial_done and app.data.gifts.is_empty(),"Defeat cannot unlock rewards")
	check(app.data.played==0 and app.data.lesson_step==0,"Defeat clears the attempt without counting a match")
	await capture("defeat")
	app.data.speed=650
	await tap(838,578)
	await check_crt(app.view.scenery)
	check(app.view.lesson_index==0 and app.view.guide.scripted and app.view.game.turn==1,"Retry starts a new guided match")

func run():
	for path in ["main.gd","boosters.gd","collection.gd","deck_builder.gd","rewards.gd","playtest_check.gd","cues.gd"]:
		check(not FileAccess.file_exists("res://"+path),"Workshop file shipped: "+path)
	var entry=load("res://playtest.tscn")
	app=entry.instantiate()
	root.add_child(app)
	await capture("loading")
	await check_crt(app.background)
	await capture("home")
	check(not app.has_method("sound") and not app.has_method("toggle_audio"),"Playtest must have no sound effects or audio toggle")
	check(app.data.cards.is_empty() and not app.has_method("quick_cheats"),"Unexpected starting profile")
	for zone in app.background.Zones.IDS:
		check(ResourceLoader.exists("res://skyline/"+zone+".scn"),"Missing zone "+zone)
	check_decks()
	await tap(920,607)
	await tap(978,302)
	check(app.data.selected==3,"Deck picker failed")
	await tap(1198,796)
	check(app.scenario=="tutorial","Tutorial button")
	var table=app.view
	await check_crt(table.scenery)
	await capture("lesson")
	check(table.scenery.ledge.has_node("BigTheCat"),"Missing tutorial visitor")
	check(table.guide!=null and table.game.players[1].rings==12,"Full match tutorial")
	await check_retry(entry)
	table=app.view
	var abilities={}
	for i in table.guide.moves.size():
		if table.game.winner!=null: break
		var step=table.lesson_index
		var move=table.guide.moves[step]
		var side=table.game.active
		if move.kind=="play":
			var buddy=table.game.players[side].hand[move.hand]
			abilities[app.catalog[buddy].stats.ability]=true
		if side:
			check(not table.end_button.visible and not table.lesson_focus().has_area(),"Rival turns require no input")
			if step==2:
				await capture("rival")
				await tap(963,38)
				check(is_instance_valid(app.overlay),"Tutorial glossary in top bar")
				table.pass_turn()
				await create_timer(2.1).timeout
				check(table.lesson_index==step,"Rival waits behind the glossary")
				app.close_popup()
			var deadline=Time.get_ticks_msec()+6000
			while table.lesson_index==step and Time.get_ticks_msec()<deadline:
				await process_frame
		elif move.kind=="end":
			check(table.lesson_focus()==table.end_button.get_rect(),"End turn cue")
			await tap(1213,750)
		else:
			var origin=table.hand_rect(move.hand) if move.kind=="play" else table.lane_rect(0,move.from)
			var target=table.lane_rect(0 if move.kind=="play" else 1,move.lane)
			check(table.lesson_focus()==origin,"Suggested source at step "+str(step))
			await tap(int(origin.get_center().x),int(origin.get_center().y))
			check(table.lesson_focus()==target,"Suggested target at step "+str(step))
			if move.kind=="shot" and move.from!=move.lane and table.game.turn==9: await capture("bounce")
			await tap(int(target.get_center().x),int(target.get_center().y))
		if table.lesson_index<=step:
			check(false,"Guided input stalled at step "+str(step))
			quit(1)
			return
		if i==5:
			var resume=table.lesson_index
			app.free()
			app=entry.instantiate()
			root.add_child(app)
			app.go("battle")
			table=app.view
			check(table.lesson_index==resume and app.scenario=="tutorial","Required lesson did not resume")
			await check_crt(table.scenery)
	await capture("graduate")
	check(abilities.size()==12 and table.game.winner==0 and app.data.tutorial_done,"All abilities and tutorial end")
	check(app.data.played==0 and app.data.gifts.size()==10,"Lesson prizes")
	app.data.reduced=false
	await tap(944,730)
	if visual: await create_timer(.48).timeout
	await capture("pack")
	check(app.page=="open" and app.view.p.revealed.is_empty(),"Sealed pack")
	await tap(712,493)
	await create_timer(.55).timeout
	await tap(170,437)
	await create_timer(.31).timeout
	check(app.data.cards.size()==1,"First flip")
	var id=app.data.cards[0].uid
	app.free()
	app=entry.instantiate()
	root.add_child(app)
	app.open_pack()
	check(app.data.cards[0].uid==id and app.view.p.revealed.size()==1,"Partial pack did not resume")
	check(not app.has_node("BoardLoading"),"A previous board's loading cover obscures the resumed pack")
	await tap(874,782)
	for i in 2:
		await tap(550,795)
		await tap(875,816)
	await capture("reveal")
	check(app.data.cards.size()==15 and app.data.packs.size()==3,"Three packs must give 15 copies")
	await tap(917,796)
	check(app.page=="build","Deck builder button")
	await tap(123,350)
	check(app.data.draft.size()==1,"Manual pick")
	await tap(1240,750)
	check(app.data.draft.size()==12 and app.data.selected==10,"Custom deck autofill")
	var chosen=app.data.draft.duplicate()
	await tap(1191,815)
	await check_crt(app.view.scenery)
	await capture("match")
	var first=app.view.scenery.zone
	check(app.data.coach,"Start with tips available")
	app.view.toggle_coach()
	check(not app.data.coach,"Coach toggle")
	check(app.view.hand_refs.all(func(uid): return uid in chosen),"Custom deck used an unowned print")
	app.view.start()
	await check_crt(app.view.scenery)
	await capture("rematch")
	check(first!=app.view.scenery.zone,"Rematch did not rotate zones")
	app.go("build")
	await capture("deck")
	await tap(816,125)
	await tap(830,513)
	check(app.owned().size()==100 and app.data.draft==chosen and not app.resolve(id).is_empty(),"Unlock all lost progress")
	app.free()
	app=entry.instantiate()
	root.add_child(app)
	check(not app.data.coach,"Coach persisted")
	check(app.data.draft==chosen and app.data.selected==10 and app.owned().size()==100,"Deck did not survive a restart")
	app.open_pack()
	app.view.reveal_all()
	check(app.data.packs.size()==4 and app.data.resume=="","Packs stopped after unlock")
	for i in 7:
		await process_frame
		app.open_pack()
		app.view.reveal_all()
	check(app.data.gifts.is_empty() and app.data.packs[10].source=="Buddy Booster","Unlimited packs after prizes")
	for i in 10:
		var pack=app.data.packs[i]
		check(pack.prints.all(func(c):return c.family==app.catalog[c.id].design.family),"Prize pack artwork")
		var tier=i%5
		check(pack.source=="Prize pack" and pack.run.zones==app.view.ZONES[tier],"Prize level")
		var foil=pack.prints.filter(func(c):return c.finish in ["holographic","rainbow","secret"])
		check(foil.size()>=mini(3,tier+1),"Holo floor")
		if tier>=3: check(pack.prints.any(func(c):return c.layout=="full_art"),"Full Art floor")
		if tier==4: check(pack.prints.any(func(c):return c.finish=="rainbow"),"Rainbow floor")
	app.graduate()
	check(app.data.gifts.is_empty(),"Lesson replay duplicated rewards")
	if not failed: print("Bumper Shot verification passed")
	quit(1 if failed else 0)
