shader_type spatial;
render_mode diffuse_burley;
uniform vec4 paint : source_color = vec4(0.1, 0.3, 0.8, 1.0);
uniform float metal = 0.0;
uniform float signal_energy = 0.0;
uniform sampler2D surface_art : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float art_strength = 0.0;
void fragment() {
 // Fine moulded stipple remains neutral so every surface can be recoloured.
 vec2 cell = fract(UV * 64.0) - 0.5;
 float grain = smoothstep(0.12, 0.32, length(cell));
 float detail = 1.0 - smoothstep(0.15, 0.65, max(fwidth(UV.x), fwidth(UV.y)) * 64.0);
 grain = mix(0.75, grain, detail);
 vec3 artwork = mix(vec3(1.0), texture(surface_art,UV).rgb, art_strength);
 ALBEDO = paint.rgb * mix(0.94, 1.0, grain) * artwork;
 ROUGHNESS = mix(0.32, 0.4, grain);
 METALLIC = metal;
 EMISSION = ALBEDO * signal_energy;
}
