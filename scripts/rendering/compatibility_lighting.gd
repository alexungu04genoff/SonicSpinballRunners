extends RefCounted
## Godot's Compatibility renderer adds separately sRGB-encoded shadow-light and
## ambient passes. Normalize the shadowed key against the existing linear fill.
## This is a matte-floor approximation, not an HDR or shadow implementation.
const REFERENCE_ALBEDO := 0.5

static func sun_color(environment: Environment, authored_color: Color, energy: float, upward: float) -> Color:
 if environment.tonemap_mode != Environment.TONE_MAPPER_LINEAR:
  return authored_color
 var scale := REFERENCE_ALBEDO * maxf(environment.tonemap_exposure, 0.0)
 var direct := maxf(energy, 0.0) * maxf(upward, 0.0) * scale
 if direct < 0.000001: return authored_color
 var fill := environment.ambient_light_color.srgb_to_linear() * maxf(environment.ambient_light_energy, 0.0) * scale
 var key := authored_color.srgb_to_linear() * direct
 var combined := (fill + key).linear_to_srgb()
 var base := fill.linear_to_srgb()
 var remainder := Color(maxf(combined.r - base.r, 0.0), maxf(combined.g - base.g, 0.0), maxf(combined.b - base.b, 0.0))
 var corrected := (remainder.srgb_to_linear() / direct).linear_to_srgb()
 corrected.a = authored_color.a
 return corrected

static func apply(environment: Environment, light: DirectionalLight3D, authored_color: Color) -> void:
 # Call after authored/interpolated properties are assigned. The explicit source
 # color prevents drift when a caller reapplies an unchanged atmosphere.
 if RenderingServer.get_current_rendering_method() != "gl_compatibility" or not light.shadow_enabled:
  return
 light.light_color = sun_color(environment, authored_color, light.light_energy, light.global_basis.z.y)
