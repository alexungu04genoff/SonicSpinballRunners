extends RefCounted
## One owner per resident Zone; no mutation of cached recipes or source materials.
const Fields := preload("res://scripts/atmosphere/fields.gd")
const Options := preload("res://scripts/rendering_options.gd")
const Bindings := preload("res://scripts/atmosphere/material_bindings.gd")
var bindings := Bindings.new()
var values := {}
var lighting := {}
const LIGHT_FIELDS := ["light_color", "light_energy", "light_specular", "light_angular_distance", "shadow_blur", "shadow_opacity", "shadow_bias", "shadow_normal_bias", "directional_shadow_max_distance", "shadow_enabled"]
var environment: Environment
var sun: DirectionalLight3D

func configure(theme: String, variant: Dictionary, original: Environment, light: DirectionalLight3D) -> void:
 values = Fields.appearance_values(variant.get("values", {}))
 sun = light
 environment = original.duplicate()
 if original.sky != null:
  environment.sky = original.sky.duplicate()
  environment.sky.sky_material = original.sky.sky_material.duplicate()
 bindings.begin_theme(theme)
 preload("res://scripts/atmosphere/fields.gd").apply_shadow_defaults(sun)
 apply_properties(values, environment, sun)
 for property: String in LIGHT_FIELDS: lighting[property] = sun.get(property)
 lighting["quaternion"] = sun.quaternion

func attach(root: Node, include_sky := false, scenery := false) -> void:
 bindings.append_root(root, environment.sky.sky_material if include_sky and environment.sky != null else null, scenery)
 bindings.apply(float(values.get("emission", 1.0)))
 bindings.apply_palette(values, sun, values.has("sun_pitch") or values.has("sun_yaw"))

func attach_step(root: Node, pending: Dictionary, scenery := false, budget_usec := 800) -> bool:
 # Streamed Acts stay hidden until collection and application both complete.
 # Source/editor and shared sky attachment keep the synchronous API above.
 if pending.is_empty():
  pending.merge({"root":root,"nodes":root.find_children("*", "", true, false),"index":0,"scenery":scenery,"collected":false})
 if not pending.collected:
  pending.collected = bindings.append_step(pending, budget_usec)
  return false
 bindings.apply(float(values.get("emission", 1.0)))
 bindings.apply_palette(values, sun, values.has("sun_pitch") or values.has("sun_yaw"))
 pending.clear()
 return true

static func apply_properties(source: Dictionary, target: Environment, light: DirectionalLight3D) -> void:
 # Godot resets density when fog mode is assigned. Saved dictionaries can
 # list density first, so select the mode before applying the other fields.
 if source.has("env/fog_mode"): target.fog_mode = source["env/fog_mode"]
 for key: String in source:
  if key in [Fields.LEGACY_SHADOW_MODE, "env/fog_mode"]: continue
  if key.begins_with("env/"): target.set(key.trim_prefix("env/"), source[key])
  elif key.begins_with("sun/"): light.set(key.trim_prefix("sun/"), source[key])
  elif key == "sun_pitch": light.rotation_degrees.x = source[key]
  elif key == "sun_yaw": light.rotation_degrees.y = source[key]
  elif key.begins_with("sky/") and target.sky != null and target.sky.sky_material is ProceduralSkyMaterial:
   apply_sky_value(target.sky.sky_material, key, source[key])
 limit_mobile_glow(target)
 Options.register_light(light)

static func limit_mobile_glow(target: Environment) -> void:
 # The Mobile blur samples one mip beyond the selected glow level. The small
 # playfield and streaming viewports do not always allocate the deepest mips.
 if RenderingServer.get_current_rendering_method() == "mobile":
  target.set_glow_level(5, 0.0)
  target.set_glow_level(6, 0.0)

static func apply_sky_value(material: ProceduralSkyMaterial, key: String, value: Variant) -> void:
 if key == Fields.CLOUD_BANKS[1]:
  material.sky_cover = preload("res://assets/textures/green_hill/cloud_banks.png") if value.a > 0.0 else null
  material.sky_cover_modulate = value
 else:
  material.set(key.trim_prefix("sky/"), value)
