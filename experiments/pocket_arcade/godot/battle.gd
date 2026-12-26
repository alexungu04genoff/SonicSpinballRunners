extends Control

const BankRules = preload("res://bank_rules.gd")
const BattleCard = preload("res://battle_card.gd")
const INK = Color("0a162b")
const PAPER = Color("d9eaf5")
const GOLD = Color("ffda45")
const AQUA = Color("70e1ff")
const FIELD = Color("192b48")
const BLUE = Color("2154a4")
const RIVALS = {"casual":"Moss","aggressive":"Poppy","defensive":"Pip","trickster":"Felix"}
const LESSON = [
	{"kind":"play","hand":0,"lane":0},
	{"kind":"shot","from":2,"lane":2},
	{"kind":"end"},
	{"kind":"play","hand":0,"lane":0},
	{"kind":"end"},
	{"kind":"play","hand":0,"lane":1},
	{"kind":"shot","from":0,"lane":1}
]
const STEPS = [
	["Pick Orbot","Click the red robot at the bottom.","The bottom row is yours. Orbot’s blue crystal shows his cost of 2 energy."],
	["Place Orbot","Click the glowing + on the left.","Orbot will rest until your next turn. He can still block shots."],
	["Pick Froggy","Click Froggy on the right. He’s ready to shoot.","READY means a Buddy can fire once this turn. Froggy is already on the table."],
	["Shoot straight","Click the Ring above Froggy.","No defender is in the way. Froggy’s 1 attack plus 1 for the edge lane takes 2 Rings."],
	["Recharge","Click End turn.","Moss has 5 Rings left. It’s his turn to play. Your energy refills next turn."],
	["Pick Cheese","Click Cheese, the blue Buddy at the bottom.","Cubot blocks Orbot’s lane. Let’s find a way around him."],
	["Place Cheese","Click the middle + next to Orbot.","Even while resting, Cheese can bounce a shot into the open lane above."],
	["Pick Orbot","Click Orbot on the left.","A bank shot bounces off a neighbor and goes up their lane. It adds 1 damage."],
	["Bank to win!","Click the Ring above Cheese. Follow the gold line.","2 attack + 1 for banking + 1 from Orbot’s Boost + 1 from Cheese’s Relay = 5 Rings!"]
]
const STEP_START = [0,2,4,4,4,5,7]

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
var legend: Control
var details: Control
var detail_name: Label
var detail_finish: Label
var detail_stats := []
var detail_power: Label
var slot_icons := {}
var hint: Label
var instruction: Label
var step_label: Label
var lesson_index := 0
var hand_cards := []
var suggestion := {}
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
	app.nav.show()
	lesson_index = 0
	rng.randomize()
	var style = app.data.rival
	rival = RIVALS.get(style,"Moss")
	if scenario=="tutorial": rival="Moss"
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
	# Starter loans can wear a collected finish without editing the saved deck.
	# Custom decks always keep the exact copy chosen by their owner.
	var showcase := {}
	if app.data.selected < app.starters.size():
		for copy in app.data.cards:
			if copy.get("preferred",false) or (copy.finish!="standard" and not showcase.has(copy.id)):
				showcase[copy.id]=copy.uid
	for lane in 3:
		if player.board[lane]:
			board_refs[lane]=showcase.get(player.board[lane].id,"")
	for id in player.hand + player.deck:
		var uid = "loan-"+id
		for ref in refs:
			if app.resolve(ref).id == id:
				uid = ref
				refs.erase(ref)
				break
		hand_refs.append(showcase.get(id,uid))
	last = "Bring your rival’s score down to zero." if scenario.is_empty() else "Practice table · Round 5"
	if scenario=="tutorial": last="Bring Moss from 7 to zero to win."
	chosen.clear()
	hovered.clear()
	busy = false
	dragging = false
	render()

func lane_rect(side: int, index: int) -> Rect2:
	return Rect2(449+index*198,134 if side else 400,146,204)

func hand_rect(index: int) -> Rect2:
	var count = game.players[0].hand.size()
	var n = index - (count-1)*0.5
	# Leave room for the projecting badges before fanning a larger hand.
	var gap = minf(176,596.0/maxi(1,count-1))
	return Rect2(647+gap*n,664+minf(absf(n),2)*3,146,204)

func panel(parent, x, y, w, h, color, radius = 10):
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
	var box = panel(field,45,134 if side else 400,287,204,INK,14)
	app.txt(box,rival if side else "You",22,13,142,58,29,AQUA if game.active==side else PAPER,false)
	app.picture(box,"ui_score",165,24,38,38)
	txt(box,p.rings,204,11,65,62,36,GOLD)
	panel(box,22,82,243,2,FIELD,0)
	app.txt(box,"%d energy" % p.energy,22,98,110,40,19,PAPER,false)
	for i in 5:
		var crystal=app.picture(box,"ui_energy",134+i*27,104,27,27)
		if i >= p.energy: crystal.modulate.a=.2
	app.txt(box,"%d in hand" % p.hand.size(),22,144,115,40,18,app.QUIET,false)
	var deck=app.txt(box,"%d in deck" % p.deck.size(),150,144,115,40,18,app.QUIET)
	deck.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT

func card(parent, place: Dictionary, lit: bool):
	var hand=place.has("hand")
	var rect=hand_rect(place.hand) if hand else lane_rect(place.side,place.lane)
	var member=null if hand else game.players[place.side].board[place.lane]
	var frame=app.place(parent,BattleCard.new(),rect.position.x,rect.position.y,146,204)
	frame.setup(app,app.resolve(print_at(place)),member,lit)
	return frame

func render():
	on_table.clear()
	hand_cards.clear()
	slot_icons.clear()
	suggestion = next_action()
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
	input_zone.mouse_exited.connect(clear_hover)
	panel(field,363,96,714,540,INK,22)
	panel(field,407,368,626,2,FIELD,0)
	for side in 2:
		score(side)
		for i in 3:
			var rect = lane_rect(side,i)
			var member = game.players[side].board[i]
			if member:
				var lit = member.ready and side == game.active
				var frame = card(field,{"side":side,"lane":i},lit)
				if scenario=="tutorial" and not side and suggestion.get("from")!=i: frame.modulate=Color(.74,.8,.86)
				on_table[side*3+i] = frame
			else:
				var slot = panel(field,rect.position.x,rect.position.y,146,204,FIELD,12)
				var border = app.style(FIELD,12)
				border.set_border_width_all(2)
				border.border_color=Color(AQUA,.34)
				slot.add_theme_stylebox_override("panel",border)
				if scenario=="tutorial":
					if side: app.picture(slot,"ui_ring",47,50,52,52)
					else: app.picture(slot,"ui_add",45,48,56,56).modulate=AQUA
					txt(slot,"HIT RINGS" if side else "PLACE HERE",0,110,146,40,16,GOLD if side else AQUA)
					if suggestion.get("lane")!=i or side!=int(suggestion.has("from")): slot.modulate.a=.4
				else:
					slot_icons[side*3+i]=app.picture(slot,"ui_target" if side else "ui_add",42,71,62,62)
	var p = game.players[0]
	for i in p.hand.size():
		var id = p.hand[i]
		var ok = not game.active and app.catalog[id].stats.cost <= p.energy and p.board.has(null)
		if scenario=="tutorial": ok=suggestion.get("hand")==i
		var print_card = card(field,{"hand":i},ok)
		hand_cards.append(print_card)
		print_card.rotation = clampf((i - (p.hand.size()-1)*0.5)*0.04,-.08,.08)
	panel(field,1107,96,287,86,INK)
	step_label=txt(field,"ROUND %d / 12" % ceili(game.turn*0.5),1107,102,287,28,16,app.QUIET)
	txt(field,rival+"’s turn" if game.active else "Your turn",1107,121,287,55,31,AQUA)
	panel(field,1107,200,287,216,INK)
	instruction = txt(field,"",1115,213,271,48,24,PAPER)
	panel(field,1126,261,249,2,FIELD,0)
	hint = txt(field,"",1123,267,255,133,19,Color.WHITE)
	panel(field,1107,433,287,203,INK)
	scout = txt(field,"",1121,440,259,188,18,PAPER)
	legend=app.place(field,Control.new(),1107,433,287,203)
	txt(legend,"READ A CARD",0,7,287,37,17,AQUA)
	for i in 3:
		app.picture(legend,["ui_energy","ui_attack","ui_health"][i],47,45+49*i,47,47)
		app.txt(legend,["Energy cost","Attack","Health"][i],111,45+49*i,162,47,20,PAPER,false)
	details=app.place(field,Control.new(),1107,433,287,203)
	detail_name=txt(details,"",6,4,275,37,21,Color.WHITE)
	detail_finish=txt(details,"",6,41,275,24,16,AQUA)
	detail_stats.clear()
	for i in 3:
		detail_stats.append(app.stat(details,["energy","attack","health"][i],0,39+92*i,92,47))
		txt(details,["EN","ATK","HP"][i],64+92*i,75,35,34,15,PAPER)
	detail_power=txt(details,"",12,116,263,78,17,PAPER)
	panel(field,45,683,287,166,INK)
	var opening = game.turn==1 and (lesson_index==0 if scenario=="tutorial" else p.board.count(null)==3)
	txt(field,"YOUR GOAL" if opening else "LAST MOVE",56,694,265,36,17,AQUA)
	txt(field,last,60,732,257,108,17)
	if scenario=="tutorial":
		app.btn(self,"Keywords",1110,662,280,56,app.keywords,BLUE,20)
	var done = suggestion.is_empty() and not game.active
	var button_y = 741 if scenario=="tutorial" else 711
	var button = app.btn(self,"Waiting…" if game.active else "End turn",1107,button_y,287,78,pass_turn,AQUA if done else FIELD,26)
	button.disabled = game.active == 1 or game.winner != null or (scenario=="tutorial" and not done)
	button.visible = scenario!="tutorial" or done
	if not game.active and button.visible: txt(field,"Space to end turn",1107,button_y+87,287,38,16,app.QUIET)
	overlay = Control.new()
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	overlay.z_index=2
	add_child(overlay)
	overlay.draw.connect(draw_aim)
	update_hint()
	if game.winner != null:
		result()

func next_action() -> Dictionary:
	if game.active or game.winner!=null: return {}
	if scenario=="tutorial": return {} if LESSON[lesson_index].kind=="end" else LESSON[lesson_index]
	# Outside the lesson the sidebar only needs to know which actions remain.
	var available = {}
	for move in rules.moves(rules.view(game)):
		if move.kind=="shot": return {"kind":"shot"}
		if move.kind=="play": available={"kind":"play"}
	return available

func pass_turn():
	if not game.active and not busy:
		commit({"kind":"end"})

func hit(pos: Vector2) -> Dictionary:
	# The prompts themselves are clickable, just like their cards and slots.
	if scenario=="tutorial" and (chosen.is_empty() or dragging) and not suggestion.is_empty():
		var focus=hand_rect(suggestion.hand) if suggestion.has("hand") else lane_rect(0,suggestion.from)
		if Rect2(focus.position-Vector2(12,46),Vector2(170,50)).has_point(pos):
			return {"hand":suggestion.hand} if suggestion.has("hand") else {"side":0,"lane":suggestion.from}
	if not chosen.is_empty():
		var side=int(chosen.has("lane"))
		for i in 3:
			var rect=lane_rect(side,i)
			var target={"side":side,"lane":i}
			if not Rect2(rect.position.x-11,rect.position.y-38,168,41).has_point(pos): continue
			if not side and scenario!="tutorial" and placement_hint(i).is_empty(): continue
			if not rules.preview(game,action(target)).is_empty():
				return target
	for side in 2:
		for i in 3:
			if lane_rect(side,i).has_point(pos):
				return {"side":side,"lane":i}
	for i in range(game.players[0].hand.size()-1,-1,-1):
		var rect=hand_rect(i)
		var rise=10+26*hand_cards[i].lift
		if rect.grow_side(SIDE_TOP,rise).has_point(pos):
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
	if scenario=="tutorial" and suggestion.get("lane")!=target.lane: return {}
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
	if scenario=="tutorial" and not chosen.is_empty():
		if chosen.has("hand") and chosen.hand!=suggestion.get("hand"): chosen={}
		elif chosen.has("lane") and chosen.lane!=suggestion.get("from"): chosen={}
	hovered = place
	update_hint()

func clear_hover():
	if not busy and not dragging and not hovered.is_empty() and is_instance_valid(overlay):
		hovered={}
		update_hint()

func card_at(place: Dictionary):
	if place.has("hand"): return hand_cards[place.hand]
	if place.has("side"): return on_table.get(place.side*3+place.lane)
	return null

func pointer(event):
	if busy or game.winner != null:
		return
	if not (event is InputEventMouseButton or event is InputEventMouseMotion):
		return
	var pos = input_zone.position + event.position
	var next = hit(pos)
	if chosen.is_empty() or chosen==next:
		var under_pointer=card_at(next)
		if under_pointer: under_pointer.track(pos)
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
			ghost = card(self,chosen,true)
			ghost.z_index=4
			ghost.modulate.a = 0.85
		ghost.position = pos - Vector2(73,102)
		if not rules.preview(game,action(hovered)).is_empty():
			ghost.position = lane_rect(0,hovered.lane).position
	update_hint()

func print_at(place: Dictionary) -> String:
	if place.has("hand"): return hand_refs[place.hand]
	if place.side==0 and not board_refs[place.lane].is_empty(): return board_refs[place.lane]
	return "loan-"+id_at(place)

func inspect_hovered():
	if not id_at(hovered).is_empty(): app.inspect(print_at(hovered))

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
	var focus=hovered if chosen.is_empty() else chosen
	var id = id_at(focus)
	var p = game.players[0]
	var board = p.board
	legend.visible=id.is_empty() and scenario!="tutorial"
	scout.visible=scenario=="tutorial"
	details.visible=not id.is_empty() and not scout.visible
	if details.visible:
		var d=app.catalog[id].stats
		var hp=game.players[focus.side].board[focus.lane].hp if focus.has("side") else d.hp
		var title=app.catalog[id].name
		detail_name.text=title
		detail_name.add_theme_font_size_override("font_size",17 if title.length()>21 else 21)
		detail_finish.text=card_at(focus).finish_name
		for i in 3: detail_stats[i].text=str(int([d.cost,d.atk,hp][i]))
		detail_power.text=d.ability+"  ·  "+d.text
	for i in hand_cards.size():
		var raised=scenario!="tutorial" and focus.get("hand")==i
		hand_cards[i].highlight(raised)
	for slot in on_table:
		on_table[slot].highlight(scenario!="tutorial" and chosen.is_empty() and focus.has("side")
			and focus.side*3+focus.lane==slot)
	for slot in slot_icons:
		var target={"side":int(slot>=3),"lane":slot%3}
		var active=not rules.preview(game,action(target)).is_empty()
		var icon=slot_icons[slot]
		icon.modulate=GOLD if active else AQUA
		if not active: icon.modulate.a=.6 if chosen.is_empty() else .24
		if active and slot>=3 and target==hovered: icon.modulate.a=.12
	var info = rules.preview(game,action(hovered))
	var lanes=["left","middle","right"]
	input_zone.mouse_default_cursor_shape=CURSOR_POINTING_HAND if not id.is_empty() or not info.is_empty() else CURSOR_ARROW
	if game.active:
		instruction.text = "Rival’s turn"
		hint.text = rival + " is lining up a move. Your Buddies recharge next turn."
	elif suggestion.is_empty():
		instruction.text="Turn complete"
		hint.text="Press End turn to recharge. Your Buddies can shoot again next turn."
	elif not info.is_empty() and chosen.has("hand"):
		instruction.text=lanes[hovered.lane].capitalize()+" lane"
		var d = app.catalog[id].stats
		var hp = int(d.hp) + int(d.ability=="Center" and hovered.lane==1)
		var ready = "Ready now" if d.ability=="Quickshot" else "Ready next turn"
		hint.text = "%s the %s + slot.\n%d HP · %s\n%d energy left" % ["Release on" if dragging else "Click",lanes[hovered.lane],hp,ready,p.energy-d.cost]
	elif not info.is_empty():
		instruction.text="Bank shot!" if info.bank else "Straight shot"
		hint.text = "%s the top %s lane.\n%s" % ["Release on" if dragging else "Click",lanes[hovered.lane],info.text]
	elif (scenario == "banks" and game.turn == 9 and board[0] and board[0].ready
			and board[0].id == "orbot" and board[1] and board[1].id == "cheese"
			and (chosen.is_empty() or chosen.get("lane") == 0)):
		instruction.text="Try a bank"
		hint.text = "Click Orbot, then the top middle lane. The shot bounces off Cheese for 5 Rings!"
	elif chosen.has("hand"):
		instruction.text="Place a Buddy"
		hint.text="Click a gold + slot in your bottom row." if not dragging else "Drop your Buddy on a gold + slot in your bottom row."
	elif chosen.has("lane"):
		instruction.text="Aim your shot"
		hint.text="Pick a lit target above. A gold path bounces off a neighbor for extra damage."
	elif hovered.has("hand") and app.catalog[id].stats.cost>p.energy:
		instruction.text="Low energy"
		hint.text="This Buddy costs %d energy. You have %d. Pick a lit card instead." % [app.catalog[id].stats.cost,p.energy]
	elif suggestion.kind=="shot":
		instruction.text="Take a shot"
		hint.text="Click a READY Buddy, then aim above. Crossed swords mean an open lane."
	else:
		instruction.text="Pick a card"
		hint.text="Pick a card marked PLAY, then click any + in your row."
	if scenario=="tutorial" and game.winner==null:
		var step=STEP_START[lesson_index]+int(not chosen.is_empty())
		step_label.text="STEP %d OF 9" % (step+1)
		if game.active:
			instruction.text="Watch Moss"
			hint.text="Moss puts Cubot in front of Orbot to block your next shot."
			scout.text="A defender takes the hit instead of the player’s Rings."
		else:
			instruction.text=STEPS[step][0]
			hint.text=STEPS[step][1]
			scout.text=STEPS[step][2]
	overlay.queue_redraw()

func path_for(m: Dictionary) -> PackedVector2Array:
	var points = PackedVector2Array([lane_rect(game.active,m.from).get_center()])
	if m.from != m.lane:
		points.append(lane_rect(game.active,m.lane).get_center())
	points.append(lane_rect(1-game.active,m.lane).get_center())
	return points

func draw_aim():
	var points = flight
	if scenario=="tutorial" and not suggestion.is_empty() and chosen.is_empty() and not busy and game.winner==null:
		var focus=hand_rect(suggestion.hand) if suggestion.has("hand") else lane_rect(0,suggestion.from)
		glow_frame(focus,GOLD,true)
		aim_tag(Vector2(focus.get_center().x,focus.position.y-24),"CLICK HERE",GOLD)
	if not chosen.is_empty():
		var side = int(chosen.has("lane"))
		var origin = lane_rect(0,chosen.lane) if side else hand_rect(chosen.hand)
		if chosen.has("hand") and not app.data.reduced and scenario!="tutorial":
			origin.position.y-=16
			origin=origin.grow(7)
		glow_frame(origin,PAPER,true)
		for i in 3:
			var info = rules.preview(game,action({"side":side,"lane":i}))
			if info.is_empty():
				continue
			var rect = lane_rect(side,i)
			var hot = scenario=="tutorial" or (hovered.get("side") == side and hovered.get("lane") == i)
			var color = GOLD if not side or info.bank else AQUA
			glow_frame(rect,color,hot)
			var msg = ""
			if side:
				var verb = "BANK" if info.bank else "SHOT"
				var goal = "HP"
				if info.direct:
					goal = "RING" if info.damage==1 else "RINGS"
				if not info.damage: msg="BREAK SHIELD"
				elif info.ko and info.direct: msg="WIN  ·  −%d RINGS"%info.damage
				else: msg="%s  −%d %s" % [verb,info.damage,"KO" if info.ko else goal]
			else:
				msg = placement_hint(i)
				if scenario=="tutorial": msg="PLACE HERE"
			var top = Vector2(rect.get_center().x,rect.position.y-14 if side else 368)
			if not msg.is_empty(): aim_tag(top,msg,PAPER if hot else color)
		var m = suggestion if scenario=="tutorial" else action(hovered)
		if m.get("kind") == "shot" and not rules.preview(game,m).is_empty():
			points = path_for(m)
	if points.is_empty():
		return
	var hue = GOLD if points.size()==3 else AQUA
	for i in range(1,points.size()):
		var a = points[i-1]
		var b = points[i]
		var dir = a.direction_to(b)
		var wing = dir.orthogonal()
		overlay.draw_line(a,b,Color(hue,0.2),23,true)
		overlay.draw_line(a,b,INK,12,true)
		overlay.draw_dashed_line(a,b,hue,6,12)
		var tip = a.lerp(b,0.57)
		overlay.draw_colored_polygon(PackedVector2Array([tip+dir*11,tip-dir*13+wing*15,tip-dir*13-wing*15]),INK)
		overlay.draw_colored_polygon(PackedVector2Array([tip+dir*5,tip-dir*10+wing*10,tip-dir*10-wing*10]),hue)
	if points.size()==3:
		var relay = points[1]
		overlay.draw_circle(relay,24,INK,false,9,true)
		overlay.draw_circle(relay,24,hue,false,4,true)
	if flight.is_empty():
		# A stationary reticle keeps the intended endpoint clear until release.
		var end = points[-1]
		overlay.draw_circle(end,25,INK,false,10,true)
		overlay.draw_circle(end,25,hue,false,5,true)
		for i in 4:
			var axis = Vector2.RIGHT.rotated(i*PI*0.5)
			overlay.draw_line(end+axis*16,end+axis*36,PAPER,4,true)

func commit(m: Dictionary):
	var info = rules.preview(game,m)
	if info.is_empty() or busy:
		return
	if scenario=="tutorial" and m!=LESSON[lesson_index]: return
	busy = true
	dragging = false
	chosen = {}
	hovered = {}
	var side = game.active
	if m.kind == "shot" and not app.data.reduced and (not side or app.data.speed > 0):
		flight = path_for(m)
		progress = 0.0
		bump(side,m.from)
		var spin=app.picture(overlay,"ui_attack",flight[0].x-29,flight[0].y-29,58,58)
		spin.pivot_offset=spin.size*.5
		overlay.queue_redraw()
		var tween = create_tween()
		tween.tween_method(fly.bind(spin),0.0,1.0,0.42 if info.bank else 0.25)
		await tween.finished
		flight.clear()
	if not side and m.kind == "play":
		board_refs[m.lane] = hand_refs.pop_at(m.hand)
	rules.apply(game,m)
	if scenario=="tutorial": lesson_index+=1
	if not side or app.data.speed>0:
		if m.kind=="shot": app.sound("ring_a" if info.direct else "enemy" if info.ko else "bumper")
		elif m.kind=="play": app.sound("score")
	if m.kind != "end":
		var outcome=info.text
		if info.get("direct",false):
			outcome="%s · %d damage" % ["Bank shot" if info.bank else "Straight shot",info.damage]
		last = (rival if side else "You") + " · " + outcome
	busy = false
	render()
	if not app.data.reduced and m.kind != "end" and (side == 0 or app.data.speed > 0):
		impact(side,m,info)
	if game.winner != null:
		if scenario=="tutorial":
			app.data.tutorial_done=true
			app.persist()
			return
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
			commit(LESSON[lesson_index] if scenario=="tutorial" else rules.bot(rules.view(game),app.data.rival,rng))

func fly(amount: float, spin: Control):
	if flight.size()==3 and progress < 0.5 and amount >= 0.5:
		for i in 3:
			if lane_rect(game.active,i).has_point(flight[1]):
				bump(game.active,i)
				break
		app.sound("bumper")
	progress = amount
	spin.position=shot_point(amount)-spin.pivot_offset
	spin.rotation=amount*TAU*(1.0 if flight.size()==3 else .65)

func impact(side: int, m: Dictionary, info: Dictionary):
	var placement = m.kind == "play"
	var target = side if placement else 1-side
	var frame = on_table.get(target*3+m.lane)
	if frame:
		frame.scale = Vector2.ONE * (1.19 if placement else 0.86)
		frame.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(frame,"scale",Vector2.ONE,0.28)
	var center = lane_rect(target,m.lane).get_center()
	if placement:
		return
	if info.direct:
		for i in mini(5,info.damage):
			var ring = app.picture(field,"ui_ring",center.x-17,center.y-17,34,34)
			ring.pivot_offset = Vector2(17,17)
			var arc = ring.create_tween().set_parallel(true)
			var offset = (i - (mini(5,info.damage)-1)*0.5)*41
			arc.tween_property(ring,"position:x",ring.position.x+offset,0.46)
			arc.tween_property(ring,"position:y",ring.position.y-81+absf(offset)*0.25,0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			arc.tween_property(ring,"position:y",ring.position.y+7,0.22).set_delay(0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
			arc.tween_property(ring,"modulate:a",0.0,0.18).set_delay(0.32)
			arc.chain().tween_callback(ring.queue_free)
	var message = "SHIELD BREAK!" if info.damage==0 else "−%d %s" % [info.damage,"RINGS" if info.direct else "HP"]
	if info.ko:
		message = "FINISH!" if info.direct else "KO!   −%d" % info.damage
	if info.bank:
		message = "BANK!  " + message
	var pop = txt(field,message,center.x-160,center.y-22,320,58,32,GOLD if info.bank or info.direct else AQUA)
	pop.add_theme_constant_override("outline_size",9)
	pop.add_theme_color_override("font_outline_color",INK)
	var tween = pop.create_tween().set_parallel(true)
	tween.tween_property(pop,"position:y",pop.position.y-39,0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(pop,"modulate:a",0.0,0.19).set_delay(0.44)
	tween.chain().tween_callback(pop.queue_free)

func shot_point(t: float) -> Vector2:
	var distance = t*(flight.size()-1)
	var index = mini(floori(distance),flight.size()-2)
	return flight[index].lerp(flight[index+1],distance-index)

func bump(side: int, lane: int):
	var frame = on_table.get(side*3+lane)
	if frame:
		var spring = frame.create_tween()
		spring.tween_property(frame,"scale",Vector2(1.09,0.92),0.055)
		spring.tween_property(frame,"scale",Vector2.ONE,0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func glow_frame(rect: Rect2, color: Color, hot: bool):
	var style = app.style(Color(color,0.08 if hot else 0.02),18)
	style.set_border_width_all(5 if hot else 3)
	style.border_color = PAPER if hot else color
	overlay.draw_style_box(style,rect.grow(7))

func aim_tag(center: Vector2, text: String, color: Color):
	var box = Rect2(center-Vector2(81,17),Vector2(162,34))
	overlay.draw_style_box(app.style(INK,16),box.grow(3))
	overlay.draw_style_box(app.style(color,14),box)
	var font = app.heavy
	var px = 16
	while px>11 and font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>150:
		px -= 1
	overlay.draw_string(font,box.position+Vector2(0,22),text,HORIZONTAL_ALIGNMENT_CENTER,162,px,INK)

func placement_hint(lane: int) -> String:
	var p = game.players[0]
	var ability = app.catalog[p.hand[chosen.hand]].stats.ability
	match ability:
		"Center":
			if lane==1: return "CENTER +1 HP"
		"Rail":
			if lane!=1: return "EDGE +1 ATK"
		"Cover":
			var count = 0
			for i in 3:
				if absi(lane-i)==1 and p.board[i] and not p.board[i].shield:
					count += 1
			if count: return "SHIELD +%d" % count
		"Quickshot": return "FIRE NOW"
		"Shield": return "SHIELD UP"
		"Rescue":
			if p.rings < 12: return "+%d RINGS" % mini(2,12-p.rings)
		"Scout":
			if not p.deck.is_empty(): return "DRAW 1"
	return ""

func result():
	app.nav.hide()
	var shade = panel(self,0,0,1440,900,Color("061229b8"),0)
	shade.mouse_filter = MOUSE_FILTER_STOP
	if scenario=="tutorial":
		var trophy=panel(self,388,238,664,427,INK,16)
		app.picture(trophy,"ui_trophy",268,-58,129,130)
		txt(trophy,"ACT CLEAR!",26,79,612,78,52,GOLD)
		txt(trophy,"You bounced a shot off Cheese and took all 5 Rings.",38,163,588,75,22,PAPER)
		txt(trophy,"In a full game you both start with 12 Rings.",32,249,600,48,20,AQUA)
		app.btn(trophy,"Home",45,317,167,71,app.go.bind("home"),FIELD,21)
		app.btn(trophy,"Play a full match",228,317,389,71,app.go.bind("battle"),GOLD,25)
		if not app.data.reduced:
			trophy.pivot_offset=trophy.size*.5
			trophy.scale=Vector2.ONE*.68
			trophy.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(trophy,"scale",Vector2.ONE,.32)
		return
	panel(self,435,310,570,290,INK,16)
	txt(self,"BANK SHOT",435,327,570,36,22,AQUA)
	txt(self,["Victory!","Defeat","Draw!"][game.winner],435,365,570,80,56,GOLD)
	txt(self,"You   %d  :  %d   %s" % [game.players[0].rings,game.players[1].rings,rival],435,447,570,42,26,PAPER)
	app.btn(self,"Rematch",489,514,216,57,start,GOLD)
	app.btn(self,"Main menu",735,514,216,57,app.go.bind("home"),FIELD)
