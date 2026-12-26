extends SceneTree
## Read-only snapshot of the game's visual builders. Only meshes.js is written.
const OUTPUT := "res://experiments/dreamcast_mechanics/originals/meshes.js"
const Table = preload("res://scripts/endless/template_presenter.gd")
const Themes = preload("res://scripts/themes/theme_registry.gd")
const Objects = preload("res://scripts/act_editor/gameplay_objects.gd")
const Pinball = preload("res://scripts/pinball_models.gd")
const Mechanics = preload("res://scripts/authored_act/mechanics_presentation.gd")
const Detail = preload("res://scripts/endless/visual_detail.gd")
const Goal = preload("res://scripts/prototype/goal_ring.gd")
const Burst = preload("res://scripts/enemies/badnik_burst.gd")
const Density = preload("res://scripts/presentation_density.gd")
const CELL := 50.0
const SCALE := TablePresentation.SCALE
const IDS := [
 "score_chute", "spring", "round_bumper", "triangle_bumper", "spinner",
 "left_flipper", "right_flipper", "aux_flipper", "moving_bumper", "slingshot",
 "launch_tube", "drop_target_bank", "switch_target", "wall_switch", "lane_barrier",
 "diverter", "one_way_gate", "dash_panel", "magnetic_field", "magnetic_repel",
 "teleporter", "elevated_rail", "covered_tube", "terrain_ramp", "sonic_loop",
 "ring", "ring_link", "goal", "spawn", "enemy_hit"
]
const ALIASES := {"bonus_rack": "ring_link", "lane_indicator": "lane_barrier"}
const TYPES := {"covered_tube": "launch_tube", "magnetic_repel": "magnetic_field", "terrain_ramp": "elevated_rail"}
const SIDE := 128
const ROUTE_SHADERS := {
 "texture_surface": "surface_texture", "green_hill_guard": "surface_texture",
 "terrain_border": "border_texture", "casino_selected": "albedo_texture",
 "casino_playing_cards": "albedo_texture", "ice_selected": "albedo_texture"
}
var layers := {}
var atlas := PackedByteArray()
var surfaces := {}
var bounds := {}
var models := {}
var texture_colors := {}
var table: Table
var hardware: Dictionary

func _initialize() -> void:
 call_deferred("_export")

func _export() -> void:
 for zone: String in ["green_hill", "casino_night", "ice_cap"]:
  table = Table.new()
  table.set_theme_definition(Themes.create(zone))
  table.authored_mode = true
  table.authored_cell_size = CELL
  table.set_process(false)
  root.add_child(table)
  hardware = Pinball.materials(zone)
  models[zone] = {}
  for id: String in IDS:
   var stage := Mechanics.new()
   stage.set_process(false)
   stage.table = table
   table.add_child(stage)
   await _build(id, stage)
   var parts := _capture(stage, id, zone)
   if parts.is_empty():
    push_error("No surfaces for " + id)
    quit(1)
    return
   models[zone][id] = parts
   stage.free()
  table.free()
  await process_frame
 _write()

func _build(id: String, stage: Mechanics) -> void:
 match id:
  "left_flipper", "right_flipper", "aux_flipper":
   var span := Objects.Dimensions.FLIPPER_LENGTH_CELLS * CELL * (1.0 if id == "aux_flipper" else 1.5)
   var radius := Objects.Dimensions.FLIPPER_RADIUS_CELLS * CELL
   var arm := Node3D.new()
   stage.add_child(arm)
   arm.position.x = -span * .5 * SCALE
   if id == "right_flipper":
    arm.position.x *= -1
    arm.rotation.y = PI
   Pinball.flipper(table, arm, span * SCALE, radius * SCALE, radius / PlaygroundFlipper.RADIUS, hardware)
  "round_bumper":
   Pinball.round_bumper(table, stage, 20 * SCALE, 20.0 / 38.0, hardware)
  "triangle_bumper":
   var points := Objects.local_points({"type": id, "properties": {"scale": 1.6}}, CELL)
   stage.position = Vector3(-2, 0, 8) * (SCALE * 2.0 / 3.0)
   Pinball.triangle_bumper(table, stage, points, CELL * SCALE * .18 * 1.6, hardware)
  "ring", "ring_link":
   var torus := TorusMesh.new()
   torus.outer_radius = CELL * Objects.Dimensions.RING_RADIUS_CELLS * SCALE
   torus.inner_radius = torus.outer_radius * .55
   torus.rings = Density.RING_SIDES
   torus.ring_segments = Density.RING_TUBE_SIDES
   var gold := table.material(Color("ffd568"), .08)
   for i in (3 if id == "ring_link" else 1):
    var x := (i - 1) * 18 if id == "ring_link" else 0
    var ring := table.mesh_node(torus, gold, Vector3(x * SCALE, torus.outer_radius + CELL * SCALE * .03, 0), stage)
    ring.set_meta("part", str(i))
    ring.rotation.x = PI * .5
  "goal":
   var act := ActGeometry.new()
   act.cell_size = CELL
   act.goal_diameter_cells = 2.0
   act.goal_position = Vector2.ZERO
   var goal := Goal.new()
   stage.add_child(goal)
   goal.configure(act, Vector2.ZERO)
  "spawn":
   var radius := CELL * Objects.Dimensions.BALL_RADIUS_CELLS * 1.52 * SCALE
   var seat := Pinball.index_marks(1, 0, table.material(Color("7ac9c4")), true)
   stage.add_child(seat)
   seat.scale = Vector3.ONE * radius
   seat.position.y = .006 + radius * .05
  "enemy_hit":
   Burst.prepare()
   for i in Burst.COUNT:
    var cel := table.mesh_node(Burst.frames[i], null, Vector3.UP * .105, stage)
    cel.set_meta("part", str(i))
    cel.rotation.x = -PI * .5
    cel.scale = Vector3.ONE * SCALE * .39
  _:
   await _mechanic(id, stage)

func _mechanic(id: String, stage: Mechanics) -> void:
 var kind: String = TYPES.get(id, id)
 var props := Objects.defaults(kind)
 var item := {"type": kind, "position": Vector2.ZERO, "rotation_degrees": 0.0, "properties": props, "object_id": id}
 match id:
  "teleporter":
   item.position.x = -75.0
   preload("res://scripts/authored_act/teleporter.gd").build(table, stage, item)
   return
  "elevated_rail", "terrain_ramp":
   item.path = Objects.RailPath.build(props.points, id == "terrain_ramp")
   stage.position = Vector3(-50, 0, 85) * SCALE
   await stage._rail(item)
   return
  "sonic_loop":
   item.rotation_degrees = 90.0
   # Straddle the helix, halfway between the entrance and exit.
   item.position = -Objects.LoopPath.outline(props)[-1].rotated(PI / 2.0) * .5
   preload("res://scripts/authored_act/loop_visual.gd").build(table, stage, item)
   return
  "spinner":
   stage._spinner(item)
   stage.spinners[0].paddle.set_meta("part", "vane")
   return
  "magnetic_field", "magnetic_repel":
   if id == "magnetic_repel": props.mode = "repel"
   stage._field(item)
   var arcs: Node3D = stage.fields[0].arcs
   for i in arcs.get_child_count(): arcs.get_child(i).set_meta("part", str(i))
   return
  "lane_barrier":
   props.points = PackedVector2Array([Vector2(-75, 0), Vector2(-25, 0), Vector2(25, 0), Vector2(75, 0)])
  "wall_switch":
   item.rotation_degrees = 180.0 # Present the live face to the incoming Ball.
  "launch_tube", "covered_tube":
   item.position = Vector2(0, 63)
   props.points = PackedVector2Array([Vector2.ZERO, Vector2(0, -160)])
   if id == "covered_tube": props.presentation = "tunnel"
 var entry := Mechanics.Gimmicks.build(table, stage, item)
 match entry.kind:
  "switch":
   item.active = false
   Mechanics.Gimmicks.update(entry)
   entry.pad.set_meta("part", "pad")
  "gate": entry.panel.set_meta("part", "flap")
  "diverter": entry.arm.set_meta("part", "arm")
  "spring": entry.pad.set_meta("part", "pad")
  "score_chute":
   for i in entry.indicators.size(): entry.indicators[i].set_meta("part", str(i))
  "drop_target_bank":
   for i in entry.pads.size(): entry.pads[i].set_meta("part", str(i))
  "launch_tube":
   await stage._tube_lane(entry)
   for key: String in ["coil", "head", "pulse", "burst"]: entry[key].set_meta("part", key)
   for i in entry.lights.size(): entry.lights[i].set_meta("part", str(i / 2))

func _color(material: Material) -> Color:
 if material is BaseMaterial3D:
  if material.albedo_texture != null: return material.albedo_color * _swatch(material.albedo_texture)
  return material.albedo_color
 if material is ShaderMaterial:
  var paint: Variant = material.get_shader_parameter("paint")
  if paint is Color: return paint
  for key: String in ["surface_texture", "border_texture", "albedo_texture", "soil_texture"]:
   var texture: Variant = material.get_shader_parameter(key)
   if texture is Texture2D: return _swatch(texture)
  push_warning("Unmatched shader " + material.shader.resource_path)
 return Color.WHITE

func _swatch(texture: Texture2D) -> Color:
 if texture_colors.has(texture): return texture_colors[texture]
 var image := texture.get_image()
 if image == null or image.is_empty(): return Color.WHITE
 image = image.duplicate()
 if image.is_compressed(): image.decompress()
 image.resize(1, 1, Image.INTERPOLATE_LANCZOS)
 var color := image.get_pixel(0, 0)
 texture_colors[texture] = color
 return color

func _route_art(material: Material, arrays: Array) -> Dictionary:
 # Only the three project-made route treatments have a texture chart here.
 if not material is ShaderMaterial or arrays[Mesh.ARRAY_TEX_UV] == null: return {}
 var shader: String = material.shader.resource_path.get_file().get_basename()
 if shader not in ROUTE_SHADERS: return {}
 var texture: Texture2D = material.get_shader_parameter(ROUTE_SHADERS[shader])
 if texture == null: return {}
 if not layers.has(texture):
  var image := texture.get_image()
  if image == null or image.is_empty(): return {}
  image = image.duplicate()
  if image.is_compressed(): image.decompress()
  image.clear_mipmaps()
  image.convert(Image.FORMAT_RGBA8)
  image.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
  layers[texture] = layers.size()
  atlas.append_array(image.get_data())
 var mapping: Variant = material.get_shader_parameter("mapping")
 var repeat_size: Variant = material.get_shader_parameter("repeat_size")
 var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
 var uv2 = arrays[Mesh.ARRAY_TEX_UV2]
 var tag := 0
 var chart := PackedInt32Array()
 for i in uv.size():
  var p := uv[i]
  if repeat_size is Vector2: p /= repeat_size
  if shader == "casino_playing_cards":
   # Keep card boundaries and printed proportions continuous on the curved tread.
   var pitch := clampf(uv[i].x, .0001, 180.0/128.0)
   tag = floori(uv[i].x/pitch)
   var margin := (uv[i].x - tag*pitch)*.5
   p = Vector2((uv2[i].x-.5)*(180.0/128.0)/pitch + .5, (uv2[i].y-margin)/pitch)
  elif shader == "green_hill_guard":
   p = Vector2(uv[i].y/.64, .99 if i%6 in [2,3,5] else .01)
  elif shader == "terrain_border" or mapping == 2:
   p.y = clampf(p.y, .01, .99)
  elif mapping == 3:
   p.x = clampf(uv2[i].x, .01, .99)
  elif mapping == 7:
   p = uv2[i] * Vector2(1,-1) / repeat_size
   tag = -1
  chart.append(roundi(p.x * 10000))
  chart.append(roundi(p.y * 10000))
 return {"uv": chart, "layer": layers[texture], "mode": tag}

func _capture(stage: Mechanics, id: String, zone: String) -> Array:
 var parts := []
 var extent := AABB()
 var triangles := 0
 for leaf: MeshInstance3D in stage.find_children("*", "MeshInstance3D", true, false):
  if leaf.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY: continue
  var source := leaf.mesh
  if source is PrimitiveMesh and id != "goal": source = Detail.primitive(source)
  var parent: Node = leaf
  while parent != stage and not parent.has_meta("part"): parent = parent.get_parent()
  var transform := leaf.global_transform
  var normal_transform := transform.basis.inverse().transposed()
  for n in source.get_surface_count():
   var arrays := source.surface_get_arrays(n)
   var positions: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var normals = arrays[Mesh.ARRAY_NORMAL]
   var vertices := PackedInt32Array()
   var directions := PackedInt32Array()
   var indices := PackedInt32Array()
   var colors := PackedStringArray()
   var color := _color(leaf.get_active_material(n))
   for i in positions.size():
    var v := (transform * positions[i]) / SCALE
    extent = extent.expand(v)
    var normal: Vector3 = (normal_transform * normals[i]).normalized() if normals != null else Vector3.UP
    for axis: float in [v.x, -v.z, v.y]: vertices.append(roundi(axis * 1000))
    for axis: float in [normal.x, -normal.z, normal.y]: directions.append(roundi(axis * 1000))
    if arrays[Mesh.ARRAY_COLOR] != null: colors.append("#" + arrays[Mesh.ARRAY_COLOR][i].to_html(false))
   if arrays[Mesh.ARRAY_INDEX] == null: indices = PackedInt32Array(range(positions.size()))
   else: indices = arrays[Mesh.ARRAY_INDEX]
   # Godot front faces are clockwise. The browser uses counterclockwise faces.
   indices.reverse()
   triangles += indices.size() / 3
   var art := _route_art(leaf.get_active_material(n), arrays)
   var key := JSON.stringify([vertices, directions, indices, colors, art])
   if not surfaces.has(key): surfaces[key] = surfaces.size()
   var label := "" if leaf.name.begins_with("@") else str(leaf.name)
   var rgb := colors[0] if not colors.is_empty() else "#" + color.to_html(false)
   parts.append([surfaces[key], label, rgb, parent.get_meta("part", "")])
 if zone == "green_hill":
  bounds[id] = [snappedf(extent.size.x, .001), snappedf(extent.size.z, .001)]
  print(id, " | ", triangles, " tris | ", extent)
 return parts

func _write() -> void:
 var file := FileAccess.open(OUTPUT, FileAccess.WRITE)
 if not file:
  push_error("Cannot write " + OUTPUT)
  quit(1)
  return
 file.store_line("// Generated by extract.gd. Positions and normals use thousandths.")
 file.store_line("(()=>{const data=[")
 for shape: String in surfaces: file.store_line(shape + ",")
 file.store_line("].map(([xyz,normals,indices,colors,art])=>({xyz:xyz.map(x=>x/1000),normals:normals.map(x=>x/1000),indices,colors:colors.length?colors:null,...art,uv:art.uv?.map(x=>x/10000)}));")
 file.store_line("window.ORIGINAL_ART=" + JSON.stringify({"side": SIDE, "pixels": Marshalls.raw_to_base64(atlas)}) + ";")
 file.store_line("const models=" + JSON.stringify(models) + ", aliases=" + JSON.stringify(ALIASES) + ";")
 file.store_line("for (const zone of Object.values(models)) {")
 file.store_line(" for (const id of Object.keys(zone)) zone[id]=zone[id].map(([i,name,rgb,part])=>({...data[i],name,rgb,part}));")
 file.store_line(" for (const [id,source] of Object.entries(aliases)) zone[id]=zone[source];")
 file.store_line("}")
 file.store_line("window.BOUNDS=" + JSON.stringify(bounds) + ";")
 file.store_line("for (const [id,source] of Object.entries(aliases)) window.BOUNDS[id]=window.BOUNDS[source];")
 file.store_line("window.ORIGINALS=models.green_hill; window.ORIGINAL_ZONES=models;})();")
 print("Extracted ", models.size(), " palettes, ", IDS.size() + ALIASES.size(), " fixtures, ", surfaces.size(), " unique surfaces, ", file.get_position(), " bytes.")
 file.close()
 quit()
