extends RefCounted
## Act-local shelves and a separate, Zone-owned volcanic archipelago.
const Decor := preload("res://scripts/decor/chaos_island_decor.gd")
const Stone := preload("res://scripts/decor/chaos_island_mesh.gd")
var art: Decor

func _init(library: Decor) -> void:
 art = library

func mesh_node(b: Stone, label: String) -> MeshInstance3D:
 var node := MeshInstance3D.new()
 node.name = label.to_pascal_case()
 node.mesh = b.finish(label)
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return node

func shelf(b: Stone, at: Vector3, radius: Vector2, height: float, seed_value: float, surface := "ash") -> void:
 # A tilted, eroded terrace between two broken strata. Unit origin is its crown.
 var bottom := PackedVector3Array()
 var ledge := PackedVector3Array()
 var rim := PackedVector3Array()
 var crown := PackedVector3Array()
 for i in 12:
  var a := TAU*i/12.
  var chip := 1.+.10*sin(3.*a+seed_value)+.063*cos(5.*a-seed_value)
  var v := Vector3(radius.x*cos(a),0,radius.y*sin(a))*chip
  var fault := sin(a*2.+seed_value)*.08*height
  bottom.append(at+v*1.12+Vector3.UP*(-height+fault))
  ledge.append(at+v*.99+Vector3.UP*(-height*.41+fault))
  rim.append(at+v*1.025+Vector3.UP*(-height*.35+fault))
  crown.append(at+v*.86+Vector3.UP*minf(height*.035,.11)*sin(3.*a+seed_value))
 b.join_rings("basalt",bottom,ledge,at-Vector3.UP*height*.7,Vector3.UP,false)
 b.join_rings("strata",ledge,rim,at-Vector3.UP*height*.4,Vector3.UP,false)
 b.join_rings(surface,rim,crown,at-Vector3.UP*height*.15,Vector3.UP,false)
 for i in crown.size():
  b.triangle(surface,at,crown[i],crown[(i+1)%crown.size()],Vector3.UP,Vector2(.5,.5),Vector2.ZERO,Vector2.ONE)

func pool(b: Stone, at: Vector3, radius: float, seed_value: float) -> void:
 var middle := PackedVector3Array()
 var rim := PackedVector3Array()
 var crust := PackedVector3Array()
 var edge := PackedVector3Array()
 for i in 18:
  var a := TAU*i/18.
  var v := Vector3(cos(a),0,sin(a)*.67)*radius*(1.+.13*sin(3*a+seed_value)+.06*cos(5*a))
  crust.append(at+v*1.08)
  rim.append(at+v*.94+Vector3.UP*.071*radius)
  edge.append(at+v*.80+Vector3.UP*.043*radius)
  middle.append(at+v*(.54+.05*sin(2.*a))+Vector3.UP*.043*radius)
 b.join_rings("sulfur",crust,rim,at,Vector3.UP,false)
 b.join_rings("sinter",rim,edge,at,Vector3.UP,false)
 for i in edge.size():
  var j := (i+1)%edge.size()
  b.face("water",edge[i],edge[j],middle[j],middle[i],Vector3.UP)
  b.triangle("spring_deep",at+Vector3.UP*.043*radius,middle[i],middle[j],Vector3.UP,Vector2(.5,.5),Vector2.ZERO,Vector2.ONE)

func vent_shelf() -> MeshInstance3D:
 var b := Stone.new(art.finishes)
 shelf(b,Vector3.ZERO,Vector2(.85,.56),1.2,0.)
 art.chimneys(b,Vector3.ZERO,1.45)
 return mesh_node(b,"Sulfur outcrop")

func near_group(kind: int) -> MeshInstance3D:
 var b := Stone.new(art.finishes)
 shelf(b,Vector3.ZERO,Vector2(1.16,1.56),1.2,float(kind))
 match kind:
  0:
   pool(b,Vector3(0,.044,.27),.80,1.3)
   art.chimneys(b,Vector3(-.34,.04,-.35),1.45)
   art.chimneys(b,Vector3(.51,.04,.16),.69)
  1:
   art.ribs(b,Vector3(-.05,.05,-.28),1.18)
   b.block("stone",Vector3(.14,.11,.73),Vector3(.73,.18,.38),Basis(Vector3.UP,.27))
  2:
   art.organ(b,Vector3(.09,.03,-.20),1.37)
   b.cylinder("obsidian",Vector3(-.41,.03,.62),Vector3(-.37,.39,.62),.22,.19,6)
  3:
   art.pillar(b,Vector3(-.35,.04,-.36),1.26)
   art.pillar(b,Vector3(.31,.04,.51),.71)
   b.block("ceramic",Vector3(.17,.08,-.13),Vector3(.48,.12,.19),Basis(Vector3.UP,-.53))
 return mesh_node(b,["Geothermal shelf","Collapsed rampart","Cooling fissure","Cable station"][kind])

func volcano(b: Stone, base: Vector3, radius: float, height: float, dormant := false) -> void:
 var rings: Array[PackedVector3Array] = []
 var profile := [Vector2(1.,0),Vector2(.75,.16),Vector2(.61,.26),Vector2(.39,.52),Vector2(.24,.81),Vector2(.17,1.)]
 for section: Vector2 in profile:
  var ring := PackedVector3Array()
  for i in 20:
   var a := TAU*i/20.
   var fluting := 1.+.13*sin(5.*a+.5)+.055*cos(8.*a-section.y)
   var point := Vector3(cos(a)*radius*fluting*section.x, height*section.y, sin(a)*radius*section.x*.87*fluting)
   point.y += sin(3*a+.7)*height*.034
   point.x += height*.091*section.y
   ring.append(base+point)
  rings.append(ring)
 for level in rings.size()-1:
  var lower := rings[level]
  var upper := rings[level+1]
  for i in lower.size():
   var j := (i+1)%lower.size()
   var direction := ((lower[i]+lower[j])*.5-base).slide(Vector3.UP)
   var key := "range" if dormant else ("cone_basalt" if (i+level)%5<3 else "cone_ash")
   b.face(key,lower[i],lower[j],upper[j],upper[i],direction)
   # Two winding lava falls follow the same triangles as the actual mountain.
   if not dormant and i in [3,8] and (i==3 or level<4):
    var lift := direction.normalized()*.06+Vector3.UP*.04
    var u := .36+.18*sin(float(level)*1.8+i)
    var v := .36+.18*sin(float(level+1)*1.8+i)
    var w := .18 if i==3 else .11
    b.face("lava",lower[i].lerp(lower[j],u-w)+lift,lower[i].lerp(lower[j],u+w)+lift,
     upper[i].lerp(upper[j],v+w)+lift,upper[i].lerp(upper[j],v-w)+lift,direction)
    b.face("fire",lower[i].lerp(lower[j],u-.04)+lift*1.16,lower[i].lerp(lower[j],u+.045)+lift*1.16,
     upper[i].lerp(upper[j],v+.04)+lift*1.16,upper[i].lerp(upper[j],v-.036)+lift*1.16,direction)
 var top := base+Vector3(height*.091,height,0)
 b.cylinder("obsidian" if dormant else "lava",top-Vector3.UP*.15,top,radius*.154,radius*.15,16,.86)
 if not dormant: plume(b,top,height*.93)

func plume(b: Stone, at: Vector3, height: float) -> void:
 # Overlapping ash billows widen into the wind. No alpha cards or particles.
 for i in 14:
  var t := (i+1.)/15.
  var center := at+Vector3(t*t*.39,t,.075*sin(t*4.))*height
  var radius := height*(.022+.101*t)
  for j in (2 if i>3 else 1):
   var a := i*2.39+j*PI
   var offset := Vector3(cos(a)*radius*.60,0,sin(a)*radius*.46)
   puff(b,center+offset,radius*(1.15+.12*cos(a)),a)
 var previous := PackedVector3Array()
 for i in 13:
  var t := float(i)/12.
  var center := at+Vector3(t*t*.39,t,.075*sin(t*4.))*height
  var radius := (.022+.070*t+.008*sin(t*23.))*height
  if i>10: radius *= maxf(.04,(12.-i)*.37)
  var ring := PackedVector3Array()
  for j in 12:
   var angle := TAU*j/12.
   var r := radius*(1.+.12*sin(3.*angle+t*11.))
   ring.append(center+Vector3(cos(angle)*r,.15*r*sin(2.*angle+t*8.),sin(angle)*r))
  if not previous.is_empty():
   b.join_rings("smoke" if i<5 else "plume_light",previous,ring,center,Vector3.UP,i==12)
  previous=ring

func puff(b: Stone, center: Vector3, radius: float, phase: float) -> void:
 var last := PackedVector3Array()
 for k in 6:
  var v := PI*k/5.
  var ring := PackedVector3Array()
  for j in 9:
   var a := TAU*j/9.+phase
   var r := radius*maxf(.045,sin(v))*(1.+.12*sin(3.*a+v))
   ring.append(center+Vector3(cos(a)*r,-cos(v)*radius*1.17,sin(a)*r*.90))
  if k>0: b.join_rings("plume_light",last,ring,center,Vector3.UP,false)
  last=ring

func distant_range(b: Stone, z: float, distance_layer: int) -> void:
 var previous := PackedVector3Array()
 for i in 45:
  var x := (i-22)*2.9
  var phase := i*.87+distance_layer*2.41
  var h := 3.6+3.2*sin(phase*.24)+1.8*cos(phase*.52)+3.6*pow(absf(sin(phase*1.21)),5.)
  var foot := Vector3(x,-7.2,z+2.7*sin(phase*.70))
  var ridge := foot+Vector3(.68*sin(phase),h,-5.7-1.6*cos(phase))
  var shoulder := foot.lerp(ridge,.46)+Vector3(.74, .6*sin(phase*1.4),1.2)
  var row := PackedVector3Array([foot,shoulder,ridge])
  if i>0:
   for j in 2:
    var key := "range" if distance_layer==1 or (i+j)%3!=0 else "strata"
    b.face(key,previous[j],row[j],row[j+1],previous[j+1],Vector3(0,.52,1.))
  previous=row

func lava_gully(b: Stone) -> void:
 var previous := PackedVector3Array()
 for i in 48:
  var t := float(i)
  var x := 4.8+1.55*sin(t*.41)+.31*cos(t*1.17)
  var center := Vector3(x,-4.85+.28*cos(t*.27),-5.+t*.96)
  var w := .26+.12*sin(t*.88)
  var row := PackedVector3Array()
  for profile: Vector2 in [Vector2(-1.90,-.65),Vector2(-1.08,.12),Vector2(-w,0.),
    Vector2(-w*.26,.012),Vector2(w*.19,.012),Vector2(w,0.),Vector2(.94,.21),Vector2(1.75,-.53)]:
   row.append(center+Vector3(profile.x,profile.y,0))
  if i>0:
   for j in 7:
    var key: String = ["basalt","ash","lava","fire","lava","strata","basalt"][j]
    if j in [2,3,4] and i%15 in [9,10]: key="obsidian"
    b.face(key,previous[j],previous[j+1],row[j+1],row[j],Vector3.UP)
  previous=row

func skyway(b: Stone, at: Vector3, length: float) -> void:
 # Two hanging spiral piers and a ruined ribbon of rails over the caldera.
 for s: int in [-1,1]:
  var cap := at+Vector3.RIGHT*s*length*.5
  b.cylinder("metal",cap-Vector3.UP*.18,cap,.68,.85,12)
  var last := cap+Vector3.RIGHT*.66
  for i in range(1,23):
   var t := float(i)/22.
   var radius := .66*(1.-t)+.045
   var p := cap+Vector3(cos(t*TAU*2.7)*radius,-1.62*t,sin(t*TAU*2.7)*radius)
   b.beam("metal",last,p,.072,.10)
   last = p
 var last := at-Vector3.RIGHT*length*.5
 for i in range(1,23):
  var t := float(i)/22.
  var p := at+Vector3((t-.5)*length,.52*sin(t*TAU*1.5),.44*sin(t*TAU))
  if i not in [10,11]: b.beam("metal",last,p,.105,.15)
  last=p
 for i in [3,7,13,16]:
  var t := float(i)/22.
  var root := at+Vector3((t-.5)*length,.52*sin(t*TAU*1.5),.44*sin(t*TAU))
  b.beam("silver",root,root-Vector3.UP*(.40+.10*(i%4)),.095,.11)

func build(p: Node3D) -> void:
 var root := Node3D.new()
 root.name = "CalderaArchipelago"
 p.scenery_root.add_child(root)
 var center: Vector3 = p.map_point(p.table_bounds.get_center())
 root.position = center
 var sea := Stone.new(art.finishes)
 sea.block("sea",Vector3(0,-7.2,0),Vector3(170,.25,185),Basis.IDENTITY,1.)
 root.add_child(mesh_node(sea,"Silvery ash sea"))
 var vista := Stone.new(art.finishes)
 distant_range(vista,-49.,1)
 distant_range(vista,-34.,0)
 volcano(vista,Vector3(6.7,-6.8,-3.3),9.2,9.3)
 lava_gully(vista)
 volcano(vista,Vector3(-17,-7.,-17.),14.,8.5,true)
 volcano(vista,Vector3(20,-7.,-34.),18.,10.,true)
 skyway(vista,Vector3(-4.2,1.3,-4.7),5.7)
 root.add_child(mesh_node(vista,"Smoking caldera and airborne viaduct"))
 # Broken shores alternate between cooling columns, causeways and pools.
 for side: int in [-1,1]:
  for i in 8:
   var b := Stone.new(art.finishes)
   var z := -56.+i*12.+side*2.4
   var x := side*(9.4+1.6*sin(i*1.8+side))
   var pos := Vector3(x,-3.3+.66*cos(i+side),z)
   var width := 5.4+.88*cos(i*2.+side)
   shelf(b,pos,Vector2(width,6.6+.78*sin(i*1.73)),4.4,i+side)
   match posmod(i+side,4):
    0:
     pool(b,pos+Vector3(-side*.91,.15,1.19),2.85,.2)
     pool(b,pos+Vector3(side*1.13,.14,-1.85),1.62,.8)
     art.chimneys(b,pos+Vector3(side*.63,.16,-.45),2.6+.81*side)
    1:
     for n in 4:
      var pad := pos+Vector3(sin(n*.56)*1.1,.10,-3.1+n*1.67)
      art.pillar(b,pad,(2.0+.50*sin(n*1.5)))
      if n<2: b.block("stone",pad+Vector3(0,1.93,.75),Vector3(.73,.29,1.92),Basis(Vector3.RIGHT,.12*n))
    2:
     art.organ(b,pos+Vector3(0,.1,.7),2.6)
     art.organ(b,pos+Vector3(-side*1.6,.1,-1.46),1.41+.48*sin(i*1.4))
    3:
     art.ribs(b,pos+Vector3(-side*.6,.1,.46),2.55)
     b.block("weathered",pos+Vector3(side*.6,.28,-1.98),Vector3(2.4,.65,1.2),Basis(Vector3.UP,.23))
   root.add_child(mesh_node(b,"Caldera shore %s %d" % [side,i]))
