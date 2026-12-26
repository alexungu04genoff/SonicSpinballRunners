extends RefCounted
## The suggested line teaches all twelve abilities in eight rounds.
## Taking another line keeps the same match and switches to live coaching.
const YOU = ["cubot","froggy","wizard_chao","ricky","orbot","cyan_wisp","cheese",
	"chip","dreamcast","chao","dark_chaos","flicky"]
const EMERL = ["dreamcast","pink_wisp","chip","chao","shahra","dark_chaos","red_wisp",
	"orbot","ricky","cheese","cubot","wizard_chao"]
const TOPICS = ["Meet your cards","Attack and block","Protect your Rings","Special abilities",
	"Break a shield","Open a lane","Bumper shots","The winning shot"]
var moves: Array[Dictionary] = []
var help: Array = []

var history: Array[Dictionary] = []
var scripted := true

func prepare(game,rules,data):
	history=[]
	scripted=true
	for side in 2:
		var order=YOU if side==0 else EMERL
		var p=game.players[side]
		p.hand=order.slice(0,4)
		p.deck=order.slice(4)
	# Old saves contain only the length of the forced line. New ones include
	# both players' actual moves so a different play survives a restart.
	var progress=clampi(int(data.get("lesson_step",0)),0,moves.size()-1)
	var previous={}
	for saved in data.get("lesson_moves",moves.slice(0,progress)):
		var move=saved.duplicate()
		for key in ["lane","hand","from"]:
			if move.has(key): move[key]=int(move[key])
		var side=game.active
		var info=rules.apply(game,move)
		if info.is_empty(): break
		if move.kind!="end": previous={"side":side,"move":move,"info":info}
		record(move)
	return previous

func record(move):
	scripted=scripted and history.size()<moves.size() and moves[history.size()]==move
	history.append(move)

func recommend(game,rules,selection):
	var key="hand" if selection.has("hand") else "from"
	var source=selection.get("hand",selection.get("lane"))
	if scripted:
		var next=moves[history.size()]
		if selection.is_empty() or next.get(key)==source:
			return {} if next.kind=="end" else next
	# Rank only reachable moves from the selected card. Never pick a new
	# suggestion at random while the pointer moves.
	var view=rules.view(game)
	var best={}
	var score=-INF
	for move in rules.moves(view):
		if move.kind=="end" or (source!=null and move.get(key)!=source): continue
		var value=rules.rate(view,move,"trickster")
		if value>score:
			score=value
			best=move
	return best

func play(lane,title,reason):
	add({"kind":"play","hand":0,"lane":lane},title,reason)

func shot(origin,lane,title,reason):
	add({"kind":"shot","from":origin,"lane":lane},title,reason)

func end(reason=""):
	add({"kind":"end"},"Recharge",reason)

func add(move,title,reason):
	moves.append(move)
	help.append([title,reason])

func _init():
	# Round 1
	play(0,"Your first card","One blue crystal means 1 energy. That’s enough for Cubot. Gold shows a suggested move. You can try your own.")
	end("Cubot can block right away. He rests until your next turn. Going second gives Emerl 1 extra energy for two turns.")
	play(0,"Scout","Dreamcast draws an extra card for Emerl.")
	end()
	# Round 2
	play(2,"Two energy","You draw a card each turn. Energy refills and grows to 5. Froggy costs 2 and hits harder in an outside lane.")
	shot(0,0,"Attack and HP","Cubot’s blue spin means 1 attack. Dreamcast’s heart shows 3 health. This shot leaves it with 2.")
	end("Each ready Buddy gets one free shot per turn. Dreamcast blocked Cubot, so Emerl kept all 12 Rings.")
	shot(0,0,"Shield","Cubot’s shield stops the whole hit, then breaks.")
	play(1,"Haste","Pink Wisp can shoot on the turn it arrives.")
	shot(1,1,"Open lane","An empty middle lane costs you 2 Rings.")
	end()
	# Round 3
	play(1,"Block the middle","You have 10 Rings left. A Buddy in the middle takes the next hit there and protects your Rings.")
	shot(0,0,"Damage stays","Dreamcast still has 2 health. Cubot will bring it down to 1. Damage stays between turns.")
	shot(2,2,"Side","Froggy’s 1 attack gets a bonus of 1 in an outside lane. With no defender above him, that takes 2 Rings.")
	end("Both scores are 10. Unused energy does not carry over to the next turn.")
	shot(0,0,"Knockout","Cubot leaves at 0 health. Extra damage stops there.")
	shot(1,1,"Blocking","Magician Chao takes the hit. Your Rings are safe.")
	play(2,"Rescue","Chip restores 2 Rings, up to a maximum of 12.")
	end()
	# Round 4
	shot(1,1,"Comeback","You have fewer Rings. Comeback raises Magician Chao’s attack from 2 to 3, enough to knock out Pink Wisp.")
	shot(2,2,"Side bonus","Froggy’s Side bonus works against a defender too. His 2 damage knocks out Chip.")
	play(0,"An empty slot","You can play cards before or after shooting. Four crystals pay for Ricky to guard the left lane.")
	end("Ricky is resting. A resting Buddy still protects its lane and can help with a bounce.")
	shot(0,0,"Blocking","Ricky loses 2 health. Your score stays at 10.")
	play(1,"Center","Chao gets 1 extra health in the middle lane.")
	play(2,"Cover","Shahra gives each neighbor a shield.")
	end()
	# Round 5
	shot(2,1,"Bumper shot","A shot can bounce off a neighbor into their lane for 1 extra damage. Chao’s shield blocks this hit and breaks.")
	shot(1,1,"Break through","Helping a bounce leaves Magician Chao’s own shot ready. Comeback gives him the 3 attack needed to defeat Chao.")
	shot(0,0,"Last defender","Dreamcast has 1 health left. Once it’s gone, Ricky has a clear shot at Emerl’s Rings next turn.")
	end("All three spaces are full. You can leave energy unused. A free space opens when one of your Buddies leaves.")
	play(1,"Smash","Dark Chaos Chao deals 1 extra damage to defenders.")
	shot(2,2,"Health","Injured Buddies still shoot at full strength.")
	end()
	# Round 6
	shot(0,0,"Face","Ricky gets 1 extra damage against Rings. His 3 attack takes 4 Rings. Emerl drops from 12 to 8.")
	shot(1,1,"In the lead","Comeback switches off while you’re ahead. Magician Chao deals his usual 2 damage to Dark Chaos Chao.")
	shot(2,2,"Plan ahead","Froggy deals 2. Shahra will survive with 1 health, so the right lane is still blocked.")
	end("After round 12, the higher Ring count wins. Equal scores draw. Taking the last Ring wins sooner.")
	shot(1,1,"Smash lands","Magician Chao takes all 4 damage.")
	shot(2,2,"Room to rebuild","Froggy falls. Two of your spaces are free again.")
	end()
	# Round 7
	play(2,"Five energy","Orbot costs 2. That leaves 3 crystals for Cyan Wisp.")
	play(1,"Your own Haste","Cyan Wisp costs your last 3 crystals. Haste gives it a shot this turn.")
	shot(1,0,"Bank shot","A bank shot is another name for a Bumper shot. A bounce off Ricky reaches the open lane for 2 attack plus 1.")
	shot(0,1,"Return the favor","Cyan Wisp already fired. It can still help Ricky bounce a shot into Dark Chaos Chao.")
	end("Emerl has 5 Rings. Orbot’s lane is blocked, but a neighbor could help him bounce around it.")
	play(1,"A new neighbor","Red Wisp can help with a bounce even while resting.")
	shot(2,1,"Rivals bounce too","Shahra bounces off Red Wisp for 3 damage.")
	end()
	# Round 8
	play(1,"Bounce Assist","Cheese adds 1 more damage when another Buddy bounces a shot off him. He can help twice this turn.")
	shot(0,1,"Clear the route","Ricky’s bounce removes Red Wisp. That’s 3 attack, 1 for the bounce and 1 from Cheese.")
	shot(2,1,"Bounce Boost","Orbot has 2 attack. Add 1 for the bounce, 1 for Bounce Boost and 1 from Cheese. That’s the last 5 Rings!")

func explain(table,move):
	var game=table.game
	var round_number=ceili(game.turn*.5)
	var i=history.size()
	table.chapter.text="TUTORIAL   /   "+(TOPICS[round_number-1].to_upper() if scripted else "OPEN PLAY")
	table.step_label.text=("LESSON  %d / 8" if scripted else "ROUND  %d / 12") % round_number
	if scripted and (move.is_empty() or move==moves[i]):
		table.instruction.text=help[i][0]
		table.hint.text=help[i][1]
		if i==0 and not table.chosen.is_empty():
			table.instruction.text="Your lanes"
			table.hint.text="Each + is a spot on your side. A Buddy guards the lane directly above it."
	elif move.is_empty() or move.kind=="end":
		table.instruction.text="Recharge"
		table.hint.text="Energy refills and resting Buddies can fire on their next turn. The player with more Rings after round 12 wins."
	elif move.kind=="play":
		var card=table.app.catalog[game.players[game.active].hand[move.hand]]
		table.instruction.text=card.stats.ability
		table.hint.text=card.name+" · "+card.stats.text
	else:
		var info=table.rules.preview(game,move)
		table.instruction.text="Bumper shot" if info.bank else "Straight shot"
		table.hint.text=info.text+"\n"+("An open lane costs Rings." if info.direct else "A defender protects the Rings.")
