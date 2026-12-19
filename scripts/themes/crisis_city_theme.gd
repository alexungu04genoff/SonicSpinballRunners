extends "res://scripts/themes/theme_definition.gd"
## The expressway survives as the pinball table above a burned-out urban canyon.
const Decor := preload("res://scripts/decor/crisis_city_decor.gd")
const WALL_UV := preload("res://scripts/themes/aquarium_selected_materials.gd")
const SELECTED_SHADER := preload("res://scripts/themes/aquarium_selected.gdshader")
const WALL_REPEAT := 1.12
const DIRECTORY := "res://assets/textures/crisis_city/"
const STREET := -5.3
var kit := Decor.new()
var deck: ShaderMaterial
var guard: ShaderMaterial

func _init() -> void:
 theme_id = "crisis_city"
 display_name = "Crisis City"
 edge_trim_color = Color("a8a398")
 floor_border_width = 4.5
 top_border_width = 2.8
 floor_material = _surface("avenue",0,Vector2(3.0,3.0))
 top_material = _surface("roof",0,Vector2(2.0,2.0))
 side_material = _surface("abutment",5,Vector2(WALL_REPEAT,.325))
 cliff_material = _surface("abutment",1,Vector2(2.6,1.72))
 floor_border_material = _surface("curb",2,Vector2(.59,1.0))
 top_border_material = _surface("guard",2,Vector2(.42,1.0))
 deck = _surface("viaduct",3,Vector2(1.0,1.66))
 guard = _surface("guard",6,Vector2(.60,1.0))

func _surface(id: String, mapping: int, repeat_size: Vector2) -> ShaderMaterial:
 var mat := ShaderMaterial.new()
 mat.shader = SELECTED_SHADER
 for entry in [["albedo_texture",""],["relief_normal","_normal"],["response_texture","_response"]]:
  mat.set_shader_parameter(entry[0],load(DIRECTORY+id+entry[1]+".png"))
 for entry in [["cap_texture",""],["cap_normal","_normal"],["cap_response","_response"]]:
  mat.set_shader_parameter(entry[0],load(DIRECTORY+"curb"+entry[1]+".png"))
 mat.set_shader_parameter("relief_strength",.36 if id == "avenue" else .58)
 mat.set_shader_parameter("cap_strength",.58)
 mat.set_shader_parameter("damage_glow",Color(1.0,.37,.11,1.0))
 Atmosphere.tag(mat,"damage_glow","fire_tint","direct",{"shader":true})
 mat.set_shader_parameter("damage_energy",1.0)
 Atmosphere.tag(mat,"damage_energy","fire_energy","emission_scale",{"shader":true,"authored":1.0})
 var roles := {"avenue":"asphalt_tint","viaduct":"roof_tint","roof":"roof_tint","abutment":"architecture_tint","curb":"architecture_tint","guard":"metal_tint"}
 var dye := Color("cbddff") if id == "avenue" else (Color("ffcca9") if id == "roof" else Color.WHITE)
 mat.set_shader_parameter("surface_tint", dye)
 Atmosphere.tag(mat,"surface_tint",roles[id],"tint",{"shader":true})
 if id in ["avenue","viaduct"]:
  mat.set_shader_parameter("unpainted_roughness",(227.0 if id == "avenue" else 215.0)/255.0)
  mat.set_shader_parameter("marking_tint",Color.WHITE)
  Atmosphere.tag(mat,"marking_tint","marking_tint","tint",{"shader":true})
 mat.set_shader_parameter("mapping",mapping)
 mat.set_shader_parameter("repeat_size",repeat_size)
 if id=="guard": mat.set_shader_parameter("metallic_scale",.86)
 if mapping==1: mat.set_shader_parameter("top_height",0.0)
 if mapping == 6: mat.set_meta("route_strip_uv",true)
 mat.resource_name = "Crisis City " + id.capitalize()
 return mat

func create_decor(_p: Node3D) -> RefCounted:
 return kit

func wrap_wall_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return WALL_UV.wrap_wall_mesh(mesh,outline,WALL_REPEAT)

func ramp_materials() -> Dictionary:
 return {"deck":deck,"edge":guard,"border":guard,"fascia":guard,"support":kit.materials.steel,"accent":kit.materials.taxi}

func terrain_track_style() -> Dictionary:
 return {"profile":&"bridge","track":deck,"wall":side_material,"ramp_wall":kit.materials.spall,
  "crown":guard,"trim":kit.materials.steel,"support":kit.materials.concrete,"accent":kit.materials.taxi}

func configure_environment(p: Node3D) -> void:
 var env: Environment = p._world_environment.environment
 var colors := ProceduralSkyMaterial.new()
 colors.sky_top_color = Color("4a3648")
 colors.sky_horizon_color = Color("e57d47")
 colors.ground_horizon_color = Color("d27b56")
 colors.ground_bottom_color = Color("724d4b")
 colors.sky_cover = preload("res://assets/textures/crisis_city/smoke_bank.png")
 colors.sky_cover_modulate = Color(1,1,1,.75)
 colors.sun_angle_max = 2.0
 var sky := Sky.new()
 sky.sky_material = colors
 env.sky = sky
 env.background_mode = Environment.BG_SKY
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("bbcbda")
 env.ambient_light_sky_contribution = 0.0
 env.ambient_light_energy = .84
 env.fog_enabled = true
 env.fog_mode = Environment.FOG_MODE_DEPTH
 env.fog_depth_begin = 9.0
 env.fog_depth_end = 48.0
 env.fog_depth_curve = 1.45
 env.fog_density = .56
 env.fog_light_color = Color("ae6959")
 env.fog_sky_affect = .15
 env.glow_enabled = true
 env.glow_intensity = .36
 env.glow_hdr_threshold = 1.05
 p._key_light.rotation_degrees = Vector3(-49,-34,0)
 p._key_light.light_color = Color("ffe6c5")
 p._key_light.light_energy = 1.23

func _fire(root: Node3D, at: Vector3, size: float) -> void:
 var plume := kit.group(root,at,Vector3.ONE*size)
 for i in 3:
  var x := (i-1)*.29
  var h := [1.01,1.55,.72]
  kit.piece(plume,"shard","fire",Vector3(x,0,0),Vector3(.58,h[i],.41)).rotation.z = -.16+i*.06
  kit.piece(plume,"shard","core",Vector3(x+.06,0,.09),Vector3(.23,h[i]*.54,.34))

func _block(parent: Node3D, size: Vector3, kind: int) -> void:
 # Four architectural sections: setback offices, sheared slab, split core and open frame.
 var building := kit.group(parent,Vector3.ZERO,size)
 var h := [1.0,.73,.89,.58]
 var height: float = h[kind]
 kit.box(building,"burned" if kind in [0,2] else "facade",Vector3(0,height*.31,0),Vector3(1,height*.62,1))
 kit.piece(building,"broken","burned" if kind in [1,3] else "facade",Vector3(0,height*.62,0),Vector3(1,height*.38,1))
 kit.box(building,"spall",Vector3(0,height*.6,0),Vector3(1.035,.035,1.035))
 match kind:
  0:
   var crown := kit.group(building,Vector3(-.14,.91,.01))
   crown.rotation.z = .13
   kit.piece(crown,"broken","facade",Vector3.ZERO,Vector3(.60,.34,.69))
   kit.beam(crown,"steel",Vector3(-.19,.25,0),Vector3(-.17,.48,0),.034,.037)
  1:
   var fallen := kit.group(building,Vector3(.22,.62,.06))
   fallen.rotation.z = -.41
   kit.piece(fallen,"broken","spall",Vector3.ZERO,Vector3(.71,.18,.85))
   for s in [-1,1]:
    kit.beam(building,"rebar",Vector3(-.35,.67,s*.38),Vector3(-.38,.86,s*.38),.029,.036)
  2:
   kit.box(building,"char",Vector3(-.22,.91,-.12),Vector3(.31,.43,.63))
   kit.piece(building,"broken","facade",Vector3(-.22,1.11,-.12),Vector3(.32,.23,.63))
   kit.box(building,"concrete",Vector3(.36,.88,0),Vector3(.11,.40,.65))
  3:
   for s in [-1,1]:
    kit.beam(building,"rebar",Vector3(-.40,.51,s*.40),Vector3(-.36,.91,s*.40),.046,.048)
    kit.beam(building,"steel",Vector3(-.36,.86,s*.40),Vector3(.18,.56,s*.40),.038,.044)
   kit.box(building,"spall",Vector3(-.1,.71,0),Vector3(.74,.055,.9)).rotation.z = -.17

func build_background(p: Node3D) -> void:
 var center: Vector3 = p.map_point(p.table_bounds.get_center())
 var city := kit.group(p.scenery_root,center)
 city.name = "BurnedFinancialDistrict"
 # Longitudinal coverage includes the backdrop camera's 12-unit streaming offset.
 var field := PlaneMesh.new()
 field.size = Vector2(130,142)
 var base := MeshInstance3D.new()
 base.mesh = field
 base.material_override = kit.materials.city_floor
 base.position.y = STREET-1.6
 city.add_child(base)
 for side: int in [-1,1]:
  var road := kit.group(city,Vector3(side*5.4,STREET-.41,0))
  kit.box(road,"spall",Vector3.ZERO,Vector3(3.2,.22,86))
  kit.box(road,"char",Vector3(0,.14,0),Vector3(2.73,.09,86))
  for i in range(-7,8):
   if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
   var k := posmod(i*3+(1 if side==1 else 0),7)
   var z := i*5.1+side*.9
   var road_bay := kit.group(city,Vector3(side*(4.9+.3*sin(i)),STREET,z))
   road_bay.rotation.y = PI*.5 + side*(.06 if k<4 else -.10)
   if k in [0,1,3,5]:
    kit.trestle(road_bay,-1.38,1.25)
    kit.trestle(road_bay,1.33,1.14 if k==1 else 1.25)
    var lifted := kit.group(road_bay,Vector3(0,1.29,0),Vector3(1,1,1.70))
    kit.span(lifted,4.35 if k!=3 else 3.04,.09 if k==1 else -.035)
   for dash in 3:
    kit.box(road,"ivory",Vector3(0,.194,z+dash*1.35),Vector3(.043,.011,.59))
   var lot := kit.group(city,Vector3(side*(8.1+(k%3)*.51),STREET-.34,z))
   lot.rotation.y = side*(.05+k*.04)
   var height := 2.6+(k%4)*1.12+.6*sin(i*.78)
   _block(lot,Vector3(2.5+.25*(k%3),height,2.7),k%4)
   if k in [0,5]:
    # Broken rooftop billboard frames leave open sky between the uprights.
    for post: int in [-1,1]:
     kit.beam(lot,"steel",Vector3(post*.86,height*.74,0),Vector3(post*.86,height+.96,.28),.095,.095)
    kit.box(lot,"burned",Vector3(-.25,height+.62,.24),Vector3(1.47,.52,.09)).rotation.z = -.19
   if k in [1,3,6]:
    _fire(lot,Vector3(-side*1.22,1.7,.67),1.25)
   # A few broken bays open onto the firelit service level of the near flyover.
   if k in [0,2,4,6]:
    var arcade := kit.group(city,Vector3(side*3.90,STREET+.21,z-.72))
    arcade.rotation.y = side*PI*.5
    kit.box(arcade,"burned",Vector3(0,.51,0),Vector3(2.24,1.04,.71))
    kit.piece(arcade,"broken","spall",Vector3(.02,1.0,-.08),Vector3(2.28,.25,.83))
    for j in [-1,1]:
     kit.box(arcade,"rebar",Vector3(j*.84,.64,.41),Vector3(.10,1.29,.12))
    _fire(arcade,Vector3(-.51,.21,.49),.72)
   if k==1:
    var gantry := kit.group(road_bay,Vector3(.44,1.34,.81),Vector3(1.7,1.9,1.50))
    var sign := kit.build_variant("evacuation_billboard")
    gantry.add_child(sign)
   var distant := kit.group(city,Vector3(side*(14.2+1.25*(k%3)),STREET-1,z+1.4))
   distant.rotation.y = k*.21
   if k in [2,6]: distant.rotation.z = side*.11
   _block(distant,Vector3(3.6,4.2+float((k*3)%7)*1.05,3.3),posmod(k+2,4))
   if k==4: _fire(distant,Vector3(-1.6,2.9,1.2),1.65)
   if k in [2,6]:
    var smoke := kit.piece(distant,"smoke","smoke",Vector3(-.6,3,.1),Vector3(1.37,3.8,1.30))
    smoke.rotation.z = -.26
 # One split, fire-wrapped funnel beyond the eastern viaduct. All faces are opaque.
 var funnel := kit.group(city,Vector3(8.7,STREET,9.5),Vector3(1.8,7.3,1.8))
 kit.piece(funnel,"smoke","funnel",Vector3.ZERO,Vector3.ONE)
 for i in 3:
  var gust := kit.piece(city,"smoke","smoke",Vector3(9.9+i*.87,STREET+7.13+i*.32,9.3),Vector3(1.60+i*.24,1.22,1.34))
  gust.rotation.z = -.44+i*.03
 # An outer ring closes the horizon behind both avenues, including oblique views.
 # Three tower crowns and uneven gaps preserve the silhouette at low resolution.
 for row in 2:
  var count := 38+row*7
  for i in count:
   var theta := TAU*(i+.33*row)/count
   var height := 4.7+float(posmod(i*13+row*7,11))*.74
   var radius := 29.0+row*10.0+2.9*sin(i*1.72)
   var far := kit.group(city,Vector3(radius*cos(theta),STREET-1,(radius+14)*sin(theta)))
   far.rotation.y = theta + i*.27
   var wide := 2.1+float(i%4)*.50
   kit.box(far,"haze",Vector3(0,height*.32,0),Vector3(wide,height*.64,2.4))
   kit.piece(far,"broken","haze",Vector3(0,height*.63,0),Vector3(wide,height*.37,2.4))
   if i%3==0:
    kit.box(far,"smoke",Vector3(-wide*.16,height*.99,0),Vector3(wide*.45,height*.32,1.35))
    kit.beam(far,"steel",Vector3(-.2,height,0),Vector3(-.25,height+1.5,0),.09,.09)
   elif i%3==1:
    kit.box(far,"smoke",Vector3(wide*.29,height*.72,.1),Vector3(wide*.31,height*.47,1.95))
 # Diagonal junctions cross the avenues in the middle distance, with gaps at the piers.
 for i in 4:
  var side := -1 if i%2==0 else 1
  var junction := kit.group(city,Vector3(side*9.4,STREET, -22+i*12.7))
  junction.rotation.y = side*.64
  for j in 3:
   var viaduct := kit.group(junction,Vector3((j-1)*3.35,0,(j-1)*.19))
   kit.trestle(viaduct,0,2.45)
   kit.span(kit.group(viaduct,Vector3(0,2.53,0),Vector3(1,1.45,1.84)),2.96,.14*(j-1))
 # A cross-street beyond each end gives the city a skyline on wider cameras.
 for end in [-1,1]:
  for i in 7:
   var far := kit.group(city,Vector3((i-3)*4.65,STREET-1,end*(41.0+abs(i-3))))
   _block(far,Vector3(3,5.0+float((i*5)%8),3.1),i%4)
 _batch(city)

func build_edges(p: Node3D) -> void:
 var framing := kit.group(p.scenery_root,Vector3.ZERO)
 framing.name = "ExpresswayShoulders"
 var layout := scenery_layout(p)
 for plan: Dictionary in layout.plans([{"side":-1,"at":.80},{"side":1,"at":.51},{"side":-1,"at":.18}]):
  var section := kit.group(framing,Vector3.ZERO)
  var id: int = plan.id % 3
  kit.box(section,"burned" if id!=1 else "facade",Vector3(0,-.7,0),Vector3(1.72,1.35,2.08))
  kit.box(section,"concrete",Vector3(0,-.062,0),Vector3(1.79,.16,2.16))
  if id==0:
   var shelter := kit.build_variant("collapsed_storefront")
   section.add_child(shelter)
   shelter.scale = Vector3(1.25,1.55,1.2)
   kit.street_sign(kit.group(section,Vector3(-.56,0,.68)),.85)
  elif id==1:
   var taxi := kit.group(section,Vector3(.03,0,.19))
   taxi.rotation.y = -.33
   kit.car(taxi)
   kit.trestle(section,-.54,1.03)
  else:
   kit.piece(section,"broken","facade",Vector3(0,0,-.36),Vector3(1.42,1.25,.78))
   kit.beam(section,"rebar",Vector3(.46,.79,-.08),Vector3(.55,1.23,-.03),.05,.05)
  if id!=1: _fire(section,Vector3(.69,-.38,-.50),.50)
  section.rotation.y = plan.side * (.13+id*.16)
  if not layout.place_group(p,section,plan.side,plan.at,32.0,-1.75): section.free()
 p.scenery_group_count = layout.occupied.size()
 _batch(framing)

func _batch(root: Node3D) -> void:
 # The standard recipe records the CPU transforms when baking with the dummy renderer.
 var groups := {}
 var inv := root.global_transform.affine_inverse()
 for part: MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
  var key := str(part.mesh.get_instance_id()) + "/" + str(part.material_override.get_instance_id())
  if not groups.has(key): groups[key] = {"mesh":part.mesh,"mat":part.material_override,"poses":[]}
  groups[key].poses.append(inv*part.global_transform)
 for child in root.get_children(): child.free()
 for data: Dictionary in groups.values():
  var multi := MultiMesh.new()
  multi.transform_format = MultiMesh.TRANSFORM_3D
  multi.mesh = data.mesh
  multi.instance_count = data.poses.size()
  for i in multi.instance_count: _set_instance_transform(multi,i,data.poses[i])
  var instance := MultiMeshInstance3D.new()
  instance.multimesh = multi
  instance.material_override = data.mat
  instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  root.add_child(instance)
