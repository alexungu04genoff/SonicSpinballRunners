extends "res://scripts/themes/theme_definition.gd"
## Gravity laboratory. The 2D Act remains authoritative.
const Materials := preload("res://scripts/themes/crazy_gadget_materials.gd")
const Library := preload("res://scripts/decor/crazy_gadget_decor.gd")
const Contour := preload("res://scripts/themes/egg_fleet_selected_materials.gd")
const SkyShader := preload("res://scripts/themes/crazy_gadget_sky.gdshader")
const MODULES := ["red","green","blue","yellow","red","green","purple","green","red"]
var art := Materials.new()
var kit := Library.new(art.finishes)
var tread: ShaderMaterial
var guard: ShaderMaterial

func _init() -> void:
 theme_id = "crazy_gadget"
 display_name = "Crazy Gadget"
 edge_trim_color = Color("93b6a0")
 floor_material = art.tile("deck",0,Vector2(1.52,1.52))
 floor_material.set_shader_parameter("enamel", Color("c8f2fd"))
 top_material = art.tile("upper",0,Vector2(1.14,1.14))
 top_material.set_shader_parameter("enamel", Color("efffd0"))
 floor_border_width = 6.0
 top_border_width = 4.0
 floor_border_material = art.tile("sill",2)
 top_border_material = art.tile("ledge",2)
 side_material = art.tile("bulkhead",1,Vector2(.74,.37))
 cliff_material = art.tile("bulkhead",1,Vector2(1.42,.82))
 tread = art.tile("tread",3,Vector2(1,.70))
 tread.set_meta("surface_distance_uv",true)
 guard = art.tile("guard",2)
 guard.set_meta("route_strip_uv",true)
 guard.set_meta("loop_strip_uv",true)

func wrap_wall_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return Contour.wrap_contour(mesh,outline,1,.74)

func wrap_facade_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return Contour.wrap_contour(mesh,outline,0,1.42)

func terrain_track_style() -> Dictionary:
 return {"profile":&"cabinet","track":tread,"wall":side_material,"ramp_wall":side_material,
  "crown":tread,"trim":guard,"support":art.finishes.alloy}

func ramp_materials() -> Dictionary:
 return {"deck":tread,"edge":guard,"border":guard,"fascia":guard,"support":art.finishes.alloy,"accent":art.finishes.green_field}

func create_decor(_p: Node3D) -> RefCounted:
 return kit

func configure_environment(p: Node3D) -> void:
 var sky := Sky.new()
 var backdrop := ShaderMaterial.new()
 backdrop.shader = SkyShader
 backdrop.set_shader_parameter("orbital_haze",Color("304770"))
 backdrop.set_shader_parameter("limb_color",Color("73c4e6"))
 sky.sky_material = backdrop
 sky.radiance_size = Sky.RADIANCE_SIZE_128
 sky.process_mode = Sky.PROCESS_MODE_QUALITY
 var env: Environment = p._world_environment.environment
 env.background_mode = Environment.BG_SKY
 env.sky = sky
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("c4e6d1")
 env.ambient_light_energy = .56
 env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
 env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
 env.glow_enabled = false
 var key: DirectionalLight3D = p._key_light
 key.rotation_degrees = Vector3(-54,-33,0)
 key.light_color = Color("f7f8e6")
 key.light_energy = .91

func build_edges(p: Node3D) -> void:
 var layout := scenery_layout(p)
 var local := kit.group(p.scenery_root,Vector3.ZERO)
 local.name = "LaboratoryServiceBays"
 var plans := layout.plans([{"side":-1,"at":.20},{"side":1,"at":.41},{"side":-1,"at":.65},{"side":1,"at":.86}])
 for plan: Dictionary in plans:
  var bay := kit.group(local,Vector3.ZERO)
  var side: int = plan.side
  kit.slab(bay,"shell",Vector3(0,-.18,0),Vector3(1.45,.38,2.25))
  kit.slab(bay,"graphite",Vector3(0,-.44,0),Vector3(1.17,.23,1.97))
  if plan.id%2 == 0:
   # An oblique warp conduit disappears behind the pressure bulkhead.
   kit.slab(bay,"hull",Vector3(side*.46,.26,-.47),Vector3(.32,.94,1.12))
   var socket := kit.group(bay,Vector3(side*.20,.52,-.43))
   socket.rotation.y = -side*PI*.52
   kit.tube_mouth(socket,Vector3.ZERO,1.08)
   kit.emitter(bay,Vector3(-side*.28,0,.62),.96)
   # Two angled buttresses hold the roof clear of the service platform.
   for end: int in [-1,1]:
    kit.beam(bay,"alloy",Vector3(side*.63,.04,end*.90),Vector3(side*.34,.97,end*.90),.14,.20)
   kit.slab(bay,"graphite",Vector3(side*.41,1.0,0),Vector3(.41,.17,2.1))
   kit.slab(bay,"green",Vector3(side*.40,1.10,0),Vector3(.28,.035,1.55))
   # A red inspection window sits between the angled end frames of the warp bay.
   kit.slab(bay,"graphite",Vector3(side*.58,.56,0),Vector3(.11,.74,1.62))
   kit.slab(bay,"gravity",Vector3(side*.51,.56,0),Vector3(.055,.54,1.44))
   kit.beam(bay,"graphite",Vector3(side*.47,.28,-.64),Vector3(side*.47,.83,.64),.065,.070)
   kit.slab(bay,"core",Vector3(side*.44,.91,0),Vector3(.045,.044,1.46))
  else:
   kit.slab(bay,"gravity",Vector3(side*.50,.27,-.67),Vector3(.31,.53,.42))
   kit.slab(bay,"gravity",Vector3(side*.50,.27,.68),Vector3(.31,.53,.42))
   for i in 3:
    kit.slab(bay,"green_field",Vector3(side*.50,.18+.12*i,0),Vector3(.065,.057,1.12))
   kit.arrow(bay,Vector3(-side*.23,.26,.23),.53)
  if layout.place_group(p,bay,side,plan.at,27.0,-.91): continue
  bay.free()
  # Keep a single warp socket when the extra service bay cannot clear its neighbors.
  if plan.id == layout.primary_count and layout.density > 1.5 and layout.density <= 2.5:
   # The freestanding socket faces the camera on either edge. Each attempt owns
   # a fresh model because placement applies the secondary scale in place.
   for edge: int in [side,-side]:
    var pod := kit.build_variant("warp_socket")
    local.add_child(pod)
    kit.slab(pod,"shell",Vector3(0,-.17,0),Vector3(1.,.34,.70))
    if layout.place_group(p,pod,edge,plan.at,27.0,-.91): break
    pod.free()
 p.scenery_group_count = layout.occupied.size()

func build_background(p: Node3D) -> void:
 var center: Vector3 = p.map_point(p.table_bounds.get_center())
 var half_width: float = p.table_bounds.size.x*p.SCALE*.5
 var rows := ceili(maxf(80.,p.table_bounds.size.y*p.SCALE+28.)/5.7)
 var root := kit.group(p.scenery_root,center)
 root.name = "OrbitalTestRange"
 for side: int in [-1,1]:
  var sector: Node3D
  for row in rows:
   if row%5 == 0: sector = kit.group(root,Vector3.ZERO)
   if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
   var index := row + (2 if side == 1 else 0)
   var z := (row-(rows-1)*.5)*5.7 + side*1.1 + .57*sin(index*1.54)
   # Suspend polycubes at three elevations and turn their broad faces toward the course.
   var gap := 1.48 if index%5 == 3 else 0.0
   var rig := kit.group(sector,Vector3(side*(half_width+2.35+(index%3)*.65+gap),-2.25-.34*(index%3)-gap*.64,z))
   rig.rotation.y = side*(.35+.53*(index%4))
   rig.rotation.z = side*[0.0,.13,-.17][index%3]
   _block_array(rig,index)
   if row%3 == 1:
    var lab := kit.group(sector,Vector3(side*(half_width+7.5),-3.1,z-1.6))
    lab.rotation.y = side*.37
    _pressure_lab(lab)
    var start := lab.position + Vector3(side*1.25,-.03,0)
    var end := Vector3(side*(half_width+12.0),-4.77,lab.position.z-.95)
    kit.beam(sector,"alloy",start,end,.40,.48)
    kit.beam(sector,"hull",start+Vector3.DOWN*.3,end+Vector3.DOWN*.3,.55,.63)
   if row%6 == 2:
    var centrifuge := kit.group(sector,Vector3(side*(half_width+10.5),-5.8,z+2))
    centrifuge.rotation = Vector3(.38 if row%12 == 2 else -.56,side*.4,side*.12)
    _pressure_ring(centrifuge)
   if row%4 == 0:
    var truss := kit.group(sector,Vector3(side*(half_width+13.0),-5.0,z))
    _orbital_spine(truss)
   if row%5 == 4 or row == rows-1: _instance_sector(sector)

func _instance_sector(sector: Node3D) -> void:
 # Group the repeated hardware within a short run of test bays. The shared
 # CPU transform helper also supplies the headless baker's instance buffer.
 var batches := {}
 var inverse := sector.global_transform.affine_inverse()
 for part: MeshInstance3D in sector.find_children("*","MeshInstance3D",true,false):
  var key := [part.mesh, part.material_override]
  if not batches.has(key): batches[key] = {"mesh":part.mesh,"finish":part.material_override,"poses":[]}
  batches[key].poses.append(inverse * part.global_transform)
 for child in sector.get_children(): child.free()
 for batch: Dictionary in batches.values():
  var multi := MultiMesh.new()
  multi.transform_format = MultiMesh.TRANSFORM_3D
  multi.mesh = batch.mesh
  multi.instance_count = batch.poses.size()
  for i in multi.instance_count: _set_instance_transform(multi,i,batch.poses[i])
  var instance := MultiMeshInstance3D.new()
  instance.multimesh = multi
  instance.material_override = batch.finish
  instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  sector.add_child(instance)

func _block_array(rig: Node3D, index: int) -> void:
 const SHAPES := [
  [Vector3i(0,0,0),Vector3i(0,1,0),Vector3i(1,0,0),Vector3i(2,0,0)],
  [Vector3i(0,0,0),Vector3i(0,0,1),Vector3i(0,1,1),Vector3i(1,1,1)],
  [Vector3i(-1,0,0),Vector3i(0,0,0),Vector3i(1,0,0),Vector3i(0,0,1)],
  [Vector3i(0,-1,0),Vector3i(0,0,0),Vector3i(0,1,0),Vector3i(1,1,0)]]
 var unit := .91+.10*(index%3)
 var finish: String = MODULES[index%MODULES.size()]
 for v: Vector3i in SHAPES[index%4]: kit.cell(rig,finish,Vector3(v)*unit,unit)
 # A keyed steel coupler identifies each chain as part of the same experiment.
 kit.disc(rig,"graphite",Vector3(0,-.49*unit,0),Vector3(.65,.24,.65)*unit)

func _pressure_lab(root: Node3D) -> void:
 kit.slab(root,"hull",Vector3.ZERO,Vector3(2.6,1.3,4.0))
 kit.slab(root,"shell",Vector3(0,.70,0),Vector3(2.83,.24,4.18))
 kit.slab(root,"graphite",Vector3(0,.89,-.55),Vector3(2.24,.19,2.13))
 kit.slab(root,"green",Vector3(0,1.02,-.58),Vector3(1.95,.16,1.91))
 for z: float in [-1.34,0,1.34]:
  kit.slab(root,"graphite",Vector3(0,.03,z),Vector3(2.68,.64,.92))
  for x: int in [-1,1]:
   kit.slab(root,"green",Vector3(x*1.36,.06,z),Vector3(.10,.21,.76))
 kit.disc(root,"alloy",Vector3(0,.94,0),Vector3(1.1,.33,1.1))
 kit.collar(root,"gravity",Vector3(0,1.14,0),1.01)

func _pressure_ring(root: Node3D) -> void:
 # A faceted accelerator hall with a clear central bore, three berths and a
 # low-pressure spoke tunnel. Its footprint belongs entirely to the far colony.
 kit.part(root,"hoop","hull",Vector3.ZERO,Vector3(8.4,3.8,8.4))
 kit.part(root,"hoop","alloy",Vector3(0,.26,0),Vector3(7.7,1.5,7.7))
 kit.disc(root,"graphite",Vector3.ZERO,Vector3(2.1,1.5,2.1))
 kit.disc(root,"ceramic",Vector3(0,.83,0),Vector3(1.74,.35,1.74))
 for i in 3:
  var spoke := kit.group(root,Vector3.ZERO)
  spoke.rotation.y = TAU*i/3
  kit.slab(spoke,"hull",Vector3(2.1,0,0),Vector3(3.2,.51,.63))
  kit.slab(spoke,"shell",Vector3(3.56,.42,0),Vector3(1.01,.50,1.53))
  kit.slab(spoke,"green",Vector3(3.57,.70,0),Vector3(.60,.065,1.07))

func _orbital_spine(root: Node3D) -> void:
 # Far station superstructure: pressure drums carried by continuous paired spars.
 for x: int in [-1,1]:
  kit.slab(root,"hull",Vector3(x*1.05,0,0),Vector3(.41,.59,23.0))
 for z: float in [-7.4,0,7.4]:
  kit.disc(root,"hull",Vector3(0,-.58,z),Vector3(2.63,2.05,2.63),Vector3(PI*.5,0,0))
  kit.collar(root,"alloy",Vector3(0,-.58,z+.9),2.72,Vector3(PI*.5,0,0))
  for x: int in [-1,1]:
   kit.beam(root,"hull",Vector3(x*.92,0,z),Vector3(-x*.92,.17,z+3.1),.23,.26)
