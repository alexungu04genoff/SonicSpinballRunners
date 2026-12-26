extends RefCounted

# Independent native implementation of the same table as ../rules.js.
# Collectible properties never enter the match state or opponent view.
var catalog: Dictionary

func _init(cards: Dictionary):
	catalog = cards

func unit(id: String, ready := true) -> Dictionary:
	var d = catalog[id].stats
	return {"id":id, "hp":int(d.hp), "shield":d.ability == "Shield", "ready":ready}

func deal(ids: Array, rng: RandomNumberGenerator) -> Dictionary:
	var deck = ids.duplicate()
	for i in range(deck.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var temp = deck[i]
		deck[i] = deck[j]
		deck[j] = temp
	for i in deck.size():
		if catalog[deck[i]].stats.cost == 1:
			if i >= 4:
				var temp = deck[0]
				deck[0] = deck[i]
				deck[i] = temp
			break
	return {"rings":12, "energy":1, "deck":deck.slice(4), "hand":deck.slice(0,4),
		"board":[null,null,null]}

func create(a: Array, b: Array, deal_seed: int, scenario := "") -> Dictionary:
	if a.size() != 12 or b.size() != 12:
		return {}
	for id in a + b:
		if not catalog.has(id):
			return {}
	var rng = RandomNumberGenerator.new()
	rng.seed = deal_seed
	var p = deal(a,rng)
	var q = deal(b,rng)
	var game = {"players":[p,q], "active":0, "winner":null, "turn":1}
	if scenario.is_empty():
		return game
	if scenario=="tutorial":
		# A short scripted endgame. The regular rules resolve every play and shot.
		p.hand=["orbot","cheese"]
		p.energy=2
		p.board[2]=unit("froggy")
		q.hand=["cubot"]
		q.rings=7
		p.deck.clear()
		q.deck.clear()
		return game
	game.turn = 9
	p.energy = 5
	if scenario == "banks":
		p.board = [unit("orbot"),unit("cheese"),unit("froggy")]
		q.board = [unit("cubot"),null,unit("koco")]
	elif scenario == "shield":
		p.board = [unit("froggy"),unit("chao"),null]
		p.hand[0] = "hero_chaos"
		q.board = [null,unit("blue_wisp"),unit("dark_chaos")]
	elif scenario.begins_with("try:") and catalog.has(scenario.substr(4)):
		p.rings = 9
		p.board[0] = unit("orbot")
		p.hand[0] = scenario.substr(4)
		q.board[1] = unit("froggy")
	else:
		return {}
	return game

func view(s: Dictionary) -> Dictionary:
	var result = {"players":[], "active":s.active, "winner":s.winner, "turn":s.turn}
	for side in 2:
		var p = s.players[side]
		result.players.append({"board":p.board.duplicate(true), "rings":p.rings, "energy":p.energy,
			"hand":p.hand.duplicate() if side == s.active else [], "hand_count":p.hand.size(),
			"deck_count":p.deck.size()})
	return result

func preview(s: Dictionary, m: Dictionary) -> Dictionary:
	if s.winner != null:
		return {}
	var kind = m.get("kind")
	if kind == "end":
		return {"text":"End turn"}
	var lane = m.get("lane")
	if typeof(lane) != TYPE_INT or lane < 0 or lane > 2:
		return {}
	var p = s.players[s.active]
	var q = s.players[1 - s.active]
	if kind == "play":
		var hand = m.get("hand")
		if typeof(hand) != TYPE_INT or hand < 0 or hand >= p.hand.size() or p.board[lane]:
			return {}
		var card = catalog[p.hand[hand]]
		if card.stats.cost > p.energy:
			return {}
		return {"text":card.name + " · " + card.stats.text}
	var origin = m.get("from")
	if kind != "shot" or typeof(origin) != TYPE_INT or origin < 0 or origin > 2:
		return {}
	if not p.board[origin] or not p.board[origin].ready:
		return {}
	var bank = origin != lane
	if bank and (absi(origin-lane) != 1 or not p.board[lane]):
		return {}
	var target = q.board[lane]
	var d = catalog[p.board[origin].id].stats
	var damage = int(d.atk) + int(bank)
	match d.ability:
		"Side": damage += int(origin != 1)
		"Bounce Boost": damage += int(bank)
		"Smash": damage += int(target != null)
		"Face": damage += int(target == null)
		"Comeback": damage += int(p.rings < q.rings)
	if bank and catalog[p.board[lane].id].stats.ability == "Bounce Assist":
		damage += 1
	if target and target.shield:
		damage = 0
	var ko = damage >= (target.hp if target else q.rings)
	var effect = "%d to %s" % [damage,catalog[target.id].name if target else "Rings"]
	if damage == 0:
		effect = "Break shield"
	elif ko:
		effect += " · KO" if target else " · WIN"
	return {"damage":damage, "bank":bank, "ko":ko, "direct":target == null,
		"text":("Bumper · " if bank else "Straight · ") + effect}

func moves(s: Dictionary) -> Array:
	if s.winner != null:
		return []
	var result = []
	var p = s.players[s.active]
	for lane in 3:
		if not p.board[lane]:
			for i in p.hand.size():
				var play = {"kind":"play","lane":lane,"hand":i}
				if not preview(s,play).is_empty():
					result.append(play)
		for i in 3:
			var shot = {"kind":"shot","lane":lane,"from":i}
			if not preview(s,shot).is_empty():
				result.append(shot)
	result.append({"kind":"end"})
	return result

func draw(p: Dictionary):
	if not p.deck.is_empty():
		p.hand.append(p.deck.pop_front())

func apply(s: Dictionary, m: Dictionary) -> Dictionary:
	var outcome = preview(s,m)
	if outcome.is_empty():
		return {}
	var p = s.players[s.active]
	var q = s.players[1-s.active]
	var lane = m.get("lane",-1)
	if m.kind == "play":
		var id = p.hand.pop_at(m.hand)
		var d = catalog[id].stats
		p.energy -= int(d.cost)
		p.board[lane] = unit(id,d.ability == "Haste")
		match d.ability:
			"Center": p.board[lane].hp += int(lane == 1)
			"Rescue": p.rings = mini(12,p.rings+2)
			"Scout": draw(p)
			"Cover":
				for i in 3:
					if absi(lane-i) == 1 and p.board[i]:
						p.board[i].shield = true
	elif m.kind == "shot":
		p.board[m.from].ready = false
		if outcome.direct:
			q.rings = maxi(0,q.rings-outcome.damage)
			if q.rings == 0:
				s.winner = s.active
		else:
			q.board[lane].shield = false
			q.board[lane].hp -= outcome.damage
			if outcome.ko:
				q.board[lane] = null
	elif s.turn >= 24:
		s.winner = -1 if p.rings == q.rings else int(s.players[1].rings > s.players[0].rings)
	else:
		s.active = 1-s.active
		s.turn += 1
		q.energy = mini(5,ceili(s.turn * 0.5) + int(s.turn in [2,4]))
		for member in q.board:
			if member:
				member.ready = true
		if s.turn > 2:
			draw(q)
	return outcome

func bot(v: Dictionary, style: String, rng: RandomNumberGenerator) -> Dictionary:
	var options = moves(v)
	if options.is_empty():
		return {}
	if options.size() == 1:
		return options[0]
	options.pop_back()
	if style == "random" or (style == "casual" and rng.randf() < 0.4):
		return options[rng.randi_range(0,options.size()-1)]
	var best = {}
	var high = -INF
	for m in options:
		var value = rate(v,m,style) + rng.randf()*0.25
		if value > high:
			high = value
			best = m
	return best

func rate(v: Dictionary, m: Dictionary, style: String) -> float:
	var p = v.players[v.active]
	var target = v.players[1-v.active].board[m.lane]
	var attack = style == "aggressive"
	var guard = style == "defensive"
	var trick = style == "trickster"
	if m.kind == "shot":
		var info = preview(v,m)
		if info.direct and info.ko:
			return 100
		var combo = 2 if trick and info.bank else 0
		if info.direct:
			return combo + info.damage * (4 if attack else 1 if guard else 2)
		var hit = 1 if target.shield else mini(info.damage,target.hp)
		return combo + hit * (3 if guard else 1.6) + (3+catalog[target.id].stats.atk if info.ko else 0)
	var d = catalog[p.hand[m.hand]].stats
	var score = d.atk + d.hp * 0.55 + d.cost * 0.5
	for i in 3:
		var ally = p.board[i]
		if not ally or absi(m.lane-i) != 1:
			continue
		score += 2 if trick else 0.8
		if ally.ready:
			score += 2
		if d.ability == "Cover" and not ally.shield:
			score += 3
	if m.lane == 1:
		score += 0.5
	if target:
		score += 3 if guard else 0 if attack else 1
	match d.ability:
		"Side": score += int(m.lane != 1)
		"Center": score += int(m.lane == 1)
		"Rescue": score += mini(12-p.rings,2)
		"Haste": score += 2
		"Bounce Assist","Bounce Boost": score += 2 if trick else 0.5
	return score
