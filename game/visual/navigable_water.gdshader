shader_type spatial;
// Direct specular is intentionally disabled: the directional mining light is
// not an object reflected by the river. Simulate only bounded cave reflections.
render_mode cull_back, diffuse_burley, specular_disabled;

// N, E, S, W in tile coordinates; 1 means land, not another water cell.
uniform vec4 shore = vec4(0.0);
// World-space downstream X/Z. Give an entire connected body one heading.
uniform vec2 flow_direction = vec2(0.82,0.42);
uniform float capture_time = -1.0;
uniform float sim_time = -1.0;
// Optional moving craft center (world x/z), followed by forward heading (x/z).
uniform vec4 wake_ship = vec4(0.0);
// Hull-specific stern distance and half propellant-track spacing.
uniform vec2 wake_geometry = vec2(0.64,0.27);
uniform float wake_strength : hint_range(0.0,1.0) = 0.0;
varying vec2 world_xz;
varying vec2 tile_xz;

void vertex() {
	tile_xz = VERTEX.xz;
	world_xz = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

float hash_value(vec2 q) {
	vec3 v = fract(vec3(q.xyx) * vec3(0.1031,0.11369,0.13787));
	v += dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}

// Smooth nonperiodic field with analytical d/dx and d/dz. Larger fields drift
// independently of the fine chop, without a repeating sequence of light strips.
vec3 flow_field(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 s = f*f*(3.0-2.0*f);
	vec2 ds = 6.0*f*(1.0-f);
	float a = hash_value(cell);
	float b = hash_value(cell+vec2(1.0,0.0));
	float c = hash_value(cell+vec2(0.0,1.0));
	float d = hash_value(cell+vec2(1.0,1.0));
	float cross_term = d-b-c+a;
	return vec3(a + (b-a)*s.x + (c-a)*s.y + cross_term*s.x*s.y,
		ds.x*(b-a+cross_term*s.y),ds.y*(c-a+cross_term*s.x));
}

void fragment() {
	vec2 p = world_xz;
	float time = capture_time >= 0.0 ? capture_time : (sim_time >= 0.0 ? sim_time : TIME);
	vec2 downstream = dot(flow_direction,flow_direction)>0.0001 ? normalize(flow_direction) : vec2(0.894427,0.447214);
	vec2 across = vec2(-downstream.y,downstream.x);
	vec2 river = vec2(dot(p,downstream),dot(p,across));

	// Two unbounded world-space fields supply long lateral shear and slowly
	// changing bends. Each lane can move at its own rate, without a tile phase.
	// Bounded displacement avoids accumulating arbitrarily thin stripes in
	// long sessions, while changing the instantaneous speed across the flow.
	float shear = flow_field(vec2(river.y*0.42,time*0.091+14.73)).x-0.5;
	float bend = flow_field(vec2((river.x-time*0.116)*0.43,river.y*0.39)+vec2(4.37,32.14)).x-0.5;
	vec2 current = vec2(river.x, river.y+0.38*bend);
	vec3 large = flow_field((current-vec2(time*0.178+0.69*shear,0.0))*vec2(0.51,1.19)+vec2(7.23,1.42));
	vec3 small = flow_field((current-vec2(time*0.274-0.91*shear,0.12*bend))*vec2(1.33,2.77)+vec2(15.2,68.1));
	vec3 fine = flow_field((current-vec2(time*0.421+1.23*shear,-0.16*bend))*vec2(3.47,6.06)+vec2(41.8,19.5));
	vec2 local_slopes = 0.044*large.yz + 0.037*small.yz + 0.016*fine.yz;
	vec2 slopes = downstream*local_slopes.x + across*local_slopes.y;

	float dist = min(min(mix(2.0,tile_xz.y+0.5,shore.x),mix(2.0,0.5-tile_xz.x,shore.y)),
		min(mix(2.0,0.5-tile_xz.y,shore.z),mix(2.0,tile_xz.x+0.5,shore.w)));
	float waterline = dist + 0.060*(small.x-0.5) + 0.036*(large.x-0.5);
	float shallow = 1.0-smoothstep(0.018,0.53,waterline);
	// Quiet recirculation along the bank, driven by the world field rather
	// than tile UVs. Keep it discontinuous in coverage, like natural lap.
	float eddy = flow_field(p*2.7 + across*0.34*bend - downstream*time*0.082).x;
	float lap = (1.0-smoothstep(0.014,0.063,abs(waterline-0.074))) *
		smoothstep(0.49,0.91,small.x*0.67+eddy*0.33);
	vec3 normal = normalize((VIEW_MATRIX * vec4(normalize(vec3(slopes.x,1.0,slopes.y)),0.0)).xyz);
	vec3 view = normalize(VIEW);
	vec3 reflected = (INV_VIEW_MATRIX * vec4(reflect(-view,normal),0.0)).xyz;
	float fresnel = 0.021+0.979*pow(1.0-clamp(dot(normal,view),0.0,1.0),5.0);

	// Absorbing deep water plus progressively readable sediment under the rim.
	// Only the actual bank proximity is used; this remains opaque in all renderers.
	float sediment = flow_field(p*7.9+slopes*1.9).x;
	float pebble = smoothstep(0.61,0.92,sediment);
	vec3 depth = mix(vec3(0.027,0.076,0.098),vec3(0.051,0.114,0.134),large.x*0.72+small.x*0.28);
	vec3 bank = mix(vec3(0.051,0.098,0.094),vec3(0.101,0.121,0.101),sediment*0.56+pebble*0.42);
	// Low-contrast moving tracers, gated by the broader swell so finer
	// touches drift in and out rather than becoming stripes or a slide.
	float tracer = smoothstep(0.53,0.90,small.x)*smoothstep(0.42,0.84,fine.x)*
		mix(0.40,1.0,large.x);
	float threads = flow_field(vec2((river.x-time*0.365)*2.1,river.y*8.6+0.78*bend)+vec2(23.8,51.9)).x;
	float glints = smoothstep(0.58,0.88,threads)*smoothstep(0.30,0.71,small.x)*(1.0-shallow*0.77);
	vec3 water = mix(depth+vec3(0.019,0.037,0.043)*tracer,bank,shallow*shallow);
	water += vec3(0.021,0.038,0.041)*glints;
	float reflected_cavern = clamp(0.42+0.35*large.x+0.17*small.x+0.13*reflected.z,0.0,1.0);
	vec3 reflection_ink = vec3(0.029,0.052,0.061)*reflected_cavern*(0.44+0.56*fresnel);

	float wake = 0.0;
	if (wake_strength > 0.001) {
		vec2 toward = wake_ship.zw;
		toward *= inversesqrt(max(dot(toward,toward),0.001));
		vec2 at = p - wake_ship.xy;
		float aft = -dot(at,toward) - wake_geometry.x;
		float side = abs(dot(at,vec2(-toward.y,toward.x)));
		float stern = smoothstep(-0.12,0.10,aft)*(1.0-smoothstep(0.72,1.42,aft));
		float spreading = wake_geometry.y + 0.14*max(aft,0.0);
		float track = 1.0-smoothstep(0.018,0.075,abs(side-spreading+0.048*(fine.x-0.5)));
		float wash = (1.0-smoothstep(0.045,0.30,side))*smoothstep(0.36,0.75,fine.x);
		wake = stern*(0.74*track+0.35*wash)*(0.43+0.57*smoothstep(0.31,0.75,fine.x))*wake_strength;
	}
	vec3 shore_glint = vec3(0.052,0.067,0.064)*lap;
	ALBEDO = water + shore_glint + reflection_ink + vec3(0.085,0.135,0.14)*wake;
	EMISSION = water*0.27 + reflection_ink*0.68 + vec3(0.070,0.105,0.105)*wake;
	// Authored display-space palette (Compatibility); Forward+ and Mobile
	// receive linear radiance. Keep the current, shore and wake fields intact.
	if (!OUTPUT_IS_SRGB) {
		ALBEDO = pow(ALBEDO,vec3(2.2));
		EMISSION = pow(EMISSION,vec3(2.2));
	}
	ROUGHNESS = 0.57;
	SPECULAR = 0.0;
	NORMAL = normal;
}
