extends "res://scripts/decor/decor_skin.gd"
const Setting := preload("res://scripts/decor/landmark_setting.gd")
## Reusable fossil displays, excavation equipment and the continuous canyon below the Act.
const ART := "res://assets/textures/amber_archive/"
const BASIN := -6.05
const BENCH := -4.74
const RIM := -3.72
var _finishes := {}
var _meshes := {}

static func texture(id: String) -> Texture2D:
 return preload("res://scripts/themes/dreamcast_textures.gd").texture(ART + id + ".png")

func _init() -> void:
 skin_id = "amber_archive"
 var choices := {
  "small": ["sapphire_cluster","ammonite_marker","field_lantern"],
  "medium": ["amber_display","specimen_crate","survey_tripod","cycad_bed"],
  "large": ["fossil_skull","petrified_trunk","quarry_hoist"],
  "landmark": ["amber_monolith","rib_corridor","archive_hall"],
 }
 for size: String in choices:
  pools[size] = {"surface": choices[size], "edge": choices[size], "either": choices[size]}
 factory = model
 for id: String in ["1A","3B","9A","10A","10B","11B","12A","13A","14A","15A"]:
  var mat := StandardMaterial3D.new()
  mat.resource_name = "Amber Archive " + id
  mat.albedo_texture = texture(id)
  mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  mat.roughness = 0.85
  _finishes[id] = mat
 for entry: Array in [["stone","b98e72"],["limestone","d9bf9f"],["rimstone","826153"],
   ["red","a35d4c"],["dark","533e3d"],["bone","e4cdab"],["lit_bone","f1dcb7"],
   ["ochre","df9944"],["amber","f0b04c"],["resin_side","bb7435"],["brass","a98754"],
   ["wood","7c5743"],["cord","60493c"],["leaf","657047"],["sage","8b905d"],
   ["lapis","345caa"],["sapphire","5b83d4"],["tip","a4b9ed"]]:
  var mat := StandardMaterial3D.new()
  mat.resource_name = "Amber Archive " + str(entry[0])
  mat.albedo_color = Color(entry[1])
  mat.roughness = 0.58 if entry[0] in ["amber","sapphire","tip"] else 0.91
  _finishes[entry[0]] = mat
 var palette := preload("res://scripts/themes/theme_atmosphere.gd")
 for id: String in ["bone","lit_bone","11B"]:
  palette.color(_finishes[id], "fossil_tint", "tint")
 palette.color(_finishes.sapphire, "exposed_mineral")
 for id: String in ["stone","rimstone","limestone"]:
  palette.color(_finishes[id], "archive_stone", "tint")
 # The painted inclusions and untextured sides share the luminous accent controls.
 for id: String in ["10A","10B","amber","resin_side"]:
  _finishes[id].set_meta("atmosphere_hue", "neon")
  _finishes[id].set_meta("atmosphere_decor_group", "neon")
 for entry: Array in [["strata","3B","b59ba3"],["bench","1A","ac9690"],["sand","1A","a08785"]]:
  var mat: StandardMaterial3D = _finishes[entry[1]].duplicate()
  mat.resource_name = "Amber Archive quarry " + str(entry[0])
  mat.albedo_color = Color(entry[2])
  mat.cull_mode = BaseMaterial3D.CULL_DISABLED
  mat.set_meta("atmosphere_hue","background")
  _finishes[entry[0]] = mat

func slot_model(slot_type: String, variant: String) -> Node3D:
 if slot_type == "landmark":
  if variant == "archive_hall": return Setting.mount(model(variant), .50, _finishes.stone, true, Vector3(0,0,-.087))
  var exhibit := Setting.mount(model(variant), .47, _finishes.red)
  var piece := "sapphire_cluster" if variant == "amber_monolith" else "ammonite_marker"
  for side: int in [-1,1]:
   Setting.place(exhibit, model(piece), .50, Vector3(side*1.08,.096,0))
  return exhibit
 var anchor := Node3D.new()
 var prop := model(variant)
 prop.scale *= float({"small":0.44, "medium":0.58, "large":0.67}.get(slot_type,1.0))
 anchor.add_child(prop)
 return anchor

func model(id: String) -> MeshInstance3D:
 if not _meshes.has(id):
  var parts := {}
  match id:
   "sapphire_cluster": _outcrop(parts)
   "ammonite_marker": _marker(parts)
   "field_lantern": _lantern(parts,Vector3.ZERO,0.82)
   "amber_display": _display(parts,"10A",1.0)
   "specimen_crate": _crate(parts)
   "survey_tripod": _tripod(parts)
   "cycad_bed": _cycad(parts)
   "fossil_skull": _skull(parts)
   "petrified_trunk": _trunk(parts)
   "quarry_hoist": _hoist(parts)
   "amber_monolith": _monolith(parts)
   "rib_corridor": _rib_corridor(parts)
   "archive_hall": _hall(parts)
   "dig_bridge": _bridge(parts)
   "rock_foot": _butte(parts)
  _meshes[id] = _mesh(parts,id)
 var prop := MeshInstance3D.new()
 prop.name = id.to_pascal_case()
 prop.mesh = _meshes[id]
 return prop

func _mesh(parts: Dictionary, label: String) -> ArrayMesh:
 var merged := ArrayMesh.new()
 for surface: SurfaceTool in parts.values(): surface.commit(merged)
 merged.resource_name = "Amber Archive " + label
 return merged

func _surface(parts: Dictionary, finish: String, hand_built := false) -> SurfaceTool:
 var key := finish + (" faces" if hand_built else "")
 if not parts.has(key):
  var st := SurfaceTool.new()
  st.begin(Mesh.PRIMITIVE_TRIANGLES)
  st.set_material(_finishes[finish])
  parts[key] = st
 return parts[key]

func _box(parts: Dictionary, finish: String, at: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
 var piece := BoxMesh.new()
 piece.size = size
 _surface(parts,finish).append_from(piece,0,Transform3D(basis,at))

func _rod(parts: Dictionary, finish: String, a: Vector3, b: Vector3, foot: float, crown: float, sides := 7) -> void:
 var piece := CylinderMesh.new()
 piece.height = a.distance_to(b)
 piece.bottom_radius = foot
 piece.top_radius = crown
 piece.radial_segments = sides
 piece.rings = 0
 var basis := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
 _surface(parts,finish).append_from(piece,0,Transform3D(basis,(a+b)*0.5))

func _panel(parts: Dictionary, finish: String, at: Vector3, size: Vector2, basis := Basis.IDENTITY) -> void:
 var pane := QuadMesh.new()
 pane.size = size
 _surface(parts,finish).append_from(pane,0,Transform3D(basis,at))

func _cut_bone(parts: Dictionary, base: Vector3, end: Vector3, radius: float) -> void:
 _rod(parts,"bone",base,end,radius*0.78,radius,10)
 var axis := (end-base).normalized()
 var facing := Basis(Quaternion(Vector3.BACK,axis))
 var center := end+axis*0.002
 var st := _surface(parts,"11B",true)
 for i in 10:
  var a := Vector2.from_angle(-TAU*i/10.0)
  var b := Vector2.from_angle(-TAU*(i+1)/10.0)
  _triangle(st,center,center+facing*Vector3(a.x,a.y,0)*radius,center+facing*Vector3(b.x,b.y,0)*radius,
   Vector2.ONE*0.5,Vector2(a.x,-a.y)*0.5+Vector2.ONE*0.5,Vector2(b.x,-b.y)*0.5+Vector2.ONE*0.5)

func _triangle(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
 var normal := (c-a).cross(b-a).normalized()
 st.set_normal(normal)
 st.set_uv(ua)
 st.add_vertex(a)
 st.set_normal(normal)
 st.set_uv(ub)
 st.add_vertex(b)
 st.set_normal(normal)
 st.set_uv(uc)
 st.add_vertex(c)

func _prism(parts: Dictionary, at: Vector3, height: float, radius: float, lean: Vector3) -> void:
 var foot := PackedVector3Array()
 var shoulder := PackedVector3Array()
 for i in 6:
  var a := TAU*i/6.0 + 0.19
  var radial := Vector3(cos(a),0,sin(a)*0.78) * radius
  foot.append(at + radial)
  shoulder.append(at + Vector3.UP*height*0.77 + lean*0.76 + radial*0.93)
 var peak := at + Vector3.UP*height + lean
 for i in 6:
  var j := (i+1)%6
  var st := _surface(parts,"lapis" if i%3==0 else "sapphire",true)
  _triangle(st,foot[i],foot[j],shoulder[j],Vector2.ZERO,Vector2.RIGHT,Vector2.ONE)
  _triangle(st,foot[i],shoulder[j],shoulder[i],Vector2.ZERO,Vector2.ONE,Vector2.DOWN)
  _triangle(_surface(parts,"tip" if i%3==1 else "sapphire",true),shoulder[i],shoulder[j],peak,Vector2.ZERO,Vector2.RIGHT,Vector2.ONE)

func _outcrop(parts: Dictionary) -> void:
 _rod(parts,"red",Vector3.ZERO,Vector3.UP*0.16,0.60,0.51)
 # A low exposed seam carries the approved 15A albedo below the actual prism silhouettes.
 _box(parts,"red",Vector3(0,0.16,0.06),Vector3(0.85,0.26,0.50))
 _panel(parts,"15A",Vector3(0,0.16,0.312),Vector2(0.83,0.25))
 _prism(parts,Vector3(0.04,0.20,-0.10),1.24,0.205,Vector3(0.11,0,0.04))
 _prism(parts,Vector3(-0.15,0.17,0.03),0.84,0.17,Vector3(-0.28,0,0.04))
 _prism(parts,Vector3(0.24,0.17,0.05),0.59,0.13,Vector3(0.20,0,0.09))
 _prism(parts,Vector3(-0.02,0.18,0.17),0.47,0.12,Vector3(-0.03,0,0.13))

func _marker(parts: Dictionary) -> void:
 _rod(parts,"stone",Vector3.ZERO,Vector3.UP*0.13,0.37,0.32)
 var center := Vector3(0,0.44,0)
 _rod(parts,"limestone",center+Vector3.FORWARD*0.095,center+Vector3.BACK*0.095,0.33,0.34,12)
 for side: int in [-1,1]:
  var foot := Vector3(side*.193,.09,.13)
  _rod(parts,"ochre",foot,foot+Vector3(side*.038,.17,-.036),.048,.033,6)
 # A single ochre band follows the spiral on the limestone face. Raised
 # spines still catch the light along the outer turn.
 var band := _surface(parts,"ochre",true)
 var inner := center+Vector3(.006,0,.106)
 var outer := center+Vector3(.044,0,.106)
 for i in range(1,20):
  var a := i*0.48
  var r := 0.025+0.013*i
  var radial := Vector3(cos(a),sin(a),0)
  var point := center+radial*r+Vector3.BACK*.106
  var next_inner := point-radial*.019
  var next_outer := point+radial*.019
  _triangle(band,inner,next_inner,next_outer,Vector2.ZERO,Vector2.UP,Vector2.ONE)
  _triangle(band,inner,next_outer,outer,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT)
  if i>9 and i%2==0:
   _rod(parts,"ochre",point,point+Vector3(cos(a-0.18),sin(a-0.18),0)*0.050,0.013,0.009,5)
  inner = next_inner
  outer = next_outer

func _lantern(parts: Dictionary, at: Vector3, s: float) -> void:
 _rod(parts,"wood",at,at+Vector3.UP*0.56*s,0.074*s,0.066*s)
 var lamp := at+Vector3.UP*0.57*s
 # The bracket and triangular carrying loop share the survey kit's brass.
 _rod(parts,"brass",lamp-Vector3.UP*.135*s,lamp-Vector3.UP*.068*s,.096*s,.096*s,6)
 for side: float in [-1.0,1.0]:
  _rod(parts,"brass",lamp+Vector3(side*.109,.400,0)*s,lamp+Vector3(0,.555,0)*s,.022*s,.022*s,5)
 _rod(parts,"brass",lamp,lamp+Vector3.UP*0.055*s,0.18*s,0.15*s,6)
 _rod(parts,"amber",lamp+Vector3.UP*0.055*s,lamp+Vector3.UP*0.34*s,0.14*s,0.12*s,6)
 _rod(parts,"wood",lamp+Vector3.UP*0.34*s,lamp+Vector3.UP*0.46*s,0.19*s,0.055*s,6)
 for i in 3:
  var offset := Vector3(cos(i*TAU/3),0,sin(i*TAU/3))*0.14*s
  _rod(parts,"brass",lamp+offset,lamp+offset*0.90+Vector3.UP*0.34*s,0.015*s,0.014*s,5)

func _specimen(parts: Dictionary, id: String, at: Vector3, width: float, height: float, depth: float) -> void:
 # One uninterrupted face per inclusion. The polygon UVs contain the entire fossil.
 var points := PackedVector2Array([Vector2(-0.32,0),Vector2(-0.50,0.18),Vector2(-0.43,0.75),
  Vector2(-0.18,1),Vector2(0.29,0.91),Vector2(0.50,0.61),Vector2(0.46,0.13),Vector2(0.28,0)])
 for i in points.size():
  var a := points[i]
  var b := points[(i+1)%points.size()]
  var front := Vector3.BACK*depth*0.5
  var va := at + Vector3(a.x*width,a.y*height,-a.y*depth*0.31)
  var vb := at + Vector3(b.x*width,b.y*height,-b.y*depth*0.31)
  var center := at+Vector3(0,height*0.5,-depth*0.155)
  var ua := Vector2(a.x+0.5,1.0-a.y)
  var ub := Vector2(b.x+0.5,1.0-b.y)
  _triangle(_surface(parts,id,true),center+front,va+front,vb+front,Vector2(0.5,0.5),ua,ub)
  _triangle(_surface(parts,id,true),center-front,vb-front,va-front,Vector2(0.5,0.5),ub,ua)
  var side := _surface(parts,"amber" if i%3==0 else "resin_side",true)
  _triangle(side,va+front,va-front,vb-front,ua,Vector2.ZERO,ub)
  _triangle(side,va+front,vb-front,vb+front,ua,Vector2.ZERO,ub)

func _display(parts: Dictionary, id: String, s: float) -> void:
 _rod(parts,"stone",Vector3.ZERO,Vector3.UP*0.18*s,0.61*s,0.55*s,8)
 _rod(parts,"limestone",Vector3.UP*0.18*s,Vector3.UP*0.26*s,0.56*s,0.56*s,8)
 _specimen(parts,id,Vector3.UP*0.26*s,0.84*s,1.06*s,0.36*s)

func _crate(parts: Dictionary) -> void:
 _box(parts,"12A",Vector3.UP*0.09,Vector3(1.05,0.18,0.80))
 for side: int in [-1,1]:
  _box(parts,"12A",Vector3(side*0.50,0.25,0),Vector3(0.07,0.34,0.80))
  _box(parts,"wood",Vector3(0,0.20,side*0.37),Vector3(0.98,0.22,0.065))
  for x: float in [-.366,.366]:
   _box(parts,"brass",Vector3(x,.175,side*.404),Vector3(.075,.261,.033))
 _specimen(parts,"10B",Vector3(0.05,0.16,-0.02),0.59,0.56,0.18)
 _cut_bone(parts,Vector3(-0.31,0.20,0.05),Vector3(-0.18,0.32,0.23),0.105)

func _tripod(parts: Dictionary) -> void:
 for i in 3:
  var leg := Vector3(cos(i*TAU/3.0)*0.46,0,sin(i*TAU/3.0)*0.46)
  _rod(parts,"wood",leg,Vector3.UP*0.90,0.047,0.040,6)
  _rod(parts,"brass",leg.lerp(Vector3.UP*.90,.31),Vector3.UP*.385,.025,.018,5)
 _rod(parts,"brass",Vector3.UP*0.85,Vector3.UP*1.03,0.11,0.105)
 _rod(parts,"wood",Vector3(-0.28,1.02,-0.09),Vector3(0.32,1.12,0.08),0.08,0.105)
 _rod(parts,"brass",Vector3(0.26,1.11,0.066),Vector3(0.34,1.123,0.085),0.12,0.12)

func _cycad(parts: Dictionary) -> void:
 _rod(parts,"red",Vector3.ZERO,Vector3.UP*0.09,0.61,0.55,9)
 _panel(parts,"14A",Vector3.UP*0.093,Vector2(0.77,0.67),Basis(Vector3.RIGHT,-PI/2))
 for i in 8:
  var angle := i*TAU/8.0
  var dir := Vector3(cos(angle),0,sin(angle))
  var crosswise := Vector3(-dir.z,0,dir.x)
  var base := Vector3.UP*0.10
  var lift := .49 if i%2==0 else .26
  var tip := base+dir*(.43 if i%2==0 else .56)+Vector3.UP*lift+crosswise*.09
  _rod(parts,"leaf",base,tip,0.024,0.009,5)
  for j in range(1,5):
   var f := j/5.0
   var stem := base.lerp(tip,f)
   var reach := (1.0-f)*0.14+0.055
   for side: int in [-1,1]:
    var st := _surface(parts,"sage" if side==1 else "leaf",true)
    var end := stem+dir*0.12+crosswise*side*reach+Vector3.UP*0.035
    var middle := (stem+end)*0.5 + dir*0.045
    _triangle(st,stem,end,middle,Vector2.ZERO,Vector2.ONE,Vector2.RIGHT)
    _triangle(st,middle,end,stem,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO)

func _skull(parts: Dictionary) -> void:
 _box(parts,"stone",Vector3.UP*0.09,Vector3(1.45,0.18,1.70))
 _box(parts,"limestone",Vector3.UP*0.21,Vector3(1.34,0.08,1.60))
 for z: float in [-0.43,0.49]:
  _rod(parts,"brass",Vector3(0,0.23,z),Vector3(0,0.54,z),0.048,0.048)
 # Open cheek arches form the eye sockets. The two jaws stay apart at the snout.
 for side: int in [-1,1]:
  var x := 0.29*side
  var cheek := Vector3(x,0.88,-0.46)
  var brow := Vector3(x*1.13,1.25,-0.35)
  var nose := Vector3(x*0.62,0.98,0.72)
  var joint := Vector3(x*1.10,0.69,-0.42)
  _rod(parts,"bone",cheek,brow,0.16,0.14)
  _rod(parts,"lit_bone",brow,Vector3(x,1.06,0.12),0.15,0.11)
  _rod(parts,"bone",Vector3(x,1.06,0.12),nose,0.13,0.09)
  _rod(parts,"bone",cheek,Vector3(x,0.80,0.04),0.10,0.09)
  _rod(parts,"bone",Vector3(x,0.80,0.04),Vector3(x,1.06,0.12),0.085,0.10)
  _rod(parts,"bone",joint,Vector3(x*0.59,0.58,0.67),0.095,0.055)
  for j in 5:
   var f := j/5.0
   var gum := Vector3(lerpf(x,x*0.62,f),0.98-0.085*f,0.12+f*0.62)
   _rod(parts,"lit_bone",gum-Vector3.UP*(0.095+0.025*(j%2)),gum,0.008,0.041,5)
 _rod(parts,"bone",Vector3(-0.27,1.14,-0.35),Vector3(0.27,1.14,-0.35),0.16,0.16)
 _rod(parts,"bone",Vector3(-0.18,0.96,0.65),Vector3(0.18,0.96,0.65),0.097,0.097)

func _trunk(parts: Dictionary) -> void:
 # Opposing fractures expose the mineral rings from above as well as end-on.
 var left := Vector3(-.69,.34,-.07)
 var right := Vector3(.74,.32,.12)
 var ends := [PackedVector3Array(),PackedVector3Array()]
 for i in 9:
  var p := Vector2.from_angle(TAU*i/9.0) * (.93 if i in [2,6] else 1.0)
  ends[0].append(Vector3(.79*p.x,p.x,p.y)*.35)
  ends[1].append(Vector3(-.34*p.x,p.x,p.y)*.31)
 for i in 9:
  var j := (i+1)%9
  var bark := _surface(parts,"red" if i in [2,6] else "wood",true)
  var a: Vector3 = left+ends[0][i]
  var b: Vector3 = right+ends[1][i]
  var c: Vector3 = right+ends[1][j]
  var d: Vector3 = left+ends[0][j]
  _triangle(bark,a,b,c,Vector2.ZERO,Vector2.RIGHT,Vector2.ONE)
  _triangle(bark,a,c,d,Vector2.ZERO,Vector2.ONE,Vector2.DOWN)
 _heartwood(parts,left,ends[0])
 ends[1].reverse()
 _heartwood(parts,right,ends[1])
 var fork := Vector3(.39,.91,-.14)
 _rod(parts,"wood",Vector3(.09,.47,.02),fork,.21,.115)
 _rod(parts,"bone",fork,fork+Vector3(.022,.035,-.01),.104,.094)

func _heartwood(parts: Dictionary, center: Vector3, rim: PackedVector3Array) -> void:
 var bands := [0.0,.26,.45,.61,.80,1.0]
 var core := center + rim[2]*.17
 for k in bands.size()-1:
  var st := _surface(parts,["bone","ochre","limestone","red","wood"][k],true)
  for i in rim.size():
   var j := (i+1)%rim.size()
   var a := core.lerp(center+rim[i],bands[k])
   var b := core.lerp(center+rim[i],bands[k+1])
   var c := core.lerp(center+rim[j],bands[k+1])
   _triangle(st,a,b,c,Vector2.ZERO,Vector2.RIGHT,Vector2.ONE)
   if k>0:
    _triangle(st,a,c,core.lerp(center+rim[j],bands[k]),Vector2.ZERO,Vector2.ONE,Vector2.DOWN)

func _hoist(parts: Dictionary) -> void:
 for side: int in [-1,1]:
  var x := side*0.61
  _box(parts,"12A",Vector3(x,0.91,0),Vector3(0.13,1.82,0.16))
  _box(parts,"stone",Vector3(x,0.09,0),Vector3(0.36,0.18,0.58))
  _rod(parts,"wood",Vector3(x,1.27,0),Vector3(x-side*0.43,1.76,0),0.055,0.055,5)
 _box(parts,"12A",Vector3(0,1.82,0),Vector3(1.72,0.15,0.18))
 _rod(parts,"brass",Vector3(0.15,1.71,-0.07),Vector3(0.15,1.71,0.13),0.14,0.14)
 _rod(parts,"cord",Vector3(0.15,0.76,0.08),Vector3(0.15,1.72,0.08),0.023,0.023,5)
 for side: int in [-1,1]:
  _rod(parts,"cord",Vector3(0.15,0.77,0.08),Vector3(0.15+0.35*side,0.39,0.08),0.018,0.018,5)
 _box(parts,"12A",Vector3(0.15,0.31,0.08),Vector3(0.79,0.17,0.52))
 _cut_bone(parts,Vector3(-0.13,0.46,-0.05),Vector3(0.29,0.55,0.20),0.15)

func _monolith(parts: Dictionary) -> void:
 _rod(parts,"stone",Vector3.ZERO,Vector3.UP*.28,1.14,1.02,8)
 _rod(parts,"limestone",Vector3.UP*.28,Vector3.UP*.39,1.04,1.04,8)
 # Fold the two halves of one inclusion over a ridge. The reverse side
 # shows the same insect through the shard, even at the 270 degree serve.
 var edge := [Vector2(.86,-.22),Vector2(.49,.46),Vector2(-.21,.85),Vector2(-.64,.52),
  Vector2(-.86,.22),Vector2(-.49,-.46),Vector2(.21,-.85),Vector2(.64,-.52)]
 var foot := PackedVector3Array()
 var crown := PackedVector3Array()
 var heights := [1.73,2.27,2.01,1.83,1.78,2.32,2.14,1.86]
 for i in edge.size():
  var v := Vector3(edge[i].x,0,edge[i].y)
  foot.append(Vector3(0,.39,0)+v)
  crown.append(Vector3(.14,heights[i],-.12)+v*.84)
 for i in edge.size():
  var j := (i+1)%edge.size()
  var face := i%4
  var amber := _surface(parts,["10A","10A","resin_side","amber"][face],true)
  var u := .94-.44*face
  var v := u-.44
  _triangle(amber,foot[i],foot[j],crown[j],Vector2(u,.97),Vector2(v,.97),Vector2(v,.04))
  _triangle(amber,foot[i],crown[j],crown[i],Vector2(u,.97),Vector2(v,.04),Vector2(u,.04))
  var cap := _surface(parts,"amber" if i%3 else "resin_side",true)
  _triangle(cap,crown[i],crown[j],Vector3(.26,2.68,-.22),Vector2.ZERO,Vector2.RIGHT,Vector2.ONE)
 _prism(parts,Vector3(-0.78,0.08,0.23),0.66,0.15,Vector3(-0.13,0,0.03))
 _lantern(parts,Vector3(0.91,0,0.39),0.83)

func _rib_corridor(parts: Dictionary) -> void:
 # Each rib rises from a separate vertebra and tapers toward the open crown.
 for i in 4:
  var x := (i-1.5)*0.78
  var h := 1.48 + 0.22*sin(i*1.04)
  for side: int in [-1,1]:
   var start := Vector3(x,0.01,side*0.83)
   _rod(parts,"stone",start,start+Vector3.UP*0.21,0.25,0.21)
   var path := PackedVector3Array([start+Vector3.UP*0.13,Vector3(x-0.06,h*0.42,side*0.98),
    Vector3(x+0.03,h*0.78,side*0.76),Vector3(x+0.14,h*0.95,side*0.43),Vector3(x+0.25,h,side*0.08)])
   for j in range(path.size()-1):
    _rod(parts,"bone",path[j],path[j+1],0.17-0.037*j,0.133-0.037*j,7)

func _hall(parts: Dictionary) -> void:
 _box(parts,"stone",Vector3(0,0.11,0.23),Vector3(3.16,0.22,1.89))
 _box(parts,"limestone",Vector3(0,0.29,0.10),Vector3(3.02,0.14,1.78))
 _box(parts,"red",Vector3(0,0.99,-0.17),Vector3(2.90,1.28,1.13))
 _panel(parts,"9A",Vector3(0,1.00,0.405),Vector2(2.83,1.29))
 for x: float in [-1.34,0.0,1.34]:
  _box(parts,"limestone",Vector3(x,0.97,0.62),Vector3(0.18,1.24,0.23))
  _box(parts,"stone",Vector3(x,1.54,0.62),Vector3(0.28,0.14,0.32))
 _box(parts,"limestone",Vector3(0,1.70,0),Vector3(3.16,0.20,1.66))
 _box(parts,"stone",Vector3(0,1.89,-0.04),Vector3(2.50,0.18,1.38))
 _box(parts,"limestone",Vector3(0,2.035,-0.10),Vector3(1.57,0.11,1.14))
 for x: float in [-1.12,1.12]:
  _panel(parts,"13A",Vector3(x,1.20,0.78),Vector2(0.32,0.74))

func _bridge(parts: Dictionary) -> void:
 for i in 15:
  _box(parts,"12A",Vector3((i-7)*0.266,0.09,0),Vector3(0.256,0.15,0.78))
 for side: int in [-1,1]:
  var z := 0.36*side
  _box(parts,"wood",Vector3(0,-0.07,z),Vector3(4.0,0.18,0.10))
  for x: float in [-1.85,0.0,1.85]:
   _rod(parts,"wood",Vector3(x,0.09,z),Vector3(x,0.60,z),0.045,0.038,6)
  _rod(parts,"cord",Vector3(-1.85,0.54,z),Vector3(1.85,0.54,z),0.022,0.022,5)

func bank_x(side: int, z: float) -> float:
 return 1.23*sin(z*0.123)+0.4*cos(z*0.31)+side*(2.55+0.42*cos(z*0.22))

func canyon(reach: float, width: float) -> MeshInstance3D:
 var parts := {}
 var previous := PackedVector3Array()
 var intervals := ceili(reach*1.35)
 var finishes := ["bench","strata","bench","strata","bench","strata","sand","strata","bench","strata","bench","strata","bench"]
 for i in range(intervals+1):
  var z := lerpf(-reach,reach,float(i)/intervals)
  var w := bank_x(-1,z)
  var e := bank_x(1,z)
  var crest := -1.68 + 0.56*sin(z*0.24)+0.23*cos(z*0.57)
  var row := PackedVector3Array([Vector3(-width,crest,z),Vector3(w-10.0,crest,z),
   Vector3(w-8.5,RIM,z),Vector3(w-3.45,RIM,z),Vector3(w-3.06,BENCH,z),
   Vector3(w,BENCH,z),Vector3(w+0.45,BASIN,z),Vector3(e-0.52,BASIN,z),
   Vector3(e,BENCH,z),Vector3(e+3.06,BENCH,z),Vector3(e+3.45,RIM,z),
   Vector3(e+9.1,RIM,z),Vector3(e+10.3,crest+0.35,z),Vector3(width,crest+0.35,z)])
  if i>0:
   for j in finishes.size():
    var finish: String = finishes[j]
    var st := _surface(parts,finish,true)
    var a := previous[j]
    var b := previous[j+1]
    var c := row[j+1]
    var d := row[j]
    _triangle(st,a,b,c,_quarry_uv(a,finish),_quarry_uv(b,finish),_quarry_uv(c,finish))
    _triangle(st,a,c,d,_quarry_uv(a,finish),_quarry_uv(c,finish),_quarry_uv(d,finish))
  previous = row
 var result := MeshInstance3D.new()
 result.mesh = _mesh(parts,"quarry benches")
 return result

func _quarry_uv(vertex: Vector3, finish: String) -> Vector2:
 if finish=="strata": return Vector2(vertex.z/5.2,-vertex.y/1.82)
 return Vector2(vertex.x,vertex.z)/4.3

func _butte(parts: Dictionary) -> void:
 # Taper the long edge foundations into the quarry. UV height is independent of cap width.
 var profile := PackedVector2Array([Vector2(-0.49,-0.30),Vector2(-0.32,-0.49),Vector2(0.31,-0.47),
  Vector2(0.49,-0.27),Vector2(0.47,0.31),Vector2(0.29,0.49),Vector2(-0.34,0.48),Vector2(-0.49,0.23)])
 var radii := [1.32,1.08,1.04,0.91,0.99,0.94]
 var levels := [-1.0,-0.58,-0.55,-0.14,-0.065,0.0]
 for i in profile.size():
  var a := profile[i]
  var b := profile[(i+1)%profile.size()]
  for j in range(levels.size()-1):
   var r0: float = radii[j]
   var r1: float = radii[j+1]
   var y0: float = levels[j]
   var y1: float = levels[j+1]
   var p := Vector3(a.x*r0,y0,a.y*r0)
   var q := Vector3(b.x*r0,y0,b.y*r0)
   var r := Vector3(b.x*r1,y1,b.y*r1)
   var s := Vector3(a.x*r1,y1,a.y*r1)
   var st := _surface(parts,"bench" if j==1 or j==4 else "strata",true)
   var u := i*0.25
   _triangle(st,p,q,r,Vector2(u,-y0*2.7),Vector2(u+0.25,-y0*2.7),Vector2(u+0.25,-y1*2.7))
   _triangle(st,p,r,s,Vector2(u,-y0*2.7),Vector2(u+0.25,-y1*2.7),Vector2(u,-y1*2.7))
  _triangle(_surface(parts,"bench",true),Vector3.ZERO,Vector3(a.x,0,a.y)*0.94,Vector3(b.x,0,b.y)*0.94,
   Vector2.ONE*0.5,a+Vector2.ONE*0.5,b+Vector2.ONE*0.5)
