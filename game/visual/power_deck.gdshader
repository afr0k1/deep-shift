shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
varying vec3 world_p;

void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
}

void fragment() {
	vec3 paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	vec2 sample_point = world_p.xz;
	float coarse = texture(strata, sample_point*.68).r;
	float grain = texture(strata, sample_point*2.35 + vec2(.43, .23)).a;
	float wear = .85 + coarse*.23 + grain*.14;
	ALBEDO = paint*wear;
	// Ground grain is color only; no fine normals or specular shimmer.
	ROUGHNESS = .92;
	SPECULAR = .16;
	EMISSION = paint*COLOR.a;
}
