extends SubViewportContainer
## Independent scenery layers crossfade behind the single gameplay viewport.
## Each keeps its original sky and lights; sky radiance is not rebuilt by a fade.
var atmosphere := preload("res://scripts/atmosphere/runtime.gd").new()
var view: SubViewport
var camera: Camera3D
var scenery: Node3D
var environment: WorldEnvironment
var light: DirectionalLight3D
var motion: RefCounted
var _motion_frame := -1

func configure(game: Node, entry: Dictionary, library: Node) -> void:
 if entry.theme in preload("res://scripts/theme_motion/registry.gd").SCENERY_IDS:
  motion = preload("res://scripts/theme_motion/controller.gd").new()
  motion.configure(entry.theme, int(entry.get("zone", 0)))
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 stretch = true
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 modulate.a = 0.0
 view = SubViewport.new()
 view.size = game.view.size
 view.own_world_3d = true
 preload("res://scripts/rendering_options.gd").register_view(view)
 view.render_target_update_mode = SubViewport.UPDATE_DISABLED
 add_child(view)
 environment = WorldEnvironment.new()
 environment.environment = library.environments[entry.theme]
 view.add_child(environment)
 light = DirectionalLight3D.new()
 var style: Dictionary = library.lights[entry.theme]
 light.rotation = style.rotation
 light.light_color = style.color
 light.light_energy = style.energy
 if game.atmosphere_light_defaults.is_empty():
  for property: String in atmosphere.LIGHT_FIELDS: game.atmosphere_light_defaults[property] = game.presentation._key_light.get(property)
 for property: String in atmosphere.LIGHT_FIELDS:
  if property not in ["light_color", "light_energy"]: light.set(property, game.atmosphere_light_defaults[property])
 light.shadow_normal_bias = style.bias
 atmosphere.configure(entry.theme, entry.get("atmosphere", {}), environment.environment, light)
 environment.environment = atmosphere.environment
 light.shadow_enabled = false # Far/local scenery retains the existing shadowless light.
 view.add_child(light)
 camera = Camera3D.new()
 view.add_child(camera)
 camera.current = true
 preload("res://scripts/atmosphere/directional_fog.gd").apply(camera, atmosphere.values)
 preload("res://scripts/atmosphere/weather.gd").apply_surface(camera, atmosphere.values, false, false)
 scenery = Node3D.new()
 scenery.process_mode = Node.PROCESS_MODE_DISABLED
 scenery.position = TablePresentation.map_point(Vector2(entry.offset) - Vector2(0, 1200))
 if entry.theme == "rooftop_run":
  # The shared city is baked around a 600-pixel court. Joined Acts can
  # drift sideways. Fit the banks once, before any local terraces attach.
  scenery.transform = rooftop_transform(scenery.transform, entry, game.pending, library.documents)
 view.add_child(scenery)

static func rooftop_transform(base: Transform3D, first: Dictionary, pending: Array, documents: Array) -> Transform3D:
 var span: Rect2 = documents[first.id].terrain_bounds()
 span.position += Vector2(first.offset)
 for next: Dictionary in pending:
  if next.zone != first.zone: continue
  var bounds: Rect2 = documents[next.id].terrain_bounds()
  bounds.position += Vector2(next.offset)
  span = span.merge(bounds)
 # Each paved bank extends 3.10 units beyond the reference court. Preserve
 # this clearance for the rotated house aprons, including on wider boards.
 var scale_x := maxf(1.0, (span.size.x * TablePresentation.SCALE + 6.2) / 12.2)
 base.basis.x *= scale_x
 base.origin.x = span.get_center().x * TablePresentation.SCALE - 3.0 * scale_x
 return base

func follow(source: Camera3D, viewport_size: Vector2i, weight: float, warming := false) -> void:
 if view.size != viewport_size: view.size = viewport_size
 camera.transform = source.global_transform
 camera.projection = source.projection
 camera.fov = source.fov
 camera.size = source.size
 camera.near = source.near
 # Close court framing must not clip the cloud sea and distant scenery.
 camera.far = maxf(source.far, 180.0)
 camera.keep_aspect = source.keep_aspect
 modulate.a = weight
 var running := weight > 0.0 or warming
 scenery.process_mode = Node.PROCESS_MODE_ALWAYS if running else Node.PROCESS_MODE_DISABLED
 view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if running else SubViewport.UPDATE_DISABLED
 if motion != null:
  var delta := 0.0 if get_tree().paused or _motion_frame == Engine.get_process_frames() else get_process_delta_time()
  _motion_frame = Engine.get_process_frames()
  motion.update(delta, running)

func _exit_tree() -> void:
 if motion != null: motion.release()
