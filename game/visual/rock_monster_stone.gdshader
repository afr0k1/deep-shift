shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
varying vec3 rock_p;
varying vec3 rock_n;
varying vec3 view_x;
varying vec3 view_y;
varying vec3 view_z;

void vertex() {
	rock_p = VERTEX;
	rock_n = NORMAL;
	view_x = normalize(MODELVIEW_NORMAL_MATRIX[0]);
	view_y = normalize(MODELVIEW_NORMAL_MATRIX[1]);
	view_z = normalize(MODELVIEW_NORMAL_MATRIX[2]);
}

void fragment() {
	// Mapping belongs to each articulated piece, not the mine coordinates.
	vec3 n = normalize(rock_n);
	vec3 w = pow(abs(n),vec3(4.0));
	w /= max(w.x+w.y+w.z,0.001);
	vec3 p = rock_p*4.8;
	vec4 x = texture(relief,p.zy);
	vec4 y = texture(relief,p.xz);
	vec4 z = texture(relief,p.xy);
	vec4 g = x*w.x+y*w.y+z*w.z;
	float band = texture(relief,vec2(rock_p.x*1.6+rock_p.z*.7,rock_p.y*10.0+rock_p.x*2.7)).r;
	float tone = .64 + .53*g.r + .18*band;
	vec3 pigment = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) { pigment = pow(pigment,vec3(2.2)); }
	ALBEDO = pigment * tone * mix(vec3(.86,.78,.70),vec3(1.12,1.02,.91),smoothstep(.2,.8,g.r));
	ROUGHNESS = .87;
	SPECULAR = .21;
	// Very shallow texture relief, keeping the large planes and edges readable.
	vec3 local_bump = vec3(0.,x.b-.5,x.g-.5)*w.x + vec3(y.g-.5,0.,y.b-.5)*w.y + vec3(z.g-.5,z.b-.5,0.)*w.z;
	NORMAL = normalize(NORMAL + (view_x*local_bump.x+view_y*local_bump.y+view_z*local_bump.z)*.18);
}
