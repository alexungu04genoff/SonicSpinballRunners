extends SceneTree

# Standalone rules checks and a bounded Felix playtest. Never loads a profile.
const Rules = preload("res://bank_rules.gd")
const STYLES = ["casual","aggressive","defensive","trickster"]
var rules
var decks: Array
var failed := false
var games := 0
var turns := 0
var shots := 0
var banks := 0
var draws := 0
var caps := 0
var opener := 0.0
var deck_wins = [0.0,0.0,0.0]
var style_wins = {"casual":0.0,"aggressive":0.0,"defensive":0.0,"trickster":0.0,"random":0.0}
var damage = {}
var plays = {}

func _init():
	if "--bank-ui" in OS.get_cmdline_user_args():
		call_deferred("ui_test")
		return
	quit(1)
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
	rules = Rules.new(data.cards)
	decks = data.starters
	regression(data.cards)
	for a in 3:
		for b in 3:
			for i in 8:
				var deal_seed = 1457 + a*101 + b*23 + i
				for style in STYLES:
					duel(a,b,deal_seed,[style,style])
				var style = STYLES[i%4]
				duel(a,b,deal_seed,[style,"random"] if i < 4 else ["random",style])
	if failed or games != 360:
		return
	print("Native Felix playtest · %d games · %.2f turns · opener %.1f%% · banks %.1f%% · draws %d · %d reaching turn 24" %
		[games,float(turns)/games,opener*100/games,banks*100.0/shots,draws,caps])
	for i in 3:
		print("%s · %.1f%% share" % [decks[i].name,deck_wins[i]*100/240])
	for style in style_wins:
		print("%s · %.1f%% cross-style share" % [style,style_wins[style]*100/(72 if style=="random" else 18)])
	for id in plays:
		print("%s · %d plays · %.2f Rings per play" % [id,plays[id],float(damage.get(id,0))/plays[id]])
	print("PASS: native Bumper Shot legal moves, scenarios, all 100 cards, privacy, 360 completed matches")
	quit(0)

# UI checks use an isolated headless profile and bypass the normal save loader.
func ui_test():
	if DisplayServer.get_name() != "headless":
		quit(1)
		return
	create_timer(25).timeout.connect(func(): quit(1))
	var app = Control.new()
	root.add_child(app)
	app.set_script(load("res://main.gd"))
	var data = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
	app.catalog = data.cards
	app.starters = data.starters
	app.loaners = data.loaners
	app.help = data.help
	app.profile_path = "user://bank_ui_check_%d.json" % Time.get_ticks_usec()
	app.data = app.fresh(true)
	app.data.speed = 0
	app.data.reduced = false
	app.go("battle","banks")
	await process_frame
	var table = app.view
	var straight=table.path_for({"from":0,"lane":0})
	var left=table.path_for({"from":2,"lane":1})
	var right=table.path_for({"from":0,"lane":1})
	check(not straight.bank and straight.point_at(1).y>table.lane_rect(1,0).end.y,"Straight arrow stops at the defender")
	check(left.point_at(0).x>left.point_at(.2).x and right.point_at(0).x<right.point_at(.2).x,"Mirrored bank directions")
	for guide in [left,right]:
		check(guide.bounce_at>0 and guide.bounce_at<1 and guide.relay.has_point(guide.point_at(guide.bounce_at)),"Curve turns on the relay card")
		check(guide.point_at(1).y<guide.point_at(.9).y and table.lane_rect(1,1).has_point(guide.point_at(1)),"Arrow enters the intended open lane")
	drag(table.lane_rect(0,0).get_center(),table.lane_rect(1,1).get_center())
	check(table.busy and table.flight.bank and table.flight.relay==table.lane_rect(0,1),"Bank preview and shot animation")
	check(table.flight.curve.get_baked_points()==right.curve.get_baked_points(),"Flight follows the preview")
	await create_timer(0.65).timeout
	check(table.game.players[1].rings == 7,"Native mouse bank")
	app.data.reduced = true
	app.go("battle")
	await process_frame
	table = app.view
	var p = table.game.players[0]
	var index = p.hand.find_custom(func(id):return app.catalog[id].stats.cost==1)
	drag(table.hand_rect(index).get_center(),table.lane_rect(1,0).get_center())
	check(p.hand.size()==4,"Invalid placement")
	drag(table.hand_rect(index).get_center(),table.lane_rect(0,1).get_center())
	check(p.hand.size()==3 and p.board[1]!=null,"Native hand drag")
	for i in 200:
		if table.game.winner != null:
			break
		if table.game.active:
			await process_frame
		else:
			var move = table.rules.bot(table.rules.view(table.game),"trickster",table.rng)
			table.commit(move)
	check(table.game.winner!=null and app.data.played==1,"Native match completed")
	check(FileAccess.file_exists(app.profile_path),"UI record persisted")
	table.start()
	check(table.game.turn==1 and table.game.winner==null,"Native rematch")
	app.go("battle","tutorial")
	await process_frame
	table = app.view
	p = table.game.players[0]
	var rival = table.game.players[1]
	var before = table.game.duplicate(true)
	drag(table.hand_rect(0).get_center(),table.lane_rect(0,1).get_center())
	check(table.game==before,"Tutorial blocks placing Orbot in the wrong lane")
	drag(table.lane_rect(0,2).get_center(),table.lane_rect(1,2).get_center())
	check(table.game==before,"Tutorial blocks firing before placement")
	table.pass_turn()
	check(table.game==before,"Tutorial blocks an early pass")
	drag(table.hand_rect(0).get_center(),table.lane_rect(0,0).get_center())
	check(p.board[0]!=null and p.board[0].id=="orbot" and rival.rings==7,"Tutorial Orbot placement")
	drag(table.lane_rect(0,2).get_center(),table.lane_rect(1,2).get_center())
	check(rival.rings==5,"Tutorial Froggy straight shot removes two Rings")
	table.pass_turn()
	for i in 12:
		if table.game.turn==3 and not table.busy:
			break
		await process_frame
	check(table.game.turn==3 and not table.game.active and rival.board[0]!=null and rival.board[0].id=="cubot","Tutorial rival plays Cubot opposite Orbot and passes")
	drag(table.hand_rect(0).get_center(),table.lane_rect(0,1).get_center())
	check(p.board[1]!=null and p.board[1].id=="cheese","Tutorial Cheese placement")
	drag(table.lane_rect(0,0).get_center(),table.lane_rect(1,1).get_center())
	check(table.game.winner==0 and rival.rings==0,"Tutorial winning Bumper shot off Cheese")
	check(app.data.played==1 and app.data.get("tutorial_done",false),"Tutorial completion leaves match count unchanged")
	if FileAccess.file_exists(app.profile_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(app.profile_path))
	print("Native UI checks ", "FAILED" if failed else "passed", " · placement, drag bank, illegal drop, match, rematch and tutorial")
	quit(1 if failed else 0)

func drag(a: Vector2,b: Vector2):
	for step in 4:
		var event = InputEventMouseMotion.new() if step%2==0 else InputEventMouseButton.new()
		if event is InputEventMouseButton:
			event.pressed = step==1
			event.button_index = MOUSE_BUTTON_LEFT
		event.position = a if step<2 else b
		event.global_position = event.position
		root.push_input(event,true)

func check(ok: bool, message: String):
	if not ok:
		failed = true
		push_error(message)

func regression(cards):
	var a = decks[0].ids
	var b = decks[1].ids
	check(cards.size()==100,"Catalogue count")
	check(rules.create([],b,1).is_empty(),"Reject short deck")
	for id in cards:
		var trial = rules.create(a,b,24,"try:"+id)
		var p = trial.players[0]
		rules.apply(trial,{"kind":"play","hand":0,"lane":1})
		check(p.board[1].id==id and p.energy==5-cards[id].stats.cost,"Play "+id)
		check(p.board[1].ready==(cards[id].stats.ability=="Haste"),"Timing "+id)
	var s = rules.create(a,b,42,"banks")
	var prior = s.duplicate(true)
	for m in [{},{"kind":"play","hand":0,"lane":1},{"kind":"shot","from":0,"lane":2},
			{"kind":"play","hand":-1,"lane":1},{"kind":"shot","from":0,"lane":-1}]:
		check(rules.apply(s,m).is_empty(),"Reject malformed move")
	check(s==prior,"Invalid moves must preserve state")
	var bank = {"kind":"shot","from":0,"lane":1}
	check(rules.apply(s,bank).damage==5 and s.players[1].rings==7,"Orbot through Cheese")
	check(rules.apply(s,bank).is_empty(),"Only one shot")
	check(rules.apply(s,{"kind":"shot","from":1,"lane":0}).damage==0,"Shield")
	check(not s.players[1].board[0].shield,"Broken shield")
	var visible = rules.view(s)
	s.players[1].hand.fill("hidden")
	for p in s.players:
		p.deck.fill("hidden")
	check(visible==rules.view(s) and not str(visible).contains("hidden"),"Hidden information")
	s = rules.create(a,b,23)
	for i in 24:
		rules.apply(s,{"kind":"end"})
	check(s.winner==-1 and rules.moves(s).is_empty(),"Timeout draw")

func duel(a: int,b: int,deal_seed: int,styles: Array):
	var game = rules.create(decks[a].ids,decks[b].ids,deal_seed)
	var rng = [RandomNumberGenerator.new(),RandomNumberGenerator.new()]
	rng[0].seed = deal_seed+196
	rng[1].seed = deal_seed+309
	for _i in 168:
		if game.winner != null:
			break
		var side = game.active
		var m = rules.bot(rules.view(game),styles[side],rng[side])
		var p = game.players[side]
		var q = game.players[1-side]
		if m.kind=="play":
			var id = p.hand[m.hand]
			plays[id] = plays.get(id,0)+1
		var rings = q.rings
		var info = rules.apply(game,m)
		check(not info.is_empty(),"Legal bot action")
		if m.kind=="shot":
			shots += 1
			banks += int(info.bank)
			var id = p.board[m.from].id
			damage[id] = damage.get(id,0)+rings-q.rings
	check(game.winner!=null,"Match exceeded bound")
	games += 1
	turns += game.turn
	draws += int(game.winner==-1)
	caps += int(game.turn==24)
	for seat in 2:
		var share = 0.5 if game.winner==-1 else float(int(seat==game.winner))
		if seat == 0:
			opener += share
		deck_wins[b if seat else a] += share
		if styles[0] != styles[1]:
			style_wins[styles[seat]] += share
