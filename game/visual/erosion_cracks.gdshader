shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// This decal is drawn above exposed rock, but below the tops of road panels.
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
	float width = mix(0.007,0.12,pow(progress,1.85));
	float core = (1.0-smoothstep(width*0.33,width*0.7+0.009,crack_distance))*reach;
	float rim = (1.0-smoothstep(width*0.71,width+0.066,crack_distance))*reach;
	float late = smoothstep(0.58,1.0,progress);
	float pulse = 0.82 + 0.18*sin(TIME*9.0+world_xz.x*1.25);
	float border_dist = min(min(UV.x,1.0-UV.x),min(UV.y,1.0-UV.y));
	float border = (1.0-smoothstep(0.012,0.052,border_dist))*late*reach;
	vec3 red = vec3(0.43,0.06,0.008);
	vec3 orange = vec3(1.0,0.33,0.013);
	vec3 hot = vec3(1.0,0.74,0.26);
	ALBEDO = mix(red, mix(orange,hot,late*0.82), max(core,border*0.68)) * pulse;
	ALPHA = clamp((core*0.87 + rim*0.38 + border*0.53)*mix(0.23,1.0,progress),0.0,0.98);
}
