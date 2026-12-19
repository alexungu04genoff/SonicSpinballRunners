extends "res://scripts/decor/decor_skin.gd"
const Atmosphere := preload("res://scripts/themes/theme_atmosphere.gd")
## Original Spagonia-inspired primitives in cell units; no gameplay nodes.
## Pool order is stable: authored fixed variants address these exact indices.
var meshes: Dictionary = {}
var materials: Dictionary = {}
var material_detail: RefCounted
var roof_material: Material
var detail_materials := {}
var city_trim_materials := {}

func _init(_presentation: Node3D) -> void:
 skin_id = "rooftop_run"
 var sizes := {
  "small": ["flower_urn", "chimney_pots", "festival_pennant"],
  "medium": ["garden_bench", "hedge_planter", "cafe_awning"],
  "large": ["roof_pavilion", "garden_arch", "cypress_terrace"],
  "landmark": ["clock_tower", "aqueduct", "festival_balloons"],
 }
 for size: String in sizes:
  pools[size] = {}
  for hint: String in ["surface", "edge", "either"]:
   pools[size][hint] = sizes[size].duplicate()
 factory = build_variant
 var colors := {"stone": "c3b191", "cream": "d8c4a1", "ochre": "c39b65", "roof": "cc5027", "roof_light": "e87935", "dark": "364b4b", "shutter": "326b60", "wood": "794637", "leaf": "458537", "leaf_light": "78a93c", "red": "e95158", "blue": "368fbd", "yellow": "e9bb4d", "flower": "e94d80"}
 for key: String in colors:
  var mat := StandardMaterial3D.new()
  mat.albedo_color = Color(colors[key])
  mat.roughness = 0.88
  mat.metallic_specular = 0.15
  if key in ["stone", "cream", "ochre"]: Atmosphere.color(mat, "architecture_tint", "tint")
  if key in ["leaf", "leaf_light"]: Atmosphere.color(mat, "vegetation_tint", "tint")
  if key in ["roof", "roof_light"]: Atmosphere.color(mat, "roof_tint", "tint")
  var surface := "stone" if key in ["stone", "cream", "ochre"] else ("wood" if key in ["wood", "shutter"] else ("foliage" if key in ["leaf", "leaf_light"] else "enamel"))
  preload("res://scripts/themes/dreamcast_textures.gd").detail(mat, surface)
  materials[key] = mat

func primitive(kind: String) -> Mesh:
 if meshes.has(kind): return meshes[kind]
 var result: Mesh
 match kind:
  "box": result = BoxMesh.new()
  "shutter_panel": result = QuadMesh.new()
  "clock_housing": result = _clock_housing()
  "dial":
   var dial := CylinderMesh.new()
   dial.top_radius = 1.0
   dial.bottom_radius = 1.0
   dial.height = 1.0
   dial.radial_segments = 8
   dial.rings = 0
   dial.cap_bottom = false
   result = dial
  "pennant", "pennant_stripe": result = _cloth(kind == "pennant_stripe")
  "tiny_sphere":
   var density = preload("res://scripts/presentation_density.gd")
   result = density.sphere(1.0, density.Family.TINY)
   result.radial_segments = 5
   result.rings = 1
  "sphere":
   var sphere := SphereMesh.new()
   sphere.radius = 1.0
   sphere.height = 2.0
   sphere.radial_segments = 8
   sphere.rings = 4
   result = sphere
  "roof":
   var surface := SurfaceTool.new()
   surface.begin(Mesh.PRIMITIVE_TRIANGLES)
   # Keep the underside out of the lit normals on each pitched plane.
   surface.set_smooth_group(-1)
   var a := Vector3(-0.5, 0, -0.5)
   var b := Vector3(0.5, 0, -0.5)
   var c := Vector3(-0.5, 0, 0.5)
   var d := Vector3(0.5, 0, 0.5)
   var e := Vector3(0, 1, -0.5)
   var f := Vector3(0, 1, 0.5)
   var corners := [a, b, e, c, f, d, a, e, c, c, e, f, b, d, e, e, d, f, a, c, b, b, c, d]
   for i in corners.size():
    var vertex: Vector3 = corners[i]
    var u := vertex.x if i < 6 else vertex.z
    var v := vertex.x if i >= 18 else 0.50 - vertex.y * 0.50
    surface.set_uv(Vector2(u + 0.5, v))
    surface.add_vertex(vertex)
   surface.generate_normals()
   result = surface.commit()
  _:
   var cylinder := CylinderMesh.new()
   cylinder.top_radius = 0.0 if kind == "cone" else (0.74 if kind == "pot" else 1.0)
   cylinder.bottom_radius = 1.0 if kind != "pot" else 0.54
   cylinder.height = 1.0
   cylinder.radial_segments = 6 if kind == "pot" else 8
   cylinder.cap_bottom = kind != "pot"
   cylinder.rings = 0
   result = cylinder
 meshes[kind] = result
 return result

func piece(root: Node3D, kind: String, color: String, at: Vector3, size: Vector3) -> MeshInstance3D:
 var mesh := MeshInstance3D.new()
 mesh.mesh = primitive(kind)
 mesh.material_override = materials[color]
 if material_detail != null:
  if color in ["leaf","leaf_light"]:
   mesh.material_override=material_detail.foliage(materials[color])
  elif kind=="roof" and roof_material != null:
   mesh.material_override=roof_material
  elif kind=="box" and color in ["stone","cream"]:
   if not detail_materials.has(color): detail_materials[color]=material_detail.solid_stone(materials[color],Vector3.ONE,0.18 if color=="cream" else 0.30)
   mesh.material_override=detail_materials[color]
 if color == "shutter": mesh.material_override.set_meta("atmosphere_city_role", "window")
 mesh.position = at
 mesh.scale = size
 root.add_child(mesh)
 return mesh

func box(root: Node3D, color: String, at: Vector3, size: Vector3) -> MeshInstance3D:
 return piece(root, "box", color, at, size)

func bar(root: Node3D, color: String, a: Vector3, b: Vector3, width: float) -> void:
 var mesh := box(root, color, (a + b) * 0.5, Vector3(width, a.distance_to(b), width))
 mesh.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

func roof(root: Node3D, at: Vector3, size: Vector3) -> void:
 piece(root, "roof", "roof", at, size)
 # Broad eaves remain readable; individual tiles would shimmer in the retro view.
 for side: int in [-1, 1]:
  var rim := box(root, "cream", at + Vector3(side * size.x * 0.49, -0.025, 0), Vector3(0.045, 0.055, size.z))
  rim.material_override = city_trim(rim.material_override)

func city_trim(source: Material) -> Material:
 if not city_trim_materials.has(source):
  var result: Material = source.duplicate()
  result.set_meta("atmosphere_city_role", "trim")
  city_trim_materials[source] = result
 return city_trim_materials[source]

func build_variant(variant: String, landmark_layout := true) -> Node3D:
 var root := Node3D.new()
 root.name = variant.to_pascal_case()
 match variant:
  "flower_urn": flower_urn(root)
  "chimney_pots": chimney(root)
  "festival_pennant": pennant(root)
  "garden_bench": bench(root)
  "hedge_planter": planter(root)
  "cafe_awning": awning(root)
  "roof_pavilion": pavilion(root)
  "garden_arch":
   arch(root, 1.20, 1.02, 0.36)
   for side: int in [-1, 1]:
    piece(root, "sphere", "leaf", Vector3(side * 0.49, 0.68, 0.06), Vector3(0.13, 0.29, 0.17))
   box(root, "cream", Vector3(0, 1.0, 0), Vector3(0.22, 0.22, 0.43))
  "cypress_terrace": cypress(root)
  "clock_tower":
   clock_tower(root)
   if landmark_layout:
    box(root, "stone", Vector3(0, 0.06, 0), Vector3(3.0, 0.12, 0.98))
    for side: int in [-1, 1]:
     box(root, "stone", Vector3(side * 0.95, 0.34, -0.12), Vector3(1.0, 0.44, 0.60))
     box(root, "cream", Vector3(side * 0.95, 0.59, -0.12), Vector3(1.04, 0.08, 0.64))
     railing(root, 0.94, Vector3(side * 0.95, 0.63, 0.12))
     var urn := Node3D.new()
     root.add_child(urn)
     urn.position = Vector3(side * 1.17, 0.12, 0.30)
     flower_urn(urn)
  "aqueduct": aqueduct(root, 3.0 if landmark_layout else 1.8)
  "festival_balloons":
   piece(root, "cylinder", "stone", Vector3(0, 0.08, 0), Vector3(0.82, 0.16, 0.82))
   piece(root, "cylinder", "cream", Vector3(0, 0.18, 0), Vector3(0.76, 0.04, 0.76))
   for i in 3:
    var angle := TAU * float(i) / 3.0 - PI * 0.5
    var anchor := Vector3(cos(angle) * 0.40, 0.20, sin(angle) * 0.40)
    var at := anchor + Vector3.UP * (0.90 + (0.22 if i == 1 else 0.0))
    balloon(root, at, 0.31, i)
    bar(root, "dark", anchor, at + Vector3(0, -0.4, 0), 0.009)
 return root

func flower_urn(root: Node3D) -> void:
 piece(root, "pot", "roof", Vector3(0, 0.11, 0), Vector3(0.17, 0.22, 0.17))
 piece(root, "cylinder", "cream", Vector3(0, 0.21, 0), Vector3(0.14, 0.04, 0.14))
 piece(root, "tiny_sphere", "leaf", Vector3(0, 0.29, 0), Vector3(0.18, 0.10, 0.15))
 # The trailing spray breaks the outline of the cream lip.
 piece(root,"tiny_sphere","leaf_light",Vector3(.096,.235,.12),Vector3(.07,.105,.07)).rotation.z = .34
 for pos: Vector3 in [Vector3(-.085,.355,-.03),Vector3(.04,.36,.04),
   Vector3(.118,.303,.113),Vector3(.087,.22,.168)]:
  piece(root,"tiny_sphere","flower",pos,Vector3(.072,.059,.069))

func chimney(root: Node3D) -> void:
 box(root, "stone", Vector3(0, 0.13, 0), Vector3(0.34, 0.26, 0.23))
 box(root, "cream", Vector3(0, 0.27, 0), Vector3(0.39, 0.06, 0.28))
 for x: float in [-0.10, 0.10]:
  var rise := .157 if x < 0 else .109
  piece(root,"cylinder","roof",Vector3(x,.30+rise*.5,0),Vector3(.055,rise,.055))
  piece(root,"cylinder","ochre",Vector3(x,.29+rise,0),Vector3(.071,.034,.071))
  piece(root,"cylinder","dark",Vector3(x,.31+rise,0),Vector3(.042,.012,.042))

func pennant(root: Node3D) -> void:
 box(root, "stone", Vector3(0, 0.04, 0), Vector3(0.2, 0.08, 0.2))
 bar(root, "dark", Vector3.ZERO, Vector3(0, 0.68, 0), 0.025)
 var cloth := Node3D.new()
 cloth.position.y = .51
 cloth.set_meta("theme_motion",{"kind":"sway","candidate":"C","axis":Vector3.UP,"period":3.35,"amplitude":.30})
 root.add_child(cloth)
 piece(cloth,"pennant","red",Vector3.ZERO,Vector3.ONE)
 piece(cloth,"pennant_stripe","cream",Vector3.ZERO,Vector3.ONE)

func _cloth(stripe: bool) -> ArrayMesh:
 # Both sides of the cloth share the same fold and a bias-cut awning stripe.
 var points := [Vector3(0,.12,0),Vector3(0,-.12,0),
  Vector3(.075,.115,.045),Vector3(.045,-.125,.03),
  Vector3(.125,.108,.053),Vector3(.095,-.132,.038),
  Vector3(.31,.144,-.028),Vector3(.204,.013,.012),Vector3(.30,-.10,-.038)]
 var faces := [2,4,5,2,5,3] if stripe else [0,2,3,0,3,1,4,6,7,4,7,5,5,7,8]
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_smooth_group(-1)
 for i in range(0,faces.size(),3):
  for j in [0,1,2,2,1,0]:
   surface.add_vertex(points[faces[i+j]])
 surface.generate_normals()
 return surface.commit()

func bench(root: Node3D) -> void:
 for x: float in [-0.26, 0.26]:
  box(root, "dark", Vector3(x, 0.13, 0), Vector3(0.055, 0.26, 0.28))
  box(root, "dark", Vector3(x, 0.32, -0.13), Vector3(0.035, 0.38, 0.035))
 for z: float in [-0.09, 0, 0.09]:
  box(root, "wood", Vector3(0, 0.26, z), Vector3(0.70, 0.05, 0.07))
 for y: float in [0.39, 0.48]:
  box(root, "wood", Vector3(0, y, -0.14), Vector3(0.70, 0.065, 0.045))

func planter(root: Node3D) -> void:
 box(root, "stone", Vector3(0, 0.11, 0), Vector3(0.72, 0.22, 0.34))
 box(root, "cream", Vector3(0, 0.22, 0), Vector3(0.78, 0.055, 0.40))
 for i in 3:
  piece(root, "sphere", "leaf" if i % 2 == 0 else "leaf_light", Vector3((i - 1) * 0.22, 0.34, 0), Vector3(0.20, 0.18, 0.20))

func awning(root: Node3D) -> void:
 for x: float in [-0.34, 0.34]:
  bar(root, "dark", Vector3(x, 0, -0.15), Vector3(x, 0.67, -0.15), 0.03)
  bar(root,"dark",Vector3(x,.385,-.15),Vector3(x,.573,.184),.022)
  bar(root,"wood",Vector3(x,.20,-.13),Vector3(x,.05,.083),.045)
 for i in 6:
  var canopy := box(root, "red" if i % 2 == 0 else "cream", Vector3((i - 2.5) * 0.13, 0.62, 0), Vector3(0.13, 0.035, 0.51))
  canopy.rotation.x = 0.20
  box(root, "red" if i % 2 == 0 else "cream", Vector3((i - 2.5) * 0.13, 0.53, 0.25), Vector3(0.13, 0.12, 0.025))
 box(root, "wood", Vector3(0, 0.22, 0), Vector3(0.66, 0.055, 0.30))

func arch(root: Node3D, width := 1.12, height := 0.85, depth := 0.28) -> void:
 var radius := width * 0.5 - 0.12
 var spring := height - radius - 0.08
 for side: int in [-1, 1]:
  box(root, "stone", Vector3(side * (radius + 0.065), spring * 0.5, 0), Vector3(0.16, spring, depth))
  box(root, "cream", Vector3(side * (radius + 0.065), 0.05, 0), Vector3(0.23, 0.10, depth * 1.2))
 for i in 9:
  var angle := PI * (i + 0.5) / 9.0
  var block_length := maxf(0.18, 2.0 * (radius + 0.15) * tan(PI / 18.0))
  var block := box(root, "cream" if i == 4 else "stone", Vector3(cos(angle) * (radius + 0.06), spring + sin(angle) * (radius + 0.06), 0), Vector3(block_length, 0.18, depth))
  block.rotation.z = angle - PI * 0.5

func railing(root: Node3D, width: float, at: Vector3) -> void:
 box(root, "dark", at + Vector3.UP * 0.24, Vector3(width, 0.045, 0.045))
 for i in 4:
  box(root, "dark", at + Vector3((i / 3.0 - 0.5) * width, 0.12, 0), Vector3(0.045, 0.24, 0.045))

func pavilion(root: Node3D) -> void:
 box(root, "stone", Vector3(0, 0.07, 0), Vector3(1.05, 0.14, 0.8))
 for x: float in [-0.40, 0.40]:
  for z: float in [-0.27, 0.27]:
   box(root, "cream", Vector3(x, 0.48, z), Vector3(0.095, 0.70, 0.095))
 roof(root, Vector3(0, 0.84, 0), Vector3(1.10, 0.32, 0.88))
 railing(root, 0.8, Vector3(0, 0.14, 0.34))

func cypress(root: Node3D) -> void:
 planter(root)
 bar(root, "wood", Vector3(-0.1, 0.2, 0), Vector3(-0.1, 0.68, 0), 0.10)
 piece(root, "sphere", "leaf", Vector3(-0.1, 0.89, 0), Vector3(0.25, 0.48, 0.25))
 piece(root, "cone", "leaf_light", Vector3(-0.1, 1.28, 0), Vector3(0.20, 0.59, 0.20))
 piece(root, "sphere", "leaf", Vector3(0.23, 0.59, 0.02), Vector3(0.15, 0.25, 0.15))

# A tapered upper storey gives the dial a real upward-facing seat. All four
# sides share the same pitch, even on rotated and mirrored authored slots.
const CLOCK_BASE := 0.46
const CLOCK_TOP := 0.23
const CLOCK_HEIGHT := 0.52
const CLOCK_Y := 1.36

func _clock_housing() -> ArrayMesh:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_smooth_group(-1)
 for side in 4:
  var turn := Basis(Vector3.UP, side * PI * 0.5)
  var a := Vector3(-CLOCK_BASE, 0, CLOCK_BASE)
  var b := Vector3(-CLOCK_TOP, CLOCK_HEIGHT, CLOCK_TOP)
  var c := Vector3(CLOCK_TOP, CLOCK_HEIGHT, CLOCK_TOP)
  var d := Vector3(CLOCK_BASE, 0, CLOCK_BASE)
  for point: Vector3 in [a, b, c, a, c, d]:
   surface.add_vertex(turn * point)
 surface.generate_normals()
 return surface.commit()

func clock_tower(root: Node3D) -> void:
 box(root, "stone", Vector3(0, 0.66, 0), Vector3(0.65, 1.32, 0.62))
 for y: float in [0.08, 0.87]:
  box(root, "cream", Vector3(0, y, 0), Vector3(0.76, 0.09, 0.72))
 box(root, "cream", Vector3(0, CLOCK_Y - 0.05, 0), Vector3(0.96, 0.10, 0.96))
 piece(root, "clock_housing", "ochre", Vector3.UP * CLOCK_Y, Vector3.ONE)
 for side in 4:
  var face := Node3D.new()
  face.rotation.y = side * PI * 0.5
  root.add_child(face)
  var wall_depth := 0.31 if side % 2 == 0 else 0.325
  box(face, "shutter", Vector3(0, 1.09, wall_depth + 0.018), Vector3(0.26, 0.30, 0.018))
  box(face, "cream", Vector3(0, 0.95, wall_depth + 0.026), Vector3(0.32, 0.055, 0.085))
  var dial := Node3D.new()
  dial.name = "ClockDial"
  dial.position = Vector3(0, CLOCK_Y + CLOCK_HEIGHT * 0.5, (CLOCK_BASE + CLOCK_TOP) * 0.5)
  dial.rotation.x = -atan2(CLOCK_BASE - CLOCK_TOP, CLOCK_HEIGHT)
  face.add_child(dial)
  piece(dial, "dial", "shutter", Vector3.BACK * 0.012, Vector3(0.28, 0.032, 0.28)).rotation.x = PI * 0.5
  piece(dial, "dial", "cream", Vector3.BACK * 0.035, Vector3(0.228, 0.02, 0.228)).rotation.x = PI * 0.5
  for hand in 2:
   var pivot := Node3D.new()
   pivot.name = "MinuteHand" if hand == 0 else "HourHand"
   pivot.position = Vector3.BACK * (0.058 + hand * 0.004)
   pivot.set_meta("theme_motion", {"kind":"rotate", "candidate":"A", "axis":Vector3(0, 0, -1), "amplitude":TAU, "period":48.0 if hand == 0 else 576.0, "phase":0.0})
   dial.add_child(pivot)
   bar(pivot, "dark", Vector3.ZERO, Vector3(0, 0.19, 0) if hand == 0 else Vector3(0.13, 0.075, 0), 0.047)
 box(root, "cream", Vector3(0, 1.91, 0), Vector3(0.57, 0.06, 0.57))
 # One terracotta cap reads as a single shape above the four dials.
 var cap := piece(root, "roof", "roof", Vector3(0, 1.94, 0), Vector3(0.68, 0.30, 0.64))
 cap.material_override = materials.roof
 piece(root, "cone", "dark", Vector3(0, 2.32, 0), Vector3(0.10, 0.24, 0.10))

func aqueduct(root: Node3D, width := 1.8) -> void:
 for side: int in [-1, 1]:
  var span := Node3D.new()
  span.position.x = side * (width - 0.08) * 0.25
  root.add_child(span)
  arch(span, (width - 0.08) * 0.5, 0.92, 0.64 if width > 2.0 else 0.34)
 box(root, "cream", Vector3(0, 0.95, 0), Vector3(width, 0.12, 0.84 if width > 2.0 else 0.44))
 railing(root, width - 0.08, Vector3(0, 1.01, 0.36 if width > 2.0 else 0.17))

func balloon(root: Node3D, at: Vector3, radius: float, variant: int) -> void:
 var envelope := Node3D.new()
 envelope.name = "FestivalBalloonMotion"
 envelope.position = at
 envelope.set_meta("theme_motion", {"kind":"drift", "candidate":"B", "axis":Vector3(0.8, 0.3, 0.2).normalized(), "amplitude":radius * 0.38, "period":19.0 + variant * 2.7, "phase":variant * 1.7})
 root.add_child(envelope)
 root = envelope
 at = Vector3.ZERO
 # Eight colored gores form a faceted envelope; basket and ropes are visual only.
 for side in 8:
  var key := "balloon_%d_%d" % [variant % 3, side]
  if not meshes.has(key):
   var surface := SurfaceTool.new()
   surface.begin(Mesh.PRIMITIVE_TRIANGLES)
   var profile := [Vector2(0.18, -1.0), Vector2(0.72, -0.45), Vector2(1.0, 0.25), Vector2(0.70, 0.88), Vector2(0.0, 1.14)]
   for row in 4:
    var vertices: Array[Vector3] = []
    for edge in 2:
     var angle := TAU * (side + edge) / 8.0
     for level in 2:
      var point: Vector2 = profile[row + level]
      vertices.append(Vector3(cos(angle) * point.x, point.y, sin(angle) * point.x))
    for index: int in [0, 1, 2, 2, 1, 3]: surface.add_vertex(vertices[index])
   surface.generate_normals()
   meshes[key] = surface.commit()
  var gore := MeshInstance3D.new()
  gore.mesh = meshes[key]
  gore.material_override = materials[["red", "blue", "shutter"][variant % 3] if side % 2 == 0 else "yellow"]
  gore.position = at
  gore.scale = Vector3.ONE * radius
  root.add_child(gore)
 box(root, "wood", at - Vector3.UP * radius * 1.6, Vector3(0.43, 0.30, 0.43) * radius)
 for x: float in [-0.15, 0.15]:
  bar(root, "dark", at + Vector3(x, -1.0, 0) * radius, at + Vector3(x, -1.5, 0) * radius, radius * 0.025)
