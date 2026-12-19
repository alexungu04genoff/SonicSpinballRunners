extends "res://scripts/decor/decor_skin.gd"
const Setting := preload("res://scripts/decor/landmark_setting.gd")
## Castle props in authored slot units. The outer court reuses the same meshes.
const Builder := preload("res://scripts/decor/tapestry_mesh.gd")
const SLOTS := {
	"small":["votive_cluster","winged_headstone","witchfire_bowl"],
	"medium":["thorn_lantern","pumpkin_lantern","chained_sarcophagus","spider_seal"],
	"large":["crypt_chapel","drawbridge_winch","graveyard_yew"],
	"landmark":["watchfire_belfry","pumpkin_mouth_gate","lantern_keep"]}
var finishes := {}
var meshes := {}

func _init(textures: Dictionary) -> void:
	skin_id = "cryptic_castle"
	for tier: String in SLOTS:
		pools[tier] = {"surface":SLOTS[tier],"edge":SLOTS[tier],"either":SLOTS[tier]}
	factory = model
	for id: String in textures:
		if id.ends_with("emission"): continue
		var mat := StandardMaterial3D.new()
		mat.resource_name = "Cryptic Castle " + id
		mat.albedo_texture = textures[id]
		mat.roughness = 0.88
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		finishes[id] = mat
	var slots: StandardMaterial3D = finishes["6B"]
	slots.emission_enabled = true
	slots.emission = Color("ff681f")
	slots.emission_texture = textures["6B-emission"]
	slots.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	slots.emission_energy_multiplier = 3.8
	var wisp: StandardMaterial3D = finishes["12A"]
	wisp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	wisp.alpha_scissor_threshold = 0.36
	wisp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wisp.emission_enabled = true
	wisp.emission = Color("b4ccff")
	wisp.emission_texture = textures["12A"]
	wisp.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	wisp.emission_energy_multiplier = 1.15
	for entry: Array in [["stone","666758"],["trim","9b947c"],["iron","494450"],["iron_edge","8c7d72"],
			["ivory","d1c9a9"],["umber","664a3b"],["wood","967150"],["rind_edge","9b5327"],
			["throat","4d3430"],["socket","261b26"],["roof","51485c"],["wax","e2d5a5"],["brass","ae8355"],
			["amber","ff9e43"],["lilac","c288f0"],["blue","abcaff"],["cliff","52464d"],
			["basalt","403942"],["scarp","695352"],["moat","382e3b"],["cinder","915348"]]:
		var mat := StandardMaterial3D.new()
		mat.resource_name = "Cryptic Castle " + str(entry[0])
		mat.albedo_color = Color(entry[1])
		mat.roughness = 0.85
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		if entry[0] in ["iron","iron_edge","brass"]: mat.metallic = 0.33
		if entry[0] in ["amber","lilac","blue"]:
			mat.emission_enabled = true
			mat.emission = Color(entry[1])
			mat.emission_energy_multiplier = 1.4
		finishes[entry[0]] = mat
	var palette := preload("res://scripts/themes/theme_atmosphere.gd")
	for id: String in ["stone","trim","cliff","basalt","scarp","3A","9B"]:
		palette.color(finishes[id], "castle_stone", "tint")
	for id: String in ["amber","lilac","blue"]:
		palette.color(finishes[id], "castle_lantern" if id == "amber" else "witchfire")
	palette.tag(slots, "emission", "castle_lantern")
	palette.tag(wisp, "emission", "witchfire")
	for id: String in ["10B","rind_edge"]:
		finishes[id].set_meta("atmosphere_hue", "background")
		finishes[id].set_meta("atmosphere_decor_group", "background")

func slot_model(tier: String, id: String) -> Node3D:
	var node := model(id)
	if tier == "landmark":
		if id == "lantern_keep": return Setting.mount(node, 1.06, finishes.stone, true, Vector3(.127,0,.025))
		var tower := id == "watchfire_belfry"
		var court := Setting.mount(node, .88 if tower else .70, finishes.stone, false, Vector3(0,0,-.044))
		for side: int in [-1,1]:
			var wing := model("winged_headstone" if tower else "thorn_lantern")
			Setting.place(court, wing, 1.06, Vector3(side*1.09,.096,0))
		return court
	if not node or tier != "medium": return node
	# Play Act sets the slot transform on the root. Keep the model's own
	# proportions on a child, just as in the other scaled decor skins.
	var anchor := Node3D.new()
	anchor.name = node.name
	node.scale *= 1.08
	anchor.add_child(node)
	return anchor

func model(id: String) -> MeshInstance3D:
	if not meshes.has(id):
		var b := Builder.new(finishes)
		match id:
			"votive_cluster": _candles(b)
			"winged_headstone": _marker(b)
			"witchfire_bowl": _bowl(b)
			"thorn_lantern": _lamp(b)
			"pumpkin_lantern": _little_pumpkin(b)
			"chained_sarcophagus": _coffin(b)
			"spider_seal": _seal(b)
			"crypt_chapel": _chapel(b)
			"drawbridge_winch": _winch(b)
			"graveyard_yew": _yew(b)
			"watchfire_belfry": _belfry(b)
			"pumpkin_mouth_gate": _gate(b)
			"lantern_keep": _keep(b)
			_: return null
		var mesh := b.finish(id)
		mesh.resource_name = "Cryptic Castle "+id
		meshes[id] = mesh
	var result := MeshInstance3D.new()
	result.mesh = meshes[id]
	result.name = id.to_pascal_case()
	return result

func disc(b: Builder, finish: String, at: Vector3, low: float, high: float, a: float, z: float, sides := 8) -> void:
	b.rod(finish, at+Vector3.UP*low, at+Vector3.UP*high, a,z,sides)

## Face sheets use the complete UV panel. BoxMesh's atlas cuts window or tablet artwork.
func face(b: Builder, finish: String, at: Vector3, width: float, height: float) -> void:
	var left := at-Vector3.RIGHT*width*.5
	b.sheet(finish,left+Vector3.UP*height,left+Vector3(width,height,0),left+Vector3.RIGHT*width,left)

func _candles(b: Builder) -> void:
	disc(b,"iron",Vector3.ZERO,0,.043,.15,.17)
	for candle: Vector3 in [Vector3(-.065,.19,.015),Vector3(.028,.29,-.042),Vector3(.085,.14,.037)]:
		var foot := Vector3(candle.x,0,candle.z)
		disc(b,"wax",foot,.043,candle.y,.036,.034,5)
		if candle.y > .25:
			var wax := foot+Vector3(.013,candle.y,.028)
			b.rod("wax",wax,wax+Vector3(.006,-candle.y*.30,.005),.014,.009,4)
		b.rod("amber",foot+Vector3.UP*candle.y,foot+Vector3(.011,candle.y+.055,0),.020,.001,4)

func _marker(b: Builder) -> void:
	b.box("trim",Vector3.UP*.028,Vector3(.37,.056,.19))
	b.box("stone",Vector3.UP*.17,Vector3(.29,.26,.115))
	b.rod("stone",Vector3(0,.27,-.057),Vector3(0,.27,.057),.145,.145,10)
	face(b,"11A",Vector3(0,.061,.059),.265,.28)
	# Raised wing tips and a spine carry the carved motif onto the back.
	b.box("trim",Vector3(0,.20,-.062),Vector3(.041,.312,.031))
	for side: int in [-1,1]:
		var shoulder := Vector3(side*.119,.199,0)
		b.rod("trim",shoulder,Vector3(side*.215,.326,-.039),.053,.009,5)
		b.rod("stone",shoulder,Vector3(side*.192,.244,-.022),.041,.012,5)

func _bowl(b: Builder) -> void:
	for i in 3:
		var pos := Vector3(cos(i*TAU/3),0,sin(i*TAU/3))
		b.rod("iron_edge",pos*.13,pos*.09+Vector3.UP*.083,.028,.020,5)
	disc(b,"iron",Vector3.ZERO,.057,.142,.096,.156)
	disc(b,"brass",Vector3.ZERO,.139,.161,.161,.158)
	for s: int in [-1,1]:
		b.rod("iron_edge",Vector3(s*.138,.135,0),Vector3(s*.165,.208,0),.026,.018,5)
		b.rod("ivory",Vector3(s*.165,.208,0),Vector3(s*.123,.247,0),.018,.002,5)
	# Orthogonal cards keep the tongue visible from the Act camera and both sides.
	fire(b,Vector3.UP*.158,.17,.205)

func fire(b: Builder, at: Vector3, width: float, height: float) -> void:
	face(b,"12A",at,width,height)
	var left := at-Vector3.BACK*width*.5
	b.sheet("12A",left+Vector3.UP*height,left+Vector3(0,height,width),left+Vector3.BACK*width,left)

func _lamp(b: Builder) -> void:
	disc(b,"stone",Vector3.ZERO,0,.072,.155,.14)
	var knee := Vector3(-.115,.40,0)
	var crook := Vector3(.012,.69,0)
	var tip := Vector3(.23,.64,0)
	b.rod("iron",Vector3.UP*.06,knee,.060,.038,6)
	b.rod("iron",knee,crook,.041,.028,6)
	b.rod("iron_edge",crook,tip,.030,.015,6)
	b.rod("ivory",crook,crook+Vector3(.086,.082,0),.031,.003,5)
	b.rod("brass",knee.lerp(crook,.66),knee.lerp(crook,.82),.048,.043,6)
	b.rod("ivory",knee,knee+Vector3(-.11,.12,.02),.033,.001,5)
	b.rod("iron",tip,tip+Vector3.DOWN*.072,.012,.012)
	_cage(b,Vector3(tip.x,.36,0))

func _cage(b: Builder, foot: Vector3) -> void:
	disc(b,"brass",foot,0,.040,.050,.095,6)
	disc(b,"amber",foot,.040,.159,.069,.076,6)
	disc(b,"iron",foot,.15,.204,.106,.032,6)
	for x: float in [-.065,.065]:
		b.rod("iron",foot+Vector3(x,.033,.031),foot+Vector3(x,.16,.031),.009,.009,5)

func _coffin(b: Builder) -> void:
	var outline := PackedVector2Array([Vector2(-.16,-.37),Vector2(.16,-.37),Vector2(.235,-.20),
		Vector2(.17,.35),Vector2(-.17,.35),Vector2(-.235,-.20)])
	for i in outline.size():
		var u := outline[i]
		var v := outline[(i+1)%outline.size()]
		var a := Vector3(u.x,.19,u.y)
		var z := Vector3(v.x,.19,v.y)
		b.sheet("3A",a,z,z-Vector3.UP*.18,a-Vector3.UP*.18)
		var lip_a := Vector3(a.x*1.07,.235,a.z*1.04)
		var lip_z := Vector3(z.x*1.07,.235,z.z*1.04)
		b.sheet("trim",lip_a,lip_z,z,a)
		b.triangle("stone",Vector3.UP*.29,lip_z,lip_a,Vector2(.5,.5),v+.5*Vector2.ONE,u+.5*Vector2.ONE)
	for zz: float in [-.18,.18]:
		for side: int in [-1,1]:
			b.rod("iron",Vector3(side*.22,.20,zz),Vector3(0,.287,zz*.90),.021,.021,6)
	b.box("brass",Vector3(0,.286,0),Vector3(.073,.035,.092))

func _seal(b: Builder) -> void:
	b.box("stone",Vector3.UP*.046,Vector3(.57,.092,.29))
	for side: int in [-1,1]:
		b.rod("iron",Vector3(side*.17,.08,0),Vector3(side*.28,.40,0),.047,.024,6)
	b.rod("trim",Vector3(0,.40,-.057),Vector3(0,.40,.041),.252,.252,12)
	b.rod("roof",Vector3(0,.40,.043),Vector3(0,.40,.059),.208,.208,12)
	var center := Vector3(0,.40,.072)
	b.rod("lilac",center-Vector3.UP*.067,center+Vector3.UP*.043,.055,.033)
	for side: int in [-1,1]:
		for j in 4:
			var knee := center+Vector3(side*(.076+j*.010),.10-j*.055,0)
			b.rod("lilac",center+Vector3(0,.04-j*.024,0),knee,.009,.009,5)
			b.rod("lilac",knee,knee+Vector3(side*.040,.045-j*.022,0),.009,.003,5)

func _chapel(b: Builder) -> void:
	b.box("trim",Vector3.UP*.06,Vector3(.92,.12,.74))
	b.box("3A",Vector3.UP*.40,Vector3(.79,.62,.62))
	face(b,"9B",Vector3(0,.11,.314),.57,.57)
	for side: int in [-1,1]:
		b.box("trim",Vector3(side*.38,.41,.29),Vector3(.085,.65,.13))
		var eave := Vector3(side*.50,.69,.40)
		var ridge := Vector3(0,1.05,.40)
		b.sheet("roof",ridge,eave,eave+Vector3.FORWARD*.80,ridge+Vector3.FORWARD*.80)
		b.triangle("3A",Vector3(0,.69,.33),eave-Vector3.BACK*.07,ridge-Vector3.BACK*.07,Vector2(0,1),Vector2(1,1),Vector2(.5,0))
		b.rod("iron_edge",ridge,eave,.025,.022,6)
		for i in range(1,4):
			var tile := ridge.lerp(eave,i*.24)
			b.rod("roof",tile,tile+Vector3.FORWARD*.80,.022,.021,6)
		for zz: float in [-.24,.23]:
			var pier := Vector3(side*.46,0,zz)
			b.box("stone",pier+Vector3.UP*.19,Vector3(.12,.38,.13))
			b.rod("trim",pier+Vector3.UP*.36,Vector3(side*.39,.56,zz),.083,.055,4)
	b.rod("iron_edge",Vector3(0,1.04,-.41),Vector3(0,1.04,.42),.037,.037,6)
	b.rod("brass",Vector3(0,.78,.335),Vector3(0,.78,.35),.059,.059,10)
	disc(b,"iron",Vector3(0,0,.25),1.04,1.19,.03,.003,5)

func _winch(b: Builder) -> void:
	b.box("stone",Vector3.UP*.065,Vector3(1.09,.13,.69))
	for x: float in [-.38,.38]:
		for z: float in [-.24,.24]:
			b.rod("wood",Vector3(x,.12,z),Vector3(x,.63,0),.060,.047,5)
	b.rod("umber",Vector3(-.54,.56,0),Vector3(.54,.56,0),.13,.13,10)
	for i in 7:
		var x := -.27+i*.081
		b.rod("iron_edge",Vector3(x,.56,0),Vector3(x+.044,.56,0),.15,.15,10)
	for j in 8:
		var a := Vector2.from_angle(j*TAU/8)
		var e := Vector2.from_angle((j+1)*TAU/8)
		var hub := Vector3(.55,.56,0)
		var head := hub+Vector3(0,a.x,a.y)*.32
		b.rod("wood",hub,head,.021,.027,6)
		b.rod("iron",head,hub+Vector3(0,e.x,e.y)*.32,.025,.025,6)

func _yew(b: Builder) -> void:
	var p := Vector3(-.06,.48,.015)
	var q := Vector3(.11,.81,-.028)
	b.rod("umber",Vector3.ZERO,p,.15,.095,7)
	b.rod("wood",p,q,.094,.056,6)
	for i in 5:
		var angle := i*TAU/5.0+.42
		var axis := Vector3(cos(angle),0,sin(angle))
		b.rod("umber",axis*.28,Vector3.UP*.14,.021,.115,5)
		var joint := (p if i%2==0 else q)
		var elbow := joint+axis*(.27+.04*(i%2))+Vector3.UP*.17
		var tip := elbow+axis*.11+Vector3.UP*(.25+.038*i)+Vector3(-.089,0,.03)
		b.rod("wood",joint,elbow,.067,.039,6)
		b.rod("umber",elbow,tip,.039,.004,5)
		b.rod("wood",elbow.lerp(tip,.42),elbow+axis.rotated(Vector3.UP,1.0)*.20+Vector3.UP*.20,.025,.002,5)

func turret(b: Builder, at: Vector3, radius: float, height: float, crown: bool) -> void:
	disc(b,"trim",at,0,height*.08,radius*1.10,radius*1.08,10)
	disc(b,"3A",at,height*.07,height*.81,radius,radius*.92,10)
	disc(b,"trim",at,height*.76,height*.83,radius*.96,radius*1.09,10)
	disc(b,"stone",at,height*.83,height*.90,radius*1.09,radius*1.09,10)
	for i in 8:
		var dir := Vector3(sin(i*TAU/8),0,cos(i*TAU/8))
		var joint := at+dir*radius*.96+Vector3.UP*height*.93
		b.box("stone",joint,Vector3(radius*.32,height*.12,radius*.33),Basis(Vector3.UP,i*TAU/8))
		if i%2==0:
			var lower := at+dir*radius*.966+Vector3.UP*height*.52
			b.box("amber",lower,Vector3(radius*.143,height*.107,.012),Basis(Vector3.UP,i*TAU/8))
			if crown:
				b.rod("ivory",joint,joint+dir*radius*.28+Vector3.UP*height*.18,radius*.105,.001,5)

func _belfry(b: Builder) -> void:
	turret(b,Vector3.ZERO,.44,1.43,true)
	# On the launch side, a pointed reveal sits below the high watchfire.
	var turn := Basis(Vector3.UP,-PI*.5)
	b.box("iron",Vector3(-.427,.682,0),Vector3(.15,.43,.045),turn)
	b.box("iron",Vector3(-.426,.889,0),Vector3(.107,.107,.041),turn*Basis(Vector3.BACK,PI*.25))
	b.box("lilac",Vector3(-.452,.697,0),Vector3(.052,.32,.012),turn)
	b.box("lilac",Vector3(-.452,.857,0),Vector3(.037,.037,.012),turn*Basis(Vector3.BACK,PI*.25))
	var knee := Vector3(-.443,.894,.283)
	var tip := Vector3(-.48,.834,.53)
	b.rod("iron",Vector3(-.32,.56,.201),knee,.055,.038,6)
	b.rod("iron_edge",knee,tip,.04,.021,6)
	b.rod("ivory",knee,knee+Vector3(-.044,.11,.064),.033,.002,5)
	b.rod("iron",tip,tip+Vector3.DOWN*.118,.015,.015,5)
	_cage(b,tip+Vector3.DOWN*.32)
	for i in 4:
		var axis := Vector3(cos(i*TAU/4),0,sin(i*TAU/4))
		var elbow := axis*.38+Vector3.UP*1.73
		b.rod("iron",axis*.21+Vector3.UP*1.24,elbow,.076,.051,6)
		b.rod("iron_edge",elbow,axis*.45+Vector3.UP*2.08,.055,.004,6)
	disc(b,"brass",Vector3.ZERO,1.49,1.59,.13,.30,8)
	fire(b,Vector3.UP*1.58,.44,.60)

func _keep(b: Builder) -> void:
	turret(b,Vector3.ZERO,.52,1.10,false)
	disc(b,"9B",Vector3.ZERO,.98,1.66,.35,.33,8)
	for i in 6:
		var angle := i*TAU/6
		var v := Vector3(sin(angle),0,cos(angle))
		var glow := Vector3.UP*1.31+v*.324
		b.box("lilac",glow,Vector3(.062,.21,.014),Basis(Vector3.UP,angle))
	disc(b,"roof",Vector3.ZERO,1.60,1.78,.44,.28,8)
	disc(b,"roof",Vector3.ZERO,1.78,2.13,.28,.014,8)
	disc(b,"brass",Vector3.ZERO,2.10,2.23,.035,.002,6)
	for i in 3:
		var a := PI/5+i*TAU/3
		var at := Vector3(sin(a)*.59,0,cos(a)*.44)
		turret(b,at,.21,.85+i*.095,true)

# The mouth, eyes and nose are gaps in the shell. Vertical strips end exactly at
# each corner of each cut, with a reveal joining the front and back faces.
const GOURD_X := [0.0,.10,.20,.27,.34,.44,.53,.62,.69,.76,.87,.96,1.0]
const GOURD_TOP := [.93,.98,.99,.97,.98,.97,.95,.93,.89,.86,.78,.67,.53]
const GOURD_JAW := [.37,.37,.38,.27,.39,.39,.40,.42,.49,.13,.20,.33,.53]

func _skin_point(x: float, y: float, depth: float, at: Vector3, size: Vector3) -> Vector3:
	var flank := sqrt(maxf(0,1.-x*x))
	var rib := 0.93+0.07*cos(x*PI*7.)
	var roundness := 0.57+0.43*sin(clampf(y,0,1)*PI)
	return at+Vector3(x*size.x,y*size.y,depth*(.25+.75*flank)*rib*roundness*size.z)

func _skin_strip(b: Builder, at: Vector3, size: Vector3, x: float, z: float, lo: Vector2, hi: Vector2) -> void:
	for side: float in [-1.,1.]:
		var positions := [Vector2(x,hi.x),Vector2(z,hi.y),Vector2(z,lo.y),Vector2(x,lo.x)]
		var verts := PackedVector3Array()
		var uv := PackedVector2Array()
		for p: Vector2 in positions:
			verts.append(_skin_point(p.x,p.y,side,at,size))
			uv.append(Vector2(p.x*.5+.5,1.0-p.y))
		if side>0:
			b.triangle("10B",verts[0],verts[1],verts[2],uv[0],uv[1],uv[2])
			b.triangle("10B",verts[0],verts[2],verts[3],uv[0],uv[2],uv[3])
		else:
			b.triangle("10B",verts[0],verts[2],verts[1],uv[0],uv[2],uv[1])
			b.triangle("10B",verts[0],verts[3],verts[2],uv[0],uv[3],uv[2])

func _reveal(b: Builder, at: Vector3, size: Vector3, x: float, z: float, edge: Vector2, finish: String) -> void:
	b.sheet(finish,_skin_point(x,edge.x,1,at,size),_skin_point(z,edge.y,1,at,size),
		_skin_point(z,edge.y,-1,at,size),_skin_point(x,edge.x,-1,at,size))

func _gourd(b: Builder, at: Vector3, size: Vector3) -> void:
	for sign_x: int in [-1,1]:
		for i in GOURD_X.size()-1:
			var u: float = GOURD_X[i]
			var v: float = GOURD_X[i+1]
			var x := sign_x*u
			var z := sign_x*v
			var jaw := Vector2(GOURD_JAW[i],GOURD_JAW[i+1])
			var top := Vector2(GOURD_TOP[i],GOURD_TOP[i+1])
			var low := jaw
			var high := top
			if v<=.10: # triangular nose
				low = Vector2(.435,.435)
				high = Vector2(.55,.435)
			elif u>=.20 and v<=.69: # triangular eye with swept outer corner
				low = Vector2(.557+.12*(u-.20),.557+.12*(v-.20))
				high = low+Vector2(_eye_rise(u),_eye_rise(v))
			if low!=jaw:
				_skin_strip(b,at,size,x,z,jaw,low)
				_skin_strip(b,at,size,x,z,high,top)
				_reveal(b,at,size,x,z,low,"throat")
				_reveal(b,at,size,x,z,high,"rind_edge")
				b.sheet("socket",_skin_point(x,high.x,.46,at,size),_skin_point(z,high.y,.46,at,size),
					_skin_point(z,low.y,.46,at,size),_skin_point(x,low.x,.46,at,size))
			else: _skin_strip(b,at,size,x,z,jaw,top)
			_reveal(b,at,size,x,z,jaw,"throat")
			_reveal(b,at,size,x,z,top,"rind_edge")
	var stem := at+Vector3.UP*(.955*size.y)
	b.rod("umber",stem,stem+Vector3(.05*size.x,.12*size.y,0),.083*size.x,.051*size.x,7)
	b.rod("wood",stem+Vector3(.05*size.x,.12*size.y,0),stem+Vector3(.18*size.x,.18*size.y,-.07*size.z),.052*size.x,.017*size.x,6)

func _eye_rise(x: float) -> float:
	return .225*maxf(0,minf((x-.20)/.24,(.69-x)/.25))

func _little_pumpkin(b: Builder) -> void:
	disc(b,"iron",Vector3.ZERO,0,.075,.22,.19,8)
	_gourd(b,Vector3.UP*.011,Vector3(.29,.49,.15))
	disc(b,"amber",Vector3.ZERO,.09,.38,.105,.07,8)

func _gate(b: Builder) -> void:
	for side: int in [-1,1]:
		var foot := Vector3(side*.80,0,0)
		b.box("stone",foot+Vector3.UP*.09,Vector3(.44,.18,.78))
		b.box("3A",foot+Vector3.UP*.25,Vector3(.30,.34,.60))
	_gourd(b,Vector3.UP*.04,Vector3(1.09,1.67,.42))
	b.box("stone",Vector3(0,.10,.06),Vector3(1.50,.13,1.03))
	b.sheet("7B",Vector3(-.67,.17,-.43),Vector3(.67,.17,-.43),
		Vector3(.67,.17,.58),Vector3(-.67,.17,.58))
	# The lower cheeks taper down to the road. The center stays open through the back.
	for side: int in [-1,1]:
		var jaw_x := [.40,.54,.67,.78,.88,.96]
		var bases := [.08,.045,.045,.09,.19,.33]
		var tops := [.08,.13,.20,.31,.36,.33]
		for i in jaw_x.size()-1:
			var x: float = side*jaw_x[i]
			var z: float = side*jaw_x[i+1]
			var low := Vector2(bases[i],bases[i+1])
			var high := Vector2(tops[i],tops[i+1])
			_skin_strip(b,Vector3.UP*.04,Vector3(1.09,1.67,.42),x,z,low,high)
			_reveal(b,Vector3.UP*.04,Vector3(1.09,1.67,.42),x,z,high,"rind_edge")
		b.rod("iron_edge",Vector3(side*.91,.22,.29),Vector3(side*.89,.35,.32),.040,.038,7)
		var knee := Vector3(side*.79,.39,.45)
		var bend := Vector3(side*.73,.62,.49)
		var tip := Vector3(side*.55,.66,.48)
		b.rod("iron",Vector3(side*.84,.17,.42),knee,.032,.026,6)
		b.rod("iron",knee,bend,.026,.018,6)
		b.rod("brass",bend,tip,.019,.012,6)
		b.rod("amber",tip-Vector3.UP*.042,tip,.021,.033,6)
