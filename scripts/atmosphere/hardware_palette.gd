extends RefCounted
## Cosmetic materials shared by a presentation; animated materials opt out.
const Palette := preload("res://scripts/themes/theme_atmosphere.gd")
const LIGHT_WEIGHTS := {"hardware_star": 1.0, "hardware_trim": 0.48, "hardware_mark": 0.35,
 "hardware_rubber": 0.16, "hardware_paddle": 0.18}

static func light(target: Material, property: String, amount: float) -> void:
 Palette.tag(target, property, "hardware_glow", "emission_add",
     {"amount": amount, "authored": 0.0, "shader": target is ShaderMaterial})

static func paint_light(target: Material, slot: String) -> void:
 if not LIGHT_WEIGHTS.has(slot): return
 if target is StandardMaterial3D:
  # Reuse the printed mask, including its shaded rim. Transparent pixels stay dark.
  target.emission_enabled = true
  target.emission = target.albedo_color
  target.emission_energy_multiplier = 0.0
  if target.albedo_texture:
   target.emission_texture = target.albedo_texture
   target.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
  light(target, "emission_energy_multiplier", LIGHT_WEIGHTS[slot])
 else:
  target.set_shader_parameter("signal_energy", 0.0)
  light(target, "signal_energy", LIGHT_WEIGHTS[slot])

static func ring_light(target: Material) -> void:
 light(target, "emission_scale" if target is ShaderMaterial else "emission_energy_multiplier", 0.64)

static func material(p: Node, key: String, color: Color, glow := 0.0, animated := false) -> StandardMaterial3D:
 var cache: Dictionary = p.get_meta("hardware_palette_materials", {})
 var theme_id := str(p.call("_pinball_theme_id"))
 var id := theme_id + "/" + key + "/" + color.to_html() + "/" + str(glow)
 if not animated and cache.has(id): return cache[id]
 var result: StandardMaterial3D = p.call("material", color, glow)
 Palette.color(result, key)
 if not animated:
  cache[id] = result
  p.set_meta("hardware_palette_materials", cache)
 return result

static func protect(material: Material) -> void:
 material.set_meta("atmosphere_protected", true)

static func ramp_material(p: Node, source: Material, role: String) -> Material:
 # A theme may reuse its terrain or decor material in a rail style. Keep
 # ramp ownership separate while sharing the copy across matching rails.
 var cache: Dictionary = p.get_meta("hardware_ramp_materials", {})
 var key := str(source.get_instance_id()) + "/" + role
 if cache.has(key): return cache[key]
 var result: Material = source.duplicate()
 if role == "deck": result.set_meta("atmosphere_hue", "ramps")
 elif result is BaseMaterial3D: Palette.color(result, "rail_accent")
 cache[key] = result
 p.set_meta("hardware_ramp_materials", cache)
 return result
