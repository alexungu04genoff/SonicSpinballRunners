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
var catalog: Dictionary
var starters: Array
var help: Array
var data: Dictionary
var page = ""
var scenario = ""
var view
var nav: Control
var overlay: Control
var notice: Label
var textures = {}
var sounds = {}
var heavy: Font = ThemeDB.fallback_font
var regular: Font = ThemeDB.fallback_font
var active_pack = ""
var profile_path = ""
var last_snapshot = ""
var last_zone := ""
var skyline: GDScript
var guide

func load_table() -> Dictionary:
	# Only the live menu's style definitions and system fonts are shared.
	var theme_path="res://menu_theme.tres"
	if not FileAccess.file_exists(theme_path):
		theme_path=ProjectSettings.globalize_path("res://").path_join("../../../assets/ui/runners/runners_theme.tres").simplify_path()
	theme=load(theme_path)
	heavy=theme.get_font("font","RaceHeading")
	regular=theme.default_font
	var table = JSON.parse_string(FileAccess.get_file_as_string("res://catalog.json"))
	catalog = table.cards
	help = table.help
	return table

func go(next,practice=""):
	close_popup()
	if is_instance_valid(view):
		remove_child(view)
		view.queue_free()
	if is_instance_valid(nav): nav.queue_free()
	page=next
	queue_redraw()
	scenario=practice
	nav=box(self,0,0,1440,77,INK,0)
	nav.z_index=10
	picture(nav,"ui_ring",24,18,40,40)
	txt(nav,"POCKET ARCADE",72,0,215,76,21,GOLD,false)
	if page=="battle":
		if scenario=="tutorial" and guide:
			if data.get("tutorial_done",false): btn(nav,"End lesson",1068,14,164,48,go.bind("home"),BLUE)
		elif scenario=="tutorial":
			txt(nav,"TUTORIAL ACT     ★     Take Emerl’s last 7 Rings",288,0,753,77,22,MINT)
			btn(nav,"Skip tutorial",1068,14,164,48,finish_lesson,BLUE)
		else:
			txt(nav,"BUMPER SHOT",570,0,300,77,25,PAPER)
			btn(nav,"Keywords",878,14,177,48,keywords,BLUE)
			btn(nav,"How to play",1068,14,164,48,how,BLUE)
		btn(nav,"Save & exit" if guide and scenario=="tutorial" else "Leave match",1244,14,165,48,leave_match,BLUE)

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
		var path = root.path_join("runners/guests/emerl.png" if key=="emerl" else "buddies/"+("pilot/" if catalog[key].pool=="pilot" else "rumble_party/")+key+".png")
		if FileAccess.file_exists(path): image.load(path)
	if image.is_empty():
		textures[key] = null
		return null
	if catalog.has(key):
		var r = catalog[key].crop
		image = image.get_region(Rect2i(int(r[0]),int(r[1]),int(r[2]),int(r[3])))
	elif key=="emerl":
		image = image.get_region(image.get_used_rect())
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
		var id=uid.trim_prefix("loan-")
		if not catalog.has(id): return {}
		return {"id":id,"uid":uid,"finish":"standard","layout":"regular","family":catalog[id].design.family}
	for c in data.cards:
		if c.uid==uid: return c
	return {}

func decks():
	var list = starters.duplicate(true)
	for d in list: d.refs = d.ids.map(func(id):return "loan-"+id)
	return list+data.decks

func deck_ids():
	return decks()[int(data.selected)].refs.map(func(uid):return resolve(uid).id)

func loading(_scene):
	pass

func board_pack():
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path("res://").path_join("../../../test-results/pocket-arcade/Skyline.pck").simplify_path()
	return OS.get_executable_path().get_base_dir().path_join("Skyline.pck")

func match_skyline() -> GDScript:
	if skyline: return skyline
	const ENTRY = "res://experiments/skyline_cruiser/match_view.gd"
	if not ResourceLoader.exists(ENTRY):
		var path=board_pack()
		if path!="" and FileAccess.file_exists(path): ProjectSettings.load_resource_pack(path,false)
	if ResourceLoader.exists(ENTRY): skyline=load(ENTRY) as GDScript
	return skyline

func toast(message):
	if is_instance_valid(notice): notice.queue_free()
	notice=txt(self,message,244,821,952,57,20,GOLD)
	notice.add_theme_stylebox_override("normal",style(INK,14,4))
	notice.z_index=99
	get_tree().create_timer(3.2).timeout.connect(notice.queue_free)

func leave_match():
	if view.game.winner!=null or scenario=="tutorial": go("home")
	else: confirm("Leave this match? Your cards are safe.",go.bind("home"))

func finish_lesson():
	data.tutorial_done=true
	persist()
	go("battle")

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
	var panel=popup(881,680)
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
	txt(panel,"Practice with Emerl, the robot who learns other fighters’ techniques in Sonic Battle.",50,478,760,62,20,MINT,false)
	btn(panel,"Full rules",48,560,182,75,full_rules,BLUE,21)
	btn(panel,"Keywords",246,560,183,75,keywords.bind(how),BLUE,21)
	if page=="battle": btn(panel,"Back to match",445,560,385,75,close_popup,MINT,24)
	else: btn(panel,"Replay tutorial" if data.get("tutorial_done",false) else "Play tutorial",445,560,385,75,go.bind("battle","tutorial"),GOLD,25)

func full_rules():
	var panel=popup(875,690)
	txt(panel,"BUMPER SHOT",42,22,754,68,42,GOLD,false)
	for i in help.size():
		txt(panel,str(i+1)+".   "+help[i],48,112+i*80,776,74,21,PAPER,false)
	btn(panel,"Back",190,605,495,59,how,MINT,22)

func finish_name(c):
	return ("Full Art · " if c.layout=="full_art" else "")+FINISHES[c.finish]

func confirm(message,action):
	var p=popup(700,278)
	txt(p,message,47,56,600,90,25,PAPER)
	btn(p,"Cancel",56,178,258,54,close_popup)
	btn(p,"Confirm",362,178,277,54,action,LAB)
