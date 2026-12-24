shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
// Second pass over the real assembly surfaces; ordinary depth testing keeps
// rock and workers in front. No inflated hull, sampled scene colour, or TIME.
uniform float field_strength : hint_range(0.0,1.0) = 0.0;

void fragment() {
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0),1.6);
	ALBEDO = mix(vec3(0.13,0.64,1.0),vec3(0.82,0.96,1.0),0.21+0.79*rim);
	ALPHA = field_strength*(0.62+0.33*rim);
}
