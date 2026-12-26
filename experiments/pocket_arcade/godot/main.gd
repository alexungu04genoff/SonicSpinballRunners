extends Control
## Pocket Arcade runs in its own project. All live card data belongs to this project.
const INK = Color("0a162b")
const GOLD = Color("ffda45")
const PAPER = Color("e6f1ff")
const MINT = Color("70e1ff")
const BLUE = Color("192b48")
const QUIET = Color("b8cce8")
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
var heavy: Font = ThemeDB.fallback_font
var regular: Font = ThemeDB.fallback_font
var active_pack = ""
var one_shot := {}
var profile_path = ""
var last_snapshot = ""
var last_zone := ""
var skyline: GDScript

func _ready():
	Engine.max_fps = 60
	var args = OS.get_cmdline_user_args()
	felix = "--felix" in args or FileAccess.file_exists("res://felix.txt")
	# Only the live menu's style definitions and system fonts are shared.
	var theme_path="res://menu_theme.tres"
	if not FileAccess.file_exists(theme_path):
		theme_path=ProjectSettings.globalize_path("res://").path_join("../../../assets/ui/runners/runners_theme.tres").simplify_path()
	theme=load(theme_path)
	heavy=theme.get_font("font","RaceHeading")
	regular=theme.default_font
	var table = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
	catalog = table.cards
	starters = table.starters
	loaners = table.loaners
	help = table.help
	rewards = preload("res://rewards.gd").new(catalog)
	get_window().title = "Pocket Arcade  /  Spinball Runners" + ("  /  Felix Playtest" if felix else "")
	load_profile(felix or "--lab" in args)
	if OS.has_feature("editor") and "--skyline" in args:
		get_tree().quit(0 if watch_skyline() else 1)
		return
	if "--check-skyline" in args and DisplayServer.get_name()=="headless":
		# The stock release executable cannot run external test scripts.
		# Exercise the real packaged scene and its dynamic dependencies here.
		go("battle","tutorial")
		var sky = view.scenery
		if sky:
			if not sky.camera: await sky.board_ready
			if sky.camera and sky.ledge.find_child("Skeleton3D",true,false):
				print("Packed Skyline ready / ",sky.zone)
				get_tree().quit()
				return
		get_tree().quit(1)
		return
	go("open" if active_pack != "" else "home")
	print("Pocket Arcade ready / 100 Buddies / "+("Felix" if felix else "Personal"))

func _draw():
	draw_rect(Rect2(0,0,1440,900),INK)
	if page=="home":
		# Same racing stripe, checks and loop as the current run setup.
		var top=Vector2(717,77)
		var bottom=Vector2(604,900)
		draw_polygon(PackedVector2Array([Vector2(0,77),top,bottom,Vector2(0,900)]),
			PackedColorArray([Color("127af9"),Color("1046c9"),INK,Color("102663")]))
		var step=(bottom-top)/52
		var across=Vector2(16,0)
		for i in 52:
			var at=top+i*step-across*(1+i%2)
			draw_colored_polygon([at,at+step,at+step+across,at+across],Color("70e1ff37"))
		draw_line(top,bottom,Color("377cef"),2,true)
		var center=Vector2(333,471)
		for i in 3:
			var radius=270+i*21
			var color=Color(MINT,.28-.08*i)
			draw_arc(center,radius,-2.61,1.08,125,color,2,true)
			var end=center+Vector2.from_angle(2.23)*radius
			draw_line(end-Vector2(490,303),end,color,2,true)
		draw_circle(center,246,Color("1975ef"),true,-1,true)
		draw_arc(center,238,-.74,4.12,144,Color("ff9c18"),15,true)
		draw_arc(center,251,-.74,4.12,144,GOLD,19,true)
		draw_arc(center,251,4.25,4.81,30,MINT,19,true)
		draw_circle(center+Vector2.from_angle(-1.11)*251,21,Color.WHITE,true,-1,true)
	elif page=="battle":
		draw_rect(Rect2(0,77,1440,823),Color("10213b"))
	else:
		draw_rect(Rect2(0,77,1440,823),Color("102663"))
		var corner=Vector2(-85,76)
		draw_circle(corner,230,Color("124bc3"),true,-1,true)
		draw_arc(corner,230,0,PI,92,Color("377cef"),14,true)
		draw_arc(Vector2(1440,900),236,PI,1.5*PI,80,Color("2154a4"),17,true)
	draw_line(Vector2(0,78),Vector2(1440,78),Color("29456b"),2)

func sound(cue):
	if data.get("muted",false) or not get_window().has_focus() or DisplayServer.get_name()=="headless" or OS.get_environment("POCKET_REVIEW")!="": return
	if not sounds.has(cue):
		var player=AudioStreamPlayer.new()
		player.stream=preload("res://cues.gd").build(cue)
		player.volume_db=-10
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
		var path = root.path_join("buddies/"+("pilot/" if catalog[key].pool=="pilot" else "rumble_party/")+key+".png")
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
	if font==heavy: label.theme_type_variation=&"RaceHeading"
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
	var primary=color==GOLD or color==MINT
	var font=heavy if primary and font_size>=22 else regular
	b.theme_type_variation=&"SetupPlay" if primary else &"SetupChoice"
	b.add_theme_font_override("font",font)
	var width=font.get_string_size(str(text),HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	b.add_theme_font_size_override("font_size",mini(font_size,maxi(11,int(font_size*(w-14)/maxf(1,width)))))
	b.clip_text = true
	if color==PAPER: color=BLUE
	var ink = INK if color.get_luminance()>.37 else Color.WHITE
	for k in ["font_color","font_pressed_color","font_hover_color","font_focus_color","font_hover_pressed_color"]:
		b.add_theme_color_override(k,ink)
	if color!=GOLD and color!=BLUE:
		b.add_theme_stylebox_override("normal",style(color,10))
		b.add_theme_stylebox_override("hover",style(color.lightened(.18),10))
		b.add_theme_stylebox_override("pressed",style(color,10))
	if color==BLUE: b.add_theme_color_override("font_pressed_color",INK)
	b.pressed.connect(callback)
	return b

func picture(parent,key,x,y,w,h,stretch=false):
	if key.begins_with("ui_"):
		var icon=preload("res://arcade_art.gd").new()
		icon.key=key
		return place(parent,icon,x,y,w,h)
	var img = place(parent,TextureRect.new(),x,y,w,h)
	img.texture = asset(key)
	img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_SCALE if stretch else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if not img.texture: txt(img,"★\nART PENDING",0,0,w,h,14,GOLD)
	return img

func portrait(parent,id,x,y,side):
	return picture(parent,id,x,y,side,side)

func stat(parent,kind,value,cx,cy,diameter):
	var badge=picture(parent,"ui_"+kind,cx-diameter*.5,cy-diameter*.5,diameter,diameter)
	var number=txt(badge,int(value),0,-diameter*.03 if kind=="health" else 0,
		diameter,diameter,roundi(diameter*.46),INK)
	number.add_theme_font_override("font",heavy)
	number.add_theme_constant_override("outline_size",0)
	return number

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

func match_skyline() -> GDScript:
	if skyline: return skyline
	if DisplayServer.get_name()=="headless" and "--check-skyline" not in OS.get_cmdline_user_args(): return null
	var folder := OS.get_executable_path().get_base_dir()
	if OS.has_feature("editor"):
		folder = ProjectSettings.globalize_path("res://").path_join("../../../test-results/pocket-arcade").simplify_path()
		var args := OS.get_cmdline_user_args()
		var pack := args.find("--review-pack")
		if pack>=0 and pack+1<args.size(): folder=args[pack+1].get_base_dir()
	var path := folder.path_join("Skyline.pck")
	if FileAccess.file_exists(path) and ProjectSettings.load_resource_pack(path, false):
		skyline = load("res://experiments/skyline_cruiser/match_view.gd") as GDScript
	return skyline

func watch_skyline() -> bool:
	# The checkout has the full 3D renderer. Only the fishing decision crosses
	# the project boundary, leaving profiles and card instances in Pocket Arcade.
	var root_path := ProjectSettings.globalize_path("res://").path_join("../../..").simplify_path()
	var scene := "experiments/skyline_cruiser/cruiser.tscn"
	if not FileAccess.file_exists(root_path.path_join(scene)): return false
	var args := PackedStringArray(["--path", root_path, "--windowed"])
	for screen in DisplayServer.get_screen_count():
		if screen == DisplayServer.get_primary_screen(): continue
		var pos := DisplayServer.screen_get_position(screen) + Vector2i(32, 50)
		args.append_array(["--screen", str(screen), "--position", "%d,%d" % [pos.x, pos.y]])
		break
	args.append_array(["--resolution", "1600x900", "res://" + scene, "--"])
	if "froggy" in deck_ids(): args.append("--froggy")
	return OS.create_process(OS.get_executable_path(), args) != -1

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
	queue_redraw()
	scenario=practice
	if page=="lab" and not data.lab: load_profile(true)
	nav=box(self,0,0,1440,77,INK,0)
	nav.z_index=10
	picture(nav,"ui_ring",24,18,40,40)
	txt(nav,"POCKET ARCADE",72,0,215,76,21,GOLD,false)
	if page=="battle":
		if scenario=="tutorial":
			txt(nav,"TUTORIAL ACT     ★     Take Moss’s last 7 Rings",288,0,753,77,22,MINT)
			btn(nav,"Skip tutorial",1068,14,164,48,finish_lesson,BLUE)
		else:
			txt(nav,"BUMPER SHOT",570,0,300,77,25,PAPER)
			btn(nav,"Keywords",878,14,177,48,keywords,BLUE)
			btn(nav,"How to play",1068,14,164,48,how,BLUE)
		btn(nav,"Leave match",1244,14,165,48,leave_match,BLUE)
	else:
		txt(nav,"★   SANDBOX" if data.lab else "MY COLLECTION",290,0,208,76,17,MINT,false)
		if page!="home": btn(nav,"‹   Home",691,14,156,48,go.bind("home"),PAPER)
		btn(nav,"My cards",862,14,165,48,go.bind("binder"),MINT if page=="binder" else BLUE)
		btn(nav,"Cheats",1042,14,173,48,quick_cheats,BLUE)
		btn(nav,"More   •••",1230,14,179,48,more,BLUE)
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

func leave_match():
	if view.game.winner!=null or scenario=="tutorial": go("home")
	else: confirm("Leave this match? Your cards are safe.",go.bind("home"))

func play_match():
	go("battle","tutorial" if felix and not data.get("tutorial_done",false) else "")

func finish_lesson():
	data.tutorial_done=true
	persist()
	go("battle")

func more():
	var p=popup(730,540)
	txt(p,"My arcade",43,26,561,62,36,GOLD,false)
	btn(p,"Deck & rival",45,117,302,66,match_setup,MINT,20)
	btn(p,"Build a deck",369,117,315,66,go.bind("decks"),PAPER,20)
	btn(p,"Pack history",45,202,302,66,go.bind("history"),PAPER,20)
	btn(p,"Best pulls",369,202,315,66,go.bind("history","best"),PAPER,20)
	btn(p,"Options & saves",45,287,302,66,options,PAPER,20)
	btn(p,"Leave feedback",369,287,315,66,feedback,PAPER,20)
	btn(p,"Exit sandbox" if data.lab else "Enter sandbox",45,387,639,58,swap_profile,BLUE,20)
	txt(p,"Sandbox and personal cards are saved separately.",39,453,652,54,18,MINT)

func quick_cheats():
	var p=popup(784,505)
	txt(p,"Pack cheats",44,29,612,66,38,GOLD,false)
	txt(p,"Try one special pack. Your usual odds stay the same.",47,101,684,48,21,PAPER,false)
	btn(p,"5 HOLOGRAPHICS",47,174,335,81,bonus_pack.bind(false),MINT,23)
	btn(p,"JACKPOT PACK",401,174,335,81,bonus_pack.bind(true),GOLD,23)
	txt(p,"Five surprise Buddies",47,259,335,49,18,PAPER)
	txt(p,"Four Rainbows + one Secret",401,259,335,49,18,PAPER)
	btn(p,"All cheats & pack settings   ›",47,334,689,68,go.bind("lab"),BLUE,22)
	txt(p,"Sandbox only    •    Choose a Buddy, change odds or unlock all 100.",35,418,713,52,17,MINT)

func bonus_pack(jackpot: bool):
	one_shot={"controlled":true,"rarity":"All","roster":[],"special":"Exceptional" if jackpot else "Mixed",
		"layout":"auto","finish":"auto" if jackpot else "holographic","family":"auto"}
	test_pack()
	one_shot.clear()

func match_setup():
	var panel=popup(680,441)
	txt(panel,"Match setup",42,20,525,65,35,GOLD,false)
	txt(panel,"Your deck",45,110,174,52,21,PAPER,false)
	choose(panel,decks().map(func(d):return d.name),int(data.selected),224,110,408,52,func(i):data.selected=i;persist())
	var rivals=["casual","aggressive","defensive","trickster"]
	txt(panel,"Rival",45,190,174,52,21,PAPER,false)
	choose(panel,["Moss / Casual","Poppy / Aggressive","Pip / Defensive","Felix / Trickster"],rivals.find(data.rival),224,190,408,52,func(i):data.rival=rivals[i];persist())
	btn(panel,"Build a deck",45,295,212,80,go.bind("decks"),BLUE,20)
	btn(panel,"PLAY BUMPER SHOT",272,295,361,80,play_match,GOLD,24)

func home():
	txt(view,"BUDDY CARDS",58,117,549,78,50,Color.WHITE)
	for i in [0,2,1]:
		var id=["froggy","cheese","chao"][i]
		var print_copy=resolve("loan-"+id)
		print_copy.finish=["holographic","rainbow","secret"][i]
		print_copy.family=["coast","circuit","lunar"][i]
		var face=card(view,print_copy,74+i*131,275+abs(i-1)*42,255)
		face.rotation_degrees=(i-1)*17
	var ids={}
	for c in data.cards: ids[c.id]=true
	txt(view,"%d / 100 Buddies"%ids.size(),65,752,515,53,27,Color.WHITE)
	box(view,151,818,343,9,BLUE,4)
	if ids.size()>0: box(view,151,818,3.43*ids.size(),9,MINT,4)
	var first=felix and not data.get("tutorial_done",false)
	txt(view,"BUMPER SHOT",765,159,426,74,44,Color.WHITE,false)
	txt(view,"Tutorial Act" if first else "12 Rings",1190,177,167,40,20,MINT)
	txt(view,"Learn the game one click at a time." if first else "Pick a Buddy and shoot through the gaps to take Rings.",767,241,592,58,21,QUIET,false)
	btn(view,"Play Bumper Shot",765,329,595,78,play_match,GOLD,29)
	btn(view,"How to play",765,425,289,54,how,BLUE,19)
	btn(view,"Deck & rival",1070,425,290,54,match_setup,BLUE,19)
	box(view,765,534,595,2,Color("29456b"),0)
	txt(view,"BOOSTER PACKS",765,576,514,65,35,Color.WHITE,false)
	var resume=not data.resume.is_empty()
	var note="Pick up where you left off." if resume else "Five surprise cards per pack. Open as many as you like." if data.lab else "Open your welcome pack and earned rewards."
	txt(view,note,767,646,591,55,21,QUIET,false)
	btn(view,"Resume pack" if resume else "Open a pack" if data.lab else "My packs",765,731,595,77,resume_opening if resume else test_pack if data.lab else go.bind("packs"),MINT,28)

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

func keywords(back=Callable()):
	preload("res://keywords.gd").show(self,back)

func how():
	var panel=popup(881,615)
	txt(panel,"BUMPER SHOT",49,28,720,61,40,GOLD,false)
	txt(panel,"Take all your rival’s Rings, or lead after 12 rounds.",50,96,760,51,23,PAPER,false)
	var tips=[
		["orbot","Play a Buddy","The blue crystal shows the cost. Pick a lit card, then a + in your row."],
		["froggy","Take a shot","Pick a READY Buddy. Aim at crossed swords to take Rings. A defender in the way takes the hit."],
		["cheese","Bounce for more","Aim above a neighbor to bounce off them. A Bumper shot adds 1 damage."]]
	for i in tips.size():
		var line=box(panel,48,163+i*103,782,91,BLUE,18)
		portrait(line,tips[i][0],10,5,80)
		txt(line,tips[i][1],103,0,211,91,22,MINT,false)
		txt(line,tips[i][2],323,0,442,91,18,PAPER,false)
	btn(panel,"Full rules",48,496,182,75,full_rules,BLUE,21)
	btn(panel,"Keywords",246,496,183,75,keywords.bind(how),BLUE,21)
	if page=="battle": btn(panel,"Back to match",445,496,385,75,close_popup,MINT,24)
	else: btn(panel,"Replay tutorial" if data.get("tutorial_done",false) else "Play tutorial",445,496,385,75,go.bind("battle","tutorial"),GOLD,25)

func full_rules():
	var panel=popup(875,690)
	txt(panel,"BUMPER SHOT",42,22,754,68,42,GOLD,false)
	for i in help.size():
		txt(panel,str(i+1)+".   "+help[i],48,112+i*80,776,74,21,PAPER,false)
	btn(panel,"Back",190,605,495,59,how,MINT,22)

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
	for i in 3:
		stat(panel,["energy","attack","health"][i],[d.cost,d.atk,d.hp][i],580+i*184,243,57)
		txt(panel,["Energy","Attack","Health"][i],614+i*184,220,116,46,22,PAPER,false)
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
	btn(panel,"Flip",50,692,202,45,func():face.flip_side();sound("score"),MINT)
	btn(panel,"Keywords",267,692,243,45,keywords.bind(inspect.bind(uid)),BLUE)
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
	txt(p,"Try a pack and the tutorial. When did you know where to aim? Which card made you want another pack?",48,95,740,84,21,PAPER,false)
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
	if event.keycode==KEY_ESCAPE and page=="battle": leave_match()
	elif event.keycode==KEY_ESCAPE and page!="home": go("home")
	elif event.keycode==KEY_F1: how()
	elif event.keycode==KEY_F8 and OS.has_feature("editor"):
		if not watch_skyline(): toast("Skyline Cruiser needs the full project checkout.")
	elif view.has_method("shortcut"): view.shortcut(event.keycode)
