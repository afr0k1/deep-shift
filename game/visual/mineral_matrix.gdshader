shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Dense rock, thin sulfide-bearing bands and pitted fracture faces.
// In mesh space so the grain follows a specimen between floor and hand.
uniform vec4 matrix_tone : source_color = vec4(.30,.30,.29,1.0);
uniform vec4 inclusion_tone : source_color = vec4(.70,.40,.22,1.0);
varying vec3 sample_point;
void vertex() { sample_point = VERTEX; }

float mineral_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 u = smoothstep(vec3(0.0),vec3(1.0),fract(p));
	vec4 k = vec4(0.,1.,67.,68.) + dot(i,vec3(1.,67.,149.));
	vec4 a = fract(sin(k*17.213)*7183.92);
	vec4 b = fract(sin((k+149.)*17.213)*7183.92);
	vec4 c = mix(a,b,u.z);
	return mix(mix(c.x,c.y,u.x),mix(c.z,c.w,u.x),u.y);
}
void fragment() {
	vec3 p = sample_point * 17.0;
	float coarse = mineral_noise(p);
	float grit = mineral_noise(p*5.9+vec3(11.9,8.2,17.4));
	float breakage = mineral_noise(p*10.0+vec3(3.2));
	float layer = sin(dot(p,vec3(.85,2.50,.48)) + 2.45*coarse);
	float mineral_band = (1.0-smoothstep(.04,.31,abs(layer)))*smoothstep(.34,.61,coarse);
	float flakes = smoothstep(.67,.89,grit)*mineral_band;
	float oxide = mineral_band*smoothstep(.27,.64,grit)*.58;
	vec3 stone = matrix_tone.rgb * mix(.65,1.24,coarse*.61+grit*.39);
	stone *= mix(.82,1.0,smoothstep(.15,.43,breakage));
	ALBEDO = mix(stone,inclusion_tone.rgb*mix(.56,1.15,grit),clamp(oxide+flakes*.73,0.0,1.0));
	EMISSION = inclusion_tone.rgb * flakes*.09;
	METALLIC = mix(.09,.74,flakes);
	ROUGHNESS = mix(.87,.41,flakes);
	SPECULAR = .32;
}
