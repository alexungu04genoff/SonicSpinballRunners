extends "res://scripts/decor/decor_skin.gd"
## Original winter props, measured in authored cells. Visual nodes only.
const Atmosphere := preload("res://scripts/themes/theme_atmosphere.gd")
var meshes: Dictionary = {}
var materials: Dictionary = {}

func _init(_presentation: Node3D) -> void:
 skin_id = "ice_cap"
 var sizes := {
  "small": ["crystal_shards", "snow_cairn", "frost_grass"],
  "medium": ["snow_pine", "ice_fan", "trail_fence", "frozen_spring"],
  "large": ["alpine_fir", "icicle_grotto", "glacier_sail"],
  "landmark": ["glacier_crown", "frozen_bridge", "aurora_basin"],
 }
 for size: String in sizes:
  pools[size] = {}
  for hint: String in ["surface", "edge", "either"]: pools[size][hint] = sizes[size].duplicate()
 factory = build_variant
 var colors := {"snow": "cfdfeb", "ice": "488caa", "deep": "234560", "rock": "34465c", "pine": "254f57", "trunk": "5e5969", "inset": "167b91", "glow": "68d9ce"}
 for key: String in colors:
  if key == "pine":
   var foliage := preload("res://scripts/themes/ice_selected_materials.gd").surface("11A", 6, Vector2.ONE)
   Atmosphere.foliage(foliage)
   materials[key] = foliage
   continue
  var mat := StandardMaterial3D.new()
  mat.albedo_color = Color(colors[key])
  mat.roughness = 0.93 if key in ["snow", "rock", "pine", "trunk"] else 0.19
  mat.metallic_specular = 0.18 if key in ["snow", "pine"] else 0.7
  if key == "glow":
   mat.emission_enabled = true
   mat.emission = Color(colors[key])
   mat.emission_energy_multiplier = 0.35
  if key == "snow": Atmosphere.color(mat, "snow_tint", "tint")
  if key in ["ice", "deep", "inset"]: Atmosphere.color(mat, "ice_tint", "tint")
  if key == "rock": Atmosphere.color(mat, "ridge_tint", "tint")
  preload("res://scripts/themes/dreamcast_textures.gd").detail(mat, "stone" if key == "rock" else ("wood" if key == "trunk" else "frost"))
  materials[key] = mat
  if key == "pine": preload("res://scripts/themes/theme_atmosphere.gd").foliage(mat)
 materials.frost_grass = materials.snow.duplicate()
 materials.frost_grass.remove_meta("atmosphere_bindings")
 preload("res://scripts/themes/theme_atmosphere.gd").foliage(materials.frost_grass)
 var crystal := ShaderMaterial.new()
 crystal.shader = preload("res://scripts/themes/ice_crystal.gdshader")
 materials.crystal = crystal

func primitive(kind: String) -> Mesh:
 if meshes.has(kind): return meshes[kind]
 var result: Mesh
 if kind == "box": result = BoxMesh.new()
 elif kind in ["spire", "cleft", "reed"]:
  result = _fractured_prism(kind)
 elif kind == "bough":
  # Alternating branch tips and raised notches break the stacked-cone outline.
  # One shared 24-triangle mesh serves foliage and its smaller snow mantle.
  var surface := SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  surface.set_smooth_group(-1)
  for i in 12:
   var points: Array[Vector3] = []
   for index in [i, (i + 1) % 12]:
    var angle: float = TAU * index / 12.0
    var radius := 1.0 if index % 2 == 0 else 0.63
    points.append(Vector3(cos(angle) * radius, 0.0 if index % 2 == 0 else 0.14, sin(angle) * radius))
   for point: Vector3 in [points[0], points[1], Vector3(0.06, 1.0, -0.04), points[1], points[0], Vector3(0, 0.12, 0)]:
    surface.set_uv(Vector2(point.x * 0.5 + 0.5, 1.0 - point.y))
    surface.add_vertex(point)
  surface.generate_normals()
  result = surface.commit()
 elif kind == "sphere":
  var sphere := SphereMesh.new()
  sphere.radius = 1.0
  sphere.height = 2.0
  sphere.radial_segments = 8
  sphere.rings = 4
  result = sphere
 else:
  var cylinder := CylinderMesh.new()
  cylinder.top_radius = 0.0 if kind == "cone" else (0.65 if kind == "facet" else 1.0)
  cylinder.bottom_radius = 1.0
  cylinder.height = 1.0
  cylinder.radial_segments = 8 if kind == "cylinder" else 6
  cylinder.rings = 1
  result = cylinder
 meshes[kind] = result
 return result

func _fractured_prism(kind: String) -> ArrayMesh:
 # Slant the fracture through the whole cross-section. The small blunt
 # crystal and the long blade share the same six broad planes.
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_smooth_group(-1)
 var reed := kind == "reed"
 var sides := 3 if reed else 6
 var tip := Vector3(.84,1,.20) if reed else Vector3(-.31,1,.13)
 var foot := PackedVector3Array()
 var shoulder := PackedVector3Array()
 for i in sides:
  var a := TAU * i / sides
  var axis := Vector3(cos(a),0,sin(a)*.76)
  foot.append(axis)
  var cut := .72 + .15 * axis.x - .11 * axis.z
  if kind == "cleft": cut = .84 - .11 * axis.x + .05 * axis.z
  shoulder.append(axis * .67 + Vector3.UP * cut if not reed else axis * .56 + Vector3(-.3,.52,0))
 for i in sides:
  var j := (i+1) % sides
  for v: Vector3 in [foot[i],foot[j],shoulder[i],foot[j],shoulder[j],shoulder[i],shoulder[i],shoulder[j],tip]:
   surface.set_uv(Vector2(.5+v.x*.5,1.0-v.y))
   surface.add_vertex(v)
 surface.generate_normals()
 return surface.commit()

func piece(root: Node3D, kind: String, color: String, at: Vector3, size: Vector3) -> MeshInstance3D:
 var mesh := MeshInstance3D.new()
 mesh.mesh = primitive(kind)
 mesh.material_override = materials[color]
 mesh.position = at
 mesh.scale = size
 root.add_child(mesh)
 return mesh

func box(root: Node3D, color: String, at: Vector3, size: Vector3) -> MeshInstance3D:
 return piece(root, "box", color, at, size)

func bar(root: Node3D, color: String, a: Vector3, b: Vector3, width: float) -> void:
 var mesh := box(root, color, (a + b) * 0.5, Vector3(width, a.distance_to(b), width))
 mesh.quaternion = Quaternion(Vector3.UP, (b - a).normalized())

func crystal(root: Node3D, at: Vector3, height: float, radius: float, lean := 0.0, transparent := true) -> void:
 var color := "crystal" if transparent else "ice"
 var prism := piece(root, "cleft" if lean < 0 else "spire", color, at, Vector3(radius,height,radius))
 prism.rotation = Vector3(0,lean * 1.5,lean)

func pine(root: Node3D, at: Vector3, height: float, radius: float) -> void:
 piece(root, "cylinder", "trunk", at + Vector3.UP * height * 0.23, Vector3(radius * 0.13, height * 0.46, radius * 0.13))
 for i in 3:
  var tier := 1.0 - i * 0.25
  var y := height * (0.40 + i * 0.22)
  var base := at + Vector3.UP * (y - height * 0.23)
  var foliage := piece(root, "bough", "pine", base, Vector3(radius * tier, height * 0.46, radius * tier))
  var snow := piece(root, "bough", "snow", base + Vector3.UP * height * 0.07, Vector3(radius * tier * 0.88, height * 0.39, radius * tier * 0.88))
  foliage.rotation.y = i * 0.28
  snow.rotation.y = foliage.rotation.y

func arch(root: Node3D, at: Vector3, width: float, height: float, depth: float) -> void:
 for side: int in [-1, 1]:
  var pillar := box(root, "ice", at + Vector3(side * width * 0.40, height * 0.34, 0), Vector3(width * 0.19, height * 0.68, depth))
  pillar.rotation.z = side * -0.13
 for i in 7:
  var angle := PI * (i + 0.5) / 7.0
  var pos := at + Vector3(cos(angle) * width * 0.36, height * 0.57 + sin(angle) * height * 0.32, 0)
  var block := box(root, "ice", pos, Vector3(width * 0.20, height * 0.20, depth))
  block.rotation.z = angle - PI * 0.5
  var drift := piece(root, "sphere", "snow", pos + Vector3(0, height * 0.10, 0), Vector3(width * 0.12, 0.046 + .035 * sin(angle * 2.0), depth * 0.52))
  drift.rotation.z = block.rotation.z
 for i in 5:
  var tip := piece(root, "cone", "crystal", at + Vector3((i - 2) * width * 0.11, height * 0.57 + (0.14 if i % 2 else 0.0), 0), Vector3(width * 0.025, height * (0.18 + (i % 2) * 0.10), depth * 0.12))
  tip.rotation.z = PI

func build_variant(variant: String) -> Node3D:
 var root := Node3D.new()
 root.name = variant.to_pascal_case()
 match variant:
  "crystal_shards":
   for i in 3: crystal(root, Vector3((i - 1) * 0.11, 0, (i % 2) * 0.05), 0.22 + (i % 2) * 0.18, 0.065, (1 - i) * 0.25)
  "snow_cairn":
   for i in 3:
    var radius := .185-i*.041
    var offset := Vector3(.012*i,.051+i*.086,.014*sin(i*4.0))
    piece(root,"facet","rock",offset,Vector3(radius,.104,radius*.79)).rotation.y = i*.86
   piece(root,"sphere","snow",Vector3(.038,.264,.006),Vector3(.104,.04,.083))
  "frost_grass":
   for blade: Vector4 in [Vector4(-.067,-.02,.18,.52),Vector4(-.038,.036,.29,.26),Vector4(.022,-.042,.34,-.16),Vector4(.064,.018,.23,-.52),Vector4(0,.052,.15,-.31)]:
    var reed := piece(root, "reed", "frost_grass", Vector3(blade.x,0,blade.y), Vector3(.034,blade.z,.02))
    reed.rotation = Vector3(blade.y*5.0,blade.x*9.0,blade.w)
  "snow_pine": pine(root, Vector3.ZERO, 0.64, 0.24)
  "ice_fan":
   for i in 5: crystal(root, Vector3((i - 2) * 0.09, 0, abs(i - 2) * 0.015), 0.62 - abs(i - 2) * 0.12, 0.085, (2 - i) * 0.22)
  "trail_fence":
   bar(root,"trunk",Vector3(-.255,.165,-.04),Vector3(.26,.32,-.04),.035)
   for side: int in [-1, 1]:
    box(root, "trunk", Vector3(side * 0.28, 0.21, 0), Vector3(0.07, 0.42, 0.08))
    box(root, "snow", Vector3(side * 0.28, 0.43, 0), Vector3(0.11, 0.045, 0.12))
   for y: float in [0.17, 0.31]:
    box(root, "trunk", Vector3(0, y, 0), Vector3(0.65, 0.045, 0.045))
    box(root, "snow", Vector3(0, y + 0.025, 0), Vector3(0.65, 0.025, 0.06))
  "frozen_spring":
   piece(root, "cylinder", "rock", Vector3(0, 0.065, 0), Vector3(0.31, 0.13, 0.27))
   piece(root, "cylinder", "inset", Vector3(0, 0.135, 0), Vector3(0.25, 0.025, 0.21))
   for i in 3: crystal(root, Vector3((i - 1) * 0.14, 0.14, -0.10), 0.22 + (i % 2) * 0.15, 0.04)
  "alpine_fir":
   pine(root, Vector3.ZERO, 1.22, 0.43)
   pine(root, Vector3(0.33, 0, 0.17), 0.42, 0.16)
   piece(root, "sphere", "snow", Vector3(-0.12, 0.04, 0), Vector3(0.34, 0.06, 0.28))
  "icicle_grotto": arch(root, Vector3.ZERO, 1.18, 1.00, 0.47)
  "glacier_sail":
   crystal(root, Vector3(-0.17, 0.06, -0.10), 1.35, 0.31, 0.24, false)
   crystal(root, Vector3(0.16, 0.05, 0.10), 0.86, 0.23, -0.34, false)
   piece(root, "sphere", "snow", Vector3(0, 0.09, 0), Vector3(0.55, 0.12, 0.37))
  "glacier_crown":
   box(root, "deep", Vector3(0, 0.09, 0), Vector3(3.0, 0.18, 1.0))
   piece(root, "sphere", "snow", Vector3(0, 0.19, 0), Vector3(1.48, 0.12, 0.48))
   # Three broad blades form one crown, instead of a row of seven thin shards.
   # The deep central prism remains legible when an authored slot is edge-on.
   crystal(root, Vector3(0, 0.20, 0), 2.15, 0.53, 0.0)
   for side: int in [-1, 1]:
    crystal(root, Vector3(side * 0.62, 0.20, 0), 1.45, 0.30, side * -0.32, false)
  "frozen_bridge":
   # A flat, wind-scoured span between two shelves keeps the opening wide.
   for side: float in [-1.0,1.0]:
    piece(root,"facet","deep",Vector3(side*1.08,.38,0),Vector3(.44,.76,.47))
    piece(root,"facet","ice",Vector3(side*1.03,.82,0),Vector3(.39,.46,.43)).rotation.z = side*.18
    piece(root,"sphere","snow",Vector3(side*.99,1.04,0),Vector3(.44,.10,.41))
   box(root,"ice",Vector3(0,.85,0),Vector3(2.42,.23,.69))
   box(root,"snow",Vector3(0,.986,0),Vector3(2.40,.065,.72))
   for shard: Vector3 in [Vector3(-.66,.35,.21),Vector3(-.46,.17,.13),Vector3(.17,.21,-.19),Vector3(.54,.42,.18)]:
    var icicle := piece(root,"spire","crystal",Vector3(shard.x,.75,shard.z),Vector3(.085,shard.y,.11))
    icicle.rotation.z = PI + shard.x*.12
  "aurora_basin":
   piece(root, "cylinder", "deep", Vector3(0, 0.09, 0), Vector3(0.80, 0.18, 0.80))
   piece(root, "cylinder", "inset", Vector3(0, 0.19, 0), Vector3(0.66, 0.04, 0.66))
   for i in 8:
    var angle := TAU * i / 8.0
    var at := Vector3(cos(angle) * 0.62, 0.20, sin(angle) * 0.62)
    piece(root, "sphere", "snow", at, Vector3(0.15, 0.07, 0.15))
   crystal(root, Vector3(0, 0.21, 0), 0.72, 0.13)
 return root
