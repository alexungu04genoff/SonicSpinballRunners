extends RefCounted
## Small screen-printed enamel graphics shared by the authored and baked presenters.
const Hardware = preload("res://scripts/atmosphere/hardware_palette.gd")
const INK_SHADER = preload("res://scripts/authored_act/hardware_ink.gdshader")
const STAR = preload("res://assets/textures/hardware/star.svg")
const TRIANGLE = preload("res://assets/textures/hardware/triangle.svg")
const POWER = preload("res://assets/textures/hardware/power.svg")
const HAZARD = preload("res://assets/textures/hardware/hazard.svg")
const CHEVRON = preload("res://assets/textures/hardware/chevron.svg")
const DASH = preload("res://assets/textures/hardware/dash.svg")
const CROSSING = preload("res://assets/textures/hardware/crossing.svg")
const WING = preload("res://assets/textures/hardware/thunderwing.svg")
const CREST = preload("res://assets/textures/hardware/crest.svg")
const MARQUEE = preload("res://assets/textures/hardware/marquee.svg")
const REELS = preload("res://assets/textures/hardware/reels.svg")

const PEARL := Color("fff8df")
const MINT := Color("1ce1bd")

static func paint(p, role: String) -> Color:
 # Standalone previews can build a mechanism before the rest of the table.
 if p._pinball_materials.is_empty():
  p._pinball_materials = p.PinballModels.materials(p._pinball_theme_id(), p.pinball_palette)
 return p._pinball_materials[role].get_shader_parameter("paint")

static func finish(p, role: String) -> StandardMaterial3D:
 # Standard copies keep rigid mechanisms eligible for shared shadow casters.
 return enamel(p, paint(p, role), null, "hardware_" + role)

static func enamel(p, color: Color, texture: Texture2D = null, slot := "") -> StandardMaterial3D:
 var cache: Dictionary = p.get_meta("printed_enamel", {})
 var key := color.to_html() + (texture.resource_path if texture else "") + slot
 if not cache.has(key):
  var material: StandardMaterial3D = p.material(color)
  material.roughness = 0.4
  if texture: apply_ink(material, texture)
  Hardware.paint_light(material, slot)
  if slot.is_empty(): Hardware.protect(material)
  else: Hardware.Palette.color(material, slot)
  # Wall switches can face away from the key light. Keep both state icons legible.
  if texture == POWER:
   material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
  cache[key] = material
  p.set_meta("printed_enamel", cache)
 return cache[key]

static func apply_ink(material: StandardMaterial3D, texture: Texture2D) -> void:
 material.albedo_texture = texture
 material.texture_repeat = false
 material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
 material.alpha_scissor_threshold = 0.45

static func label(p, parent: Node3D, at: Vector3, size: Vector2, texture: Texture2D,
    color := Color.WHITE, name := "Print", slot := "") -> MeshInstance3D:
 return _plane(p, parent, at, size, enamel(p, color, texture, slot), name)

static func decal(p, parent: Node3D, at: Vector3, size: Vector2, mask: Texture2D, row := -1) -> MeshInstance3D:
 # Keep one draw per printed face, including multi-ink artwork and reel rows.
 var cache: Dictionary = p.get_meta("hardware_decals", {})
 var key := mask.resource_path + "/" + str(row)
 # A presentation can be rebuilt with new paint during a live reskin.
 var palette: Dictionary = {}
 for role: String in ["base", "mark", "rubber", "trim", "face"]:
  palette[role] = paint(p, role)
  key += "/" + palette[role].to_html()
 if not cache.has(key):
  var ink := ShaderMaterial.new()
  ink.shader = INK_SHADER
  ink.set_shader_parameter("ink_mask", mask)
  ink.set_shader_parameter("signal_energy", 0.0)
  Hardware.light(ink, "signal_energy", 1.0)
  for role: String in palette:
   ink.set_shader_parameter(role, palette[role])
   Hardware.Palette.tag(ink, role, "hardware_" + role, "direct", {"shader": true})
  if row >= 0:
   ink.set_shader_parameter("strip", Vector2(.245, .0025 + .25 * row))
   if row == 3: ink.set_shader_parameter("emission_energy", .38)
  cache[key] = ink
  p.set_meta("hardware_decals", cache)
 return _plane(p, parent, at, size, cache[key], mask.resource_path.get_file().get_basename().to_pascal_case())

static func _plane(p, parent: Node3D, at: Vector3, size: Vector2, material: Material, name: String) -> MeshInstance3D:
 var plane := PlaneMesh.new()
 plane.size = size
 var mesh: MeshInstance3D = p.mesh_node(plane, material, at, parent)
 mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mesh.name = name
 return mesh

static func star(p, parent: Node3D, height: float, diameter: float) -> void:
 # The star is a shared yellow print, independent of silver trim and white controls.
 label(p, parent, Vector3.UP * height, Vector2.ONE * diameter, STAR, Color("ffce17"), "StarPrint", "hardware_star")

static func triangle(p, parent: Node3D, points: PackedVector2Array, center: Vector2, y: float, color: Color) -> void:
 # Three UV corners preserve the authored aspect, including mirrored bumpers.
 var shape := SurfaceTool.new()
 shape.begin(Mesh.PRIMITIVE_TRIANGLES)
 var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(0.5, 0)]
 var reversed := Geometry2D.is_polygon_clockwise(points)
 for i in 3:
  var index := 2 - i if reversed else i
  shape.set_normal(Vector3.UP)
  shape.set_uv(uv[index])
  shape.add_vertex(p.map_point(center.lerp(points[index], 0.52), y))
 shape.index()
 var mesh: MeshInstance3D = p.mesh_node(shape.commit(), enamel(p, color, TRIANGLE, "hardware_mark"), Vector3.ZERO, parent)
 mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mesh.name = "TrianglePrint"
