shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Opaque faceted ice: clear-looking slabs, cloudy white fractures and blue
// inner shadow without alpha sorting artifacts in Compatibility.
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
varying vec3 intact_ice;
varying vec3 ice_n;
void vertex() {
	intact_ice = VERTEX;
	ice_n = NORMAL;
}

void fragment() {
	vec3 v = intact_ice;
	vec3 n = normalize(ice_n);
	vec3 w = pow(abs(n),vec3(4.));
	w /= max(w.x+w.y+w.z,.001);
	vec3 p = v*3.1;
	vec4 g = texture(relief,p.zy)*w.x + texture(relief,p.xz)*w.y + texture(relief,p.xy)*w.z;
	float bands = texture(relief,vec2(v.x*2.5+v.z*1.6,v.y*8.9-v.x*2.7)).r;
	float cloud = smoothstep(.3,.72,.72*g.a+.28*bands);
	float fracture = smoothstep(.94,1.,sin(52.*(v.y-.44*v.x+.29*v.z)+5.*g.r))*smoothstep(.38,.67,g.a)*.22;
	float edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 tint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) { tint = pow(tint, vec3(2.2)); }
	ALBEDO = mix(tint*vec3(.60,.78,.96),tint*1.04+vec3(.06,.08,.10),clamp(cloud+fracture,0.,1.));
	ALBEDO += vec3(.09,.14,.18)*edge;
	ROUGHNESS = mix(.23,.64,cloud);
	SPECULAR = .54;
	EMISSION = tint*(.06+.10*cloud)+vec3(.018,.038,.06)*edge;
}
