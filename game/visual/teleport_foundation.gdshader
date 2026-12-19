shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 concrete : source_color = vec3(.51, .49, .46);
uniform vec3 chipped : source_color = vec3(.68, .68, .64);
varying vec3 deck_p;
varying vec3 deck_normal;

void vertex() {
	deck_p = VERTEX;
	deck_normal = NORMAL;
}

float seam(vec2 uv, vec2 a, vec2 b, float width, float feather) {
	vec2 v = b-a;
	float u = clamp(dot(uv-a,v)/dot(v,v), 0.0, 1.0);
	return 1.0-smoothstep(width,width+feather,length(uv-a-v*u));
}

void fragment() {
	vec2 p = deck_p.xz;
	vec4 grit = texture(grain,p*1.95+vec2(.13,.41));
	float feather = clamp(length(fwidth(p))*.7, .004, .028);
	// A few irregular chips along the apron, rather than a repeating edge pattern.
	float scars = max(seam(p,vec2(-.39,.26),vec2(-.26,.28),.012,feather),
		seam(p,vec2(-.26,.28),vec2(-.20,.38),.009,feather));
	scars = max(scars,seam(p,vec2(-.27,.28),vec2(-.30,.35),.006,feather));
	scars = max(scars,seam(p,vec2(.39,-.29),vec2(.33,-.25),.013,feather));
	scars = max(scars,seam(p,vec2(.33,-.25),vec2(.36,-.14),.008,feather));
	scars = max(scars,seam(p,vec2(.07,-.38),vec2(-.02,-.35),.008,feather));
	scars *= smoothstep(.57,.98,deck_normal.y) * (.48+.37*grit.b);
	ALBEDO = mix(concrete*(.86+.25*grit.r),chipped,scars);
	ROUGHNESS = .91;
	SPECULAR = .22;
}
