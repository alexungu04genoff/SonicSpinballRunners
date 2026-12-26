extends Control
## A single saved deck of 12 physical cards, separate from the ten premades.
const PAGE_SIZE = 10
var app
var sheet=0
var search: LineEdit
var shelf: Control
var tip: Label
var copies={}

func setup(host):
	app=host
	for c in app.data.cards: copies[c.uid]=c
	var count=app.owned().size()
	app.txt(self,"BUILD MY DECK",39,91,468,68,39,app.GOLD,false)
	app.txt(self,"%d / 100 Buddies" % count,523,105,202,48,20,app.PAPER)
	if count<100:
		app.btn(self,"Unlock all cards",737,104,197,49,ask_unlock,app.MINT,18)
	search=app.place(self,LineEdit.new(),44,174,452,46)
	search.mouse_filter=Control.MOUSE_FILTER_STOP
	search.placeholder_text="Find a Buddy or ability"
	search.clear_button_enabled=true
	search.add_theme_font_size_override("font_size",19)
	search.text_changed.connect(func(_value): sheet=0; refresh())
	tip=app.txt(self,"",42,805,887,71,20,app.PAPER)
	refresh()

func ask_unlock():
	app.confirm("Unlock all 100 Buddies for your deck? Your pulls and special finishes stay yours.",app.unlock_all)

func refresh():
	if is_instance_valid(shelf): shelf.queue_free()
	shelf=app.place(self,Control.new(),0,0,1440,900)
	var hand=app.data.draft
	var pool=[]
	for i in range(app.data.cards.size()-1,-1,-1):
		var c=app.data.cards[i]
		var info=app.catalog[c.id]
		if search.text.strip_edges().is_empty() or (info.name+" "+info.stats.ability).containsn(search.text.strip_edges()):
			pool.append(c)
	var total=maxi(1,ceili(pool.size()/float(PAGE_SIZE)))
	sheet=clampi(sheet,0,total-1)
	app.btn(shelf,"‹",659,174,66,46,turn.bind(-1),app.BLUE,27).disabled=sheet==0
	app.txt(shelf,"%d / %d" % [sheet+1,total],728,174,134,46,19,app.PAPER)
	app.btn(shelf,"›",866,174,65,46,turn.bind(1),app.BLUE,27).disabled=sheet+1>=total
	reset_tip()
	if copies.is_empty():
		app.picture(shelf,"ui_gift",379,287,214,178)
		app.txt(shelf,"Start with a pack",64,477,834,68,39,app.GOLD)
		app.txt(shelf,"Each pack gives you five cards. Open three to build a deck of 12.",94,547,781,64,21,app.PAPER)
		app.btn(shelf,app.pack_title(),310,632,346,75,app.open_pack,app.GOLD,27)
	elif pool.is_empty():
		app.txt(shelf,"No cards match that search.",54,421,852,88,26,app.PAPER)
	for i in mini(PAGE_SIZE,pool.size()-sheet*PAGE_SIZE):
		var c=pool[sheet*PAGE_SIZE+i]
		var tile=app.place(shelf,Control.new(),42+(i%5)*182,247+int(i/5)*278,163,251)
		var face=app.card(tile,c,0,0,163)
		tile.mouse_filter=Control.MOUSE_FILTER_STOP
		tile.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		tile.mouse_entered.connect(show_tip.bind(c.id))
		tile.mouse_exited.connect(reset_tip)
		tile.gui_input.connect(choose.bind(c.uid))
		if c.uid in hand:
			face.modulate=Color(.56,.64,.76)
			app.box(tile,9,92,145,44,app.MINT,8)
			app.txt(tile,"IN DECK",9,92,145,44,18,app.INK)
		else:
			app.txt(tile,"+ Add",0,230,163,29,17,app.MINT)
	var desk=app.box(shelf,965,110,440,756,Color(app.INK,.87),23)
	app.txt(desk,"My deck",24,12,230,65,32,app.GOLD,false)
	app.txt(desk,"%d / 12" % hand.size(),266,18,145,49,27,app.MINT)
	for i in 12:
		var y=82+i*44
		if i>=hand.size():
			var blank=app.box(desk,22,y,395,39,Color(app.BLUE,.55),7)
			app.txt(blank,"+",0,0,395,39,21,app.QUIET)
			continue
		var copy=copies[hand[i]]
		var info=app.catalog[copy.id]
		var row=app.btn(desk,"",22,y,395,39,toggle.bind(copy.uid),app.BLUE)
		app.portrait(row,copy.id,9,0,38)
		app.txt(row,info.name,57,0,233,39,17,app.MINT if copy.finish!="standard" else app.PAPER,false)
		app.stat(row,"energy",info.stats.cost,317,20,33)
		app.txt(row,"×",349,0,43,39,22,app.QUIET)
		row.mouse_entered.connect(show_tip.bind(copy.id))
		row.mouse_exited.connect(reset_tip)
	app.btn(desk,"Clear",23,621,128,45,clear,app.BLUE).disabled=hand.is_empty()
	app.btn(desk,"Auto-fill",162,621,254,45,fill,app.MINT).disabled=hand.size()==12 or hand.size()>=copies.size()
	var complete=hand.size()==12
	app.btn(desk,"Play vs Emerl" if complete else "Add %d more" % (12-hand.size()),23,677,393,59,start,app.GOLD if complete else app.BLUE,23).disabled=not complete

func show_tip(id):
	var info=app.catalog[id]
	tip.text=info.name+"   /   "+info.stats.ability+"   •   "+info.stats.text

func reset_tip():
	tip.text="Click to add or remove a card. Right-click to inspect it." if not copies.is_empty() else "Premade decks are always available from Home."

func turn(delta):
	sheet+=delta
	refresh()

func choose(event,uid):
	if not event is InputEventMouseButton or not event.pressed: return
	if event.button_index==MOUSE_BUTTON_LEFT: toggle(uid)
	if event.button_index==MOUSE_BUTTON_RIGHT: app.inspect(uid)

func toggle(uid):
	if uid in app.data.draft:
		app.data.draft.erase(uid)
	elif app.data.draft.size()<12:
		app.data.draft.append(uid)
	else:
		app.toast("Your deck is full. Click a card on the right to remove it.")
		return
	save_hand()

func clear():
	app.data.draft.clear()
	save_hand()

func fill():
	var pool=copies.keys().filter(func(uid): return uid not in app.data.draft)
	pool.shuffle()
	# Make the first turn playable whenever the collection allows it.
	if not app.data.draft.any(costs_one):
		for uid in pool:
			if costs_one(uid):
				pool.erase(uid)
				pool.push_front(uid)
				break
	app.data.draft.append_array(pool.slice(0,12-app.data.draft.size()))
	save_hand()

func costs_one(uid):
	return app.catalog[copies[uid].id].stats.cost==1

func save_hand():
	if app.data.draft.size()==12:
		app.data.decks=[{"name":"My deck","refs":app.data.draft.duplicate()}]
		app.data.selected=app.starters.size()
	else:
		app.data.decks=[]
		if app.data.selected>=app.starters.size(): app.data.selected=0
	app.persist()
	app.sound("score")
	refresh()

func start():
	if app.data.draft.size()!=12: return
	app.data.selected=app.starters.size()
	app.persist()
	app.go("battle")
