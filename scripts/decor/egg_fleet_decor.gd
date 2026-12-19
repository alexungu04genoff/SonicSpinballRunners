extends "res://scripts/decor/decor_skin.gd"
const Setting := preload("res://scripts/decor/landmark_setting.gd")
## Original, collisionless ship parts in cell units. Pool order is stable.
const Selected = preload("res://scripts/themes/egg_fleet_selected_materials.gd")
var meshes: Dictionary = {}
var materials: Dictionary = {}

func _init(selected: Dictionary = {}) -> void:
 skin_id = "egg_fleet"
 var sizes := {
  "small": ["signal_panel", "vent_box", "fleet_emblem"],
  "medium": ["engine_pod", "cannon_mount", "antenna_mast"],
  "large": ["bridge_tower", "twin_engines", "stabilizer_fins"],
  "landmark": ["command_platform", "engine_gantry", "turbine_ring"],
 }
 for size: String in sizes:
  pools[size] = {}
  for hint: String in ["surface", "edge", "either"]:
   pools[size][hint] = sizes[size].duplicate()
 factory = build_variant
 var colors := {"red": "d63630", "blue": "245ba8", "steel": "9ba8b4", "dark": "182b43", "yellow": "edbd39"}
 for key: String in colors:
  var mat := StandardMaterial3D.new()
  mat.albedo_color = Color(colors[key])
  mat.roughness = 0.78
  mat.metallic_specular = 0.2
  preload("res://scripts/themes/dreamcast_textures.gd").detail(mat, "metal" if key in ["steel", "dark"] else "enamel")
  materials[key] = mat
 for id: String in ["9A", "11E", "12B", "13A", "14E", "15A"]:
  materials[id] = selected[id] if selected.has(id) else Selected.surface(id, 4, Vector2.ONE, "decor")

func primitive(kind: String) -> Mesh:
 if meshes.has(kind): return meshes[kind]
 var result: Mesh
 match kind:
  "box": result = BoxMesh.new()
  "panel":
   var panel := QuadMesh.new()
   panel.size = Vector2.ONE
   result = panel
  "fin": result = _fin_mesh()
  "hull": result = _hull_mesh()
  "ring", "collar": result = _ring_mesh(kind == "collar")
  "engine_steel": result = _engine_steel_mesh()
  "rotor": result = _rotor_mesh()
  "engine_trim": result = _engine_trim_mesh()
  _:
   var cylinder := CylinderMesh.new()
   cylinder.top_radius = 0.76 if kind == "taper" else 1.0
   cylinder.bottom_radius = 1.0
   cylinder.height = 1.0
   cylinder.radial_segments = 6 if kind == "exhaust" else 8
   cylinder.rings = 0
   cylinder.cap_bottom = kind != "exhaust"
   result = cylinder
 meshes[kind] = result
 return result

func piece(root: Node3D, kind: String, color: String, at: Vector3, size: Vector3) -> MeshInstance3D:
 var node := MeshInstance3D.new()
 node.mesh = primitive(kind)
 node.material_override = materials[color]
 node.position = at
 node.scale = size
 root.add_child(node)
 return node

func box(root: Node3D, color: String, at: Vector3, size: Vector3) -> MeshInstance3D:
 return piece(root, "box", color, at, size)

func panel(root: Node3D, id: String, at: Vector3, size: Vector2, yaw := 0.0) -> void:
 var node := piece(root, "panel", id, at, Vector3(size.x, size.y, 1))
 node.rotation.y = yaw

func attach(root: Node3D, variant: String, at: Vector3, size := 1.0, yaw := 0.0) -> Node3D:
 var node := build_variant(variant)
 root.add_child(node)
 node.position = at
 node.scale = Vector3.ONE * size
 node.rotation.y = yaw
 return node

func slot_model(slot_type: String, variant: String) -> Node3D:
 if slot_type != "landmark": return super.slot_model(slot_type, variant)
 var prop := build_variant(variant)
 if variant == "turbine_ring":
  return Setting.mount(prop, .66, materials.steel, true, Vector3(0,.1,-.068))
 return Setting.mount(prop, .97)

func build_variant(variant: String, distant := false) -> Node3D:
 var root := Node3D.new()
 root.name = variant.to_pascal_case()
 match variant:
  "signal_panel": signal_panel(root)
  "vent_box": vent(root)
  "fleet_emblem": emblem(root)
  "engine_pod": engine(root)
  "cannon_mount": cannon(root)
  "antenna_mast": mast(root)
  "bridge_tower": bridge(root)
  "twin_engines":
   for side: int in [-1, 1]: attach(root, "engine_pod", Vector3(side * 0.56, 0, 0), 0.85)
   box(root, "red", Vector3(0, 0.18, 0), Vector3(1.8, 0.2, 0.72))
  "stabilizer_fins":
   box(root, "blue", Vector3(0, 0.08, 0), Vector3(1.6, 0.16, 0.85))
   for side: int in [-1, 1]:
    piece(root, "fin", "red", Vector3(side * 0.44, 0.16, 0), Vector3(0.7, 1.35, 0.2))
  "command_platform":
   platform(root)
   attach(root, "bridge_tower", Vector3(0.2, 0.2, 0), 0.9)
   attach(root, "signal_panel", Vector3(-1.05, 0.2, 0.26), 0.6)
  "engine_gantry":
   platform(root)
   for side: int in [-1, 1]: attach(root, "engine_pod", Vector3(side * 0.9, 0.2, 0), 0.85)
   box(root, "red", Vector3(0, 1.22, 0.05), Vector3(2.9, 0.16, 0.28))
   panel(root, "14E", Vector3(0, 1.21, 0.2), Vector2(0.52, 0.52))
  "turbine_ring":
   attach(root, "engine_pod", Vector3.ZERO, 1.7)
  "escort_ship": ship(root, false, distant)
  "carrier_ship": ship(root, true, distant)
 return root

func platform(root: Node3D) -> void:
 box(root, "blue", Vector3(0, 0.06, 0), Vector3(2.84, 0.12, 1.0))
 box(root, "red", Vector3(0, 0.16, 0), Vector3(3.04, 0.08, 1.12))
 for side: float in [-1.0,1.0]:
  box(root,"steel",Vector3(side*1.39,.086,0),Vector3(.17,.17,1.08))
  box(root,"dark",Vector3(0,.068,side*.506),Vector3(1.86,.066,.028))
  for x: float in [-.94,.94]:
   box(root,"yellow",Vector3(x,.076,side*.521),Vector3(.145,.095,.044)).rotation.z = -.29

func engine(root: Node3D, animate := true) -> void:
 box(root, "red", Vector3(0, 0.14, 0), Vector3(0.76, 0.28, 0.86))
 var shell := piece(root, "cylinder", "red", Vector3(0, 0.64, 0.055), Vector3(0.52, 0.91, 0.52))
 shell.rotation.x = PI * 0.5
 # Turn the octagons half a facet to lay the sleeve and stripe on flat faces.
 shell.rotate_z(PI / 8.0)
 piece(root, "engine_steel", "steel", Vector3(0, 0.64, 0), Vector3.ONE)
 var fan := piece(root,"rotor","steel",Vector3(0,.64,0),Vector3.ONE)
 if animate:
  fan.set_meta("theme_motion",{"kind":"rotate","candidate":"C","axis":Vector3.BACK,"amplitude":TAU,"period":7.8})
 piece(root, "engine_trim", "yellow", Vector3(0, 0.64, 0), Vector3.ONE)
 piece(root, "collar", "red", Vector3(0, 0.64, 0.53), Vector3(0.56, 0.56, 0.16)).rotation.z = PI / 8.0
 # One dark liner backs both the vents and the front rotor.
 var liner := piece(root, "cylinder", "dark", Vector3(0, 0.64, 0.045), Vector3(0.44, 0.95, 0.44))
 liner.rotation.x = PI * 0.5
 liner.rotate_z(PI / 8.0)
 var hub := piece(root, "cylinder", "steel", Vector3(0, 0.64, 0.58), Vector3(0.13, 0.1, 0.13))
 hub.rotation.x = PI * 0.5
 # The selected sleeve runs lengthwise on the broad side panel.
 for side: int in [-1, 1]:
  panel(root, "12B", Vector3(side * 0.485, 0.64, -0.025), Vector2(0.65, 0.38), side * PI * 0.5)

func cannon(root: Node3D) -> void:
 piece(root, "taper", "blue", Vector3(0, 0.12, 0), Vector3(0.58, 0.24, 0.54))
 piece(root, "taper", "red", Vector3(0, 0.59, -0.08), Vector3(0.56, 0.74, 0.58))
 box(root, "red", Vector3(0, 0.91, -0.14), Vector3(0.84, 0.16, 0.64))
 var barrel := piece(root, "cylinder", "steel", Vector3(0, 0.77, 0.56), Vector3(0.22, 0.85, 0.22))
 barrel.rotation.x = PI * 0.5
 piece(root, "ring", "steel", Vector3(0, 0.77, 1.0), Vector3(0.26, 0.26, 0.12))
 var bore := piece(root, "cylinder", "dark", Vector3(0, 0.77, 1.005), Vector3(0.17, 0.012, 0.17))
 bore.rotation.x = PI * 0.5
 for side: float in [-1.0,1.0]:
  var pivot := piece(root,"cylinder","dark",Vector3(.456*side,.827,-.07),Vector3(.112,.084,.112))
  pivot.rotation.z = PI*.5
 panel(root, "11E", Vector3(0.51, 0.58, -0.08), Vector2(0.52, 0.42), PI * 0.5)
 panel(root, "13A", Vector3(0, 0.33, 0.51), Vector2(0.65, 0.11))

func bridge(root: Node3D) -> void:
 piece(root, "taper", "blue", Vector3(0, 0.12, 0), Vector3(0.58, 0.24, 0.5))
 piece(root, "taper", "red", Vector3(0, 0.53, 0), Vector3(0.46, 0.6, 0.4))
 box(root, "steel", Vector3(0, 0.87, 0), Vector3(1.32, 0.11, 0.92))
 box(root, "dark", Vector3(0, 1.08, 0), Vector3(1.2, 0.34, 0.82))
 # Complete cabin modules, not clipped or repeated window fragments.
 for side: int in [-1, 1]:
  panel(root, "9A", Vector3(0, 1.08, side * 0.416), Vector2(1.16, 0.33), PI if side < 0 else 0.0)
  panel(root, "9A", Vector3(side * 0.606, 1.08, 0), Vector2(0.78, 0.33), side * PI * 0.5)
 box(root, "steel", Vector3(0, 1.28, 0), Vector3(1.36, 0.1, 0.96))
 piece(root, "taper", "red", Vector3(0, 1.45, 0), Vector3(0.68, 0.26, 0.48))
 attach(root, "antenna_mast", Vector3(0, 1.58, -0.13), 0.36)
 panel(root, "14E", Vector3(0, 0.55, 0.36), Vector2(0.44, 0.34))

func mast(root: Node3D) -> void:
 piece(root, "taper", "blue", Vector3(0, 0.07, 0), Vector3(0.28, 0.14, 0.28))
 piece(root, "taper", "red", Vector3(0, 0.66, 0), Vector3(0.12, 1.1, 0.12))
 box(root, "steel", Vector3(0, 1.06, 0), Vector3(0.78, 0.08, 0.13))
 piece(root,"cylinder","dark",Vector3(0,1.06,0),Vector3(.13,.135,.13)).rotation.x = PI*.5
 for side: float in [-1.0,1.0]:
  var receiver := piece(root,"taper","steel",Vector3(side*.31,1.145,0),Vector3(.052,.19,.052))
  receiver.rotation.z = -side*.29
 piece(root, "cylinder", "yellow", Vector3(0, 1.24, 0), Vector3(0.09, 0.14, 0.09))

func signal_panel(root: Node3D) -> void:
 box(root, "blue", Vector3(0, 0.06, 0), Vector3(0.56, 0.12, 0.27))
 box(root, "red", Vector3(0, 0.23, 0), Vector3(0.68, 0.28, 0.2))
 panel(root, "15A", Vector3(0, 0.23, 0.106), Vector2(0.64, 0.25))
 box(root,"steel",Vector3(0,.245,-.105),Vector3(.56,.052,.045))
 box(root,"dark",Vector3(0,.236,-.116),Vector3(.145,.206,.051))

func vent(root: Node3D) -> void:
 box(root, "red", Vector3(0, 0.16, 0), Vector3(0.64, 0.32, 0.48))
 box(root,"dark",Vector3(0,.32,0),Vector3(.48,.015,.34))
 for z: float in [-.11,0,.11]:
  box(root,"steel",Vector3(0,.344,z),Vector3(.44,.03,.075)).rotation.x = -.35
 box(root, "dark", Vector3(0, 0.18, 0.245), Vector3(0.52, 0.23, 0.025))
 for i in 3:
  var slat := box(root, "steel", Vector3(0, 0.1 + i * 0.075, 0.27), Vector3(0.5, 0.035, 0.06))
  slat.rotation.x = -0.2

func emblem(root: Node3D) -> void:
 box(root, "blue", Vector3(0, 0.28, 0), Vector3(0.55, 0.56, 0.12))
 panel(root, "14E", Vector3(0, 0.28, 0.065), Vector2(0.5, 0.5))

func ship(root: Node3D, carrier: bool, distant := false) -> void:
 var hull_size := Vector3(1.3, 0.75, 3.2) if carrier else Vector3(0.85, 0.5, 1.9)
 var belly := .06 if distant else 0.0
 piece(root, "hull", "blue" if carrier else "red", Vector3.DOWN * belly, hull_size + Vector3.UP * belly)
 if not distant:
  piece(root, "hull", "steel", Vector3(0, -0.32 if carrier else -0.22, 0), hull_size * Vector3(0.82, 0.5, 0.94))
 box(root, "red", Vector3(0, hull_size.y * 0.76, 0.08), Vector3(hull_size.x * 1.5, 0.15, hull_size.z * 1.3))
 box(root, "steel", Vector3(0, hull_size.y * 0.88, 0.08), Vector3(hull_size.x * 1.2, 0.06, hull_size.z * 1.2))
 var bridge_at := Vector3(0, hull_size.y * 0.92, hull_size.z * 0.38)
 var bridge_scale := 0.62 if carrier else 0.34
 if distant:
  # Carry the cabin, visor and mast through the back ranks as three masses.
  box(root, "red", bridge_at + Vector3.UP * .52 * bridge_scale, Vector3(.94,1.04,.81) * bridge_scale)
  box(root, "dark", bridge_at + Vector3.UP * 1.13 * bridge_scale, Vector3(1.34,.32,.94) * bridge_scale)
  box(root, "red", bridge_at + Vector3.UP * 1.43 * bridge_scale, Vector3(1.36,.28,.96) * bridge_scale)
  box(root, "steel", bridge_at + Vector3.UP * 1.80 * bridge_scale, Vector3(.14,.55,.14) * bridge_scale)
 else:
  attach(root, "bridge_tower", bridge_at, bridge_scale)
 for side: int in [-1, 1]:
  var fin := piece(root, "fin", "red", Vector3(side * hull_size.x * 0.75, 0, hull_size.z * 0.18), Vector3(1.0, 1.0, 0.18) * (1.2 if carrier else 0.75))
  fin.rotation.z = -side * PI * 0.38
  panel(root, "14E", Vector3(side * hull_size.x * 0.94, 0.15, -hull_size.z * 0.12), Vector2(0.7, 0.45) * (1.0 if carrier else 0.65), side * PI * 0.5)
  box(root, "yellow", Vector3(side * hull_size.x * 0.64, 0.12, -hull_size.z * 0.79), Vector3(0.12, 0.14, 0.4))
  # Distant ships keep their rotors in the static scenery batch.
  var pod := Node3D.new()
  pod.position = Vector3(side * hull_size.x * 0.48, -0.34, hull_size.z * 0.87)
  pod.scale = Vector3.ONE * (0.9 if carrier else 0.53)
  root.add_child(pod)
  if distant:
   # A dark exhaust and a single sunlit stripe read across the cloud bank.
   piece(pod,"exhaust","red",Vector3(0,.64,.055),Vector3(.54,1.05,.54)).rotation.x = PI*.5
   piece(pod,"exhaust","dark",Vector3(0,.64,.58),Vector3(.40,.025,.40)).rotation.x = PI*.5
   box(pod,"yellow",Vector3(0,1.17,.06),Vector3(.26,.06,.82))
  else:
   engine(pod, false)
 piece(root, "fin", "red", Vector3(0, hull_size.y * 0.45, hull_size.z * 0.85), Vector3(0.8, 1.2, 0.17) * (1.0 if carrier else 0.65)).rotation.y = PI * 0.5
 if carrier:
  for z: float in [-1.1, -0.25]:
   if distant:
    box(root,"red",Vector3(0,.93,z),Vector3(.54,.48,.51))
    box(root,"steel",Vector3(0,1.05,z-.30),Vector3(.20,.20,.42))
   else:
    attach(root, "cannon_mount", Vector3(0, hull_size.y * 0.92, z), 0.48, PI)

func _quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3) -> void:
 var normal := (b - a).cross(c - a).normalized()
 if normal.dot(outward) < 0.0: normal = -normal
 var points := [a, b, c, d]
 var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
 var order := [0, 2, 1, 0, 3, 2] if (b - a).cross(c - a).dot(normal) > 0.0 else [0, 1, 2, 0, 2, 3]
 for index: int in order:
  surface.set_normal(normal)
  surface.set_uv(uvs[index])
  surface.add_vertex(points[index])

# The two collars stay fixed while the six blades turn together.
func _engine_steel_mesh() -> ArrayMesh:
 var surface := SurfaceTool.new()
 var band := Basis(Vector3.BACK, PI / 8.0).scaled_local(Vector3(0.54, 0.54, 0.10))
 surface.append_from(primitive("collar"), 0, Transform3D(band, Vector3(0, 0, 0.36)))
 var rim := Basis(Vector3.UP, PI) * Basis(Vector3.BACK, PI / 8.0)
 rim = rim.scaled_local(Vector3(0.55, 0.55, 0.15))
 surface.append_from(primitive("collar"), 0, Transform3D(rim, Vector3(0, 0, -0.435)))
 return surface.commit()

func _rotor_mesh() -> ArrayMesh:
 var surface := SurfaceTool.new()
 for i in 6:
  var angle := TAU * i / 6.0
  var center := Vector3(0.25 * sin(angle), 0.25 * cos(angle), 0.545)
  var basis := Basis(Vector3.BACK, -angle + 0.24).scaled_local(Vector3(0.14, 0.35, 0.035))
  surface.append_from(primitive("box"), 0, Transform3D(basis, center))
 return surface.commit()

func _engine_trim_mesh() -> ArrayMesh:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 # Shorter outer slats trace the octagonal recess.
 for row in range(-1, 2):
  var y := row * 0.17
  var low := 0.30 - maxf(0.0, -y - 0.07)
  var high := 0.30 - maxf(0.0, y - 0.07)
  _quad(surface, Vector3(-low, y - 0.05, -0.44), Vector3(low, y - 0.05, -0.44),
   Vector3(high, y + 0.05, -0.44), Vector3(-high, y + 0.05, -0.44), Vector3.FORWARD)
 _quad(surface, Vector3(-0.08, 0.485, -0.36), Vector3(0.08, 0.485, -0.36),
  Vector3(0.08, 0.485, 0.05), Vector3(-0.08, 0.485, 0.13), Vector3.UP)
 return surface.commit()

func _ring_mesh(close_back: bool) -> ArrayMesh:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 8:
  var a := Vector2(cos(TAU * i / 8.0), sin(TAU * i / 8.0))
  var b := Vector2(cos(TAU * (i + 1) / 8.0), sin(TAU * (i + 1) / 8.0))
  var outside := Vector3(a.x + b.x, a.y + b.y, 0)
  if close_back:
   _quad(surface, Vector3(a.x, a.y, -0.5), Vector3(b.x, b.y, -0.5), Vector3(b.x * 0.92, b.y * 0.92, -0.5), Vector3(a.x * 0.92, a.y * 0.92, -0.5), Vector3.FORWARD)
  _quad(surface, Vector3(a.x, a.y, -0.5), Vector3(b.x, b.y, -0.5), Vector3(b.x, b.y, 0.5), Vector3(a.x, a.y, 0.5), outside)
  _quad(surface, Vector3(a.x, a.y, 0.5), Vector3(b.x, b.y, 0.5), Vector3(b.x * 0.72, b.y * 0.72, 0.5), Vector3(a.x * 0.72, a.y * 0.72, 0.5), Vector3.BACK)
  _quad(surface, Vector3(a.x * 0.72, a.y * 0.72, -0.5), Vector3(b.x * 0.72, b.y * 0.72, -0.5), Vector3(b.x * 0.72, b.y * 0.72, 0.5), Vector3(a.x * 0.72, a.y * 0.72, 0.5), -outside)
 if close_back: surface.index()
 return surface.commit()

func _fin_mesh() -> ArrayMesh:
 var outline := [Vector2(-0.5, 0), Vector2(0.02, 1), Vector2(0.6, 1.12), Vector2(0.22, 0)]
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side: float in [-0.5, 0.5]:
  _quad(surface, Vector3(outline[0].x, outline[0].y, side), Vector3(outline[1].x, outline[1].y, side), Vector3(outline[2].x, outline[2].y, side), Vector3(outline[3].x, outline[3].y, side), Vector3(0, 0, side))
 for i in 4:
  var a: Vector2 = outline[i]
  var b: Vector2 = outline[(i + 1) % 4]
  _quad(surface, Vector3(a.x, a.y, -0.5), Vector3(b.x, b.y, -0.5), Vector3(b.x, b.y, 0.5), Vector3(a.x, a.y, 0.5), Vector3(a.x + b.x, a.y + b.y - 1.0, 0))
 return surface.commit()

func _hull_mesh() -> ArrayMesh:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings := [Vector2(-1.0, 0.06), Vector2(-0.72, 0.72), Vector2(-0.3, 1), Vector2(0.55, 0.92), Vector2(0.95, 0.35)]
 for j in rings.size() - 1:
  var a: Vector2 = rings[j]
  var b: Vector2 = rings[j + 1]
  for i in 8:
   var angle := TAU * i / 8.0 + PI / 8.0
   var next := TAU * (i + 1) / 8.0 + PI / 8.0
   _quad(surface, Vector3(cos(angle) * a.y, sin(angle) * a.y, a.x), Vector3(cos(next) * a.y, sin(next) * a.y, a.x), Vector3(cos(next) * b.y, sin(next) * b.y, b.x), Vector3(cos(angle) * b.y, sin(angle) * b.y, b.x), Vector3(cos(angle) + cos(next), sin(angle) + sin(next), 0))
 # Close both small end faces; engines cover the stern.
 for endpoint: int in [0, rings.size() - 1]:
  var ring: Vector2 = rings[endpoint]
  for i in 8:
   var angle := TAU * i / 8.0 + PI / 8.0
   var next := TAU * (i + 1) / 8.0 + PI / 8.0
   var center := Vector3(0, 0, ring.x)
   _quad(surface, center, Vector3(cos(angle) * ring.y, sin(angle) * ring.y, ring.x), Vector3(cos(next) * ring.y, sin(next) * ring.y, ring.x), center, Vector3(0, 0, -1 if endpoint == 0 else 1))
 return surface.commit()
