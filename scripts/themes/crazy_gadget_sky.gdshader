shader_type sky;
uniform vec4 orbital_haze : source_color = vec4(0.19, 0.28, 0.44, 1.0);
uniform vec4 limb_color : source_color = vec4(0.45, 0.77, 0.9, 1.0);

float star(vec2 uv, float scale) {
	vec2 p = uv * scale;
	vec2 i = floor(p);
	float n = fract(sin(dot(mod(i, vec2(scale, scale)), vec2(23.17, 91.25))) * 641.89);
	float spot = 1.0 - smoothstep(0.03, 0.17, length(fract(p) - vec2(.24 + .48*n, .26 + .40*fract(n*12.7))));
	return step(.94, n) * spot * (.23 + n*.38);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 planet = normalize(vec3(-.69, -.87, -.28));
	float limb = dot(d, planet) - .924;
	vec3 space = mix(vec3(.006,.009,.023), orbital_haze.rgb*.38, .28+.52*pow(1.0-abs(d.y),2.0));
	space += vec3(.73,.85,1.0) * (star(SKY_COORDS,190.0) + star(SKY_COORDS+vec2(.17,.28),89.0));
	float bands = sin(d.x*27.0 + d.z*31.0 + 2.4*sin(d.x*16.0-d.z*9.0));
	vec3 ocean = mix(vec3(.025,.075,.15),orbital_haze.rgb*1.35,.35+.32*bands);
	ocean += vec3(.09,.13,.16)*smoothstep(.62,1.0,bands)*smoothstep(-.3,.5,sin(d.z*38.0));
	COLOR = mix(space,ocean,smoothstep(-.002,.003,limb)) + limb_color.rgb*.65*exp(-abs(limb)*167.0);
}
