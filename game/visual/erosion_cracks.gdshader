shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// This decal is drawn above exposed rock, but below the tops of road panels.
uniform float erosion_clock = 0.0;
uniform float progress : hint_range(0.0,1.0) = 0.0;
uniform vec4 hot_edges = vec4(0.0); // N, E, S, W in tile coordinates.
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

vec2 grain_seed(vec2 cell) {
	return fract(sin(vec2(dot(cell,vec2(127.1,311.7)),dot(cell,vec2(269.5,183.3))))*43758.5453);
}

void fragment() {
	vec2 at = world_xz * vec2(3.5,4.1);
	vec2 grid = floor(at);
	vec2 f = fract(at);
	float first = 8.0;
	float second = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 off = vec2(float(x),float(y));
			vec2 d = off + 0.15 + grain_seed(grid+off)*0.7 - f;
			float len_sq = dot(d,d);
			if (len_sq < first) {
				second = first;
				first = len_sq;
			} else {
				second = min(second,len_sq);
			}
		}
	}
	float crack_distance = sqrt(second)-sqrt(first);
	float from_heat = min(min(mix(2.0,UV.y,hot_edges.x),mix(2.0,1.0-UV.x,hot_edges.y)),
		min(mix(2.0,1.0-UV.y,hot_edges.z),mix(2.0,UV.x,hot_edges.w)));
	if (dot(hot_edges,vec4(1.0)) < 0.5) from_heat = length(UV-0.5)*1.5;
	float frontier = 0.27 + progress*0.94;
	float noise = sin(world_xz.x*11.7 + world_xz.y*7.6)*0.046;
	float reach = 1.0-smoothstep(frontier-0.17,frontier,from_heat+noise);
	// The slag opens along a small number of ground-scale faults. Thin Voronoi
	// hairlines alone disappeared at the tactical camera; no tile-shaped border.
	vec2 fault_grid = world_xz * vec2(.93,1.31);
	float fault_phase = fault_grid.x + .55*fault_grid.y + .15*sin(fault_grid.y*4.8)
		+ .047*sin(world_xz.x*11.+world_xz.y*7.);
	float fault = abs(fract(fault_phase)-.5);
	float ramp = smoothstep(.10,.82,progress);
	float width = mix(.016,.11,ramp);
	float aa = clamp(fwidth(fault),.008,.065);
	float core = (1.-smoothstep(width*.18,width*.68+aa,fault))*reach;
	float lip = (1.-smoothstep(width*.68,width*1.65+aa,fault))*reach;
	float split = (1.-smoothstep(.012,.065+.035*ramp,crack_distance))*reach
		*(1.-smoothstep(.07,.27+progress*.15,fault));
	float ash = reach*(1.-smoothstep(.08,.31+.11*ramp,fault))*.55;
	float late = smoothstep(.53,1.,progress);
	float pulse = .96+.04*sin(erosion_clock*2.7+world_xz.y);
	vec3 clay=vec3(.11,.043,.027);
	vec3 rim=vec3(.48,.094,.021);
	vec3 hot=mix(vec3(.94,.24,.055),vec3(1.,.51,.12),late);
	ALBEDO=mix(mix(clay,rim,lip),hot,max(core,split*.57))*pulse;
	ALPHA=clamp(ash*.70+lip*.48+core*.87+split*.39,0.,.97)*mix(.36,1.,ramp);
}
