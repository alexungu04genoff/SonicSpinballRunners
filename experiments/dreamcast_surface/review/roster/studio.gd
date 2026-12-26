extends SceneTree
## Local contact sheet. No playable Act or user settings are loaded.
const ROOT := "res://experiments/dreamcast_surface/review/roster/"
const INPUT := ROOT + "scratch/"
const OUT := ROOT + "images/"
const Paint = preload("res://experiments/dreamcast_surface/review/roster/paint.gdshader")
const Bench = preload("res://experiments/dreamcast_surface/review/roster/bench.gdshader")
const PALETTES := {
 "studio": ["172642","3b4e6d","fffaf3"],
 "green_hill": ["113a30","448e51","fff4d9"],
 "casino_night": ["311d52","694284","ffe1f9"],
 "ice_cap": ["184368","579ac2","e7f7ff"]
}
var view := SubViewport.new()
var camera := Camera3D.new()
var actor := MeshInstance3D.new()
var cues := MeshInstance3D.new()
var light := DirectionalLight3D.new()
var paint := ShaderMaterial.new()
var bench := ShaderMaterial.new()
var frames := []
var readback := []

func _initialize() -> void:
 call_deferred("_run")

func _run() -> void:
 var display := root.current_screen
 var primary := DisplayServer.get_primary_screen()
 print("DISPLAY | initial=", display, " primary=", primary, " origin=", DisplayServer.screen_get_position(display), " window=", root.position)
 if DisplayServer.get_name() == "headless" or display == primary:
  push_error("Use render.ps1 on the secondary display.")
  quit(1)
  return
 var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INPUT + "poses.json"))
 frames = data.poses
 var start := 0
 var count := 48
 for arg: String in OS.get_cmdline_user_args():
  if arg.begins_with("--from="): start = arg.trim_prefix("--from=").to_int()
  if arg.begins_with("--count="): count = arg.trim_prefix("--count=").to_int()
 if count < 1 or count > 64 or start < 0 or start >= frames.size():
  push_error("Batch range out of bounds.")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 _build(int(data.side))
 for i in range(start, mini(frames.size(),start+count)):
  if not await _capture(frames[i]):
   quit(1)
   return
  if readback.size() % 8 == 0:
   print("RENDER | ", i+1, " / ", frames.size())
   await create_timer(.08).timeout
 var log := FileAccess.open(INPUT + "batch-" + str(start) + ".json", FileAccess.WRITE)
 log.store_line(JSON.stringify(readback))
 log.close()
 print("ROSTER_COMPLETE | ", readback.size(), " captures")
 quit()

func _build(side: int) -> void:
 RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_ULTRA)
 view.size = Vector2i(1200,900)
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
 var room := Environment.new()
 environment.environment = room
 room.background_mode = Environment.BG_COLOR
 room.background_color = Color("101e36")
 room.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 room.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 room.tonemap_mode = Environment.TONE_MAPPER_LINEAR
 room.ambient_light_color = Color("cfdbff")
 room.ambient_light_energy = .32
 view.add_child(environment)
 light.shadow_enabled = true
 light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
 light.shadow_bias = .04
 light.shadow_normal_bias = 1.15
 light.rotation_degrees = Vector3(-56,-116,0)
 light.light_energy = .98
 light.light_angular_distance = 1.4
 light.directional_shadow_max_distance = 5.2
 view.add_child(light)
 camera.near = .06
 camera.far = 7
 camera.keep_aspect = Camera3D.KEEP_HEIGHT
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = 1.0
 view.add_child(camera)
 camera.current = true
 var ground := MeshInstance3D.new()
 var plane := PlaneMesh.new()
 plane.size = Vector2(18,18)
 ground.mesh = plane
 ground.position.y = -.006
 ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 bench.shader = Bench
 ground.material_override = bench
 view.add_child(ground)
 paint.shader = Paint
 var raw := FileAccess.get_file_as_bytes(INPUT + "routes.rgba")
 var layer_size := side * side * 4
 var layers: Array[Image] = []
 for i in range(0,raw.size(),layer_size):
  var slice := Image.create_from_data(side,side,false,Image.FORMAT_RGBA8,raw.slice(i,i+layer_size))
  slice.generate_mipmaps()
  layers.append(slice)
 var routes := Texture2DArray.new()
 routes.create_from_images(layers)
 paint.set_shader_parameter("routes",routes)
 for item in [actor,cues]:
  item.material_override = paint
  view.add_child(item)
 actor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
 cues.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _mesh(target: MeshInstance3D, data: PackedFloat32Array, start: int, end: int, ball: int, span: float) -> void:
 target.visible = end > start
 if not target.visible: return
 var positions := PackedVector3Array()
 var normals := PackedVector3Array()
 var rg := PackedVector2Array()
 var ba := PackedVector2Array()
 for i in range(start*21,end*21,7):
  var point := Vector3(data[i],data[i+2],-data[i+1]) / span
  # Match the orthographic workshop's unobscured Ball pass along the view axis.
  if i >= ball*21: point += camera.basis.z * 1.6
  positions.append(point)
  rg.append(Vector2(data[i+3],data[i+4]))
  ba.append(Vector2(data[i+5],data[i+6]))
  if positions.size()%3 == 0:
   var n := (positions[-2] - positions[-3]).cross(positions[-1] - positions[-3]).normalized()
   if n.is_zero_approx(): n = Vector3.UP
   normals.append(n)
   normals.append(n)
   normals.append(n)
 var arrays := []
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX] = positions
 arrays[Mesh.ARRAY_NORMAL] = normals
 arrays[Mesh.ARRAY_TEX_UV] = rg
 arrays[Mesh.ARRAY_TEX_UV2] = ba
 var shape := ArrayMesh.new()
 shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
 target.mesh = shape

func _capture(p: Dictionary) -> bool:
 var file := str(p.file)
 var values := FileAccess.get_file_as_bytes(INPUT + file.get_basename() + ".bin").to_float32_array()
 var total := int(p.tris+p.fx+p.ball)
 if values.is_empty() or values.size() != total*21:
  push_error("Malformed pose " + file)
  return false
 var sight := Vector3.BACK.rotated(Vector3.RIGHT,-PI*.5-p.tilt).rotated(Vector3.UP,-p.yaw)
 camera.basis = Basis.looking_at(-sight)
 var b: Array = p.bounds
 var span := maxf((b[2]-b[0])/(.79*4/3), (b[3]-b[1])/.76)
 var center := Vector3(b[0]+b[2],b[1]+b[3],0)/(2.0*span)
 var focus := camera.basis * (center + Vector3(.012,-.021,0))
 camera.position = focus + sight*3.4
 var palette: Array = PALETTES[p.zone]
 bench.set_shader_parameter("center",Vector2(focus.x,focus.z))
 bench.set_shader_parameter("deep",Color(palette[0]))
 bench.set_shader_parameter("fair",Color(palette[1]))
 bench.set_shader_parameter("mark",0.0 if p.zone == "studio" else 1.0)
 light.light_color = Color(palette[2])
 _mesh(actor,values,0,p.tris,total,span)
 _mesh(cues,values,p.tris,total,p.tris+p.fx,span)
 for frame in (6 if readback.is_empty() else 2): await process_frame
 await RenderingServer.frame_post_draw
 var capture := view.get_texture().get_image()
 capture.resize(800,600,Image.INTERPOLATE_LANCZOS)
 var visible := Viewport.RENDER_INFO_TYPE_VISIBLE
 var actual := view.get_render_info(visible, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
 var calls := view.get_render_info(visible, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
 if actual != total+2:
  push_error("Unexpected primitive count for " + file + " got " + str(actual) + " vs " + str(total+2))
  return false
 if capture.save_webp(OUT+file,true,.94) != OK:
  push_error("Failed to write " + file)
  return false
 readback.append({"file":file, "calls":calls, "primitives":actual, "span":span})
 return true
