extends "res://scripts/decor/decor_skin.gd"
const Atmosphere := preload("res://scripts/themes/theme_atmosphere.gd")
const Density := preload("res://scripts/presentation_density.gd")
## Original low-poly aquatic architecture. Every node is presentation only.
var meshes: Dictionary = {}
var materials: Dictionary = {}
var _coral_cluster_index := 0

func _init(_presentation: Node3D) -> void:
 skin_id = "aquarium_park"
 var sizes := {
  "small": ["paper_lantern", "lotus_bowl", "coral_planter"],
  "medium": ["lantern_trio", "koi_display", "tide_basin", "wave_screen"],
  "large": ["waterside_pavilion", "reef_aquarium", "moon_gate"],
  "landmark": ["lantern_palace", "moon_bridge", "jellyfish_rotunda"],
 }
 for size: String in sizes:
  pools[size] = {}
  for hint: String in ["surface", "edge", "either"]: pools[size][hint] = sizes[size].duplicate()
 factory = build_variant
 var colors := {"stone":"304955", "deep":"152d41", "wood":"793237", "roof":"163c4e", "gold":"aa8352", "paper":"bc7d3d", "cyan":"40cbd0", "coral":"c777ac", "plant":"3b9695", "fish":"8ad8dc", "ivory":"d6d8c7"}
 for key: String in colors:
  var mat := StandardMaterial3D.new()
  mat.albedo_color = Color(colors[key])
  mat.roughness = 0.58
  if key in ["gold", "roof"]: mat.metallic = 0.35
  if key in ["paper", "cyan", "fish", "coral"]:
   mat.emission_enabled = true
   mat.emission = Color(colors[key])
   mat.emission_energy_multiplier = 0.90 if key == "paper" else 0.35
   if key == "paper": mat.emission = Color("ff8b36")
  if key == "paper":
   Atmosphere.tag(mat, "albedo_color", "lantern_paper")
   Atmosphere.tag(mat, "emission", "lantern_emission")
  if key == "coral": Atmosphere.color(mat, "coral")
  if key in ["cyan", "fish"]: Atmosphere.color(mat, "aquatic_tint", "tint")
  if key in ["stone", "deep", "wood", "gold", "ivory"]: Atmosphere.color(mat, "architecture_tint", "tint")
  if key == "roof": Atmosphere.color(mat, "roof_tint", "tint")
  var surface := "wood" if key == "wood" else ("stone" if key in ["stone", "ivory"] else ("foliage" if key == "plant" else "enamel"))
  preload("res://scripts/themes/dreamcast_textures.gd").detail(mat, surface)
  materials[key] = mat
  if key == "plant": Atmosphere.foliage(mat)
 var roof_material := StandardMaterial3D.new()
 roof_material.vertex_color_use_as_albedo = true
 roof_material.roughness = 0.48
 roof_material.metallic = 0.2
 Atmosphere.color(roof_material, "roof_tint", "tint")
 materials.roof_tiles = roof_material
 # The painted scales catch the lantern light without adding another emitter.
 var koi := StandardMaterial3D.new()
 koi.vertex_color_use_as_albedo = true
 koi.roughness = .52
 Atmosphere.color(koi, "aquatic_tint", "tint")
 materials.koi = koi
 # Selected 13B is confined to coral clusters.
 for index in 2:
  var color := Color("4bbecb" if index==0 else "8972bc")
  var branch: StandardMaterial3D=materials.coral.duplicate()
  branch.albedo_color=color
  branch.emission=color
  Atmosphere.color(branch,"coral","tint")
  materials["reef_branch_"+str(index)]=branch
  var stem: StandardMaterial3D=materials.plant.duplicate()
  stem.albedo_color=color.darkened(.14)
  materials["reef_stem_"+str(index)]=stem
 for key: String in ["water", "glass"]:
  var mat := ShaderMaterial.new()
  mat.shader = load("res://scripts/themes/aquarium_%s.gdshader" % key)
  materials[key] = mat

func primitive(kind: String) -> Mesh:
 if meshes.has(kind): return meshes[kind]
 var result: Mesh
 match kind:
  "box": result = BoxMesh.new()
  "roof": result = _roof_mesh()
  "koi", "turning_koi": result = _koi_mesh(kind == "turning_koi")
  "shell": result = _shell_mesh()
  "orb":
   result = Density.sphere(1.0)
  "tiny_orb":
   result = Density.sphere(1.0, Density.Family.TINY)
   result.rings = 1
   result.radial_segments = 5
  "paper", "ribs", "far_paper": result = _lantern_mesh(kind == "ribs", kind == "far_paper")
  "ring", "gate_arch":
   var torus := TorusMesh.new()
   torus.inner_radius = 0.72 if kind == "gate_arch" else 0.93
   torus.outer_radius = 1.0
   torus.rings = 16
   torus.ring_segments = 4 if kind == "gate_arch" else 3
   result = torus
  _:
   var cylinder := CylinderMesh.new()
   cylinder.top_radius = 0.0 if kind == "cone" else (0.58 if kind == "coral_branch" else 1.0)
   cylinder.bottom_radius = 1.0
   cylinder.height = 1.0
   cylinder.radial_segments = 4 if kind == "coral_branch" else (6 if kind == "lid" else 8)
   # Each tapered branch starts inside the previous fork or the planter.
   cylinder.cap_bottom = kind not in ["coral_branch", "lid"]
   cylinder.rings = 0
   result = cylinder
 meshes[kind] = result
 return result

func _roof_mesh() -> ArrayMesh:
 # Four hipped faces with a dipped edge and a raised outer lip.
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for side in 4:
  var turn := Basis(Vector3.UP,side*PI*0.5)
  # Preserve the original narrow gold lip; broad curved faces need fewer bands.
  var samples := [0.0, 0.22, 0.45, 0.65, 0.82, 23.0/24.0, 1.0]
  for step in samples.size() - 1:
   var a: float = samples[step]
   var b: float = samples[step+1]
   var ya := 0.65*pow(1.0-a,1.8)+0.15*pow(a,8.0)
   var yb := 0.65*pow(1.0-b,1.8)+0.15*pow(b,8.0)
   var points := [Vector3(-a,ya,a),Vector3(a,ya,a),Vector3(b,yb,b),Vector3(-b,yb,b)]
   surface.set_color(Color("aa8352") if step == samples.size() - 2 else Color("163c4e"))
   for index: int in ([0,2,3] if step == 0 else [0,1,2,0,2,3]): surface.add_vertex(turn*points[index])
 surface.generate_normals()
 return surface.commit()

func _lantern_mesh(ribs: bool, distant: bool) -> ArrayMesh:
 # Four thin strips follow the same folded profile as the paper. Straight
 # uprights would disappear through the bulge and float at the shoulders.
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var count := 4 if ribs else (6 if distant else 8)
 var span := .042 if ribs else PI/count
 var radius := 1.012 if ribs else 1.0
 for i in count:
  var a := TAU*i/count - (span if ribs else 0.0)
  var b := a + 2.0*span
  var u := Vector3(cos(a),0,sin(a))*radius
  var v := Vector3(cos(b),0,sin(b))*radius
  for sign_y: int in [-1,1]:
   var pole := Vector3.UP*sign_y
   var c := u*0.72+pole*0.70
   var d := v*0.72+pole*0.70
   # Stop the narrow rib strips at the shoulders. Keep both paper ends closed.
   var face := [u,v,d,u,d,c]
   if not ribs: face.append_array([c,d,pole*.89])
   if sign_y < 0: face.reverse()
   for point: Vector3 in face:
    surface.set_normal(point.normalized())
    surface.add_vertex(point)
 surface.index()
 return surface.commit()

func _shell_mesh() -> ArrayMesh:
 # Open cylinder: a single front shell keeps fish visible without stacked panes.
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in 16:
  var a := TAU*i/16.0
  var b := TAU*(i+1)/16.0
  var points := [Vector3(cos(a),-0.5,sin(a)),Vector3(cos(a),0.5,sin(a)),Vector3(cos(b),0.5,sin(b)),Vector3(cos(b),-0.5,sin(b))]
  for index: int in [0,2,1,0,3,2]:
   surface.set_normal(Vector3(points[index].x,0,points[index].z))
   surface.add_vertex(points[index])
 return surface.commit()

func piece(root: Node3D, kind: String, color: String, at: Vector3, size: Vector3) -> MeshInstance3D:
 var mesh := MeshInstance3D.new()
 mesh.mesh = primitive(kind)
 mesh.material_override = materials[color]
 mesh.position = at
 mesh.scale = size
 if color in ["glass", "water", "paper", "fish", "koi"]: mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(mesh)
 return mesh

func box(root: Node3D, color: String, at: Vector3, size: Vector3) -> MeshInstance3D:
 return piece(root,"box",color,at,size)

func bar(root: Node3D, color: String, a: Vector3, b: Vector3, width: float) -> void:
 var part := box(root,color,(a+b)*0.5,Vector3(width,a.distance_to(b),width))
 part.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func roof(root: Node3D, at: Vector3, width: float, depth: float) -> void:
 piece(root,"roof","roof_tiles",at,Vector3(width*0.51,width*0.48,depth*0.51))

func lantern(root: Node3D, at: Vector3, radius: float, distant := false) -> void:
 piece(root,"far_paper" if distant else "paper","paper",at,Vector3(radius,radius*1.2,radius))
 if distant:
  # Share the palace's paper and gold batches. At this distance the top
  # cap reads, while ribs and tassels merge with the glow.
  piece(root,"lid","gold",at+Vector3.UP*radius,Vector3(radius*0.65,radius*0.15,radius*0.65))
  return
 for side: int in [-1,1]:
  var cap := piece(root,"lid","gold",at+Vector3.UP*radius*side,Vector3(radius*0.65,radius*0.15,radius*0.65))
  if side < 0: cap.rotation.x = PI
 piece(root,"ribs","wood",at,Vector3(radius,radius*1.2,radius))
 var knot := at+Vector3(.12,-1.47,0)*radius
 bar(root,"gold",at-Vector3.UP*radius,knot,radius*.14)
 box(root,"gold",knot,Vector3.ONE*radius*.34).rotation.y = PI*.25
 for side: float in [-1.0,1.0]:
  bar(root,"coral",knot,knot+Vector3(.12+side*.175,-.44,-.06)*radius,radius*.13)

func coral(root: Node3D, at: Vector3, height: float) -> void:
 var palette := str(_coral_cluster_index%2)
 _coral_cluster_index+=1
 _coral_branch(root,"reef_stem_"+palette,at,at+Vector3.UP*height,height*0.09)
 for i in 4:
  var side := -1.0 if i%2 == 0 else 1.0
  var joint := at+Vector3(0,height*(0.22+i*0.15),0)
  var tip := joint+Vector3(side*height*(0.36-i*0.05),height*0.22,0.04)
  _coral_branch(root,"reef_branch_"+palette,joint,tip,height*0.075)
  _coral_branch(root,"reef_branch_"+palette,tip,tip+Vector3.UP*height*0.16,height*0.055)
  if i < 2:
   var fork := joint.lerp(tip, 0.65)
   _coral_branch(root,"reef_branch_"+palette,fork,fork+Vector3(-side*height*0.045,height*0.18,-height*0.10),height*0.045)

func _coral_branch(root: Node3D, color: String, a: Vector3, b: Vector3, width: float) -> void:
 # Keep the branching outline legible through tank glass.
 var branch := piece(root,"coral_branch",color,(a+b)*0.5,Vector3(width*0.5,a.distance_to(b),width*0.5))
 branch.quaternion = Quaternion(Vector3.UP,(b-a).normalized())

func _koi_mesh(turning: bool) -> ArrayMesh:
 # Cross sections run from the narrow tail joint to the blunt nose.
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 surface.set_smooth_group(-1)
 var vermilion := Color("fb4926")
 var pearl := Color("fff0ca")
 var bend := .105 if turning else -.035
 var rings: Array[PackedVector3Array] = []
 for section: Vector4 in [Vector4(-.301,.04,.027,bend*.58),Vector4(-.12,.126,.091,bend*.1),
   Vector4(.048,.165,.118,0),Vector4(.224,.138,.101,0),Vector4(.33,.077,.064,0)]:
  var ring := PackedVector3Array()
  for i in 6:
   var a := TAU*i/6.0
   ring.append(Vector3(section.x,section.y*cos(a),section.w+section.z*sin(a)))
  rings.append(ring)
 for i in 6:
  var j := (i+1)%6
  for k in rings.size()-1:
   var paint := Color("86c7ca") if i in [2,3] else pearl
   if k == 2 and i in [0,1,4,5]: paint = vermilion
   surface.set_color(paint)
   for point: Vector3 in [rings[k][i],rings[k+1][i],rings[k+1][j],
     rings[k][i],rings[k+1][j],rings[k][j]]:
    surface.add_vertex(point)
  surface.set_color(pearl)
  for point: Vector3 in [rings[0][i],rings[0][j],Vector3(-.34,0,bend*.7),
    rings[-1][j],rings[-1][i],Vector3(.392,-.015,0)]:
   surface.add_vertex(point)
 # Two swept lobes leave the tail fork open, including from above.
 for side: int in [-1,1]:
  surface.set_color(vermilion)
  _fin(surface,Vector3(-.28,0,bend*.54),Vector3(-.56,.183*side,bend*1.38),
   Vector3(-.452,0,bend*1.19))
  surface.set_color(Color("f3bb64"))
  _fin(surface,Vector3(.114,0,.088*side),Vector3(-.075,-.065,.205*side),
   Vector3(-.036,-.052,.083*side))
 surface.generate_normals()
 surface.index()
 return surface.commit()

func _fin(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
 for point: Vector3 in [a,b,c,c,b,a]:
  surface.add_vertex(point)

func fish(root: Node3D, at: Vector3, length: float, angle: float, depth_scale := 1.0, swim := false, turning := false) -> void:
 var group := Node3D.new()
 group.name = "DecorativeFish"
 root.add_child(group)
 group.position = at
 group.rotation.y = angle
 group.scale.z = depth_scale
 if swim:
  # Confined to the existing tank volume. Palace reliefs remain architecture.
  group.set_meta("theme_motion", {"kind":"drift", "candidate":"B", "axis":Vector3(1, 0.18, 0), "amplitude":length * 0.10, "period":11.0 + length * 1.7, "phase":angle + 0.7})
 piece(group,"turning_koi" if turning else "koi","koi",Vector3.ZERO,Vector3.ONE*length)
 for side: int in [-1,1]:
  piece(group,"tiny_orb","deep",Vector3(.264,.024,.083*side)*length,Vector3.ONE*length*.032)

func tank(root: Node3D, at: Vector3, radius: float, height: float, jelly := false) -> void:
 piece(root,"pipe","stone",at+Vector3.UP*0.06,Vector3(radius*1.1,0.12,radius*1.1))
 piece(root,"pipe","deep",at+Vector3.UP*0.13,Vector3(radius,0.03,radius))
 piece(root,"shell","glass",at+Vector3.UP*(height*0.5+0.14),Vector3(radius,height,radius))
 for y: float in [0.16,height+0.14]:
  piece(root,"ring","gold",at+Vector3.UP*y,Vector3(radius,1,radius))
 for i in 4:
  var angle := PI*0.25+i*PI*0.5
  var foot := at+Vector3(cos(angle)*radius,0.14,sin(angle)*radius)
  bar(root,"wood",foot,foot+Vector3.UP*height,radius*0.045)
 piece(root,"pipe","water",at+Vector3.UP*0.17,Vector3(radius*0.96,0.015,radius*0.96))
 if jelly:
  for i in 3:
   var pos := at+Vector3((i-1)*radius*0.5,height*(0.52+(i%2)*0.22),sin(i*2.0)*radius*0.25)
   piece(root,"orb","cyan",pos,Vector3(radius*0.19,radius*0.10,radius*0.19))
   for j in 4:
    var top := pos+Vector3((j-1.5)*radius*0.08,-radius*0.02,0)
    bar(root,"fish",top,top+Vector3(sin(j)*radius*0.06,-height*0.23,0),radius*0.012)
 else:
  # Two readable silhouettes replace a school of tiny flecks behind the glass.
  fish(root,at+Vector3(.10*radius,.14+height*.36,.16*radius),radius*1.18,.32,1.0,true)
  fish(root,at+Vector3(-.08*radius,.14+height*.72,-.10*radius),radius*1.42,PI-.51,1.0,true,true)
  coral(root,at+Vector3(-radius*0.35,0.18,0),height*0.48)

func pavilion(root: Node3D, at: Vector3, width: float, height: float, depth: float, distant := false) -> void:
 box(root,"stone",at+Vector3.UP*0.07,Vector3(width,0.14,depth))
 box(root,"wood",at+Vector3.UP*0.16,Vector3(width*0.94,0.05,depth*0.94))
 for x: int in [-1,1]:
  for z: int in [-1,1]:
   var foot := at+Vector3(x*width*0.35,0.18,z*depth*0.35)
   bar(root,"wood",foot,foot+Vector3.UP*height,width*0.065)
   lantern(root,foot+Vector3(0,height*0.80,0),width*0.065,distant)
 roof(root,at+Vector3.UP*(height+0.18),width*1.12,depth*1.12)
 box(root,"wood",at+Vector3(0,height*0.84,-depth*0.35),Vector3(width*0.76,0.06,0.06))

func bridge(root: Node3D, width: float, depth: float, distant := false) -> void:
 var spans := 6 if distant else 11
 for i in spans + 1:
  var x := (float(i)/spans-0.5)*width*0.92
  var y := 0.18+0.43*(1.0-pow(x/(width*0.5),2.0))
  if not distant: box(root,"wood",Vector3(x,y,0),Vector3(width/spans,0.09,depth*0.72))
  for side: int in [-1,1]:
   var at := Vector3(x,y,side*depth*0.36)
   if not distant or i%2 == 0:
    bar(root,"wood",at,at+Vector3.UP*0.33,0.045 if distant else 0.035)
   if i < spans:
    var next_x := (float(i+1)/spans-0.5)*width*0.92
    var next_y := 0.18+0.43*(1.0-pow(next_x/(width*0.5),2.0))
    if distant and side == 1:
     # A continuous timber arc avoids gaps between the wider steps.
     var rise := Vector2(next_x-x,next_y-y)
     var plank := box(root,"wood",Vector3((x+next_x)*0.5,(y+next_y)*0.5,0),Vector3(rise.length()+0.02,0.09,depth*0.72))
     plank.rotation.z = rise.angle()
    bar(root,"gold",at+Vector3.UP*0.33,Vector3(next_x,next_y+0.33,side*depth*0.36),0.035)
 for side: int in [-1,1]:
  box(root,"stone",Vector3(side*width*0.42,0.10,0),Vector3(width*0.14,0.20,depth))
  lantern(root,Vector3(side*width*0.42,0.75,depth*0.38),0.095,distant)

func build_variant(variant: String, distant := false) -> Node3D:
 var root := Node3D.new()
 root.name = variant.to_pascal_case()
 match variant:
  "paper_lantern":
   box(root,"stone",Vector3(0,0.035,0),Vector3(0.24,0.07,0.24))
   bar(root,"wood",Vector3.ZERO,Vector3(0,0.42,0),0.035)
   lantern(root,Vector3(0,0.32,0),0.105)
  "lotus_bowl":
   piece(root,"pipe","stone",Vector3(0,0.04,0),Vector3(0.18,0.08,0.18))
   piece(root,"pipe","water",Vector3(0,0.085,0),Vector3(0.155,0.01,0.155))
   for i in 6:
    var a := TAU*i/6.0
    var petal := piece(root,"tiny_orb","coral",Vector3(cos(a)*0.055,0.11,sin(a)*0.055),Vector3(0.035,0.025,0.08))
    petal.rotation = Vector3(-.19-.26*(i%2),-a+PI*.5,0)
   for i in 3:
    var angle := TAU*i/3.0+.45
    var inner := piece(root,"tiny_orb","paper",Vector3(.026*cos(angle),.139,.026*sin(angle)),Vector3(.022,.023,.052))
    inner.rotation = Vector3(-.81,-angle+PI*.5,0)
   piece(root,"tiny_orb","gold",Vector3(0,.152,0),Vector3.ONE*.025)
  "coral_planter":
   box(root,"stone",Vector3(0,0.035,0),Vector3(0.30,0.07,0.23))
   box(root,"wood",Vector3(0,.068,0),Vector3(.326,.031,.247))
   box(root,"stone",Vector3(0,.083,0),Vector3(.274,.019,.205))
   coral(root,Vector3(-0.05,0.07,0),0.35)
   coral(root,Vector3(0.08,0.07,0.03),0.22)
  "lantern_trio":
   box(root,"stone",Vector3(0,0.04,0),Vector3(0.50,0.08,0.32))
   for i in 3:
    var at := Vector3((i-1)*0.18,0.0,0)
    var h := 0.52+(i%2)*0.18
    bar(root,"wood",at,at+Vector3.UP*h,0.025)
    lantern(root,at+Vector3.UP*(h-0.09),0.09)
  "koi_display":
   box(root,"stone",Vector3(0,0.05,0),Vector3(0.66,0.10,0.40))
   for side: float in [-1.0,1.0]:
    box(root,"gold",Vector3(.302*side,.317,0),Vector3(.024,.457,.348))
    box(root,"wood",Vector3(.302*side,.543,0),Vector3(.064,.055,.373))
   box(root,"glass",Vector3(0,0.34,0),Vector3(0.59,0.47,0.34))
   for side: int in [-1,1]:
    for back: int in [-1,1]:
     bar(root,"wood",Vector3(side*0.30,0.1,back*0.17),Vector3(side*0.30,0.59,back*0.17),0.025)
   box(root,"gold",Vector3(0,0.59,0),Vector3(0.64,0.035,0.39))
   fish(root,Vector3(-.065,.265,.046),.36,.18,1.0,false,true)
   fish(root,Vector3(.095,.445,-.039),.30,PI-.18)
  "tide_basin":
   box(root,"stone",Vector3(0,0.09,0),Vector3(0.65,0.18,0.46))
   box(root,"water",Vector3(0,0.185,0),Vector3(0.55,0.01,0.36))
   for side: int in [-1,1]:
    box(root,"wood",Vector3(side*0.28,0.26,-0.12),Vector3(0.04,0.25,0.04))
   bar(root,"gold",Vector3(-0.28,0.37,-0.12),Vector3(0.28,0.37,-0.12),0.035)
   lantern(root,Vector3(0,0.33,-0.12),0.065)
  "wave_screen":
   box(root,"stone",Vector3(0,0.035,0),Vector3(0.70,0.07,0.25))
   box(root,"deep",Vector3(0,0.31,0),Vector3(0.60,0.49,0.06))
   for i in 9:
    var x := (i-4)*0.064
    box(root,"cyan",Vector3(x,0.27+sin(i*0.6)*0.08,0.035),Vector3(0.032,0.11,0.008))
   roof(root,Vector3(0,0.53,0),0.72,0.29)
  "waterside_pavilion": pavilion(root,Vector3.ZERO,0.87,0.75,0.72,distant)
  "reef_aquarium": tank(root,Vector3.ZERO,0.42,1.02)
  "moon_gate":
   box(root,"stone",Vector3(0,0.09,0),Vector3(1.01,0.18,0.53))
   var ring := piece(root,"gate_arch","wood",Vector3(0,0.61,0),Vector3(0.49,0.87,0.49))
   ring.rotation.x = PI*0.5
   roof(root,Vector3(0,1.05,0),1.15,0.59)
   for side: int in [-1,1]: lantern(root,Vector3(side*0.44,0.83,0.13),0.085,distant)
  "lantern_palace":
   pavilion(root,Vector3.ZERO,2.66,0.82,0.87,distant)
   pavilion(root,Vector3(0,1.05,0),1.75,0.67,0.76,distant)
   box(root,"deep",Vector3(0,0.53,-0.23),Vector3(2.05,0.64,0.12))
   # A giant fish relief carries aquatic identity on both sides of the palace.
   # It stays inside the existing roof/base footprint under authored rotations.
   for side: int in [-1,1]:
    fish(root,Vector3(0,0.55,side*0.39),1.55,0 if side > 0 else PI,0.45)
  "moon_bridge": bridge(root,2.90,0.90,distant)
  "jellyfish_rotunda":
   tank(root,Vector3.ZERO,0.76,1.05,true)
   roof(root,Vector3(0,1.21,0),1.55,1.55)
 return root
