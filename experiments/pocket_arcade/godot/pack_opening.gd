extends Control

const INK=Color("0a162b")
const BLUE=Color("192b48")
const PAPER=Color("e6f1ff")
const MINT=Color("70e1ff")
const GOLD=Color("ffda45")
const ZONES=[7,10,14,20,30]
const PRINTS=["Coast Circuit","Sky Sprint","Solar Flare","Moon Chase","Prism Rush"]
const ART=["froggy","flicky","orange_wisp","hero_chaos","cheese"]
const FOIL=["098388","1159ce","b53739","7629ae","482084"]
const STACK=Vector2(598,272)
var app
var p: Dictionary
var cards=[]
var wrap: Control
var actions: Control
var drag_start: Vector2
var tearing=false
var tear_fill: Control
var seal: Control
var skip_queued=false
var busy=false
var stage: Control

func secondary_click(i):
	app.inspect(p.key+"-"+str(i))

func next_pack():
	app.open_pack()

func open_screen():
	reset_stage()
	var sealed=p.opened==""
	if sealed:
		rays(stage,Vector2(720,499),410,Color(.4,1,.92,.59))
		app.txt(stage,("PRIZE PACK   %02d / 10" % (10-app.data.gifts.size())) if p.source=="Prize pack" else "BUDDY BOOSTER",220,96,1000,63,38,GOLD)
		app.txt(stage,"Click the pack or drag the seal to tear it open.",220,157,1000,37,20,PAPER)
		show_wrapper()
		app.btn(stage,"Tear seal",465,786,303,64,tear,GOLD,24)
		app.btn(stage,"Reveal all",787,786,188,64,reveal_all,BLUE,21)
		app.txt(stage,"Space   Tear or flip     /     S   Reveal all",240,852,960,38,17,MINT)
	else:
		app.txt(stage,"PACK  %02d" % app.data.packs.size(),220,94,1000,57,34,GOLD)
		deal(false)

func pack_summary():
	var fresh=p.revealed.filter(func(i):return app.resolve(p.key+"-"+str(i)).get("isNew",false)).size()
	var repeats=p.revealed.size()-fresh
	var copies="1 duplicate" if repeats==1 else "%d duplicates"%repeats
	return "%d new    /    %s    /    %d of 100 collected"%[fresh,copies,owned().size()]

func show_actions():
	if is_instance_valid(actions): actions.queue_free()
	actions=app.place(stage,Control.new(),0,0,1440,900)
	if p.revealed.size()==5:
		app.txt(actions,pack_summary(),232,706,976,38,21,PAPER)
		app.btn(actions,"Open another pack",355,766,435,71,next_pack,GOLD,26)
		app.btn(actions,"Build my deck",806,766,279,71,app.go.bind("build"),MINT,22)
		app.txt(actions,"Click a card to inspect it. Press Space for another pack.",250,847,940,38,18,MINT)
	else:
		app.btn(actions,"Reveal next    %d / 5"%p.revealed.size(),370,744,375,65,reveal_next,GOLD,23)
		app.btn(actions,"Reveal all",766,744,304,65,reveal_all)
		app.txt(actions,"Pick any card or press Space to flip the next one.",250,829,940,43,19,MINT)

func show_wrapper():
	wrap=wrapper(stage,p,558,222,320)
	wrap.rotation_degrees=-3
	wrap.mouse_filter=Control.MOUSE_FILTER_STOP
	wrap.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	wrap.gui_input.connect(wrapper_input)
	seal=wrap.get_child(0).get_node("Seal")
	seal.pivot_offset=Vector2(0,45)
	app.box(seal,0,43,360,7,INK,0)
	for j in 20:
		app.box(seal,j*18+2,45,11,3,PAPER,0)
	tear_fill=app.box(seal,0,42,1,9,GOLD,2)
	var tab=app.box(seal,354,-4,150,52,GOLD,9)
	app.txt(tab,"TEAR  ››",0,1,150,50,24,INK)
	tab.mouse_filter=Control.MOUSE_FILTER_STOP
	tab.mouse_default_cursor_shape=Control.CURSOR_DRAG
	tab.gui_input.connect(wrapper_input)
	wrap.mouse_exited.connect(func():
		if not tearing and not busy: wrap.rotation_degrees=-3)
	if pace():
		var t=wrap.create_tween()
		wrap.scale=Vector2.ONE*.62
		t.tween_property(wrap,"scale",Vector2.ONE,.34*pace()).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func reset_stage():
	if is_instance_valid(stage): stage.queue_free()
	stage=app.place(self,Control.new(),0,0,1440,900)
	busy=false
	tearing=false
	skip_queued=false

func pace():
	return 0.0 if app.data.reduced or app.data.mode=="instant" else .4 if app.data.mode=="quick" else 1.0

func owned():
	var ids={}
	for c in app.data.cards: ids[c.id]=true
	return ids

func wrapper(parent,pack,x,y,w):
	var zone=int(pack.run.get("zones",7))
	var tier=maxi(0,ZONES.find(zone))
	var node=app.place(parent,Control.new(),x,y,w,w*1.67)
	node.pivot_offset=node.size/2
	var base=app.place(node,Control.new(),0,0,360,600)
	base.scale=Vector2.ONE*w/360.0
	app.box(base,7,13,360,600,Color("0c153c8c"),7)
	app.box(base,0,0,360,600,Color(FOIL[tier]),5)
	app.box(base,14,53,332,495,INK,12)
	app.box(base,20,59,320,483,Color(FOIL[tier]),10)
	app.picture(base,"ui_result_pattern",20,182,320,260,true).modulate.a=.45
	app.picture(base,"ui_star_medallion",30,180,300,300)
	app.portrait(base,ART[tier],71,223,218)
	for line in 2:
		var title=app.txt(base,["POCKET","ARCADE"][line],26,60+line*63,308,90,64,GOLD if line==0 else PAPER)
		title.rotation_degrees=-4
		title.add_theme_color_override("font_outline_color",INK)
		title.add_theme_constant_override("outline_size",7)
	app.box(base,20,454,320,48,INK,2)
	app.txt(base,PRINTS[tier].to_upper(),27,449,306,57,29,GOLD)
	app.txt(base,pack.run.get("label","%d ZONES   /   5 CARDS"%zone),23,501,315,40,18,PAPER)
	for i in range(18):
		var fold=app.box(base,i*20,42,7+i%3,513,Color(1,1,1,.025+i%4*.014),0)
		fold.rotation_degrees=1.0
	var film=app.place(base,Control.new(),0,45,360,510)
	film.clip_contents=true
	var gloss=app.place(film,Control.new(),45,-79,83,700)
	gloss.rotation_degrees=18
	for i in 6:
		app.box(gloss,14*i,0,14,700,Color.from_hsv(.53+.092*i,.52,1,.12),0)
	app.box(gloss,38,0,22,700,Color(1,1,1,.18),0)
	app.box(gloss,73,0,4,700,Color(1,1,1,.25),0)
	if pace():
		var shine=gloss.create_tween().set_loops()
		shine.tween_property(gloss,"position:x",540.0,2.0).set_trans(Tween.TRANS_SINE)
		shine.tween_interval(.65)
		shine.tween_property(gloss,"position:x",45.0,1.3)
	for yy in [0,555]:
		var crimp=app.box(base,0,yy,360,45,Color(FOIL[tier]).lightened(.28),1)
		for j in 36: app.box(crimp,j*10,0,4,43,Color(1,1,1,.33),0)
		if yy==0:
			crimp.name="Seal"
			app.box(crimp,60,9,240,28,INK,6)
			app.txt(crimp,("RESUME" if pack.opened!="" else pack.run.get("runner",pack.source))+"   •   "+pack.key.to_upper(),62,6,236,35,17,PAPER)
	return node

# Rays and wrapper colors depend only on the visible milestone. No print is
# consulted until the corresponding card has been turned over.
func rays(parent,center,radius,tint):
	var burst=app.place(parent,Control.new(),center.x,center.y,1,1)
	burst.draw.connect(func():
		var fade=Color(tint,0)
		for i in 24:
			var a=i*TAU/24
			var left=Vector2.from_angle(a)*radius
			var right=left.rotated(.108)
			burst.draw_polygon(PackedVector2Array([Vector2.ZERO,left,right]),PackedColorArray([tint,fade,fade])))
	return burst

func wrapper_input(e):
	if busy: return
	if e is InputEventMouseButton and e.button_index==1:
		if e.pressed:
			drag_start=get_global_mouse_position()
			tearing=true
			tear_fill.size.x=18
		elif tearing: tear()
	if e is InputEventMouseMotion:
		if tearing:
			var amount=clampf(get_global_mouse_position().distance_to(drag_start)/145.0,0,1)
			tear_fill.size.x=maxf(18,360*amount)
			if pace():
				# The strip bends around its attached end before it breaks free.
				seal.rotation_degrees=-amount*amount*7
				seal.position.x=amount*12
			if amount>=1: tear()
		elif pace():
			var pos=wrap.get_local_mouse_position()
			wrap.rotation_degrees=clampf((pos.x-160)/21.0,-7,7)

func secure():
	if p.opened=="":
		p.opened=Time.get_datetime_string_from_system()
		return app.persist()
	return true

func tear():
	if busy or p.opened!="" or not secure(): return
	tearing=false
	busy=true
	if pace():
		# Let the sleeve fall away from the backs. The deal starts at this
		# same point and never needs to know what's on the other side.
		var backs=app.place(stage,Control.new(),STACK.x,STACK.y+43,245,342)
		stage.move_child(backs,wrap.get_index())
		for i in 3:
			var back=app.card(backs,{"back":true},0,0,245)
			back.rotation_degrees=[-3,3,0][i]
			back.set_process(false)
		var t=stage.create_tween().set_parallel(true)
		t.tween_property(tear_fill,"size:x",360,.07*pace())
		t.tween_property(backs,"position",STACK,.28*pace()).set_delay(.075*pace()).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		t.tween_property(seal,"position",Vector2(392,-84),.27*pace()).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(seal,"rotation_degrees",-25,.27*pace())
		t.tween_property(seal,"modulate:a",0,.17*pace()).set_delay(.1*pace())
		for i in 12:
			var at=wrap.get_transform()*Vector2(9+27*i,40)
			var shard=app.box(stage,at.x,at.y,8,19,GOLD if i%2 else MINT,2)
			var delay=i*.008*pace()
			shard.modulate.a=0
			t.tween_property(shard,"position",at+Vector2(18*i-86,-38-i%4*22),.28*pace()).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_property(shard,"rotation_degrees",245+i*35,.28*pace()).set_delay(delay)
			t.tween_property(shard,"modulate:a",0,.27*pace()).from(1.0).set_delay(delay)
		t.tween_property(wrap,"position:y",1010,.28*pace()).set_delay(.1*pace()).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(wrap,"rotation_degrees",26,.27*pace()).set_delay(.1*pace())
		await t.finished
		if not is_inside_tree(): return
		if skip_queued:
			busy=false
			reveal_all()
			return
	open_screen()

func deal(_fresh):
	cards.clear()
	for i in 5:
		# The hit area stays put during a flip. The print handles its own
		# hover lift and foil lighting without snapping the whole slot.
		var slot=app.place(stage,Control.new(),57+i*269,258,245,423)
		var node=app.place(slot,Control.new(),0,0,245,423)
		node.pivot_offset=Vector2(122,171)
		node.rotation_degrees=(i-2)*1.5
		slot.mouse_filter=Control.MOUSE_FILTER_STOP
		slot.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		cards.append(node)
		draw_card(i)
		slot.gui_input.connect(func(e):
			if not e is InputEventMouseButton or not e.pressed or busy: return
			if e.button_index==MOUSE_BUTTON_LEFT: reveal(i)
			elif e.button_index==MOUSE_BUTTON_RIGHT and i in p.revealed:
				secondary_click(i))
		slot.mouse_entered.connect(func():slot.z_index=5)
		slot.mouse_exited.connect(func():slot.z_index=0)
		if pace() and p.revealed.is_empty():
			var end_pos=slot.position
			slot.position=STACK
			var fan=slot.create_tween().set_parallel(true)
			fan.tween_property(slot,"position",end_pos,.35*pace()).set_delay(.05*i*pace()).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
			fan.tween_property(node,"rotation_degrees",node.rotation_degrees,.34*pace()).from(0.0).set_delay(.05*i*pace()).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	show_actions()

func draw_card(i):
	var node=cards[i]
	for child in node.get_children(): child.queue_free()
	if not p.revealed.has(i):
		app.card(node,{"back":true},0,0,245)
		app.box(node,38,367,169,45,BLUE,20)
		app.txt(node,"Flip   "+str(i+1),38,366,169,45,21,PAPER)
	else:
		var c=app.resolve(p.key+"-"+str(i))
		var tint=reveal_ink(c)
		app.card(node,c,0,0,245)
		if c.get("favorite",false):
			app.box(node,202,-7,50,50,INK,25)
			app.txt(node,"★",202,-8,50,50,30,GOLD)
		app.box(node,2,363,241,39,tint,12)
		app.txt(node,app.finish_name(c),8,363,229,39,18,INK)
		app.txt(node,"NEW" if c.get("isNew",false) else "DUPLICATE",0,405,245,29,16,MINT if c.get("isNew",false) else PAPER)

func grant(i):
	if i in p.revealed: return
	var c=p.prints[i].duplicate()
	c.uid=p.key+"-"+str(i)
	c.pack=p.key
	c.isNew=not owned().has(c.id)
	app.data.cards.append(c)
	p.revealed.append(i)
	if p.revealed.size()==5: app.data.resume=""

func reveal_ink(c):
	var rarity=app.catalog[c.id].rarity
	if rarity in ["Epic","Legendary"]: return Color(preload("res://card.gd").TIER[rarity])
	if c.finish in ["rainbow","secret"] or c.layout=="full_art": return GOLD
	return MINT if c.finish=="holographic" or rarity=="Rare" else PAPER

func reveal(i):
	if busy or not p.opened or i<0 or i>=5: return
	if i in p.revealed:
		app.inspect(p.key+"-"+str(i))
		return
	grant(i)
	if not app.persist(): return
	var node=cards[i]
	var c=p.prints[i]
	var rarity=app.catalog[c.id].rarity
	var top=rarity=="Legendary"
	var special=rarity=="Epic" or top or c.finish in ["secret","rainbow"] or c.layout=="full_art"
	var highlight=special or c.finish=="holographic"
	if pace():
		busy=true
		# Every back turns at the same speed. Special finishes only change
		# the motion after the print is visible.
		var t=node.create_tween().set_parallel(true)
		t.tween_property(node,"scale",Vector2(.01,1.04),.12*pace()).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		t.tween_property(node,"modulate",Color(.60,.71,.88),.12*pace())
		await t.finished
		if not is_inside_tree(): return
		busy=false
		if skip_queued:
			reveal_all()
			return
		var turn=node.create_tween()
		var size_peak=1.16 if top else 1.11 if special else 1.065 if rarity=="Rare" else 1.035
		turn.tween_property(node,"modulate",Color.WHITE,.08*pace())
		turn.parallel().tween_property(node,"scale",Vector2.ONE*size_peak,(.34 if special else .16)*pace()).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		turn.tween_property(node,"scale",Vector2.ONE,.18*pace()).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	draw_card(i)
	if pace() and highlight:
		spotlight(node,c)
		var count=18 if top else 12 if special else 7
		var ink=reveal_ink(c)
		for j in count:
			var angle=j*TAU/count
			var edge=Vector2.from_angle(angle)*Vector2(123,171)
			var spark=app.txt(node,"✦",94+edge.x,142+edge.y,55,52,27 if j%2 else 35,ink if j%2 else PAPER)
			var tween=spark.create_tween().set_parallel(true)
			tween.tween_property(spark,"position",spark.position+edge*.55,.68*pace()).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.tween_property(spark,"modulate:a",0,.66*pace())
			tween.chain().tween_callback(spark.queue_free)
	show_actions()

func spotlight(node,c):
	var tint=reveal_ink(c)
	var star=rays(node,Vector2(122,171),347,Color(tint,.85))
	node.move_child(star,0)
	star.scale=Vector2.ONE*.62
	var flash=star.create_tween().set_parallel(true)
	flash.tween_property(star,"scale",Vector2.ONE*1.35,.65*pace()).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	flash.tween_property(star,"modulate:a",0,.45*pace()).set_delay(.28*pace())
	flash.chain().tween_callback(star.queue_free)
	var badge=app.box(node,-5,-63,255,51,INK,12)
	var heading="FULL ART" if c.layout=="full_art" and c.finish not in ["rainbow","secret"] else app.FINISHES[c.finish].to_upper()
	var rarity=app.catalog[c.id].rarity
	if rarity in ["Epic","Legendary"]: heading=rarity.to_upper()
	app.txt(badge,"★  "+heading+"  ★",6,1,243,48,20,tint)
	badge.pivot_offset=Vector2(127,26)
	badge.scale=Vector2(.2,.2)
	var pop=badge.create_tween()
	pop.tween_property(badge,"scale",Vector2.ONE,.33*pace()).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_interval(.92*pace())
	pop.tween_property(badge,"modulate:a",0,.32*pace())
	pop.tween_callback(badge.queue_free)
	var mask=app.place(node,Control.new(),0,0,245,342)
	mask.clip_contents=true
	var gloss=app.box(mask,-68,-45,27,453,Color(1,1,1,.31),1)
	gloss.rotation_degrees=19
	var sweep=mask.create_tween()
	sweep.tween_property(gloss,"position:x",411,.63*pace()).set_trans(Tween.TRANS_SINE)
	sweep.tween_callback(mask.queue_free)

func reveal_next():
	if busy: return
	if p.opened=="":
		tear()
		return
	for i in 5:
		if i not in p.revealed:
			reveal(i)
			return
	next_pack()

func reveal_all():
	if busy:
		skip_queued=true
		return
	if not secure(): return
	for i in 5: grant(i)
	if app.persist(): open_screen()
