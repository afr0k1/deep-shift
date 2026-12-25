shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform int style = 0;
uniform float sim_time = -1.0;
varying vec3 world_p;
varying vec3 world_n;

void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
	world_n = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	float liquid_clock = sim_time >= 0.0 ? sim_time : TIME;
	vec3 n = normalize(world_n);
	vec3 w = pow(abs(n),vec3(5.));
	w /= max(w.x+w.y+w.z,0.001);
	vec3 p = world_p * .46;
	vec4 x = texture(strata,p.zy);
	vec4 y = texture(strata,p.xz);
	vec4 z = texture(strata,p.xy);
	vec4 grain = x*w.x + y*w.y + z*w.z;
	vec3 bump = vec3(0.,x.b-.5,x.g-.5)*w.x + vec3(y.g-.5,0.,y.b-.5)*w.y + vec3(z.g-.5,z.b-.5,0.)*w.z;
	float coarse = texture(strata,world_p.xz*.137+world_p.y*.08).r;
	float mineral = smoothstep(.49,.81,grain.r);
	float tone = .29 + grain.r*.84 + coarse*.51;
	vec3 paint = COLOR.rgb;
	if(!OUTPUT_IS_SRGB) { paint = pow(paint,vec3(2.2)); }
	ALBEDO = paint * tone;
	ROUGHNESS = .87-.41*mineral;
	if (style == 0) {
		// Darken buried stones, pick up rust and pale quartz streaks.
		float occlusion = mix(.56,1.,smoothstep(.0,.68,world_p.y));
		ALBEDO *= occlusion * mix(vec3(1.13,.91,.77),vec3(.90,.95,1.01),smoothstep(.24,.69,coarse));
		ALBEDO *= .76 + .41*grain.r + .11*mineral;
		ROUGHNESS = .83 - .24*mineral;
		bump *= .81;
		SPECULAR = .31;
	} else if (style == 1) {
		ALBEDO = paint*(.46 + .48*grain.r + .24*coarse) * mix(vec3(.8,.82,.83), vec3(1.04,.98,.90),smoothstep(.2,.8,coarse));
		ROUGHNESS = .91;
		SPECULAR = .19;
		bump *= .47;
	} else if (style == 2) {
		// Slow convection under drifting crust.
		vec2 uv = world_p.xz*.37;
		vec4 flow = texture(strata,uv*.59+vec2(liquid_clock*.013,liquid_clock*.006));
		vec4 skin = texture(strata,uv + .083*flow.gb + vec2(-liquid_clock*.009,liquid_clock*.002));
		float heat = .34*flow.r + .43*skin.a + .23*skin.r + .105*grain.r;
		vec3 magma = mix(vec3(.14,.028,.011),vec3(.95,.12,.005),smoothstep(.28,.43,heat));
		magma = mix(magma,vec3(1.,.51,.018),smoothstep(.42,.56,heat));
		magma = mix(magma,vec3(1.,.94,.44),smoothstep(.55,.74,heat));
		ALBEDO = magma*.16;
		EMISSION = magma * (1.0+.38*smoothstep(.35,.68,heat));
		ROUGHNESS = .66;
		bump *= .3;
	} else if (style == 3) {
		vec4 ripple = texture(strata, p.xz*.64+vec2(.014,-.017)*liquid_clock);
		bump = vec3(ripple.g-.5,0.,ripple.b-.5)*.52 + bump*.15;
		ROUGHNESS = .18;
		ALBEDO = mix(vec3(.014,.089,.14),vec3(.06,.39,.45),ripple.a);
		EMISSION = vec3(.015,.074,.073)*ripple.r;
	} else if (style == 5) {
		// Visibly compressed sediment strata on the high cliff cuts.
		vec2 layer_xy = vec2((world_p.x-world_p.z)*.111,world_p.y*.46+world_p.x*.105+world_p.z*.075);
		vec4 fault = texture(strata,layer_xy*.37 + world_p.xz*.014);
		vec4 sediment = texture(strata,layer_xy+vec2(fault.a*.13, .52*fault.r+.36*coarse));
		float shelf = smoothstep(.34,.75,sediment.a)*smoothstep(.24,.62,fault.r);
		float recess = smoothstep(.26,.65,sediment.r);
		float deep = smoothstep(.3,12.0,world_p.y);
		float ledge = .77 + .17*recess + .09*shelf;
		vec3 hue = mix(vec3(1.05,.97,.88),vec3(.86,.91,1.00),shelf*.56+deep*.34);
		ALBEDO *= hue * ledge * mix(.97,.69,deep);
		SPECULAR = .22;
		ROUGHNESS = .79 + .1*sediment.r;
		bump *= .73;
	} else if (style == 6) {
		// Dark umber cave roof rather than a brightly lit ridgeline.
		ALBEDO *= (.82+.27*grain.a)*vec3(.69,.66,.64);
		SPECULAR = .13;
		ROUGHNESS = .87;
		bump *= .58;
	} else {
		ROUGHNESS = .34+.24*(1.-grain.r);
		METALLIC = .39;
		bump *= .16;
		ALBEDO = paint*(.87+.28*grain.r);
		EMISSION = paint*COLOR.a;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + bump),0.)).xyz);
}
