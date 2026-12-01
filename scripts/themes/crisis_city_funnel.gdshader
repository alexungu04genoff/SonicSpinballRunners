shader_type spatial;
render_mode cull_disabled;
uniform vec4 ash_color : source_color = vec4(.25,.18,.20,1.);
uniform vec4 flame_color : source_color = vec4(.99,.31,.095,1.);
uniform float fire_energy = 1.0;
varying vec3 local_point;

void vertex() {
 local_point = VERTEX;
}

void fragment() {
 float h = clamp(local_point.y, 0., 1.);
 float angle = atan(local_point.z, local_point.x - .54*h*h);
 float spiral = sin(angle*2.0 - h*17.0 + .55*sin(angle*3.0+h*7.0));
 float flame = smoothstep(.30,.88,spiral)*(1.-smoothstep(.59,.98,h));
 float core = smoothstep(.84,.99,spiral)*(1.-smoothstep(.18,.72,h));
 ALBEDO = mix(ash_color.rgb,flame_color.rgb,flame*.78);
 EMISSION = flame_color.rgb * (flame*.80+core*1.35)*fire_energy;
 ROUGHNESS = .97;
}
