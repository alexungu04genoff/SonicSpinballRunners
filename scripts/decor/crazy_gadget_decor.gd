extends "res://scripts/decor/decor_skin.gd"
const Setting := preload("res://scripts/decor/landmark_setting.gd")
## Original cell-scale models for the orbital gravity laboratory.
const POOL := {
 "small": ["vector_switch","cross_crate","field_emitter"],
 "medium": ["control_desk","warp_socket","field_cartridge","axis_indicator"],
 "large": ["vector_yoke","elbow_stack","barrier_gate"],
 "landmark": ["gravity_spindle","block_transfer_span","containment_well"],
}
var finishes: Dictionary
var meshes := {}

func _init(palette: Dictionary) -> void:
 skin_id = "crazy_gadget"
 finishes = palette
 for size: String in POOL:
  pools[size] = {}
  for hint: String in ["surface","edge","either"]: pools[size][hint] = POOL[size]
 factory = build_variant
 meshes.box = BoxMesh.new()
 var drum := CylinderMesh.new()
 drum.top_radius = .5
 drum.bottom_radius = .5
 drum.height = 1.0
 # Use one capped drum for pivots and switches so matching finishes instance together.
 drum.radial_segments = 7
 drum.rings = 0
 meshes.drum = drum
 var stripes := SurfaceTool.new()
 stripes.begin(Mesh.PRIMITIVE_TRIANGLES)
 var stripe := QuadMesh.new()
 stripe.size = Vector2(.245,.035)
 for side: int in [-1,1]:
  for angle: float in [-.70,.70]:
   var face := Basis(Vector3.UP, PI if side < 0 else 0.0) * Basis(Vector3.BACK,angle)
   stripes.append_from(stripe,0,Transform3D(face,Vector3(0,.14,side*.15)))
 meshes.stripes = stripes.commit()
 var hoop := TorusMesh.new()
 hoop.inner_radius = .35
 hoop.outer_radius = .50
 hoop.rings = 10
 hoop.ring_segments = 4
 meshes.hoop = hoop

func part(root: Node3D, kind: String, finish: String, at: Vector3, size: Vector3, tilt := Vector3.ZERO) -> MeshInstance3D:
 var piece := MeshInstance3D.new()
 piece.mesh = meshes[kind]
 piece.material_override = finishes[finish]
 piece.rotation = tilt
 piece.scale = size
 piece.position = at
 root.add_child(piece)
 return piece

func slab(root: Node3D, finish: String, at: Vector3, size: Vector3, tilt := Vector3.ZERO) -> void:
 part(root,"box",finish,at,size,tilt)

func disc(root: Node3D, finish: String, at: Vector3, size: Vector3, tilt := Vector3.ZERO) -> void:
 part(root,"drum",finish,at,size,tilt)

func collar(root: Node3D, finish: String, at: Vector3, diameter: float, tilt := Vector3.ZERO) -> void:
 part(root,"hoop",finish,at,Vector3.ONE*diameter,tilt)

func beam(root: Node3D, finish: String, a: Vector3, b: Vector3, width: float, depth: float) -> void:
 var bar := part(root,"box",finish,(a+b)*.5,Vector3(width,a.distance_to(b),depth))
 bar.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func group(root: Node3D, at: Vector3) -> Node3D:
 var g := Node3D.new()
 root.add_child(g)
 g.position = at
 return g

func arrow(root: Node3D, at: Vector3, size: float) -> void:
 var sign_board := group(root,at)
 sign_board.scale = Vector3.ONE*size
 slab(sign_board,"gravity",Vector3.ZERO,Vector3(.80,.86,.20))
 # Raised double-sided arrow remains readable when an authored slot is mirrored.
 for side: int in [-1,1]:
  slab(sign_board,"graphite",Vector3(0,0,side*.102),Vector3(.67,.73,.02))
  var z := side*.126
  slab(sign_board,"green_field",Vector3(0,-.08,z),Vector3(.13,.41,.035))
  for x: int in [-1,1]:
   beam(sign_board,"core",Vector3(x*.22,.05,z),Vector3(0,.27,z),.106,.037)

func cell(root: Node3D, finish: String, at: Vector3, unit: float) -> void:
 slab(root,finish,at,Vector3.ONE*unit*.985)

func emitter(root: Node3D, at: Vector3, scale_factor: float) -> void:
 var base := group(root,at)
 base.scale = Vector3.ONE*scale_factor
 disc(base,"graphite",Vector3(0,.07,0),Vector3(.39,.14,.39))
 disc(base,"alloy",Vector3(0,.17,0),Vector3(.33,.10,.33))
 disc(base,"cell",Vector3(0,.25,0),Vector3(.19,.12,.19))
 collar(base,"ceramic",Vector3(0,.23,0),.34)
 # Insulated clamps split the circular housing into three sectors.
 for i in 3:
  var a := TAU*i/3.0
  slab(base,"graphite",Vector3(.147*cos(a),.228,.147*sin(a)),Vector3(.094,.071,.061),Vector3(0,-a,0))

func tube_mouth(root: Node3D, at: Vector3, size: float) -> void:
 var neck := group(root,at)
 neck.scale = Vector3.ONE*size
 neck.rotation.x = PI*.36
 disc(neck,"graphite",Vector3.ZERO,Vector3(.78,.28,.78))
 collar(neck,"alloy",Vector3(0,.16,0),.88)
 collar(neck,"green_field",Vector3(0,.18,0),.58)
 disc(neck,"graphite",Vector3(0,.155,0),Vector3(.40,.02,.40))

func slot_model(slot_type: String, variant: String) -> Node3D:
 if slot_type != "landmark": return super.slot_model(slot_type, variant)
 var prop := build_variant(variant)
 if variant == "containment_well": return Setting.mount(prop, .96)
 if variant == "gravity_spindle": return Setting.mount(prop, 1.0, finishes.graphite)
 var deck := Setting.mount(prop, .70, finishes.graphite, false, Vector3(0,0,.084))
 for side: int in [-1,1]:
  Setting.place(deck, build_variant("cross_crate"), 1.12, Vector3(side*1.28,.096,0))
 return deck

func build_variant(id: String) -> Node3D:
 var root := Node3D.new()
 root.name = id.to_pascal_case()
 match id:
  "vector_switch":
   disc(root,"alloy",Vector3(0,.035,0),Vector3(.34,.07,.29))
   # A recessed split dial distinguishes the low pivot from the raised arrow.
   var pivot := group(root,Vector3(0,.174,-.015))
   pivot.rotation.x = .55
   disc(pivot,"gravity",Vector3.ZERO,Vector3(.278,.153,.278))
   disc(pivot,"graphite",Vector3.UP*.077,Vector3(.232,.02,.232))
   disc(pivot,"alloy",Vector3.UP*.091,Vector3(.181,.018,.181))
   slab(pivot,"graphite",Vector3.UP*.101,Vector3(.041,.012,.188),Vector3(0,.43,0))
   disc(pivot,"cell",Vector3.UP*.113,Vector3(.061,.019,.061))
   disc(root,"graphite",Vector3(0,.129,-.018),Vector3(.106,.334,.106),Vector3(0,0,PI*.5))
  "cross_crate":
   slab(root,"shell",Vector3(0,.135,0),Vector3(.30,.27,.29))
   slab(root,"graphite",Vector3(0,.271,0),Vector3(.186,.018,.104))
   slab(root,"green",Vector3(0,.286,0),Vector3(.128,.018,.042))
   for side: int in [-1,1]:
    slab(root,"alloy",Vector3(side*.127,.145,0),Vector3(.035,.268,.303))
   part(root,"stripes","green",Vector3.ZERO,Vector3.ONE)
  "field_emitter": emitter(root,Vector3.ZERO,1.0)
  "control_desk":
   slab(root,"graphite",Vector3(0,.09,0),Vector3(.56,.18,.40))
   slab(root,"shell",Vector3(0,.30,-.025),Vector3(.48,.27,.32))
   var panel := group(root,Vector3(0,.47,0))
   panel.rotation.x = -.35
   slab(panel,"gravity",Vector3.ZERO,Vector3(.63,.12,.38))
   slab(panel,"graphite",Vector3(-.06,.07,0),Vector3(.40,.03,.24))
   slab(panel,"green_field",Vector3(-.07,.091,-.018),Vector3(.29,.012,.09))
   slab(panel,"signal",Vector3(.24,.065,.09),Vector3(.075,.03,.08))
   disc(panel,"alloy",Vector3(.22,.072,-.07),Vector3(.094,.042,.094))
   var lever := Vector3(.25,.204,-.07)
   beam(panel,"graphite",Vector3(.22,.082,-.07),lever,.03,.03)
   disc(panel,"yellow",lever,Vector3(.073,.064,.073))
  "warp_socket":
   disc(root,"gravity",Vector3(0,.08,0),Vector3(.59,.16,.50))
   tube_mouth(root,Vector3(0,.30,0),.76)
  "field_cartridge":
   disc(root,"graphite",Vector3(0,.07,0),Vector3(.49,.14,.49))
   disc(root,"cell",Vector3(0,.29,0),Vector3(.30,.31,.30))
   for y: float in [.19,.38]: collar(root,"ceramic",Vector3(0,y,0),.43)
   disc(root,"gravity",Vector3(0,.50,0),Vector3(.45,.14,.45))
   disc(root,"graphite",Vector3(0,.57,0),Vector3(.31,.035,.31))
   for side: int in [-1,1]:
    slab(root,"alloy",Vector3(side*.069,.605,0),Vector3(.044,.075,.119))
  "axis_indicator":
   disc(root,"graphite",Vector3(0,.06,0),Vector3(.43,.12,.42))
   slab(root,"yellow",Vector3(0,.29,0),Vector3(.12,.38,.16))
   arrow(root,Vector3(0,.52,0),.39)
  "vector_yoke":
   slab(root,"shell",Vector3(0,.09,0),Vector3(.95,.18,.63))
   for x: int in [-1,1]:
    beam(root,"gravity",Vector3(x*.39,.15,0),Vector3(x*.28,.83,0),.15,.22)
    disc(root,"yellow",Vector3(x*.41,.74,0),Vector3(.145,.044,.145),Vector3(0,0,PI*.5))
   disc(root,"alloy",Vector3(0,.74,0),Vector3(.22,.80,.22),Vector3(0,0,PI*.5))
   collar(root,"graphite",Vector3(0,.80,0),.66,Vector3(PI*.48,0,0))
   arrow(root,Vector3(0,.80,0),.34)
  "elbow_stack":
   for i in 3: cell(root,"red",Vector3((i-1)*.39,.20,0),.39)
   cell(root,"green",Vector3(.39,.59,0),.39)
   cell(root,"yellow",Vector3(.39,.98,0),.39)
   cell(root,"green",Vector3(-.39,.59,0),.39)
   cell(root,"red",Vector3(-.39,.20,-.39),.39)
   var end_face := Vector3(PI*.5,0,0)
   disc(root,"graphite",Vector3(.39,.20,.20),Vector3(.303,.056,.303),end_face)
   disc(root,"alloy",Vector3(.39,.20,.232),Vector3(.19,.018,.19),end_face)
   disc(root,"graphite",Vector3(.39,.20,.244),Vector3(.112,.014,.112),end_face)
  "barrier_gate":
   for x: int in [-1,1]:
    slab(root,"graphite",Vector3(x*.54,.10,0),Vector3(.32,.20,.69))
    slab(root,"shell",Vector3(x*.54,.53,0),Vector3(.22,.70,.34))
    slab(root,"gravity",Vector3(x*.54,.90,0),Vector3(.28,.16,.39))
   for i in 3: slab(root,"green_field",Vector3(0,.30+i*.22,0),Vector3(.89,.065,.055))
  "gravity_spindle": spindle(root)
  "block_transfer_span": transfer_span(root)
  "containment_well": well(root)
 if id in POOL.large:
  # Source units match the editor's neighboring Big libraries.
  var mount := Node3D.new()
  mount.name = root.name
  mount.add_child(root)
  root.scale = Vector3(1.09,1.22,1.16)
  return mount
 return root

func spindle(root: Node3D) -> void:
 slab(root,"shell",Vector3(0,.105,0),Vector3(2.85,.21,.92))
 for x: int in [-1,1]:
  disc(root,"graphite",Vector3(x*1.03,.22,0),Vector3(.63,.23,.68))
  beam(root,"gravity",Vector3(x*1.09,.28,0),Vector3(x*.65,1.51,0),.24,.39)
  disc(root,"ceramic",Vector3(x*.62,1.39,0),Vector3(.38,.47,.38),Vector3(0,0,PI*.5))
 collar(root,"green",Vector3(0,1.42,0),1.42,Vector3(PI*.5,0,0))
 collar(root,"alloy",Vector3(0,1.42,0),1.09,Vector3(0,0,.33))
 arrow(root,Vector3(0,1.42,0),.66)

func transfer_span(root: Node3D) -> void:
 var unit := .46
 for x: int in [-1,1]:
  slab(root,"graphite",Vector3(x*1.08,.085,0),Vector3(.82,.17,.89))
  for i in 2: cell(root,"red" if x<0 else "blue",Vector3(x*1.08,.40+i*unit,0),unit)
 for i in 5: cell(root,"green" if i<3 else "yellow",Vector3((i-2)*unit,1.28,0),unit)
 cell(root,"green",Vector3(.92,1.74,0),unit)
 cell(root,"green",Vector3(.92,1.74,-unit),unit)
 slab(root,"alloy",Vector3(0,1.00,0),Vector3(2.12,.10,.27))

func well(root: Node3D) -> void:
 disc(root,"graphite",Vector3(0,.12,0),Vector3(1.70,.24,1.70))
 disc(root,"cell",Vector3(0,.24,0),Vector3(1.26,.08,1.26))
 collar(root,"alloy",Vector3(0,.29,0),1.63)
 for i in 4:
  var arm := group(root,Vector3.ZERO)
  arm.rotation.y = TAU*i/4
  beam(arm,"gravity",Vector3(.66,.21,0),Vector3(.58,.87,0),.16,.22)
  slab(arm,"ceramic",Vector3(.52,.9,0),Vector3(.33,.16,.23))
 disc(root,"graphite",Vector3(0,.5,0),Vector3(.37,.47,.37))
 collar(root,"cell_core",Vector3(0,.67,0),.52)
