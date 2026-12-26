extends Control
## Pocket Arcade runs in its own project. All live card data belongs to this project.
const INK = Color("101e43")
const GOLD = Color("ffdb43")
const PAPER = Color("fff7de")
const MINT = Color("55efd5")
const BLUE = Color("15386a")
const LAB = Color("ff9258")
const FAMILIES = {"circuit":"Star Circuit", "coast":"Sun Coast", "shift":"Bit Shift", "lunar":"Moon Archive", "wave":"Airwave"}
const FINISHES = {"standard":"Standard", "metallic":"Metallic", "holographic":"Holographic", "rainbow":"Rainbow Foil", "secret":"Secret"}
const FILES = {"battle":"battle", "binder":"collection", "decks":"collection", "packs":"boosters", "lab":"boosters", "open":"boosters", "history":"boosters"}
var catalog: Dictionary
var starters: Array
var loaners: Array
var help: Array
var data: Dictionary
var rewards
var page = ""
var scenario = ""
var felix = false
var view
var nav: Control
var overlay: Control
var notice: Label
var textures = {}
var sounds = {}
var heavy = SystemFont.new()
var regular = SystemFont.new()
var active_pack = ""
var profile_path = ""
var last_snapshot = ""

func _ready():
	Engine.max_fps = 60
	var args = OS.get_cmdline_user_args()
	felix = "--felix" in args or FileAccess.file_exists("res://felix.txt")
	heavy.font_names = PackedStringArray(["Arial Black","Segoe UI Black","Arial"])
	heavy.font_weight = 900
	regular.font_names = PackedStringArray(["Segoe UI","Arial"])
	regular.font_weight = 650
	var table = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
	catalog = table.cards
	starters = table.starters
	loaners = table.loaners
	help = table.help
	rewards = preload("res://rewards.gd").new(catalog)
	get_window().title = "Pocket Arcade  /  Spinball Runners" + ("  /  Felix Playtest" if felix else "")
	load_profile(felix or "--lab" in args)
	go("open" if active_pack != "" else "home")
	print("Pocket Arcade ready / 100 Buddies / "+("Felix" if felix else "Personal"))

func _draw():
	draw_rect(Rect2(0,0,1440,900),Color("075772"))
	for y in range(13):
		for x in range(20):
			if (x+y)%2: draw_rect(Rect2(x*76,y*76,76,76),Color(1,1,1,0.026))
	draw_line(Vector2(0,79),Vector2(1440,79),MINT,4)

func sound(cue):
	if data.get("muted",false) or not get_window().has_focus() or DisplayServer.get_name()=="headless" or OS.get_environment("POCKET_REVIEW")!="": return
	if not sounds.has(cue):
		var path="res://art/"+cue+".wav"
		if not FileAccess.file_exists(path):
			path=ProjectSettings.globalize_path("res://").path_join("../../../assets/audio/runners/"+cue+".wav").simplify_path()
		if not FileAccess.file_exists(path): return
		var player=AudioStreamPlayer.new()
		player.stream=AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(path))
		player.volume_db=-14
		add_child(player)
		sounds[cue]=player
	sounds[cue].play()

func asset(key):
	if textures.has(key): return textures[key]
	var local = "res://art/"+key+".png"
	var image = Image.new()
	if FileAccess.file_exists(local):
		image.load_png_from_buffer(FileAccess.get_file_as_bytes(local))
	else:
		var root = ProjectSettings.globalize_path("res://").path_join("../../../assets/ui").simplify_path()
		var path = root.path_join("runners/"+key.trim_prefix("ui_")+".png") if key.begins_with("ui_") else root.path_join("buddies/"+("pilot/" if catalog[key].pool=="pilot" else "rumble_party/")+key+".png")
		if FileAccess.file_exists(path): image.load(path)
	if image.is_empty():
		textures[key] = null
		return null
	if catalog.has(key):
		var r = catalog[key].crop
		image = image.get_region(Rect2i(int(r[0]),int(r[1]),int(r[2]),int(r[3])))
	image.generate_mipmaps()
	textures[key] = ImageTexture.create_from_image(image)
	return textures[key]

func place(parent,node,x,y,w,h):
	parent.add_child(node)
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node

func style(color,rounding=16,shadow=0):
	var s = StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(rounding)
	if shadow:
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0,shadow)
		s.shadow_color = Color(0.01,0.04,0.14,0.36)
	return s

func box(parent,x,y,w,h,color,rounding=16):
	var panel = place(parent,Panel.new(),x,y,w,h)
	panel.add_theme_stylebox_override("panel",style(color,rounding))
	return panel

func txt(parent,text,x,y,w,h,font_size=18,color=Color.WHITE,center=true):
	var font = heavy if font_size >= 24 else regular
	var single = h < 2.15 * font_size and not "\n" in str(text)
	if single:
		var measure=font.get_string_size(str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size)
		if measure.x>w-2:
			font_size=maxi(10,int(font_size*(w-2)/measure.x))
		var height=maxf(h,font.get_height(font_size)+5)
		y-=(height-h)*.5
		h=height
	var label = place(parent,Label.new(),x,y,w,h)
	label.text = str(text)
	label.add_theme_font_override("font",font)
	label.add_theme_color_override("font_color",color)
	label.add_theme_font_size_override("font_size",font_size)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center: label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF if single else TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	return label

func btn(parent,text,x,y,w,h,callback,color=PAPER,font_size=18):
	var b = place(parent,Button.new(),x,y,w,h)
	b.text = str(text)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",heavy if font_size>=22 else regular)
	b.add_theme_font_size_override("font_size",font_size)
	b.clip_text = true
	var ink = INK if color.get_luminance()>.37 else Color.WHITE
	for k in ["font_color","font_pressed_color","font_hover_color","font_focus_color"]:
		b.add_theme_color_override(k,ink)
	for k in ["normal","hover","pressed","disabled","focus"]:
		var s = style(color.lightened(.18) if k=="hover" else color,12,3 if k=="normal" else 0)
		if k=="disabled": s.bg_color=Color("476178")
		if k=="focus":
			s.bg_color=Color.TRANSPARENT
			s.set_border_width_all(2)
			s.border_color=LAB
		b.add_theme_stylebox_override(k,s)
	b.pressed.connect(callback)
	return b

func picture(parent,key,x,y,w,h,stretch=false):
	var img = place(parent,TextureRect.new(),x,y,w,h)
	img.texture = asset(key)
	img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_SCALE if stretch else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if not img.texture: txt(img,"★\nART PENDING",0,0,w,h,14,GOLD)
	return img

func portrait(parent,id,x,y,side):
	return picture(parent,id,x,y,side,side)

func card(parent,copy,x,y,width):
	var c = place(parent,preload("res://card.gd").new(),x,y,width,width*88.0/63.0)
	c.setup(self,copy)
	return c

func choose(parent,items,index,x,y,w,h,callback):
	var menu = place(parent,OptionButton.new(),x,y,w,h)
	menu.mouse_filter=Control.MOUSE_FILTER_STOP
	menu.fit_to_longest_item=false
	menu.clip_text=true
	menu.add_theme_font_size_override("font_size",18)
	menu.add_theme_stylebox_override("normal",style(BLUE,9))
	menu.add_theme_stylebox_override("hover",style(BLUE.lightened(.1),9))
	menu.get_theme_stylebox("normal").content_margin_left=11
	menu.get_theme_stylebox("hover").content_margin_left=11
	menu.get_popup().add_theme_font_size_override("font_size",18)
	for item in items: menu.add_item(str(item))
	menu.select(maxi(0,index))
	menu.item_selected.connect(callback)
	return menu

func fresh(lab):
	return {"version":1,"kind":"pocket-arcade-native","lab":lab,"cards":[],"packs":[],"runs":[],"decks":[],"settings":{},"album":{},
		"selected":0,"rival":"casual","speed":650,"reduced":false,"mode":"normal","played":0,"wins":0,"feedback":{},"resume":""}

func load_profile(lab):
	profile_path="user://"+("felix_" if felix else "")+("sandbox" if lab else "collection")+".json"
	data=fresh(lab)
	last_snapshot=""
	if FileAccess.file_exists(profile_path):
		last_snapshot=FileAccess.get_file_as_string(profile_path)
		var loaded=JSON.parse_string(last_snapshot)
		if valid(loaded):
			data=loaded
		else:
			toast("Unreadable profile preserved. Using a separate recovery file.")
			profile_path=profile_path+"."+str(Time.get_ticks_msec())
	if not lab and data.packs.is_empty():
		enqueue("Welcome",rewards.pack({"key":"welcome-v1","roster":loaners,"zones":7}),{})
		persist()
	active_pack=data.get("resume","")
	if pack_by_key(active_pack).is_empty(): active_pack=""

func valid(s):
	if not s is Dictionary or s.get("kind")!="pocket-arcade-native" or s.get("version")!=1 or s.get("lab")!=data.lab: return false
	for k in fresh(data.lab):
		if not s.has(k): return false
		var t=typeof(fresh(data.lab)[k])
		if t==TYPE_INT:
			if typeof(s[k]) not in [TYPE_INT,TYPE_FLOAT] or s[k]!=int(s[k]): return false
			s[k]=int(s[k])
		elif typeof(s[k])!=t: return false
	if s.selected<0 or s.selected>=starters.size()+s.decks.size() or s.rival not in ["casual","aggressive","defensive","trickster"]: return false
	if s.mode not in ["normal","quick","instant"] or s.speed not in [0,280,650,1150]: return false
	var cfg=s.settings
	if not cfg.get("roster",[]) is Array or cfg.get("roster",[]).any(func(id):return not catalog.has(id)): return false
	if not cfg.get("runner","") is String or not cfg.get("controlled",false) is bool: return false
	var zones=cfg.get("zones",7)
	if typeof(zones) not in [TYPE_FLOAT,TYPE_INT] or int(zones) not in [7,10,14,20,30]: return false
	for chance in ["upgrade","fullChance","rainbowChance","secretChance"]:
		var rate=cfg.get(chance,0)
		if typeof(rate) not in [TYPE_INT,TYPE_FLOAT] or rate<0 or rate>100: return false
	if not s.feedback.get("notes","") is String: return false
	for r in s.runs:
		if not valid_run(r): return false
	var refs = {}
	for id in (catalog.keys() if s.lab else loaners): refs["loan-"+id]=true
	for c in s.cards:
		if not valid_print(c) or not c.get("uid") is String or refs.has(c.uid): return false
		refs[c.uid]=true
	for deck in s.decks:
		if not deck is Dictionary or not deck.get("name") is String or not deck.get("refs") is Array or deck.refs.size()!=12: return false
		for uid in deck.refs:
			if not refs.has(uid) or deck.refs.count(uid)>1: return false
	for i in s.packs.size():
		var p = s.packs[i]
		if not p is Dictionary or p.get("key")!="p"+str(i+1) or not p.get("prints") is Array or p.prints.size()!=5: return false
		if not p.get("revealed") is Array or not p.get("run") is Dictionary or not p.get("source") is String or not p.has("opened"): return false
		if not p.opened is String or p.source not in ["Endless","Challenge","Welcome"]: return false
		if p.source=="Endless" and (not s.lab or not valid_run(p.run) or int(p.run.zones) not in [7,10,14,20,30]): return false
		if p.source=="Challenge" and not valid_run(p.run): return false
		if p.source=="Welcome" and not p.run.is_empty(): return false
		for c in p.prints:
			if not valid_print(c): return false
		var slots = []
		for j in p.revealed:
			if typeof(j) not in [TYPE_INT,TYPE_FLOAT] or j!=int(j) or int(j)<0 or int(j)>4 or slots.has(int(j)) or not refs.has(p.key+"-"+str(int(j))): return false
			slots.append(int(j))
		p.revealed=slots
		if not p.run.is_empty() and not p.run.get("picks") is Array: return false
	return true

func valid_run(r):
	if not r is Dictionary: return false
	for field in ["key","team","runner","reason"]:
		if not r.get(field) is String: return false
	for field in ["zones","acts","seed"]:
		if typeof(r.get(field)) not in [TYPE_INT,TYPE_FLOAT]: return false
	if not r.get("eligible") is bool or not r.has("score") or not r.get("picks") is Array: return false
	for pick in r.picks:
		if not pick is Dictionary or not catalog.has(pick.get("id")) or not pick.has_all(["score","level","act"]): return false
	return true

func valid_print(c):
	return c is Dictionary and catalog.has(c.get("id")) and FINISHES.has(c.get("finish")) and FAMILIES.has(c.get("family")) and c.get("layout") in ["regular","full_art"]

func persist():
	var snapshot = JSON.stringify(data)
	var temp = profile_path+".tmp"
	var file = FileAccess.open(temp,FileAccess.WRITE)
	if file:
		file.store_string(snapshot)
		file.flush()
		file.close()
		if FileAccess.get_file_as_string(temp)==snapshot and DirAccess.rename_absolute(temp,profile_path)==OK:
			last_snapshot=snapshot
			return true
	toast("Save failed. Check free disk space. Changes were not applied.")
	if not last_snapshot.is_empty(): data=JSON.parse_string(last_snapshot)
	return false

func enqueue(source,prints,run):
	var key = "p"+str(data.packs.size()+1)
	data.packs.append({"source":source,"key":key,"prints":prints,"run":run,"opened":"","revealed":[]})
	return key

func pack_by_key(key):
	for p in data.packs:
		if p.key==key: return p
	return {}

func resolve(uid):
	if uid.begins_with("loan-"):
		return {"id":uid.trim_prefix("loan-"),"uid":uid,"finish":"standard","layout":"regular","family":"circuit"}
	for c in data.cards:
		if c.uid==uid: return c
	return {}

func decks():
	var list = starters.duplicate(true)
	for d in list: d.refs = d.ids.map(func(id):return "loan-"+id)
	return list+data.decks

func deck_ids():
	return decks()[int(data.selected)].refs.map(func(uid):return resolve(uid).id)

func toast(message):
	if is_instance_valid(notice): notice.queue_free()
	notice=txt(self,message,244,821,952,57,20,GOLD)
	notice.add_theme_stylebox_override("normal",style(INK,14,4))
	notice.z_index=99
	get_tree().create_timer(3.2).timeout.connect(notice.queue_free)

func go(next,practice=""):
	close_popup()
	if is_instance_valid(view):
		remove_child(view)
		view.queue_free()
	if is_instance_valid(nav): nav.queue_free()
	page=next
	scenario=practice
	if page=="lab" and not data.lab: load_profile(true)
	nav=box(self,0,0,1440,77,INK,0)
	picture(nav,"ui_ring",24,18,40,40)
	txt(nav,"POCKET ARCADE",72,0,215,76,21,GOLD,false)
	var tabs={"home":"Play","binder":"My Binder","decks":"My Decks","packs":"Booster Packs","history":"Memories","lab":"Cheats"}
	var index=0
	for key in tabs:
		btn(nav,tabs[key],278+index*139,16,131,44,go.bind(key),MINT if page==key else BLUE,17)
		index+=1
	btn(nav,"Exit sandbox" if data.lab else "Sandbox",1120,16,155,44,swap_profile,LAB if data.lab else PAPER)
	btn(nav,"Options",1285,16,130,44,options)
	if FILES.has(page):
		view=load("res://"+FILES[page]+".gd").new()
		place(self,view,0,0,1440,900)
		view.setup(self)
	else:
		view=place(self,Control.new(),0,0,1440,900)
		home()

func swap_profile():
	load_profile(not data.lab)
	go("home")

func home():
	picture(view,"ui_title_scene",0,80,1440,820,true)
	box(view,0,80,1440,820,Color(0.025,0.064,0.22,.33),0)
	box(view,56,138,652,686,Color("101e43ee"),34)
	txt(view,"SPINBALL  RUNNERS     /     "+("FELIX  PLAYTEST" if felix else "CARD  CLUB"),96,155,563,36,19,MINT)
	var heading=txt(view,"POCKET",86,200,594,114,97,GOLD)
	heading.add_theme_color_override("font_shadow_color",Color("923e23"))
	heading.add_theme_constant_override("shadow_offset_y",6)
	heading.rotation_degrees=-3
	var sub=txt(view,"ARCADE",86,292,594,109,91,PAPER)
	sub.add_theme_color_override("font_shadow_color",Color("126897"))
	sub.add_theme_constant_override("shadow_offset_y",6)
	sub.rotation_degrees=-3
	txt(view,"★     B A N K    S H O T     ★",115,397,530,48,25,MINT)
	btn(view,"PLAY NOW",101,461,558,79,go.bind("battle"),GOLD,33)
	txt(view,"Deck",103,559,230,30,17,MINT,false)
	txt(view,"Rival",388,559,245,30,17,MINT,false)
	choose(view,decks().map(func(d):return d.name),int(data.selected),101,591,267,47,func(i):data.selected=i;persist())
	var rivals=["casual","aggressive","defensive","trickster"]
	choose(view,["Moss / Casual","Poppy / Aggressive","Pip / Defensive","Felix / Trickster"],rivals.find(data.rival),388,591,271,47,func(i):data.rival=rivals[i];persist())
	btn(view,"How to play",100,660,264,53,how,PAPER,20)
	btn(view,"Bank shot demo",384,660,275,53,go.bind("battle","banks"),MINT,20)
	btn(view,"Leave feedback" if felix else "Options & saves",100,735,559,50,feedback if felix else options,BLUE)
	for i in 3:
		var id=["froggy","chao","cheese"][i]
		var print_copy=resolve("loan-"+id)
		print_copy.finish=["holographic","secret","rainbow"][i]
		print_copy.family=["coast","lunar","circuit"][i]
		var face=card(view,print_copy,810+i*126,196+abs(i-1)*29,292)
		face.rotation_degrees=(i-1)*15
	btn(view,"OPEN TEST PACK",795,696,536,74,test_pack,MINT,30)
	btn(view,"Booster sandbox   /   Cheats",835,786,456,51,go.bind("lab"),INK,20)
	if not data.resume.is_empty():
		btn(view,"Resume pack "+data.resume.to_upper(),858,124,410,50,resume_opening,GOLD,21)

func resume_opening():
	active_pack=data.resume
	go("open")

func test_pack():
	if not data.lab: load_profile(true)
	sound("feature")
	active_pack=""
	go("open")

func popup(w,h):
	close_popup()
	overlay=box(self,0,0,1440,900,Color(0.01,0.03,0.13,.77),0)
	overlay.mouse_filter=Control.MOUSE_FILTER_STOP
	overlay.z_index=50
	var panel = box(overlay,(1440-w)*.5,(900-h)*.5,w,h,INK,24)
	btn(panel,"×",w-64,17,45,43,close_popup,LAB,22)
	return panel

func close_popup():
	if is_instance_valid(overlay):
		overlay.queue_free()
		overlay=null

func how():
	var panel=popup(875,676)
	txt(panel,"BANK SHOT",42,22,754,68,42,GOLD,false)
	for i in help.size():
		txt(panel,str(i+1)+".   "+help[i],48,112+i*80,776,74,21,PAPER,false)
	txt(panel,"Drag or click to aim. The lit lanes show your exact damage.",40,583,795,60,21,MINT)

func inspect(uid):
	var c=resolve(uid)
	if c.is_empty(): return
	var info=catalog[c.id]
	var d=info.stats
	var p=pack_by_key(c.get("pack",""))
	var panel=popup(1160,750)
	var face=card(panel,c,49,48,460)
	txt(panel,"NO. %03d   /   %s   /   %s"%[info.number,info.rarity.to_upper(),d.type.to_upper()],557,48,535,36,19,MINT,false)
	txt(panel,info.name,555,89,548,70,37,GOLD,false)
	txt(panel,FAMILIES[c.family]+"   •   "+finish_name(c),556,163,558,46,22,PAPER,false)
	txt(panel,"%d ENERGY      %d ATK      %d HP"%[d.cost,d.atk,d.hp],556,223,555,40,24,MINT,false)
	txt(panel,d.ability+"   /   "+d.text,556,270,550,80,21,PAPER,false)
	box(panel,550,369,554,228,PAPER,12)
	var lines=info.pinballText+"\n\n"+info.flavorText
	if not p.is_empty():
		var r=p.run
		lines="%s   /   %s   /   %s\n"%[p.source,p.key.to_upper(),p.opened.replace("T","   ")]
		if not r.is_empty():
			lines+="%s   /   %s   /   %d Zones   /   %d Acts\n"%[r.runner,r.team,r.zones,r.acts]
			lines+="Score %s   /   Seed %s\n"%[r.score,r.seed]
			for pick in r.picks:
				if pick.id==c.id:
					lines+="Recruited after Act %s   /   Lv. %s\nBuddy points   %s\n"%[pick.act,pick.level,pick.score]
		lines+="Original   /   "+finish_name(c)+"   •   "+c.uid.to_upper()
	txt(panel,lines,575,382,509,200,18,INK,false)
	btn(panel,"Flip",174,692,211,45,func():face.flip_side();sound("score"),MINT)
	if not uid.begins_with("loan-"):
		btn(panel,"★ Favorite" if c.get("favorite",false) else "Favorite",552,625,243,59,mark.bind(uid,"favorite"),GOLD if c.get("favorite",false) else PAPER)
		btn(panel,"On display" if c.get("preferred",false) else "Display in binder",807,625,297,59,mark.bind(uid,"preferred"),MINT if c.get("preferred",false) else PAPER)

func mark(uid,key):
	var c=resolve(uid)
	var enabled=not c.get(key,false)
	if key=="preferred":
		for other in data.cards:
			if other.id==c.id: other.preferred=false
	c[key]=enabled
	persist()
	if page=="binder" and view.has_method("refresh"): view.refresh()
	if page=="open" and view.p.key==c.get("pack",""): view.draw_card(int(uid.get_slice("-",1)))
	inspect(uid)

func finish_name(c):
	return ("Full Art · " if c.layout=="full_art" else "")+FINISHES[c.finish]

func options():
	var p=popup(830,610)
	txt(p,"OPTIONS",42,29,640,55,36,GOLD,false)
	txt(p,"Opponent speed",52,120,308,46,20,PAPER,false)
	choose(p,["Relaxed","Normal","Quick","Instant"],[1150,650,280,0].find(data.speed),378,120,390,46,func(i):data.speed=[1150,650,280,0][i];persist())
	txt(p,"Motion",52,184,308,46,20,PAPER,false)
	choose(p,["Full","Reduced"],int(data.reduced),378,184,390,46,func(i):data.reduced=i==1;persist())
	btn(p,"Export profile",51,272,348,54,save_backup,GOLD)
	btn(p,"Import profile",420,272,348,54,choose_file.bind(false))
	btn(p,"Import pinball run",51,345,348,54,choose_file.bind(true))
	btn(p,"Playtest feedback",420,345,348,54,feedback,MINT)
	txt(p,"Local only. Personal and sandbox profiles stay separate.\nImporting a profile replaces this profile after confirmation.",49,424,731,79,18,MINT)
	btn(p,"Sound effects   /   "+("Off" if data.get("muted",false) else "On"),54,518,716,52,func():
		data.muted=not data.get("muted",false)
		persist()
		sound("ring_a")
		options(),MINT)

func file_picker(save_mode,title,callback):
	var f=FileDialog.new()
	f.access=FileDialog.ACCESS_FILESYSTEM
	f.file_mode=FileDialog.FILE_MODE_SAVE_FILE if save_mode else FileDialog.FILE_MODE_OPEN_FILE
	f.title=title
	f.filters=PackedStringArray(["*.json ; JSON"])
	f.current_dir=OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if save_mode: f.current_file=title+".json"
	add_child(f)
	f.file_selected.connect(callback)
	f.visibility_changed.connect(func():
		if not f.visible: f.queue_free())
	f.popup_centered(Vector2i(850,580))

func save_backup():
	file_picker(true,"Pocket Arcade "+("Sandbox" if data.lab else "Collection"),write_json.bind(data))

func write_json(path,value):
	var f=FileAccess.open(path,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(value,"\t"))
		f.close()
		toast("Saved "+path.get_file())
	else: toast("Could not save this file.")

func choose_file(run):
	file_picker(false,"Import run" if run else "Restore backup",func(path):read_json(FileAccess.get_file_as_string(path),run))

func read_json(text,run):
	var item=JSON.parse_string(text)
	if run:
		var list=rewards.parse(item)
		if list.is_empty(): return toast(rewards.error)
		var added=0
		for r in list:
			if data.runs.any(func(old):return old.key==r.key): continue
			data.runs.append(r)
			if r.eligible:
				enqueue("Challenge",rewards.pack({"run":r}),r)
				added+=1
		persist()
		go("history")
		toast("%d packs earned from new runs."%added)
	elif valid(item):
		confirm("Replace this profile with the selected backup?",func():
			data=item
			persist()
			go("home"))
	else: toast("Choose a valid backup for this profile.")

func confirm(message,action):
	var p=popup(700,278)
	txt(p,message,47,56,600,90,25,PAPER)
	btn(p,"Cancel",56,178,258,54,close_popup)
	btn(p,"Confirm",362,178,277,54,action,LAB)

func feedback():
	var p=popup(840,571)
	txt(p,"FELIX   /   PLAYTEST NOTES",40,24,730,62,32,GOLD,false)
	txt(p,"Try a pack, bank through Cheese in the demo, then play a match. What surprised you? Which part would you play again?",48,95,740,84,21,PAPER,false)
	var notes=place(p,TextEdit.new(),48,193,743,249)
	notes.mouse_filter=Control.MOUSE_FILTER_STOP
	notes.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	notes.placeholder_text="Pack opening, controls, favorite pull, best shot…"
	notes.text=data.feedback.get("notes","")
	notes.add_theme_font_size_override("font_size",21)
	var save_notes=func():
		data.feedback={"notes":notes.text,"matches":data.played,"wins":data.wins,"opened":data.packs.filter(func(pack):return pack.revealed.size()==5).size()}
		persist()
	btn(p,"Keep locally",47,465,337,60,func():save_notes.call();close_popup(),MINT)
	btn(p,"Export notes",427,465,364,60,func():save_notes.call();file_picker(true,"Pocket Arcade feedback",write_json.bind(data.feedback)),GOLD)

func _unhandled_key_input(event):
	if not event.pressed or event.echo: return
	if is_instance_valid(overlay):
		if event.keycode==KEY_ESCAPE: close_popup()
		return
	if event.keycode==KEY_ESCAPE and page!="home": go("home")
	elif event.keycode==KEY_F1: how()
	elif view.has_method("shortcut"): view.shortcut(event.keycode)
