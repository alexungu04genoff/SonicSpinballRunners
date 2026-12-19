shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/atmosphere/hue.gdshaderinc"
#include "res://scripts/themes/rooftop_normal.gdshaderinc"

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D inlays : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool has_inlays = false;
uniform int chart = 0;
uniform vec2 period = vec2(1.);
// Identical source and destination swatches preserve every authored texel.
uniform vec4 source_swatch : source_color = vec4(1.);
uniform vec4 surface_swatch : source_color = vec4(1.);
varying vec3 world_position;
varying vec3 world_normal;
void vertex() {
 world_position = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
 world_normal = normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
 vec2 uv=UV/period;
 if(chart==0){uv=world_position.xz/period;}
 if(chart==2){uv=vec2(UV.x,-UV.y)/period;}
 if(chart==3){uv=vec2(UV2.x,UV.y/period.y);}
 vec3 color=texture(albedo_texture,uv).rgb;
 vec3 n=NORMAL;
 if(chart==4){
  // Consolidated exterior faces can come from several meshes and have no common UV.
  vec2 x=vec2(world_position.z,-world_position.y)/period;
  vec2 z=vec2(world_position.x,-world_position.y)/period;
  float blend=smoothstep(.32,.68,abs(world_normal.x));
  color=mix(texture(albedo_texture,z).rgb,texture(albedo_texture,x).rgb,blend);
  NORMAL=normalize(mix(relief(VERTEX,n,z,z),relief(VERTEX,n,x,x),blend));
 } else {
  NORMAL=relief(VERTEX,n,uv,uv);
 }
 color*=surface_swatch.rgb/max(source_swatch.rgb,vec3(.001));
 // Cool the basalt fissures against the sunlit edges and orange machinery.
 if (chart == 0) color *= mix(vec3(.73,.85,1.06),vec3(1.,.96,.89),smoothstep(.055,.20,color.g));
 ALBEDO=atmosphere_shift(color);
 vec3 response=has_inlays ? texture(inlays,uv).rgb : vec3(.87,.015,0.);
 ROUGHNESS=response.r;
 METALLIC=response.g;
 SPECULAR=.27;
 EMISSION=color*response.b;
}
