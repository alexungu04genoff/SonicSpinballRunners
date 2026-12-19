extends "res://scripts/decor/decor_skin.gd"
const Setting := preload("res://scripts/decor/landmark_setting.gd")
## Collisionless glassworks. Repeated stations share one mesh per design.
const ART := "res://assets/textures/prism_foundry/"
var _finishes := {}
var _meshes := {}

func _init() -> void:
 skin_id = "prism_foundry"
 # Landmark indices 0 and 1 are the shared upright and span roles used by Auto.
 var choices := {
  "small": ["lens", "crucible", "cullet_bin"],
  "medium": ["blowing_bench", "cooling_basin", "inspection_lantern", "pipe_junction"],
  "large": ["furnace", "ribbon_bridge", "crucible_hoist"],
  "landmark": ["glasshouse", "cooling_aqueduct", "annealing_tower"],
 }
 for size: String in choices:
  pools[size] = {"surface": choices[size], "edge": choices[size], "either": choices[size]}
 factory = model
 for id: String in ["3B", "9A", "10B", "11A", "12A", "13A"]:
  var mat := StandardMaterial3D.new()
  mat.resource_name = "Prism Foundry " + id
  mat.albedo_texture = preload("res://scripts/themes/dreamcast_textures.gd").texture(ART + id + ".png")
  mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  mat.roughness = 0.72
  if id in ["11A", "12A"]:
   mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
   mat.cull_mode = BaseMaterial3D.CULL_DISABLED
  _finishes[id] = mat
 for entry: Array in [["stone", "586880"], ["copper", "ba784b"], ["brass", "da9b52"],
   ["teal", "43a4b2"], ["opal", "88c9c4"], ["violet", "9684c4"],
   ["iron", "37475b"], ["amber", "ffb95b"], ["patina", "528e94"]]:
  var mat := StandardMaterial3D.new()
  mat.albedo_color = Color(entry[1])
  mat.roughness = 0.72
  _finishes[entry[0]] = mat
 var palette := preload("res://scripts/themes/theme_atmosphere.gd")
 palette.color(_finishes.teal, "cool_glass")
 palette.color(_finishes.violet, "ribbon_glass")
 palette.color(_finishes.amber, "molten_glass")
 for id: String in ["iron","copper","brass"]:
  palette.color(_finishes[id], "foundry_metal", "tint")
 for id: String in ["10B","11A","12A"]:
  _finishes[id].set_meta("atmosphere_hue", "neon")
  _finishes[id].set_meta("atmosphere_decor_group", "neon")
 for entry: Array in [["quay","1B","9b94a0",0.47],["abutment","3B","797783",0.54]]:
  var stone := StandardMaterial3D.new()
  stone.albedo_texture = preload("res://scripts/themes/dreamcast_textures.gd").texture(ART + entry[1] + ".png")
  stone.albedo_color = Color(entry[2])
  stone.uv1_triplanar = true
  stone.uv1_world_triplanar = true
  stone.uv1_scale = Vector3.ONE * float(entry[3])
  stone.set_meta("atmosphere_hue","background")
  _finishes[entry[0]] = stone
 var canal := ShaderMaterial.new()
 canal.shader = preload("res://scripts/themes/prism_canal.gdshader")
 canal.set_shader_parameter("cooling_glass",_finishes["10B"].albedo_texture)
 canal.set_meta("atmosphere_hue","background")
 _finishes["canal"] = canal
 for id: String in ["hot_quay","cold_quay"]:
  var dock := ShaderMaterial.new()
  dock.shader = preload("res://scripts/themes/prism_quays.gdshader")
  dock.set_shader_parameter("flagstones",_finishes["quay"].albedo_texture)
  dock.set_shader_parameter("furnace_bank",id == "hot_quay")
  dock.set_meta("atmosphere_hue","background")
  _finishes[id] = dock

func slot_model(slot_type: String, variant: String) -> Node3D:
 if slot_type == "landmark":
  if variant == "annealing_tower": return Setting.mount(model(variant), .72, _finishes.iron, true)
  if variant == "cooling_aqueduct": return Setting.mount(model(variant), .72, _finishes.stone)
  var yard := Setting.mount(model(variant), .50, _finishes.iron)
  for side: int in [-1,1]:
   Setting.place(yard, model("crucible"), .38, Vector3(side*1.22,.096,0))
  return yard
 var anchor := Node3D.new()
 var prop := model(variant)
 prop.scale *= float({"small": 0.38, "medium": 0.52, "large": 0.60}.get(slot_type, 1.0))
 anchor.add_child(prop)
 return anchor

func model(id: String) -> MeshInstance3D:
 if not _meshes.has(id):
  var parts := {}
  match id:
   "crucible": _crucible(parts, Vector3.ZERO, 0.82)
   "lens": _lens(parts)
   "cooling_basin": _basin(parts)
   "ribbon_bridge": _bridge(parts)
   "furnace": _furnace(parts)
   "glasshouse": _glasshouse(parts)
   "cullet_bin": _cullet_bin(parts)
   "inspection_lantern": _inspection_lantern(parts)
   "pipe_junction": _pipe_junction(parts)
   "blowing_bench": _blowing_bench(parts)
   "crucible_hoist": _crucible_hoist(parts)
   "cooling_aqueduct": _cooling_aqueduct(parts)
   "annealing_tower": _annealing_tower(parts)
   "casting_hall": _casting_hall(parts)
   "drawing_mill": _drawing_mill(parts)
   "spillway": _spillway(parts)
   "prism_span": _prism_span(parts)
   "quay_foot":
    _block(parts,"quay",Vector3(0,-0.018,0),Vector3(1,0.036,1))
    for side: int in [-1,1]:
     var z := side*0.30
     _block(parts,"abutment",Vector3(0,-0.54,z),Vector3(0.47,0.92,0.22))
     _block(parts,"copper",Vector3(0,-0.09,z),Vector3(0.67,0.045,0.30))
     _block(parts,"quay",Vector3(0,-0.054,z),Vector3(0.76,0.056,0.40))
  var merged := ArrayMesh.new()
  for surface: SurfaceTool in parts.values(): surface.commit(merged)
  merged.resource_name = "Prism Foundry " + id
  _meshes[id] = merged
 var prop := MeshInstance3D.new()
 prop.name = id.to_pascal_case()
 prop.mesh = _meshes[id]
 return prop

func _surface(parts: Dictionary, finish: String) -> SurfaceTool:
 if not parts.has(finish):
  var surface := SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  surface.set_material(_finishes[finish])
  parts[finish] = surface
 return parts[finish]

func _part(parts: Dictionary, finish: String, primitive: PrimitiveMesh, at: Vector3, basis := Basis.IDENTITY) -> void:
 _surface(parts, finish).append_from(primitive, 0, Transform3D(basis, at))

func _block(parts: Dictionary, finish: String, at: Vector3, size: Vector3) -> void:
 var mesh := BoxMesh.new()
 mesh.size = size
 _part(parts, finish, mesh, at)

func _drum(parts: Dictionary, finish: String, at: Vector3, bottom: float, top: float, height: float) -> void:
 var drum := CylinderMesh.new()
 drum.radial_segments = 8 if maxf(bottom, top) < .30 else 12
 drum.rings = 0
 drum.bottom_radius = bottom
 drum.top_radius = top
 drum.height = height
 _part(parts, finish, drum, at)

func _panel(parts: Dictionary, finish: String, at: Vector3, size: Vector2, basis := Basis.IDENTITY) -> void:
 var pane := QuadMesh.new()
 pane.size = size
 _part(parts, finish, pane, at, basis)

func _rod(parts: Dictionary, finish: String, a: Vector3, b: Vector3, r0: float, r1: float, sides := 8) -> void:
 var pipe := CylinderMesh.new()
 pipe.radial_segments = sides
 pipe.rings = 0
 pipe.height = a.distance_to(b)
 pipe.bottom_radius = r0
 pipe.top_radius = r1
 _part(parts, finish, pipe, (a + b) * 0.5, Basis(Quaternion(Vector3.UP, (b - a).normalized())))

const WEST_QUAY := -4.35
const EAST_QUAY := -4.72
const WATERLINE := -6.05

func bank_x(side: int, z: float) -> float:
 var bend := 1.60 * sin(z * 0.14) + 0.47 * cos(z * 0.32)
 return bend + side * (2.70 + 0.50 * cos(z * 0.21))

func canal_district(reach: float, width: float) -> MeshInstance3D:
 var parts := {}
 var previous := PackedVector3Array()
 var intervals := ceili(reach * 2.0)
 var finishes := ["hot_quay","copper","abutment","canal","abutment","copper","cold_quay"]
 for i in range(intervals+1):
  var z := lerpf(-reach,reach,float(i)/intervals)
  var west := bank_x(-1,z)
  var east := bank_x(1,z)
  var row := PackedVector3Array([Vector3(-width,WEST_QUAY,z),Vector3(west-0.18,WEST_QUAY,z),
   Vector3(west,WEST_QUAY-0.11,z),Vector3(west,WATERLINE,z),Vector3(east,WATERLINE,z),
   Vector3(east,EAST_QUAY-0.11,z),Vector3(east+0.18,EAST_QUAY,z),Vector3(width,EAST_QUAY,z)])
  if i > 0:
   for j in finishes.size():
    var surface := _surface(parts,finishes[j])
    var normal := (row[j]-previous[j]).cross(previous[j+1]-previous[j]).normalized()
    for corner: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
     surface.set_normal(normal)
     var profile := previous if corner.y == 0 else row
     var vertex := profile[j+corner.x]
     var across := float(corner.x)
     if j == 0: across = profile[2].x-vertex.x
     if j == 6: across = vertex.x-profile[5].x
     surface.set_uv(Vector2(across,vertex.z))
     surface.add_vertex(vertex)
  previous = row
 var mesh := ArrayMesh.new()
 for surface: SurfaceTool in parts.values(): surface.commit(mesh)
 mesh.resource_name = "Prism Foundry cooling canal and quays"
 var node := MeshInstance3D.new()
 node.mesh = mesh
 return node

func _casting_hall(parts: Dictionary) -> void:
 # The copper melting vessel, feed pipe and open pot share one masonry foundation.
 _block(parts,"abutment",Vector3(0,0.42,0),Vector3(3.55,0.84,3.8))
 _block(parts,"quay",Vector3(0,0.88,0),Vector3(3.68,0.12,3.93))
 var kiln := Vector3(-0.43,0.94,-0.56)
 _drum(parts,"iron",kiln+Vector3.UP*0.68,1.14,1.08,1.36)
 _drum(parts,"copper",kiln+Vector3.UP*1.63,1.14,0.54,0.54)
 _drum(parts,"abutment",kiln+Vector3.UP*2.35,0.48,0.39,0.92)
 _drum(parts,"brass",kiln+Vector3.UP*2.84,0.51,0.51,0.13)
 _drum(parts,"iron",kiln+Vector3.UP*2.92,0.39,0.39,0.04)
 for i in 8:
  var radial := Vector3(cos(TAU*i/8),0,sin(TAU*i/8))
  _rod(parts,"copper",kiln+radial*1.12+Vector3.UP*0.13,kiln+radial*1.08+Vector3.UP*1.32,0.054,0.068)
 var pot := Vector3(0.61,0.94,1.02)
 _crucible(parts,pot,1.48)
 var outlet := pot+Vector3.UP*1.42
 _rod(parts,"copper",kiln+Vector3.UP*1.45,outlet,0.135,0.18)
 _rod(parts,"amber",outlet,pot+Vector3.UP*0.99,0.077,0.105)

func _spillway(parts: Dictionary) -> void:
 # The last lip projects past the quay wall; the glass-blue fall reaches the canal.
 for i in 3:
  var x := 1.63-i*0.76
  var h := 0.83-i*0.24
  _block(parts,"abutment",Vector3(x,h*0.5,0),Vector3(0.77,h,1.18))
  _panel(parts,"10B",Vector3(x,h+0.012,0),Vector2(0.76,1.02),Basis(Vector3.RIGHT,-PI*0.5))
  for side: int in [-1,1]:
   _block(parts,"copper",Vector3(x,h+0.06,side*0.55),Vector3(0.78,0.13,0.095))
  var drop := 0.24 if i < 2 else h+EAST_QUAY-WATERLINE
  _panel(parts,"10B",Vector3(x-0.385,h-drop*0.5,0),Vector2(1.02,drop),Basis(Vector3.UP,-PI*0.5))
 _rod(parts,"patina",Vector3(2.07,0.98,0),Vector3(1.81,0.98,0),0.32,0.32)

func _drawing_mill(parts: Dictionary) -> void:
 # The glass sheet exits two copper rollers and fans onto a sloping cooling table.
 _block(parts,"abutment",Vector3.UP*0.31,Vector3(2.8,0.62,3.8))
 _block(parts,"quay",Vector3.UP*0.65,Vector3(2.91,0.09,3.92))
 for side: int in [-1,1]:
  var x := side*1.03
  _block(parts,"iron",Vector3(x,1.25,-0.82),Vector3(0.25,1.16,0.56))
  _drum(parts,"copper",Vector3(x,1.87,-0.82),0.23,0.23,0.12)
 for h: float in [1.12,1.57]:
  _rod(parts,"copper",Vector3(-1.16,h,-0.82),Vector3(1.16,h,-0.82),0.205,0.205,12)
  for side: int in [-1,1]:
   _rod(parts,"brass",Vector3(side*0.82,h,-0.82),Vector3(side*0.94,h,-0.82),0.235,0.235)
 var start := Vector3(0,1.34,-0.78)
 var end := Vector3(0,0.81,1.65)
 var axis := (end-start).normalized()
 var frame := Basis(Vector3.RIGHT,-axis,Vector3.RIGHT.cross(-axis))
 _panel(parts,"12A",(start+end)*0.5,Vector2(1.76,start.distance_to(end)),frame)
 for side: int in [-1,1]:
  _rod(parts,"patina",start+Vector3.RIGHT*side*0.98,end+Vector3.RIGHT*side*0.98,0.058,0.058)

func _prism_span(parts: Dictionary) -> void:
 # A ribbed ribbon of coloured glass rises between the two quay sockets.
 var strips := ["teal","violet","opal"]
 var previous := PackedVector3Array()
 for i in 13:
  var t := i/12.0
  var lift := sin(PI*t)
  var center := Vector3(lerpf(-3,3,t),0.72+2.25*lift,0.37*sin(TAU*t))
  var across := Vector3(0,0.55*cos(PI*t),1.16)
  var row := PackedVector3Array()
  for j in 4: row.append(center+across*(j/3.0-0.5))
  if i > 0:
   for j in 3:
    var vertices := PackedVector3Array([previous[j],row[j],row[j+1],previous[j],row[j+1],previous[j+1]])
    var surface := _surface(parts,strips[j])
    var normal := (row[j+1]-previous[j]).cross(row[j]-previous[j]).normalized()
    for v: Vector3 in vertices:
     surface.set_normal(normal)
     surface.set_uv(Vector2.ZERO)
     surface.add_vertex(v)
   for edge: int in [0,3]:
    _rod(parts,"brass",previous[edge],row[edge],0.045,0.045,6)
  if i%3 == 0: _rod(parts,"copper",row[0],row[3],0.036,0.036,6)
  previous = row
 for side: int in [-1,1]:
  var x := side*3.0
  _block(parts,"abutment",Vector3(x,0.32,0),Vector3(0.68,0.68,1.13))
  _block(parts,"copper",Vector3(x,0.68,0),Vector3(0.76,0.12,1.18))

func _cullet_bin(parts: Dictionary) -> void:
 _block(parts, "iron", Vector3.UP * 0.18, Vector3(0.98, 0.36, 0.66))
 for side: int in [-1, 1]:
  _block(parts, "copper", Vector3(0, 0.34, side * 0.32), Vector3(1.02, 0.09, 0.07))
  _block(parts, "copper", Vector3(side * 0.48, 0.34, 0), Vector3(0.07, 0.09, 0.69))
  _block(parts, "brass", Vector3(side*.31,.18,0), Vector3(.075,.36,.70))
 var shards := [
  [Vector3(-0.31, 0.30, 0.08), Vector3(-0.43, 0.74, 0.12), "teal"],
  [Vector3(-0.09, 0.29, -0.02), Vector3(-0.15, 0.94, -0.04), "opal"],
  [Vector3(0.11, 0.30, 0.10), Vector3(0.32, 0.71, 0.19), "violet"],
  [Vector3(0.24, 0.29, -0.13), Vector3(0.37, 0.76, -0.20), "teal"]]
 for shard: Array in shards:
  var shoulder: Vector3 = shard[0].lerp(shard[1], 0.68)
  _rod(parts, shard[2], shard[0], shoulder, 0.10, 0.145, 5)
  _rod(parts, shard[2], shoulder, shard[1], 0.145, 0.0, 5)

func _inspection_lantern(parts: Dictionary) -> void:
 _drum(parts, "iron", Vector3.UP * 0.08, 0.32, 0.28, 0.16)
 _drum(parts, "copper", Vector3.UP * 0.36, 0.15, 0.10, 0.43)
 _drum(parts, "brass", Vector3.UP * 0.60, 0.15, 0.42, 0.15)
 _rod(parts, "opal", Vector3.UP * 0.66, Vector3.UP * 1.16, 0.32, 0.38, 6)
 for i in 6:
  var radial := Vector3(cos(TAU * i / 6), 0, sin(TAU * i / 6))
  _rod(parts, "copper", radial * 0.33 + Vector3.UP * 0.66, radial * 0.39 + Vector3.UP * 1.16, 0.027, 0.031, 5)
 _panel(parts, "11A", Vector3(0, 0.94, 0.34), Vector2(0.52, 0.46))
 _drum(parts, "brass", Vector3.UP * 1.18, 0.43, 0.43, 0.08)
 _drum(parts, "copper", Vector3.UP * 1.31, 0.43, 0.07, 0.19)
 _drum(parts, "brass", Vector3.UP * 1.42, 0.065, 0.03, 0.09)

func _pipe_junction(parts: Dictionary) -> void:
 _drum(parts, "stone", Vector3.UP * 0.11, 0.46, 0.40, 0.22)
 var hub := Vector3.UP * 0.55
 _drum(parts, "copper", Vector3.UP * 0.43, 0.29, 0.30, 0.44)
 for axis: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.UP, Vector3.BACK]:
  var end := hub + axis * (0.57 if axis == Vector3.UP else 0.74)
  _rod(parts, "teal", hub, end, 0.19, 0.19)
  for band: float in [0.42, 0.94]:
   var collar := hub.lerp(end, band)
   _rod(parts, "brass", collar - axis * 0.039, collar + axis * 0.039, 0.245, 0.245)
  _rod(parts, "iron", end, end + axis * 0.02, 0.16, 0.16)
 # A pressure dial on the upward branch faces the overhead camera.
 var gauge := hub + Vector3.UP * .596
 _drum(parts,"opal",gauge,.137,.137,.024)
 _rod(parts,"iron",gauge+Vector3.UP*.016,gauge+Vector3(.069,.016,-.075),.024,.012,5)

func _blowing_bench(parts: Dictionary) -> void:
 for side: int in [-1, 1]:
  _block(parts, "stone", Vector3(side * 0.56, 0.25, 0), Vector3(0.23, 0.50, 0.68))
 _block(parts, "iron", Vector3.UP * 0.51, Vector3(1.68, 0.12, 0.77))
 _block(parts, "copper", Vector3.UP * 0.59, Vector3(1.72, 0.065, 0.80))
 _crucible(parts, Vector3(-0.52, 0.62, 0.02), 0.46)
 for side: int in [-1, 1]:
  var z := side * 0.21
  _block(parts, "brass", Vector3(0.24, 0.72, z), Vector3(0.08, 0.20, 0.10))
  var tip := Vector3(0.48 + 0.07 * side, 0.87, z)
  _rod(parts, "iron", Vector3(-0.23, 0.78, z), tip, 0.025, 0.032, 5)
  if side > 0:
   _ribbon(parts,tip,.30,.21)
  else:
   _rod(parts,"teal",tip,tip+Vector3(.15,.02,0),.045,.145,6)
   _rod(parts,"opal",tip+Vector3(.15,.02,0),tip+Vector3(.28,.04,0),.145,.045,6)

func _crucible_hoist(parts: Dictionary) -> void:
 _block(parts, "stone", Vector3.UP * 0.11, Vector3(2.06, 0.22, 1.00))
 var post := Vector3(-0.70, 0.22, -0.10)
 _drum(parts, "copper", post + Vector3.UP * 0.13, 0.34, 0.29, 0.26)
 _rod(parts, "iron", post + Vector3.UP * 0.18, post + Vector3.UP * 1.89, 0.20, 0.14)
 var boom := Vector3(0.64, 2.06, -0.10)
 _rod(parts, "brass", post + Vector3.UP * 1.82, boom, 0.12, 0.105)
 _rod(parts, "copper", post + Vector3.UP * 0.93, boom + Vector3.LEFT * 0.22, 0.092, 0.075)
 _rod(parts, "copper", boom + Vector3.FORWARD * 0.11, boom + Vector3.BACK * 0.11, 0.16, 0.16)
 _rod(parts, "iron", boom, Vector3(0.64, 1.34, -0.10), 0.034, 0.034)
 var bowl := Vector3(0.64, 0.46, -0.10)
 for side: int in [-1, 1]:
  var lug := bowl + Vector3(0, 0.45, side * 0.47)
  _block(parts, "copper", lug, Vector3(0.14, 0.14, 0.11))
  _rod(parts, "brass", lug, Vector3(0.64, 1.35, -0.10), 0.044, 0.039)
 _crucible(parts, bowl, 0.74, false)

func _cooling_aqueduct(parts: Dictionary) -> void:
 # Three descending troughs. Open arches preserve negative space from the gameplay camera.
 for bay in 3:
  var x := (bay - 1) * 1.22
  var height := 1.52 - bay * 0.22
  _block(parts, "stone", Vector3(x, height, 0), Vector3(1.23, 0.20, 0.70))
  _panel(parts, "10B", Vector3(x, height + 0.102, 0), Vector2(1.22, 0.55), Basis(Vector3.RIGHT, -PI * 0.5))
  for side: int in [-1, 1]:
   _block(parts, "brass", Vector3(x, height + 0.12, side * 0.33), Vector3(1.24, 0.10, 0.075))
   for arc in 6:
    var theta := PI * arc / 6.0
    var next := PI * (arc + 1) / 6.0
    var base := Vector3(x, height - 0.56, side * 0.25)
    _rod(parts, "copper", base + Vector3(cos(theta) * 0.61, sin(theta) * 0.50, 0), base + Vector3(cos(next) * 0.61, sin(next) * 0.50, 0), 0.085, 0.085, 6)
  if bay < 2:
   _panel(parts, "10B", Vector3(x + 0.616, height - 0.007, 0), Vector2(0.55, 0.22), Basis(Vector3.UP, PI * 0.5))
 for i in 4:
  var x := (i - 1.5) * 1.22
  var height := 1.44 - maxi(i - 1, 0) * 0.22
  _block(parts, "stone", Vector3(x, height * 0.5, 0), Vector3(0.23, height, 0.68))
  _block(parts, "copper", Vector3(x, 0.09, 0), Vector3(0.38, 0.18, 0.79))

func _annealing_tower(parts: Dictionary) -> void:
 _drum(parts, "stone", Vector3.UP * 0.14, 0.98, 0.92, 0.28)
 _block(parts, "iron", Vector3.UP * 0.78, Vector3(1.38, 1.05, 1.38))
 for i in 4:
  var turn := Basis(Vector3.UP, PI * 0.5 * i)
  _panel(parts, "3B", Vector3.UP * 0.79 + turn.z * 0.692, Vector2(1.35, 1.02), turn)
 _drum(parts, "copper", Vector3.UP * 1.36, 1.0, 0.78, 0.22)
 _rod(parts, "amber", Vector3.UP * 1.45, Vector3.UP * 2.15, 0.57, 0.57)
 for i in 8:
  var radial := Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))
  _rod(parts, "iron", radial * 0.60 + Vector3.UP * 1.45, radial * 0.60 + Vector3.UP * 2.17, 0.057, 0.047, 6)
 _drum(parts, "brass", Vector3.UP * 2.20, 0.79, 0.78, 0.13)
 _drum(parts, "copper", Vector3.UP * 2.42, 0.77, 0.45, 0.35)
 for i in 3:
  var x := (i - 1) * 0.30
  var start := Vector3(x, 2.53, 0.08 if i == 1 else -0.13)
  var top := start + Vector3.UP * (0.90 if i == 1 else 0.59)
  _rod(parts, "iron", start, top, 0.145, 0.12)
  _rod(parts, "brass", top - Vector3.UP * 0.07, top + Vector3.UP * 0.04, 0.155, 0.155)

func _lens(parts: Dictionary) -> void:
 _drum(parts, "copper", Vector3.UP * 0.07, 0.32, 0.28, 0.14)
 _drum(parts, "brass", Vector3.UP * 0.26, 0.11, 0.07, 0.30)
 # Project the painted optic onto both convex faces of the brass bezel.
 var center := Vector3.UP*.69
 var tilt := Basis(Vector3.RIGHT,-.57)
 var glass := _surface(parts,"11A")
 const BEZEL_SIDES := 10
 _rod(parts,"brass",center-tilt.z*.045,center+tilt.z*.045,.307,.307,BEZEL_SIDES)
 _rod(parts,"copper",center-Vector3.RIGHT*.38,center+Vector3.RIGHT*.38,.046,.046,6)
 for side: float in [-1.0,1.0]:
  for i in BEZEL_SIDES:
   var a := Vector2.from_angle(side*TAU*i/BEZEL_SIDES)
   var b := Vector2.from_angle(side*TAU*(i+1)/BEZEL_SIDES)
   for v: Vector2 in [Vector2.ZERO,b,a]:
    glass.set_normal(tilt * Vector3(v.x*.47,v.y*.47,side).normalized())
    glass.set_uv(Vector2(.5,.5)+v*Vector2(.262,-.393))
    glass.add_vertex(center+tilt*Vector3(v.x*.277,v.y*.277,side*(.106-.060*v.length())))

func _crucible(parts: Dictionary, foot: Vector3, scale_factor: float, standing := true) -> void:
 if standing:
  _drum(parts, "stone", foot + Vector3.UP * 0.11 * scale_factor, 0.52 * scale_factor, 0.43 * scale_factor, 0.22 * scale_factor)
 _drum(parts, "copper", foot + Vector3.UP * 0.40 * scale_factor, 0.38 * scale_factor, 0.62 * scale_factor, 0.42 * scale_factor)
 _drum(parts, "brass", foot + Vector3.UP * 0.62 * scale_factor, 0.64 * scale_factor, 0.64 * scale_factor, 0.08 * scale_factor)
 if standing:
  for side: int in [-1, 1]:
   var axle := foot + Vector3(side*.47,.49,0)*scale_factor
   _rod(parts,"iron",axle,axle+Vector3.RIGHT*side*.23*scale_factor,.103*scale_factor,.103*scale_factor,5 if scale_factor < .5 else 8)
 # A separate horizontal disk gives the molten surface a planar UV chart.
 var disk := _surface(parts, "13A")
 for i in 16:
  for xy: Vector2 in [Vector2.ZERO, Vector2.from_angle(TAU * i / 16.0), Vector2.from_angle(TAU * (i + 1) / 16.0)]:
   disk.set_normal(Vector3.UP)
   disk.set_uv(xy * 0.5 + Vector2.ONE * 0.5)
   disk.add_vertex(foot + Vector3(xy.x * 0.57, 0.667, xy.y * 0.57) * scale_factor)

func _basin(parts: Dictionary) -> void:
 _block(parts, "stone", Vector3.UP * 0.11, Vector3(1.85, 0.22, 0.84))
 # An angled pour lip and a pair of fluted glass blanks in the cooling bath.
 _rod(parts,"copper",Vector3(-.79,.26,-.26),Vector3(-.60,.39,-.13),.082,.115)
 for i in 2:
  var foot := Vector3(-.31+i*.39,.215,.03)
  _rod(parts,"teal" if i == 0 else "violet",foot,foot+Vector3.UP*.17,.09,.16)
  _rod(parts,"opal",foot+Vector3.UP*.17,foot+Vector3.UP*.21,.16,.135)
 _panel(parts, "10B", Vector3.UP * 0.228, Vector2(1.74, 0.73), Basis(Vector3.RIGHT, -PI * 0.5))
 for side: int in [-1, 1]:
  _block(parts, "brass", Vector3(0, 0.25, side * 0.40), Vector3(1.85, 0.07, 0.065))
  _block(parts, "copper", Vector3(side * 0.90, 0.25, 0), Vector3(0.06, 0.07, 0.84))

func _bridge(parts: Dictionary) -> void:
 _basin(parts)
 for side: int in [-1, 1]:
  var pier := Vector3(side * 0.84, 0, 0)
  _drum(parts, "stone", pier + Vector3.UP * 0.66, 0.105, 0.085, 0.88)
  _drum(parts, "brass", pier + Vector3.UP * 1.12, 0.13, 0.13, 0.085)
 _ribbon(parts,Vector3(-.85,1.16,0),1.70,.57)

func _ribbon(parts: Dictionary, start: Vector3, span: float, width: float) -> void:
 # A continuous half-turn keeps a wide face visible above the basin.
 var strip := _surface(parts,"12A")
 strip.set_smooth_group(-1)
 var top := PackedVector3Array()
 var bottom := PackedVector3Array()
 for i in 9:
  var t := i/8.0
  var center := start+Vector3(span*t,.30*width*sin(PI*t),0)
  var axis := Vector3.UP.rotated(Vector3.RIGHT,-.24-t*(PI-.48))
  top.append(center+axis*width*.5)
  bottom.append(center-axis*width*.5)
  if i == 0: continue
  for corner: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),
    Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
   var index := i-1+corner.x
   strip.set_uv(Vector2(index/8.0,corner.y))
   strip.add_vertex(top[index] if corner.y==0 else bottom[index])
  _rod(parts,"opal",top[i-1],top[i],width*.031,width*.031,5)
 strip.generate_normals()

func _furnace(parts: Dictionary) -> void:
 _drum(parts, "stone", Vector3.UP * 0.13, 0.93, 0.92, 0.26)
 _drum(parts, "copper", Vector3.UP * 0.30, 0.89, 0.89, 0.11)
 _drum(parts, "stone", Vector3.UP * 0.78, 0.79, 0.70, 0.86)
 for i in 8:
  var turn := Basis(Vector3.UP, TAU * i / 8.0)
  var center := Vector3.UP * 0.77 + turn.z * 0.78
  _panel(parts, "3B", center, Vector2(0.64, 0.69), turn * Basis(Vector3.RIGHT, -0.12))
 _drum(parts, "brass", Vector3.UP * 1.20, 0.81, 0.79, 0.085)
 _drum(parts, "copper", Vector3.UP * 1.47, 0.79, 0.35, 0.47)
 _drum(parts, "stone", Vector3.UP * 1.99, 0.30, 0.25, 0.58)
 _drum(parts, "brass", Vector3.UP * 2.29, 0.32, 0.32, 0.10)
 _crucible(parts, Vector3(0.48, 0, 0.86), 0.83)

func _glasshouse(parts: Dictionary) -> void:
 # Lower side galleries give the upright landmark a long footprint beside the span landmark.
 for side: int in [-1, 1]:
  var wing := Vector3(side * 1.43, 0, 0)
  _block(parts, "stone", wing + Vector3.UP * 0.39, Vector3(0.82, 0.78, 1.12))
  for face: int in [-1, 1]:
   _panel(parts, "9A", wing + Vector3(0, 0.42, face * 0.562), Vector2(0.80, 0.68), Basis(Vector3.UP, PI if face < 0 else 0.0))
  _panel(parts, "9A", wing + Vector3(side * 0.412, 0.42, 0), Vector2(1.09, 0.68), Basis(Vector3.UP, side * PI * 0.5))
  _block(parts, "copper", wing + Vector3.UP * 0.80, Vector3(0.86, 0.075, 1.17))
  _rod(parts, "patina", wing + Vector3(0, 0.81, -0.02), wing + Vector3(0, 1.03, -0.02), 0.43, 0.18)
 _block(parts, "stone", Vector3.UP * 0.54, Vector3(2.08, 1.08, 2.08))
 for i in 4:
  var turn := Basis(Vector3.UP, PI * 0.5 * i)
  _panel(parts, "9A", Vector3.UP * 0.58 + turn.z * 1.043, Vector2(2.04, 0.98), turn)
 _block(parts, "stone", Vector3.UP * 1.12, Vector3(2.10, 0.10, 2.10))
 _drum(parts, "copper", Vector3.UP * 1.17, 1.04, 1.04, 0.07)
 # Broad colored panes meet at the ribs, like the smaller leaded lancets below.
 var colors := ["teal", "opal", "teal", "violet", "opal", "teal"]
 var panes := {} # Dome triangles are unindexed. Keep them separate from indexed primitive meshes.
 for panel in 12:
  for row in 4:
   var surface := _surface(panes, colors[(panel + (1 if row == 2 else 0)) % colors.size()])
   var corners := [Vector2i(0,0), Vector2i(1,0), Vector2i(1,1)]
   if row < 3: corners.append_array([Vector2i(0,0), Vector2i(1,1), Vector2i(0,1)])
   for corner: Vector2i in corners:
    var theta := TAU * (panel + corner.x) / 12.0
    var phi := PI * 0.5 * (row + corner.y) / 4.0
    var radial := Vector3(cos(theta) * cos(phi), 0.0, sin(theta) * cos(phi))
    surface.set_normal((radial / 1.02 + Vector3.UP * sin(phi) / 0.83).normalized())
    surface.set_uv(Vector2(corner))
    surface.add_vertex(radial * 1.02 + Vector3.UP * (1.17 + 0.83 * sin(phi)))
 for finish: String in panes:
  parts[finish + " dome"] = panes[finish]
 for row in [1, 2]:
  var phi: float = PI * 0.5 * row / 4.0
  var hoop := TorusMesh.new()
  hoop.inner_radius = 1.02 * cos(phi) - 0.012
  hoop.outer_radius = 1.02 * cos(phi) + 0.020
  hoop.rings = 12
  hoop.ring_segments = 4
  _part(parts, "copper", hoop, Vector3.UP * (1.17 + 0.83 * sin(phi)))
 for i in 6:
  var out := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
  for j in 4:
   var a := PI * 0.5 * j / 4.0
   var b := PI * 0.5 * (j + 1) / 4.0
   var start := out * (1.025 * cos(a)) + Vector3.UP * (1.17 + 0.835 * sin(a))
   var end := out * (1.025 * cos(b)) + Vector3.UP * (1.17 + 0.835 * sin(b))
   var rib := CylinderMesh.new()
   rib.radial_segments = 4
   rib.rings = 0
   rib.height = start.distance_to(end)
   rib.top_radius = 0.022
   rib.bottom_radius = 0.022
   _part(parts, "copper", rib, (start + end) * 0.5, Basis(Quaternion(Vector3.UP, (end - start).normalized())))
 _drum(parts, "brass", Vector3.UP * 2.07, 0.08, 0.015, 0.19)
