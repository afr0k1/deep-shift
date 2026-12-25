shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// N, E, S, W in tile coordinates; 1 means a cooled shoreline.
// The current and rate are defined in world X/Z and tiles per second.
uniform vec4 shore = vec4(0.0);
uniform vec2 flow_direction = vec2(0.82,0.57);
uniform float capture_time = -1.0;
uniform float sim_time = -1.0;
uniform float flow_speed : hint_range(0.0,2.0) = 0.21;
uniform float time_offset = 0.0;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform sampler2D raft_data : repeat_enable, filter_linear_mipmap;
varying vec2 world_xz;
varying vec2 tile_xz;

void vertex() {
	tile_xz = VERTEX.xz;
	world_xz = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

void fragment() {
	vec2 current = flow_direction;
	if (dot(current,current) < .001) { current = vec2(.82,.57); }
	current = normalize(current);
	vec2 lateral = vec2(-current.y,current.x);
	vec2 p = vec2(dot(world_xz,lateral),dot(world_xz,current));
	float time = (capture_time >= 0.0 ? capture_time : (sim_time >= 0.0 ? sim_time : TIME)) + time_offset;
	// Follow the upstream source of the material at this world position.
	// Large floating crust islands are a little slower than the liquid below.
	vec2 sample_rock = p - vec2(0.,max(flow_speed,0.)*time*.69);
	vec2 sample_liquid = p - vec2(0.,max(flow_speed,0.)*time);
	vec4 swirl = texture(strata,sample_liquid*vec2(.31,.16)+vec2(.12,.79));
	vec4 turn = texture(strata,sample_liquid*vec2(.83,.23)+vec2(.59,.15));
	vec2 fold = vec2((swirl.a-.5)*.49+(turn.r-.5)*.30,(swirl.r-.5)*.96);
	vec2 liquid = sample_liquid + fold;
	vec2 crust = sample_rock + fold*vec2(.78,.5);
	vec4 broad = texture(strata,crust*vec2(.89,.30)+vec2(.36,.44));
	vec4 blocks = texture(strata,(crust+vec2(.25*broad.r,-.64*broad.a))*vec2(1.69,.55)+vec2(.21,.57));
	vec4 grain = texture(strata,crust*vec2(3.41,1.82)+vec2(.82,.16));
	vec4 pale = texture(strata,liquid*vec2(1.53,.39)+vec2(.10,.51));
	vec4 ropes = texture(strata,liquid*vec2(3.64,.72)+vec2(.67,.21));
	vec4 twigs = texture(strata,(liquid+vec2(.36*pale.r,-.44*pale.a))*vec2(6.77,1.39)+vec2(.15,.80));

	// Broken immobile bank mixed into the moving surface close to dry rock.
	// No use of local tile coordinates in the flow itself.
	float bank_distance = min(min(mix(1.,tile_xz.y+.5,shore.x),mix(1.,.5-tile_xz.x,shore.y)),
		min(mix(1.,.5-tile_xz.y,shore.z),mix(1.,tile_xz.x+.5,shore.w)));
	float bank_silt = texture(strata,world_xz*.91+vec2(.14,.37)).r - .50;
	float bank = 1.-smoothstep(.007,.124,bank_distance+bank_silt*.119);
	// Broken sheets hold their shape while the hotter material leaks between
	// them. Coordinates are shared across adjacent cells, and the irregular
	// seeded field is baked: no Voronoi neighbourhood loop on the game GPU.
	vec2 plate_uv = mat2(vec2(.95,.31),vec2(-.31,.95)) *
		(crust*vec2(.31,.22)) + vec2(.37,.13);
	vec4 plate = texture(raft_data,plate_uv);
	float vent = smoothstep(.40,.69,.64*pale.r+.25*ropes.r+.18*pale.a);
	float skin = smoothstep(.42,.74,.71*ropes.a+.29*twigs.r);
	float wire = (1.-smoothstep(.026,.12,abs(ropes.r-.465)))*smoothstep(.34,.69,twigs.a);
	float edge_width = .115 + .12*vent + .04*blocks.a;
	float aa = clamp(fwidth(plate.r)*.7,.012,.08);
	float gap = 1.-smoothstep(edge_width-aa,edge_width+.105+aa,plate.r);
	float lip = 1.-smoothstep(edge_width+.09,edge_width+.27+aa,plate.r);
	float vein = (1.-smoothstep(.035,.13+aa,plate.g)) *
		smoothstep(.49,.78,plate.b)*smoothstep(.31,.67,turn.a);
	float heat = clamp(gap*(.40+.39*vent+.13*skin+.06*wire) + vein*.30,0.,1.);
	heat *= 1.-.94*bank;
	vec3 ash = mix(vec3(.060,.044,.035),vec3(.20,.125,.073),
		clamp(.38*grain.r+.32*plate.b+.30*plate.a,0.,1.));
	ash = mix(ash,vec3(.245,.128,.061),lip*.46*(1.-bank));
	vec3 magma = mix(vec3(.43,.066,.012),vec3(.98,.26,.026),smoothstep(.10,.60,heat));
	magma = mix(magma,vec3(1.,.64,.15),smoothstep(.54,.91,heat));
	ALBEDO = ash + magma*heat*.11;
	EMISSION = magma*pow(heat,1.30)*(.87+.16*vent);
	ROUGHNESS = mix(.91,.67,heat);
	SPECULAR = .12;
	vec2 slopes = (grain.gb-.5)*mix(.40,.085,heat)+ (ropes.gb-.5)*heat*.10;
	NORMAL = normalize((VIEW_MATRIX*vec4(normalize(vec3(slopes.x,1.,slopes.y)),0.)).xyz);
}
