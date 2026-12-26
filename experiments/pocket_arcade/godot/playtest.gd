extends "res://arcade_ui.gd"
## Public, offline playtest. This scene owns its navigation and local progress.
const Packs = preload("res://pack_opening.gd")
const Match = preload("res://battle.gd")
const Builder = preload("res://build_hand.gd")
const PRINT_QUALITY = ["standard","metallic","holographic","rainbow","secret"]
const GLASS = Color(INK,.84)
var background
var deck_panel: Control
var featured: Control
var audio: Button

func _ready():
	load_table()
	guide=preload("res://lesson.gd").new()
	starters = JSON.parse_string(FileAccess.get_file_as_string("res://playtest_decks.json"))
	get_window().title = "Bumper Shot"
	profile_path = "user://bumper-shot.json"
	data = {"cards":[],"packs":[],"decks":[],"draft":[],"resume":"","selected":0,
		"coach":true,"lesson_step":0,"tutorial_done":false,"gifts":[],"rival":"casual","speed":650,"played":0,"wins":0,"reduced":false,"mode":"normal"}
	if FileAccess.file_exists(profile_path):
		var saved = JSON.parse_string(FileAccess.get_file_as_string(profile_path))
		if saved is Dictionary and saved.get("cards") is Array and saved.get("draft") is Array:
			# JSON restores numbers as floats. Array.has() distinguishes those
			# from integer slot indices, so restore them before resuming a flip.
			for pack in saved.packs:
				pack.revealed=pack.revealed.map(func(i): return int(i))
			data.merge(saved,true)
			# Earlier previews used a short exercise with no graduation rewards.
			if not saved.has("gifts"): data.tutorial_done=false
			last_snapshot = JSON.stringify(data)
			data.selected = clampi(int(data.selected),0,decks().size()-1)
	go("home")
	print("Bumper Shot ready / %d Buddies / %d decks" % [catalog.size(),starters.size()])

func go(next,practice=""):
	# Resuming a pack can replace Home before its board has emitted board_ready.
	# The cover is a sibling of the old view, so it must leave with that view.
	clear_loading()
	if not data.tutorial_done and next in ["battle","build","open"]:
		next="battle"
		practice="tutorial"
	super.go(next,practice)
	if page=="battle":
		view=place(self,Match.new(),0,0,1440,900)
		view.setup(self)
		return
	if page!="home":
		btn(nav,"‹   Home",274,14,145,48,go.bind("home"),BLUE)
		txt(nav,"BUMPER SHOT",570,0,300,77,25,PAPER)
		btn(nav,"Keywords",880,14,156,48,keywords,BLUE)
		btn(nav,"How to play",1050,14,163,48,how,BLUE)
		if page=="open": btn(nav,"Build my deck",1227,14,182,48,go.bind("build"),MINT)
		else: btn(nav,pack_title(),1227,14,182,48,open_pack,GOLD)
	if page=="open":
		view=place(self,Packs.new(),0,0,1440,900)
		view.app=self
		view.p=pack_by_key(active_pack)
		view.open_screen()
	elif page=="build":
		view=place(self,Builder.new(),0,0,1440,900)
		view.setup(self)
	else:
		view=place(self,Control.new(),0,0,1440,900)
		home()

func _draw():
	draw_rect(Rect2(0,0,1440,900),INK)
	if page=="battle": return
	draw_polygon(PackedVector2Array([Vector2(0,77),Vector2(1440,77),Vector2(1440,900),Vector2(0,900)]),
		PackedColorArray([Color("123977"),Color("12519c"),INK,Color("111f45")]))
	if page=="open":
		for i in 12:
			var at=Vector2(720,460)
			var ray=Vector2.from_angle(i*TAU/12)*970
			draw_polygon([at,at+ray,at+ray.rotated(.23)],[Color("70e1ff2e"),Color("70e1ff00"),Color("70e1ff00")])

func home():
	var script=match_skyline()
	if script:
		background=place(view,script.new(),-12,77,1464,824)
		background.board_ready.connect(_ready_view)
		background.show_zone("green_hill","froggy" in deck_ids(),false,-1)
		loading(background)
	btn(nav,"How to play",832,14,160,48,how,BLUE)
	btn(nav,"Keywords",1006,14,150,48,keywords,BLUE)
	audio=btn(nav,"Sound off" if data.get("muted",false) else "Sound on",1170,14,140,48,toggle_audio,BLUE)
	btn(nav,"Quit",1324,14,86,48,get_tree().quit,BLUE)
	var title=place(view,Control.new(),54,131,590,178)
	title.rotation_degrees=-4
	for i in 2:
		var tag=txt(title,["BUMPER","SHOT"][i],24*i,78*i,566,107,91 if i else 85,GOLD if i else PAPER,false)
		tag.add_theme_color_override("font_outline_color",INK)
		tag.add_theme_constant_override("outline_size",19)
		tag.add_theme_color_override("font_shadow_color",Color("153c85"))
		tag.add_theme_constant_override("shadow_offset_y",11)
	picture(view,"emerl",90,331,148,166)
	txt(view,"YOUR RIVAL · EMERL",260,362,496,47,28,MINT,false)
	txt(view,"Sonic Battle’s skill-copying robot",261,409,496,39,20,PAPER,false)
	show_deck()
	var bar=box(view,0,724,1440,176,Color(INK,.95),0)
	picture(bar,"ui_gift",41,26,90,90)
	if not data.tutorial_done:
		txt(bar,"Earn 10 booster packs",146,21,523,55,31,GOLD,false)
		txt(bar,"Win the tutorial match to unlock all 10 decks and unlimited packs.",147,73,725,56,19,PAPER,false)
		btn(bar,"Resume tutorial" if data.lesson_step>0 else "Start tutorial",922,34,467,86,go.bind("battle","tutorial"),GOLD,30)
		return
	txt(bar,"%d / 100 Buddies" % owned().size(),143,23,257,49,26,PAPER,false)
	txt(bar,"%d prize packs left" % data.gifts.size() if data.gifts else "Unlimited packs",144,71,235,35,19,MINT,false)
	btn(bar,pack_title(),400,31,294,81,open_pack,GOLD,26)
	btn(bar,"Build my deck",711,31,292,81,go.bind("build"),MINT,25)
	btn(bar,"Resume tutorial" if data.lesson_step>0 else "Replay tutorial",1020,31,367,81,go.bind("battle","tutorial"),BLUE,24)
	txt(bar,"Premade decks are always ready to play. Open packs to build your own.",50,123,1340,34,17,QUIET)

func toggle_audio():
	data.muted=not data.get("muted",false)
	audio.text="Sound off" if data.muted else "Sound on"
	persist()
	sound("score")

func clear_loading():
	var old=get_node_or_null("BoardLoading")
	if old:
		remove_child(old)
		old.queue_free()

func loading(sky):
	if DisplayServer.get_name()=="headless": return
	clear_loading()
	var cover=place(self,preload("res://board_loading.gd").new(),0,0,1440,900)
	cover.setup(self,sky)

func _ready_view():
	background.seek(81.0)
	print("Bumper Shot scenery ready / ",background.zone)

func show_deck():
	if is_instance_valid(deck_panel): deck_panel.queue_free()
	if is_instance_valid(featured): featured.queue_free()
	var index=int(data.selected)
	var choice=decks()[index]
	featured=place(view,Control.new(),887,142,471,385)
	var ids=deck_ids()
	for i in 3:
		var id=ids[[2,7,3][i]]
		var c=resolve(choice.refs[[2,7,3][i]])
		if index<starters.size():
			c=best_print(id)
		var tile=card(featured,c,120*i,25 if i!=1 else -3,231)
		tile.pivot_offset=Vector2(115,267)
		tile.rotation_degrees=(i-1)*13
		if i==1: tile.z_index=1
	deck_panel=box(view,47,520,1346,174,GLASS,24)
	btn(deck_panel,"‹",22,51,61,72,cycle.bind(-1),BLUE,40)
	var custom=index==starters.size()
	txt(deck_panel,"CUSTOM DECK" if custom else "PREMADE   %02d / 10" % (index+1),108,17,451,32,17,MINT,false)
	txt(deck_panel,choice.name.to_upper(),105,46,502,64,43,GOLD,false)
	txt(deck_panel,choice.get("description","Your own lineup of 12 Buddies."),109,109,593,39,19,PAPER,false)
	btn(deck_panel,"›",673,51,61,72,cycle.bind(1),BLUE,40)
	btn(deck_panel,"Choose deck",760,44,218,87,choose_deck,BLUE,22)
	if not data.tutorial_done:
		txt(deck_panel,"Tutorial first",997,42,322,54,26,MINT)
		txt(deck_panel,"Preview any deck now",997,96,322,35,18,PAPER)
		return
	btn(deck_panel,"PLAY VS EMERL",997,44,322,87,go.bind("battle"),GOLD,31)

func cycle(direction):
	select_deck(posmod(int(data.selected)+direction,decks().size()))

func select_deck(index):
	close_popup()
	data.selected=index
	persist()
	show_deck()
	sound("score")

func choose_deck():
	var menu=popup(1226,808)
	txt(menu,"CHOOSE A DECK",39,15,769,64,35,GOLD,false)
	var choices=decks()
	for i in choices.size():
		var entry=choices[i]
		var x=35+(i%2)*586
		var y=90+int(i/2)*116
		var button=btn(menu,"",x,y,569,102,select_deck.bind(i),MINT if i==data.selected else BLUE)
		var color=INK if i==data.selected else PAPER
		portrait(button,resolve(entry.refs[3]).id,13,9,83)
		txt(button,entry.name,110,7,437,42,25,color,false)
		txt(button,entry.get("description","Your own lineup of 12 Buddies."),110,49,441,40,17,color,false)
	if not data.tutorial_done:
		btn(menu,"Start tutorial" if not data.lesson_step else "Resume tutorial",35,679,1155,89,go.bind("battle","tutorial"),GOLD,25)
	elif choices.size()==starters.size():
		btn(menu,"Build my own deck",35,679,1155,89,go.bind("build"),GOLD,25)

func best_print(id):
	var best=resolve("loan-"+id)
	var score=-1
	for copy in data.cards:
		if copy.id!=id: continue
		var quality=PRINT_QUALITY.find(copy.finish)*2+int(copy.layout=="full_art")
		if quality>score:
			score=quality
			best=copy
	return best

func owned():
	var ids={}
	for copy in data.cards: ids[copy.id]=true
	return ids

func finish_tutorial(won):
	data.lesson_step=0
	data.erase("lesson_moves")
	if won: graduate()
	persist()

func graduate():
	if not data.tutorial_done:
		# Two complete sets, one pack at each of the five reward levels.
		for cycle in 2:
			for level in 5: data.gifts.append(level)
		data.tutorial_done=true

func lesson_result(table):
	var score="You   %d  –  %d   %s" % [table.game.players[0].rings,table.game.players[1].rings,Match.RIVAL]
	if table.game.winner!=0:
		var retry=box(table,366,244,708,412,INK,24)
		txt(retry,"Draw" if table.game.winner==-1 else "Defeat",36,30,636,75,46,GOLD)
		txt(retry,score,36,109,636,52,29,MINT)
		var tip="The gold highlight suggests a move. Try blocking open lanes and bouncing shots around defenders."
		if not data.tutorial_done: tip+=" One win unlocks matches and packs."
		txt(retry,tip,54,170,600,108,21,PAPER)
		btn(retry,"Save & exit",45,300,222,72,go.bind("home"),BLUE,22)
		btn(retry,"Retry",286,300,377,72,go.bind("battle","tutorial"),GOLD,28)
		return
	var menu=box(table,238,106,964,705,INK,26)
	picture(menu,"ui_trophy",400,-51,164,152)
	txt(menu,"TUTORIAL CLEAR!",48,111,869,78,49,GOLD)
	txt(menu,score+"\n"+("You took the last Ring!" if table.game.players[1].rings==0 else "You led after 12 rounds!"),76,193,810,89,22,PAPER)
	txt(menu,"%d prize packs waiting" % data.gifts.size() if data.gifts else "Your deck is ready",63,290,838,59,32,MINT)
	for i in 5:
		var chip=box(menu,46+i*176,369,163,86,Color(Packs.FOIL[i]),10)
		txt(chip,"LEVEL %d" % (i+1),5,7,153,29,17,GOLD)
		txt(chip,["1 Holo+","2 Holos+","3 Holos+","Full Art","Rainbow"][i],6,36,151,41,20,PAPER)
	txt(menu,"Five cards per pack. Click to flip, then use 12 cards to build a deck. Special finishes change the art. Every copy plays the same.",69,468,826,98,21,PAPER)
	btn(menu,"Home",48,592,169,72,go.bind("home"),BLUE,22)
	btn(menu,"Play vs Emerl",232,592,269,72,go.bind("battle"),MINT,23)
	btn(menu,"Open my packs",517,592,399,72,open_pack,GOLD,27)

func pack_title():
	return "Resume pack" if data.resume!="" else "Open pack"

func open_pack():
	if not data.tutorial_done:
		go("battle","tutorial")
		return
	active_pack=data.resume
	if pack_by_key(active_pack).is_empty():
		var prize=not data.gifts.is_empty()
		var tier=int(data.gifts.pop_front()) if prize else data.packs.size()%5
		var wrapper=Packs.ZONES[tier]
		var prints=preload("res://pack_draw.gd").draw(catalog,str(randi())+"-"+str(data.packs.size()),wrapper)
		prints.shuffle()
		var stamp=["1 HOLO OR BETTER","2 HOLOS OR BETTER","3 HOLOS OR BETTER","FULL ART","RAINBOW + FULL ART"][tier]
		active_pack=enqueue("Prize pack" if prize else "Buddy Booster",prints,{"zones":wrapper,"label":"LEVEL %d   /   %s" % [tier+1,stamp]})
		data.resume=active_pack
		if not persist(): return
	go("open")

func unlock_all():
	var ids=owned()
	for id in catalog:
		if not ids.has(id):
			var copy=resolve("loan-"+id)
			copy.uid="base-"+id
			data.cards.append(copy)
	if persist():
		go("build")
		toast("All 100 Buddies are ready. Keep opening packs for special finishes.")

func inspect(uid):
	var c=resolve(uid)
	if c.is_empty(): return
	var info=catalog[c.id]
	var d=info.stats
	var panel=popup(1100,734)
	var face=card(panel,c,44,51,450)
	txt(panel,"NO. %03d   /   %s   /   %s" % [info.number,info.rarity.to_upper(),d.type.to_upper()],538,63,480,37,19,MINT,false)
	txt(panel,info.name,536,104,519,68,37,GOLD,false)
	txt(panel,FAMILIES[c.family]+"   •   "+finish_name(c),538,176,513,47,22,PAPER,false)
	for i in 3:
		var x=562+i*167
		stat(panel,["energy","attack","health"][i],[d.cost,d.atk,d.hp][i],x,275,54)
		txt(panel,["Energy","Attack","Health"][i],x+34,250,109,50,21,PAPER,false)
	txt(panel,d.ability,537,351,507,55,33,MINT,false)
	txt(panel,d.text,538,410,470,107,24,PAPER,false)
	btn(panel,"Flip",538,574,165,76,face.flip_side,BLUE,22)
	btn(panel,"Keywords",721,574,303,76,keywords.bind(inspect.bind(uid)),MINT,22)

func _unhandled_key_input(event):
	if not event.pressed or event.echo or has_node("BoardLoading"): return
	if is_instance_valid(overlay):
		if event.keycode==KEY_ESCAPE: close_popup()
		return
	if event.keycode==KEY_ESCAPE:
		if page=="battle": leave_match()
		elif page!="home": go("home")
	elif page=="open":
		if event.keycode==KEY_SPACE: view.reveal_next()
		elif event.keycode==KEY_S: view.reveal_all()
		elif event.keycode>=KEY_1 and event.keycode<=KEY_5: view.reveal(event.keycode-KEY_1)
