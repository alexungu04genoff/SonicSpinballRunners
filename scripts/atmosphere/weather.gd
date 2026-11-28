extends RefCounted
## Shared atmosphere intensities. Surface marks follow scene depth, airborne effects
## are drawn once over the composed world, before the CRT and below the HUD.
const Air := preload("res://scripts/atmosphere/weather_air.gd")
const FIELDS := [
 ["Cloud shadows", "weather/clouds", "number", 0.0, 1.0, 0.05],
 ["Aurora curtains", "weather/aurora", "number", 0.0, 1.0, 0.05],
 ["Snow", "weather/snow", "number", 0.0, 1.0, 0.05],
 ["Rain", "weather/rain", "number", 0.0, 1.0, 0.05],
 ["Lightning & thunder", "weather/thunder", "number", 0.0, 1.0, 0.05],
 ["Puddle ripples", "weather/ripples", "number", 0.0, 1.0, 0.05],
 ["Heat shimmer", "weather/heat", "number", 0.0, 1.0, 0.05],
 ["Underwater caustics", "weather/underwater", "number", 0.0, 1.0, 0.05],
 ["Rising bubbles", "weather/bubbles", "number", 0.0, 1.0, 0.05],
 ["Low mist banks", "weather/mist", "number", 0.0, 1.0, 0.05],
 ["Light shafts", "weather/shafts", "number", 0.0, 1.0, 0.05],
 ["Gust · leaves", "weather/leaves", "number", 0.0, 1.0, 0.05],
 ["Gust · petals", "weather/petals", "number", 0.0, 1.0, 0.05],
 ["Gust · paper scraps", "weather/scraps", "number", 0.0, 1.0, 0.05],
 ["Bird flock shadows", "weather/birds", "number", 0.0, 1.0, 0.05],
 ["Passing ship shadow", "weather/ship", "number", 0.0, 1.0, 0.05],
 ["Fireflies", "weather/fireflies", "number", 0.0, 1.0, 0.05],
 ["Embers", "weather/embers", "number", 0.0, 1.0, 0.05],
 ["Falling ash", "weather/ash", "number", 0.0, 1.0, 0.05],
]
const SURFACE := ["clouds", "ripples", "underwater", "birds", "ship"]
const AIR := ["aurora", "snow", "rain", "thunder", "heat", "underwater", "bubbles", "mist",
 "shafts", "leaves", "petals", "scraps", "fireflies", "embers", "ash"]

static func active(values: Dictionary, names: Array) -> bool:
 for effect: String in names:
  if values.get("weather/" + effect, 0.0) > 0.0: return true
 return false

static func mix_values(before: Dictionary, after: Dictionary, weight: float) -> Dictionary:
 if weight <= 0.0: return before
 if weight >= 1.0: return after
 var result := {}
 for spec: Array in FIELDS:
  var key: String = spec[1]
  if before.has(key) or after.has(key):
   result[key] = lerpf(before.get(key, 0.0), after.get(key, 0.0), weight)
 return result

static func set_uniforms(material: ShaderMaterial, names: Array, values: Dictionary) -> void:
 for effect: String in names:
  material.set_shader_parameter(effect, values.get("weather/" + effect, 0.0))

static func apply_surface(camera: Camera3D, values: Dictionary) -> void:
 if not is_instance_valid(camera): return
 var quad := camera.get_node_or_null("WeatherSurface") as MeshInstance3D
 var enabled := active(values, SURFACE)
 if quad == null:
  if not enabled: return
  quad = MeshInstance3D.new()
  quad.name = "WeatherSurface"
  var mesh := QuadMesh.new()
  mesh.size = Vector2(2, 2)
  quad.mesh = mesh
  quad.ignore_occlusion_culling = true
  quad.extra_cull_margin = 16384.0
  quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var material := ShaderMaterial.new()
  material.shader = preload("res://scripts/atmosphere/weather_surface.gdshader")
  material.render_priority = 119
  quad.material_override = material
  camera.add_child(quad)
 quad.visible = enabled
 if enabled: set_uniforms(quad.material_override, SURFACE, values)

static func apply_air(view: SubViewport, values: Dictionary, lab_preview := false) -> void:
 if not is_instance_valid(view): return
 var air := view.get_node_or_null("WeatherAir") as Air
 var enabled := active(values, AIR)
 if air == null:
  if not enabled: return
  air = Air.new()
  air.name = "WeatherAir"
  air.layer = 90
  air.process_mode = Node.PROCESS_MODE_ALWAYS if lab_preview else Node.PROCESS_MODE_PAUSABLE
  view.add_child(air)
 air.visible = enabled
 if enabled: set_uniforms(air.material, AIR, values)
 air.set_storm(values.get("weather/thunder", 0.0))
