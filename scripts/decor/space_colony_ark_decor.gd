extends "res://scripts/decor/decor_skin.gd"
const Setting := preload("res://scripts/decor/landmark_setting.gd")
## Orbital docking equipment in authored cell units. A single shared mesh
## per design keeps the small alignment lights part of the assembly.
const POOL := {
 "small": ["hatch_latch","guide_skid","hooded_beacon"],
 "medium": ["service_locker","docking_fork","relay_fin","coolant_stack"],
 "large": ["tracking_array","split_collar","cargo_cradle"],
 "landmark": ["orbital_dock","transfer_gantry","relay_crown"],
}
var _finishes := {}
var _meshes := {}

func _init(warning: ShaderMaterial, guide: ShaderMaterial) -> void:
 skin_id = "space_colony_ark"
 factory = model
 for size: String in POOL:
  pools[size] = {"surface":POOL[size], "edge":POOL[size], "either":POOL[size]}
 _finishes = {"amber":warning, "cyan":guide}
 var colors := {"joint":"273149","hull":"756791","rim":"b0b8d2","shell":"e3e1cd"}
 for id: String in colors:
  var mat := StandardMaterial3D.new()
  mat.resource_name = "ARK " + id
  mat.albedo_color = Color(colors[id])
  mat.roughness = .79
  mat.metallic_specular = .22
  preload("res://scripts/themes/dreamcast_textures.gd").detail(mat,"metal")
  preload("res://scripts/themes/theme_atmosphere.gd").color(mat,"deck_alloy","tint")
  _finishes[id] = mat

func slot_model(slot_type: String, variant: String) -> Node3D:
 if slot_type != "landmark": return super.slot_model(slot_type, variant)
 var prop := model(variant)
 if variant == "relay_crown": return Setting.mount(prop, .82)
 var dock := variant == "orbital_dock"
 var deck := Setting.mount(prop, .80 if dock else .85, _finishes.joint)
 for side: int in [-1,1]:
  var unit := model("docking_fork" if dock else "hooded_beacon")
  Setting.place(deck, unit, .93, Vector3(side*(1.02 if dock else 1.29),.096,0))
 return deck

func model(id: String) -> MeshInstance3D:
 if not _meshes.has(id):
  var parts := {}
  _build(parts,id)
  var mesh := ArrayMesh.new()
  for st: SurfaceTool in parts.values():
   st.index()
   st.commit(mesh)
  mesh.resource_name = "ARK " + id
  _meshes[id] = mesh
 var prop := MeshInstance3D.new()
 prop.name = id.to_pascal_case()
 prop.mesh = _meshes[id]
 return prop

func _face(parts: Dictionary, finish: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
 if not parts.has(finish):
  var surface := SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  surface.set_material(_finishes[finish])
  parts[finish] = surface
 var st: SurfaceTool = parts[finish]
 # Isolate one hooded lamp from the matching two-panel rail strip.
 var uv := Rect2(0,0,1,1)
 if finish == "amber": uv = Rect2(.16,.18,.18,.41)
 if finish == "cyan": uv = Rect2(.11,.49,.28,.19)
 var normal := (c-a).cross(b-a).normalized()
 var corners := [a,b,c,d]
 var coords := [uv.position,Vector2(uv.end.x,uv.position.y),uv.end,Vector2(uv.position.x,uv.end.y)]
 for i in [0,1,2,0,2,3]:
  st.set_normal(normal)
  st.set_uv(coords[i])
  st.add_vertex(corners[i])

func _block(parts: Dictionary, finish: String, at: Vector3, size: Vector3, tilt := 0.0, yaw := 0.0) -> void:
 var axes := Basis(Vector3.UP,yaw) * Basis(Vector3.BACK,tilt)
 var x := axes.x*size.x*.5
 var y := axes.y*size.y*.5
 var z := axes.z*size.z*.5
 # Clip the casting corners. The lamp insets keep their painted bezels.
 if finish not in ["amber","cyan"]:
  var cut := minf(size.x,size.y)*.19
  var dx := axes.x*cut
  var dy := axes.y*cut
  var rim := [at-x+y-dy,at-x+y+dx,at+x+y-dx,at+x+y-dy,
   at+x-y+dy,at+x-y-dx,at-x-y+dx,at-x-y+dy]
  for i in 8:
   var j := (i+1)%8
   _face(parts,finish,rim[i]-z,rim[j]-z,rim[j]+z,rim[i]+z)
  for strip: Array in [[0,1,2,3],[0,3,4,7],[7,4,5,6]]:
   var a: Vector3 = rim[strip[0]]
   var b: Vector3 = rim[strip[1]]
   var c: Vector3 = rim[strip[2]]
   var d: Vector3 = rim[strip[3]]
   _face(parts,finish,a+z,b+z,c+z,d+z)
   _face(parts,finish,d-z,c-z,b-z,a-z)
  return
 for sign_x: int in [-1,1]:
  var r := x*sign_x
  var f := z*sign_x
  _face(parts,finish,at+f-r+y,at+f+r+y,at+f+r-y,at+f-r-y)
  _face(parts,finish,at+r+f+y,at+r-f+y,at+r-f-y,at+r+f-y)
  var h := y*sign_x
  _face(parts,finish,at+h-x-f,at+h+x-f,at+h+x+f,at+h-x+f)

func _foot(parts: Dictionary, width: float, depth: float) -> void:
 _block(parts,"joint",Vector3(0,.05,0),Vector3(width,.10,depth))
 _block(parts,"hull",Vector3(0,.14,0),Vector3(width*.86,.10,depth*.9))

func _fork(parts: Dictionary, at: Vector3, s: float) -> void:
 _block(parts,"joint",at+Vector3.UP*.13*s,Vector3(.58,.26,.27)*s)
 for side: int in [-1,1]:
  _block(parts,"rim",at+Vector3(.28*side,.36,0)*s,Vector3(.14,.52,.24)*s,-side*.39)
  _block(parts,"joint",at+Vector3(.37*side,.63,0)*s,Vector3(.23,.18,.33)*s)
  _block(parts,"amber",at+Vector3(.37*side,.65,0)*s,Vector3(.18,.085,.34)*s)

func _collar(parts: Dictionary, center: Vector3, radius: float, yaw: float) -> void:
 # A chamfered C-section with a dark bore. Leave the top quarter open.
 var frame := Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*radius),center)
 var profile := [Vector2(.66,.16),Vector2(.92,.16),Vector2(1,.09),
  Vector2(1,-.09),Vector2(.92,-.16),Vector2(.66,-.16)]
 var previous: Array[Vector3] = []
 for i in range(-6,7):
  var angle := i*PI/8.0
  var radial := Vector3(sin(angle),-cos(angle),0)
  var section: Array[Vector3] = []
  for p: Vector2 in profile:
   section.append(frame*(radial*p.x+Vector3.BACK*p.y))
  if not previous.is_empty():
   var plate := "hull" if i in [-5,-4,0,1,5,6] else "shell"
   var finishes := [plate,"rim","joint","rim",plate,"joint"]
   for k in profile.size():
    var j := (k+1)%profile.size()
    _face(parts,finishes[k],previous[k],section[k],section[j],previous[j])
  if absi(i)==6:
   var tip := frame*(radial*.83)
   _block(parts,"joint",tip,Vector3(.20,.41,.42)*radius,angle,yaw)
   _block(parts,"amber",tip,Vector3(.14,.27,.43)*radius,angle,yaw)
  previous = section
 _block(parts,"joint",center+Vector3.DOWN*.89*radius,Vector3(.73,.33,.50)*radius,0,yaw)
 _block(parts,"cyan",center+Vector3.DOWN*.88*radius,Vector3(.55,.12,.51)*radius,0,yaw)

func _build(parts: Dictionary, id: String) -> void:
 match id:
  "survey_satellite":
   _block(parts,"shell",Vector3.ZERO,Vector3(.68,.57,.86))
   _block(parts,"hull",Vector3(0,0,.29),Vector3(.75,.63,.24))
   _block(parts,"joint",Vector3(0,.32,0),Vector3(.4,.13,.42))
   _block(parts,"cyan",Vector3(0,.4,0),Vector3(.24,.08,.23))
   for side: int in [-1,1]:
    _block(parts,"rim",Vector3(side*.48,0,0),Vector3(.36,.14,.15))
    _block(parts,"hull",Vector3(side*1.35,0,0),Vector3(1.46,.06,1.05))
    for cell in 3:
     _block(parts,"joint",Vector3(side*(.89+.46*cell),.035,0),Vector3(.41,.028,.97))
  "hatch_latch":
   _block(parts,"joint",Vector3(0,.05,0),Vector3(.46,.10,.27))
   for side: int in [-1,1]:
    _block(parts,"rim",Vector3(.14*side,.13,0),Vector3(.075,.16,.18))
   _block(parts,"shell",Vector3(0,.22,0),Vector3(.36,.07,.17))
   _block(parts,"amber",Vector3(.084,.258,0),Vector3(.09,.018,.13))
  "guide_skid":
   _block(parts,"hull",Vector3(0,.10,0),Vector3(.50,.20,.20))
   _block(parts,"cyan",Vector3(0,.135,0),Vector3(.39,.085,.21))
   _block(parts,"rim",Vector3(-.19,.21,0),Vector3(.13,.12,.23),.38)
   _block(parts,"joint",Vector3(.045,.201,0),Vector3(.27,.025,.135))
   _block(parts,"shell",Vector3(.186,.212,0),Vector3(.088,.064,.23),-.30)
  "hooded_beacon":
   _block(parts,"joint",Vector3(0,.06,0),Vector3(.32,.12,.30))
   _block(parts,"rim",Vector3(0,.23,0),Vector3(.13,.23,.13))
   _block(parts,"amber",Vector3(0,.40,0),Vector3(.25,.15,.25))
   _block(parts,"hull",Vector3(-.026,.509,0),Vector3(.34,.08,.32),.125)
   _block(parts,"rim",Vector3(-.146,.402,0),Vector3(.052,.185,.31))
  "service_locker":
   _foot(parts,.68,.49)
   _block(parts,"shell",Vector3(0,.34,0),Vector3(.50,.33,.40))
   _block(parts,"joint",Vector3(0,.44,0),Vector3(.54,.16,.42))
   _block(parts,"cyan",Vector3(0,.43,0),Vector3(.32,.075,.43))
   _block(parts,"hull",Vector3(0,.55,0),Vector3(.56,.10,.46))
   for side: int in [-1,1]:
    _block(parts,"rim",Vector3(side*.2,.36,.19),Vector3(.054,.39,.083))
   _block(parts,"joint",Vector3(-.08,.61,0),Vector3(.23,.042,.28))
  "docking_fork":
   _foot(parts,.69,.45)
   _fork(parts,Vector3.UP*.18,.88)
  "relay_fin":
   _foot(parts,.52,.47)
   _block(parts,"shell",Vector3(.04,.53,0),Vector3(.24,.81,.19),-.28)
   _block(parts,"joint",Vector3(.14,.85,0),Vector3(.24,.29,.26),-.28)
   _block(parts,"cyan",Vector3(.14,.85,0),Vector3(.19,.08,.27),-.28)
   _block(parts,"rim",Vector3(-.093,.39,0),Vector3(.095,.49,.25),-.28)
  "coolant_stack":
   _foot(parts,.60,.49)
   _block(parts,"joint",Vector3(0,.40,0),Vector3(.28,.50,.29))
   for i in 3:
    _block(parts,"rim",Vector3(0,.26+i*.17,0),Vector3(.58-i*.06,.085,.39))
   # A single bent return line gives the fins a recognizable side profile.
   _block(parts,"shell",Vector3(-.215,.409,.166),Vector3(.076,.48,.074))
   _block(parts,"shell",Vector3(-.128,.655,.166),Vector3(.232,.067,.074))
   _block(parts,"hull",Vector3(-.030,.625,.166),Vector3(.073,.124,.082))
  "tracking_array":
   _foot(parts,.85,.55)
   _block(parts,"joint",Vector3(0,.62,0),Vector3(.25,.89,.24))
   for side: int in [-1,1]:
    _block(parts,"hull",Vector3(.37*side,.85,0),Vector3(.65,.39,.17),side*.37)
    _block(parts,"cyan",Vector3(.37*side,.85,0),Vector3(.46,.09,.18),side*.37)
   _block(parts,"shell",Vector3(0,1.08,0),Vector3(.35,.25,.32),PI/4)
  "split_collar":
   # A low, offset shoe keeps the tips clear of the goal on small islands.
   _block(parts,"hull",Vector3(.06,.046,0),Vector3(.68,.092,.48))
   _collar(parts,Vector3(.16,.405,-.03),.34,-.93)
  "cargo_cradle":
   _foot(parts,1.32,.56)
   _block(parts,"hull",Vector3(0,.34,0),Vector3(.64,.36,.38))
   for side: int in [-1,1]:
    _block(parts,"rim",Vector3(.19*side,.35,0),Vector3(.075,.4,.43))
    _fork(parts,Vector3(.47*side,.18,0),.57)
  "orbital_dock":
   _foot(parts,1.06,1.02)
   var yaw := -1.11
   _collar(parts,Vector3.UP*.82,.69,yaw)
   for side: int in [-1,1]:
    var offset := Basis(Vector3.UP,yaw).x*side
    _block(parts,"rim",offset*.34+Vector3.UP*.31,Vector3(.19,.42,.43),-side*.47,yaw)
    _block(parts,"hull",offset*.49+Vector3.UP*.48,Vector3(.23,.24,.46),-side*.47,yaw)
    _block(parts,"cyan",offset*.49+Vector3.UP*.48,Vector3(.17,.085,.47),-side*.47,yaw)
  "transfer_gantry":
   for side: int in [-1,1]:
    _block(parts,"joint",Vector3(.98*side,.10,0),Vector3(.58,.20,.79))
    _block(parts,"hull",Vector3(.87*side,.78,0),Vector3(.32,1.34,.47),side*.17)
    _block(parts,"shell",Vector3(.77*side,1.31,0),Vector3(.52,.38,.55))
    _block(parts,"amber",Vector3(.77*side,1.31,0),Vector3(.32,.14,.56))
   _block(parts,"joint",Vector3(0,1.54,0),Vector3(2.28,.19,.39))
   _block(parts,"cyan",Vector3(0,1.54,0),Vector3(.81,.13,.40))
  "relay_crown":
   _foot(parts,1.16,1.12)
   _block(parts,"hull",Vector3(0,.51,0),Vector3(.53,.71,.53),0,PI/4)
   for i in 4:
    var angle := i*PI*.5
    var radial := Basis(Vector3.UP,angle).x
    _block(parts,"shell",radial*.53+Vector3.UP*.71,Vector3(.22,1.26,.32),-.43,angle)
    _block(parts,"joint",radial*.79+Vector3.UP*1.26,Vector3(.36,.34,.45),0,angle)
    _block(parts,"cyan",radial*.80+Vector3.UP*1.29,Vector3(.37,.13,.46),0,angle)
   _block(parts,"amber",Vector3(0,1.02,0),Vector3(.38,.39,.38),0,PI/4)
