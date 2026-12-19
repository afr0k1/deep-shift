shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// A transient surface light, never a proxy visibility mask. Only actual newly known floor has mesh.
uniform float elapsed = 0.0;
varying vec2 world_xz;
varying vec4 cave_edges;
varying float arrival;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
	cave_edges = COLOR;
	arrival = UV2.x;
}

void fragment() {
	float t = elapsed - arrival;
	float front = smoothstep(-0.09,0.060,t)*(1.0-smoothstep(0.10,0.36,t));
	float afterglow = smoothstep(0.0,0.14,t)*(1.0-smoothstep(0.36,0.61,t));
	float margin = min(min(mix(1.0,UV.y,cave_edges.x),mix(1.0,1.0-UV.x,cave_edges.y)),
		min(mix(1.0,1.0-UV.y,cave_edges.z),mix(1.0,UV.x,cave_edges.w)));
	float fringe = 1.0-smoothstep(0.028,0.25,margin);
	float ripple = sin(world_xz.x*11.0+world_xz.y*6.7)*sin(world_xz.y*10.1-world_xz.x*5.1);
	float delayed_tint = 1.0-smoothstep(-0.13,0.04,t);
	float light_amount = clamp(front+afterglow*0.40,0.0,1.0);
	vec3 torch = mix(vec3(0.66,0.49,0.26),vec3(1.0,0.82,0.45),fringe*0.62+front*0.31);
	ALBEDO = mix(vec3(0.031,0.041,0.049),torch,light_amount);
	ALPHA = clamp(light_amount*(0.24+fringe*0.39+0.03*ripple)+delayed_tint*0.17,0.0,0.67);
}
