extends "res://pack_opening.gd"

const LAB=Color("ff9258")
const ODDS={"upgrade":18,"fullChance":5,"rainbowChance":2,"secretChance":0.5}
const DEFAULTS={"zones":7,"runner":"Random","controlled":false,"rarity":"All","roster":[],"special":"Mixed","layout":"auto","finish":"auto","family":"auto","test":"cheese"}
const FLOORS=["1 Holographic or better","2 Holographic or better","3 Holographic or better","Full Art + 3 other holograms or better","Rainbow + Full Art + 3 other holograms or better"]
const MODES=["normal","quick","instant"]
var cfg: Dictionary
var pile_page=0
var history_page=0

func secondary_click(i):
	var c=app.resolve(p.key+"-"+str(i))
	c.favorite=not c.get("favorite",false)
	app.persist()
	draw_card(i)
	app.sound("score")

func next_pack():
	if app.data.lab: app.test_pack()

func setup(host):
	app=host
	cfg=app.data.settings
	cfg.merge(DEFAULTS.duplicate(true))
	cfg.merge(ODDS)
	cfg.zones=int(cfg.zones)
	if app.page=="open":
		p=app.pack_by_key(app.active_pack)
		if p.is_empty():
			var key=create()
			if key.is_empty():
				app.go("lab")
				return
			p=app.pack_by_key(key)
			app.active_pack=key
		open_screen()
	elif app.page=="history": history(app.scenario=="best")
	else: desk()

func create(upgrade_key=""):
	if not app.data.lab: return ""
	var options=cfg.duplicate(true)
	var old=app.pack_by_key(upgrade_key)
	if old.is_empty() and not app.one_shot.is_empty(): options.merge(app.one_shot,true)
	var roster=[]
	if options.controlled and old.is_empty():
		for c in app.catalog.values():
			if options.rarity!="All" and options.rarity!=c.rarity: continue
			if not options.roster.is_empty() and not options.roster.has(c.id): continue
			roster.append(c.id)
		if roster.is_empty():
			app.toast("No recruits match this rarity. Clear the roster or change the tier.")
			return ""
	else:
		options.merge({"finish":"auto","layout":"auto","family":"auto","special":"Mixed","controlled":false},true)
	var runner=options.runner
	if runner=="Random": runner=runner_list().slice(1).pick_random()
	options.key=str(Time.get_unix_time_from_system())+"-"+str(randi())
	if not old.is_empty():
		if old.opened!="" or old.source!="Endless" or old.run.zones>=30 or old.run.get("controlled",false): return ""
		options.key=old.run.key
		options.zones=ZONES[ZONES.find(int(old.run.zones))+1]
		runner=old.run.runner
	var run=app.rewards.simulate({"runner":runner,"key":options.key,"zones":options.zones,"roster":roster})
	run.controlled=options.controlled
	options.roster=run.picks.map(func(x):return x.id)
	options.duplicate=options.special=="Duplicates"
	options.exceptional=options.special=="Exceptional"
	var prints=app.rewards.pack(options)
	if prints.is_empty():
		app.toast(app.rewards.error)
		return ""
	prints.shuffle()
	if old.is_empty(): return app.enqueue("Endless",prints,run)
	old.run=run
	old.prints=prints
	return old.key

func runner_list():
	var list=["Random"]
	for team in app.rewards.TEAMS.values(): list.append_array(team)
	return list

func choose(key,title,values,x,y,w,titles=[]):
	app.txt(stage,title,x,y,w,26,16,MINT,false)
	return app.choose(stage,titles if not titles.is_empty() else values,values.find(cfg[key]),x,y+30,w,46,func(i):
		cfg[key]=values[i]
		app.persist()
		desk())

func opening_mode(x,y,w,parent=stage):
	app.choose(parent,["Normal","Quick","Instant"],MODES.find(app.data.mode),x,y,w,46,func(i):
		app.data.mode=MODES[i]
		app.persist()
		if app.page=="open" and i==2:
			if parent!=stage: app.close_popup()
			reveal_all())

func desk():
	reset_stage()
	var lab=app.data.lab
	app.box(stage,38,116,663,746,INK,26)
	app.txt(stage,"PLAYTEST LAB   /   SANDBOX" if lab else "POCKET TREASURES   /   SERIES 01",75,140,592,36,19,MINT,false)
	app.txt(stage,"Booster sandbox" if lab else "Booster packs",71,177,597,59,39,PAPER,false)
	if lab:
		app.btn(stage,"Natural",73,252,282,53,set_controlled.bind(false),BLUE if cfg.controlled else GOLD,21)
		app.btn(stage,"Controlled",375,252,286,53,set_controlled.bind(true),GOLD if cfg.controlled else BLUE,21)
		choose("zones","Milestone",ZONES,73,315,159,["7 Zones","10 Zones","14 Zones","20 Zones","30 Zones"])
		choose("runner","Runner",runner_list(),249,315,226)
		app.txt(stage,"Opening",493,315,164,26,16,MINT,false)
		opening_mode(493,345,165)
		if cfg.controlled:
			choose("rarity","Rarity",["All","Common","Rare","Epic","Legendary"],73,400,177)
			choose("finish","Surface",["auto"]+app.FINISHES.keys(),263,400,201,["Random"]+app.FINISHES.values())
			choose("layout","Layout",["auto","regular","full_art"],478,400,180,["Random","Regular","Full Art"])
			choose("special","Pack",["Mixed","Exceptional","Duplicates"],73,485,177)
			choose("family","Edition",["auto"]+app.FAMILIES.keys(),263,485,201,["Random"]+app.FAMILIES.values())
			app.btn(stage,"Roster / "+(str(cfg.roster.size()) if cfg.roster else "All"),479,515,180,46,roster_popup,MINT)
		else:
			app.txt(stage,"★  "+FLOORS[ZONES.find(cfg.zones)],75,410,578,61,22,GOLD,false)
			app.txt(stage,"A fresh random roster for every run. Lift a pack to continue through the next milestone or keep it after a loss.",75,469,570,95,20,PAPER,false)
		app.btn(stage,"Drop rates",73,585,177,51,odds)
		app.btn(stage,"+5 sealed",263,585,199,51,stock)
		app.btn(stage,"Battle cheats",477,585,181,51,cheats)
		app.btn(stage,"OPEN TEST PACK",73,656,586,73,app.test_pack,MINT,29)
		app.btn(stage,"Unlock all 100",73,755,199,55,unlock.bind(false),BLUE)
		app.btn(stage,"99 / 100",282,755,156,55,ask_reset.bind(true),BLUE)
		app.btn(stage,"Reset sandbox",449,755,211,55,ask_reset.bind(false),LAB)
	else:
		app.txt(stage,"Your welcome pack is on the desk. Open the wrapper and flip the cards in any order. Your cards save automatically.",75,262,560,150,23,PAPER,false)
		app.txt(stage,"Earn a pack by importing a completed seven-Zone Challenge with 21 cleared Acts. Only confirmed recruits are eligible.",75,424,560,151,23,PAPER,false)
		app.btn(stage,"Import run JSON",74,607,370,56,app.choose_file.bind(true),GOLD)
		opening_mode(460,612,191)
		app.btn(stage,"Playtest Lab / Cheats",74,706,579,68,app.go.bind("lab"),MINT,24)
	pile()

func set_controlled(enabled):
	cfg.controlled=enabled
	app.persist()
	desk()

func odds():
	var panel=app.popup(764,573)
	app.txt(panel,"Drop rates   /   per card",42,22,663,63,32,GOLD,false)
	var spin={}
	var i=0
	for k in ODDS:
		app.txt(panel,["Metallic or Holographic","Full Art","Rainbow Foil","Secret"][i],61,119+64*i,412,45,21,PAPER,false)
		var n=app.place(panel,SpinBox.new(),500,119+64*i,189,45)
		n.min_value=0
		n.max_value=100
		n.step=.1
		n.suffix="%"
		n.value=cfg[k]
		n.mouse_filter=Control.MOUSE_FILTER_STOP
		spin[k]=n
		i+=1
	app.txt(panel,"Full Art rolls independently. Secret beats Rainbow. Extra upgrades split equally between Metallic and Holographic. Milestone floors still apply.",52,384,660,82,17,MINT)
	app.btn(panel,"Defaults",54,484,300,51,func():
		for k in ODDS: spin[k].value=ODDS[k])
	app.btn(panel,"Save rates",396,484,311,51,func():
		for k in ODDS: cfg[k]=spin[k].value
		app.persist()
		app.close_popup(),GOLD)

func roster_popup():
	var panel=app.popup(1050,754)
	app.txt(panel,"Pick your recruits",51,24,899,51,33,GOLD,false)
	app.txt(panel,"Pick one Buddy for five copies. Clear the roster to use all Buddies that match your rarity.",52,86,937,42,18,PAPER,false)
	var scroll=app.place(panel,ScrollContainer.new(),45,143,960,495)
	scroll.mouse_filter=Control.MOUSE_FILTER_STOP
	var grid=GridContainer.new()
	grid.columns=4
	scroll.add_child(grid)
	var selected=cfg.roster.duplicate()
	for c in app.catalog.values():
		var b=CheckButton.new()
		grid.add_child(b)
		b.custom_minimum_size=Vector2(230,40)
		b.text=c.name
		b.clip_text=true
		b.button_pressed=selected.has(c.id)
		b.toggled.connect(func(on):
			if on: selected.append(c.id)
			else: selected.erase(c.id))
	app.btn(panel,"Clear",52,660,405,55,func():
		for child in grid.get_children(): child.button_pressed=false)
	app.btn(panel,"Use roster",489,660,507,55,func():
		cfg.roster=selected
		app.persist()
		app.close_popup()
		desk(),GOLD)

func cheats():
	var panel=app.popup(852,518)
	app.txt(panel,"Battle cheats",49,26,595,59,37,GOLD,false)
	app.btn(panel,"Bounce off Cheese",49,113,360,61,app.go.bind("battle","banks"),MINT,19)
	app.btn(panel,"Shield challenge",431,113,372,61,app.go.bind("battle","shield"),MINT,19)
	app.txt(panel,"Try a Buddy with 5 energy",50,214,674,40,20,PAPER,false)
	var ids=app.catalog.keys()
	app.choose(panel,ids.map(func(id):return app.catalog[id].name+"   /   "+app.catalog[id].stats.ability),ids.find(cfg.test),49,267,752,55,func(i):cfg.test=ids[i])
	app.btn(panel,"Try ability",49,364,752,76,func():app.go("battle","try:"+cfg.test),GOLD,25)

func stock():
	for i in 5:
		if create()=="": return
	pile_page=0
	app.persist()
	desk()

func ask_reset(almost):
	app.confirm("Replace sandbox progress with 99 cards?" if almost else "Erase only this sandbox, including decks and feedback?",func():
		app.data=app.fresh(true)
		if almost: unlock(true)
		else:
			app.persist()
			app.go("lab"))

func unlock(almost):
	if not app.data.lab: return
	var ids=owned()
	for id in app.catalog:
		if ids.has(id) or (almost and id=="froggy"): continue
		var c=app.resolve("loan-"+id)
		c.uid="test-"+id
		app.data.cards.append(c)
	if almost: app.data.settings={"controlled":true,"roster":["chao","froggy","cheese","cubot","chip"]}
	app.persist()
	app.go("binder" if not almost else "lab")

func stats(parent,x,y,w):
	var ids=owned()
	var total=ids.keys().filter(func(id):return app.catalog[id].pool=="standard").size()
	var opened=app.data.packs.filter(func(q):return q.revealed.size()==5).size()
	app.txt(parent,"%d opened    /    %d duplicates    /    %d of 52    /    %d of 100"%[opened,app.data.cards.size()-ids.size(),total,ids.size()],x,y,w,46,19,PAPER)

func pile():
	var pending=app.data.packs.filter(func(q):return q.revealed.size()<5)
	pending.reverse()
	var count=pending.size()
	app.box(stage,733,117,668,544,Color("5f2e26"),27)
	app.box(stage,740,124,654,526,Color("cd8044"),23)
	for i in 4:
		app.box(stage,746,218+i*104,642,6,Color("a05e36"),3)
		app.box(stage,746,224+i*104,642,2,Color("efae5e"),1)
	app.txt(stage,"ON THE DESK    /    "+str(count),770,141,593,58,27,INK)
	var show_list=pending.slice(pile_page*5,pile_page*5+5)
	if not count:
		app.picture(stage,"ui_gift",959,252,220,220)
		app.btn(stage,"Generate a fresh pack" if app.data.lab else "Import a pinball run",861,525,410,61,app.test_pack if app.data.lab else app.choose_file.bind(true),GOLD,20)
	for i in show_list.size():
		var q=show_list[i]
		var offset=i-(show_list.size()-1)*.5
		var x=979+offset*101
		var node=wrapper(stage,q,x,243,184)
		node.rotation_degrees=offset*5
		node.mouse_filter=Control.MOUSE_FILTER_STOP
		node.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		node.gui_input.connect(func(e):
			if e is InputEventMouseButton and e.pressed and e.button_index==1: lift(q.key))
		node.mouse_entered.connect(func():node.z_index=3;node.position.y=216)
		node.mouse_exited.connect(func():node.z_index=0;node.position.y=243)
	if count>0: app.txt(stage,"Pick any booster to open it.",819,579,496,47,19,INK)
	if pile_page>0: app.btn(stage,"‹",771,579,62,47,func():pile_page-=1;desk())
	if (pile_page+1)*5<count: app.btn(stage,"›",1302,579,62,47,func():pile_page+=1;desk())
	stats(stage,740,676,654)
	app.btn(stage,"Recent pulls",749,744,204,62,app.go.bind("history"),PAPER)
	app.btn(stage,"Best pulls",964,744,206,62,history.bind(true),GOLD)
	app.btn(stage,"Binder",1180,744,209,62,app.go.bind("binder"),MINT)
	app.txt(stage,"N   New pack      •      Space   Tear or flip      •      S   Skip",735,815,667,42,17,MINT)

func lift(key):
	app.sound("feature")
	app.active_pack=key
	app.go("open")

func open_screen():
	reset_stage()
	app.data.resume=p.key if p.revealed.size()<5 else ""
	app.persist()
	var sealed=p.opened==""
	if sealed and app.data.mode!="instant":
		rays(stage,Vector2(720,499),410,Color(.4,1,.92,.59))
	else:
		app.box(stage,26,220,1388,494,Color("082b52a0"),34)
	if not app.guest: app.btn(stage,"‹  Desk",53,117,152,52,app.go.bind("packs"))
	app.txt(stage,("SANDBOX" if app.data.lab else "COLLECTION")+"    /    "+p.key.to_upper(),230,104,980,32,18,GOLD)
	app.txt(stage,p.run.get("runner",p.source)+"   •   "+str(int(p.run.get("zones",7)))+" Zones   /   "+p.run.get("team","Series 01"),220,142,1000,53,32,PAPER)
	if not app.guest or not sealed: opening_mode(1199,118,184)
	else: app.btn(stage,"Inspect wrapper",1173,118,215,48,inspect_wrapper,BLUE)
	if app.data.mode=="instant" and p.revealed.size()<5:
		reveal_all()
		return
	if not sealed:
		deal(false)
		return
	show_wrapper()
	if app.guest:
		app.txt(stage,"Click the foil",64,413,420,65,41,GOLD)
		app.txt(stage,"or drag across the seal",64,483,420,45,22,PAPER)
		app.picture(stage,"ui_gift",1055,326,212,190)
		app.txt(stage,"5 Buddy cards",966,534,394,55,26,MINT)
	else:
		open_guide()
	app.btn(stage,"Tear seal",468,781,303,61,tear,GOLD,24)
	app.btn(stage,"Reveal all",789,781,179,61,reveal_all,PAPER,21)
	if not app.guest: app.txt(stage,"Space   Tear     /     S   Reveal all     /     Choose Quick or Instant above",240,848,960,40,17,MINT)

func can_continue():
	return p.opened=="" and p.source=="Endless" and not p.run.get("controlled",false) and int(p.run.zones)<30 and not p.run.get("lost",false)

func open_guide():
	var guide=app.box(stage,66,300,388,333,Color("0c2047e8"),23)
	app.txt(guide,"5  BUDDY  CARDS",16,24,356,38,18,MINT)
	app.txt(guide,"Rip it open!",16,65,356,64,39,GOLD)
	app.txt(guide,"Drag across the seal or click the foil. Flip the cards in any order.",31,127,326,105,20,PAPER)
	app.btn(guide,"Inspect wrapper",58,243,272,54,inspect_wrapper,BLUE)
	if can_continue():
		app.box(stage,962,300,403,333,Color("0c2047e8"),23)
		app.txt(stage,"PACK SECURED",975,323,377,38,18,MINT)
		app.txt(stage,FLOORS[ZONES.find(int(p.run.zones))],978,362,371,66,21,PAPER)
		milestone_controls(stage,985,451,349)
	else:
		app.picture(stage,"ui_gift",1055,326,212,190)
		app.txt(stage,"Ready to open",966,534,394,55,26,MINT)

func milestone_controls(parent,x,y,w):
	var next=ZONES[ZONES.find(int(p.run.zones))+1]
	app.btn(parent,"Continue to %d Zones"%next,x,y,w,55,func():
		if busy: return
		app.close_popup()
		create(p.key)
		app.persist()
		open_screen(),MINT)
	app.btn(parent,"Simulate loss",x,y+69,w,55,func():
		if busy: return
		p.run.lost=true
		app.data.resume=""
		app.persist()
		app.go("packs")
		app.toast("Pack secured at %d Zones."%p.run.zones),BLUE)

func inspect_wrapper():
	if busy: return
	var panel=app.popup(660,660 if app.guest else 601)
	var zone=int(p.run.get("zones",7))
	app.picture(panel,"ui_star_medallion",255,34,150,150)
	app.txt(panel,"POCKET ARCADE",50,176,560,71,44,GOLD)
	app.txt(panel,PRINTS[maxi(0,ZONES.find(zone))]+"   /   "+p.key.to_upper(),44,247,572,61,24,MINT)
	var reward="Five cards. Recruits from this run only." if p.source=="Challenge" else "5 cards, 63 × 88 mm each."
	if p.source=="Endless" and not p.run.get("controlled",false): reward+="\n"+FLOORS[ZONES.find(zone)]
	app.txt(panel,reward,45,315,570,85,21,PAPER)
	if app.guest:
		app.txt(panel,"Opening speed",82,411,229,50,20,PAPER)
		opening_mode(332,414,228,panel)
		if can_continue():
			milestone_controls(panel,102,489,456)
			return
		app.btn(panel,"Back to pack",108,520,444,62,app.close_popup,GOLD)
		return
	app.box(panel,175,438,310,82,PAPER,5)
	for j in 59:
		app.box(panel,188+j*5,445,2+j*13%3,67,INK,0)
	app.txt(panel,"PA     /     "+p.key.to_upper()+"     /     "+str(zone)+" Z",104,524,452,42,19,PAPER)

func show_actions():
	if is_instance_valid(actions): actions.queue_free()
	actions=app.place(stage,Control.new(),0,0,1440,900)
	if p.revealed.size()==5:
		var fresh=p.revealed.filter(func(i):return app.resolve(p.key+"-"+str(i)).get("isNew",false)).size()
		app.txt(actions,"%d new    /    %d duplicates    /    %d of 100 collected"%[fresh,5-fresh,owned().size()],232,699,976,38,19,PAPER)
		if app.guest:
			app.btn(actions,"OPEN ANOTHER PACK" if app.data.lab else "MY CARDS",475,753,490,68,app.test_pack if app.data.lab else app.go.bind("binder"),GOLD,26)
			app.txt(actions,"Click a card to inspect it. Right-click to favorite.",230,832,980,43,19,MINT)
			return
		app.btn(actions,"Binder",170,753,197,64,app.go.bind("binder"))
		app.btn(actions,"Open another pack" if app.data.lab else "Booster packs",386,753,430,64,app.test_pack if app.data.lab else app.go.bind("packs"),GOLD,24)
		app.btn(actions,"History",835,753,192,64,app.go.bind("history"))
		app.btn(actions,"★  Best pulls",1046,753,225,64,app.go.bind("history","best"),MINT)
		app.txt(actions,"Click to inspect. Right-click to favorite.   /   "+("Space or N for another test pack." if app.data.lab else "Every card has been filed in your binder."),230,832,980,43,17,MINT)
	else:
		app.btn(actions,"Reveal next    %d / 5"%p.revealed.size(),370,744,375,65,reveal_next,GOLD,23)
		app.btn(actions,"Reveal all",766,744,304,65,reveal_all)
		app.txt(actions,"Pick any card or press Space to flip the next one." if app.guest else "1–5   Flip or inspect    /    Space   Next card    /    S   Skip",250,829,940,43,19,MINT)

func shortcut(code):
	if code==KEY_S and app.page=="open":
		reveal_all()
		return
	if busy: return
	if code==KEY_N and app.data.lab: app.test_pack()
	elif app.page=="open":
		if code==KEY_SPACE: reveal_next()
		elif code>=KEY_1 and code<=KEY_5: reveal(code-KEY_1)

func history(best=false):
	reset_stage()
	app.txt(stage,"Personal bests" if best else "Run memories",64,113,645,68,44,GOLD,false)
	app.btn(stage,"Packs",735,126,150,50,func():history_page=0;history(false))
	app.btn(stage,"Best pulls",904,126,172,50,func():history_page=0;history(true),MINT)
	app.btn(stage,"Import run JSON",1097,126,273,50,app.choose_file.bind(true),GOLD)
	if best:
		var high=app.data.cards.filter(func(c):return c.has("pack"))
		high.sort_custom(func(a,b):return rank_card(a)>rank_card(b))
		for i in mini(5,high.size()):
			var c=high[i]
			var node=app.card(stage,c,56+269*i,278,245)
			app.btn(stage,app.finish_name(c),56+269*i,658,245,61,app.inspect.bind(c.uid),GOLD,16)
			node.mouse_filter=Control.MOUSE_FILTER_STOP
			node.gui_input.connect(func(e):
				if e is InputEventMouseButton and e.pressed: app.inspect(c.uid))
		if high.is_empty(): app.txt(stage,"Reveal a pack to start your highlights.",200,356,1040,100,32)
		stats(stage,120,787,1200)
		return
	var entries=app.data.packs.duplicate()
	entries.reverse()
	for r in app.data.runs:
		if not r.eligible: entries.append({"run":r,"key":""})
	app.txt(stage,"Import a full seven-Zone Challenge to earn a pack from your recruits. Older reports without picks cannot earn a pack.",68,189,1310,48,19,PAPER,false)
	for i in mini(5,entries.size()-history_page*5):
		var q=entries[history_page*5+i]
		var y=258+i*105
		var run=q.run
		app.box(stage,58,y,1321,93,INK,17)
		app.txt(stage,"%s    /    %s    /    %d Zones"%[q.key.to_upper(),run.get("runner","Welcome"),int(run.get("zones",7))],82,y+6,500,44,21,GOLD,false)
		if q.key=="":
			app.txt(stage,run.reason,82,y+44,1227,40,17,PAPER,false)
			continue
		app.txt(stage,q.source+"   •   "+q.opened.replace("T","   "),82,y+42,480,39,17,PAPER,false)
		for j in q.revealed:
			app.portrait(stage,q.prints[int(j)].id,592+int(j)*105,y+8,78)
		app.btn(stage,"Review" if q.revealed.size()==5 else "Open",1141,y+17,205,57,lift.bind(q.key),MINT)
	if entries.is_empty(): app.txt(stage,"Open a pack to start your history.",220,363,1000,70,31)
	if history_page>0: app.btn(stage,"Newer",62,802,178,50,func():history_page-=1;history())
	if (history_page+1)*5<entries.size(): app.btn(stage,"Older",1195,802,178,50,func():history_page+=1;history())
	stats(stage,245,805,950)

func rank_card(c):
	return app.FINISHES.keys().find(c.finish)*2+int(c.layout=="full_art")
