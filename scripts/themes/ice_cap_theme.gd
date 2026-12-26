extends "res://scripts/themes/theme_definition.gd"
## Twilight glacier presentation. No surface properties or gameplay hooks.
const Decor = preload("res://scripts/decor/ice_cap_decor.gd")
const Selected = preload("res://scripts/themes/ice_selected_materials.gd")
var _library: RefCounted
var _terrain_track: Dictionary = {}

func _init() -> void:
 theme_id = "ice_cap"
 display_name = "Ice Cap"
 edge_trim_color = Color("c6dce7")
 floor_material = Selected.surface("1A", 0, Vector2(6.4, 6.4))
 floor_border_material = Selected.surface("2B", 2, Vector2.ONE)
 side_material = Selected.surface("3A", 5, Selected.WALL_REPEAT)
 top_material = Selected.surface("5A", 0, Vector2(6.4, 6.4))
 top_border_material = Selected.surface("6A", 2, Vector2.ONE)
 cliff_material = Selected.surface("9A", 1, Vector2(1.8, 1.6))
 cliff_material.set_shader_parameter("top_height", 0.0)
 floor_border_width = 6.0
 top_border_width = 4.0
 _library = Decor.new(null)

func wrap_wall_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return Selected.wrap_wall_mesh(mesh, outline)

func _shader(source: Shader) -> ShaderMaterial:
 var result := ShaderMaterial.new()
 result.shader = source
 return result

func create_decor(_presentation: Node3D) -> RefCounted:
 return _library

func configure_environment(p: Node3D) -> void:
 var world: Environment = p._world_environment.environment
 var sky := Sky.new()
 sky.sky_material = _shader(preload("res://scripts/themes/ice_sky.gdshader"))
 sky.radiance_size = Sky.RADIANCE_SIZE_128
 sky.process_mode = Sky.PROCESS_MODE_QUALITY
 world.background_mode = Environment.BG_SKY
 world.sky = sky
 world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 world.ambient_light_color = Color("a6c3e5")
 world.ambient_light_energy = 0.42
 world.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
 world.tonemap_mode = Environment.TONE_MAPPER_LINEAR
 world.glow_enabled = false
 var light: DirectionalLight3D = p._key_light
 light.rotation_degrees = Vector3(-48, -32, 0)
 light.light_color = Color("d9ecff")
 light.light_energy = 0.64
 light.shadow_normal_bias = 2.0

func build_background(p: Node3D) -> void:
 var center: Vector3 = p.map_point(p.table_bounds.get_center())
 var width: float = p.table_bounds.size.x * p.SCALE
 var length: float = p.table_bounds.size.y * p.SCALE
 var ridge_count := ceili(maxf(length, 72.0) / 5.8) + 1
 var root := Node3D.new()
 root.name = "TwilightGlacier"
 p.scenery_root.add_child(root)
 var lake: MeshInstance3D = _library.box(root, "deep", center + Vector3(0, -6.4, 0), Vector3(220, 0.12, 220))
 lake.name = "DarkFrozenLake"
 var lake_mat := _shader(preload("res://scripts/themes/ice_lake.gdshader"))
 lake_mat.set_shader_parameter("center", Vector2(center.x, center.z))
 lake_mat.set_shader_parameter("albedo_texture", Selected.texture("12B"))
 lake_mat.set_shader_parameter("response_texture", Selected.texture("12B-response"))
 lake_mat.set_shader_parameter("use_albedo", true)
 Selected.configure_detail(lake_mat, "12B")
 # Keep the existing lake palette control live while showing the selected art
 # unchanged under the approved default atmosphere's lake color.
 var lake_reference := Color("387fa2").srgb_to_linear()
 lake_mat.set_shader_parameter("albedo_tint_reference", Vector3(lake_reference.r, lake_reference.g, lake_reference.b))
 lake.material_override = lake_mat
 # Thin, tilted floes share a single parent per group. The open channel
 # through the middle keeps the reflection visible behind the table.
 for i in 12:
  var floe := Node3D.new()
  floe.name = "DriftIce"
  var side := -1.0 if i%2 == 0 else 1.0
  floe.position = center+Vector3(side*(2.5+.65*(i%4)),-6.32,(i-5.5)*5.7)
  floe.rotation.y = i*1.76
  floe.set_meta("theme_motion",{"kind":"drift","candidate":"C","axis":Vector3(.39,0,1),"period":16.0+(i%5),"amplitude":.44,"phase":i*2.15})
  root.add_child(floe)
  var span := 1.13+.34*(i%3)
  _library.piece(floe,"facet","ice",Vector3.ZERO,Vector3(span,.23,.71))
  _library.piece(floe,"facet","snow",Vector3(-.04,.121,.023),Vector3(span*.67,.073,.45))
  _library.piece(floe,"facet","ice",Vector3(span*.77,.015,.59),Vector3(.43,.139,.29))
 # Two overlapping ranges continue beyond the nearby authored shelves. Their
 # bases stay below the lake, with lower contrast on the outer ridge. The
 # aurora remains the foreground veil; no additional lights or fog are needed.
 var ranges := Node3D.new()
 ranges.name = "LayeredGlacierRanges"
 root.add_child(ranges)
 var ridge_mat := StandardMaterial3D.new()
 ridge_mat.vertex_color_use_as_albedo = true
 ridge_mat.roughness = 1.0
 Atmosphere.color(ridge_mat, "ridge_tint", "tint")
 for layer in 2:
  for side: int in [-1, 1]:
   for i in ridge_count:
    if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
    var at := center + Vector3(side * (width * 0.5 + 4.5 + layer * 5.0), -7.0 - layer * 2.0, (i - (ridge_count - 1) * 0.5) * 5.8 + layer * 2.4)
    var ridge := (i + layer*3 + side + 1)%7
    var summit: float = [4.1,5.6,4.7,3.2,4.9,6.1,3.7][ridge]
    _mountain(ranges, at, summit+layer*1.65, 3.6 + float(i % 2) * 0.6, ridge_mat, 0.30 + layer * 0.28)
 await _batch(ranges, p)
 _snow(root, center, width, length)
 # Two low frozen gates sit in the shared backdrop's downstream lake. Their
 # open, snow-capped profiles support upper views without repeating the crown.
 var gates := Node3D.new()
 root.add_child(gates)
 for side: int in [-1, 1]:
  var gate := Node3D.new()
  gates.add_child(gate)
  _frozen_frame(gate, 2.8)
  gate.rotation.y = PI * 0.5
  gate.scale = Vector3.ONE * 0.45
  gate.position = center + Vector3(side * 1.5, -1.6, 1.0)
 await _batch(gates, p)

func build_edges(p: Node3D) -> void:
 var root := Node3D.new()
 root.name = "LocalGlacier"
 p.scenery_root.add_child(root)
 var length: float = p.table_bounds.size.y * p.SCALE
 var landscape := Node3D.new()
 landscape.name = "WinterLandscape"
 root.add_child(landscape)
 var layout := scenery_layout(p)
 var mountain_material := StandardMaterial3D.new()
 mountain_material.vertex_color_use_as_albedo = true
 mountain_material.cull_mode = BaseMaterial3D.CULL_DISABLED
 mountain_material.roughness = 1.0
 Atmosphere.color(mountain_material, "ridge_tint", "tint")
 var plans := layout.plans([{"side": -1, "at": 0.80, "height": 4.5, "radius": 2.4}, {"side": 1, "at": 0.24, "height": 4.0, "radius": 2.2}])
 for plan: Dictionary in plans:
  if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
  var group := Node3D.new()
  landscape.add_child(group)
  var side: int = plan.side
  var radius := layout.varied("ridge radius/" + str(plan.id), plan.radius, 0.18)
  _mountain(group, Vector3(side * (radius + 0.8), 0, 0), layout.varied("ridge height/" + str(plan.id), plan.height, 0.35), radius, mountain_material)
  # Shelves stay below the course. Trees/crystals use the existing vocabulary.
  var at := Vector3(side * 2.2, 1.9, 0)
  _library.piece(group, "facet", "ice", at, Vector3(1.65, 0.9, 1.45))
  _library.piece(group, "sphere", "snow", at + Vector3.UP * 0.49, Vector3(1.55, 0.13, 1.35))
  if layout.choice("shelf/" + str(plan.id), plan.id % 2, 2) == 0:
   _library.pine(group, at + Vector3.UP * 0.55, 2.2, 0.70)
  else:
   _library.crystal(group, at + Vector3(-0.35, 0.55, -0.20), 2.5, 0.45, -0.14, false)
   if layout.density >= 0.75:
    _library.crystal(group, at + Vector3(0.45, 0.55, 0.25), 1.6, 0.35, 0.18, false)
  if plan.id == 0 and layout.density >= 1.0:
   _library.arch(group, Vector3(side * 3.0, 2.0, 0), 4.2, 3.6, 1.8)
  if not layout.place_group(p, group, side, plan.at, 55.0, -4.0): group.free()
 p.scenery_group_count = layout.occupied.size() + 2
 await _batch(landscape, p)
 var aurora := Node3D.new()
 aurora.name = "AuroraCurtains"
 root.add_child(aurora)
 # Raised curtains follow the actual side contour rather than
 # sitting beyond the nearby landscape. The existing Prototype foreground layer
 # keeps the ball and playfield clear wherever the outer veil overlaps an edge.
 var ribbon_span := maxf(5.0, length * 1.12)
 for i in 2:
  if p.has_method("stream_checkpoint"): await p.stream_checkpoint()
  var side := -1 if i == 0 else 1
  var y: float = p.table_bounds.get_center().y
  var edge := scenery_side_edge(p, side, y)
  var ribbon := make_aurora(i, p, ribbon_span, edge)
  ribbon.position = p.map_point(Vector2(edge, y), 1.8) + Vector3(side * 0.30, 0, 0)
  ribbon.rotation.y = PI * 0.5
  ribbon.scale = Vector3(ribbon_span / 110.0, 0.22, 0.22)
  aurora.add_child(ribbon)

func _frozen_frame(root: Node3D, height: float) -> void:
 # A broad sloping lintel and two ice fins read as frozen architecture. Shared
 # library meshes/materials feed the existing landscape batcher.
 for side: int in [-1, 1]:
  var fin: MeshInstance3D = _library.piece(root, "facet", "ice", Vector3(0, height * 0.48, side * 0.9), Vector3(0.65, height, 0.65))
  fin.rotation.x = side * 0.12
  _library.box(root, "snow", Vector3(0, height * 0.91, side * 0.9), Vector3(0.76, 0.24, 0.76))
 var lintel: MeshInstance3D = _library.box(root, "ice", Vector3(0, height, 0), Vector3(0.75, 0.50, 2.45))
 lintel.rotation.x = -0.12
 var cap: MeshInstance3D = _library.box(root, "snow", Vector3(0, height + 0.29, 0), Vector3(0.82, 0.12, 2.5))
 cap.rotation.x = -0.12

func _mountain(root: Node3D, at: Vector3, height: float, radius: float, mat: StandardMaterial3D, haze := 0.0) -> void:
 # Asymmetric ridge facets with irregular snowlines, rather than stacked cones.
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var peak := at + Vector3(radius * 0.21, height, radius * -0.1)
 for i in 7:
  var angle_a := TAU * i / 7.0
  var angle_b := TAU * (i + 1) / 7.0
  var a := at + Vector3(cos(angle_a) * radius, 0, sin(angle_a) * radius * 0.67)
  var b := at + Vector3(cos(angle_b) * radius, 0, sin(angle_b) * radius * 0.67)
  var snow_a := a.lerp(peak, 0.48 + sin(i * 2.1 + height) * 0.15)
  var snow_b := b.lerp(peak, 0.48 + sin((i + 1) * 2.1 + height) * 0.15)
  var normal := (peak - a).cross(b - a).normalized()
  for vertex: Vector3 in [a, b, snow_a, b, snow_b, snow_a]:
   surface.set_normal(normal)
   surface.set_color((Color("344c70") if i % 2 else Color("456080")).lerp(Color("536f91"), haze))
   surface.add_vertex(vertex)
  for vertex: Vector3 in [snow_a, snow_b, peak]:
   surface.set_normal(normal)
   surface.set_color((Color("a4b9cf") if i % 2 else Color("c3d1dd")).lerp(Color("637f9e"), haze))
   surface.add_vertex(vertex)
 var mesh := MeshInstance3D.new()
 mesh.mesh = surface.commit()
 mesh.material_override = mat
 root.add_child(mesh)

func make_aurora(index: int, p: Node3D, span: float, anchor_edge: float) -> MeshInstance3D:
 # The same cheap shader rides a contour-shaped mesh. All shaping happens at
 # bake time; there are no per-frame terrain queries or extra shader layers.
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var side := -1 if index == 0 else 1
 var edges := PackedFloat32Array()
 for column in 49:
  var y: float = p.table_bounds.get_center().y + (column / 48.0 - 0.5) * span / p.SCALE
  var sample_y := clampf(y, p.table_bounds.position.y + 0.01, p.table_bounds.end.y - 0.01)
  edges.append(scenery_side_edge(p, side, sample_y))
 for column in 48:
  for row in 4:
   for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
    var uv := Vector2((column + corner.x) / 48.0, (row + corner.y) / 4.0)
    var edge := edges[column + int(corner.x)]
    surface.set_uv(uv)
    surface.set_normal(Vector3.FORWARD)
    surface.add_vertex(Vector3((0.5 - uv.x) * 110.0, (0.5 - uv.y) * 27.0, (edge - anchor_edge) * p.SCALE / 0.22))
 var ribbon := MeshInstance3D.new()
 ribbon.name = "Curtain%d" % index
 ribbon.mesh = surface.commit()
 var mat := _shader(preload("res://scripts/themes/ice_aurora.gdshader"))
 mat.set_shader_parameter("phase", index * 2.1)
 mat.set_shader_parameter("strength", 0.68 - index * 0.13)
 ribbon.material_override = mat
 ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ribbon.extra_cull_margin = 5.0
 return ribbon

func _snow(root: Node3D, center: Vector3, width: float, length: float) -> void:
 var flakes := MultiMesh.new()
 flakes.transform_format = MultiMesh.TRANSFORM_3D
 var mesh := SphereMesh.new()
 mesh.radius = 0.025
 mesh.height = 0.05
 mesh.radial_segments = 4
 mesh.rings = 2
 flakes.mesh = mesh
 flakes.instance_count = 48
 for i in flakes.instance_count:
  var side := -1.0 if i % 2 == 0 else 1.0
  var at := center + Vector3(side * (width * 0.5 + 2.0 + (i % 7)), float(i % 9) - 5.0, (float(i * 13 % 47) / 47.0 - 0.5) * (length + 14.0))
  _set_instance_transform(flakes, i, Transform3D(Basis.IDENTITY, at))
 var instance := MultiMeshInstance3D.new()
 instance.name = "SparsePeripheralSnow"
 instance.multimesh = flakes
 instance.material_override = _shader(preload("res://scripts/themes/ice_snow.gdshader"))
 instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # Source heights -5..3 wrap into [-6, 4): the full finite travel is 9 units.
 instance.extra_cull_margin = 9.0
 root.add_child(instance)

func _collect(node: Node3D, transform: Transform3D, batches: Dictionary) -> void:
 var local := transform * node.transform
 if node is MeshInstance3D:
  var key := str(node.mesh.get_instance_id()) + "/" + str(node.material_override.get_instance_id())
  if not batches.has(key): batches[key] = {"mesh": node.mesh, "material": node.material_override, "transforms": []}
  batches[key].transforms.append(local)
 for child: Node in node.get_children(): _collect(child, local, batches)

func _batch(root: Node3D, scheduler: Node = null) -> void:
 var batches := {}
 for child: Node in root.get_children():
  if scheduler != null and scheduler.has_method("stream_checkpoint"): await scheduler.stream_checkpoint()
  _collect(child, Transform3D.IDENTITY, batches)
 for child: Node in root.get_children():
  if scheduler != null and scheduler.has_method("stream_checkpoint"): await scheduler.stream_checkpoint()
  root.remove_child(child)
  child.free()
 for key: String in batches:
  if scheduler != null and scheduler.has_method("stream_checkpoint"): await scheduler.stream_checkpoint()
  var data: Dictionary = batches[key]
  var multi := MultiMesh.new()
  multi.transform_format = MultiMesh.TRANSFORM_3D
  multi.mesh = data.mesh
  multi.instance_count = data.transforms.size()
  for i in data.transforms.size():
   if scheduler != null and scheduler.has_method("stream_checkpoint"): await scheduler.stream_checkpoint()
   _set_instance_transform(multi, i, data.transforms[i])
  var instance := MultiMeshInstance3D.new()
  instance.multimesh = multi
  instance.material_override = data.material
  instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  root.add_child(instance)

func terrain_track_style() -> Dictionary:
 if _terrain_track.is_empty():
  var snow := Selected.surface("5A", 4, Vector2(2.8, 2.8))
  var ice := Selected.surface("3A", 7, Selected.WALL_REPEAT)
  _terrain_track = {"profile": &"glacier", "track": snow, "crown": snow,
   "trim": _library.materials.snow, "wall": ice}
 return _terrain_track

func ramp_materials() -> Dictionary:
 # Alex replaced the patterned crystal guards with the existing matte snow.
 var guard: StandardMaterial3D = _library.materials.snow.duplicate()
 # Scenery snow carries frost detail. Keep the narrow rail edges plain.
 guard.albedo_texture = null
 guard.uv1_triplanar = false
 guard.resource_name = "Ice Cap snow railguard"
 guard.set_meta("ice_cap_snow_railguard", true)
 return {"deck": Selected.surface("7B", 3, Vector2(1, 1.8)), "edge": guard, "border": guard, "fascia": guard, "support": _library.materials.ice, "accent": _library.materials.glow}

func build_study(_p: Node3D, parent: Node3D, origin: Vector3) -> void:
 parent.position = origin
 var base: MeshInstance3D = _library.box(parent, "ice", Vector3(0, -0.18, 0), Vector3(2.8, 0.36, 2.8))
 base.material_override = cliff_material
 var top: MeshInstance3D = _library.box(parent, "snow", Vector3(0, 0.01, 0), Vector3(2.8, 0.03, 2.8))
 top.material_override = floor_material
 _library.crystal(parent, Vector3(-0.9, 0.04, -0.8), 0.9, 0.15)
 _library.pine(parent, Vector3(0.9, 0.04, -0.8), 1.0, 0.32)
