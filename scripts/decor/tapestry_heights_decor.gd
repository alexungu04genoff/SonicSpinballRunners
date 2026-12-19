extends "res://scripts/decor/decor_skin.gd"
const Setting := preload("res://scripts/decor/landmark_setting.gd")
## Weaving implements in authored slot units. Background workshops share their construction details.
const Builder := preload("res://scripts/decor/tapestry_mesh.gd")
const ART := "res://assets/textures/tapestry_heights/"
const SLOTS := {
	"small": ["dye_bobbin","boat_shuttle","yarn_basket"],
	"medium": ["spindle_creel","cloth_roll_rack","kite_bench","rope_cleat"],
	"large": ["treadle_loom","drum_winder","drying_rack"],
	"landmark": ["sail_mill","tapestry_gate","master_loom"],
}
var finishes := {}
var _meshes := {}

static func texture(id: String) -> Texture2D:
	return preload("res://scripts/themes/dreamcast_textures.gd").texture(ART + id + ".png")

func _init() -> void:
	skin_id = "tapestry_heights"
	for size: String in SLOTS:
		pools[size] = {"surface":SLOTS[size], "edge":SLOTS[size], "either":SLOTS[size]}
	factory = model
	for id: String in ["1A","1A-inlay","2A","3A","5A","9A","10B","11A","12B","13A","14A"]:
		var mat := StandardMaterial3D.new()
		mat.resource_name = "Tapestry Heights " + id
		mat.albedo_texture = texture(id)
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.roughness = 0.94
		finishes[id] = mat
	preload("res://scripts/themes/theme_atmosphere.gd").foliage(finishes["14A"])
	var pigments := {"cedar":"9a6641","cut":"ce985e","end":"75523e","rope":"d9ba84",
		"teal":"319795","violet":"795c9b","rose":"bd465f","gold":"e4ac52","linen":"fae6b5"}
	for id: String in pigments:
		var mat := StandardMaterial3D.new()
		mat.resource_name = "Tapestry Heights " + id
		mat.albedo_color = Color(pigments[id])
		mat.roughness = 0.89
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		finishes[id] = mat

	var palette := preload("res://scripts/themes/theme_atmosphere.gd")
	for id: String in ["cedar","cut","end","9A","10B"]:
		palette.color(finishes[id], "workshop_timber", "tint")
	palette.color(finishes.rope, "workshop_rope", "tint")
	for id: String in ["teal","violet","rose","gold","linen","5A","11A","12B"]:
		palette.color(finishes[id], "dyed_cloth", "tint")

func slot_model(tier: String, id: String) -> Node3D:
	if tier != "landmark": return model(id)
	if id == "master_loom": return Setting.mount(model(id), .65, finishes.cedar, true, Vector3(0,0,-.032))
	if id == "tapestry_gate": return Setting.mount(model(id), .95, finishes.cedar)
	var mill := Setting.mount(model(id), 1.0, finishes.cedar)
	Setting.place(mill, model("yarn_basket"), 1.1, Vector3(-1.16,.096,0))
	Setting.place(mill, model("cloth_roll_rack"), .73, Vector3(1.16,.096,0))
	return mill

func model(id: String) -> MeshInstance3D:
	if not _meshes.has(id):
		var b := Builder.new(finishes)
		match id:
			"dye_bobbin": spool(b,Vector3.ZERO,Vector3.UP*.34,.16,"11A")
			"boat_shuttle": _shuttle(b)
			"yarn_basket": _basket(b)
			"spindle_creel": _creel(b)
			"cloth_roll_rack": _rolls(b)
			"kite_bench": _kite_bench(b)
			"rope_cleat": _cleat(b)
			"treadle_loom": loom(b,Vector3.ZERO,1.08,1.13,false)
			"drum_winder": _winder(b)
			"drying_rack": _rack(b)
			"sail_mill": _mill(b)
			"tapestry_gate": _gate(b)
			"master_loom": loom(b,Vector3.ZERO,2.14,1.95,true)
		_meshes[id] = b.finish(id)
	var node := MeshInstance3D.new()
	node.name = id.to_pascal_case()
	node.mesh = _meshes[id]
	return node

func spool(b: Builder, a: Vector3, z: Vector3, radius: float, dye: String) -> void:
	# Small reels share a single cut end. Keep the two rims on exposed bobbins.
	if radius < .085:
		b.rod(dye,a,z,radius*.92,radius*.86,6)
		b.rod("cut",z,z+(z-a)*.06,radius*.50,radius*.50,6)
		return
	var lower := a.lerp(z,.11)
	var upper := a.lerp(z,.89)
	var sides := 10 if radius >= .15 else 8
	b.rod("cut",a,lower,radius,radius,sides)
	b.rod(dye,lower,upper,radius*.80,radius*.80,sides)
	b.rod("cut",upper,z,radius,radius,sides)
	b.rod("end",z,z+(z-a)*.018,radius*.22,radius*.22,5)

func _shuttle(b: Builder) -> void:
	for side: int in [-1,1]:
		var a := Vector3(-.27,.09,0)
		var z := Vector3(.27,.208,0)
		var cheek := Vector3(0,.095,side*.091)
		b.rod("cut",a,cheek,.018,.052,6)
		b.rod("cedar",cheek,z,.052,.016,6)
	spool(b,Vector3(-.10,.10,0),Vector3(.10,.10,0),.06,"teal")
	b.rod("teal",Vector3(-.038,.136,.02),Vector3(.045,.139,.092),.012,.012,5)
	b.rod("teal",Vector3(.045,.139,.092),Vector3(.136,.032,.149),.012,.009,5)
	b.box("end",Vector3(0,.034,0),Vector3(.34,.068,.12))

func _basket(b: Builder) -> void:
	b.rod("1A",Vector3.ZERO,Vector3.UP*.19,.14,.20,10)
	b.rod("cedar",Vector3.UP*.185,Vector3.UP*.203,.20,.205,10)
	for side: int in [-1,1]:
		b.rod("rope",Vector3(side*.16,.18,0),Vector3(side*.09,.36,0),.019,.018,5)
	b.rod("rope",Vector3(-.09,.36,0),Vector3(.09,.36,0),.018,.018,5)
	spool(b,Vector3(-.09,.19,-.052),Vector3(.016,.265,.022),.076,"11A")
	spool(b,Vector3(.036,.19,.075),Vector3(.105,.26,.004),.063,"teal")
	# A length of yarn hooks over the rim and pools beside the basket.
	var tail := [Vector3(.067,.239,.053),Vector3(.076,.216,.19),Vector3(.103,.024,.185),Vector3(.196,.014,.134),Vector3(.172,.014,.076)]
	for i in tail.size()-1:
		b.rod("teal",tail[i],tail[i+1],.015,.015,5)

func frame(b: Builder, at: Vector3, w: float, h: float, depth: float) -> void:
	for side: int in [-1,1]:
		var foot := at+Vector3(w*.5*side,0,0)
		b.box("cedar",foot+Vector3.UP*h*.035,Vector3(w*.12,h*.07,depth))
		b.box("10B",foot+Vector3.UP*h*.50,Vector3(w*.09,h,w*.10))
	b.box("cut",at+Vector3.UP*h*.95,Vector3(w*1.14,h*.10,w*.12))

func _creel(b: Builder) -> void:
	frame(b,Vector3.ZERO,.71,.64,.40)
	for z: float in [-.11,.12]:
		var y := .31 if z>0 else .49
		b.rod("cedar",Vector3(-.35,y,z),Vector3(.35,y,z),.032,.032)
		spool(b,Vector3(-.23,y,z),Vector3(.23,y,z),.105,"11A" if z>0 else "teal")
		var guide := Vector3(.13 if z>0 else -.13,.65,.051)
		b.rod("gold",Vector3(guide.x,y,z),guide,.011,.011,5)
		b.rod("cut",guide-Vector3.UP*.04,guide+Vector3.UP*.05,.03,.021,6)

func _rolls(b: Builder) -> void:
	b.box("10B",Vector3.UP*.05,Vector3(.76,.10,.41))
	for i in 3:
		var at := Vector3((i-1)*.23,.10,(i%2)*.10-.05)
		var h: float = [.55,.69,.43][i]
		spool(b,at,at+Vector3.UP*h,.112,["5A","teal","11A"][i])
	b.box("cedar",Vector3(0,.26,.14),Vector3(.76,.075,.05))

func _kite_bench(b: Builder) -> void:
	for x: float in [-.34,.34]:
		b.box("cedar",Vector3(x,.16,0),Vector3(.08,.32,.40))
	b.box("10B",Vector3(0,.33,0),Vector3(.88,.07,.50))
	var apex := Vector3(0,.38,-.22)
	var tail := Vector3(.13,.38,.22)
	var left := Vector3(-.27,.38,.015)
	var right := Vector3(.27,.38,-.08)
	b.triangle("teal",apex,right,tail,Vector2.ZERO,Vector2.RIGHT,Vector2.ONE)
	b.triangle("gold",apex,tail,left,Vector2.ZERO,Vector2.ONE,Vector2.DOWN)
	b.rod("cut",apex,tail,.012,.012,5)
	b.rod("cut",left,right,.012,.012,5)
	b.rod("rose",tail,Vector3(.16,.29,.26),.018,.016,5)
	b.rod("rose",Vector3(.16,.29,.26),Vector3(.10,.19,.27),.016,.01,5)

func _cleat(b: Builder) -> void:
	b.box("10B",Vector3.UP*.30,Vector3(.16,.60,.17))
	b.rod("cut",Vector3(-.25,.48,0),Vector3(.25,.48,0),.048,.053)
	for i in 3:
		for j in 8:
			var a := Vector2.from_angle(j*TAU/8.)
			var z := Vector2.from_angle((j+1)*TAU/8.)
			var center := Vector3(0,.31,.10+i*.023)
			b.rod("rope",center+Vector3(a.x*.116,a.y*.18,0),center+Vector3(z.x*.116,z.y*.18,0),.014,.014,5)
	b.box("cedar",Vector3.UP*.04,Vector3(.34,.08,.28))

func _hem(b: Builder, a: Vector3, z: Vector3, drop: float) -> void:
	var edge := Vector3.DOWN*drop
	b.sheet("gold",a,z,z+edge,a+edge)
	b.sheet("violet",a+edge,z+edge,z+edge*1.6,a+edge*1.6)

func loom(b: Builder, at: Vector3, w: float, h: float, master: bool) -> void:
	frame(b,at,w,h,w*.58)
	for side: int in [-1,1]:
		b.rod("cut",at+Vector3(side*w*.50,h*.09,w*.24),at+Vector3(side*w*.50,h*.52,0),w*.035,w*.034,6)
	var nw := at+Vector3(-w*.38,h*.88,0)
	var ne := nw+Vector3.RIGHT*w*.76
	var sw := nw+Vector3(0,-h*.30,w*.09)
	var se := sw+Vector3.RIGHT*w*.76
	b.sheet("9A",nw,ne,se,sw,Rect2(.25,.19,.50,.21))
	var bottom := sw+Vector3(0,-h*.36,w*.15)
	if master:
		# The loose corner lifts off the roller, pulling the hem diagonally.
		var crease := sw.lerp(se,.56)
		var belly := bottom+Vector3(w*.45,h*.032,w*.096)
		var corner := bottom+Vector3(w*.88,h*.205,w*.056)
		b.sheet("9A",sw,crease,belly,bottom,Rect2(.25,.415,.28,.37))
		b.sheet("9A",crease,se,corner,belly,Rect2(.53,.415,.22,.37))
		_hem(b,bottom,belly,h*.03)
		_hem(b,belly,corner,h*.03)
	else:
		b.sheet("9A",sw,se,bottom+Vector3.RIGHT*w*.76,bottom,Rect2(.25,.415,.50,.37))
	for level: Vector3 in [nw,sw,bottom]:
		b.rod("cut",level-Vector3.RIGHT*w*.16,level+Vector3.RIGHT*w*.92,h*.037,h*.037)
	b.box("10B",at+Vector3(0,h*.12,w*.15),Vector3(w*.77,h*.05,w*.14),Basis(Vector3.RIGHT,-.21))
	if master:
		for side: int in [-1,1]:
			var end := at+Vector3(w*.55*side,h*.57,w*.09)
			b.rod("gold",end,end+Vector3.RIGHT*.075*side,.19,.19,10)

func _winder(b: Builder) -> void:
	frame(b,Vector3.ZERO,1.05,.82,.60)
	for i in 3:
		var at := Vector3((i-1)*.33,.60,0)
		spool(b,at+Vector3(0,0,-.24),at+Vector3(0,0,.24),.176,["teal","11A","violet"][i])
		b.rod("rope",at+Vector3(0,-.044,.149),at+Vector3(.031,-.292,.31),.019,.014,5)
	b.rod("cut",Vector3(-.49,.309,.31),Vector3(.49,.309,.31),.034,.034,8)
	b.rod("end",Vector3(.53,.56,0),Vector3(.65,.56,0),.048,.048)
	b.rod("cut",Vector3(.65,.56,0),Vector3(.65,.73,.11),.033,.033)
	b.rod("gold",Vector3(.65,.73,.11),Vector3(.74,.73,.11),.044,.044)

func _rack(b: Builder) -> void:
	frame(b,Vector3.ZERO,1.15,.98,.69)
	for x: float in [-.56,.56]:
		b.box("cedar",Vector3(x,.51,-.28),Vector3(.07,1.02,.08))
		b.rod("cut",Vector3(x,.71,-.28),Vector3(x,.95,.20),.034,.034,5)
	for i in 3:
		var x := (i-1)*.33
		var a := Vector3(x-.14,.91,.01)
		var loose := a+Vector3(0,-.48,.052+i*.034)
		var corner := loose+Vector3(.28,.028+i*.024,.035)
		b.sheet(["12B","5A","2A"][i],a,a+Vector3.RIGHT*.28,corner,loose)
		_hem(b,loose,corner,.023)
	b.sheet("12B",Vector3(-.67,1.04,-.31),Vector3(.67,1.04,-.31),Vector3(.67,.93,.35),Vector3(-.67,.93,.35))

func wheel(b: Builder,hub: Vector3,r: float) -> void:
	for i in 6:
		var angle := TAU*i/6.0+.17
		var arm := Vector3(cos(angle),sin(angle),0)
		var across := Vector3(-arm.y,arm.x,0)
		b.rod("cut",hub,hub+arm*r,r*.030,r*.023,6)
		var start := hub+arm*r*.27
		var tip := hub+arm*r
		b.sheet("12B",tip,tip+across*r*.28,start+across*r*.12,start)
	b.rod("gold",hub-Vector3.BACK*r*.075,hub+Vector3.BACK*r*.08,r*.13,r*.11,10)

func _mill(b: Builder) -> void:
	b.rod("13A",Vector3.ZERO,Vector3.UP*.30,.50,.45,8)
	for x: float in [-.30,.30]:
		for z: float in [-.22,.22]:
			b.rod("10B",Vector3(x,.22,z),Vector3(x*.54,1.68,z*.67),.076,.058,6)
	b.box("3A",Vector3(0,.69,0),Vector3(.57,.60,.43))
	b.box("10B",Vector3(0,1.45,0),Vector3(.60,.17,.48))
	b.rod("cedar",Vector3(0,1.51,-.22),Vector3(0,1.51,.35),.10,.10)
	wheel(b,Vector3(0,1.51,.36),.88)

func _gate(b: Builder) -> void:
	frame(b,Vector3.ZERO,2.15,1.45,.65)
	b.box("2A",Vector3(0,1.31,0),Vector3(2.15,.17,.14))
	for side: int in [-1,1]:
		var a := Vector3(side*.87-.18,1.28,.09)
		b.sheet("12B",a,a+Vector3.RIGHT*.36,a+Vector3(.36,-.76,.04),a+Vector3(0,-.76,.04))
		for tip: float in [.055,.30]:
			var drop := a+Vector3(tip,-.76,.04)
			b.rod("gold",drop-Vector3.UP*.13,drop,.041,.013,6)
		b.rod("cedar",Vector3(side*1.075,.93,0),Vector3(side*.68,1.39,0),.049,.049,6)
