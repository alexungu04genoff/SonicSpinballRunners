extends "res://scripts/decor/decor_skin.gd"
const Setting := preload("res://scripts/decor/landmark_setting.gd")
## Collisionless stage dressing. Instances of each prop share one mesh.
var _meshes := {}
var _enamel := StandardMaterial3D.new()
var _brass := StandardMaterial3D.new()
var _gold := StandardMaterial3D.new()
var _glass := StandardMaterial3D.new()
var _windows := StandardMaterial3D.new()
var _pipes := StandardMaterial3D.new()
var _roof := StandardMaterial3D.new()
var _indigo := StandardMaterial3D.new()
var _ivory := StandardMaterial3D.new()
var _violet := StandardMaterial3D.new()
var _city_wall := StandardMaterial3D.new()
var _city_roof: ShaderMaterial
var _city_metal := StandardMaterial3D.new()
var _city_trim := StandardMaterial3D.new()
var _city_windows := ShaderMaterial.new()
var _lower_city := StandardMaterial3D.new()
var _projector_lens := StandardMaterial3D.new()
var _shaft := QuadMesh.new()

func _init(glass: Texture2D, windows: Texture2D, pipes: Texture2D, roof: Texture2D) -> void:
 skin_id = "stardust_speedway"
 # Auto uses Landmark indices 0 and 1 for the upright and span roles.
 var sizes := {
  "small": ["organ", "speaker_beacon", "valve_wheel"],
  "medium": ["post", "semaphore", "keyboard", "metronome"],
  "large": ["tower", "return_manifold", "bass_horn"],
  "landmark": ["organ_spire", "octave_gantry", "shell_bandstand"],
 }
 for size: String in sizes:
  pools[size] = {"surface": sizes[size], "edge": sizes[size], "either": sizes[size]}
 factory = model
 for pair: Array in [[_enamel, "235658", 0.16], [_brass, "b4813e", 0.46], [_gold, "edbd68", 0.45],
   [_indigo, "343251", 0.20], [_ivory, "d6d2b1", 0.26], [_violet, "8171a7", 0.25]]:
  var mat: StandardMaterial3D = pair[0]
  mat.albedo_color = Color(pair[1])
  mat.metallic = pair[2]
  mat.roughness = 0.45
 _violet.cull_mode = BaseMaterial3D.CULL_DISABLED
 _glass.albedo_color = Color("676057")
 _glass.albedo_texture = glass
 _glass.emission_enabled = true
 _glass.emission = Color.WHITE
 _glass.emission_texture = glass
 _glass.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
 _glass.emission_energy_multiplier = 1.65
 _windows.albedo_texture = windows
 _pipes.albedo_texture = pipes
 _roof.albedo_texture = roof
 for entry: Array in [[_city_wall,"2b213b"],[_city_metal,"233a43"],[_lower_city,"a196a9"]]:
  var paint: StandardMaterial3D = entry[0]
  paint.albedo_color = Color(entry[1])
  paint.roughness = 0.90
  paint.set_meta("atmosphere_hue", "background")
 _city_trim.albedo_color = Color("85716a")
 _city_trim.roughness = 0.90
 var palette := preload("res://scripts/themes/theme_atmosphere.gd")
 palette.color(_city_trim,"district_trim")
 _city_windows.shader = preload("res://scripts/themes/stardust_windows.gdshader")
 _city_windows.set_shader_parameter("facade",windows)
 _city_windows.set_shader_parameter("tint",Color("c079ca"))
 _city_windows.set_shader_parameter("window_light",Color.BLACK)
 _city_windows.set_meta("atmosphere_hue","background")
 _city_windows.set_meta("atmosphere_emission_group","")
 palette.tag(_city_windows,"window_light","district_window_light","direct",{"shader":true})
 _projector_lens.albedo_color = Color("72e8ef")
 _projector_lens.emission_enabled = true
 _projector_lens.emission = Color("79fffa")
 _projector_lens.set_meta("atmosphere_hue","neon")
 var beam := ShaderMaterial.new()
 beam.shader = preload("res://scripts/themes/stardust_searchlight.gdshader")
 beam.set_meta("atmosphere_hue","neon")
 _shaft.material = beam
 var texture_set := preload("res://scripts/themes/dreamcast_textures.gd")
 _city_roof = _city_windows.duplicate()
 _city_roof.set_shader_parameter("is_roof",true)
 _city_roof.set_shader_parameter("facade",texture_set.texture("res://assets/textures/stardust_speedway/district-roofs.png"))
 _city_roof.set_shader_parameter("tint",Color("9b8fa8"))
 _city_roof.set_shader_parameter("skylight_strength",0.0)
 palette.tag(_city_roof,"skylight_strength","district_skylights","direct",{"shader":true})
 _lower_city.albedo_texture = texture_set.texture("res://assets/textures/stardust_speedway/lower-city.png")
 _lower_city.uv1_triplanar = true
 _lower_city.uv1_world_triplanar = true
 _lower_city.uv1_scale = Vector3.ONE*0.057
 _lower_city.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 for facade: Material in [_windows, _roof, _pipes, _indigo, _ivory, _violet, _gold, _enamel, _brass]: facade.set_meta("atmosphere_hue", "decor")
 for mat: StandardMaterial3D in [_glass, _windows, _pipes, _roof]:
  mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  mat.roughness = 0.75

func _decor_material(source: Material) -> Material:
 # Lamps use the authored amber emission even when a period recolors its architecture.
 if source == _glass: return source
 return super._decor_material(source)

func slot_model(slot_type: String, variant: String) -> Node3D:
 if slot_type == "landmark":
  if variant == "shell_bandstand": return Setting.mount(model(variant), .50, _brass, true)
  if variant == "octave_gantry": return Setting.mount(model(variant), .59, _enamel)
  var stage := Setting.mount(model(variant), .62, _enamel)
  for side: int in [-1,1]:
   Setting.place(stage, model("speaker_beacon"), .42, Vector3(side*1.23,.096,0))
  return stage
 # Authored slots often sit on the sliver of upper floor beside the launch lane.
 var anchor := Node3D.new()
 var prop := model(variant)
 var size: float = {"small": 0.34, "medium": 0.50, "large": 0.58}.get(slot_type, 1.0)
 prop.scale = Vector3.ONE * size
 anchor.add_child(prop)
 return anchor

func model(id: String) -> MeshInstance3D:
 if not _meshes.has(id):
  var parts := {}
  match id:
   "post": _post(parts)
   "tower":
    _cabinet(parts, Vector3.ZERO, Vector3(1.78, 0.88, 1.42), _windows)
    _cabinet(parts, Vector3(0, 0.9, 0), Vector3(1.36, 0.54, 1.03), _pipes)
    _round(parts,_gold,Vector3.UP*1.50,0.42,0.30,0.11)
    _tube(parts,_enamel,Vector3.UP*1.54,Vector3.UP*2.08,0.18,0.032)
   "organ":
    _cabinet(parts, Vector3.ZERO, Vector3(1.12, 0.46, 0.57), _pipes)
    for i in 4:
     # The small organ reads as four ascending bells above the painted pipes.
     var foot := Vector3((i-1.5)*0.22,0.485,-0.05)
     var height := 0.19+i*0.095
     _round(parts,_gold,foot+Vector3.UP*height*.5,.073,.098,height,Basis.IDENTITY,true)
     _round(parts,_indigo,foot+Vector3.UP*height,.070,.070,.006,Basis.IDENTITY,true)
   "plinth": _cabinet(parts, Vector3.ZERO, Vector3(1.34, 0.66, 0.92), _windows)
   "speaker_beacon": _speaker_beacon(parts)
   "valve_wheel": _valve_wheel(parts)
   "semaphore": _semaphore(parts)
   "keyboard": _keyboard(parts)
   "metronome": _metronome(parts)
   "return_manifold": _return_manifold(parts)
   "bass_horn": _bass_horn(parts)
   "organ_spire": _organ_spire(parts)
   "octave_gantry": _octave_gantry(parts)
   "shell_bandstand": _shell_bandstand(parts)
   "projector":
    _round(parts,_city_metal,Vector3.UP*0.10,0.42,0.34,0.20)
    _round(parts,_city_wall,Vector3.UP*0.32,0.23,0.31,0.27)
    _round(parts,_city_trim,Vector3.UP*0.51,0.31,0.26,0.14)
    _round(parts,_projector_lens,Vector3.UP*0.59,0.24,0.19,0.08)
   "speaker_works": _speaker_works(parts)
   "pump_gallery": _pump_gallery(parts)
   "signal_exchange": _signal_exchange(parts)
   "terrace_block": _terrace_block(parts)
   "chorus_hall": _chorus_hall(parts)
   "rail_podium": _block(parts,_city_roof,Vector3(0,-0.5,0),Vector3.ONE)
   "lower_city": _block(parts,_lower_city,Vector3(0,-0.5,0),Vector3.ONE)
  var merged := ArrayMesh.new()
  for surface: SurfaceTool in parts.values(): surface.commit(merged)
  merged.resource_name = "Stardust Speedway " + id
  _meshes[id] = merged
 var instance := MeshInstance3D.new()
 instance.name = id.capitalize()
 instance.mesh = _meshes[id]
 return instance

func _part(parts: Dictionary, mat: Material, primitive: PrimitiveMesh, center: Vector3, basis := Basis.IDENTITY) -> void:
 if not parts.has(mat):
  var surface := SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  surface.set_material(mat)
  parts[mat] = surface
 parts[mat].append_from(primitive, 0, Transform3D(basis, center))

func _block(parts: Dictionary, mat: Material, center: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
 var box := BoxMesh.new()
 box.size = size
 _part(parts, mat, box, center, basis)

func _round(parts: Dictionary, mat: Material, center: Vector3, bottom: float, top: float, height: float, basis := Basis.IDENTITY, inset := false) -> void:
 var cylinder := CylinderMesh.new()
 cylinder.radial_segments = 6 if inset else 8
 cylinder.cap_bottom = not inset
 cylinder.rings = 0
 cylinder.bottom_radius = bottom
 cylinder.top_radius = top
 cylinder.height = height
 _part(parts, mat, cylinder, center, basis)

func _tube(parts: Dictionary, mat: Material, start: Vector3, end: Vector3, bottom: float, top: float) -> void:
 var axis := Basis(Quaternion(Vector3.UP, (end-start).normalized()))
 _round(parts,mat,(start+end)*0.5,bottom,top,start.distance_to(end),axis)

func _hoop(parts: Dictionary, mat: Material, at: Vector3, axis: Vector3, radius: float, thickness: float) -> void:
 var ring := TorusMesh.new()
 ring.rings = 16 if radius > .5 else 12
 ring.ring_segments = 6 if radius > .5 else 4
 ring.inner_radius = radius-thickness
 ring.outer_radius = radius+thickness
 _part(parts,mat,ring,at,Basis(Quaternion(Vector3.UP,axis.normalized())))

func _flue(parts: Dictionary, foot: Vector3, height: float, radius: float) -> void:
 var top := foot + Vector3.UP*height
 _tube(parts,_brass,foot,top,radius,radius)
 # A dark mouth and lower lip distinguish the pipes from chimneys.
 var mouth := foot.lerp(top,.28)
 _block(parts,_indigo,mouth+Vector3.BACK*radius*.93,Vector3(radius*1.14,radius*.58,radius*.18))
 _block(parts,_gold,mouth+Vector3(0,-.34,1.0)*radius,Vector3(radius*1.24,radius*.14,radius*.32))
 _round(parts,_gold,top,radius*1.15,radius*1.15,radius*0.34)
 _round(parts,_indigo,top+Vector3.UP*radius*0.18,radius*0.82,radius*0.82,radius*0.04)

func _keys(parts: Dictionary, top: Vector3, octave_width: float, depth: float) -> void:
 # The C-major octave reads from above and along the leading edge.
 var width := octave_width/7.0
 for i in 7:
  var at := top + Vector3((i-3)*width,0,0)
  _block(parts,_ivory,at,Vector3(width*0.91,0.085,depth))
  if i in [0,1,3,4,5]:
   _block(parts,_indigo,at+Vector3(width*0.5,0.064,-depth*0.20),Vector3(width*0.58,0.070,depth*0.60))

func _sides(parts: Dictionary, mat: Material, center: Vector3, size: Vector3) -> void:
 # Each vertical face displays a complete painted module, including narrow ends.
 for face in 4:
  var basis := Basis(Vector3.UP, face * PI * 0.5)
  var quad := QuadMesh.new()
  quad.size = Vector2(size.x if face % 2 == 0 else size.z, size.y)
  var depth := size.z if face % 2 == 0 else size.x
  _part(parts, mat, quad, center + basis.z * depth * 0.5, basis)

func _cabinet(parts: Dictionary, base: Vector3, size: Vector3, face: Material) -> void:
 _sides(parts, face, base + Vector3.UP * size.y * 0.5, size)
 for height: float in [0.0, size.y]:
  _block(parts, _enamel, base + Vector3.UP * height, Vector3(size.x + 0.025, 0.046, size.z + 0.025))
 var lid := QuadMesh.new()
 lid.size = Vector2(size.x - 0.04, size.z - 0.04)
 _part(parts, _roof, lid, base + Vector3.UP * (size.y + 0.024), Basis(Vector3.RIGHT, -PI * 0.5))

func _post(parts: Dictionary) -> void:
 _round(parts, _enamel, Vector3(0, 0.08, 0), 0.205, 0.185, 0.16)
 _round(parts, _brass, Vector3(0, 0.194, 0), 0.170, 0.098, 0.07)
 _round(parts, _enamel, Vector3(0, 1.03, 0), 0.081, 0.061, 1.61)
 for y: float in [0.34, 1.46, 1.80]:
  _round(parts, _gold, Vector3(0, y, 0), 0.096, 0.096, 0.041)
 _block(parts, _enamel, Vector3(0, 2.03, 0), Vector3(0.13, 0.47, 0.13))
 _block(parts, _brass, Vector3(0, 2.31, 0), Vector3(1.34, 0.075, 0.15))
 for side: int in [-1, 1]:
  var x := 0.52 * side
  var start := Vector3(0, 1.83, 0)
  var end := Vector3(x * 0.67, 2.29, 0)
  var tilt := Basis(Quaternion(Vector3.UP, (end - start).normalized()))
  _round(parts, _enamel, (start + end) * 0.5, 0.035, 0.035, start.distance_to(end), tilt)
  _block(parts, _enamel, Vector3(x, 2.256, 0), Vector3(0.42, 0.080, 0.35))
  # A glass insert on either side of the solid crossbar is visible from overhead.
  for z: float in [-0.119, 0.119]:
   var pane := QuadMesh.new()
   pane.size = Vector2(0.30, 0.062)
   _part(parts, _glass, pane, Vector3(x, 2.299, z), Basis(Vector3.RIGHT, -PI * 0.5))
  _sides(parts, _glass, Vector3(x, 2.045, 0), Vector3(0.345, 0.346, 0.27))
  _block(parts, _brass, Vector3(x, 1.857, 0), Vector3(0.384, 0.047, 0.31))
  for y: float in [2.002, 2.110]:
   _block(parts, _enamel, Vector3(x, y, 0), Vector3(0.365, 0.020, 0.286))

func _speaker_beacon(parts: Dictionary) -> void:
 _block(parts,_enamel,Vector3.UP*0.10,Vector3(0.81,0.20,0.65))
 var tilt := Basis(Vector3.RIGHT,-0.72)
 var center := Vector3.UP*0.37
 _block(parts,_brass,center,Vector3(0.70,0.63,0.27),tilt)
 var front := center+tilt.z*0.16
 _tube(parts,_indigo,front-tilt.z*0.025,front+tilt.z*0.014,0.264,0.264)
 _hoop(parts,_gold,front+tilt.z*0.013,tilt.z,0.224,0.025)
 _tube(parts,_violet,front+tilt.z*0.015,front+tilt.z*0.104,0.175,0.112)
 # Echo the bell flare on the back of the speaker cabinet.
 var back := center-tilt.z*.132
 _tube(parts,_indigo,back,back-tilt.z*.083,.22,.128)
 _tube(parts,_gold,back-tilt.z*.081,back-tilt.z*.11,.133,.137)

func _valve_wheel(parts: Dictionary) -> void:
 _block(parts,_enamel,Vector3.UP*0.10,Vector3(0.81,0.20,0.52))
 var normal := Vector3(0,0.76,0.65).normalized()
 var center := Vector3(0,0.44,0.05)
 _tube(parts,_brass,center-normal*0.41,center,0.15,0.10)
 _hoop(parts,_violet,center,normal,0.39,0.060)
 var tilt := Basis(Quaternion(Vector3.UP,normal))
 for i in 3:
  var a := TAU*i/3.0
  var tip := center + tilt*Vector3(cos(a),0,sin(a))*0.37
  _tube(parts,_ivory,center,tip,0.038,0.033)
  if i == 0:
   _tube(parts,_brass,tip,tip+normal*.105,.038,.033)
   _tube(parts,_indigo,tip+normal*.09,tip+normal*.182,.073,.058)
 _tube(parts,_gold,center-normal*0.035,center+normal*0.065,0.096,0.085)

func _semaphore(parts: Dictionary) -> void:
 _round(parts,_enamel,Vector3.UP*0.10,0.36,0.27,0.20)
 _round(parts,_brass,Vector3.UP*0.85,0.09,0.065,1.34)
 var hub := Vector3(0,1.45,0)
 var tilt := Basis(Vector3.BACK,0.34)
 _block(parts,_indigo,hub+tilt.x*0.25,Vector3(1.38,0.28,0.16),tilt)
 _block(parts,_gold,hub+tilt.x*0.63,Vector3(0.47,0.235,0.172),tilt)
 _block(parts,_ivory,hub+tilt.x*0.82,Vector3(0.09,0.24,0.18),tilt)
 _tube(parts,_brass,hub-Vector3.BACK*0.15,hub+Vector3.BACK*0.15,0.18,0.18)

func _keyboard(parts: Dictionary) -> void:
 for side: int in [-1,1]:
  _block(parts,_enamel,Vector3(side*0.54,0.30,0),Vector3(0.19,0.60,0.47))
  _block(parts,_gold,Vector3(side*.54,.054,.03),Vector3(.25,.108,.56))
 _tube(parts,_enamel,Vector3(-.54,.18,-.12),Vector3(.54,.18,-.12),.046,.046)
 for x: float in [-.09,.09]:
  _block(parts,_brass,Vector3(x,.13,.024),Vector3(.088,.062,.36),Basis(Vector3.RIGHT,.32))
 _block(parts,_brass,Vector3.UP*0.63,Vector3(1.55,0.15,0.69))
 _keys(parts,Vector3(0,0.75,0.08),1.39,0.46)
 _block(parts,_violet,Vector3(0,0.84,-0.23),Vector3(1.56,0.30,0.16),Basis(Vector3.RIGHT,-0.16))
 for side: int in [-1,1]:
  _block(parts,_enamel,Vector3(side*0.765,0.74,0.04),Vector3(0.085,0.19,0.66))

func _metronome(parts: Dictionary) -> void:
 _block(parts,_enamel,Vector3.UP*0.085,Vector3(0.80,0.17,0.64))
 var body := CylinderMesh.new()
 body.radial_segments = 4
 body.rings = 0
 body.height = 1.14
 body.bottom_radius = 0.50
 body.top_radius = 0.14
 var case_basis := Basis(Vector3.UP,PI*0.25).scaled(Vector3(1,1,0.78))
 _part(parts,_violet,body,Vector3.UP*0.73,case_basis)
 var dial_face := Basis(Vector3.RIGHT,-0.19)
 var face := Vector3(0,0.75,0.21)
 _block(parts,_enamel,face,Vector3(0.25,0.94,0.04),dial_face)
 for i in 4:
  _block(parts,_ivory,face+dial_face*Vector3(0,0.09+i*0.094,0.024),Vector3(0.18,0.024,0.022),dial_face)
 var pivot := Vector3(0,0.34,0.31)
 var end := Vector3(0.37,1.30,0.22)
 _tube(parts,_gold,pivot,end,0.031,0.028)
 _block(parts,_ivory,pivot.lerp(end,0.69),Vector3(0.19,0.13,0.11),Basis(Vector3.BACK,-0.36))
 _tube(parts,_brass,pivot-Vector3.BACK*0.04,pivot+Vector3.BACK*0.05,0.079,0.079)

func _return_manifold(parts: Dictionary) -> void:
 _block(parts,_indigo,Vector3.UP*0.13,Vector3(1.94,0.26,0.87))
 for i in 3:
  var x := (i-1)*0.61
  var height: float = [.78,1.22,1.78][i]
  var center := Vector3(x,height,-0.12)
  var r := 0.19
  # CD's pipe returns have flat shoulders and short clipped corners.
  for side: int in [-1,1]:
   var base := Vector3(x+side*r,0.26,-0.12)
   _tube(parts,_brass,base,Vector3(base.x,height,base.z),0.105,0.105)
   _round(parts,_ivory,base+Vector3.UP*0.12,0.136,0.136,0.15)
  var path := PackedVector3Array([Vector3(-r,0,0),Vector3(-r,0.12,0),Vector3(-0.12,0.19,0),
   Vector3(0.12,0.19,0),Vector3(r,0.12,0),Vector3(r,0,0)])
  for j in range(1,path.size()):
   _tube(parts,_gold,center+path[j-1],center+path[j],0.107,0.107)
 # A short bell tees off the highest return, facing up across the manifold.
 var axis := Vector3(-.38,.74,.62).normalized()
 var neck := Vector3(.61,1.97,-.12)
 var mouth := neck+axis*.38
 _tube(parts,_brass,neck,mouth,.095,.224)
 _tube(parts,_gold,mouth-axis*.032,mouth+axis*.035,.237,.237)
 _tube(parts,_indigo,mouth+axis*.035,mouth+axis*.039,.179,.179)
 _block(parts,_enamel,Vector3(0,0.58,0.025),Vector3(1.78,0.11,0.11))

func _bass_horn(parts: Dictionary) -> void:
 _block(parts,_enamel,Vector3.UP*0.12,Vector3(1.46,0.24,1.04))
 var throat := Vector3(0.13,0.86,0.05)
 var axis := Vector3(0.28,0.75,0.60).normalized()
 var path := PackedVector3Array([Vector3(-0.49,0.69,0),Vector3(-0.49,0.39,0),Vector3(-0.35,0.28,0),
  Vector3(-0.04,0.28,0),Vector3(0.09,0.42,0),throat])
 for i in range(1,path.size()):
  _tube(parts,_brass,path[i-1],path[i],0.13,0.13)
 _round(parts,_gold,path[0],0.16,0.16,0.12)
 var distance := [0.0,0.33,0.65,0.91]
 var radius := [0.13,0.22,0.43,0.86]
 var tilt := Basis(Quaternion(Vector3.UP,axis))
 for i in 3:
  # An inset, tapered interior keeps the bell visibly hollow from the play camera.
  for interior: bool in [false,true]:
   var bell := CylinderMesh.new()
   bell.radial_segments = 12
   bell.rings = 0
   bell.cap_top = false
   bell.cap_bottom = false
   bell.flip_faces = interior
   var wall := 0.022 if interior else 0.0
   bell.bottom_radius = radius[i]-wall
   bell.top_radius = radius[i+1]-wall
   bell.height = distance[i+1]-distance[i]
   _part(parts,_brass if interior else _gold,bell,throat+axis*((distance[i+1]+distance[i])*0.5),tilt)
 _tube(parts,_indigo,throat,throat+axis*0.015,0.13,0.13)
 _hoop(parts,_gold,throat+axis*0.91,axis,0.85,0.048)

func _organ_spire(parts: Dictionary) -> void:
 _cabinet(parts,Vector3.ZERO,Vector3(3.12,0.44,1.50),_windows)
 _cabinet(parts,Vector3(0,0.46,-0.12),Vector3(1.24,1.15,0.98),_pipes)
 for side: int in [-1,1]:
  for i in 3:
   var foot := Vector3(side*(0.62+i*0.34),0.46,-0.04)
   _flue(parts,foot,1.55-i*0.33,0.145)
 _cabinet(parts,Vector3(0,1.63,-0.12),Vector3(0.88,0.81,0.75),_windows)
 for side: int in [-1,1]:
  _block(parts,_gold,Vector3(side*0.47,2.13,-0.12),Vector3(0.11,0.87,0.34))
 _round(parts,_enamel,Vector3(0,2.58,-0.12),0.61,0.31,0.28)
 _round(parts,_brass,Vector3(0,2.91,-0.12),0.31,0.14,0.38)
 _round(parts,_gold,Vector3(0,3.38,-0.12),0.14,0.014,0.56)

func _octave_gantry(parts: Dictionary) -> void:
 # The piers carry two banks of ivory keys across an open span.
 for side: int in [-1,1]:
  var x := side*1.86
  _cabinet(parts,Vector3(x,0,0),Vector3(0.71,0.38,0.97),_windows)
  for z: float in [-0.28,0.28]:
   var path := PackedVector3Array([Vector3(x,0.39,z),Vector3(x,1.12,z),
    Vector3(side*1.56,1.63,z),Vector3(side*1.08,1.86,z),Vector3(0,1.86,z)])
   for i in range(1,path.size()):
    _tube(parts,_brass if z < 0 else _gold,path[i-1],path[i],0.12,0.12)
   _round(parts,_ivory,Vector3(x,0.61,z),0.149,0.149,0.11)
  _block(parts,_enamel,Vector3(x,1.11,0),Vector3(0.36,0.15,0.69))
  for z: float in [-0.28,0.28]:
   _tube(parts,_enamel,Vector3(x+side*0.02,0.61,z),Vector3(x+side*0.02,1.08,-z),0.043,0.043)
 _block(parts,_indigo,Vector3.UP*1.98,Vector3(2.40,0.23,0.75))
 for side: int in [-1,1]:
  _keys(parts,Vector3(side*0.58,2.14,0),1.14,0.70)
  _flue(parts,Vector3(side*1.18,1.87,-0.27),0.43,0.09)

func _shell_bandstand(parts: Dictionary) -> void:
 _round(parts,_enamel,Vector3.UP*0.15,1.50,1.48,0.30)
 _round(parts,_brass,Vector3.UP*0.33,1.48,1.37,0.10)
 _round(parts,_indigo,Vector3.UP*0.40,1.34,1.34,0.08)
 var heel := Vector3(0,0.45,-0.72)
 # Solid fluted sound shell. Raised seams and a scalloped lip frame the open stage.
 var shell := SurfaceTool.new()
 shell.begin(Mesh.PRIMITIVE_TRIANGLES)
 shell.set_material(_violet)
 for i in 8:
  var a := deg_to_rad(-76.0+i*19.0)
  var b := a+deg_to_rad(19.0)
  var left := heel+Vector3(sin(a)*1.62,cos(a)*1.95,0.23)
  var right := heel+Vector3(sin(b)*1.62,cos(b)*1.95,0.23)
  var mid := (a+b)*0.5
  var crest := heel+Vector3(sin(mid)*1.72,cos(mid)*2.07,0.43)
  var fold := heel+Vector3(sin(mid)*0.83,cos(mid)*0.98,-0.19)
  for tri: Array in [[heel,fold,left],[heel,right,fold],[left,fold,crest],[crest,fold,right]]:
   for point: Vector3 in tri: shell.add_vertex(point)
  _tube(parts,_brass,heel,left,0.050,0.045)
  _tube(parts,_gold,left,crest,0.046,0.046)
  _tube(parts,_gold,crest,right,0.046,0.046)
  if i == 7: _tube(parts,_brass,heel,right,0.050,0.045)
 shell.generate_normals()
 parts["acoustic shell"] = shell
 _block(parts,_enamel,Vector3(0,0.64,0.25),Vector3(0.14,0.36,0.15))
 _block(parts,_brass,Vector3(0,0.88,0.25),Vector3(0.51,0.085,0.31),Basis(Vector3.RIGHT,-0.23))

func _city_storey(parts: Dictionary, base: Vector3, size: Vector3) -> void:
 var center := base+Vector3.UP*size.y*0.5
 _block(parts,_city_wall,center,size)
 var band := Vector3(size.x+0.012,size.y*0.61,size.z+0.012)
 _sides(parts,_city_windows,center+Vector3.UP*size.y*0.06,band)
 _block(parts,_city_roof,base+Vector3.UP*size.y,Vector3(size.x+0.11,0.13,size.z+0.11))

func searchlight() -> MeshInstance3D:
 var instance := MeshInstance3D.new()
 instance.name = "SearchlightShaft"
 instance.mesh = _shaft
 instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 instance.custom_aabb = AABB(Vector3(-5.4,-0.2,-4.2),Vector3(10.8,6.6,8.4))
 return instance

func viaduct(route: Curve3D, ground_y: float) -> MeshInstance3D:
 var frames: Array[Transform3D] = []
 var length := route.get_baked_length()
 var spans := ceili(length/0.8)
 var parts := {}
 for i in range(spans+1):
  var distance := length*i/spans
  var point := route.sample_baked(distance)
  var tangent := (route.sample_baked(minf(distance+0.08,length))-route.sample_baked(maxf(distance-0.08,0.0))).normalized()
  var axes := Basis(Vector3(tangent.z,0,-tangent.x),Vector3.UP,tangent)
  frames.append(Transform3D(axes,point))
  if i%7 == 0 or i == spans:
   var height := point.y-0.34-ground_y
   _block(parts,_city_wall,Vector3(point.x,ground_y+height*0.5,point.z),Vector3(0.35,height,0.48),axes)
   _block(parts,_city_metal,point-Vector3.UP*0.25,Vector3(0.83,0.18,0.56),axes)
 var mesh := ArrayMesh.new()
 _rail_strip(mesh,frames,_city_metal,Rect2(-0.40,-0.16,0.80,0.16))
 for side: int in [-1,1]:
  _rail_strip(mesh,frames,_city_trim,Rect2(side*0.34-0.028,0.0,0.056,0.042))
 for surface: SurfaceTool in parts.values(): surface.commit(mesh)
 mesh.resource_name = "Stardust Speedway viaduct"
 var instance := MeshInstance3D.new()
 instance.mesh = mesh
 return instance

func _rail_strip(mesh: ArrayMesh, frames: Array[Transform3D], paint: Material, profile: Rect2) -> void:
 var corners := [profile.position,Vector2(profile.end.x,profile.position.y),profile.end,Vector2(profile.position.x,profile.end.y)]
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_material(paint)
 for i in range(1,frames.size()):
  for j in 4:
   var a: Vector2 = corners[j]
   var b: Vector2 = corners[(j+1)%4]
   var local_a := Vector3(a.x,a.y,0)
   var local_b := Vector3(b.x,b.y,0)
   var start_a := frames[i-1]*local_a
   var start_b := frames[i-1]*local_b
   var end_a := frames[i]*local_a
   var end_b := frames[i]*local_b
   var normal := (start_b-start_a).cross(end_a-start_a).normalized()
   for vertex: Vector3 in [start_a,end_b,start_b,start_a,end_a,end_b]:
    surface.set_normal(normal)
    surface.add_vertex(vertex)
 surface.commit(mesh)

func _speaker_works(parts: Dictionary) -> void:
 # Side-by-side bass drivers and long louvres echo the Present sheet's speaker blocks.
 _city_storey(parts,Vector3.ZERO,Vector3(2.64,1.04,3.8))
 _city_storey(parts,Vector3(-0.49,1.12,-0.72),Vector3(1.42,0.68,1.93))
 for z: float in [-0.29,1.02]:
  var at := Vector3(0.58,1.17,z)
  _round(parts,_city_metal,at,0.60,0.56,0.20)
  _round(parts,_city_trim,at+Vector3.UP*0.13,0.53,0.53,0.075)
  _round(parts,_city_wall,at+Vector3.UP*0.19,0.46,0.36,0.11)
  _round(parts,_city_roof,at+Vector3.UP*0.27,0.26,0.16,0.14)
 for i in 4:
  _block(parts,_city_trim,Vector3(-0.49,1.90,-1.37+i*0.40),Vector3(1.18,0.07,0.13))

func _pump_gallery(parts: Dictionary) -> void:
 _city_storey(parts,Vector3.ZERO,Vector3(2.88,0.66,3.18))
 for i in 3:
  var z := -0.98+i*0.98
  _round(parts,_city_metal,Vector3(-0.52,1.07,z),0.38,0.38,0.75)
  _round(parts,_city_roof,Vector3(-0.52,1.53,z),0.45,0.37,0.26)
  _round(parts,_city_trim,Vector3(-0.52,1.68,z),0.29,0.23,0.07)
  _tube(parts,_city_metal,Vector3(-0.20,1.22,z),Vector3(0.72,1.22,z),0.115,0.115)
 _tube(parts,_city_metal,Vector3(0.72,1.22,-1.40),Vector3(0.72,1.22,1.40),0.20,0.20)
 for z: float in [-1.12,0.0,1.12]:
  _tube(parts,_city_trim,Vector3(0.72,1.22,z-0.07),Vector3(0.72,1.22,z+0.07),0.243,0.243)

func _signal_exchange(parts: Dictionary) -> void:
 _city_storey(parts,Vector3.ZERO,Vector3(2.40,0.90,2.16))
 _city_storey(parts,Vector3(0,0.96,-0.17),Vector3(1.66,1.40,1.52))
 _city_storey(parts,Vector3(0,2.41,-0.17),Vector3(1.09,0.62,1.00))
 for side: int in [-1,1]:
  var x := side*0.53
  _block(parts,_city_metal,Vector3(x,2.32,-0.17),Vector3(0.17,1.86,0.28))
 _round(parts,_city_metal,Vector3(0,3.26,-0.17),0.53,0.29,0.39)
 _round(parts,_city_trim,Vector3(0,3.58,-0.17),0.22,0.035,0.31)

func _terrace_block(parts: Dictionary) -> void:
 _city_storey(parts,Vector3.ZERO,Vector3(3.90,1.43,5.76))
 _city_storey(parts,Vector3(0.47,1.51,-0.68),Vector3(2.22,0.91,3.17))
 for i in 3:
  _block(parts,_city_metal,Vector3(-1.28,1.55,-1.60+i*1.34),Vector3(0.67,0.16,0.91))

func _chorus_hall(parts: Dictionary) -> void:
 _city_storey(parts,Vector3.ZERO,Vector3(3.43,1.14,3.54))
 _city_storey(parts,Vector3(0,1.20,-0.62),Vector3(2.07,0.88,1.67))
 for i in 7:
  var x := (i-3)*0.43
  var height := 1.16 + (3-absi(i-3))*0.49
  var base := Vector3(x,1.20,0.72)
  _tube(parts,_city_metal,base,base+Vector3.UP*height,0.164,0.164)
  _round(parts,_city_trim,base+Vector3.UP*height,0.20,0.20,0.12)
  _round(parts,_city_wall,base+Vector3.UP*(height+0.065),0.132,0.132,0.02)
 for side: int in [-1,1]:
  _block(parts,_city_trim,Vector3(side*0.87,1.73,-0.69),Vector3(0.15,1.12,1.70))
