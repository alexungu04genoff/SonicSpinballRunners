extends RefCounted
## Dedicated background silhouettes. Both bridge ends and their occupied terraces share a layout.
const Workshop := preload("res://scripts/decor/tapestry_heights_decor.gd")
const Builder := preload("res://scripts/decor/tapestry_mesh.gd")
const SHELF := -3.86
var shop: Workshop
var finishes := {}
var islands := {}

func _init(decor: Workshop) -> void:
	shop = decor
	for id: String in shop.finishes:
		var mat: StandardMaterial3D = shop.finishes[id].duplicate()
		mat.albedo_color *= Color("c2bcc3")
		mat.set_meta("atmosphere_hue","background" if id != "14A" else "foliage")
		finishes[id] = mat
	var colors := {"ridge":"8796b3","foothill":"758c9e","snow":"ced5dc","pasture":"878f76",
		"cloud":"b3c3cf","mist":"95adbf","cliff":"777689","far_wood":"96877d"}
	for id: String in colors:
		var mat := StandardMaterial3D.new()
		mat.resource_name = "Tapestry Heights distant " + id
		mat.albedo_color = Color(colors[id])
		mat.roughness = 1.0
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.set_meta("atmosphere_hue","background")
		finishes[id] = mat

func _node(mesh: Mesh, label: String, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.name = label
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func shelf(b: Builder, at: Vector3, width: float, length_z: float, height: float) -> void:
	var rim := PackedVector2Array([Vector2(-.52,-.23),Vector2(-.35,-.48),Vector2(.19,-.52),
		Vector2(.49,-.30),Vector2(.51,.21),Vector2(.31,.47),Vector2(-.23,.50),Vector2(-.49,.27)])
	for j in rim.size():
		var a := rim[j]
		var c := rim[(j+1)%rim.size()]
		var top := at+Vector3(a.x*width,0,a.y*length_z)
		var next := at+Vector3(c.x*width,0,c.y*length_z)
		b.triangle("pasture",at,top,next,Vector2(.5,.5),a+.5*Vector2.ONE,c+.5*Vector2.ONE)
		var uv := Rect2(float(j)*.43,0,.43,1)
		var mid := at+(top-at)*1.065+Vector3.DOWN*height*.22
		var mid_next := at+(next-at)*1.065+Vector3.DOWN*height*.22
		b.sheet("13A",top,next,mid_next,mid,uv)
		var bottom := at+(top-at)*.83+Vector3.DOWN*height
		var bottom_next := at+(next-at)*.83+Vector3.DOWN*height
		b.sheet("cliff" if j%3==0 else "13A",mid,mid_next,bottom_next,bottom,Rect2(uv.position.x,1,uv.size.x,2.4))

func local_terrace(prop: String) -> Node3D:
	var root := Node3D.new()
	root.name = "LoomTerrace"
	var furniture := shop.model(prop)
	furniture.position.y = .025
	root.add_child(furniture)
	if not islands.has(prop):
		var size := furniture.get_aabb().size
		var w := maxf(1.0,size.x+.30)
		var d := maxf(.82,size.z+.24)
		var b := Builder.new(finishes)
		b.box("10B",Vector3(0,-.055,0),Vector3(w,.11,d))
		for x: float in [-w*.38,w*.38]:
			for z: float in [-d*.35,d*.35]:
				b.box("cedar",Vector3(x,-.57,z),Vector3(.09,1.10,.10))
		b.rod("cut",Vector3(-w*.38,-.88,d*.35),Vector3(w*.38,-.13,d*.35),.048,.048,5)
		var offset := Vector3(-w*.33,-.10,d*.5)
		b.sheet("12B",offset,offset+Vector3.RIGHT*w*.3,offset+Vector3(w*.30,-.46,.015),offset+Vector3(0,-.46,.015))
		shelf(b,Vector3(0,-1.03,0),w*1.12,d*1.35,6.8)
		b.sheet("14A",Vector3(0,-1.019,-d*.37),Vector3(w*.35,-1.019,-d*.37),Vector3(w*.35,-1.019,d*.18),Vector3(0,-1.019,d*.18))
		islands[prop] = b.finish(prop+" terrace")
	root.add_child(_node(islands[prop],"TimberBents",Vector3.ZERO))
	return root

func _workshop(b: Builder, at: Vector3, kind: int) -> void:
	var w := 2.54 if kind==0 else 1.97
	b.box("10B",at+Vector3.UP*.13,Vector3(w+.24,.26,1.60))
	if kind==0:
		# The horizontal drive shaft runs from the sail wheel into the loom's headstock.
		shop.loom(b,at+Vector3(-.25,.25,.17),1.85,1.92,true)
		var hub := at+Vector3(1.02,2.15,.42)
		b.box("cedar",at+Vector3(.98,1.12,.03),Vector3(.19,2.16,.22))
		b.rod("cut",hub-Vector3.BACK*.51,hub,.095,.095)
		b.rod("cut",at+Vector3(.10,2.02,-.05),at+Vector3(1.04,2.02,-.05),.09,.09)
		shop.wheel(b,hub,.93)
	else:
		for x: float in [-.79,.79]:
			b.box("10B",at+Vector3(x,.79,0),Vector3(.14,1.43,.17))
		b.box("cedar",at+Vector3(0,1.48,0),Vector3(1.92,.17,.22))
		for i in 3:
			var a := at+Vector3(-.72+i*.52,1.38,.05)
			b.sheet("12B" if i%2==0 else "5A",a,a+Vector3.RIGHT*.40,a+Vector3(.40,-.68,.06),a+Vector3(0,-.68,.06))
		var ridge := at+Vector3(-1.09,1.88,-.08)
		for z: float in [-.72,.71]:
			var eave := at+Vector3(-1.09,1.51,z)
			b.sheet("12B",ridge,ridge+Vector3.RIGHT*2.18,eave+Vector3.RIGHT*2.18,eave)

func _crossing(b: Builder, a: Vector3, z: Vector3) -> void:
	var previous := a
	for i in range(1,7):
		var t := i/6.0
		var current := a.lerp(z,t)+Vector3.DOWN*(.26*sin(PI*t))
		for sign_z: float in [-1.,1.]:
			var side := Vector3.BACK*sign_z*.20
			b.rod("cedar",previous+side,current+side,.055,.055,5)
			b.rod("rope",previous+side+Vector3.UP*.31,current+side+Vector3.UP*.31,.023,.023,5)
		b.sheet("10B",previous-Vector3.BACK*.22,current-Vector3.BACK*.22,current+Vector3.BACK*.22,previous+Vector3.BACK*.22)
		if i<6:
			b.rod("cut",current+Vector3.BACK*.20,current+Vector3(0,.35,.20),.025,.025,5)
		previous = current

func _kite(b: Builder, at: Vector3, size: float) -> void:
	var top := at+Vector3(-.08,1,-.28)*size
	var left := at+Vector3(-.82,.14,0)*size
	var right := at+Vector3(.77,.24,-.19)*size
	var bottom := at+Vector3(.05,-.65,.27)*size
	b.triangle("teal",top,right,bottom,Vector2.ZERO,Vector2.RIGHT,Vector2.ONE)
	b.triangle("gold",top,bottom,left,Vector2.ZERO,Vector2.ONE,Vector2.DOWN)
	var prev := bottom
	for j in 3:
		var tip := prev+Vector3(-.21+j*.16,-.28,.13)*size
		b.sheet("rose",prev,prev+Vector3.RIGHT*.09*size,tip+Vector3.RIGHT*.07*size,tip)
		prev = tip

func _ridges(b: Builder, side: int, reach: float, offset: float) -> void:
	var count := ceili(reach/3.)
	for i in range(-count,count):
		var z := i*3.
		var a := Vector3(side*(offset+2.0*sin(i*.81)),.5+3.1*cos(i*.91)+1.4*sin(i*1.51),z)
		var n := i+1
		var c := Vector3(side*(offset+2.0*sin(n*.81)),.5+3.1*cos(n*.91)+1.4*sin(n*1.51),z+3.)
		var low := Vector3(a.x-side*6.4,-7.2,z)
		var low_next := Vector3(c.x-side*6.4,-7.2,z+3.)
		var snow_a := a.lerp(low,.21 if a.y>1.6 else .015)
		var snow_b := c.lerp(low_next,.21 if c.y>1.6 else .015)
		b.sheet("snow",a,c,snow_b,snow_a)
		b.sheet("ridge",snow_a,snow_b,low_next,low)
		var foot := Vector3(side*(offset-7.5+sin(i)), -3.7+.9*cos(i*.81), z)
		var foot_next := Vector3(side*(offset-7.5+sin(n)),-3.7+.9*cos(n*.81),z+3.)
		b.sheet("foothill",foot,foot_next,foot_next+Vector3(-side*2.,-3.6,0),foot+Vector3(-side*2.,-3.6,0))

func build(p: Node3D) -> void:
	var bounds: Rect2 = p.table_bounds
	var root := Node3D.new()
	root.name = "WeaversValley"
	root.position = p.map_point(bounds.get_center())
	p.scenery_root.add_child(root)
	var reach := maxf(43.,bounds.size.y*p.SCALE*.5+25.)
	var b := Builder.new(finishes)
	var outer := maxf(21.,bounds.size.x*p.SCALE*.5+14.)
	_ridges(b,-1,reach,outer)
	_ridges(b,1,reach,outer+2.5)
	b.box("mist",Vector3(0,-8.60,0),Vector3(outer*3.,.15,reach*2.4))
	var count := ceili(reach/9.)
	for i in range(-count,count+1):
		var z := i*9.
		var phase := posmod(i,4)
		var west := Vector3(-4.6-.87*cos(i*1.42),SHELF,z)
		var east := Vector3(4.0+.96*sin(i*1.72),SHELF+(.36 if phase%2==0 else .98),z+2.6)
		shelf(b,west,4.7,5.68,6.4)
		shelf(b,east,3.98+(1.04 if phase==3 else 0.),4.61,7.2)
		_workshop(b,west,phase%2)
		if phase!=1: _workshop(b,east,1-phase%2)
		if phase%2==0:
			_crossing(b,west+Vector3(1.79,.04,.5),east+Vector3(-1.5,.04,-.56))
		if phase==1:
			var saddle := east+Vector3(3.9,.75,-.67)
			shelf(b,saddle,5.84,4.3,7.)
			shop.frame(b,saddle,3.82,2.34,1.28)
			for side: int in [-1,1]:
				shop.wheel(b,saddle+Vector3(side*1.91,2.30,.28),.75)
			var left := saddle+Vector3(-1.25,2.20,.08)
			b.sheet("12B",left,left+Vector3.RIGHT*2.50,left+Vector3(2.5,-2.36,.91),left+Vector3(0,-2.36,.91))
			_kite(b,west+Vector3(-.90,3.15,-1.27),.53)
		elif phase==3:
			_kite(b,east+Vector3(1.37,2.88,-1.68),.65)
			_kite(b,east+Vector3(.52,3.49,-1.39),.34)
		for j in 3:
			var cloud := SphereMesh.new()
			cloud.radial_segments = 8
			cloud.rings = 3
			var at := Vector3(-2.2+j*2.13+1.55*sin(i*1.27),-7.8+.28*cos(i+j),z-2.+j*.50)
			b.surface("cloud").append_from(cloud,0,Transform3D(Basis.from_scale(Vector3(4.5+j*.36,1.25,3.15)),at))
	root.add_child(_node(b.finish("mountain settlements"),"ValleySection",Vector3.ZERO))
