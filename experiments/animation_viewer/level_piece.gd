extends "res://scripts/themes/themed_presentation.gd"
## One isolated presentation per visible tile. Keep all compiler bodies outside
## the scene tree so a preview can never receive input or simulate collisions.
const Catalog = preload("level_catalog.gd")
const Atmosphere = preload("res://scripts/atmosphere/runtime.gd")
const Compiler = preload("res://scripts/authored_act/act_runtime_compiler.gd")
const Mechanics = preload("res://scripts/authored_act/mechanics_presentation.gd")
const Wildlife = preload("res://scripts/decor/island_flicky.gd")
const Burst = preload("res://scripts/enemies/badnik_burst.gd")
const Goal = preload("res://scripts/prototype/goal_ring.gd")
const WarningSign = preload("res://scripts/prototype/exit_warning.gd")
const Motion = preload("res://scripts/theme_motion/controller.gd")
const Weather = preload("res://scripts/atmosphere/weather.gd")
const Detail = preload("res://scripts/endless/visual_detail.gd")
var motion: Motion
var original_poses := {}
var objects: Array[Dictionary] = []
var atmosphere: Atmosphere
var original_environment: Environment
var original_light := {}
var with_landscape := false
var background_only := false
var specials: CharacterSpecials
var effect := ""
var feedback: Node3D
var missing := false
var source := ""
var duration := 4.0
var focus := Vector3.ZERO
var bounds := AABB()
var bodies := Node.new()
var visuals: Mechanics
var wildlife: Array[Wildlife] = []
var terrain_only := false

# The normal streaming presenter yields here. The viewer already builds only
# one model per frame, and a card must be ready to seek immediately on return.
func stream_checkpoint(_force := false) -> void:
 pass

func _finish_terrain_skin() -> void:
 # Build the requested background layers after the isolated geometry.
 pass

func _build_authored_grid(_bounds: Rect2, _cell_size: float) -> void:
 pass

func _build_authored_objects(runtime: Dictionary) -> void:
 if not terrain_only: super._build_authored_objects(runtime)

func _exit_tree() -> void:
 if motion: motion.release()
 bodies.free()

func _setup(definition: RefCounted) -> void:
 set_theme_definition(definition)
 authored_mode = true
 camera_follow_enabled = false
 ball = PlaygroundBall.new()
 ring_field = RingField.new()
 bodies.add_child(ball)
 bodies.add_child(ring_field)

func prepare_lights(definition: RefCounted, variant: Dictionary) -> void:
 # A single non-rendering table supplies Zone lighting to the actor grid.
 _setup(definition)
 _build_shared(ActGeometry.new().terrain_bounds())
 set_process(false)
 theme_definition.configure_environment(self)
 _remember_lighting()
 relight(variant)

func prepare_model(model: Dictionary, definition: RefCounted, variant: Dictionary, output: Camera3D) -> void:
 camera = output
 _setup(definition)
 var document := ActGeometry.new()
 var showcase: bool = model.get("path", "") == Catalog.SHOWCASE
 var layer: String = model.get("layer", "")
 if not layer.is_empty():
  document.spawn_position = document.terrain_bounds().get_center()
 elif model.has("path"):
  var loaded := ActGeometry.load_document(model.path)
  if not loaded.document:
   _fail(loaded.error)
   return
  document = loaded.document
  if showcase:
   Catalog.cover_decor(document, decor_skin)
   if model.has("section"): Catalog.slice_court(document, model.section)
  elif document.title != model.title: source = document.title
 else:
  document.spawn_position = Vector2(70, 70)
  if model.has("shape"):
   var shape: Dictionary = model.shape
   document.placements.append({"shape_id": shape.id, "base_size": shape.size, "anchor": Vector2i(4, 4),
    "quarter_turns": 0, "flip_h": false, "flip_v": false, "terrain_scale": Catalog.Shapes.DEFAULT_SCALE})
  elif model.has("kind") and model.kind not in ["ring", "goal"]:
   var object := Catalog.Objects.make_placement(model.kind)
   object.properties.merge(model.properties, true)
   # Leave clearance for both launch lanes and the longest loop.
   document.grid_size = Vector2i(32, 32)
   object.position = document.terrain_bounds().get_center()
   document.gameplay_objects.append(object)
  elif not model.has("slot"):
   document.grid_size = Vector2i(4, 4)
 authored_cell_size = document.cell_size
 ball.radius = Compiler.Dimensions.BALL_RADIUS_CELLS * authored_cell_size
 ring_field.ring_radius = Compiler.Dimensions.RING_RADIUS_CELLS * authored_cell_size
 var area := Rect2(Vector2.ZERO, document.red_gutter_bounds().end)
 if not layer.is_empty():
  _build_shared(area)
  _initialize_terrain_skin()
 elif model.has("slot"):
  _build_shared(area)
  get_node("TableFloor").free()
  var prop: Node3D = decor_skin.instantiate_slot("viewer", model.slot)
  if not prop:
   _fail("Missing decor model")
   return
  add_child(prop)
  prop.scale = Vector3.ONE * authored_cell_size * SCALE
  prop.position.y = RAIL_HEIGHT + RAIL_CAP_HEIGHT
 elif model.has("effect") or model.get("kind") == "goal":
  _build_effect(model.get("effect", "goal"), document, area)
 else:
  var tuning := PhysicsTuning.new()
  var controls := PlaygroundInput.new()
  bodies.add_child(tuning)
  bodies.add_child(controls)
  var runtime := Compiler.compile(document, tuning, controls, ball)
  if not runtime.root:
   _fail(runtime.error)
   return
  bodies.add_child(runtime.root)
  # Apply the same subpixel contour tolerance as the streamed presentation
  # before inferring the facade from the authored walls. Bodies stay untouched.
  if model.has("path"):
   for wall: Dictionary in runtime.terrain:
    wall.points = Detail.contour(wall.points, wall.closed)
   if runtime.has("floor_outlines"):
    for i in runtime.floor_outlines.size(): runtime.floor_outlines[i] = Detail.contour(runtime.floor_outlines[i])
  terrain_only = not model.has("kind") and not showcase
  if terrain_only:
   runtime.decor_slots = []
   build_authored(runtime, area, authored_cell_size)
   if model.has("shape"): terrain_root.get_node("AuthoredPlayfieldFloor").free()
  else:
   flippers = runtime.flippers
   if showcase:
    ring_field.rings = RingField.document_records(document, "review")
    build_authored(runtime, area, authored_cell_size)
    if document.goal_position != null:
     var goal := Goal.new()
     add_child(goal)
     goal.configure(document, Vector2.ZERO)
    source = "%d placements   ·   %d props   ·   %d rings" % [runtime.objects.size(), decor_root.get_child_count(), ring_visuals.size()]
   else:
    if model.kind == "ring": ring_field.rings.append({"position": Vector2.ZERO, "active": true})
    _build_shared(area)
    get_node("TableFloor").free()
    _build_authored_objects(runtime)
   visuals = get_node("AuthoredPinballVisuals")
   visuals.set_process(false)
   objects.assign(runtime.mechanics.items)
   for paddle in flipper_retracted_visuals: paddle.hide()
 set_process(false)
 ball_visual.hide()
 theme_definition.configure_environment(self)
 if not layer.is_empty() or showcase:
  scenery_settings = ScenerySettings.read(Catalog.SHOWCASE, definition.theme_id)
  get_viewport().transparent_bg = false
  table_bounds = document.terrain_bounds()
  if layer in ["", "scene", "far"]: _far_scenery()
  if layer in ["", "scene", "near"]: _build_local_scenery()
  if not layer.is_empty(): _key_light.shadow_enabled = false
  for node: GeometryInstance3D in scenery_root.find_children("*", "GeometryInstance3D", true, false):
   node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # Use the same flock in every tile of a comparison. A live perch can roll
 # a color when first bound. Keep that choice on this viewer's Zone instance.
 var flock: Dictionary = definition.get_meta("viewer_flock", {})
 for child in find_children("*", "Node3D", true, false):
  if child.has_meta("theme_motion"): original_poses[child] = child.transform
  if child is Wildlife:
   var perch: Vector3 = child.global_position
   if flock.has(perch): child.set("plumage", flock[perch])
   child.bind_model()
   if child.get("plumage") is String: flock[perch] = child.get("plumage")
   child.set_process(false)
   wildlife.append(child)
 if not flock.is_empty(): definition.set_meta("viewer_flock", flock)
 background_only = not layer.is_empty()
 with_landscape = showcase or background_only
 _remember_lighting()
 if definition.theme_id in Motion.Registry.SCENERY_IDS and (showcase or not layer.is_empty() or model.has("slot")):
  motion = Motion.new()
  motion.configure(definition.theme_id)
 relight(variant)
 sample(0.0)
 if showcase or not layer.is_empty():
  # Oceans, skies and cloud banks can be hundreds of units wide. Frame the
  # review court at the center of the scenery instead of their outer extents.
  var extent := table_bounds.size * SCALE
  var margin := 0.7 if showcase else (4.2 if layer in ["scene", "far"] else 2.0)
  bounds = AABB(Vector3(-margin, -1.45, -margin), Vector3(extent.x + margin * 2, 3.2, extent.y + margin * 2))
  focus = bounds.get_center()
  if layer == "sky": source = "Zone sky"
  elif not layer.is_empty():
   source = "%d scenery groups" % scenery_root.get_child_count() if scenery_root.get_child_count() else "No separate scenery in this layer"
 else:
  _measure()

func _remember_lighting() -> void:
 original_environment = _world_environment.environment
 for field: String in Atmosphere.LIGHT_FIELDS: original_light[field] = _key_light.get(field)
 original_light.quaternion = _key_light.quaternion

## Reuse the compiled court, its animation clock and its camera when cycling.
## Restore the sources first so that a second palette cannot inherit the first.
func relight(variant: Dictionary) -> void:
 if atmosphere:
  if motion:
   motion.seek(-1.0)
   motion.release()
   for node: Node3D in original_poses: node.transform = original_poses[node]
  atmosphere.bindings.restore()
  for field: String in original_light: _key_light.set(field, original_light[field])
 atmosphere = Atmosphere.new()
 atmosphere.configure(theme_definition.theme_id, variant, original_environment, _key_light)
 _world_environment.environment = atmosphere.environment
 atmosphere.attach(self, true)
 if with_landscape:
  if background_only: _key_light.shadow_enabled = false
  preload("res://scripts/atmosphere/directional_fog.gd").apply(camera, atmosphere.values)
  Weather.apply_surface(camera, atmosphere.values, true, not background_only)
  var air := atmosphere.values.duplicate()
  air["weather/thunder"] = 0.0 # No random lightning or audio in a tiled review.
  Weather.apply_air(get_viewport(), air, true, true)
 if motion:
  if scenery_root: motion.attach(scenery_root, true)
  motion.attach(self)

func _far_scenery() -> void:
 # Match the game's shared three-court background footprint.
 var local_bounds := table_bounds
 table_bounds = Rect2(0, 0, 600, 1800)
 var outline := authored_floor_outline
 authored_floor_outline = PackedVector2Array()
 authored_mode = false
 theme_definition.build_background(self)
 for child in scenery_root.get_children():
  child.set_meta("atmosphere_scenery", "far")
  if child is Node3D: child.position += map_point(local_bounds.get_center() - table_bounds.get_center())
 authored_mode = true
 authored_floor_outline = outline
 table_bounds = local_bounds

func _build_effect(key: String, document: ActGeometry, area: Rect2) -> void:
 effect = key
 if effect == "pickup": ring_field.rings.append({"position": Vector2.ZERO, "active": true})
 _build_shared(area)
 get_node("TableFloor").free()
 match effect:
  "pickup":
   duration = 1.0
   ball_visual.position = Vector3(0.38, ball_height(), 0)
  "goal":
   feedback = Goal.new()
   add_child(feedback)
   feedback.configure(document, Vector2.ZERO)
  "warning":
   duration = 2.4
   document.entry_width = 3
   feedback = WarningSign.new()
   add_child(feedback)
   feedback.configure(document, Vector2.ZERO)
   feedback.show()
   feedback.set_process(false)
  "explosion":
   duration = 0.28
   Burst.prepare()
   feedback = MeshInstance3D.new()
   add_child(feedback)
  "smash", "wave":
   duration = float(AreaSpecialFeedback.EXPOSURE_ENDS[-1]) / 60.0
   specials = CharacterSpecials.new()
   bodies.add_child(specials)
   specials.definition = CharacterSpecials.CHARACTERS.knuckles
   feedback = AreaSpecialFeedback.new()
   feedback.game = self
   add_child(feedback)

func _sample_effect(time: float) -> void:
 match effect:
  "pickup":
   _on_ring_claimed(0)
   ring_spin_phase = TAU * 0.75 * minf(time, 0.52)
   _update_ring_visuals(maxf(0.0, time - 0.52))
  "goal": feedback.set_unlocked(time > duration * 0.5)
  "warning":
   feedback.pulse_phase = 0.0
   feedback._process(time)
  "explosion":
   Mechanics.BuzzModel.update_death_flash({"item": {"alive": false, "death_remaining": duration - time}, "flash": feedback}, "opaque")
  "smash", "wave":
   var radius := float(specials.definition.type_action.smash_radius) if effect == "wave" else 0.0
   feedback.show_area("smash", Vector2.ZERO, Vector2.ONE * radius)
   feedback._process(time)
   feedback.set_process(false)

func _fail(reason: String) -> void:
 missing = true
 source = reason
 set_process(false)
 push_warning(reason)

func _measure() -> void:
 var found := false
 for visual: VisualInstance3D in find_children("*", "VisualInstance3D", true, false):
  if not visual.is_visible_in_tree() or not (visual is MeshInstance3D or visual is MultiMeshInstance3D): continue
  if visual.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
  var box: AABB = visual.global_transform * visual.get_aabb()
  if box.size.is_zero_approx(): continue
  bounds = bounds.merge(box) if found else box
  found = true
 if not found:
  _fail("Model has no visible surfaces")
  return
 # Keep the camera steady across the full travel of moving hardware.
 if not objects.is_empty() and objects[0].type == "moving_bumper":
  var travel := Vector3.RIGHT * float(objects[0].properties.patrol_right) * SCALE
  bounds = bounds.expand(bounds.end + travel).expand(bounds.position - travel)
 if not flippers.is_empty():
  var sweep := float(flippers[0].length) * SCALE
  bounds = bounds.expand(bounds.position - Vector3.BACK * sweep)
 if effect == "pickup": bounds = bounds.expand(ball_visual.position)
 if effect == "explosion":
  for mesh in Burst.frames: bounds = bounds.merge(Transform3D.IDENTITY.scaled(Vector3.ONE * SCALE) * mesh.get_aabb())
 focus = bounds.get_center()
 var cells := bounds.size / (authored_cell_size * SCALE)
 var dimensions := "%.2f × %.2f × %.2f cells (W × H × D)" % [cells.x, cells.y, cells.z]
 source = dimensions if source.is_empty() else source + "   ·   " + dimensions

func sample(seconds: float) -> void:
 if missing: return
 if motion: motion.seek(seconds)
 for animal in wildlife: animal.set_animation_time(seconds)
 var time := fposmod(seconds, duration)
 if not effect.is_empty(): _sample_effect(time)
 if not visuals: return
 if not ring_visuals.is_empty():
  ring_spin_phase = 0.0
  _spin_rings(seconds)
 for i in flippers.size():
  var paddle := flippers[i]
  var swing := smoothstep(0.45, 0.53, fposmod(time, 2.0)) - smoothstep(0.85, 1.0, fposmod(time, 2.0))
  flipper_visuals[i].rotation.y = -paddle.rotation + paddle.side * swing * deg_to_rad(Catalog.Objects.FLIPPER_SWING_DEGREES)
 for item in objects: _animate(item, time)
 visuals.elapsed = seconds
 visuals._process(0.0)
 for enemy: Dictionary in visuals.enemies:
  if enemy.has("player") and enemy.player.current_animation_length > 0.0:
   enemy.player.seek(fposmod(seconds, enemy.player.current_animation_length), true)

func _animate(item: Dictionary, time: float) -> void:
 var beat := fposmod(time, 2.0)
 match item.type:
  "moving_bumper":
   item.patrol_offset = float(item.properties.patrol_right) * sin(TAU * time / duration)
  "spinner": item.angle = time * TAU * 1.5
  "one_way_gate": item.open = beat > 1.0
  "switch_target", "wall_switch": item.active = beat > 1.0
  "spring", "slingshot", "dash_panel": item.pulse = clampf(0.8 - beat, 0.0, 0.2) if beat > 0.6 else 0.0
  "score_chute": item.lit_bars = floori(time)
  "diverter": item.state = "b" if beat > 1.0 else "a"
  "drop_target_bank":
   for i in item.targets.size():
    var start: float = (i + 1.0) * 3.0 / item.targets.size()
    item.targets[i].retraction = smoothstep(start, start + 0.12, time) - smoothstep(3.6, 3.85, time)
  "lane_barrier":
   for i in item.lanes.size(): item.lanes[i].lit = time > (i + 1.0) * 2.0 / item.lanes.size()
   item.complete = time > 3.0
  "launch_tube":
   var tube: Node = item.tube
   tube.contained = time < 2.7
   tube.charge = clampf((time - 0.2) / item.properties.charge_seconds, 0.0, 1.0) if time < 1.6 else 0.0
   tube.phase = tube.Phase.CHARGING if time < 1.6 else tube.Phase.OUTBOUND
   tube.distance = clampf((time - 1.6) / 1.1, 0.0, 1.0) * tube.path.length
   tube.exit_flash = clampf(2.98 - time, 0.0, 0.28) if time >= 2.7 else 0.0
