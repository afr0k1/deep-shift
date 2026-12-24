shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform float thermal_stress : hint_range(0.0,1.0) = 0.0;
uniform vec4 thermal_edges = vec4(0.0); // N, E, S, W in tile coordinates.
varying vec3 world_p;
varying vec2 deck_xz;

void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	deck_xz = VERTEX.xz;
}

void fragment() {
	vec3 paint = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	vec2 sample_point = world_p.xz;
	float coarse = texture(strata, sample_point*.68).r;
	float grain = texture(strata, sample_point*2.35 + vec2(.43, .23)).a;
	float wear = .85 + coarse*.23 + grain*.14;
	float distance_to_heat = min(min(mix(2.0,deck_xz.y+0.5,thermal_edges.x),mix(2.0,0.5-deck_xz.x,thermal_edges.y)),
		min(mix(2.0,0.5-deck_xz.y,thermal_edges.z),mix(2.0,deck_xz.x+0.5,thermal_edges.w)));
	float heat = smoothstep(0.18,1.0,thermal_stress);
	float stagger = sin(deck_xz.x*28.0+deck_xz.y*21.0)*0.024;
	float reach = heat*(1.0-smoothstep(0.026,0.093+heat*0.24,distance_to_heat+stagger));
	float rim = reach*(1.0-smoothstep(0.025,0.13,distance_to_heat));
	vec3 scorching = vec3(0.37,0.105,0.029) * (0.72+grain*0.32);
	ALBEDO = mix(paint*wear,scorching,reach*0.87);
	// Ground grain is color only; no fine normals or specular shimmer.
	ROUGHNESS = .92;
	SPECULAR = .16;
	EMISSION = paint*COLOR.a*(1.0-reach*0.86) + vec3(1.0,0.22,0.028)*rim*0.66;
}
