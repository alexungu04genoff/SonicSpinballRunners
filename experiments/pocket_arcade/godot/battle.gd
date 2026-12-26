extends Control

const BankRules = preload("res://bank_rules.gd")
const INK = Color("101d40")
const PAPER = Color("fff8df")
const GOLD = Color("ffda3b")
const AQUA = Color("55efd5")
const TEAL = Color("08726f")
const RIVALS = {"casual":"Moss","aggressive":"Poppy","defensive":"Pip","trickster":"Felix"}
const SPEEDS = [1150,650,280,0]

var app
var game: Dictionary
var rules
var rng = RandomNumberGenerator.new()
var rival: String
var field: Control
var overlay: Control
var input_zone: Control
var ghost: Control
var scout: Label
var hint: Label
var chosen := {}
var hovered := {}
var busy := false
var dragging := false
var last: String
var flight := PackedVector2Array()
var progress := 1.0
var scenario: String
var hand_refs := []
var board_refs := []
var on_table := {}

func setup(host):
	app = host
	scenario = app.scenario
	rules = BankRules.new(app.catalog)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1440,900)
	start()

func start():
	rng.randomize()
	var style = app.data.rival
	rival = RIVALS.get(style,"Moss")
	var deck = {"aggressive":0,"defensive":1,"trickster":2}.get(style,rng.randi_range(0,2))
	game = rules.create(app.deck_ids(),app.starters[deck].ids,rng.randi(),scenario)
	if game.is_empty():
		app.go("home")
		return
	# Individual print references follow public cards without touching combat.
	var refs = app.decks()[int(app.data.selected)].refs.duplicate()
	var player = game.players[0]
	hand_refs = []
	board_refs = ["","",""]
	for id in player.hand + player.deck:
		var uid = "loan-"+id
		for ref in refs:
			if app.resolve(ref).id == id:
				uid = ref
				refs.erase(ref)
				break
		hand_refs.append(uid)
	last = "Drop a Buddy in your row." if scenario.is_empty() else "Practice table · Round 5"
	chosen.clear()
	hovered.clear()
	busy = false
	render()

func lane_rect(side: int, index: int) -> Rect2:
	return Rect2(449+index*198,134 if side else 400,146,204)

func hand_rect(index: int) -> Rect2:
	var count = game.players[0].hand.size()
	var n = index - (count-1)*0.5
	var gap = minf(160,700.0/maxi(1,count-1))
	return Rect2(647+gap*n,664+absf(n)*3,146,204)

func panel(parent, x, y, w, h, color, radius = 16):
	var box = app.box(parent,x,y,w,h,color,radius)
	box.mouse_filter = MOUSE_FILTER_IGNORE
	return box

func txt(parent, value, x, y, w, h, px = 18, ink = Color.WHITE) -> Label:
	var label: Label = app.txt(parent,str(value),x,y,w,h,px,ink,true)
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func score(side: int):
	var p = game.players[side]
	var x = 46
	var y = 98 if side else 438
	var h = 258 if side else 205
	panel(field,x-3,y-3,292,h+6,AQUA if game.active == side else Color("678eb1"))
	panel(field,x,y,286,h,INK)
	txt(field,rival if side else "You",x+5,y+10,138,33,26)
	txt(field,app.data.rival.to_upper() if side else "PLAYER 1",x+138,y+10,135,33,16,AQUA)
	app.picture(field,"ui_ring",x+31,y+54,52,52)
	txt(field,p.rings,x+87,y+40,85,78,50,GOLD)
	txt(field,"RINGS",x+173,y+60,85,40,17,GOLD)
	txt(field,"%d energy" % p.energy,x+14,y+116,110,34,19,AQUA)
	for i in 5:
		panel(field,x+135+i*25,y+124,21,17,AQUA if i < p.energy else Color("354d6c"),5)
	txt(field,"%d in hand    ·    %d in deck" % [p.hand.size(),p.deck.size()],x,y+154,286,38,17)
	if side:
		for i in p.hand.size():
			var n = i - (p.hand.size()-1)*0.5
			var back = panel(field,x+125+n*minf(24,207.0/p.hand.size()),y+195,36,51,PAPER,5)
			panel(back,2,2,32,47,Color("15509a"),4)
			txt(back,"★",0,0,36,51,19,GOLD)
			back.rotation = n * 0.06

func card(parent, id, rect: Rect2, member = null, glowing = false):
	var c = app.catalog[id]
	var d = c.stats
	var frame = panel(parent,rect.position.x,rect.position.y,146,204,AQUA if glowing else INK,14)
	frame.pivot_offset = Vector2(73,102)
	panel(frame,4,4,138,196,PAPER,11)
	panel(frame,7,7,132,142,Color(c.accent).lightened(0.18),10)
	panel(frame,15,12,116,116,Color(1,1,1,0.22),58)
	app.portrait(frame,id,11,8,124).mouse_filter = MOUSE_FILTER_IGNORE
	panel(frame,4,135,138,65,INK,8)
	txt(frame,c.name,6,135,134,34,15 if c.name.length()<16 else 12,PAPER)
	if not member or member.shield:
		panel(frame,-4,-4,42,42,INK,21)
		panel(frame,-1,-1,36,36,Color("1677d9"),18)
		txt(frame,"◆" if member else int(d.cost),-1,-1,36,36,22)
	panel(frame,-3,166,40,40,Color("eb7614"),20)
	panel(frame,109,166,40,40,Color("e92c55"),20)
	txt(frame,int(d.atk),-3,166,40,40,22)
	txt(frame,member.hp if member else int(d.hp),109,166,40,40,22)
	var badge = d.ability
	if member:
		badge = "READY" if glowing else "SHIELD" if member.shield else "REST"
	txt(frame,badge,34,167,78,33,13,AQUA if glowing else GOLD)
	return frame

func render():
	on_table.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	ghost = null
	field = Control.new()
	add_child(field)
	field.mouse_filter = MOUSE_FILTER_IGNORE
	input_zone = Control.new()
	input_zone.position = Vector2(0,80)
	input_zone.size = Vector2(1440,820)
	add_child(input_zone)
	input_zone.gui_input.connect(pointer)
	panel(field,363,93,714,561,INK,84)
	panel(field,368,98,704,546,Color("98ceea"),80)
	panel(field,376,106,688,530,INK,74)
	panel(field,381,111,678,520,Color("145467"),69)
	panel(field,392,369,656,257,Color("126c70"),62)
	for i in 40:
		panel(field,400+i*16,353+(i%2)*16,16,16,Color("56a09f"),0)
	panel(field,607,347,226,43,INK)
	txt(field,"BANK SHOT",607,347,226,43,24,GOLD)
	for side in 2:
		score(side)
		for i in 3:
			var rect = lane_rect(side,i)
			var member = game.players[side].board[i]
			if member:
				on_table[side*3+i] = card(field,member.id,rect,member,member.ready and side == game.active)
			else:
				var slot = panel(field,rect.position.x,rect.position.y,146,204,Color("123c51"))
				txt(slot,("QWE" if side else "ASD")[i],0,46,146,80,40,Color("80bacb"))
				txt(slot,"OPEN" if side else "PLACE",0,120,146,40,16,Color("91dcde"))
	var p = game.players[0]
	for i in p.hand.size():
		var id = p.hand[i]
		var ok = not game.active and app.catalog[id].stats.cost <= p.energy and p.board.has(null)
		var print_card = card(field,id,hand_rect(i),null,ok)
		print_card.rotation = (i - (p.hand.size()-1)*0.5)*0.04
		if not ok:
			print_card.modulate = Color(0.78,0.81,0.87)
	panel(field,1107,96,287,86,GOLD if not game.active else Color("ff987c"))
	txt(field,"ROUND %d / 12" % ceili(game.turn*0.5),1107,102,287,28,16,INK)
	txt(field,rival+"’s turn" if game.active else "Your turn",1107,121,287,55,31,INK)
	panel(field,1107,200,287,335,PAPER)
	scout = txt(field,"",1122,211,257,175,20,INK)
	hint = txt(field,"",1122,390,257,135,18,TEAL)
	panel(field,1107,550,287,94,INK)
	txt(field,last,1117,552,267,90,17)
	var speed = SPEEDS.find(int(app.data.speed))
	app.btn(self,"Speed · " + ["Relaxed","Normal","Quick","Instant"][speed],64,710,248,53,cycle_speed)
	app.btn(self,"How to play",64,780,248,53,app.how)
	var button = app.btn(self,"End turn  ›",1127,720,248,86,pass_turn,GOLD,26)
	button.disabled = game.active == 1 or game.winner != null
	overlay = Control.new()
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(overlay)
	overlay.draw.connect(draw_aim)
	update_hint()
	if game.winner != null:
		result()

func cycle_speed():
	if busy:
		return
	app.data.speed = SPEEDS[(SPEEDS.find(int(app.data.speed))+1)%4]
	app.persist()
	render()

func pass_turn():
	if not game.active and not busy:
		commit({"kind":"end"})

func hit(pos: Vector2) -> Dictionary:
	for side in 2:
		for i in 3:
			if lane_rect(side,i).has_point(pos):
				return {"side":side,"lane":i}
	for i in range(game.players[0].hand.size()-1,-1,-1):
		if hand_rect(i).has_point(pos):
			return {"hand":i}
	return {}

func id_at(place: Dictionary) -> String:
	if place.has("hand"):
		return game.players[0].hand[place.hand]
	if place.has("side"):
		var member = game.players[place.side].board[place.lane]
		if member:
			return member.id
	return ""

func action(target: Dictionary) -> Dictionary:
	if chosen.is_empty() or not target.has("side"):
		return {}
	if chosen.has("hand") and target.side == 0:
		return {"kind":"play","hand":chosen.hand,"lane":target.lane}
	if chosen.has("lane") and target.side == 1:
		return {"kind":"shot","from":chosen.lane,"lane":target.lane}
	return {}

func choose(place: Dictionary):
	if busy or game.active or game.winner != null:
		return
	var m = action(place)
	if not rules.preview(game,m).is_empty():
		commit(m)
		return
	var p = game.players[0]
	chosen = {}
	if place.has("hand") and app.catalog[p.hand[place.hand]].stats.cost <= p.energy and p.board.has(null):
		chosen = place
	elif place.get("side") == 0 and p.board[place.lane] and p.board[place.lane].ready:
		chosen = place
	hovered = place
	update_hint()

func pointer(event):
	if busy or game.winner != null:
		return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	var pos = input_zone.position + event.position
	var next = hit(pos)
	if event is InputEventMouseMotion and hovered == next and not dragging:
		return
	hovered = next
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			inspect_hovered()
		if event.button_index != MOUSE_BUTTON_LEFT or game.active:
			return
		if event.pressed:
			choose(hovered)
			dragging = not chosen.is_empty()
		elif dragging:
			dragging = false
			if ghost:
				ghost.queue_free()
				ghost = null
			if hovered != chosen:
				choose(hovered)
	elif dragging and chosen.has("hand"):
		if not ghost:
			ghost = card(self,id_at(chosen),hand_rect(chosen.hand),null,true)
			ghost.modulate.a = 0.85
		ghost.position = pos - Vector2(73,102)
		if not rules.preview(game,action(hovered)).is_empty():
			ghost.position = lane_rect(0,hovered.lane).position
	update_hint()

func inspect_hovered():
	var id = id_at(hovered)
	if id.is_empty():
		return
	var uid = "loan-"+id
	if hovered.has("hand"):
		uid = hand_refs[hovered.hand]
	elif hovered.side == 0 and not board_refs[hovered.lane].is_empty():
		uid = board_refs[hovered.lane]
	app.inspect(uid)

func _unhandled_key_input(event):
	if not event.pressed or event.echo or busy or game.winner != null or is_instance_valid(app.overlay):
		return
	var key = event.keycode
	if key == KEY_I:
		inspect_hovered()
	elif key == KEY_SPACE:
		pass_turn()
	elif key == KEY_ESCAPE:
		if chosen.is_empty():
			return
		choose({})
	elif key >= KEY_1 and key <= KEY_9 and key-KEY_1 < game.players[0].hand.size():
		choose({"hand":key-KEY_1})
	else:
		var index = [KEY_A,KEY_S,KEY_D,KEY_Q,KEY_W,KEY_E].find(key)
		if index < 0:
			return
		choose({"side":int(index>2),"lane":index%3})
	get_viewport().set_input_as_handled()

func update_hint():
	var id = id_at(chosen if not chosen.is_empty() else hovered)
	scout.text = "Line it up!\n\nBlue is energy.\nOrange is attack.\nRed is health."
	if not id.is_empty():
		var d = app.catalog[id].stats
		scout.text = "%s\n%d energy · %d ATK · %d HP\n\n%s · %s" % [app.catalog[id].name,d.cost,d.atk,d.hp,d.ability,d.text]
	var info = rules.preview(game,action(hovered))
	var board = game.players[0].board
	if game.active:
		hint.text = rival + " is lining up a move…"
	elif not info.is_empty() and chosen.has("hand"):
		var d = app.catalog[id].stats
		var hp = int(d.hp) + int(d.ability=="Center" and hovered.lane==1)
		var ready = "Ready now" if d.ability=="Quickshot" else "Ready next turn"
		hint.text = "%d HP · %s\n%d energy left" % [hp,ready,game.players[0].energy-d.cost]
	elif not info.is_empty():
		hint.text = info.text
	elif (scenario == "banks" and game.turn == 9 and board[0] and board[0].ready
			and board[0].id == "orbot" and board[1] and board[1].id == "cheese"
			and (chosen.is_empty() or chosen.get("lane") == 0)):
		hint.text = "Drag Orbot through Cheese to the top middle lane. Release to hit 5 Rings!"
	elif not chosen.is_empty():
		hint.text = "Choose a gold lane. Bank through an adjacent ally for +1."
	elif rules.moves(game).size() == 1:
		hint.text = "No moves left. End your turn to recharge."
	else:
		hint.text = "Drag a lit card to your row. Drag a ready Buddy to the rival row to shoot."
	overlay.queue_redraw()

func path_for(m: Dictionary) -> PackedVector2Array:
	var points = PackedVector2Array([lane_rect(game.active,m.from).get_center()])
	if m.from != m.lane:
		points.append(lane_rect(game.active,m.lane).get_center())
	points.append(lane_rect(1-game.active,m.lane).get_center())
	return points

func draw_aim():
	var points = flight
	if not chosen.is_empty():
		var side = int(chosen.has("lane"))
		var origin = lane_rect(0,chosen.lane) if side else hand_rect(chosen.hand)
		overlay.draw_rect(origin.grow(6),PAPER,false,3)
		for i in 3:
			var info = rules.preview(game,action({"side":side,"lane":i}))
			if info.is_empty():
				continue
			var rect = lane_rect(side,i)
			overlay.draw_rect(rect.grow(4),GOLD,false,5)
			var msg = "DROP"
			if side:
				msg = "BREAK" if info.damage == 0 else ("BANK " if info.bank else "") + "−%d" % info.damage
			var top = rect.position + Vector2(17,-14)
			overlay.draw_rect(Rect2(top,Vector2(112,29)),GOLD)
			overlay.draw_string(ThemeDB.fallback_font,top+Vector2(0,21),msg,HORIZONTAL_ALIGNMENT_CENTER,112,17,INK)
		var m = action(hovered)
		if m.get("kind") == "shot" and not rules.preview(game,m).is_empty():
			points = path_for(m)
	if points.is_empty():
		return
	var pos = points[-1]
	for i in range(1,points.size()):
		overlay.draw_line(points[i-1],points[i],INK,10,true)
		overlay.draw_dashed_line(points[i-1],points[i],GOLD,5,11)
		var segment = progress*(points.size()-1) - (i-1)
		if segment >= 0 and segment <= 1:
			pos = points[i-1].lerp(points[i],segment)
	overlay.draw_circle(pos,18,INK)
	overlay.draw_circle(pos,15,Color("4fc6ee"))
	overlay.draw_circle(pos-Vector2(5,6),6,Color.WHITE)

func commit(m: Dictionary):
	var info = rules.preview(game,m)
	if info.is_empty() or busy:
		return
	busy = true
	dragging = false
	chosen = {}
	hovered = {}
	var side = game.active
	if m.kind == "shot" and not app.data.reduced and (not side or app.data.speed > 0):
		flight = path_for(m)
		var tween = create_tween()
		tween.tween_method(fly,0.0,1.0,0.38 if info.bank else 0.25)
		await tween.finished
		flight.clear()
	if not side and m.kind == "play":
		board_refs[m.lane] = hand_refs.pop_at(m.hand)
	rules.apply(game,m)
	if not side or app.data.speed>0:
		if m.kind=="shot": app.sound("ring_a" if info.direct else "enemy" if info.ko else "bumper")
		elif m.kind=="play": app.sound("score")
	if m.kind != "end":
		last = (rival if side else "You") + " · " + info.text
	busy = false
	render()
	if not app.data.reduced and m.kind != "end" and (side == 0 or app.data.speed > 0):
		impact(side,m,info)
	if game.winner != null:
		app.data.played += 1
		if game.winner == 0:
			app.data.wins += 1
		app.persist()
		return
	if game.active:
		await get_tree().create_timer(app.data.speed/1000.0).timeout
		while is_inside_tree() and is_instance_valid(app.overlay):
			await get_tree().create_timer(0.2).timeout
		if is_inside_tree() and game.active and game.winner == null:
			commit(rules.bot(rules.view(game),app.data.rival,rng))

func fly(amount: float):
	progress = amount
	overlay.queue_redraw()

func impact(side: int, m: Dictionary, info: Dictionary):
	var placement = m.kind == "play"
	var target = side if placement else 1-side
	var frame = on_table.get(target*3+m.lane)
	if frame:
		frame.scale = Vector2.ONE * (1.19 if placement else 0.86)
		frame.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(frame,"scale",Vector2.ONE,0.28)
	if placement:
		return
	var center = lane_rect(target,m.lane).get_center()
	if info.bank or info.ko:
		var count = 12 if info.ko else 8
		for i in count:
			var angle = TAU*i/count
			var ray = Vector2.from_angle(angle)
			var spark = panel(field,center.x,center.y,21,6,GOLD if i%2 else AQUA,3)
			spark.rotation = angle
			var burst = spark.create_tween().set_parallel(true)
			burst.tween_property(spark,"position",center+ray*(91 if info.ko else 70),0.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			burst.tween_property(spark,"modulate:a",0.0,0.2).set_delay(0.09)
			burst.chain().tween_callback(spark.queue_free)
	var message = "BREAK!" if info.damage==0 else ("BANK " if info.bank else "") + "−%d" % info.damage
	var pop = txt(field,message,center.x-118,center.y-44,236,66,34,GOLD)
	pop.add_theme_constant_override("outline_size",9)
	pop.add_theme_color_override("font_outline_color",INK)
	var tween = pop.create_tween().set_parallel(true)
	tween.tween_property(pop,"position:y",pop.position.y-63,0.62)
	tween.tween_property(pop,"modulate:a",0.0,0.24).set_delay(0.38)
	tween.chain().tween_callback(pop.queue_free)

func result():
	var shade = panel(self,0,80,1440,820,Color(0,0.05,0.13,0.7))
	shade.mouse_filter = MOUSE_FILTER_STOP
	panel(self,435,310,570,290,PAPER,26)
	txt(self,"BANK SHOT",435,327,570,36,22,TEAL)
	txt(self,["Victory!","Defeat","Draw!"][game.winner],435,365,570,80,56,INK)
	txt(self,"You   %d  :  %d   %s" % [game.players[0].rings,game.players[1].rings,rival],435,447,570,42,26,INK)
	app.btn(self,"Rematch",489,514,216,57,start,GOLD)
	app.btn(self,"Main menu",735,514,216,57,app.go.bind("home"))
