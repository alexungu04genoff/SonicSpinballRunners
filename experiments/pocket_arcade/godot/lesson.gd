extends RefCounted
## An eight-round match using the normal cards, turns, costs and damage rules.
## Only the opening order and opponents' decisions are scripted.
const YOU = ["cubot","froggy","wizard_chao","ricky","orbot","cyan_wisp","cheese",
	"chip","dreamcast","chao","dark_chaos","flicky"]
const EMERL = ["dreamcast","pink_wisp","chip","chao","shahra","dark_chaos","red_wisp",
	"orbot","ricky","cheese","cubot","wizard_chao"]
const TOPICS = ["Meet your cards","Attack and block","Protect your Rings","Special abilities",
	"Break a shield","Open a lane","Bumper shots","The winning shot"]
var moves: Array[Dictionary] = []
var help: Array = []

func prepare(game,rules,progress):
	for side in 2:
		var order=YOU if side==0 else EMERL
		var p=game.players[side]
		p.hand=order.slice(0,4)
		p.deck=order.slice(4)
	for index in progress:
		rules.apply(game,moves[index])

func play(lane,title,reason):
	add({"kind":"play","hand":0,"lane":lane},title,reason)

func shot(origin,lane,title,reason):
	add({"kind":"shot","from":origin,"lane":lane},title,reason)

func end(reason=""):
	add({"kind":"end"},"End turn",reason)

func add(move,title,reason):
	moves.append(move)
	help.append([title,reason])

func _init():
	# Round 1
	play(0,"Your first card","You and Emerl each have 12 Rings. Take his last Ring to win. Your one blue crystal pays for Cubot.")
	end("Cubot spent your energy. He can block now, but he rests until your next turn. End your turn so Emerl can play.")
	play(0,"Scout","Emerl goes second, so he gets one extra energy in his first two turns. Dreamcast draws him an extra card with Scout.")
	end()
	# Round 2
	play(2,"Two energy","You drew a card. Your crystals refill each turn, growing to five. Froggy costs two. Put him on the edge for a bonus.")
	shot(0,0,"Attack and HP","Cubot is ready. His blue spin means 1 attack. Dreamcast has 3 health, shown by its heart. This hit will leave 2.")
	end("A Buddy shoots once per turn. Firing uses no energy. Dreamcast blocked the shot, so Emerl still has all 12 Rings.")
	shot(0,0,"Shield","Cubot has only 1 health. His shield absorbs this entire 2-damage shot, then breaks.")
	play(1,"Haste","Most new Buddies rest. Pink Wisp has Haste, so it can fire as soon as Emerl plays it.")
	shot(1,1,"Open lane","You have no defender in the middle. Pink Wisp takes 2 of your Rings. Watch your score on the left.")
	end()
	# Round 3
	play(1,"Block the middle","You have 10 Rings left. Fill the empty lane so the next shot hits Magician Chao instead of your Rings.")
	shot(0,0,"Damage stays","Dreamcast still has 2 health. Cubot will bring it down to 1. Damage stays between turns.")
	shot(2,2,"Side","Froggy has 1 attack. His Side ability adds 1 on an outside lane. The lane above him is empty, so take 2 Rings.")
	end("Both scores are 10. Ending a turn refreshes the other side. Unused energy does not carry over.")
	shot(0,0,"Knockout","Cubot lost his shield. When health hits zero, the Buddy leaves. Extra damage does not spill over to your Rings.")
	shot(1,1,"Safe behind a Buddy","Magician Chao takes 2 damage. That leaves 2 health. Your Rings are safe.")
	play(2,"Rescue","Chip gives Emerl back 2 Rings as soon as he lands. Rescue can never raise a score above 12.")
	end()
	# Round 4
	shot(1,1,"Comeback","You have fewer Rings. Comeback raises Magician Chao’s attack from 2 to 3. Knock out Pink Wisp.")
	shot(2,2,"Clear the right","Froggy’s Side bonus still works against a defender. Two damage is just enough to knock out Chip.")
	play(0,"Use the empty slot","You can play cards before or after shooting. Spend four crystals on Ricky to guard the left lane.")
	end("Ricky is resting. A resting Buddy still protects its lane and can help with a bounce.")
	shot(0,0,"Blocking","Dreamcast hits Ricky. Watch his red heart fall from 4 to 2. Your score stays at 10.")
	play(1,"Center","Chao normally has 2 health. Playing in the middle gives it 1 extra health for the rest of its time here.")
	play(2,"Cover","Shahra gives a shield to each friendly neighbor already beside her. Look for the shield on Chao.")
	end()
	# Round 5
	shot(2,1,"Bounce sideways","A Bumper shot bounces off a neighbor into their lane. It adds 1 damage. Chao’s shield stops this shot, but it breaks.")
	shot(1,1,"Break through","Helping a bounce does not use Magician Chao’s shot. Comeback gives him the 3 attack needed to defeat Chao.")
	shot(0,0,"Finish the blocker","Dreamcast has 1 health left. Remove it so Ricky can reach Emerl’s Rings next turn.")
	end("All three spaces are full. You can leave energy unused. A free space opens when one of your Buddies leaves.")
	play(1,"Smash","Dark Chaos Chao has 3 attack. Smash adds 1 against defending Buddies. It gives no extra damage against Rings.")
	shot(2,2,"Watch the heart","Shahra takes 2 health off Froggy. He can still fire at full strength on your next turn.")
	end()
	# Round 6
	shot(0,0,"Face","Ricky gets 1 extra damage when hitting Rings. His 3 attack takes 4 Rings. Emerl drops from 12 to 8.")
	shot(1,1,"Check the score","You are ahead now. Comeback switches off. Magician Chao deals his usual 2 damage to Dark Chaos Chao.")
	shot(2,2,"Plan ahead","Froggy deals 2. Shahra will survive with 1 health, so the right lane is still blocked.")
	end("At the end of round 12, the higher Ring count wins. Equal scores draw. We can win sooner by getting Emerl to zero.")
	shot(1,1,"Smash lands","Dark Chaos Chao hits Magician Chao for 4. Even a big hit only knocks out the defender.")
	shot(2,2,"Room to rebuild","Shahra takes Froggy’s last 2 health. Two of your spaces are free again.")
	end()
	# Round 7
	play(2,"Spend five wisely","You have 5 energy. Orbot costs 2. Play him first and save the other 3 crystals for Cyan Wisp.")
	play(1,"Your own Haste","Use your last 3 crystals on Cyan Wisp. Haste means you can fire even before ending this turn.")
	shot(1,0,"Bank shot","Another name for a Bumper shot is a bank shot. Bounce off Ricky into the open left lane for 2 attack plus 1.")
	shot(0,1,"Return the favor","Bounce off Cyan Wisp. Even though it already fired, it can still help Ricky knock out Dark Chaos Chao.")
	end("Emerl has 5 Rings. Orbot’s lane is blocked. Let’s set up a winning bounce over a neighbor.")
	play(1,"Emerl rebuilds","Emerl fills the middle. His new Buddy is resting, but it can already help another Buddy bounce.")
	shot(2,1,"Rivals bounce too","Shahra bounces off Red Wisp for 3 damage. That knocks out Cyan Wisp. The middle slot is yours again.")
	end()
	# Round 8
	play(1,"Bounce Assist","Cheese adds 1 more damage when another Buddy bounces a shot off him. He can help twice this turn.")
	shot(0,1,"Clear the route","Bounce Ricky off Cheese to remove Red Wisp. That’s 3 attack, 1 for the bounce and 1 from Cheese.")
	shot(2,1,"Bounce Boost","Orbot has 2 attack. Add 1 for the bounce, 1 for his Bounce Boost and 1 from Cheese. Take the last 5 Rings!")

func explain(table):
	var i=table.lesson_index
	var move=moves[i]
	var game=table.game
	var p=game.players[game.active]
	var lane=["left","middle","right"]
	var round_number=ceili(game.turn*.5)
	table.step_label.text="LESSON  %d / 8" % round_number
	table.instruction.text=help[i][0]
	table.scout.text=help[i][1]
	if move.kind=="end":
		table.hint.text="Click End turn to let Emerl play."
	elif move.kind=="play":
		var who=table.app.catalog[p.hand[0]].name
		if game.active: table.hint.text="Emerl will play %s on the %s. Click Watch play." % [who,lane[move.lane]]
		elif table.chosen.is_empty(): table.hint.text="Pick %s in your hand at the bottom." % who
		else: table.hint.text="Place %s on the %s + in your bottom row." % [who,lane[move.lane]]
	else:
		var who=table.app.catalog[p.board[move.from].id].name
		var target=game.players[1-game.active].board[move.lane]
		var name=table.app.catalog[target.id].name if target else "the open lane"
		if game.active: table.hint.text="%s will hit %s. Click Watch shot." % [who,name]
		elif table.chosen.is_empty(): table.hint.text="Pick %s on the %s of your row." % [who,lane[move.from]]
		else: table.hint.text="Follow the line. Click %s at the top %s." % [name if target else "the Ring",lane[move.lane]]
