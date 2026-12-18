extends RefCounted
## An outer court, drawbridge and hillside citadel. Elevations are bridge deck heights.
const Castle := preload("res://scripts/decor/cryptic_castle_decor.gd")
const Builder := preload("res://scripts/decor/tapestry_mesh.gd")
var castle: Castle
var root: Node3D

func _init(kit: Castle) -> void:
	castle = kit

func prop(id: String, at: Vector3, size: float, heading := 0.0) -> void:
	var node := castle.model(id)
	node.position = at
	node.scale = Vector3.ONE*size
	node.rotation.y = heading
	root.add_child(node)

func island(b: Builder, center: Vector3, width: float, depth: float, paving: String) -> void:
	var rim := PackedVector2Array([Vector2(-.50,-.28),Vector2(-.31,-.50),Vector2(.23,-.50),
		Vector2(.50,-.29),Vector2(.50,.26),Vector2(.31,.50),Vector2(-.29,.50),Vector2(-.50,.26)])
	for i in rim.size():
		var a := rim[i]*Vector2(width,depth)
		var z := rim[(i+1)%rim.size()]*Vector2(width,depth)
		var p := center+Vector3(a.x,0,a.y)
		var q := center+Vector3(z.x,0,z.y)
		b.triangle(paving,center,p,q,Vector2.ZERO,a*.68,z*.68)
		b.sheet("trim",p,q,q+Vector3.DOWN*.17,p+Vector3.DOWN*.17)
		var shoulder := center+Vector3(a.x*.95,-1.7,a.y*.95)
		var next_shoulder := center+Vector3(z.x*.95,-1.7,z.y*.95)
		b.sheet("3A",p+Vector3.DOWN*.17,q+Vector3.DOWN*.17,next_shoulder,shoulder,Rect2(0,0,p.distance_to(q)*.65,1.3))
		var bottom := center+Vector3(a.x*.76,-7.0-(i%3)*.65,a.y*.78)
		var next_bottom := center+Vector3(z.x*.76,-7.0-((i+1)%rim.size()%3)*.65,z.y*.78)
		var ledge := shoulder.lerp(bottom,.35)+Vector3(a.x*.055,0,a.y*.055)
		var next_ledge := next_shoulder.lerp(next_bottom,.35)+Vector3(z.x*.055,0,z.y*.055)
		b.sheet("cliff",shoulder,next_shoulder,next_ledge,ledge)
		b.sheet("scarp",ledge,next_ledge,next_ledge+Vector3.DOWN*.23,ledge+Vector3.DOWN*.23)
		b.sheet("basalt",ledge+Vector3.DOWN*.23,next_ledge+Vector3.DOWN*.23,next_bottom,bottom)
		if i%2==0:
			var pier := p.lerp(q,.48)
			b.rod("stone",pier+Vector3.DOWN*2.7,pier+Vector3.DOWN*.21,.19,.28,5)

func bridge(b: Builder, a: Vector3, z: Vector3, width: float, bays: int, plank := false, lit := false) -> void:
	var axis := (z-a).normalized()
	var right := axis.cross(Vector3.UP).normalized()
	var half := right*(width*.5)
	var length_m := a.distance_to(z)
	b.sheet("7B" if plank else "1A",a-half,a+half,z+half,z-half,Rect2(0,0,1.0,length_m/(1.8 if plank else 2.45)))
	for side: int in [-1,1]:
		var edge := half*side
		var offset := right*side*.085
		var lip_a := a+edge
		var lip_z := z+edge
		b.sheet("6B" if lit else "2A",lip_a-offset,lip_z-offset,lip_z+offset,lip_a+offset,Rect2(0,0,length_m/2.5,1.0))
		b.sheet("6B" if lit else "4B",lip_a+offset,lip_z+offset,lip_z+offset+Vector3.DOWN*.29,lip_a+offset+Vector3.DOWN*.29,Rect2(0,0,length_m/2.9,1))
		if plank:
			b.rod("umber",lip_a+Vector3.DOWN*.31,lip_z+Vector3.DOWN*.31,.13,.13,6)
			for j in 5:
				var post := lip_a.lerp(lip_z,j/4.)
				b.rod("iron",post,post+Vector3.UP*.39,.051,.043,6)
			b.rod("iron_edge",lip_a+Vector3.UP*.32,lip_z+Vector3.UP*.32,.035,.035,6)
	if plank: return
	# Both sides and the soffit share an arch curve. Each bay's solid end descends to the pier.
	for j in bays:
		var start := a.lerp(z,float(j)/bays)
		var end := a.lerp(z,float(j+1)/bays)
		var along := start.distance_to(end)
		var rise := minf(1.7,along*.42)
		for i in 8:
			var t0 := PI*i/8.
			var t1 := PI*(i+1)/8.
			var c := start.lerp(end,.50-.402*cos(t0))
			var d := start.lerp(end,.50-.402*cos(t1))
			var soffit0 := c-Vector3.UP*(.60+rise*(1.0-sin(t0)))
			var soffit1 := d-Vector3.UP*(.60+rise*(1.0-sin(t1)))
			b.sheet("stone",soffit0-half,soffit0+half,soffit1+half,soffit1-half)
			for sign_x: int in [-1,1]:
				var lip := half*sign_x
				var uv := Rect2((j+i*.125)*2,0,.25,1.0)
				b.sheet("3A",c+lip-Vector3.UP*.29,d+lip-Vector3.UP*.29,soffit1+lip,soffit0+lip,uv)
				var face_lip := lip+right*.014*sign_x
				b.sheet("trim" if i%2==0 else "stone",soffit0+face_lip+Vector3.UP*.20,
					soffit1+face_lip+Vector3.UP*.20,soffit1+face_lip,soffit0+face_lip)
		for end_point: Vector3 in [start,end]:
			var foot := end_point-Vector3.UP*2.85
			b.box("3A",foot,Vector3(width,5.14,along*.196),Basis.looking_at(axis,Vector3.UP))

# A low wall joins the tops of the towers, with a walkable-looking parapet and an
# uninterrupted run of crenels. Break the line at both entrances to the courtyard.
func curtain(b: Builder, a: Vector3, z: Vector3, h: float) -> void:
	var axis := (z-a).normalized()
	var basis := Basis.looking_at(axis,Vector3.UP)
	var length_m := a.distance_to(z)
	var middle := (z+a)*.5
	b.box("3A",middle+Vector3.UP*h*.48,Vector3(.34,h*.96,length_m),basis)
	b.box("trim",middle+Vector3.UP*h,Vector3(.42,.10,length_m),basis)
	var n := maxi(2,roundi(length_m/.61))
	for i in n:
		b.box("stone",a.lerp(z,(i+.5)/n)+Vector3.UP*(h+.17),Vector3(.33,.31,.29),basis)

func _graveyard(center: Vector3, heading: float) -> void:
	for i in 8:
		var row := i/4
		var p := Vector3((i%4-1.5)*.64,0,(row-.5)*.85+.17*sin(i*1.7))
		prop("winged_headstone",center+p.rotated(Vector3.UP,heading),1.04+.22*sin(i+0.3),heading+.16*sin(i*2.3))
	prop("votive_cluster",center+Vector3(.32,0,.74),1.4)
	prop("graveyard_yew",center+Vector3(-1.25,0,-.96),1.84,.5)

func build() -> Node3D:
	root = Node3D.new()
	root.name = "CrypticCastleOuterCourt"
	var b := Builder.new(castle.finishes)
	# The ravine floor anchors the bridge piers in the overhead view. Long facets
	# describe the stream's bends under the arches.
	var mist := MeshInstance3D.new()
	mist.name = "CinderMist"
	var plane := PlaneMesh.new()
	plane.size = Vector2(82,82)
	var vapor := ShaderMaterial.new()
	vapor.shader = preload("res://scripts/decor/cryptic_castle_mist.gdshader")
	vapor.set_meta("atmosphere_hue", "background")
	plane.material = vapor
	mist.mesh = plane
	mist.position = Vector3(0,-7.84,-4)
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mist)
	for i in range(-8,8):
		var z0 := float(i)*3.0
		var x0 := -1.7+1.6*sin(i*.66)
		var x1 := -1.7+1.6*sin((i+1)*.66)
		var a := Vector3(x0,-7.67,z0)
		var e := Vector3(x1,-7.67,z0+3.0)
		b.sheet("cinder",a-Vector3.RIGHT*.66,e-Vector3.RIGHT*.76,e+Vector3.RIGHT*.83,a+Vector3.RIGHT*.73)
	# Bridge endpoints lie inside their landings; the buttresses remain below deck level.
	island(b,Vector3(-.85,0,6.0),5.4,6.6,"1A")
	island(b,Vector3(.8,0,-1.1),3.7,2.4,"1A")
	island(b,Vector3(1,.0,-7.3),9.2,5.0,"5A")
	bridge(b,Vector3(-.85,0,3.8),Vector3(.8,0,-.7),2.18,2,false,true)
	bridge(b,Vector3(.8,.012,-2.16),Vector3(1,.012,-5.35),1.92,1,true)
	# Keep the crest below the table plane when viewed along the bridge.
	prop("pumpkin_mouth_gate",Vector3(1,0,-7.3),2.52)
	curtain(b,Vector3(-2.70,0,-8.12),Vector3(-1.30,0,-9.26),1.02)
	curtain(b,Vector3(4.62,0,-7.54),Vector3(3.35,0,-9.14),.98)
	curtain(b,Vector3(-1.31,0,-9.25),Vector3(-.25,0,-9.22),.89)
	curtain(b,Vector3(2.15,0,-9.18),Vector3(3.34,0,-9.14),.89)
	for s: int in [-1,1]:
		prop("watchfire_belfry",Vector3(1+s*3.65,0,-7.9+s*.20),1.73 if s<0 else 1.28,s*.24)
		prop("witchfire_bowl",Vector3(.8+s*1.04,.015,-1.68),2.1)
		var flame_light := OmniLight3D.new()
		flame_light.position = Vector3(.8+s*1.04,.70,-1.68)
		flame_light.light_color = Color("9695ff")
		flame_light.light_energy = .85
		flame_light.omni_range = 1.65
		root.add_child(flame_light)
		prop("thorn_lantern",Vector3(-.85+s*1.32,0,3.28),1.57,s*.65)
	prop("drawbridge_winch",Vector3(2.15,0,-1.12),1.0,-.25)
	# One lower cemetery terrace and one elevated violet chapel flank the approach.
	island(b,Vector3(-5.0,-.72,1.8),5.3,5.7,"1A")
	_graveyard(Vector3(-5.24,-.72,2.2),.4)
	prop("chained_sarcophagus",Vector3(-3.65,-.72,.47),1.48,-.35)
	island(b,Vector3(6.6,.24,-1.5),4.8,5.8,"1A")
	prop("crypt_chapel",Vector3(7,.24,-2.12),2.50,-.39)
	prop("spider_seal",Vector3(5.3,.24,-.26),1.50,-.35)
	prop("graveyard_yew",Vector3(8.0,.24,.28),1.82,-.7)
	prop("graveyard_yew",Vector3(8.39,.24,-.56),1.12,.42)
	curtain(b,Vector3(4.9,.24,-3.67),Vector3(7.5,.24,-3.88),.68)
	curtain(b,Vector3(-6.9,-.72,.1),Vector3(-6.9,-.72,3.54),.62)
	# Blind crypt windows fit the broad gallery face below the chapel.
	for j in 3:
		var niche := Vector3(6.6+(j-1)*.92,-1.34,1.405)
		castle.face(b,"9B",niche,.72,1.31)
		b.box("stone",niche+Vector3(0,-.04,.014),Vector3(.88,.09,.19))
		prop("votive_cluster",Vector3(4.98+j*.72,.24,.68),.85)
	bridge(b,Vector3(3.88,0,-6.5),Vector3(5.95,.24,-3.85),1.14,1)
	# The back gallery connects the high west citadel to the pumpkin landing.
	island(b,Vector3(-9.0,1.5,-11.6),7.2,6.1,"5A")
	island(b,Vector3(-4.3,.6,-10.7),2.2,2.7,"1A")
	bridge(b,Vector3(-7.3,1.5,-11.8),Vector3(-4.35,.60,-10.8),1.17,1)
	bridge(b,Vector3(-4.3,.60,-10.6),Vector3(-1.9,0,-9.12),1.17,1)
	prop("lantern_keep",Vector3(-9.10,1.50,-12.2),2.65,.21)
	prop("watchfire_belfry",Vector3(-11,1.5,-10.8),1.58)
	prop("crypt_chapel",Vector3(-7.5,1.5,-10.5),1.38)
	curtain(b,Vector3(-11,1.5,-10.8),Vector3(-8.9,1.5,-12.1),1.32)
	# Distant masonry follows two ridges. Vary the profile of occupied courts between the towers.
	var ridge := [Vector3(-17,-1,-18),Vector3(-10,-.6,-22),Vector3(-3.4,-1.4,-20),Vector3(11,-1,-18),Vector3(18,-1.3,-13)]
	for entry: Vector3 in ridge:
		island(b,entry,5.2,4.3,"3A")
		castle.turret(b,entry,.91,4.0+.85*sin(entry.x*1.8),true)
		castle.turret(b,entry+Vector3(1.35,0,-.69),.51,2.4+.55*cos(entry.x),false)
		if entry.x < 0 or entry.x>15:
			var h := 2.4+.55*cos(entry.x)
			castle.disc(b,"roof",entry+Vector3(1.35,0,-.69),h*.91,h+1.25,.62,.030,8)
	for j in ridge.size()-1:
		bridge(b,ridge[j],ridge[j+1],1.2,3 if j!=2 else 5)
	# Pinpricks over the deep ravine recall the embers below the original causeway.
	for i in 44:
		var xx := -14.+28.*fposmod(i*.618034,1.0)
		var zz := -17.+23.*fposmod(i*.414214,1.0)
		var yy := -5.3+4.0*fposmod(i*.732051,1.0)
		var p := Vector3(xx,yy,zz)
		b.rod("amber",p,p+Vector3(.013,.052+.021*(i%3),0),.014,.002,5)
	var terrain := MeshInstance3D.new()
	terrain.name = "CastellatedBridgesAndTerraces"
	terrain.mesh = b.finish("outer court")
	terrain.mesh.resource_name = "Cryptic Castle outer court"
	root.add_child(terrain)
	return root
