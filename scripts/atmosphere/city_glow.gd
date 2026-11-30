extends RefCounted
## Opt-in emission on existing city windows and trim. Only private runtime
## material copies are adapted; zero strength preserves the source appearance.
const KEY := "city_glow"
static var programs := {}

static func prepare(material: Material) -> void:
 var role: String = material.get_meta("atmosphere_city_role", "")
 if role not in ["window", "trim"]: return
 var color := Color(1.0, 0.78, 0.38) if role == "window" else Color(0.015, 0.30, 0.85)
 if not material is ShaderMaterial: return
 var source: Shader = material.shader
 var code := source.code
 var key := (code + role).sha256_text()
 if not programs.has(key):
  # Apply before the shared emission hue operation. Source materials retain
  # their texture, relief, roughness and any pre-existing emission expression.
  var fragment := RegEx.create_from_string("void\\s+fragment\\s*\\(\\s*\\)\\s*\\{").search(code)
  if fragment == null: return
  var depth := 1
  var end := fragment.get_end()
  while end < code.length() and depth > 0:
   if code[end] == "{": depth += 1
   elif code[end] == "}": depth -= 1
   if depth > 0: end += 1
  var addition := "\n EMISSION += city_glow_strength * vec3(%s, %s, %s);\n" % [color.r, color.g, color.b]
  var emission_shift := code.find("// Atmosphere emission controls.", fragment.get_end())
  if emission_shift >= 0 and emission_shift < end: end = emission_shift
  code = code.insert(end, addition)
  code = code.replace("shader_type spatial;", "shader_type spatial;\nuniform float city_glow_strength = 0.0;")
  var shader := Shader.new()
  shader.code = code
  shader.set_meta("atmosphere_source_path", source.get_meta("atmosphere_source_path", source.resource_path))
  programs[key] = shader
 material.shader = programs[key]
 material.set_meta("atmosphere_emission_group", "neon")
 material.set_shader_parameter("city_glow_strength", 0.0)
 preload("res://scripts/themes/theme_atmosphere.gd").tag(material, "city_glow_strength", KEY, "direct", {"shader": true})
