extends "res://scripts/decor/decor_skin.gd"
const Setting := preload("res://scripts/decor/landmark_setting.gd")
## Shared collisionless carriers for the garden's clock face, root and planting albedos.
var _meshes := {}
var _finishes := {}

func _init(dial: Texture2D, wood: Texture2D, planting: Texture2D) -> void:
 skin_id = "meridian_garden"
 # The first two landmarks supply the shared upright and span choices for Auto.
 var categories := {
  "small": ["sundial", "fern_bed", "fern_coil"],
  "medium": ["hourflower", "equatorial_dial", "seedpod_cup", "reading_bench"],
  "large": ["dial_bed", "root_pillar", "petal_wheel"],
  "landmark": ["garden_terrace", "sighting_arch", "water_clock"],
 }
 for size: String in categories:
  pools[size] = {"surface": categories[size], "edge": categories[size], "either": categories[size]}
 factory = model
 for entry: Array in [["limestone","d7c6a9"], ["bronze","a9754d"], ["copper","c69666"],
   ["patina","568775"], ["jade","376950"], ["leaf","729363"], ["amber","e3a34c"],
   ["water","469e9d"], ["ceramic","94bcaa"], ["park_stone","8c927f"], ["gravel","bdab86"],
   ["hedge","365943"], ["myrtle","527854"], ["crown_dark","385f4f"], ["crown_light","738e5d"],
   ["flower","d69583"]]:
  var mat := StandardMaterial3D.new()
  mat.resource_name = "Meridian Garden " + str(entry[0])
  mat.albedo_color = Color(entry[1])
  mat.roughness = 0.88
  if entry[0] in ["jade", "leaf", "amber","crown_dark","crown_light"]: mat.cull_mode = BaseMaterial3D.CULL_DISABLED
  _finishes[entry[0]] = mat
 for entry: Array in [["dial",dial], ["bark",wood], ["fern",planting]]:
  var mat := StandardMaterial3D.new()
  mat.albedo_texture = entry[1]
  mat.resource_name = "Meridian Garden " + str(entry[0])
  mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  mat.roughness = 0.90
  mat.cull_mode = BaseMaterial3D.CULL_DISABLED
  _finishes[entry[0]] = mat
 for key: String in ["fern", "jade", "leaf", "amber","hedge","myrtle","crown_dark","crown_light","flower"]:
  _finishes[key].set_meta("atmosphere_hue", "foliage")
 for key: String in ["park_stone","gravel"]: _finishes[key].set_meta("atmosphere_hue","background")
 var palette := preload("res://scripts/themes/theme_atmosphere.gd")
 for id: String in ["bronze","copper","dial"]:
  palette.color(_finishes[id], "clockwork_tint", "tint")
 for id: String in ["limestone","ceramic","gravel","park_stone"]:
  palette.color(_finishes[id], "observatory_stone", "tint")
 palette.color(_finishes.flower, "flower_petals")
 var pond := ShaderMaterial.new()
 pond.shader = preload("res://scripts/themes/meridian_pond.gdshader")
 pond.set_meta("atmosphere_hue","background")
 _finishes["pond"] = pond
 var ground := ShaderMaterial.new()
 ground.shader = preload("res://scripts/themes/meridian_park.gdshader")
 ground.set_shader_parameter("planting",planting)
 ground.set_shader_parameter("pavers",preload("res://scripts/themes/dreamcast_textures.gd").texture("res://assets/textures/meridian_garden/1B.png"))
 ground.set_meta("atmosphere_hue","background")
 _finishes["park"] = ground

func slot_model(slot_type: String, variant: String) -> Node3D:
 if slot_type == "landmark":
  if variant == "water_clock": return Setting.mount(model(variant), .45, _finishes.limestone, true)
  if variant == "sighting_arch": return Setting.mount(model(variant), .45, _finishes.limestone)
  var garden := Setting.mount(model(variant), .28, _finishes.hedge)
  for side: int in [-1,1]:
   Setting.place(garden, model("hourflower"), .62, Vector3(side*1.05,.096,0))
  return garden
 # The presenter applies the Act cell scale to the returned anchor.
 var anchor := Node3D.new()
 var prop := model(variant)
 var span: float = {"small": 0.53, "medium": 0.72, "large": 0.79}.get(slot_type, 1.0)
 prop.scale *= span
 anchor.add_child(prop)
 return anchor

func model(id: String) -> MeshInstance3D:
 if not _meshes.has(id):
  var parts := {}
  match id:
   "sundial": _dial(parts, Vector3.ZERO, 0.88)
   "fern_bed": _bed(parts, Vector3.ZERO, 0.60, true)
   "dial_bed":
    _bed(parts, Vector3.ZERO, 0.94)
    _dial(parts, Vector3(-0.15,0.27,0.20), 0.85)
   "garden_terrace": _terrace(parts)
   "fern_coil": _fern_coil(parts)
   "hourflower": _hourflower(parts)
   "equatorial_dial": _equatorial_dial(parts)
   "seedpod_cup": _seedpod_cup(parts)
   "reading_bench": _reading_bench(parts)
   "root_pillar": _root_pillar(parts)
   "petal_wheel": _petal_wheel(parts)
   "sighting_arch": _sighting_arch(parts)
   "water_clock": _water_clock(parts)
   "clock_parterre": _clock_parterre(parts)
   "lily_court": _lily_court(parts)
   "clock_spring":
    _water_clock(parts)
    _drum(parts,"park_stone",Vector3.UP*0.058,2.38,2.42,0.12,28)
    _drum(parts,"pond",Vector3.UP*0.125,2.30,2.30,0.035,28)
    for i in 3:
     _sector(parts,"myrtle",Vector3.UP*0.12,2.15,2.39,i*TAU/3.0+0.12,1.56,0.18)
   "fern_grove": _fern_grove(parts)
   "herb_border": _herb_border(parts)
   "garden_foot":
    _drum(parts,"park_stone",Vector3.DOWN*0.55,0.19,0.17,0.90,10)
    _drum(parts,"bronze",Vector3.DOWN*0.11,0.22,0.25,0.048,10)
    _drum(parts,"park_stone",Vector3.DOWN*0.066,0.25,0.48,0.065,12)
    _drum(parts,"patina",Vector3.DOWN*0.020,0.48,0.50,0.040,12)
  var mesh := ArrayMesh.new()
  for surface: SurfaceTool in parts.values(): surface.commit(mesh)
  mesh.resource_name = "Meridian Garden " + id
  _meshes[id] = mesh
 var result := MeshInstance3D.new()
 result.name = id.to_pascal_case()
 result.mesh = _meshes[id]
 return result

func park_floor(size: Vector2) -> MeshInstance3D:
 var meadow := PlaneMesh.new()
 meadow.size = size
 meadow.material = _finishes["park"]
 var node := MeshInstance3D.new()
 node.mesh = meadow
 return node

func _surface(parts: Dictionary, finish: String, batch := "") -> SurfaceTool:
 var key := finish + batch
 if not parts.has(key):
  var surface := SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  surface.set_material(_finishes[finish])
  parts[key] = surface
 return parts[key]

func _primitive(parts: Dictionary, finish: String, mesh: PrimitiveMesh, at: Vector3, basis := Basis.IDENTITY) -> void:
 _surface(parts, finish).append_from(mesh, 0, Transform3D(basis, at))

func _drum(parts: Dictionary, finish: String, at: Vector3, bottom: float, top: float, height: float, sides := 12) -> void:
 var drum := CylinderMesh.new()
 drum.bottom_radius = bottom
 drum.top_radius = top
 drum.height = height
 drum.radial_segments = sides
 drum.rings = 0
 _primitive(parts, finish, drum, at)

func _dial(parts: Dictionary, base: Vector3, size: float) -> void:
 _drum(parts, "limestone", base + Vector3.UP*0.12*size, 0.32*size, 0.25*size, 0.24*size)
 _drum(parts, "patina", base + Vector3.UP*0.33*size, 0.21*size, 0.18*size, 0.24*size)
 var center := base + Vector3.UP*0.47*size
 var tilt := Basis(Vector3.RIGHT, 0.36)
 var case_mesh := BoxMesh.new()
 case_mesh.size = Vector3(0.52,0.066,0.52)*size
 _primitive(parts, "bronze", case_mesh, center, tilt)
 var face := QuadMesh.new()
 face.size = Vector2.ONE*0.505*size
 _primitive(parts, "dial", face, center + tilt.y*0.034*size, tilt * Basis(Vector3.RIGHT,-PI*0.5))
 # The gnomon needs a profile even when the dial is edge-on.
 var foot := center + tilt.y*.036*size
 var tip := foot + tilt*Vector3(0,.20,-.11)*size
 _rod(parts,"copper",foot,tip,.038*size,.016*size,5)
 _rod(parts,"bronze",foot+tilt.z*.17*size,tip,.019*size,.011*size,5)

func _leaf(parts: Dictionary, at: Vector3, heading: float, span: float, lift: float, width: float) -> void:
 var dir := Vector3(cos(heading),0,sin(heading))
 var across := Vector3(-dir.z,0,dir.x)
 var mid := at + dir*span*0.45 + Vector3.UP*lift*0.73
 var tip := at + dir*span + Vector3.UP*lift
 var ridge := mid + Vector3.UP * width*0.37
 for side: int in [-1, 1]:
  var edge := mid + across*width*side
  # Fronds use unindexed triangles. The flower stems use indexed primitives.
  var surface := _surface(parts, "jade" if side < 0 else "leaf", " fronds")
  for triangle: Array in [[at,ridge,edge],[edge,ridge,tip]]:
   var normal: Vector3 = (Vector3(triangle[1])-Vector3(triangle[0])).cross(Vector3(triangle[2])-Vector3(triangle[0])).normalized()
   if normal.y < 0: normal = -normal
   for v: Vector3 in triangle:
    surface.set_normal(normal)
    surface.set_uv(Vector2.ZERO)
    surface.add_vertex(v)

func _root(parts: Dictionary, points: PackedVector3Array, radii: PackedFloat32Array) -> void:
 # A continuous bark chart follows the bent spine through each change of direction.
 var rings: Array[PackedVector3Array] = []
 var station := 0.0
 var surface := _surface(parts, "bark")
 for i in points.size():
  var tangent := (points[mini(i+1,points.size()-1)] - points[maxi(i-1,0)]).normalized()
  var across := tangent.cross(Vector3.BACK).normalized()
  var out := tangent.cross(across)
  var circle := PackedVector3Array()
  for j in 9:
   var a := TAU*j/8.0
   circle.append(points[i] + (across*cos(a) + out*sin(a))*radii[i])
  rings.append(circle)
  if i == 0: continue
  var next := station + points[i].distance_to(points[i-1])
  for j in 8:
   var normal := ((circle[j] + circle[j+1])*0.5 - points[i]).normalized()
   for corner: Vector2i in [Vector2i(0,0),Vector2i(1,1),Vector2i(1,0),Vector2i(0,0),Vector2i(0,1),Vector2i(1,1)]:
    surface.set_normal(normal)
    surface.set_uv(Vector2((j+corner.x)/8.0, -(next if corner.y else station)/0.82))
    surface.add_vertex(rings[i-1+corner.y][j+corner.x])
  station = next

func _bed(parts: Dictionary, base: Vector3, radius: float, small := false) -> void:
 _drum(parts, "limestone", base + Vector3.UP*0.10*radius, radius*0.91, radius, 0.2*radius)
 _drum(parts, "copper", base + Vector3.UP*0.219*radius, radius, radius, 0.045*radius)
 # A full planar UV disk keeps the planting scale independent of the pot's side UVs.
 var bed := _surface(parts, "fern")
 var top := base + Vector3.UP*radius*0.244
 for i in 12:
  for angle: float in [-1.0, TAU*i/12.0, TAU*(i+1)/12.0]:
   var xy := Vector2.ZERO if angle < 0.0 else Vector2(cos(angle),sin(angle))
   bed.set_normal(Vector3.UP)
   bed.set_uv(xy*0.5+Vector2.ONE*0.5)
   bed.add_vertex(top + Vector3(xy.x,0,xy.y)*0.97*radius)
 var root_base := top + Vector3(0.40,0,-0.25)*radius
 var knots := PackedVector3Array()
 for offset: Vector3 in [Vector3(-0.7,-0.03,0.49), Vector3(-0.24,0.13,0.19), Vector3(0,0.39,0), Vector3(-0.07,0.61,-0.12), Vector3(0.14,0.75,-0.19)]:
  knots.append(root_base + offset*radius)
 var radii := PackedFloat32Array([0.031,0.13,0.18,0.11,0.045])
 for i in radii.size(): radii[i] *= radius
 _root(parts, knots, radii)
 var centers := PackedVector3Array([Vector3(0.37,0,-0.18),Vector3(-0.42,0,-0.32),Vector3(0.21,0,0.40)])
 for clump in centers.size():
  var center := top + centers[clump]*radius
  for i in 5:
   _leaf(parts, center, TAU*i/5.0+clump, radius*(0.26+0.04*(i%3)), radius*(0.13+0.12*(i%2)),0.074*radius)
  for i in 2:
   var spike := center + Vector3(i*0.085,0.12+i*0.045,0)*radius
   _drum(parts, "leaf", spike, radius*0.012, radius*0.012, radius*0.26, 5)
   if small:
    # One gold seed head reads against the existing painted fern disk.
    _drum(parts, "amber", spike+Vector3.UP*0.147*radius, radius*0.055, radius*0.031, radius*0.118, 5)
    continue
   for tier in 3:
    var bloom := spike + Vector3(0.022*(1 if tier%2 else -1),0.11+tier*0.037,0)*radius
    _drum(parts,"amber",bloom,radius*(0.041-tier*0.005),radius*(0.031-tier*0.005),0.044*radius,5)

func _terrace(parts: Dictionary) -> void:
 _drum(parts,"limestone",Vector3(0,0.3,0),1.60,1.88,0.60)
 _drum(parts,"patina",Vector3(0,0.64,0),1.90,1.90,0.09)
 _bed(parts, Vector3(0,0.69,0), 1.86)
 var center := Vector3(-0.32,1.14,-0.42)
 for i in 4:
  var angle := TAU*i/4.0+PI/4.0
  var at := center + Vector3(cos(angle),0,sin(angle))*0.72
  _drum(parts,"limestone",at+Vector3.UP*0.64,0.095,0.074,1.28,8)
  _drum(parts,"copper",at+Vector3.UP*1.22,0.115,0.115,0.07,8)
 _drum(parts,"bronze",center+Vector3.UP*1.29,0.95,0.95,0.075)
 var dome := SphereMesh.new()
 dome.is_hemisphere = true
 dome.radius = 0.89
 dome.height = 0.60
 dome.radial_segments = 12
 dome.rings = 4
 _primitive(parts,"patina",dome,center+Vector3.UP*1.32)
 var crown := center + Vector3.UP*1.32
 for rib in 6:
  var a := TAU*rib/6.0
  var radial := Vector3(cos(a),0,sin(a))
  for j in 4:
   var t := PI*0.5*j/4.0
   var u := PI*0.5*(j+1)/4.0
   var start := crown + radial*(0.895*cos(t)) + Vector3.UP*(0.602*sin(t))
   var end := crown + radial*(0.895*cos(u)) + Vector3.UP*(0.602*sin(u))
   _rod(parts, "copper", start, end, 0.024, 0.024, 5)
 _drum(parts,"copper",crown+Vector3.UP*0.65,0.055,0.006,0.11,8)
 for i in 2:
  var ring := TorusMesh.new()
  ring.inner_radius = 0.32
  ring.outer_radius = 0.36
  ring.rings = 20
  ring.ring_segments = 5
  _primitive(parts,"copper",ring,center+Vector3.UP*0.72,Basis(Vector3.RIGHT,1.27) if i == 0 else Basis(Vector3.BACK,0.48))
 _drum(parts,"bronze",center+Vector3.UP*0.24,0.14,0.055,0.47,8)

func _block(parts: Dictionary, finish: String, at: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
 var box := BoxMesh.new()
 box.size = size
 _primitive(parts, finish, box, at, basis)

func _garden_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
 var normal := (d-b).cross(c-a).normalized()
 for point: Vector3 in [a,b,c,a,c,d]:
  surface.set_normal(normal)
  surface.set_uv(Vector2(point.x,point.z)*0.45)
  surface.add_vertex(point)

func _sector(parts: Dictionary, finish: String, at: Vector3, inner: float, outer: float, start: float, sweep: float, height: float) -> void:
 var surface := _surface(parts,finish," sectors")
 var count := maxi(2,ceili(absf(sweep)*outer/0.46))
 var up := Vector3.UP*height
 for i in count:
  var a := start+sweep*i/count
  var b := start+sweep*(i+1)/count
  var u := Vector3(cos(a),0,sin(a))
  var v := Vector3(cos(b),0,sin(b))
  var lo := at+u*inner
  var hi := at+u*outer
  var next_lo := at+v*inner
  var next_hi := at+v*outer
  _garden_quad(surface,lo+up,hi+up,next_hi+up,next_lo+up)
  _garden_quad(surface,hi+up,hi,next_hi,next_hi+up)
  _garden_quad(surface,next_lo+up,next_lo,lo,lo+up)
  if i == 0: _garden_quad(surface,lo,hi,hi+up,lo+up)
  if i == count-1: _garden_quad(surface,next_hi,next_lo,next_lo+up,next_hi+up)

func _clock_parterre(parts: Dictionary) -> void:
 # Four clipped hedge quarters open onto the paths through the hour dial.
 _drum(parts,"park_stone",Vector3.UP*0.18,2.95,2.99,0.36,32)
 _drum(parts,"gravel",Vector3.UP*0.365,2.99,2.91,0.10,32)
 var top := Vector3.UP*0.415
 for i in 4:
  var start := PI*0.5*i+0.12
  _sector(parts,"hedge",top,2.02,2.75,start,1.31,0.20)
  _sector(parts,"myrtle",top+Vector3.UP*0.20,2.09,2.66,start+0.025,1.26,0.09)
 _drum(parts,"patina",Vector3.UP*0.45,1.74,1.74,0.07,36)
 _drum(parts,"park_stone",Vector3.UP*0.493,1.66,1.66,0.035,36)
 for i in 12:
  var turn := Basis(Vector3.UP,TAU*i/12.0)
  var length := 0.41 if i%3 == 0 else 0.22
  _block(parts,"copper",Vector3.UP*0.53+turn.z*(1.60-length*0.5),Vector3(0.077,0.047,length),turn)
 var globe := Vector3.UP*1.65
 _drum(parts,"bronze",Vector3.UP*0.72,0.46,0.24,0.43)
 _drum(parts,"patina",Vector3.UP*1.03,0.19,0.21,0.28)
 _hoop(parts,"bronze",globe,0.96,0.080,Basis(Vector3.RIGHT,1.18))
 _hoop(parts,"patina",globe,0.79,0.075,Basis(Vector3.BACK,0.63))
 _hoop(parts,"copper",globe,0.66,0.040,Basis(Vector3.FORWARD,0.55)*Basis(Vector3.RIGHT,1.17))
 var axis := Vector3(0.57,0.79,-0.23).normalized()
 _rod(parts,"bronze",globe-axis*0.98,globe+axis*1.13,0.045,0.057)
 _rod(parts,"amber",globe+axis*1.11,globe+axis*1.42,0.115,0.008)
 var sun := SphereMesh.new()
 sun.radius = 0.255
 sun.height = 0.51
 sun.radial_segments = 10
 sun.rings = 4
 _primitive(parts,"amber",sun,globe)

func _lily_court(parts: Dictionary) -> void:
 # One open water mirror with a staggered planting crescent and floating lilies.
 _drum(parts,"park_stone",Vector3.UP*0.13,2.53,2.65,0.26,28)
 _drum(parts,"gravel",Vector3.UP*0.30,2.65,2.57,0.08,28)
 _drum(parts,"patina",Vector3.UP*0.37,2.07,2.07,0.08,28)
 _drum(parts,"pond",Vector3.UP*0.422,1.98,1.98,0.036,28)
 for i in 3:
  _sector(parts,"hedge",Vector3.UP*0.34,2.14,2.48,1.08+i*0.97,0.85,0.23+0.06*(i%2))
 for i in 5:
  var angle := i*1.29
  var radius := 0.92+0.39*(i%2)
  var pad := Vector3(radius*cos(angle),0.445,radius*sin(angle))
  _sector(parts,"myrtle",pad,0.018,0.27+0.06*(i%3),angle,5.62,0.025)
  if i%2 == 0:
   for petal in 5:
    var theta := TAU*petal/5.0
    _rod(parts,"flower",pad+Vector3.UP*0.055,pad+Vector3(0.135*cos(theta),0.15,0.135*sin(theta)),0.074,0.016,5)

func _herb_border(parts: Dictionary) -> void:
 var bed := Vector3(-1.65,0,0)
 _sector(parts,"park_stone",bed,1.31,2.54,-1.23,2.46,0.15)
 _sector(parts,"hedge",bed+Vector3.UP*0.15,1.40,2.44,-1.20,2.40,0.08)
 for i in 7:
  var a := -1.04+i*0.35
  var base := bed+Vector3(cos(a),0,sin(a))*(1.85+0.17*(i%2))+Vector3.UP*0.23
  for j in 5: _leaf(parts,base,j*TAU/5.0+i,0.40,0.22+0.18*(j%2),0.115)
  var stalk := base+Vector3.UP*(0.66+0.12*(i%3))
  _rod(parts,"myrtle",base,stalk,0.039,0.025,5)
  for j in 3:
   var head := stalk-Vector3.UP*j*0.106+Vector3(cos(j*2.7),0,sin(j*2.7))*0.065
   _drum(parts,"flower" if i%3 == 1 else "amber",head,0.072,0.105,0.13,6)

func _fern_grove(parts: Dictionary) -> void:
 for tree in 2:
  var base := Vector3(-0.49,0,-0.33) if tree == 0 else Vector3(0.76,0,0.55)
  var size := 1.0 if tree == 0 else 0.69
  var crown := base+Vector3(0.21,2.37,-0.16)*size
  _drum(parts,"hedge",base+Vector3.UP*0.04,0.65*size,0.57*size,0.08,9)
  _root(parts,PackedVector3Array([base,base+Vector3(-0.15,0.62,0.10)*size,base+Vector3(0.14,1.62,0)*size,crown]),
   PackedFloat32Array([0.27*size,0.19*size,0.145*size,0.105*size]))
  for i in 9:
   var a := TAU*i/9.0+tree*0.9
   var radial := Vector3(cos(a),0,sin(a))
   var lateral := Vector3(-radial.z,0,radial.x)
   var reach := (1.13+0.31*(i%3))*size
   var previous := PackedVector3Array()
   # Keep all nine tips and their staggered reach. One pair of side
   # blades per frond carries the sawtooth outline at the play camera.
   for step in 5:
    var t := step/4.0
    var tip := crown+radial*(t*reach)+Vector3.UP*(sin(PI*t)*0.39-t*t*0.46)*size
    var width := sin(PI*t)*(0.37 if step%2 == 0 else 0.29)*size
    var row := PackedVector3Array([tip-lateral*width,tip+Vector3.UP*width*0.34,tip+lateral*width])
    if step > 0:
     for face in 2:
      var finish := "crown_light" if (face+i)%3 == 0 else "crown_dark"
      _garden_quad(_surface(parts,finish," canopy"),previous[face],row[face],row[face+1],previous[face+1])
    if step == 2:
     for side: int in [-1,1]:
      var middle := tip+lateral*side*width*0.70
      var blade := tip+radial*0.24*size+lateral*side*(width+0.19*size)-Vector3.UP*0.08*size
      _garden_quad(_surface(parts,"crown_light" if side < 0 else "crown_dark"," canopy"),
       tip-radial*0.12*size,middle+Vector3.UP*0.046,blade,tip+radial*0.07*size)
    previous = row

func _rod(parts: Dictionary, finish: String, a: Vector3, b: Vector3, bottom: float, top: float, sides := 8) -> void:
 var cylinder := CylinderMesh.new()
 cylinder.radial_segments = sides
 cylinder.rings = 0
 cylinder.bottom_radius = bottom
 cylinder.top_radius = top
 cylinder.height = a.distance_to(b)
 _primitive(parts, finish, cylinder, (a+b)*0.5, Basis(Quaternion(Vector3.UP, (b-a).normalized())))

func _hoop(parts: Dictionary, finish: String, at: Vector3, radius: float, thickness: float, basis: Basis) -> void:
 var ring := TorusMesh.new()
 ring.rings = 20
 ring.ring_segments = 6
 ring.inner_radius = radius - thickness
 ring.outer_radius = radius + thickness
 _primitive(parts, finish, ring, at, basis)

func _fern_coil(parts: Dictionary) -> void:
 # Uneven fans grow directly from a pair of overlapping mounds.
 _drum(parts,"jade",Vector3(-.105,.036,-.018),.26,.17,.072,7)
 _drum(parts,"leaf",Vector3(.126,.027,.077),.195,.12,.054,6)
 var center := Vector3(0, 0.52, 0)
 var last := Vector3(-.25,.04,0)
 for i in 12:
  var a := PI - i*0.47
  var radius := 0.30 - i*0.020
  var tip := center + Vector3(cos(a)*radius, sin(a)*radius, 0)
  _rod(parts, "bronze", last, tip, 0.043, 0.041, 6)
  last = tip
 for i in 6:
  _leaf(parts,Vector3(-.075,.062,.015),i*1.05,.31+.06*(i%3),.12+.09*(i%2),.098)
 var shoot := Vector3(.135,.035,.075)
 for offset: Vector3 in [Vector3(.27,.20,.10),Vector3(.24,.29,.12),Vector3(.16,.27,.11)]:
  _rod(parts,"copper",shoot,offset,.027,.023,6)
  shoot = offset

func _petal(parts: Dictionary, finish: String, at: Vector3, radial: Vector3, reach: float, width: float, depth: float) -> void:
 # A broad pointed blade presents a petal face to the play camera.
 var axis := radial.normalized()
 var cross_axis := Vector3.BACK.cross(axis).normalized()
 var shape := SphereMesh.new()
 shape.radial_segments = 6
 shape.rings = 1
 shape.radius = 1.0
 shape.height = 2.0
 var frame := Basis(cross_axis, axis, cross_axis.cross(axis))
 _primitive(parts, finish, shape, at + axis*reach*0.50, frame.scaled_local(Vector3(width, reach*0.50, depth)))

func _hourflower(parts: Dictionary) -> void:
 _drum(parts,"limestone",Vector3.UP*0.10,0.30,0.24,0.20,8)
 var head := Vector3(0, 0.78, 0)
 _rod(parts,"patina",Vector3.UP*0.17,head,0.083,0.055)
 _leaf(parts, Vector3(0,0.34,0), 0.32, 0.43, 0.20, 0.12)
 _leaf(parts, Vector3(0,.27,0), 3.48, .34, .18, .19)
 var tilt := Basis(Vector3.RIGHT, -0.55)
 for i in 6:
  var a := TAU*i/6.0
  _petal(parts,"amber" if i%2 == 0 else "copper",head,tilt*Vector3(cos(a),sin(a),0),0.42,0.135,0.074)
 _rod(parts,"bronze",head-tilt.z*0.065,head+tilt.z*0.10,0.14,0.12)
 _rod(parts,"amber",head+tilt.z*.1,head+tilt.z*.17,.083,.045,6)

func _equatorial_dial(parts: Dictionary) -> void:
 _drum(parts,"limestone",Vector3.UP*0.09,0.36,0.30,0.18)
 _drum(parts,"patina",Vector3.UP*0.28,0.21,0.14,0.24)
 var center := Vector3.UP*0.70
 var tilt := Basis(Vector3.BACK,0.52)*Basis(Vector3.RIGHT,-0.25)
 _hoop(parts,"bronze",center,0.40,0.040,Basis(Vector3.RIGHT,PI*0.50))
 _hoop(parts,"patina",center,0.37,0.046,tilt)
 _rod(parts,"copper",center-tilt.y*0.43,center+tilt.y*0.44,0.038,0.032)
 _rod(parts,"amber",center+tilt.y*0.43,center+tilt.y*0.55,0.073,0.006)

func _bowl(parts: Dictionary, lip: Vector3, radius: float) -> void:
 _drum(parts,"patina",lip-Vector3.UP*radius*0.30,radius*0.37,radius,radius*0.60,10)
 _drum(parts,"copper",lip,radius*1.03,radius*1.03,radius*0.10,10)
 _drum(parts,"water",lip+Vector3.UP*radius*0.055,radius*0.89,radius*0.89,radius*0.018,10)
 # Folded sepals rise around the rim of the seedpod. Leave the waterline visible.
 for i in 5:
  var a := TAU*i/5.0
  var out := Vector3(cos(a),0,sin(a))
  var bottom := lip + out*(radius*0.49) - Vector3.UP*radius*0.45
  var tip := lip + out*(radius*1.05) + Vector3.UP*radius*0.25
  _petal(parts,"ceramic",bottom,(tip-bottom).normalized(),bottom.distance_to(tip),radius*0.15,radius*0.08)
 _hoop(parts,"ceramic",lip+Vector3(-0.15,0.073,-0.07)*radius,radius*0.26,radius*0.018,Basis.IDENTITY)

func _seedpod_cup(parts: Dictionary) -> void:
 _drum(parts,"limestone",Vector3.UP*0.08,0.38,0.34,0.16,10)
 _drum(parts,"bronze",Vector3.UP*0.35,0.13,0.11,0.41,8)
 _bowl(parts,Vector3.UP*0.65,0.43)
 # A sculpted copper float beside the graduated stem.
 _drum(parts,"copper",Vector3(.09,.672,.05),.102,.14,.12,8)
 _drum(parts,"amber",Vector3(.09,.765,.05),.14,.024,.07,8)
 var gauge := Vector3(-0.24,0.66,-0.10)
 _rod(parts,"copper",gauge,gauge+Vector3.UP*0.38,0.031,0.031,6)
 for i in 3:
  _block(parts,"bronze",gauge+Vector3(0.042,0.10+i*0.105,0),Vector3(0.12,0.029,0.05))

func _reading_bench(parts: Dictionary) -> void:
 for side: int in [-1,1]:
  var x := side*0.43
  _block(parts,"limestone",Vector3(x,0.17,0),Vector3(0.20,0.34,0.50))
  _rod(parts,"bronze",Vector3(x,0.29,-0.15),Vector3(x,0.66,-0.20),0.044,0.036)
 _block(parts,"limestone",Vector3.UP*0.36,Vector3(1.34,0.11,0.52))
 _block(parts,"patina",Vector3(0,0.60,-0.20),Vector3(1.28,0.16,0.073),Basis(Vector3.RIGHT,-0.14))
 # An open folio on one end of the reading bench.
 for page: float in [-1.0,1.0]:
  var at := Vector3(-.22+page*.099,.443,.022)
  var hinge := Basis(Vector3.BACK,page*.17)
  _block(parts,"bronze",at,Vector3(.209,.025,.26),hinge)
  _block(parts,"limestone",at+hinge.y*.023,Vector3(.184,.032,.235),hinge)
 for side: int in [-1,1]:
  _block(parts,"copper",Vector3(side*0.59,0.48,0),Vector3(0.072,0.085,0.43))
  _rod(parts,"bronze",Vector3(side*0.59,0.39,0.16),Vector3(side*0.59,0.50,0.16),0.033,0.033)

func _root_pillar(parts: Dictionary) -> void:
 # Leave a chipped corner between the two exposed roots.
 _block(parts,"limestone",Vector3(-.145,.12,0),Vector3(.62,.24,.82))
 _block(parts,"limestone",Vector3(.31,.105,-.145),Vector3(.29,.21,.53))
 _block(parts,"limestone",Vector3(.32,.058,.285),Vector3(.21,.116,.195),Basis(Vector3.UP,.31))
 _drum(parts,"limestone",Vector3.UP*0.91,0.31,0.26,1.42,8)
 _drum(parts,"bronze",Vector3.UP*1.62,0.42,0.42,0.10,8)
 _drum(parts,"ceramic",Vector3.UP*1.72,0.40,0.23,0.14,8)
 var spine := PackedVector3Array()
 var widths := PackedFloat32Array()
 for i in 10:
  var a := i*0.64
  var r := 0.39 - 0.014*i
  spine.append(Vector3(cos(a)*r,0.14+i*0.17,sin(a)*r))
  widths.append(0.14 - 0.007*i)
 _root(parts,spine,widths)
 _root(parts,PackedVector3Array([spine[1],Vector3(.246,.198,.32),Vector3(.201,.071,.48),Vector3(.095,.012,.535)]),
  PackedFloat32Array([.104,.094,.062,.018]))
 _root(parts,PackedVector3Array([spine[1],Vector3(.43,.209,.179),Vector3(.51,.066,.244),Vector3(.55,.012,.34)]),
  PackedFloat32Array([.103,.083,.05,.016]))
 for i in 5:
  _leaf(parts,Vector3(0,1.78,0),TAU*i/5.0,0.45,0.18+(i%2)*0.14,0.10)

func _petal_wheel(parts: Dictionary) -> void:
 _block(parts,"limestone",Vector3.UP*0.12,Vector3(1.70,0.24,0.88))
 _block(parts,"water",Vector3.UP*0.245,Vector3(1.51,0.024,0.65))
 var center := Vector3.UP*0.87
 for side: int in [-1,1]:
  var z := side*0.36
  _rod(parts,"bronze",Vector3(-0.30,0.25,z),center+Vector3.BACK*z,0.075,0.055)
  _rod(parts,"bronze",Vector3(0.30,0.25,z),center+Vector3.BACK*z,0.075,0.055)
 _hoop(parts,"copper",center,0.48,0.048,Basis(Vector3.RIGHT,PI*0.50))
 for i in 8:
  var a := TAU*i/8.0
  var out := Vector3(cos(a),sin(a),0)
  _rod(parts,"bronze",center,center+out*0.43,0.042,0.030,6)
  _petal(parts,"ceramic" if i%2 else "patina",center+out*0.29,out,0.41,0.12,0.16)
 _rod(parts,"copper",center-Vector3.BACK*0.39,center+Vector3.BACK*0.39,0.102,0.102)

func _sighting_arch(parts: Dictionary) -> void:
 # Keep the middle open beneath the suspended sighting ring.
 for side: int in [-1,1]:
  var foot := Vector3(side*2.42,0,0)
  _drum(parts,"limestone",foot+Vector3.UP*0.19,0.67,0.62,0.38,10)
  _drum(parts,"bronze",foot+Vector3.UP*0.40,0.64,0.60,0.10,10)
  var path := PackedVector3Array([foot+Vector3(0,0.39,0),Vector3(side*2.43,1.06,0.10),
   Vector3(side*2.13,1.85,-0.06),Vector3(side*1.57,2.50,0.12),Vector3(side*0.84,2.77,0.03),Vector3(0,2.81,0)])
  _root(parts,path,PackedFloat32Array([0.38,0.34,0.30,0.25,0.20,0.15]))
  for i in 4:
   _leaf(parts,path[3]+Vector3.UP*0.10,TAU*i/4.0+side,0.60,0.28+(i%2)*0.18,0.18)
 var center := Vector3.UP*2.15
 _hoop(parts,"copper",center,0.53,0.065,Basis(Vector3.RIGHT,PI*0.5))
 _rod(parts,"bronze",Vector3.UP*2.63,Vector3.UP*2.82,0.090,0.090)
 _rod(parts,"copper",center-Vector3.RIGHT*0.51,center+Vector3.RIGHT*0.51,0.029,0.029)
 _rod(parts,"amber",center-Vector3.UP*0.45,center+Vector3.UP*0.45,0.027,0.027)

func _water_clock(parts: Dictionary) -> void:
 _drum(parts,"limestone",Vector3.UP*0.16,1.54,1.48,0.32)
 _drum(parts,"bronze",Vector3.UP*0.34,1.48,1.46,0.09)
 var lips := [Vector3(-0.79,2.86,-0.20),Vector3(0,1.91,0.16),Vector3(0.85,0.95,-0.04)]
 for i in lips.size():
  var lip: Vector3 = lips[i]
  var radius := 0.54+i*0.12
  var base := Vector3(lip.x,0.38,lip.z)
  _rod(parts,"limestone",base,lip-Vector3.UP*radius*0.46,0.17,0.105)
  _bowl(parts,lip,radius)
  if i+1 < lips.size():
   var next: Vector3 = lips[i+1]
   var towards := Vector3(next.x-lip.x,0,next.z-lip.z).normalized()
   var spout := lip+towards*(radius+0.13)
   _rod(parts,"copper",lip+towards*radius*0.78,spout,0.090,0.078)
   _rod(parts,"water",Vector3(spout.x,next.y+0.035,spout.z),spout,0.050,0.050)
