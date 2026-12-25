shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

varying vec3 form;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform float draining : hint_range(0.0, 1.0) = 0.0;
uniform float sim_time = 0.0;

void vertex() {
	form = VERTEX;
}

void fragment() {
	vec3 v = form;
	vec4 grain = texture(relief,vec2(v.z*.8+v.x*.67,v.y*.82+v.x*.45)*2.5);
	float ridge = .5+.5*sin(v.z*47. + abs(v.x)*13. + grain.a*2.35);
	float pigment = smoothstep(.34,.67,grain.a);
	float mantle = smoothstep(.10,.31,v.y);
	float fres = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 skin = COLOR.rgb;
	if(!OUTPUT_IS_SRGB) { skin = pow(skin,vec3(2.2)); }
	ALBEDO = skin*(.71+.28*ridge+.30*pigment) + vec3(.035,.031,.073)*mantle;
	ALBEDO += vec3(.10,.065,.19)*fres;
	ROUGHNESS = .25+.16*pigment+.16*ridge;
	SPECULAR = .54;
	EMISSION = vec3(.12,.06,.22)*fres*.45 + vec3(.55,.20,.82)*draining*(.54+.46*sin(sim_time*13.4-16.*v.z))*COLOR.a;
}
