extends RefCounted
## Shared atmosphere intensities. Surface marks follow scene depth, airborne effects
## are drawn once over the composed world, before the CRT and below the HUD.
const Air := preload("res://scripts/atmosphere/weather_air.gd")
const Fade := preload("res://scripts/atmosphere/weather_fade.gd")
const DRY_SURFACE := preload("res://scripts/atmosphere/weather_surface.gdshader")
const WET_SURFACE := preload("res://scripts/atmosphere/weather_wet_surface.gdshader")
const FIELDS := [
 ["Cloud shadows", "weather/clouds", "number", 0.0, 1.0, 0.05],
 ["Aurora curtains", "weather/aurora", "number", 0.0, 1.0, 0.05],
 ["Snow", "weather/snow", "number", 0.0, 1.0, 0.05],
 ["Rain", "weather/rain", "number", 0.0, 1.0, 0.05],
 ["Lightning & thunder", "weather/thunder", "number", 0.0, 1.0, 0.05],
 ["Puddles & ripples", "weather/ripples", "number", 0.0, 1.0, 0.05],
 ["Heat shimmer", "weather/heat", "number", 0.0, 1.0, 0.05],
 ["Underwater caustics", "weather/underwater", "number", 0.0, 1.0, 0.05],
 ["Wavy water · refraction", "weather/waves", "number", 0.0, 1.0, 0.05],
 ["Rising bubbles", "weather/bubbles", "number", 0.0, 1.0, 0.05],
 ["Low mist banks", "weather/mist", "number", 0.0, 1.0, 0.05],
 ["Light shafts", "weather/shafts", "number", 0.0, 1.0, 0.05],
 ["Searchlights", "weather/searchlights", "number", 0.0, 1.0, 0.05],
 ["Gust · leaves", "weather/leaves", "number", 0.0, 1.0, 0.05],
 ["Gust · petals", "weather/petals", "number", 0.0, 1.0, 0.05],
 ["Gust · paper scraps", "weather/scraps", "number", 0.0, 1.0, 0.05],
 ["Bird flock shadows", "weather/birds", "number", 0.0, 1.0, 0.05],
 ["Passing ship shadow", "weather/ship", "number", 0.0, 1.0, 0.05],
 ["Fireflies", "weather/fireflies", "number", 0.0, 1.0, 0.05],
 ["Embers", "weather/embers", "number", 0.0, 1.0, 0.05],
 ["Falling ash", "weather/ash", "number", 0.0, 1.0, 0.05],
 ["Screen color pulse", "weather/color_pulse", "number", 0.0, 1.0, 0.05],
]
const SURFACE := ["clouds", "ripples", "underwater", "birds", "ship", "searchlights"]
const AIR := ["aurora", "snow", "rain", "thunder", "heat", "waves", "bubbles", "mist",
 "shafts", "searchlights", "leaves", "petals", "scraps", "fireflies", "embers", "ash", "color_pulse"]

const HEAT_A := "weather/heat/color_a"
const HEAT_B := "weather/heat/color_b"
const PULSE := "weather/heat/pulse_hz"
const GRADE := "weather/heat/grade"
const DEFAULTS := {"frequency":1.0, "size":1.0, "variation":0.0, "hue":0.0,
 "color_a": Color("#ffb75c"), "color_b": Color("#f16f67"), "pulse_hz":0.125, "grade":0.45, "sparseness":0.0,
 "center_opacity":1.0, "edge_opacity":1.0, "screen_center_opacity":1.0, "gust_fade":1.0,
 "opacity":1.0, "falloff":1.0, "fade_seconds":0.0, "speed":1.0, "saturation":1.0,
 "shaft_angle":28.0, "wave_angle":0.0, "wavelength":0.23, "displacement":0.007,
 "line_width":1.0, "cycle_seconds":8.0, "phase_spread":0.0, "gradient_angle":0.0,
 "tint_a":Color(1,0,0,0), "tint_b":Color(1,0.035,0.012,0.40),
 "count":4.0, "beam_width":8.0, "beam_length":0.95, "sweep_angle":25.0,
 "aim_angle":45.0, "source_height":0.10, "edge_inset":0.10, "source_glow":1.0}

static func detail_fields(key: String) -> Array:
 var fade_field := ["Full fade-out (s)", key + "/fade_seconds", "number", 0.0, 8.0, 0.1]
 var speed_field := ["Motion speed (×)", key + "/speed", "number", 0.0, 4.0, 0.05]
 if key == "weather/searchlights":
  return [speed_field,
   ["Lamp count",key+"/count","number",1.0,6.0,1.0],
   ["Beam half-width (°)",key+"/beam_width","number",2.0,25.0,1.0],
   ["Beam reach (×)",key+"/beam_length","number",0.2,1.8,0.05],
   ["Sweep arc (±°)",key+"/sweep_angle","number",0.0,60.0,1.0],
   ["Aim inward from vertical (°)",key+"/aim_angle","number",20.0,80.0,1.0],
   ["Source row from bottom",key+"/source_height","number",0.0,0.8,0.025],
   ["Off-screen source distance",key+"/edge_inset","number",0.0,0.45,0.025],
   ["Off-screen lamp spill",key+"/source_glow","number",0.0,2.0,0.05],
   ["Hue (degrees)",key+"/hue","number",-180.0,180.0,1.0],
   ["Saturation",key+"/saturation","number",0.0,8.0,0.05],
   ["Opacity",key+"/opacity","number",0.0,1.0,0.05],
   ["Opacity falloff",key+"/falloff","number",0.25,4.0,0.05],fade_field]
 if key == "weather/color_pulse":
  return [["Color A (RGBA)",key+"/tint_a","rgba"], ["Color B (RGBA)",key+"/tint_b","rgba"],
   ["Cycle duration (s)",key+"/cycle_seconds","number",0.5,120.0,0.5],speed_field,
   ["Gradient spread (cycles)",key+"/phase_spread","number",0.0,1.0,0.025],
   ["Gradient angle (°)",key+"/gradient_angle","number",-180.0,180.0,1.0],fade_field]
 if key == "weather/waves":
  return [speed_field,["Wavelength (screen heights)",key+"/wavelength","number",0.04,1.0,0.01],
   ["Displacement (screen heights)",key+"/displacement","number",0.0,0.035,0.001],
   ["Wave angle (°)",key+"/wave_angle","number",-180.0,180.0,1.0],fade_field]
 var result := [
  speed_field,
  ["Size", key + "/size", "number", 0.5, 1.75, 0.05],
  ["Size randomization", key + "/variation", "number", 0.0, 1.0, 0.05],
  ["Frequency", key + "/frequency", "number", 0.0, 2.0, 0.05],
  ["Hue (degrees)", key + "/hue", "number", -180.0, 180.0, 1.0],
  ["Sparseness", key + "/sparseness", "number", 0.0, 1.0, 0.05],
  ["Opacity", key + "/opacity", "number", 0.0, 1.0, 0.05],
  ["Opacity falloff", key + "/falloff", "number", 0.25, 4.0, 0.05],
  fade_field]
 if key == "weather/shafts": result.append_array([
  ["Shaft saturation",key+"/saturation","number",0.0,3.0,0.05],
  ["Shaft angle (°)",key+"/shaft_angle","number",-80.0,80.0,1.0]])
 if key == "weather/underwater": result.append(["Filament width",key+"/line_width","number",0.4,2.5,0.05])
 if key == "weather/heat": result.append_array([
  ["Grade color A", HEAT_A, "color"], ["Grade color B", HEAT_B, "color"],
  ["Grade strength", GRADE, "number", 0.0, 1.0, 0.05],
  ["Pulse speed (Hz)", PULSE, "number", 0.0, 0.5, 0.025]])
 if key == "weather/leaves": result.append_array([
  ["Leaf center opacity", key+"/center_opacity", "number", 0.0, 1.0, 0.05],
  ["Leaf edge opacity", key+"/edge_opacity", "number", 0.0, 1.0, 0.05],
  ["Screen center opacity", key+"/screen_center_opacity", "number", 0.0, 1.0, 0.05],
  ["Gust fade", key+"/gust_fade", "number", 0.0, 1.0, 0.05]])
 return result

static func default_value(key: String) -> Variant:
 return DEFAULTS.get(key.get_slice("/", 2), 0.0)

static func strength(values: Dictionary, key: String) -> float:
 return values.get(key, 0.0) if values.get(key + "/frequency", 1.0) > 0 else 0.0

static func active(values: Dictionary, names: Array) -> bool:
 for effect: String in names:
  var key := "weather/" + effect
  if strength(values,key) > 0.0 and (effect == "thunder" or values.get(key+"/opacity",1.0) > 0.0): return true
 return false

static func mix_values(before: Dictionary, after: Dictionary, weight: float) -> Dictionary:
 if weight <= 0.0: return before
 if weight >= 1.0: return after
 var result := {}
 for source: Dictionary in [before, after]:
  for key: String in source:
   if not key.begins_with("weather/") or result.has(key): continue
   var fallback: Variant = default_value(key)
   var a: Variant = before.get(key, fallback)
   var b: Variant = after.get(key, fallback)
   if a is Color: result[key] = a.lerp(b, weight)
   elif key.ends_with("/hue") or key.ends_with("/wave_angle") or key.ends_with("/gradient_angle"): result[key] = rad_to_deg(lerp_angle(deg_to_rad(a), deg_to_rad(b), weight))
   else: result[key] = lerpf(a, b, weight)
 return result

static func fade_controller(owner: Node, material: ShaderMaterial) -> Fade:
 var fade := owner.get_node_or_null("WeatherFade") as Fade
 if fade == null:
  fade = Fade.new()
  fade.name = "WeatherFade"
  fade.material = material
  if owner is MeshInstance3D: fade.dry_shader = DRY_SURFACE
  owner.add_child(fade)
 return fade

static func set_uniforms(fade: Fade, names: Array, values: Dictionary, immediate: bool) -> void:
 var material := fade.material
 for effect: String in names:
  var key := "weather/" + effect
  var amount := strength(values, key) * float(values.get(key+"/opacity",1.0))
  fade.set_amount(effect,amount,values.get(key+"/fade_seconds",0.0 if amount > 0.0 else -1.0),immediate)
  if amount <= 0.0: continue
  var speed: float = values.get(key+"/speed",1.0)
  if effect == "color_pulse": speed /= float(values.get(key+"/cycle_seconds",8.0))
  if effect != "thunder": fade.set_motion(effect,speed)
  if effect in ["color_pulse","waves","searchlights"]: continue
  material.set_shader_parameter(effect + "_falloff", values.get(key+"/falloff",1.0))
  material.set_shader_parameter(effect + "_settings", Vector4(values.get(key+"/frequency", 1.0),
   values.get(key+"/size", 1.0), values.get(key+"/variation", 0.0), values.get(key+"/hue", 0.0)/360.0))
  if effect != "thunder": material.set_shader_parameter(effect + "_sparseness", values.get(key+"/sparseness", 0.0))
 fade.finish_update()

static func apply_surface(camera: Camera3D, values: Dictionary, immediate := false, playable := true) -> void:
 if not is_instance_valid(camera): return
 # Backdrop cameras render scenery separately; searchlight pools belong only
 # on the depth buffer containing the playable course.
 if not playable and strength(values,"weather/searchlights") > 0.0:
  values = values.duplicate()
  values["weather/searchlights"] = 0.0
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
  material.render_priority = 119
  quad.material_override = material
  camera.add_child(quad)
 var material: ShaderMaterial = quad.material_override
 var fade := fade_controller(quad,material)
 if enabled:
  var wet := strength(values, "weather/ripples") * float(values.get("weather/ripples/opacity",1.0)) > 0.0
  var shader := WET_SURFACE if wet or fade.current.has("ripples") else DRY_SURFACE
  if material.shader != shader: material.shader = shader
  if wet:
   var env := camera.environment
   if env == null and camera.is_inside_tree(): env = camera.get_world_3d().environment
   var sky_color := Color("#9cb9c7")
   if env != null:
    if env.background_mode == Environment.BG_COLOR: sky_color = env.background_color
    elif env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
     sky_color = env.sky.sky_material.sky_horizon_color
   material.set_shader_parameter("wet_sky", sky_color)
 set_uniforms(fade, SURFACE, values, immediate)
 if strength(values,"weather/searchlights") > 0.0: set_searchlight_uniforms(material, values)
 if strength(values, "weather/underwater") > 0.0:
  material.set_shader_parameter("caustic_width",values.get("weather/underwater/line_width",1.0))

static func set_searchlight_uniforms(material: ShaderMaterial, values: Dictionary) -> void:
 for suffix: String in ["count","beam_width","beam_length","sweep_angle","aim_angle",
  "source_height","edge_inset","source_glow","hue","saturation","falloff"]:
  var value: float = values.get("weather/searchlights/"+suffix,DEFAULTS[suffix])
  if suffix in ["beam_width","sweep_angle","aim_angle"]: value = deg_to_rad(value)
  if suffix == "hue": value /= 360.0
  material.set_shader_parameter("searchlights_"+suffix,value)

static func apply_air(view: SubViewport, values: Dictionary, lab_preview := false, immediate := false) -> void:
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
 var fade := fade_controller(air,air.material)
 set_uniforms(fade, AIR, values, immediate)
 if enabled:
  if strength(values,"weather/searchlights") > 0.0:
   set_searchlight_uniforms(air.material, values)
  if strength(values,"weather/shafts") > 0.0:
   air.material.set_shader_parameter("shaft_saturation",values.get("weather/shafts/saturation",1.0))
   air.material.set_shader_parameter("shaft_angle",deg_to_rad(values.get("weather/shafts/shaft_angle",28.0)))
  if strength(values,"weather/waves") > 0.0:
   air.material.set_shader_parameter("wave_shape",Vector3(values.get("weather/waves/wavelength",0.23),
    values.get("weather/waves/displacement",0.007),deg_to_rad(values.get("weather/waves/wave_angle",0.0))))
  if strength(values,"weather/color_pulse") > 0.0:
   for suffix: String in ["tint_a","tint_b"]:
    air.material.set_shader_parameter(suffix,values.get("weather/color_pulse/"+suffix,DEFAULTS[suffix]))
   air.material.set_shader_parameter("pulse_gradient",Vector2(values.get("weather/color_pulse/phase_spread",0.0),
    deg_to_rad(values.get("weather/color_pulse/gradient_angle",0.0))))
  if strength(values, "weather/heat") > 0.0:
   for key: String in [HEAT_A, HEAT_B, PULSE, GRADE]:
    air.material.set_shader_parameter("heat_" + key.get_slice("/", 2), values.get(key, default_value(key)))
  if strength(values, "weather/leaves") > 0.0:
   air.material.set_shader_parameter("leaf_opacity", Vector4(values.get("weather/leaves/center_opacity",1.),
    values.get("weather/leaves/edge_opacity",1.), values.get("weather/leaves/screen_center_opacity",1.),
    values.get("weather/leaves/gust_fade",1.)))
 air.set_storm(strength(values, "weather/thunder"), values.get("weather/thunder/frequency", 1.0),
  values.get("weather/thunder/sparseness", 0.0),values.get("weather/thunder/speed",1.0))
