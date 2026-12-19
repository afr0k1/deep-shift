shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// Compact volcanic ash underfoot; rust and naturally dark basalt above.
uniform int layer = 0;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
varying vec3 world_p;
varying vec3 world_n;

void vertex() {
	world_p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	world_n = MODEL_NORMAL_MATRIX*NORMAL;
}

vec3 palette(vec3 c) { return OUTPUT_IS_SRGB ? c : pow(c,vec3(2.2)); }

void fragment() {
	vec3 p = world_p;
	vec3 n = normalize(world_n);
	vec2 q = mat2(vec2(.88,.51),vec2(-.45,.95))*p.xz;
	vec4 site = texture(strata,q*.116+vec2(.51,.71) + p.y*vec2(.075,-.09));
	vec4 earth = texture(strata,q*.314+(site.gb-.5)*.18+vec2(.46,.06));
	if (layer == 0) {
		// Tamped fine ash in dark pockets, faded ferric silt on more open ground.
		float rust = smoothstep(.28,.72,site.a*.59+earth.r*.41);
		float dust = texture(strata,q*1.55+vec2(.73,.48)).r;
		vec3 sand = mix(palette(vec3(.22,.181,.171)),palette(vec3(.40,.248,.177)),rust);
		ALBEDO = sand*(.83+.22*earth.a+.11*dust);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else {
		vec3 weight = pow(abs(n),vec3(5.));
		weight /= max(.001,weight.x+weight.y+weight.z);
		vec3 grid = p*.59;
		vec4 chip = texture(strata,grid.zy)*weight.x + texture(strata,grid.xz)*weight.y + texture(strata,grid.xy)*weight.z;
		vec2 fault_xy = vec2(dot(p.xz,vec2(.33,-.29)),p.y*.71 - dot(p.xz,vec2(.14,.08)));
		vec4 plates = texture(strata,fault_xy+vec2(.14*site.a,.53*site.r+.32*chip.a));
		float oxide = smoothstep(.33,.75,.40*plates.r+.24*earth.a+.36*chip.a);
		float band = smoothstep(.45,.68,.58*plates.a+.42*chip.r);
		float air = smoothstep(-.12,1.07,p.y);
		vec3 basalt = mix(palette(vec3(.186,.171,.174)),palette(vec3(.327,.292,.287)),band);
		vec3 rust = mix(palette(vec3(.38,.228,.174)),palette(vec3(.49,.32,.24)),plates.a);
		vec3 rock = mix(basalt,rust,oxide*.72);
		rock = mix(rock,palette(COLOR.rgb),.12);
		ALBEDO = rock*(.77+.34*chip.r)*mix(.76,1.06,air);
		ROUGHNESS = .91-.10*band;
		SPECULAR = .11+.07*band;
	}
}
