extends RefCounted
## Capture the old layout, then animate the new view. An interruption can
## discard the entire view without changing the outcome of a move.

const GOLD := Color("ffda45")
const AQUA := Color("70e1ff")
const CORAL := Color("ff7181")
const MINT := Color("72f6b6")

var hand := []
var rings := []
var energy := []
var played_from: Vector2
var played_angle: float
var turn: int
var outgoing: Control

func _init(table, move: Dictionary, info: Dictionary):
	turn=table.game.turn
	for player in table.game.players:
		rings.append(player.rings)
		energy.append(player.energy)
	for card in table.hand_cards:
		hand.append([card.position,card.rotation])
	if move.kind=="play":
		if table.game.active:
			played_from=Vector2(300,86)
			played_angle=-.14
		else:
			var source=hand.pop_at(move.hand)
			played_from=source[0]
			played_angle=source[1]
	elif move.kind=="shot" and info.ko and not info.direct:
		outgoing=table.on_table[(1-table.game.active)*3+move.lane]

func show(table, side: int, move: Dictionary, info: Dictionary):
	if move.kind=="play" or table.game.turn!=turn:
		for i in table.hand_cards.size():
			var card=table.hand_cards[i]
			if i>=hand.size():
				card.glide_from(card.position+Vector2(90,145),.19,.25,26.0)
			elif hand[i][0]!=card.position:
				card.glide_from(hand[i][0],hand[i][1],.17)
	if move.kind=="play":
		var card=table.on_table[side*3+move.lane]
		var distance=played_from.distance_to(card.position)
		var duration=clampf(distance/1500.0,.085,.24)
		card.glide_from(played_from,played_angle,duration,minf(32.0,distance*.10))
		card.travel.tween_callback(card.flash)
		card.travel.tween_callback(pulse.bind(table.field,table.lane_rect(side,move.lane).get_center(),AQUA,89.0))
	elif move.kind=="shot":
		impact(table,1-side,move,info)
	for player in 2:
		var after=table.game.players[player]
		if after.rings!=rings[player]:
			var gain=after.rings>rings[player]
			var label=table.ring_totals[player]
			label.pivot_offset=label.size*.5
			label.modulate=MINT if gain else CORAL
			label.scale=Vector2.ONE*1.25
			var tick=label.create_tween().set_parallel(true)
			tick.tween_property(label,"scale",Vector2.ONE,.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tick.tween_property(label,"modulate",Color.WHITE,.44)
			pulse(table.field,table.score_icons[player].global_position+Vector2(19,19)-table.global_position,MINT if gain else GOLD,34.0)
		var recharge=table.game.turn!=turn and player==table.game.active
		for i in table.crystals[player].size():
			var crystal=table.crystals[player][i]
			if recharge and i<after.energy:
				crystal.modulate.a=.2
				crystal.create_tween().tween_property(crystal,"modulate:a",1.0,.11).set_delay(i*.055)
			elif i>=after.energy and i<energy[player]:
				crystal.modulate.a=1.0
				crystal.create_tween().tween_property(crystal,"modulate:a",.2,.18)
	if table.game.turn!=turn:
		var title=table.turn_label
		title.modulate.a=.25
		title.create_tween().tween_property(title,"modulate:a",1.0,.22)

func impact(table, target: int, move: Dictionary, info: Dictionary):
	var center=table.lane_rect(target,move.lane).get_center()
	var direction=Vector2.UP if target else Vector2.DOWN
	var frame=table.on_table.get(target*3+move.lane)
	var tint=GOLD if info.direct else AQUA if info.damage==0 else CORAL
	var message="−%d HP" % info.damage
	if info.direct:
		var count=mini(info.damage,rings[target])
		message="−%d %s" % [count,"RING" if count==1 else "RINGS"]
		scatter(table,center,count)
	elif outgoing:
		# The old field is queued for deletion. Keep just the defeated print
		# for a short follow-through, with no input or game state attached.
		outgoing.reparent(table.field,false)
		outgoing.z_index=3
		var exit=outgoing.create_tween().set_parallel(true)
		exit.tween_property(outgoing,"position",outgoing.position+direction*57,.25).set_trans(Tween.TRANS_QUAD)
		exit.tween_property(outgoing,"rotation",direction.y*.19,.25)
		exit.tween_property(outgoing,"modulate:a",0.0,.18).set_delay(.055)
		exit.chain().tween_callback(outgoing.queue_free)
		message="K.O."
	elif frame:
		frame.flash(tint)
		frame.recoil(direction*11)
		if info.damage==0:
			message="SHIELD BREAK"
			var shield=table.app.picture(table.field,"ui_shield",center.x-36,center.y-44,72,72)
			shield.pivot_offset=shield.size*.5
			var fade=shield.create_tween().set_parallel(true)
			fade.tween_property(shield,"scale",Vector2.ONE*1.55,.29).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			fade.tween_property(shield,"modulate:a",0.0,.21).set_delay(.08)
			fade.chain().tween_callback(shield.queue_free)
	pulse(table.field,center,tint,100.0 if info.ko else 78.0)
	var pop=table.txt(table.field,message,center.x-134,center.y-16,268,55,31,tint)
	pop.z_index=6
	pop.add_theme_constant_override("outline_size",8)
	pop.add_theme_color_override("font_outline_color",table.INK)
	var tween=pop.create_tween().set_parallel(true)
	tween.tween_property(pop,"position:y",pop.position.y-43,.48).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(pop,"modulate:a",0.0,.18).set_delay(.38)
	tween.chain().tween_callback(pop.queue_free)

func scatter(table, center: Vector2, count: int):
	for i in count:
		var ring=table.app.picture(table.field,"ui_ring",center.x-16,center.y-16,32,32)
		ring.z_index=4
		ring.pivot_offset=Vector2(16,16)
		var offset=i-(count-1)*.5
		var arc=ring.create_tween().set_parallel(true)
		arc.tween_property(ring,"position:x",ring.position.x+offset*55,.49)
		arc.tween_property(ring,"position:y",ring.position.y-100+absf(offset)*16,.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		arc.tween_property(ring,"position:y",ring.position.y+26,.27).set_delay(.23).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		arc.tween_property(ring,"rotation",1.8*offset,.5)
		arc.tween_property(ring,"modulate:a",0.0,.16).set_delay(.34)
		arc.chain().tween_callback(ring.queue_free)

static func pulse(parent: Control, at: Vector2, tint: Color, radius: float):
	var wave=Wave.new()
	wave.mouse_filter=Control.MOUSE_FILTER_IGNORE
	wave.position=at
	wave.z_index=5
	wave.tint=tint
	wave.radius=radius
	parent.add_child(wave)
	var tween=wave.create_tween()
	tween.tween_property(wave,"amount",1.0,.31).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(wave.queue_free)

class Wave extends Control:
	var radius: float
	var tint: Color
	var amount := 0.0:
		set(value):
			amount=value
			queue_redraw()

	func _draw():
		var r=radius*(.36+.64*amount)
		var fade=1.0-amount*amount
		draw_arc(Vector2.ZERO,r,0,TAU,56,Color(tint,fade*.9),1+4*fade,true)
		for i in 8:
			var dir=Vector2.from_angle(i*TAU/8+.18)
			draw_line(dir*(r+3),dir*(r+4+radius*.24*fade),Color(Color.WHITE if i%2 else tint,fade),1+4*fade,true)
