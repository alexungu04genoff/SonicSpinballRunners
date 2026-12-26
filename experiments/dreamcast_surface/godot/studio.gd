extends SceneTree
## Render the same triangle stream, camera and light for each material.
## This scene owns a private 3D world and never constructs a playable Act.
const ROOT := "res://experiments/dreamcast_surface/"
const OUTPUT := ROOT + "renders/"
const ASSETS := ROOT + "assets/"
const Paint = preload("res://experiments/dreamcast_surface/godot/paint.gdshader")
const Bench = preload("res://experiments/dreamcast_surface/godot/bench.gdshader")
const GreenHill = preload("res://scripts/themes/green_hill_theme.gd")
const Dimensions = preload("res://scripts/act_dimensions.gd")
const SIZE := Vector2i(960,720)
const SCALE := TablePresentation.SCALE
const BALL_SCALE := 50.0 * Dimensions.BALL_RADIUS_CELLS / PlaygroundBall.RADIUS
const ZOOM := 1.3 * TablePresentation.AUTHORED_FOLLOW_ZOOM
const ACTORS := {
 "sunburst": Vector2(53,16), "jump": Vector2(34,20),
 "relay": Vector2(51,8), "ticker": Vector2(59,15)
}
const STYLES := ["stock","lagoon","rally","royal"]
var view := SubViewport.new()
var camera := Camera3D.new()
var actor := MeshInstance3D.new()
var ground := MeshInstance3D.new()
var light := DirectionalLight3D.new()
var room := Environment.new()
var paint := ShaderMaterial.new()
var bench := ShaderMaterial.new()
var turf: Material
var frames := []
var vertices := PackedVector3Array()

func _initialize() -> void:
 call_deferred("_run")

func _run() -> void:
 var display := root.current_screen
 var primary := DisplayServer.get_primary_screen()
 var origin := DisplayServer.screen_get_position(display)
 print("DISPLAY | initial=", display, " primary=", primary, " origin=", origin, " window=", root.position)
 if DisplayServer.get_name() == "headless" or display == primary:
  push_error("Use render.ps1 on the secondary display.")
  quit(1)
  return
 var ids := ACTORS.keys()
 var looks := STYLES.duplicate()
 for arg: String in OS.get_cmdline_user_args():
  if arg.begins_with("--id="): ids = [arg.trim_prefix("--id=")]
  if arg.begins_with("--style="): looks = [arg.trim_prefix("--style=")]
 if not ids.all(func(id): return id in ACTORS) or not looks.all(func(style): return style in STYLES):
  push_error("Unknown material or hardware name.")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
 _build()
 for id: String in ids:
  if not _mesh(id):
   quit(1)
   return
  for play: bool in [false, true]:
   _frame(id, play)
   for style: String in looks:
    if not await _capture(id, style, play):
     quit(1)
     return
   await create_timer(.08).timeout
 if ids.size() == ACTORS.size() and looks.size() == STYLES.size():
  var output := FileAccess.open(OUTPUT + "measurements.json", FileAccess.WRITE)
  if not output:
   push_error("Cannot write measurements.json")
   quit(1)
   return
  output.store_line(JSON.stringify({
   "renderer": RenderingServer.get_current_rendering_method() + " / " + RenderingServer.get_current_rendering_driver_name(),
   "engine": Engine.get_version_info().string, "width": SIZE.x, "height": SIZE.y,
   "studio": "Orthographic studio. All four finishes share a fixed camera per assembly.",
   "play": "Staged on the Green Hill floor with the 50 degree, 52 degree vertical FOV Prototype follow camera at 1.3x.",
   "counts": "SubViewport counts include the receiver. Shadow counts are separate. Texture bytes describe RGBA8 level zero and the full mip chain respectively.",
   "bounds": "Pixel extents include all projected vertices before depth testing at output resolution.",
   "frames": frames
  }, "  "))
  output.close()
 print("SURFACE_COMPLETE | ", frames.size(), " captures")
 quit()

func _build() -> void:
 RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
 view.size = SIZE * 2
 view.own_world_3d = true
 view.msaa_3d = Viewport.MSAA_4X
 view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var preview := TextureRect.new()
 preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 preview.texture = view.get_texture()
 root.add_child(preview)
 var environment := WorldEnvironment.new()
 environment.environment = room
 room.background_mode = Environment.BG_COLOR
 room.background_color = Color("101e36")
 room.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 room.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 room.tonemap_mode = Environment.TONE_MAPPER_LINEAR
 view.add_child(environment)
 light.shadow_enabled = true
 light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
 light.shadow_bias = .04
 light.shadow_normal_bias = 1.25
 view.add_child(light)
 camera.near = .06
 camera.far = 9
 camera.keep_aspect = Camera3D.KEEP_HEIGHT
 view.add_child(camera)
 camera.current = true
 var plane := PlaneMesh.new()
 plane.size = Vector2(22,22)
 ground.mesh = plane
 ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 view.add_child(ground)
 paint.shader = Paint
 bench.shader = Bench
 turf = GreenHill.new().floor_material
 actor.material_override = paint
 actor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
 view.add_child(actor)

func _mesh(id: String) -> bool:
 var values := FileAccess.get_file_as_bytes(ASSETS + id + ".bin").to_float32_array()
 if values.is_empty() or values.size() % 27:
  push_error("Expected nine floats per vertex and complete triangles for " + id)
  return false
 vertices.clear()
 var uv := PackedVector2Array()
 var sheen := PackedVector2Array()
 var normals := PackedVector3Array()
 for i in range(0,values.size(),9):
  var point := Vector3(values[i],values[i+2],-values[i+1]) * SCALE
  var normal := Vector3(values[i+5],values[i+7],-values[i+6])
  var texel := Vector2(values[i+3],values[i+4])
  if not point.is_finite() or not normal.is_finite() or not texel.is_finite() or not is_finite(values[i+8]):
   push_error("Invalid geometry for " + id)
   return false
  vertices.append(point)
  normals.append(normal.normalized() if not normal.is_zero_approx() else Vector3.UP)
  uv.append(texel)
  sheen.append(Vector2(values[i+8],0))
 var arrays := []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = vertices
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_TEX_UV] = uv
 arrays[Mesh.ARRAY_TEX_UV2] = sheen
 var shape := ArrayMesh.new()
 shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
 actor.mesh = shape
 # The lower reel glyphs rotate through the table in the original mechanism.
 ground.position.y = -.001
 print("MESH | ",id," | ",vertices.size()/3," triangles | ",shape.get_aabb())
 return true

func _frame(id: String, play: bool) -> void:
 var angles: Vector2 = Vector2(50,0) if play else ACTORS[id]
 var sight := Vector3.BACK.rotated(Vector3.RIGHT,-deg_to_rad(angles.x)).rotated(Vector3.UP,deg_to_rad(angles.y))
 camera.basis = Basis.looking_at(-sight)
 ground.material_override = turf if play else bench
 if play:
  # TablePresentation._configure_camera fits the authored follow window and its raised envelope.
  camera.projection = Camera3D.PROJECTION_PERSPECTIVE
  camera.fov = 52
  var tangent := tan(deg_to_rad(camera.fov) * .5) * .94
  var distance := 1.0
  var window := Vector2(TablePresentation.FOLLOW_REFERENCE_WIDTH,TablePresentation.FOLLOW_HEIGHT)
  window += Vector2(15 + TablePresentation.HORIZONTAL_TRAVEL * 2,50)
  var half_size := window * (.5 * SCALE * BALL_SCALE / ZOOM)
  var aspect := float(SIZE.x) / SIZE.y
  for z: float in [-half_size.y,half_size.y]:
   for h: float in [-.32,.60]:
    var p := Vector3(half_size.x,h,z)
    distance = maxf(distance,p.dot(sight)+maxf(p.x/aspect,absf(p.dot(camera.basis.y)))/tangent)
  camera.position = sight * distance
  light.rotation_degrees = Vector3(-55,-38,0)
  light.light_color = Color("fff2cf")
  light.light_energy = .78
  light.light_angular_distance = 1.6
  light.directional_shadow_max_distance = 6.0
  room.ambient_light_color = Color("d3eeff")
  room.ambient_light_energy = .30
 else:
  var bounds := AABB(camera.basis.inverse()*vertices[0],Vector3.ZERO)
  for vertex in vertices: bounds = bounds.expand(camera.basis.inverse()*vertex)
  camera.projection = Camera3D.PROJECTION_ORTHOGONAL
  camera.size = maxf(bounds.size.x/(float(SIZE.x)/SIZE.y*.775), bounds.size.y/.76)
  var focus := camera.basis * (bounds.get_center()+Vector3(.013,-.024,0)*camera.size)
  camera.position = focus + sight * 1.6
  bench.set_shader_parameter("center",Vector2(focus.x,focus.z))
  bench.set_shader_parameter("span",camera.size)
  light.rotation_degrees = Vector3(-56,-116,0)
  light.light_color = Color("fffaf3")
  light.light_energy = .98
  light.light_angular_distance = 1.8
  light.directional_shadow_max_distance = 2.8
  room.ambient_light_color = Color("cfdbff")
  room.ambient_light_energy = .32

func _capture(id: String, style: String, play: bool) -> bool:
 var stem := id + "-" + style
 var image := Image.load_from_file(ProjectSettings.globalize_path(ASSETS + stem + ".png"))
 if image == null or image.get_size() != Vector2i(256,256):
  push_error("Expected a 256 square paint atlas for " + stem)
  return false
 image.convert(Image.FORMAT_RGBA8)
 var bytes := image.get_data_size()
 image.generate_mipmaps()
 paint.set_shader_parameter("finish", ImageTexture.create_from_image(image))
 for i in (7 if frames.is_empty() else 3): await process_frame
 await RenderingServer.frame_post_draw
 var capture := view.get_texture().get_image()
 capture.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
 var name := stem + ("-play.webp" if play else ".webp")
 if capture.save_webp(OUTPUT + name, true, .96) != OK:
  push_error("Cannot write " + name)
  return false
 var visible := Viewport.RENDER_INFO_TYPE_VISIBLE
 var shadow := Viewport.RENDER_INFO_TYPE_SHADOW
 var projected := Rect2(camera.unproject_position(vertices[0]), Vector2.ZERO)
 for point in vertices:
  projected = projected.expand(camera.unproject_position(point))
 var extent := (projected.size * Vector2(SIZE) / Vector2(view.size)).round()
 frames.append({
  "id": id, "style": style, "view": "play" if play else "studio", "file": name,
  "triangles": vertices.size()/3, "texture_bytes": bytes,
  "texture_mip_chain_bytes": image.get_data_size(),
  "projected_width_px": int(extent.x), "projected_height_px": int(extent.y),
  "draw_calls": view.get_render_info(visible, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
  "primitives": view.get_render_info(visible, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
  "shadow_draw_calls": view.get_render_info(shadow, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
  "shadow_primitives": view.get_render_info(shadow, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
 })
 return true
