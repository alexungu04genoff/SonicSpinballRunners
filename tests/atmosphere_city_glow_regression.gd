extends SceneTree
## Opt-in city emission must never mutate cached materials or leak across Zones.
const Bindings := preload("res://scripts/atmosphere/material_bindings.gd")
const Fields := preload("res://scripts/atmosphere/fields.gd")
var checks := 0
var failures := 0

func _initialize() -> void: call_deferred("run")

func check(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  failures += 1
  push_error(message)

func scene_for(material: Material) -> Node3D:
 var scene := Node3D.new()
 var mesh := MeshInstance3D.new()
 mesh.name = "Window"
 mesh.mesh = BoxMesh.new()
 mesh.material_override = material
 scene.add_child(mesh)
 root.add_child(scene)
 return scene

func run() -> void:
 check(Fields.valid_values("rooftop_run", {"palette/city_glow":2.2}), "Rooftop accepts opt-in emission")
 check(not Fields.valid_values("egg_fleet", {"palette/city_glow":2.2}), "Egg Fleet has no city material option")
 var standard := StandardMaterial3D.new()
 standard.albedo_color = Color(0.2,0.3,0.4)
 standard.set_meta("atmosphere_city_role", "window")
 var shader := ShaderMaterial.new()
 shader.shader = Shader.new()
 shader.shader.code = "shader_type spatial; void fragment() { ALBEDO=vec3(0.25); ROUGHNESS=0.8; }"
 shader.set_meta("atmosphere_city_role", "trim")
 for source: Material in [standard,shader]:
  var source_shader: Shader = source.shader if source is ShaderMaterial else null
  var source_code := source_shader.code if source_shader != null else ""
  var lit := scene_for(source)
  var plain := scene_for(source)
  var left := Bindings.new()
  var right := Bindings.new()
  left.collect(lit,"rooftop_run")
  right.collect(plain,"rooftop_run")
  left.apply_palette({"palette/city_glow":2.2,"hue/neon":0.125},null,false)
  right.apply_palette({},null,false)
  var a: ShaderMaterial = lit.get_node("Window").material_override
  var b: ShaderMaterial = plain.get_node("Window").material_override
  check(a != b and a != source and b != source,"Zones own separate materials")
  check(is_equal_approx(a.get_shader_parameter("city_glow_strength"),2.2),"Selected variant glows")
  check(is_zero_approx(b.get_shader_parameter("city_glow_strength")),"Other variant remains unlit")
  check(is_equal_approx(a.get_shader_parameter("atmosphere_emission_hue"),0.125),"Existing neon hue controls emission")
  left.apply_palette({},null,false)
  check(is_zero_approx(a.get_shader_parameter("city_glow_strength")),"Switching to Default clears emission")
  if source is ShaderMaterial:
   check(source.shader == source_shader and source.shader.code == source_code,"Source shader stays unchanged")
  else:
   check(not source.emission_enabled,"Source StandardMaterial remains unlit")
  left.restore()
  right.restore()
  check(lit.get_node("Window").material_override == source,"Restoring returns the original material")
  lit.free()
  plain.free()
 var untagged := StandardMaterial3D.new()
 var other := scene_for(untagged)
 var binder := Bindings.new()
 binder.collect(other,"egg_fleet")
 binder.apply_palette({},null,false)
 check(other.get_node("Window").material_override == untagged,"Untagged Egg Fleet material stays untouched")
 other.free()
 print("CITY_GLOW: %d checks, %d failures" % [checks,failures])
 quit(1 if failures else 0)
