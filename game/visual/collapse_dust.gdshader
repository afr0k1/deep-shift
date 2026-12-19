shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float density = 0.0;
uniform float motion_time = -1.0;
uniform vec3 tint : source_color = vec3(0.45,0.40,0.33);

float seed(vec2 p) { return fract(sin(dot(p,vec2(123.4,277.8)))*43758.5453); }
float noise(vec2 p) {
	vec2 g = floor(p);
	vec2 z = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(seed(g),seed(g+vec2(1.0,0.0)),z.x),mix(seed(g+vec2(0.0,1.0)),seed(g+vec2(1.0,1.0)),z.x),z.y);
}

void fragment() {
	vec2 p = UV - 0.5;
	float clock = motion_time >= 0.0 ? motion_time : TIME;
	float n = noise(UV*7.0 + vec2(clock*0.19,-clock*0.23));
	float e = 1.0-smoothstep(0.06,0.52,length(p*vec2(1.0,1.22))+(n-0.5)*0.20);
	ALBEDO = tint * mix(0.66,1.15,n);
	ALPHA = e*density*(0.39+0.61*noise(UV*12.0+clock*0.14));
}
