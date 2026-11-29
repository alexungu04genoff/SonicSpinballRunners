extends SceneTree
## Raised casino trim follows variant colors and the shared emission control.
const Registry := preload("res://scripts/themes/theme_registry.gd")
const Bindings := preload("res://scripts/atmosphere/material_bindings.gd")
var checks := 0
var failures := 0

func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(message)

func _initialize() -> void: run.call_deferred()

func run() -> void:
 var theme := Registry.create("casino_night")
 var container := Node3D.new()
 root.add_child(container)
 var upper := MeshInstance3D.new()
 upper.mesh = BoxMesh.new()
 upper.material_override = theme.top_border_material
 container.add_child(upper)
 var lower := MeshInstance3D.new()
 lower.mesh = BoxMesh.new()
 lower.material_override = theme.floor_border_material
 container.add_child(lower)
 var bindings := Bindings.new()
 bindings.collect(container, "casino_night")
 var sun := DirectionalLight3D.new()
 var variants := preload("res://scripts/atmosphere/variants.gd").new()
 var records := variants.read("casino_night")
 check(variants.error.is_empty(), "Casino presets validate")
 for record: Dictionary in records:
  bindings.apply_palette(record.values, sun, false)
  var strength: float = record.values.get("emission", 1.0)
  bindings.apply(strength)
  check(is_equal_approx(float(upper.material_override.get_shader_parameter("emission_scale")), strength), record.id + " raised edge uses shared emission")
  var lower_scale = lower.material_override.get_shader_parameter("emission_scale")
  # The headless renderer reports null for an untouched shader default.
  check(lower_scale == null or is_zero_approx(float(lower_scale)), record.id + " lower trim stays non-emissive")
  var group := Bindings.resolved_group(record.values, preload("res://scripts/atmosphere/color_ranges.gd").linked_group(record.values, "terrain_ledges"))
  check(is_equal_approx(float(upper.material_override.get_shader_parameter("atmosphere_hue")), float(record.values.get("hue/" + group, 0.0))), record.id + " edge color follows the existing hue controls")
 bindings.apply(0.0)
 check(is_zero_approx(float(upper.material_override.get_shader_parameter("emission_scale"))), "Emission zero disables raised edge glow")
 check(is_equal_approx(float(theme.top_border_material.get_shader_parameter("emission_scale")), 1.0), "Variant edits preserve shared source material")
 bindings.restore()
 check(upper.material_override == theme.top_border_material, "Restore recovers original raised trim")
 container.free()
 sun.free()
 print("CASINO_EDGE_GLOW | checks=%d failures=%d" % [checks, failures])
 quit(1 if failures else 0)
