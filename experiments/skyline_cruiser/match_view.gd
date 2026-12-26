extends TextureRect
## Only the CRT output crosses into the card UI. The inner world owns the
## camera, lighting, weather and models, with no simulation or input.
const Path = preload("res://experiments/skyline_cruiser/camera_path.gd")
const Lighting = preload("res://experiments/skyline_cruiser/board_lighting.gd")
const Zones = preload("res://scripts/themes/theme_roster.gd")
const Weather = preload("res://scripts/atmosphere/weather.gd")
const Flicky = preload("res://scripts/decor/island_flicky.gd")
const Visitor = preload("res://scripts/decor/fishing_visitor.gd")

signal board_ready
signal board_failed
# Hold one shared opening scene. Going home or replaying the lesson can
# reuse its assets without keeping every zone's textures resident.
static var _opening: PackedScene
var zone := ""
var variant := ""
var caption := ""
var elapsed := 0.0
var has_froggy := false
var camera: Camera3D
var ledge: Node3D
var rings: Array[Node3D] = []
var output: SubViewport
var world: SubViewport

func start(previous: String, froggy: bool, reduced: bool, tutorial: bool) -> void:
 var rng := RandomNumberGenerator.new()
 var choices := Zones.IDS.duplicate()
 choices.erase(previous)
 var intro := tutorial and previous.is_empty()
 var selected: String = "green_hill" if intro else choices[rng.randi_range(0, choices.size() - 1)]
 show_zone(selected, froggy, reduced, -1 if intro else rng.randi())

func show_zone(id: String, froggy: bool, reduced: bool, look: int) -> void:
 zone = id
 has_froggy = froggy
 set_process(false)
 self_modulate = Color(.88, .9, .98, 0)
 _load_board(get_tree(), "res://skyline/" + zone + ".scn", _mount.bind(reduced, look))

# A match may disappear before the load completes. Join only after the
# loader has finished, since it can need the render thread to make progress.
static func _load_board(tree: SceneTree, path: String, mount: Callable) -> void:
 await tree.process_frame
 if not mount.is_valid(): return
 var home := path == "res://skyline/green_hill.scn"
 if home and _opening:
  mount.call(_opening)
  return
 var loader := Thread.new()
 if loader.start(ResourceLoader.load.bind(path, "PackedScene")) != OK:
  mount.call(null)
  return
 while loader.is_alive(): await tree.process_frame
 var scene := loader.wait_to_finish() as PackedScene
 if home: _opening = scene
 if mount.is_valid(): mount.call(scene)

func _mount(scene: PackedScene, reduced: bool, look: int) -> void:
 if not is_inside_tree(): return
 var board := scene.instantiate() as Node3D if scene else null
 if not board:
  board_failed.emit()
  return
 var looks: Array = board.get_meta("looks")
 var selected: Dictionary = looks[maxi(look, 0) % looks.size()]
 if look < 0:
  for option in looks:
   if option.id == Lighting.SUNSETS.get(zone, "default"): selected = option
 variant = selected.id
 caption = Zones.NAMES[Zones.IDS.find(zone)]
 if variant != "default": caption += "  ·  " + selected.name.trim_suffix(" · Authored")
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 output = SubViewport.new()
 output.disable_3d = true
 output.gui_disable_input = true
 output.size = Vector2i(1440, 810)
 add_child(output)
 texture = output.get_texture()
 var container := SubViewportContainer.new()
 container.mouse_filter = Control.MOUSE_FILTER_IGNORE
 output.add_child(container)
 container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 container.stretch = true
 world = SubViewport.new()
 world.gui_disable_input = true
 world.own_world_3d = true
 preload("res://scripts/rendering_options.gd").register_view(world)
 container.add_child(world)
 world.add_child(board)
 for node in board.find_children("*", "", true, false):
  if node.has_meta("sky_ring"): rings.append(node)
  if node.has_meta("instances"): _restore_instances(node)
  if node.has_meta("perch"): _restore_animal(node)
 camera = board.find_child("BoardCamera")
 ledge = board.find_child("FishingLedge")
 if has_froggy:
  for prop in ledge.get_children(): prop.free()
  var visitor := Visitor.new()
  visitor.name = "BigTheCat"
  ledge.add_child(visitor)
  visitor.setup(false)
  visitor.scale = Vector3.ONE * 0.4
  visitor.rotation.y = ledge.get_meta("yaw")
 var environment := board.find_child("BoardEnvironment") as WorldEnvironment
 var sun := board.find_child("BoardSun") as DirectionalLight3D
 var atmosphere := preload("res://scripts/atmosphere/runtime.gd").new()
 atmosphere.configure(zone, Lighting.for_board(zone, selected), environment.environment, sun)
 environment.environment = atmosphere.environment
 atmosphere.attach(board, true)
 # Keep card sound cues clear and avoid full-screen lightning flashes.
 atmosphere.values["weather/thunder"] = 0.0
 preload("res://scripts/atmosphere/directional_fog.gd").apply(camera, atmosphere.values)
 Weather.apply_surface(camera, atmosphere.values, true)
 Weather.apply_air(world, atmosphere.values, false, true)
 var retro := preload("res://scripts/retro/retro_filter.gd").new()
 output.add_child(retro)
 retro.settings.crt_480p = true
 retro.attach(container, world)
 if not retro.uses_480p(): retro.toggle_effect(retro.Preset.CRT)
 seek(0.0)
 if reduced:
  world.render_target_update_mode = SubViewport.UPDATE_ONCE
  output.render_target_update_mode = SubViewport.UPDATE_ONCE
  process_mode = Node.PROCESS_MODE_DISABLED
  self_modulate.a = 1.0
  RenderingServer.frame_post_draw.connect(_hold_frame, CONNECT_ONE_SHOT)
 else:
  set_process(true)
  create_tween().tween_property(self, "self_modulate:a", 1.0, .55)
 board_ready.emit()

func _hold_frame() -> void:
 world.render_target_update_mode = SubViewport.UPDATE_DISABLED
 output.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _restore_instances(node: MultiMeshInstance3D) -> void:
 var data: Dictionary = node.get_meta("instances")
 var mesh := MultiMesh.new()
 mesh.transform_format = MultiMesh.TRANSFORM_3D
 mesh.mesh = data.instance_mesh
 mesh.instance_count = data.instance_buffer.size() / 12
 mesh.custom_aabb = data.instance_bounds
 mesh.buffer = data.instance_buffer
 node.multimesh = mesh
 node.remove_meta("instances")

func _restore_animal(node: Node3D) -> void:
 var perch: Array = node.get_meta("perch")
 node.set_script(Flicky)
 var animal := node as Flicky
 animal.species = perch[0]
 animal.phase = perch[1]
 animal.plumage = perch[2]
 animal.pose = animal.get_node("Animal")
 animal.bind_model()

func seek(seconds: float) -> void:
 elapsed = fposmod(seconds, Path.PERIOD)
 Path.apply(camera, elapsed, ledge.position, has_froggy)
 # An off-center frustum frames Big between the scores without moving
 # the camera through the foliage. Preserve the original viewing angle.
 if has_froggy:
  var focus := smoothstep(Path.ARRIVE - 8.0, Path.ARRIVE, elapsed) * (1.0 - smoothstep(Path.DEPART, Path.DEPART + 8.0, elapsed))
  var height := 2.0 * camera.near * tan(deg_to_rad(Path.FOV * .5))
  camera.set_frustum(height, Vector2(.68, -.315) * height * focus, camera.near, camera.far)
 var angle := Vector3(PI * 0.5, PI * 0.5 + elapsed * TAU * 0.75, 0)
 for ring in rings: ring.rotation = angle

func _process(delta: float) -> void:
 seek(elapsed + delta)
