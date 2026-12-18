extends "res://scripts/themes/theme_definition.gd"
## Binds the approved orbital study to the existing Act surfaces.
const ART := "res://assets/textures/space_colony_ark/"
const Decor := preload("res://scripts/decor/space_colony_ark_decor.gd")
const SKY_SHADER := """
shader_type sky;
uniform sampler2D panorama : source_color, filter_linear, repeat_disable;
uniform vec4 panorama_tint : source_color = vec4(1.0);
uniform vec4 panorama_region = vec4(0.04,0.36,0.63,0.64);
void sky() {
 vec2 uv = panorama_region.xy + SCREEN_UV * panorama_region.zw;
 COLOR = texture(panorama, uv).rgb * panorama_tint.rgb;
}
"""
const LENS_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D surface : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 repeats = vec2(1.0);
uniform bool amber_glass = true;
uniform float emission_scale = 1.0;
uniform vec4 lamp_color : source_color = vec4(1.0);
uniform vec4 authored_lamp : source_color = vec4(1.0);
void fragment() {
 vec3 c = texture(surface, UV * repeats).rgb;
 float aperture = amber_glass ? smoothstep(0.29,0.48,c.r-c.b) : smoothstep(0.32,0.48,c.b-c.r)*smoothstep(0.46,0.62,c.g);
 float replacement = smoothstep(0.0,0.16,distance(lamp_color.rgb,authored_lamp.rgb));
 vec3 lamp = mix(c, lamp_color.rgb * max(c.r,max(c.g,c.b)), replacement);
 ALBEDO = mix(c,lamp,aperture);
 ROUGHNESS = 0.79;
 EMISSION = lamp * aperture * 0.86 * emission_scale;
}
"""
var _ramp: ShaderMaterial
var _guide: ShaderMaterial
var _support: StandardMaterial3D
var _sky := Sky.new()

func _init() -> void:
 theme_id = "space_colony_ark"
 display_name = "Space Colony ARK"
 edge_trim_color = Color("658294")
 floor_material = deck("1A", Vector2(2.6, 2.6))
 top_material = deck("5A", Vector2(1.6, 1.6))
 floor_border_width = 6.0
 top_border_width = 3.5
 floor_border_material = ShaderMaterial.new()
 floor_border_material.shader = preload("res://scripts/themes/terrain_border.gdshader")
 floor_border_material.set_shader_parameter("border_texture", load(ART + "2A.png"))
 side_material = ShaderMaterial.new()
 side_material.shader = preload("res://scripts/themes/terrain_facade.gdshader")
 side_material.set_shader_parameter("surface_texture", load(ART + "3A.png"))
 side_material.set_shader_parameter("repeat_size", Vector2(1.8, 0.85))
 side_material.set_shader_parameter("fringe_texture", load(ART + "4A.png"))
 side_material.set_shader_parameter("show_fringe", true)
 cliff_material = side_material.duplicate()
 cliff_material.set_shader_parameter("show_fringe", false)
 top_border_material = lens("6A", true)
 _ramp = deck("7B", Vector2(1.0,1.5))
 _ramp.set_shader_parameter("world_mapping", false)
 _ramp.set_meta("surface_distance_uv", true)
 _guide = lens("8B", false)
 _guide.set_meta("route_strip_uv", true)
 _support = material(Color("495166"))
 var panorama := _shader_material(SKY_SHADER)
 panorama.set_shader_parameter("panorama", load(ART + "11B.png"))
 panorama.set_shader_parameter("panorama_tint", Color.WHITE)
 Atmosphere.tag(panorama, "panorama_tint", "orbital_sky", "tint", {"shader":true})
 _sky.sky_material = panorama
 _sky.radiance_size = Sky.RADIANCE_SIZE_32

func deck(id: String, repeat_size: Vector2) -> ShaderMaterial:
 var result := ShaderMaterial.new()
 result.shader = preload("res://scripts/themes/texture_surface.gdshader")
 result.set_shader_parameter("surface_texture", load(ART + id + ".png"))
 result.set_shader_parameter("repeat_size", repeat_size)
 result.set_shader_parameter("texture_tint", Color.WHITE)
 Atmosphere.tag(result, "texture_tint", "deck_alloy", "tint", {"shader":true})
 return result

func lens(id: String, amber: bool) -> ShaderMaterial:
 var result := _shader_material(LENS_SHADER)
 result.set_shader_parameter("surface", load(ART + id + ".png"))
 result.set_shader_parameter("amber_glass", amber)
 result.set_shader_parameter("emission_scale", 1.0)
 # Matching the authored swatch preserves the color variation inside each lens.
 var authored := Color("ffb84a") if amber else Color("55dcf6")
 result.set_shader_parameter("authored_lamp", authored)
 result.set_shader_parameter("lamp_color", authored)
 Atmosphere.tag(result, "lamp_color", "warning_light" if amber else "guide_light", "direct", {"shader":true})
 return result

func build_background(p: Node3D) -> void:
 # Leave the Earth and the playable lane clear between two offset orbits.
 var decor := Decor.new(top_border_material, _guide)
 var bounds: Rect2 = p.table_bounds
 var center: Vector3 = p.map_point(bounds.get_center())
 var bays := maxi(4, ceili(bounds.size.y * p.SCALE / 17.0))
 for side: int in [-1, 1]:
  for i in range(-bays, bays + 1):
   var far := posmod(i, 3) != (1 if side > 0 else 0)
   var satellite := decor.model("survey_satellite")
   satellite.position = center + Vector3(side * (7.2 if far else 5.55), -5.65 if far else -3.8, i * 8.5 + side * 2.0)
   satellite.rotation = Vector3(.26, side * (.47 + .33 * sin(i * 1.26)), side * .23)
   satellite.scale = Vector3.ONE * (.57 if far else 1.0)
   if not far:
    satellite.set_meta("theme_motion", {"kind":"sway", "candidate":"C", "axis":Vector3.RIGHT,
     "amplitude":.14, "period":16.0, "phase":i * .84})
   p.scenery_root.add_child(satellite)

func create_decor(_presentation: Node3D) -> RefCounted:
 return Decor.new(top_border_material, _guide)

func ramp_materials() -> Dictionary:
 return {"deck":_ramp, "edge":_guide, "border":_guide, "fascia":_guide, "support":_support, "accent":_guide}

func configure_environment(p: Node3D) -> void:
 var env: Environment = p._world_environment.environment
 env.background_mode = Environment.BG_SKY
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 env.sky = _sky
