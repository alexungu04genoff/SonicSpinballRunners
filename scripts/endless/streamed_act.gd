extends RefCounted
## Builds one resident Act a single physics shape or visual node at a time.
const Mechanics = preload("res://scripts/authored_act/pinball_mechanics.gd")
const Objects = preload("res://scripts/act_editor/gameplay_objects.gd")
const JoinTrim = preload("res://scripts/endless/act_join_trim.gd")
var plan: Dictionary
var document: Resource
var act_path: String
var runtime: Dictionary
var root := Node2D.new()
var visual := Node3D.new()
var background_visual: Node3D
var nodes: Array[Node] = []
var prepared_nodes: Array[Node] = []
var recipe: RefCounted
var source: Dictionary
var shapes: Array
var ready := false
var phase := 0
var index := 0
var shape_index := 0
var current_body: StaticBody2D
var ring_data: Array[Dictionary] = []
var game: Node
var contribution := preload("res://scripts/endless/foreground_contribution.gd").new()
var contribution_warm_until := 0
var _profile_cpu: Callable
var _finish_phase := 0
var _atomic_attachment := "--profile-atomic-attachment" in OS.get_cmdline_user_args()
var _whole_material_attachment := "--profile-whole-material-attachment" in OS.get_cmdline_user_args()
var _material_attachment := {}
var _join_caps := [[], [], [], []]

func _notification(what: int) -> void:
 if what != NOTIFICATION_PREDELETE: return
 # A scene close can interrupt incremental attachment. Attached nodes belong
 # to the game tree; only the still-detached warm nodes need explicit cleanup.
 for node: Node in prepared_nodes:
  if is_instance_valid(node) and node.get_parent() == null: node.free()

func initialize(owner_game: Node, entry: Dictionary, library: Node) -> void:
 game = owner_game
 if library.profile_enabled: _profile_cpu = library._record_cpu
 plan = entry
 document = library.documents[plan.id]
 act_path = library.paths[plan.id]
 source = library.runtimes[plan.id]
 shapes = library.shapes[plan.id]
 recipe = library.visuals[library.key(plan.theme, plan.id)]
 prepared_nodes = library.take_prepared_visuals(library.key(plan.theme, plan.id))
 root.name = "EndlessAct%d" % plan.sequence
 visual.name = root.name + "Visual"
 visual.position = TablePresentation.map_point(plan.offset)
 visual.visible = false
 visual.process_mode = Node.PROCESS_MODE_DISABLED
 root.process_mode = Node.PROCESS_MODE_DISABLED
 game.world.add_child(root)
 game.presentation.add_child(visual)
 background_visual = Node3D.new()
 background_visual.name = root.name + "LocalScenery"
 var backdrop: Node3D = game.backgrounds[plan.zone].root
 # Local props stay in Act coordinates even if the shared street is wider.
 background_visual.transform = backdrop.transform.affine_inverse() * visual.transform
 background_visual.visible = false
 background_visual.process_mode = Node.PROCESS_MODE_DISABLED
 backdrop.add_child(background_visual)
 var mechanics := Mechanics.new()
 mechanics.ball = game.ball
 mechanics.bind_ball_on_ready = false
 mechanics.scoring_active = false
 mechanics.banks = document.switch_banks.duplicate(true)
 root.add_child(mechanics)
 runtime = {"root": root, "mechanics": mechanics, "terrain": [], "objects": [], "flippers": [], "launch_tubes": [], "spawn": spawn(), "cell_size": document.cell_size}
 runtime.floor_outline = recipe.floor_outline
 mechanics.exit_obstacles = runtime.objects
 mechanics.cell_size = document.cell_size
 ring_data.assign(RingField.document_records(document, "act:%d" % plan.sequence, plan.offset))

func step() -> void:
 match phase:
  0: _terrain_step()
  1: _object_step()
  2:
   if index < recipe.records.size():
    var target: Node = background_visual if recipe.records[index].get("background", false) else visual
    if prepared_nodes.is_empty():
     recipe.instantiate_one(index, nodes, target)
    else:
     var node: Node = prepared_nodes[index]
     var parent: int = recipe.records[index].parent
     (target if parent < 0 else nodes[parent]).add_child(node)
     nodes.append(node)
    var attached := nodes[-1]
    if attached.has_meta("act_join_slot"):
     _join_caps[attached.get_meta("act_join_slot")].append([attached, attached.mesh])
    index += 1
   else:
    _finish_visual_step()
  3:
   # The complete root is already attached; activation has no recursive add_child.
   for animation: Dictionary in recipe.animations: nodes[animation.index].process_mode = Node.PROCESS_MODE_PAUSABLE
   root.process_mode = Node.PROCESS_MODE_PAUSABLE
   visual.process_mode = Node.PROCESS_MODE_PAUSABLE
   visual.visible = true
   background_visual.process_mode = Node.PROCESS_MODE_INHERIT
   background_visual.visible = true
   ready = true
   contribution_warm_until = Engine.get_process_frames() + 2
   phase = 4

func _finish_visual_step() -> void:
 # The unsaved control runs the original combined operation for CPU comparisons.
 # Normal play returns to the existing scheduler after each complete stage.
 _finish_stage()
 if _atomic_attachment:
  while phase == 2: _finish_stage()

func _finish_stage() -> void:
 var started := Time.get_ticks_usec() if _profile_cpu.is_valid() else 0
 var label: String
 var completed := true
 match _finish_phase:
  0:
   prepared_nodes.clear()
   recipe.bind_animations(nodes, game.presentation, runtime.mechanics)
   # Explicit PAUSABLE animation roots override the disabled staging parent.
   # Inherit until activation so poses/materials cannot change between stages.
   for animation: Dictionary in recipe.animations: nodes[animation.index].process_mode = Node.PROCESS_MODE_INHERIT
   label = "live.bind_animations"
  1:
   completed = _attach_materials(visual)
   label = "live.atmosphere_foreground"
  2:
   completed = _attach_materials(background_visual, true)
   label = "live.atmosphere_scenery"
  3:
   # Capture the authored rest pose before diagnostics apply a nonzero phase.
   contribution.capture(self)
   var motion: RefCounted = game.backgrounds[plan.zone].layer.get("motion")
   if motion != null:
    motion.attach(visual)
    motion.attach(background_visual, true)
   phase = 3
   label = "live.contribution_capture"
 if completed: _finish_phase += 1
 if started > 0:
  _profile_cpu.call(label, started)
  if game.started: _profile_cpu.call(label.replace("live.", "play."), started)

func _attach_materials(target: Node, scenery := false) -> bool:
 var atmosphere: RefCounted = game.backgrounds[plan.zone].layer.atmosphere
 # The loading screen can finish whole roots without extending startup across
 # extra frames. During play, return between bounded collection slices.
 if not game.started or _whole_material_attachment or _atomic_attachment:
  atmosphere.attach(target, false, scenery)
  return true
 return atmosphere.attach_step(target, _material_attachment, scenery)

func preparing_materials() -> bool:
 return phase == 2 and _finish_phase in [1, 2] and not _whole_material_attachment and not _atomic_attachment

func _terrain_step() -> void:
 if index >= source.terrain.size():
  phase = 1
  index = 0
  return
 var item: Dictionary = source.terrain[index]
 if current_body == null:
  current_body = StaticBody2D.new()
  current_body.name = "Terrain%d" % index
  current_body.position = plan.offset
  current_body.collision_layer = 1
  current_body.collision_mask = 2
  current_body.physics_material_override = item.body.physics_material_override
  root.add_child(current_body)
  var descriptor := item.duplicate()
  descriptor.body = current_body
  descriptor.points = item.points.duplicate()
  for i in descriptor.points.size(): descriptor.points[i] += plan.offset
  runtime.terrain.append(descriptor)
  shape_index = 0
 elif shape_index < shapes[index].size():
  var shape := CollisionShape2D.new()
  shape.shape = shapes[index][shape_index].shape
  shape.transform = shapes[index][shape_index].transform
  current_body.add_child(shape)
  shape_index += 1
 else:
  current_body = null
  index += 1

func _object_step() -> void:
 if index >= source.objects.size():
  runtime.mechanics.enemies.roll_skins(act_path)
  phase = 2
  index = 0
  return
 var item: Dictionary = source.objects[index]
 var descriptor := item.duplicate()
 descriptor.position = item.position + plan.offset
 var body: Node2D
 if item.has("mechanic"):
  body = item.body.duplicate() if item.type in ["lane_barrier", "moving_bumper", "sonic_loop"] else Node2D.new()
  var placement: Dictionary = document.gameplay_objects[index].duplicate(true)
  placement.object_id = descriptor.object_id
  placement.position = descriptor.position
  runtime.mechanics.add_object(placement, descriptor)
  if item.type == "launch_tube":
   body.free()
   body = preload("res://scripts/authored_act/launch_tube.gd").new()
   body.configure(Objects.properties(placement))
   descriptor.mechanic["tube"] = body
   runtime.launch_tubes.append(body)
  if item.type == "moving_bumper": descriptor.mechanic.body = body
 elif item.type in ["left_flipper", "right_flipper"]:
  var flipper := PlaygroundFlipper.new()
  for property: String in ["length", "radius", "side", "authored_rest_angle"]: flipper.set(property, item.body.get(property))
  flipper.ball = game.ball
  flipper.controls = game.controls
  flipper.tuning = game.tuning
  runtime.flippers.append(flipper)
  body = flipper
 else:
  body = item.body.duplicate()
 body.position = descriptor.position
 body.rotation_degrees = item.rotation_degrees
 descriptor.body = body
 runtime.objects.append(descriptor)
 root.add_child(body)
 index += 1

func bounds() -> Rect2:
 return Rect2(plan.offset, document.terrain_bounds().size)

func update_join(end: int, neighbor: RefCounted) -> void:
 if recipe.join_profiles.size() != 4: return
 for level in 2:
  var slot := end * 2 + level
  var covered := PackedVector2Array()
  if neighbor != null and plan.theme == neighbor.plan.theme and neighbor.recipe.join_profiles.size() == 4:
   var offset: float = (neighbor.plan.offset.x - plan.offset.x) * TablePresentation.SCALE
   for own: Vector2 in recipe.join_profiles[slot]:
    for other: Vector2 in neighbor.recipe.join_profiles[(1 - end) * 2 + level]:
     var shared := Vector2(maxf(own.x, other.x + offset), minf(own.y, other.y + offset))
     if shared.y > shared.x + JoinTrim.EPS: covered.append(shared)
  var replacements := {}
  for cap: Array in _join_caps[slot]:
   var node: MeshInstance3D = cap[0]
   var original: Mesh = cap[1]
   if not replacements.has(original):
    var box := original.get_aabb()
    var span := Vector2(box.position.x, box.end.x)
    var visible_spans := JoinTrim.remaining(span, covered)
    if visible_spans.is_empty(): replacements[original] = null
    elif visible_spans.size() == 1 and visible_spans[0].is_equal_approx(span): replacements[original] = original
    else: replacements[original] = JoinTrim.clip(original, visible_spans)
   var replacement: Mesh = replacements[original]
   node.visible = replacement != null
   node.mesh = replacement if replacement != null else original

func spawn() -> Vector2:
 return Vector2(document.spawn_position) + Vector2(plan.offset)
