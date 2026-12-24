shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Mode 7 is the continuous floor, 8/9/10 are loose shale/dense stone/bedrock,
// and 11 is the detached material chipped out of them.
uniform int style = 7;
uniform vec4 unseen_sides = vec4(0.0);
varying vec3 tile_p;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
varying vec3 world_p;
varying vec3 world_n;

void vertex() {
	tile_p = VERTEX;
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	world_n = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 n = normalize(world_n);
	vec3 rgb = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) { rgb = pow(rgb,vec3(2.2)); }
	vec3 w = pow(abs(n),vec3(6.));
	w /= max(w.x+w.y+w.z,.001);
	vec3 p = world_p;
	vec3 k = p*.41;
	vec4 x = texture(strata,k.zy);
	vec4 y = texture(strata,k.xz);
	vec4 z = texture(strata,k.xy);
	vec4 grain = x*w.x + y*w.y + z*w.z;
	vec3 bump = vec3(0.,x.b-.5,x.g-.5)*w.x + vec3(y.g-.5,0.,y.b-.5)*w.y + vec3(z.g-.5,z.b-.5,0.)*w.z;
	float coarse = texture(strata,p.xz*.093+vec2(p.y*.079,-p.y*.053)+vec2(.31,.52)).r;
	if (style == 7) {
		// Compacted earth. Broad organic color patches, no tessellated beds
		// or highlight from tiny normals. All coordinates are world aligned.
		vec2 domain = mat2(vec2(.81,.47),vec2(-.61,.91))*p.xz;
		vec4 field = texture(strata,domain*.113+vec2(.71,.55));
		vec2 more = vec2(dot(domain,vec2(.64,-.91)),dot(domain,vec2(.83,.73)));
		vec2 warp = domain + vec2(field.r-.5,field.a-.5)*.64;
		vec4 soil = texture(strata,warp*.293+vec2(.05,.46));
		float broad = smoothstep(.16,.88,.62*field.r+.38*soil.a);
		float dry = mix(.77,1.18,broad) + (soil.r-.5)*.19;
		vec3 hue = mix(vec3(.82,.83,.85),vec3(1.09,1.01,.92),broad);
		float fine = texture(strata,more*1.6+vec2(.37,.72)).r;
		float grain_color = (fine-.5)*.11;
		// A few discontinuous cuts in the exposed clay; their unreadable
		// subpixel edges dissolve at playing distance instead of shimmering.
		vec4 weather = texture(strata,more*.60+.22*vec2(soil.r,soil.a));
		float weathering = smoothstep(.71,.86,soil.a)*smoothstep(.41,.69,weather.a);
		float distance_from_cut = abs(weather.r-.45);
		float pixel = max(.027,1.35*fwidth(weather.r));
		float fissure = (1.-smoothstep(.020,.028+pixel,distance_from_cut))*weathering;
		fissure *= 1.-smoothstep(.021,.078,pixel);
		ALBEDO = rgb * hue * (dry+grain_color) * (1.-.22*fissure);
		ROUGHNESS = 1.;
		SPECULAR = 0.;
		bump = vec3(0.);
	} else {
		// Oblique, fractured bedding rather than perfectly parallel stripes.
		vec2 axis = vec2(dot(p.xz,vec2(.51,-.47)),p.y);
		vec4 fault = texture(strata,axis*.31+vec2(.17,.61));
		float lean = p.y*1.73+dot(p.xz,vec2(.48,-.38))+.60*fault.a+.31*coarse;
		float strat_scale = style == 9 ? .77 : (style == 10 ? .58 : 1.24);
		vec4 sediment = texture(strata,vec2(axis.x*.27 + .05*fault.r,lean*strat_scale-.24*fault.r));
		float ledge = smoothstep(.39,.73,sediment.a);
		float dark = smoothstep(.32,.68,.53*sediment.r+.47*sediment.a);
		float contrast = smoothstep(.38,.60,fault.r)*smoothstep(.14,1.83,p.y);
		float cut = (1.-smoothstep(.12,.27,abs(sediment.r-.51)))*contrast*.14;
		float clay = smoothstep(.32,.66,coarse);
		float median = (.55+.45*grain.r+.32*dark);
		vec3 oxidized = mix(vec3(.91,.97,1.05),vec3(1.15,.97,.79),clay);
		if (style == 9) { oxidized = mix(vec3(.82,.93,1.06),vec3(.99,1.,1.02),ledge); }
		if (style == 10) { oxidized = mix(vec3(.90,.91,1.03),vec3(1.1,1.01,.92),ledge); }
		float buried = mix(.62,1.,smoothstep(-.06,.83,p.y));
		if (style == 11) { buried = mix(.65,1.13,smoothstep(-.02,.16,p.y)); }
		ALBEDO = rgb*oxidized*median*buried*(1.-cut);
		ROUGHNESS = (.88-.18*ledge) - (style == 9 ? .16 : 0.);
		SPECULAR = (style == 9) ? .35 : .23;
		bump *= (style == 9) ? .68 : .81;
	}
	// Only the registered back of a known dry cliff grades into shadow.
	// Keep its lit working face, floor, mineral seams and shoulder camera unchanged.
	if (any(greaterThan(unseen_sides,vec4(.5)))) {
		vec4 d=vec4(-tile_p.z,tile_p.x,tile_p.z,-tile_p.x);
		vec4 near_side=smoothstep(vec4(-.18),vec4(.41),d)*unseen_sides;
		vec2 eye=normalize(CAMERA_POSITION_WORLD.xz-world_p.xz+vec2(.0001));
		vec4 alignment=vec4(-eye.y,eye.x,eye.y,-eye.x);
		// The near lip still needs a readable outline against the dark. Fade
		// the far rim further back, not the cliff the player is looking through.
		near_side*=mix(vec4(.80),vec4(.30),smoothstep(vec4(-.1),vec4(.67),alignment));
		float side=max(max(near_side.x,near_side.y),max(near_side.z,near_side.w));
		float top=smoothstep(.70,1.90,tile_p.y+.17*grain.a);
		float overview=smoothstep(.40,.58,INV_VIEW_MATRIX[2].y)*smoothstep(2.4,4.0,CAMERA_POSITION_WORLD.y);
		float shade=top*side*overview;
		float attenuation=mix(1.,.12,shade);
		ALBEDO*=OUTPUT_IS_SRGB?attenuation:pow(attenuation,2.2);
		SPECULAR*=1.-.91*shade;
	}
	NORMAL = normalize((VIEW_MATRIX*vec4(normalize(n+bump),0.)).xyz);
}
