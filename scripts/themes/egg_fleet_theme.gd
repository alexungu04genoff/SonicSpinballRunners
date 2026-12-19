extends "res://scripts/themes/theme_definition.gd"
## Phase 3: selected ship albedos on the shared authored terrain and routes.
const Selected = preload("res://scripts/themes/egg_fleet_selected_materials.gd")
const Decor = preload("res://scripts/decor/egg_fleet_decor.gd")
var ship_materials: Dictionary = {}
var _decor: RefCounted
var _ramp: Material
var _catwalk: Material
var _guard: Material
var _bank: Material
var _loop_wall: Material
var _loop_cap: Material
var _support: Material

func _init() -> void:
 theme_id = "egg_fleet"
 display_name = "Egg Fleet"
 edge_trim_color = Color("c93630")
 floor_material = Selected.surface("1B", 0, Vector2(4.0, 4.0), "terrain_ground")
 top_material = Selected.surface("5D", 0, Vector2(2.0, 2.0), "terrain_upper", true)
 side_material = Selected.surface("3D", 5, Vector2(Selected.WALL_REPEAT, 0.26), "terrain_walls", true)
 cliff_material = Selected.surface("3D", 5, Vector2(Selected.HULL_REPEAT, 1.71))
 floor_border_material = Selected.surface("2E", 2, Vector2(0.48, 1.0), "terrain_borders")
 top_border_material = Selected.surface("6E", 2, Vector2(0.48, 1.0), "terrain_ledges")
 floor_border_width = 6.0
 top_border_width = 3.5
 _ramp = Selected.surface("7D", 3, Vector2(1.0, 1.6), "ramps")
 _catwalk = Selected.surface("10A", 3, Vector2(1.0, 1.6), "ramps")
 _guard = Selected.surface("8E", 6, Vector2(0.72, 1.0), "terrain_borders")
 _bank = Selected.surface("3D", 8, Vector2(1.56, 0.78), "terrain_walls", true)
 _loop_wall = Selected.surface("3D", 7, Vector2(1.56, 1.0), "terrain_walls", true)
 _loop_cap = Selected.surface("4A", 7, Vector2(0.52, 1.0), "terrain_ledges", true)
 _loop_cap.set_meta("full_width_strip_uv", true)
 _support = material(Color("c93630"))
 # Complete selected modules belong on the matching ship parts.
 for id: String in ["9A", "11E", "12B", "13A", "14E", "15A"]:
  ship_materials[id] = Selected.surface(id, 4, Vector2.ONE, "decor")
 _decor = Decor.new(ship_materials)

func create_decor(_presentation: Node3D) -> RefCounted:
 return _decor

func wrap_wall_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return Selected.wrap_contour(mesh, outline, 1, Selected.WALL_REPEAT * 2.0)

func wrap_facade_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return Selected.wrap_contour(mesh, outline, 0, Selected.HULL_REPEAT)

func ramp_materials() -> Dictionary:
 return {"deck": _catwalk, "edge": _guard, "border": _guard, "fascia": _guard,
  "support": _support, "accent": material(Color("f0be44"))}

func terrain_track_style() -> Dictionary:
 return {"profile": &"bridge", "track": _ramp, "wall": _loop_wall, "crown": _catwalk,
  "trim": _loop_cap, "ramp_trim": _guard, "ramp_wall": _bank, "support": _support}

func configure_environment(p: Node3D) -> void:
 # Keep the approved shared lighting and camera; ships use the existing backdrop.
 p._world_environment.environment.background_color = Color("8cafc9")

func build_edges(p: Node3D) -> void:
 var root := Node3D.new()
 root.name = "EggFleetOutboardDecks"
 p.scenery_root.add_child(root)
 var layout := scenery_layout(p)
 # This first kit has two deliberate compositions, independent of other themes'
 # denser defaults. Egg Fleet has no saved scenery-density controls yet.
 layout.density = 1.0
 for plan: Dictionary in layout.plans([{"side": -1, "at": 0.80}, {"side": 1, "at": 0.26}]):
  if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
  var group := Node3D.new()
  group.name = "EngineOutrigger" if int(plan.id) % 2 == 0 else "CommandOutrigger"
  root.add_child(group)
  _decor.piece(group, "hull", "blue", Vector3(0, -0.27, 0), Vector3(1.23, 0.53, 1.55))
  _decor.box(group, "red", Vector3(0, 0.02, 0), Vector3(2.4, 0.14, 2.4))
  _decor.box(group, "steel", Vector3(0, 0.105, 0), Vector3(2.08, 0.035, 2.08))
  if int(plan.id) % 2 == 0:
   _decor.attach(group, "twin_engines", Vector3(0, 0.13, 0.3), 1.0)
   _decor.attach(group, "stabilizer_fins", Vector3(0, 0.13, -0.69), 0.85)
  else:
   _decor.attach(group, "bridge_tower", Vector3(0, 0.13, -0.45), 1.1)
   _decor.attach(group, "cannon_mount", Vector3(0.26, 0.13, 0.59), 0.75)
   _decor.attach(group, "antenna_mast", Vector3(-0.85, 0.13, -0.5), 0.8)
  _decor.attach(group, "signal_panel", Vector3(-0.7, 0.13, 0.83), 0.65)
  _decor.panel(group, "14E", Vector3(0, -0.36, 1.156), Vector2(0.66, 0.6))
  group.rotation.y = layout.varied("yaw/" + str(plan.id), 0.0, 0.08)
  # Measure the full rotated meshes against the outer contour. No gameplay nodes.
  if not layout.place_group(p, group, plan.side, plan.at, 28.0, -0.38): group.free()
 p.scenery_group_count = layout.occupied.size()
 await _build_flanking_fleet(p, root)

func _build_flanking_fleet(p: Node3D, root: Node3D) -> void:
 # Ships beside the active Act need Act-local coordinates. The shared backdrop
 # is offset by the streamer and cannot guarantee visible escorts at this deck.
 var length: float = p.table_bounds.size.y * p.SCALE
 var count := clampi(floori(length / 2.25), 1, 5)
 var escort_scale := minf(0.56, (length / count - 0.4) / 4.5)
 var escorts := scenery_layout(p)
 escorts.density = 1.0
 for side: int in [-1, 1]:
  for i in count:
   if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
   var ship: Node3D = _decor.build_variant("escort_ship")
   ship.name = "PortEscort%d" % i if side < 0 else "StarboardEscort%d" % i
   root.add_child(ship)
   ship.scale = Vector3.ONE * escort_scale
   ship.rotation.y = side * (0.08 if i % 2 == 0 else -0.12)
   var fraction := (float(i) + 0.5) / count
   # Full hulls, fins and engines clear the real deck contour. The small air gap
   # lets the nearest hull enter a normal follow-camera shot along either edge.
   if not escorts.place_group(p, ship, side, fraction, 14.0, -0.38): ship.free()
 var carriers := scenery_layout(p)
 carriers.density = 1.0
 for side: int in [-1, 1]:
  if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
  var ship: Node3D = _decor.build_variant("carrier_ship")
  ship.name = "PortCarrier" if side < 0 else "StarboardCarrier"
  root.add_child(ship)
  ship.scale = Vector3.ONE * minf(0.76, (length - 0.5) / 7.5)
  ship.rotation.y = side * 0.18
  if not carriers.place_group(p, ship, side, 0.56 if side < 0 else 0.44, 135.0, -1.3): ship.free()
 p.scenery_group_count += escorts.occupied.size() + carriers.occupied.size()

func build_background(p: Node3D) -> void:
 var root := Node3D.new()
 root.name = "DistantEggFleet"
 p.scenery_root.add_child(root)
 var center: Vector3 = p.map_point(p.table_bounds.get_center())
 var half_width: float = p.table_bounds.size.x * p.SCALE * 0.5
 var length: float = p.table_bounds.size.y * p.SCALE
 _build_cloud_banks(p, root, center, length)
 # The distant formation supplements the Act-local escort lines. Leave air
 # between silhouettes so their red fins and blue hulls remain distinct.
 var positions := [
  Vector3(-half_width - 3.8, -1.65, length * 0.23),
  Vector3(half_width + 4.1, -2.2, -length * 0.18),
  Vector3(-half_width - 8.0, -3.4, -length * 0.45),
  Vector3(half_width + 8.5, -3.8, length * 0.42),
  Vector3(-half_width - 6.5, -2.6, length * 0.8),
  Vector3(half_width + 6.8, -3.0, length * 0.94),
 ]
 for i in positions.size():
  if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
  var ship: Node3D = _decor.build_variant("carrier_ship" if i < 2 else "escort_ship")
  root.add_child(ship)
  ship.position = center + positions[i]
  ship.rotation.y = [-0.32, 0.24, -0.16, 0.45, -0.25, 0.3][i]
  ship.scale = Vector3.ONE * (0.9 if i < 2 else 1.15)
 # Supporting ships continue at their original spacing behind the six larger silhouettes.
 # Extend the rows through the shared backdrop's entrance offset so the fleet
 # continues behind the active Act, not only at the far end of the Zone.
 for side: int in [-1, 1]:
  for rank in 2:
   var row_count := ceili(maxf(length, 72.0) / 5.76) + 1
   for row in row_count:
    if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
    var pattern := (row+1+side+rank*2)%7
    # Leave the inside rank open alongside the carrier and its escort.
    if rank == 0 and pattern == 4: continue
    var carrier := rank == 1 and pattern in [2,6]
    var ship: Node3D = _decor.build_variant("carrier_ship" if carrier else "escort_ship", true)
    ship.name = "Fleet_%s_%d_%d" % ["Port" if side < 0 else "Starboard", rank, row]
    root.add_child(ship)
    var spacing := 5.76
    var stagger := spacing * (rank*.28 + (.18 if side>0 else 0.0) + .09*sin(row*1.93))
    ship.position = center + Vector3(
     side * (half_width + 1.15 + rank * 2.6 + (row % 2) * 0.3),
     -2.2 - rank * 1.24 - (pattern % 3) * 0.23,
     (row - (row_count - 1) * 0.5) * spacing + stagger)
    ship.rotation.y = side * (.10 + (pattern%4)*.085)
    ship.rotation.z = side * .10 * sin(pattern*2.35)
    ship.scale = Vector3.ONE * (0.62 if carrier else 0.55 + ((row + rank) % 3) * 0.08)

func _build_cloud_banks(p: Node3D, root: Node3D, center: Vector3, length: float) -> void:
 # Sky Sanctuary's distant cloud sea and its sixty three-lobe cumulus banks.
 var sea := PlaneMesh.new()
 sea.size = Vector2(240.0, maxf(240.0, length * 3.0))
 var sea_material := ShaderMaterial.new()
 sea_material.shader = preload("res://scripts/themes/egg_fleet_clouds.gdshader")
 var sea_node: MeshInstance3D = p.mesh_node(sea, sea_material, center + Vector3.DOWN * 13.0, root)
 sea_node.name = "DistantCloudSea"
 sea_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

 var lobes := MultiMesh.new()
 lobes.transform_format = MultiMesh.TRANSFORM_3D
 lobes.mesh = p.sphere(1.0, p.Density.Family.TINY)
 lobes.instance_count = 60 * 3
 var rng := RandomNumberGenerator.new()
 rng.seed = 731924
 var centers: Array[Vector2] = []
 var depth := 15.0 * maxf(2.8, length / 18.0)
 for i in 60:
  # Keep the same bank count and coverage, breaking up rows and long chains.
  var point := Vector2.ZERO
  for attempt in 24:
   point = Vector2(rng.randf_range(-47.6, 47.6), rng.randf_range(-depth, depth))
   var separated := true
   for previous: Vector2 in centers:
    if point.distance_squared_to(previous) < 64.0:
     separated = false
     break
   if separated: break
  centers.append(point)
  var at := Vector3(point.x, rng.randf_range(-11.6, -9.7), point.y)
  var turn := Basis(Vector3.UP, rng.randf_range(-PI, PI))
  var spread := Vector3(rng.randf_range(0.75, 1.3), rng.randf_range(0.8, 1.1), rng.randf_range(0.8, 1.25))
  for lobe in 3:
   var crown := lobe == 1
   var offset := Vector3((lobe - 1) * 2.0, 0.8 if crown else -0.15, lobe * 0.45)
   var size := Vector3(2.6, 2.1, 2.3) if crown else Vector3(2.25, 1.45, 1.95)
   offset += Vector3(rng.randf_range(-0.25, 0.25), 0.0, rng.randf_range(-0.35, 0.35))
   size *= spread * rng.randf_range(0.9, 1.1)
   _set_instance_transform(lobes, i * 3 + lobe, Transform3D(turn * Basis.from_scale(size), at + turn * (offset * spread)))
 var banks := MultiMeshInstance3D.new()
 banks.name = "CloudBanks"
 banks.position = center
 banks.multimesh = lobes
 var billow := material(Color("e9f1f7"))
 billow.roughness = 1.0
 billow.metallic_specular = 0.0
 banks.material_override = billow
 banks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(banks)
