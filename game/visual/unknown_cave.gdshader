shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Opaque, generic stone silhouettes. This shader never receives hidden tile data.
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform bool surveyed_crown = false;
uniform bool frozen_transition = false;
uniform bool eroded_transition = false;
varying vec3 world_p;
varying vec3 world_n;

void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	world_n = (MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(world_n);
	vec2 field = world_p.xz*0.34+world_p.y*vec2(0.47,0.31);
	vec3 grain = texture(strata,field).rgb;
	vec3 flecks = texture(strata,field*3.9 + vec2(.15,.43)).rgb;
	float pocket = texture(strata,world_p.xz*0.095 + world_p.y*0.16).r;
	float top = max(0.0,n.y);
	float soot = (0.36+0.58*grain.r)*(0.58+0.42*pocket)*(0.74+0.26*top);
	float chips = smoothstep(0.35,0.79,flecks.r);
	vec3 smoke_stone = mix(vec3(0.062,0.059,0.052),vec3(0.139,0.132,0.117),0.38*top+0.28*pocket+0.26*chips);
	ALBEDO = smoke_stone*soot;
	EMISSION = smoke_stone*mix(0.52,0.23,top)*soot;
	// Read only nearby cut faces in a steep overview. Low views and
	// distant crowns stay dark; never sample mission or fog state here.
	float pitch = INV_VIEW_MATRIX[2].y;
	float eye_height = CAMERA_POSITION_WORLD.y;
	float overview = smoothstep(0.43,0.56,pitch)*smoothstep(2.35,3.9,eye_height);
	float depth = distance(world_p,CAMERA_POSITION_WORLD);
	float nearness = 1.0-smoothstep(6.5,16.0,depth);
	float face = 1.0-smoothstep(0.24,0.83,abs(n.y));
	float mottled = .28+.44*grain.r+.28*chips;
	vec3 dry_relief = vec3(.057,.061,.064)*mottled;
	float near_crown = smoothstep(.60,.90,n.y)*smoothstep(.63,.73,pitch)*(1.-smoothstep(6.4,7.8,depth));
	EMISSION += dry_relief * overview * (nearness * face + near_crown*.65);
	if (surveyed_crown) {
		// Near render-only bedrock; protect the distant and eye-view darkness.
		float focus_depth = (eye_height - 1.5) / max(pitch,0.43);
		float close_rock = overview * (1.0-smoothstep(-1.5,15.0,depth-focus_depth));
		float striation = .48+.34*grain.r+.12*chips;
		EMISSION += vec3(.083,.090,.098)*striation*close_rock;
		ALBEDO += vec3(.026,.028,.033)*striation*close_rock;
	}
	if (frozen_transition) {
		// Dark slate, not illuminated ice. Use only a short camera-range
		// fade so fog in the distance or at shoulder/eye heights is unchanged.
		float close_rock = overview * (1.0-smoothstep(14.5,24.0,depth))*(1.0-smoothstep(14.5,17.5,eye_height));
		float striation = .35+.47*grain.r+.18*chips;
		EMISSION += vec3(.080,.093,.108)*striation*close_rock;
		ALBEDO += vec3(.014,.019,.027)*striation*close_rock;
	}
	if (eroded_transition) {
		// Dark ash-coloured stone in near overview only, not a second ridge.
		float close_rock = overview * (1.0-smoothstep(16.0,27.0,depth))*(1.0-smoothstep(11.9,14.4,eye_height));
		float striation = .35+.47*grain.r+.18*chips;
		EMISSION += vec3(.080,.074,.066)*striation*close_rock;
		ALBEDO += vec3(.018,.014,.011)*striation*close_rock;
	}
	if (UV2.x > .5) {
		// Local sealed survey cap: damp shale on the shoulder and a cool
		// waterline around the foot. The same shading applies above all contents.
		float tide = smoothstep(.05,.70,UV2.y);
		vec3 wet = mix(vec3(.029,.073,.079),vec3(.25,.25,.216),tide);
		float bedding = .82+.21*grain.r+.12*chips;
		ALBEDO = wet*bedding;
		EMISSION = wet*bedding*mix(.40,.16,tide);
	}
	// Artist colors/gains above are in display space, as in Compatibility.
	// Forward+ takes linear radiance, including the capped self-light.
	if (!OUTPUT_IS_SRGB) {
		ALBEDO = pow(ALBEDO,vec3(2.2));
		EMISSION = pow(EMISSION,vec3(2.2));
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	vec3 relief = vec3(flecks.g-0.5,0.0,flecks.b-0.5)*0.27;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n+relief),0.0)).xyz);
}
