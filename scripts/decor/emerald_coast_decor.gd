extends "res://scripts/decor/decor_skin.gd"
const Setting := preload("res://scripts/decor/landmark_setting.gd")
## Shore furniture, limestone and sea life. Dimensions are in authored cell units.
var finishes: Dictionary
const POOL := {
 "small": ["mooring_post", "life_ring", "beach_flag"],
 "medium": ["surfboards", "sunshade", "palm"],
 "large": ["beach_hut", "jetty", "palm"],
 "landmark": ["sea_arch", "jetty", "beach_hut"],
}

func _init(palette: Dictionary) -> void:
 skin_id = "emerald_coast"
 finishes = palette.duplicate()
 var colors := {"ivory":"f8ecd0","coral":"d94d3e","teal":"267d88","wood":"a9784c","rope":"d7ba85","ink":"142432","white":"f4f1db","bark":"ad8058"}
 for key: String in colors:
  var mat := StandardMaterial3D.new()
  mat.albedo_color = Color(colors[key])
  mat.roughness = .9
  mat.cull_mode = BaseMaterial3D.CULL_DISABLED
  finishes[key] = mat
 for size: String in POOL:
  pools[size] = {}
  for hint: String in ["surface","edge","either"]: pools[size][hint] = POOL[size]
 factory = build_variant

func slot_model(slot_type: String, variant: String) -> Node3D:
 if slot_type != "landmark": return super.slot_model(slot_type, variant)
 var prop := build_variant(variant)
 if variant == "beach_hut": return Setting.mount(prop, 1.0, finishes.wood, true)
 if variant == "jetty": return Setting.mount(prop, 1.09)
 var arch := Setting.mount(prop, 1.0)
 for side: int in [-1,1]:
  Setting.place(arch, build_variant("mooring_post"), .85, Vector3(side*1.43,0,.14))
 return arch

func piece(root: Node3D, mesh: Mesh, finish: String, at := Vector3.ZERO) -> MeshInstance3D:
 var part := MeshInstance3D.new()
 part.mesh = mesh
 part.material_override = finishes[finish]
 part.position = at
 root.add_child(part)
 return part

func box(root: Node3D, at: Vector3, size: Vector3, finish: String) -> MeshInstance3D:
 var mesh := BoxMesh.new()
 mesh.size = size
 return piece(root, mesh, finish, at)

func spar(root: Node3D, a: Vector3, b: Vector3, radius: float, end_radius: float, finish: String) -> void:
 var mesh := CylinderMesh.new()
 mesh.radial_segments = 8
 mesh.rings = 0
 mesh.bottom_radius = radius
 mesh.top_radius = end_radius
 mesh.height = a.distance_to(b)
 var part := piece(root, mesh, finish, (a+b)*.5)
 part.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func orb(root: Node3D, at: Vector3, dimensions: Vector3, finish: String) -> MeshInstance3D:
 var mesh := SphereMesh.new()
 mesh.radius = .5
 mesh.height = 1
 mesh.radial_segments = 16
 mesh.rings = 7
 var part := piece(root, mesh, finish, at)
 part.scale = dimensions
 return part

func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, out: Vector3) -> void:
 var normal := (b-a).cross(c-a).normalized()
 var vertices := [a,c,b]
 if normal.dot(out)<0.0:
  normal = -normal
  vertices = [a,b,c]
 for v: Vector3 in vertices:
  surface.set_normal(normal)
  surface.set_uv(Vector2(v.x + v.z*.24, -v.y))
  surface.add_vertex(v)

func artist_surface() -> SurfaceTool:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 return surface

func quad(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
 triangle(s,a,b,c,out)
 triangle(s,a,c,d,out)

func build_variant(id: String) -> Node3D:
 var root := Node3D.new()
 root.name = id.to_pascal_case()
 match id:
  "sea_arch": sea_arch(root)
  "jetty": jetty(root)
  "beach_hut": hut(root)
  "palm": palm(root)
  "sunshade": sunshade(root)
  "surfboards": boards(root)
  "life_ring":
   spar(root,Vector3.ZERO,Vector3.UP*.59,.042,.038,"wood")
   ring(root,Vector3(0,.35,.055),.20)
  "mooring_post": post(root,Vector3.ZERO,.51)
  "beach_flag":
   spar(root,Vector3.ZERO,Vector3.UP*.67,.021,.014,"wood")
   var flag := artist_surface()
   var hem := artist_surface()
   var top := Vector3(.105,.595,.058)
   var bottom := Vector3(.105,.458,.058)
   quad(hem,Vector3(0,.42,0),Vector3(.036,.431,.02),Vector3(.036,.612,.02),Vector3(0,.62,0),Vector3.BACK)
   quad(flag,Vector3(.036,.431,.02),bottom,top,Vector3(.036,.612,.02),Vector3.BACK)
   triangle(flag,top,bottom,Vector3(.30,.516,-.035),Vector3.BACK)
   var cloth := Node3D.new()
   cloth.set_meta("theme_motion",{"kind":"sway","candidate":"C","axis":Vector3.UP,"period":3.9,"amplitude":.34})
   root.add_child(cloth)
   piece(cloth,hem.commit(),"ivory")
   piece(cloth,flag.commit(),"coral")
  "orca": orca(root)
 return root

func sea_arch(root: Node3D) -> void:
 # Each station carries the arch opening, outer rim and both shoreline
 # depths. The tide has cut into opposite sides of the two feet.
 var bore := [Vector2(-.76,-.03),Vector2(-.72,.24),Vector2(-.66,.47),Vector2(-.65,.83),
  Vector2(-.46,1.12),Vector2(-.23,1.21),Vector2(.23,1.16),Vector2(.49,.99),
  Vector2(.63,.77),Vector2(.66,.48),Vector2(.61,.20),Vector2(.75,-.03)]
 var rim := [Vector2(-1.39,-.03),Vector2(-1.38,.26),Vector2(-1.18,.43),Vector2(-1.23,1.15),
  Vector2(-.91,1.68),Vector2(-.51,1.84),Vector2(.19,1.80),Vector2(.42,1.57),
  Vector2(1.02,1.45),Vector2(1.16,.83),Vector2(1.09,.24),Vector2(1.31,-.03)]
 var depths := [Vector2(-.48,.46),Vector2(-.39,.45),Vector2(-.10,.40),Vector2(-.35,.53),
  Vector2(-.47,.37),Vector2(-.37,.32),Vector2(-.38,.48),Vector2(-.46,.44),
  Vector2(-.50,.50),Vector2(-.51,.39),Vector2(-.39,.06),Vector2(-.45,.32)]
 var stone := artist_surface()
 var turf := artist_surface()
 var last: Array[Vector3] = []
 for i in bore.size():
  var a: Vector2 = bore[i]
  var b: Vector2 = rim[i]
  var bevel := b.lerp(a,.19)
  var near_z: float = depths[i].y
  var far_z: float = depths[i].x
  var coast: Array[Vector3] = [
   Vector3(a.x,a.y,near_z-.07),Vector3(bevel.x,bevel.y,near_z),
   Vector3(b.x,b.y,near_z-.09),Vector3(b.x+.03,b.y-.04,far_z+.09),
   Vector3(bevel.x+.06,bevel.y-.04,far_z),Vector3(a.x+.05,a.y-.04,far_z+.04)]
  if i > 0:
   var edge: Vector2 = b - rim[i-1]
   var inner: Vector2 = a - bore[i-1]
   var out := Vector3(-edge.y,edge.x,0).normalized()
   var inside := Vector3(inner.y,-inner.x,0).normalized()
   var normals := [Vector3.BACK,out+Vector3.BACK,out,out+Vector3.FORWARD,Vector3.FORWARD,inside]
   for face in coast.size():
    var next := (face+1)%coast.size()
    var grass := i in range(5,9) and face in [1,2,3]
    quad(turf if grass else stone,last[face],last[next],coast[next],coast[face],normals[face])
  last = coast
 piece(root,stone.commit(),"rock")
 piece(root,turf.commit(),"grass")

func post(root: Node3D, at: Vector3, h: float) -> void:
 spar(root,at,at+Vector3.UP*(h-.026),.082,.074,"wood")
 spar(root,at+Vector3.UP*(h-.026),at+Vector3.UP*h,.074,.060,"bark")
 # Two turns of one rope, with a tucked end facing the viewer.
 var wrap := artist_surface()
 for i in 16:
  var a := TAU*i/8.0
  var b := TAU*(i+1)/8.0
  var p := Vector3(.085*cos(a),h-.148+i*.006,.085*sin(a))
  var q := Vector3(.085*cos(b),h-.148+(i+1)*.006,.085*sin(b))
  quad(wrap,p,q,q+Vector3.UP*.037,p+Vector3.UP*.037,Vector3(cos(a),0,sin(a)))
 piece(root,wrap.commit(),"rope",at)
 spar(root,at+Vector3(.047,h-.104,.067),at+Vector3(-.024,h-.19,.092),.022,.014,"rope")

func jetty(root: Node3D) -> void:
 box(root,Vector3(0,.36,0),Vector3(2.7,.14,.86),"deck")
 for z: float in [-.37,.37]:
  for x: float in [-1.18,0.0,1.18]: post(root,Vector3(x,-.04,z),.75)
  for x: float in [-1.18,0.0]:
   var a := Vector3(x,.62,z)
   var mid := a+Vector3(.59,-.10,0)
   spar(root,a,mid,.019,.019,"rope")
   spar(root,mid,a+Vector3.RIGHT*1.18,.019,.019,"rope")
 ring(root,Vector3(.52,.35,.445),.18)

func ring(root: Node3D, at: Vector3, radius: float) -> void:
 var red := artist_surface()
 var ivory := artist_surface()
 for i in 24:
  for j in 6:
   var q: Array[Vector3] = []
   for ij: Vector2i in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
    var a := TAU*ij.x/24.0
    var b := TAU*ij.y/6.0
    var r := radius*(.78+.22*cos(b))
    q.append(Vector3(r*cos(a),r*sin(a),radius*.22*sin(b)))
   var middle := (q[0]+q[2])*.5
   var radial := Vector3(middle.x,middle.y,0).normalized()*radius*.78
   quad(ivory if i%6<2 else red,q[0],q[1],q[2],q[3],middle-radial)
 piece(root,red.commit(),"coral",at)
 piece(root,ivory.commit(),"ivory",at)

func hut(root: Node3D) -> void:
 for x: float in [-.61,.61]:
  for z: float in [-.34,.34]: post(root,Vector3(x,0,z),.37)
 box(root,Vector3(0,.30,.08),Vector3(1.56,.12,1.12),"deck")
 box(root,Vector3(0,.72,-.08),Vector3(1.27,.75,.76),"hut")
 box(root,Vector3(0,.724,.306),Vector3(.93,.31,.024),"ink")
 box(root,Vector3(0,.555,.38),Vector3(1.04,.055,.22),"wood")
 # Painted gable battens and a ridge cap stay visible from the back.
 spar(root,Vector3(-.79,1.30,-.08),Vector3(.79,1.30,-.08),.047,.047,"ivory")
 for side: float in [-1.0,1.0]:
  box(root,Vector3(side*.488,.722,.326),Vector3(.052,.336,.056),"ivory")
  box(root,Vector3(side*.64,.714,-.07),Vector3(.035,.076,.78),"ivory")
  var roof := box(root,Vector3(0,1.19,-.08+side*.25),Vector3(1.58,.07,.57),"teal")
  roof.rotation.x = side*.37
 for i in 7:
  var x := (i-3)*.201
  var finish := "coral" if i%2==0 else "ivory"
  box(root,Vector3(x,.98,.42),Vector3(.202,.047,.36),finish).rotation.x=.21
  box(root,Vector3(x,.90,.59),Vector3(.202,.10,.035),finish)

func sunshade(root: Node3D) -> void:
 spar(root,Vector3.ZERO,Vector3.UP*1.04,.028,.02,"wood")
 var red := artist_surface()
 var ivory := artist_surface()
 for i in 10:
  var a := Vector3(cos(TAU*i/10),0,sin(TAU*i/10))
  var b := a.rotated(Vector3.UP,-TAU/10)
  var mid := (a+b).normalized()
  var s := red if i%2==0 else ivory
  var top := Vector3.UP*1.13
  var a1 := a*.31+Vector3.UP*1.01
  var b1 := b*.31+Vector3.UP*1.01
  var a2 := a*.56+Vector3.UP*.85
  var b2 := b*.56+Vector3.UP*.85
  triangle(s,top,a1,b1,Vector3.UP)
  quad(s,a1,a2,b2,b1,Vector3.UP)
  triangle(s,a2,mid*.54+Vector3.UP*.78,b2,mid)
 piece(root,red.commit(),"coral")
 piece(root,ivory.commit(),"ivory")

func boards(root: Node3D) -> void:
 box(root,Vector3(0,.10,0),Vector3(.72,.10,.36),"wood")
 for i in 2:
  var rack := Node3D.new()
  root.add_child(rack)
  rack.position=Vector3((i-.5)*.30,.12,-.04*i)
  rack.rotation=Vector3(-.16,0,(i-.5)*.30)
  var finish := "coral" if i==0 else "teal"
  # The rail catches the light along the board. Both stripes sit on the flat deck.
  var board := artist_surface()
  var center := Vector3(0,.54,0)
  for j in 12:
   var a := TAU*j/12.
   var b := TAU*(j+1)/12.
   var u := Vector3(.145*sin(a),.565*cos(a),0)
   var v := Vector3(.145*sin(b),.565*cos(b),0)
   for face: Vector3 in [Vector3.BACK,Vector3.FORWARD]:
    var top := center+face*.045
    triangle(board,top,top+u*.88,top+v*.88,face)
    quad(board,center+u,center+v,top+v*.88,top+u*.88,face)
  board.index()
  piece(rack,board.commit(),finish)
  var stripes := artist_surface()
  for stripe: Vector3 in [Vector3(0,.024,.45),Vector3(.048,.009,.38)]:
   var lo := center+Vector3(stripe.x-stripe.y,-stripe.z,.046)
   var across := Vector3.RIGHT*stripe.y*2.
   var up := Vector3.UP*stripe.z*2.
   quad(stripes,lo,lo+across,lo+across+up,lo+up,Vector3.BACK)
  piece(rack,stripes.commit(),"ivory")
  var fin := artist_surface()
  triangle(fin,Vector3(0,.12,-.031),Vector3(0,.309,-.041),Vector3(.024,.166,-.147),Vector3.RIGHT)
  piece(rack,fin.commit(),"ivory")

func palm(root: Node3D) -> void:
 var base := Vector3.ZERO
 for i in 7:
  var t := float(i+1)/7
  var tip := Vector3(.47*t*t,1.65*t,.10*t)
  spar(root,base,tip,.091-.036*t,.077-.031*t,"bark")
  base=tip
 var leaves := artist_surface()
 for i in 9:
  var a := TAU*i/9+.15*sin(i*2.1)
  var radial := Vector3(cos(a),0,sin(a))
  var side := Vector3(-radial.z,0,radial.x)
  var length := .94+.22*sin(i*4.2)
  var previous: Array[Vector3] = []
  for j in 11:
   var t := j/10.0
   var rib := radial*length*t+Vector3.UP*((.89+.24*sin(i))*t-1.16*t*t)
   var width := (.025+.14*pow(sin(PI*t),.72))*(.76 if j%2==0 else 1.0)
   if j==10: width=.002
   var margin := rib+radial*width*.55-Vector3.UP*width*.42
   var row: Array[Vector3]=[margin-side*width,rib,margin+side*width]
   if not previous.is_empty():
    for face in 2: quad(leaves,previous[face],previous[face+1],row[face+1],row[face],Vector3.UP)
   previous=row
 var crown := piece(root,leaves.commit(),"frond",base)
 crown.set_meta("theme_motion",{"kind":"sway","candidate":"C","axis":Vector3.BACK,"period":5.74,"amplitude":.075,"phase":.6})

func orca(root: Node3D) -> void:
 var whale := Node3D.new()
 root.add_child(whale)
 whale.rotation=Vector3(-.50,0,.79)
 whale.position.y=1.03
 # Tapered longitudinal stations establish the melon, thick saddle and narrow tail stock.
 var xs := [-1.39,-1.04,-.72,-.28,.19,.58,.92,1.13,1.21]
 var widths := [.06,.11,.245,.35,.38,.33,.26,.14,.025]
 var heights := [.08,.14,.245,.35,.38,.35,.26,.14,.03]
 var bib_edge := [2.96,2.90,2.62,1.96,2.24,2.13,1.80,1.58,1.52]
 var dark := artist_surface()
 var belly := artist_surface()
 for i in xs.size()-1:
  for j in 16:
   var q: Array[Vector3] = []
   for ij: Vector2i in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
    var half_ring := mini(ij.y,16-ij.y)
    var boundary: float = bib_edge[ij.x]
    var t := lerpf(0,boundary,half_ring/6.0) if half_ring<=6 else lerpf(boundary,PI,(half_ring-6)/2.0)
    if ij.y>8: t=TAU-t
    q.append(Vector3(xs[ij.x],cos(t)*float(heights[ij.x]),sin(t)*float(widths[ij.x])))
   var avg := (q[0]+q[2])*.5
   var white := j in range(6,10)
   quad(belly if white else dark,q[0],q[1],q[2],q[3],Vector3(0,avg.y,avg.z))
 # Thin fins fold around a central ridge so their silhouettes work from the player camera.
 fin(dark,Vector3(-.38,.28,0),Vector3(.13,.35,0),Vector3(-.34,.96,-.035),Vector3(-.08,.44,.061))
 for side: float in [-1.0,1.0]:
  var flipper := [Vector3(.47,-.13,.27*side),Vector3(.39,-.24,.52*side),
   Vector3(.18,-.38,.74*side),Vector3(.044,-.40,.78*side),
   Vector3(-.026,-.36,.72*side),Vector3(.065,-.20,.45*side),Vector3(.13,-.07,.32*side)]
  var crest := Vector3(.20,-.20,.50*side)
  for k in flipper.size():
   triangle(dark,flipper[k],flipper[(k+1)%flipper.size()],crest,Vector3.UP)
  var tail_root := Vector3(-1.12,.045,0)
  var notch := Vector3(-1.44,.012,.035*side)
  var elbow := Vector3(-1.44,.09*side,.39*side)
  var tip := Vector3(-1.63,.19*side,.66*side)
  var leading := Vector3(-1.25,.075*side,.34*side)
  quad(dark,tail_root,leading,elbow,notch,Vector3.UP)
  triangle(dark,leading,tip,elbow,Vector3.UP)
  var eye := orb(whale,Vector3(.64,.085,.292*side),Vector3(.34,.14,.08),"white")
  eye.rotation.z=.14
  eye.rotation.y=side*.22
 var body := dark.commit()
 body.resource_name = "Emerald Coast Orca"
 piece(whale,body,"ink")
 piece(whale,belly.commit(),"white")

func fin(s: SurfaceTool,a: Vector3,b: Vector3,tip: Vector3,ridge: Vector3) -> void:
 var n := (b-a).cross(tip-a).normalized()
 triangle(s,a,b,ridge,n)
 triangle(s,b,tip,ridge,n)
 triangle(s,tip,a,ridge,n)
 triangle(s,a,b,tip,-n)
