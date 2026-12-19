shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

// Own faceted ice: frost builds at the rim and small stress lines become
// visible as it thaws. No texture or mesh from the retail game.
uniform float thaw : hint_range(0.0,1.0) = 0.0;
uniform float opacity : hint_range(0.0,1.0) = 1.0;
varying vec3 local_point;
void vertex() {
	local_point = VERTEX;
}
void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	vec3 p = local_point;
	float edge = smoothstep(0.34,0.54,max(abs(p.x),abs(p.z)));
	float frost = clamp(0.15+edge*0.36+rim*0.53,0.0,1.0);
	// Broken diagonal fault lines, distinct from the main facet boundaries.
	float vein = abs(sin(17.0*p.y + 9.0*p.x - 4.0*p.z + sin(p.y*11.0)*0.45));
	float branch = abs(sin(22.0*p.x + 14.0*p.z - 7.0*p.y));
	float cracks = (1.0-smoothstep(0.025,0.11,min(vein,branch+0.035)))*smoothstep(0.08,0.65,thaw);
	ALBEDO = mix(vec3(0.15,0.55,0.78),vec3(0.78,0.94,1.0),clamp(frost+cracks*0.75,0.0,1.0));
	ROUGHNESS = mix(0.13,0.49,frost);
	METALLIC = 0.06;
	EMISSION = vec3(0.015,0.062,0.09)*(frost+cracks);
	ALPHA = clamp((0.23+frost*0.53+cracks*0.44)*opacity,0.0,0.85);
}
