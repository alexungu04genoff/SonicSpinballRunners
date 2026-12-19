extends "res://scripts/decor/decor_skin.gd"
const Setting := preload("res://scripts/decor/landmark_setting.gd")
## Authored slot art in cell units. The same kit supplies larger, off-course architecture.
const Atmosphere := preload("res://scripts/themes/theme_atmosphere.gd")
const SIZES := {
 "small": ["detour_sign", "sheared_h_column", "barrier_end"],
 "medium": ["folded_streetlight", "signal_mast", "hydrant_and_main", "crushed_car_door"],
 "large": ["abandoned_taxi", "collapsed_storefront", "evacuation_billboard"],
 "landmark": ["fractured_office_tower", "severed_expressway", "ruined_transit_rotunda"],
}
var meshes := {}
var materials := {}

func _init() -> void:
 skin_id = "crisis_city"
 for size: String in SIZES:
  pools[size] = {}
  for hint: String in ["surface", "edge", "either"]:
   pools[size][hint] = SIZES[size]
 factory = build_variant
 var colors := {"concrete":"9c9790", "spall":"716f70", "steel":"576570", "rebar":"886858",
  "char":"353a42", "glass":"63818a", "petrol":"355e65", "ivory":"d7cdb5", "taxi":"bd944d", "cab_light":"ffca37",
  "signal":"a54f38", "fire":"f07e3b", "core":"ffb65c", "smoke":"69515a", "haze":"776569"}
 for id: String in colors:
  var mat := StandardMaterial3D.new()
  mat.albedo_color = Color(colors[id])
  mat.roughness = .91
  if id in ["steel","rebar","petrol","taxi","signal"]:
   mat.metallic = .58 if id == "steel" else .25
   mat.roughness = .54 if id == "steel" else .69
  if id == "glass":
   mat.metallic = .32
   mat.roughness = .26
  if id in ["fire","core"]:
   mat.emission_enabled = true
   mat.emission = mat.albedo_color
   mat.emission_energy_multiplier = 1.15 if id == "fire" else 1.55
   Atmosphere.color(mat,"fire_tint")
   Atmosphere.tag(mat,"emission_energy_multiplier","fire_energy","emission_scale",{"authored":1.0})
  elif id in ["smoke","haze"]: Atmosphere.color(mat,"skyline_tint","tint")
  elif id in ["steel","rebar"]: Atmosphere.color(mat,"metal_tint","tint")
  elif id in ["glass","petrol"]: Atmosphere.color(mat,"glass_tint","tint")
  elif id in ["taxi","cab_light"]: Atmosphere.color(mat,"wreck_tint","tint")
  elif id == "ivory": Atmosphere.color(mat,"marking_tint","tint")
  else: Atmosphere.color(mat,"architecture_tint","tint")
  materials[id] = mat
 var facing: StandardMaterial3D = materials.concrete.duplicate()
 facing.albedo_color = Color.WHITE
 facing.albedo_texture = preload("res://assets/textures/crisis_city/curtain_wall.png")
 facing.normal_enabled = true
 facing.normal_texture = preload("res://assets/textures/crisis_city/curtain_wall_normal.png")
 facing.normal_scale = .65
 facing.roughness = 1.0
 facing.roughness_texture = preload("res://assets/textures/crisis_city/curtain_wall_response.png")
 facing.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
 facing.metallic = .65
 facing.metallic_texture = facing.roughness_texture
 facing.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
 facing.set_meta("preserve_baked_relief",true)
 Atmosphere.color(facing,"facade_tint","tint")
 materials.facade = facing
 var burned: StandardMaterial3D = facing.duplicate()
 burned.albedo_texture = preload("res://assets/textures/crisis_city/burning_offices.png")
 burned.emission_enabled = true
 burned.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
 burned.emission = Color.WHITE
 burned.emission_texture = preload("res://assets/textures/crisis_city/office_fire.png")
 burned.emission_energy_multiplier = 1.65
 Atmosphere.tag(burned,"emission","fire_tint")
 Atmosphere.tag(burned,"emission_energy_multiplier","fire_energy","emission_scale",{"authored":1.0})
 materials.burned = burned
 var city_floor := StandardMaterial3D.new()
 city_floor.albedo_texture = preload("res://assets/textures/crisis_city/lower_blocks.png")
 city_floor.emission_enabled = true
 city_floor.emission_texture = preload("res://assets/textures/crisis_city/lower_blocks_fire.png")
 city_floor.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
 city_floor.emission = Color.WHITE
 city_floor.emission_energy_multiplier = .42
 city_floor.uv1_scale = Vector3(15,17,1)
 Atmosphere.tag(city_floor,"emission","fire_tint")
 Atmosphere.tag(city_floor,"emission_energy_multiplier","fire_energy","emission_scale",{"authored":1.0})
 materials.city_floor = city_floor
 var sign_face: StandardMaterial3D = materials.petrol.duplicate()
 sign_face.albedo_texture = preload("res://assets/textures/crisis_city/expressway_sign.png")
 sign_face.albedo_color = Color.WHITE
 sign_face.metallic = .10
 materials.sign_face = sign_face
 meshes.sign = QuadMesh.new()
 meshes.box = BoxMesh.new()
 meshes.smoke = _column()
 var funnel := ShaderMaterial.new()
 funnel.shader = preload("res://scripts/themes/crisis_city_funnel.gdshader")
 funnel.set_shader_parameter("ash_color",Color("51404b"))
 funnel.set_shader_parameter("flame_color",Color("f25d29"))
 Atmosphere.tag(funnel,"ash_color","skyline_tint","tint",{"shader":true})
 Atmosphere.tag(funnel,"flame_color","fire_tint","direct",{"shader":true})
 funnel.set_shader_parameter("fire_energy",1.0)
 Atmosphere.tag(funnel,"fire_energy","fire_energy","emission_scale",{"shader":true,"authored":1.0})
 materials.funnel = funnel
 var wheel := CylinderMesh.new()
 wheel.radial_segments = 8
 wheel.rings = 0
 wheel.height = 1.0
 meshes.drum = wheel
 meshes.paint = QuadMesh.new()
 var hub: CylinderMesh = wheel.duplicate()
 hub.radial_segments = 6
 hub.cap_bottom = false
 meshes.hub = hub
 # Profiles are extruded with a real chipped outline on both faces.
 meshes.broken = _profile([Vector2(-.5,0),Vector2(.5,0),Vector2(.5,.53),Vector2(.25,.68),Vector2(.14,.46),Vector2(-.11,.84),Vector2(-.25,.78),Vector2(-.5,1)])
 meshes.barrier = _profile([Vector2(-.5,0),Vector2(.5,0),Vector2(.5,.24),Vector2(.25,.61),Vector2(.22,1),Vector2(-.22,1),Vector2(-.25,.61),Vector2(-.5,.24)])
 meshes.hood = _profile([Vector2(-.5,0),Vector2(.5,0),Vector2(.41,.70),Vector2(.03,1),Vector2(-.44,.72)])
 meshes.cab = _profile([Vector2(-.5,0),Vector2(.5,0),Vector2(.31,.67),Vector2(.14,.9),Vector2(-.24,1)])
 meshes.shard = _profile([Vector2(-.5,0),Vector2(.5,0),Vector2(.22,.48),Vector2(.11,1),Vector2(-.19,.39)])
 meshes.arrow = _profile([Vector2(-.5,.27),Vector2(.01,.27),Vector2(.01,0),Vector2(.5,.5),Vector2(.01,1),Vector2(.01,.73),Vector2(-.5,.73)])

func _column() -> ArrayMesh:
 # Solid six-sided shells keep the distant plumes legible in the low-power renderer.
 var rings: Array[PackedVector3Array] = []
 var radii := [.14,.27,.25,.49,.59,.78]
 for j in radii.size():
  var row := PackedVector3Array()
  var t := j/5.0
  for i in 7:
   var angle := TAU*i/7.0 + j*.35
   var radius: float = radii[j]*(1.0+.12*sin(2*angle+j))
   var y := t + .045*sin(angle*2+j)*t
   row.append(Vector3(cos(angle)*radius+.54*t*t,y,sin(angle)*radius))
  rings.append(row)
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for j in range(5):
  for i in 7:
   var next := (i+1)%7
   var a := rings[j][i]
   var b := rings[j][next]
   var c := rings[j+1][next]
   var d := rings[j+1][i]
   var n := (c-a).cross(b-a).normalized()
   _triangle(st,a,b,c,n)
   _triangle(st,a,c,d,n)
 for i in range(1,6):
  _triangle(st,rings[5][0],rings[5][i],rings[5][i+1],Vector3.UP)
 return st.commit()

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
 var vertices := [a,b,c] if (b-a).cross(c-a).dot(normal)<0 else [a,c,b]
 for v: Vector3 in vertices:
  st.set_normal(normal)
  st.set_uv(Vector2(v.z+.5 if absf(normal.x)>.6 else v.x+.5,1-v.y))
  st.add_vertex(v)

func _profile(points: PackedVector2Array) -> ArrayMesh:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var indices := Geometry2D.triangulate_polygon(points)
 for side in [-1,1]:
  var face := Vector3(0,0,side)
  for i in range(0,indices.size(),3):
   var a := points[indices[i]]
   var b := points[indices[i+1]]
   var c := points[indices[i+2]]
   _triangle(st,Vector3(a.x,a.y,side*.5),Vector3(b.x,b.y,side*.5),Vector3(c.x,c.y,side*.5),face)
 for i in points.size():
  var a := points[i]
  var b := points[(i+1)%points.size()]
  var normal := Vector3(b.y-a.y,a.x-b.x,0).normalized()
  var front := Vector3(a.x,a.y,.5)
  var back := Vector3(b.x,b.y,-.5)
  _triangle(st,front,Vector3(b.x,b.y,.5),back,normal)
  _triangle(st,front,back,Vector3(a.x,a.y,-.5),normal)
 st.generate_tangents()
 return st.commit()

func piece(root: Node3D, kind: String, mat: String, pos: Vector3, size: Vector3) -> MeshInstance3D:
 var part := MeshInstance3D.new()
 part.mesh = meshes[kind]
 part.material_override = materials[mat]
 root.add_child(part)
 part.position = pos
 part.scale = size
 return part

func box(root: Node3D, mat: String, pos: Vector3, size: Vector3) -> MeshInstance3D:
 return piece(root,"box",mat,pos,size)

func beam(root: Node3D, mat: String, a: Vector3, b: Vector3, width: float, depth: float) -> void:
 var part := box(root,mat,(a+b)*.5,Vector3(width,a.distance_to(b),depth))
 part.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func group(root: Node3D, pos: Vector3, size: Vector3 = Vector3.ONE) -> Node3D:
 var node := Node3D.new()
 root.add_child(node)
 node.position = pos
 node.scale = size
 return node

func street_sign(root: Node3D, height: float) -> void:
 var sign := group(root,Vector3.ZERO)
 sign.rotation.z = -.12
 var bend := Vector3(-.052,height*.37,.018)
 beam(sign,"steel",Vector3.ZERO,bend,.028,.032)
 beam(sign,"steel",bend,Vector3(0,height,0),.028,.032)
 box(sign,"ivory",Vector3(0,height,0),Vector3(.32,.147,.024))
 # The back keeps the municipal mounting rail and a rusted fold.
 box(sign,"steel",Vector3(0,height,-.022),Vector3(.27,.032,.016))
 piece(sign,"shard","rebar",Vector3(-.125,height-.072,.022),Vector3(.067,.043,.009))
 piece(sign,"paint","petrol",Vector3(0,height,.016),Vector3(.30,.13,1))
 piece(sign,"arrow","ivory",Vector3(.064,height-.044,.024),Vector3(.12,.086,.009))
 for i in 2:
  piece(sign,"paint","ivory",Vector3(-.075,height+.024-i*.048,.021),Vector3(.072-i*.019,.015,1))

func car(root: Node3D, wreck := true) -> void:
 piece(root,"hood","taxi",Vector3(0,.10,0),Vector3(1.25,.26,.54))
 piece(root,"cab","glass",Vector3(-.08,.29,0),Vector3(.70,.27,.46))
 box(root,"taxi",Vector3(-.13,.53,0),Vector3(.36,.042,.45)).rotation.z = -.07
 for side in [-1,1]:
  beam(root,"char",Vector3(-.12,.31,side*.234),Vector3(-.17,.54,side*.234),.031,.016)
  box(root,"char",Vector3(-.057,.211,side*.272),Vector3(.79,.055,.016))
  for x in [-.38,.38]:
   if wreck and x>0 and side==1:
    var rotor := piece(root,"drum","rebar",Vector3(x,.13,.25),Vector3(.14,.08,.14))
    rotor.rotation.x = PI*.5
    continue
   var wheel := piece(root,"drum","char",Vector3(x,.126,side*.247),Vector3(.25,.092,.25))
   wheel.rotation.x = PI*.5
   var hub := piece(root,"hub","steel",Vector3(x,.126,side*.298),Vector3(.11,.014,.11))
   hub.rotation.x = side*PI*.5
  box(root,"ivory",Vector3(.555,.24,side*.18),Vector3(.045,.054,.084))
 box(root,"char",Vector3(.60,.14,0),Vector3(.056,.067,.43)).rotation.z = -.11
 var meter := group(root,Vector3(-.142,.555,0))
 meter.rotation.z = -.07
 box(meter,"char",Vector3.ZERO,Vector3(.239,.033,.305))
 box(meter,"cab_light",Vector3.UP*.057,Vector3(.177,.093,.267))
 if wreck:
  var bonnet := group(root,Vector3(.23,.31,0))
  bonnet.rotation.z = .66
  piece(bonnet,"broken","taxi",Vector3(.19,0,0),Vector3(.40,.062,.46))
  box(root,"char",Vector3(.44,.301,0),Vector3(.29,.057,.37))
  piece(root,"shard","fire",Vector3(.38,.34,-.065),Vector3(.13,.25,.12)).rotation.z = -.23
  piece(root,"shard","core",Vector3(.43,.335,-.04),Vector3(.085,.14,.08))
  for z in [-.086,0,.086]:
   box(root,"steel",Vector3(.43,.335,z),Vector3(.19,.035,.034))
  for side in [-1,1]:
   beam(root,"char",Vector3(.03,.475,side*.228),Vector3(.13,.402,side*.228),.018,.016)
   beam(root,"char",Vector3(.13,.402,side*.228),Vector3(.07,.34,side*.228),.020,.016)


func tower(root: Node3D, damaged := true) -> void:
 var shell := group(root,Vector3(0,.05,0))
 shell.rotation.z = -.115 if damaged else .04
 box(shell,"facade",Vector3(0,.54,0),Vector3(1.02,1.08,.76))
 piece(shell,"broken","burned",Vector3(0,1.06,0),Vector3(1.02,.92,.76))
 for side in [-1,1]:
  box(shell,"steel",Vector3(-.45,1.02,side*.39),Vector3(.058,1.99,.052))
  beam(shell,"rebar",Vector3(.39,1.49,side*.32),Vector3(.43,1.81,side*.32),.036,.037)
 for floor_y in [.52,1.05,1.49]:
  box(shell,"spall",Vector3(-.04,floor_y,0),Vector3(.95,.048,.8))
 piece(shell,"shard","glass",Vector3(.22,1.46,.375),Vector3(.20,.29,.034))
 box(root,"spall",Vector3(0,.05,0),Vector3(1.33,.10,.95))

func span(root: Node3D, length: float, lean: float, stripes := true) -> void:
 var deck := group(root,Vector3.ZERO)
 deck.rotation.z = lean
 box(deck,"spall",Vector3.ZERO,Vector3(length,.16,.66))
 box(deck,"char",Vector3(0,.088,0),Vector3(length,.028,.64))
 for side in [-1,1]:
  box(deck,"steel",Vector3(0,-.11,side*.22),Vector3(length,.095,.052))
  box(deck,"concrete",Vector3(0,.14,side*.32),Vector3(length,.11,.053))
 if stripes:
  for i in 3:
   box(deck,"ivory",Vector3((i-1)*length*.3,.105,0),Vector3(length*.14,.009,.025))

func trestle(root: Node3D, x: float, h: float) -> void:
 box(root,"spall",Vector3(x,.065,0),Vector3(.49,.13,.68))
 box(root,"concrete",Vector3(x,h*.5,0),Vector3(.24,h,.32))
 for s in [-1,1]:
  beam(root,"concrete",Vector3(x,h-.33,s*.06),Vector3(x,h,s*.32),.20,.14)
 box(root,"steel",Vector3(x,h,0),Vector3(.38,.09,.65))

func slot_model(slot_type: String, variant: String) -> Node3D:
 if slot_type != "landmark": return super.slot_model(slot_type, variant)
 var prop := build_variant(variant)
 if variant == "ruined_transit_rotunda": return prop
 if variant == "severed_expressway": return Setting.mount(prop, 1.0, materials.char)
 var block := Setting.mount(prop, 1.0, materials.spall)
 Setting.place(block, build_variant("folded_streetlight"), 1.12, Vector3(-1.17,.096,-.12))
 Setting.place(block, build_variant("barrier_end"), 1.4, Vector3(1.11,.096,.07))
 return block

func build_variant(id: String) -> Node3D:
 var root := Node3D.new()
 root.name = id.to_pascal_case()
 match id:
  "detour_sign": street_sign(root,.39)
  "sheared_h_column":
   var h := group(root,Vector3(-.02,.11,0))
   h.rotation = Vector3(.13,.41,-.49)
   for s in [-1,1]:
    box(h,"rebar",Vector3(0,0,s*.055),Vector3(.38,.12,.028))
   box(h,"steel",Vector3.ZERO,Vector3(.38,.027,.11))
   piece(root,"broken","spall",Vector3(.07,0,.03),Vector3(.22,.13,.20))
   beam(root,"rebar",Vector3(.07,.08,.05),Vector3(.13,.21,.076),.02,.022)
   beam(root,"rebar",Vector3(.13,.21,.076),Vector3(.18,.229,.069),.02,.022)
  "barrier_end":
   var end := piece(root,"barrier","concrete",Vector3(-.029,0,0),Vector3(.18,.22,.322))
   end.rotation.y = PI*.5
   piece(root,"broken","spall",Vector3(.156,0,0),Vector3(.068,.218,.088))
   piece(root,"shard","concrete",Vector3(.151,0,.022),Vector3(.082,.122,.091))
   for x in [-.11,.035]:
    box(root,"taxi",Vector3(x,.163,.055),Vector3(.057,.061,.012)).rotation.z = -.36
  "folded_streetlight":
   box(root,"concrete",Vector3(0,.052,0),Vector3(.24,.104,.23))
   beam(root,"steel",Vector3(0,.1,0),Vector3(-.11,.58,0),.044,.05)
   beam(root,"steel",Vector3(-.11,.58,0),Vector3(.20,.69,0),.032,.04)
   piece(root,"hood","char",Vector3(.20,.64,0),Vector3(.20,.063,.10))
   box(root,"ivory",Vector3(.20,.631,0),Vector3(.15,.021,.077))
   box(root,"char",Vector3(-.11,.58,0),Vector3(.085,.069,.083)).rotation.z = .34
   beam(root,"rebar",Vector3(-.1,.56,0),Vector3(.05,.46,.017),.016,.016)
   beam(root,"rebar",Vector3(.05,.46,.017),Vector3(.176,.64,.02),.016,.016)
  "signal_mast":
   beam(root,"steel",Vector3.ZERO,Vector3(.09,.65,0),.055,.052)
   box(root,"char",Vector3(.08,.47,.02),Vector3(.17,.37,.11)).rotation.z = -.15
   for i in 3:
    var lens := piece(root,"drum","signal" if i==0 else "steel",Vector3(.10-i*.014,.58-i*.104,.088),Vector3(.08,.036,.08))
    lens.rotation.x = PI*.5
    var visor := piece(root,"hood","char",lens.position+Vector3(0,.036,.012),Vector3(.114,.026,.10))
    visor.rotation.z = -.15
  "hydrant_and_main":
   piece(root,"drum","steel",Vector3(0,.076,0),Vector3(.16,.51,.16)).rotation.z = PI*.5
   piece(root,"drum","signal",Vector3(.05,.24,0),Vector3(.21,.36,.21))
   piece(root,"hood","signal",Vector3(.05,.407,0),Vector3(.24,.085,.23))
   box(root,"steel",Vector3(.05,.295,0),Vector3(.33,.096,.11))
   for side: int in [-1,1]:
    piece(root,"drum","signal",Vector3(.05+side*.158,.295,0),Vector3(.14,.053,.14)).rotation.z = PI*.5
   box(root,"steel",Vector3(.05,.493,0),Vector3(.078,.039,.078))
  "crushed_car_door":
   var door := group(root,Vector3(-.02,.06,0))
   door.rotation = Vector3(-.33,.2,-.18)
   piece(door,"hood","petrol",Vector3.ZERO,Vector3(.55,.24,.1))
   piece(door,"broken","glass",Vector3(-.015,.208,0),Vector3(.44,.24,.036))
   beam(door,"steel",Vector3(-.26,.19,0),Vector3(-.21,.46,0),.028,.04)
   box(door,"ivory",Vector3(.14,.19,.06),Vector3(.093,.019,.02))
  "abandoned_taxi":
   var slab := group(root,Vector3(0,.03,0))
   piece(slab,"broken","spall",Vector3.ZERO,Vector3(1.38,.38,.72))
   var cab := group(root,Vector3(-.035,.33,.02))
   cab.rotation = Vector3(.14,0,.27)
   car(cab)
   var tire := piece(root,"drum","char",Vector3(.53,.19,.28),Vector3(.27,.10,.27))
   tire.rotation.z = .43
   beam(root,"rebar",Vector3(.38,.09,-.25),Vector3(.63,.60,-.32),.036,.040)
  "collapsed_storefront":
   piece(root,"broken","facade",Vector3(0,0,-.19),Vector3(1.16,1.31,.24))
   box(root,"concrete",Vector3(-.33,.81,-.08),Vector3(.49,.065,.30)).rotation.z = -.095
   beam(root,"rebar",Vector3(.28,.82,-.20),Vector3(.41,1.19,-.23),.037,.041)
   box(root,"char",Vector3(-.09,.24,0),Vector3(.85,.48,.26))
   for x in [-.36,-.06,.24]:
    piece(root,"broken","glass",Vector3(x,.09,.14),Vector3(.21,.36,.025))
   piece(root,"shard","fire",Vector3(.22,.13,.13),Vector3(.19,.39,.065))
   piece(root,"shard","core",Vector3(.19,.13,.17),Vector3(.092,.20,.035))
   var awning := group(root,Vector3(-.09,.56,.11))
   awning.rotation = Vector3(.16,0,-.08)
   box(awning,"petrol",Vector3.ZERO,Vector3(1.04,.105,.48))
   # Broken shop fascia turns back along both ends of the awning.
   box(awning,"ivory",Vector3(-.124,.003,.246),Vector3(.813,.107,.026))
   box(awning,"ivory",Vector3(.449,.003,.246),Vector3(.16,.107,.026))
   for side: int in [-1,1]:
    box(awning,"ivory",Vector3(.519*side,.003,.024),Vector3(.028,.107,.447))
   var panel := group(awning,Vector3(.253,-.033,.238))
   panel.rotation = Vector3(-.12,.24,-.48)
   box(panel,"steel",Vector3(0,-.062,0),Vector3(.028,.16,.026))
   box(panel,"ivory",Vector3(0,-.176,0),Vector3(.227,.138,.032))
   box(panel,"petrol",Vector3(0,-.169,.016),Vector3(.177,.08,.008))
  "evacuation_billboard":
   root.scale.y = 1.18
   for x in [-.39,.38]:
    beam(root,"rebar",Vector3(x,0,-.2),Vector3(x-.045,.79,.07),.054,.05)
    beam(root,"steel",Vector3(x,0,.22),Vector3(x-.045,.71,.07),.04,.04)
   var board := group(root,Vector3(-.04,.72,0))
   board.rotation.z = -.13
   box(board,"ivory",Vector3.ZERO,Vector3(1.21,.43,.06))
   box(board,"petrol",Vector3(0,0,.034),Vector3(1.16,.38,.023))
   piece(board,"sign","sign_face",Vector3(0,0,.054),Vector3(1.17,.39,1))
   var reverse := piece(board,"sign","sign_face",Vector3(0,0,-.034),Vector3(1.17,.39,1))
   reverse.rotation.y = PI
   piece(board,"broken","char",Vector3(-.46,-.20,.066),Vector3(.24,.21,.01))
  "fractured_office_tower": tower(root)
  "severed_expressway":
   trestle(root,-.88,1.02)
   trestle(root,.98,.59)
   span(group(root,Vector3(-.76,1.06,0)),1.44,-.13)
   span(group(root,Vector3(.81,.59,.045)),1.24,.23)
   for s in [-1,1]:
    for x in [-1.22,-.92,-.62]:
     beam(root,"rebar",Vector3(x,.81,s*.24),Vector3(x+.25,.59,s*.24),.036,.038)
     beam(root,"steel",Vector3(x+.25,.59,s*.24),Vector3(x+.29,.80,s*.24),.029,.032)
    beam(root,"rebar",Vector3(-1.22,.58,s*.24),Vector3(-.32,.58,s*.24),.044,.042)
   for z in [-.22,.19]:
    beam(root,"rebar",Vector3(-.12,.89,z),Vector3(.18,.80,z-.024),.026,.026)
  "ruined_transit_rotunda":
   piece(root,"drum","spall",Vector3(0,.10,0),Vector3(1.50,.20,1.50))
   piece(root,"drum","char",Vector3(0,.43,0),Vector3(1.06,.66,1.06))
   for i in 7:
    var angle := TAU*i/8
    var wing := group(root,Vector3(sin(angle)*.59,.18,cos(angle)*.59))
    wing.rotation.y = angle
    box(wing,"concrete",Vector3(-.20,.39,0),Vector3(.082,.78,.13))
    piece(wing,"broken","glass",Vector3(.02,0,0),Vector3(.31,.69,.07))
   for i in 6:
    var a := TAU*i/8
    var b := TAU*(i+1)/8
    var one := Vector3(sin(a)*.70,.96+.06*cos(a),cos(a)*.70)
    var two := Vector3(sin(b)*.70,.96+.06*cos(b),cos(b)*.70)
    beam(root,"petrol",one,two,.16,.18)
    beam(root,"steel",one,Vector3(.01,1.11,-.04),.047,.048)
   piece(root,"broken","spall",Vector3(-.09,.52,.06),Vector3(.79,.19,.67))

   beam(root,"steel",Vector3(-.55,.97,0),Vector3(.42,1.18,.15),.056,.058)
 return root
