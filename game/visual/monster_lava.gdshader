shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Piece-local fractured basalt, fully closed crust islands with bright hot
// fissures between them. The animation clock belongs to this actor.
uniform sampler2D relief : repeat_enable, filter_linear_mipmap;
uniform float heat_clock = 0.;
varying vec3 crust_pos;
varying vec3 crust_n;
void vertex() {
	crust_pos = VERTEX;
	crust_n = NORMAL;
}

vec3 hash_cell(vec3 p) {
	p = fract(p*vec3(.1031,.1030,.0973));
	p += dot(p,p.yxz+33.33);
	return fract((p.xxy+p.yxx)*p.zyx);
}

float fracture(vec3 p) {
	vec3 base = floor(p);
	vec3 f = fract(p);
	float first = 20.;
	float second = 20.;
	for (int z=-1;z<=1;z++) {
		for (int y=-1;y<=1;y++) {
			for (int x=-1;x<=1;x++) {
				vec3 q = vec3(float(x),float(y),float(z));
				vec3 d = q+mix(vec3(.18),vec3(.82),hash_cell(base+q))-f;
				float ds = dot(d,d);
				if (ds<first) { second=first; first=ds; }
				else { second=min(second,ds); }
			}
		}
	}
	return sqrt(second)-sqrt(first);
}

void fragment() {
	vec3 v = crust_pos;
	vec3 n=normalize(crust_n);
	vec3 w=pow(abs(n),vec3(4.));
	w/=max(w.x+w.y+w.z,.001);
	vec3 uv=v*5.2;
	vec4 grain=texture(relief,uv.zy)*w.x+texture(relief,uv.xz)*w.y+texture(relief,uv.xy)*w.z;
	vec3 p=v*7.1 + .21*sin(v.yzx*29.0)+.13*sin(v.zxy*57.);
	float delta=fracture(p);
	float seam=1.-smoothstep(.018,.155,delta);
	float core=1.-smoothstep(.002,.038,delta);
	float warm=1.-smoothstep(.075,.31,delta);
	float pulse=.91+.09*sin(heat_clock*2.7+v.y*9.+v.z*5.+grain.r*2.1);
	vec3 tint=COLOR.rgb;
	if(!OUTPUT_IS_SRGB){tint=pow(tint,vec3(2.2));}
	vec3 basalt=tint*(.61+grain.r*.81)+vec3(.013,.005,.004);
	ALBEDO=mix(basalt,vec3(.32,.021,.005),warm*.80);
	ALBEDO=mix(ALBEDO,vec3(.75,.16,.012),seam*.65);
	ROUGHNESS=mix(.81,.44,grain.r*.5+seam*.45);
	SPECULAR=.32;
	vec3 glow=mix(vec3(.58,.018,.002),vec3(1.,.10,.004),seam);
	glow=mix(glow,vec3(1.,.64,.075),core);
	float joint=smoothstep(.55,.95,COLOR.a);
	EMISSION=glow*(warm*.17+seam*.54+core*.79)*pulse;
	EMISSION+=vec3(.46,.052,.003)*joint*.48*pulse;
}
