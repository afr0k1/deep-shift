shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

// 0: ground, 1: tall rock, 2: fractured ice rubble, 3: friable ice-bound rock, 4: mineral host.
uniform int layer = 0;
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
varying vec3 surface_world;
varying vec3 surface_normal;

void vertex() {
	surface_world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	surface_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

vec3 palette(vec3 color) {
	return OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
}

void fragment() {
	vec3 p = surface_world;
	vec3 normal = normalize(surface_normal);
	vec3 rgb = palette(COLOR.rgb);
	if (layer==0) {
		// Color-only frost: no fine normals that resemble embossed ridges.
		vec2 domain = mat2(vec2(.81,.47),vec2(-.61,.91))*p.xz;
		vec4 drift = texture(strata,domain*.167+vec2(.16,.51));
		vec4 dust = texture(strata,domain*.71+(drift.gb-.5)*.24+vec2(.56,.13));
		float cap = smoothstep(.36,.73,drift.a*.69 + dust.r*.31);
		vec3 silt = palette(vec3(.29,.32,.37));
		vec3 powder = palette(vec3(.48,.57,.60));
		ALBEDO = mix(silt,powder,cap*.68);
		ALBEDO *= .93+.13*dust.a;
		ROUGHNESS = 1.;
		SPECULAR = 0.;
	} else if (layer==4) {
		// Dark slate remains visible underneath patchy frost on the upper
		// broken planes. This material is never bound to the mineral itself.
		vec2 domain=vec2(dot(p.xz,vec2(.55,-.67)),p.y*.71+p.x*.18);
		vec4 grain=texture(strata,domain+vec2(.18,.62));
		float cap=smoothstep(.22,.88,normal.y)*smoothstep(.24,.77,grain.a*.65+grain.r*.35);
		vec3 bed=mix(rgb,palette(vec3(.18,.22,.29)),.60);
		float foot=mix(.63,1.04,smoothstep(.04,.77,p.y));
		vec3 frost=palette(vec3(.56,.64,.71));
		ALBEDO=mix(bed*foot,frost,.07+.40*cap)*(.73+.38*grain.r);
		ROUGHNESS=.88+.08*cap;
		SPECULAR=.12;
	} else if (layer==2) {
		// Freeze the exposed fracture faces, not the crevices and grit.
		// The wall's altitude shading would bury the whole low pile in shadow.
		vec2 domain = mat2(vec2(.82,.36),vec2(-.36,.82))*p.xz;
		float grain = texture(strata,domain*1.63+vec2(.31,p.y*.52)).r;
		float face = smoothstep(.16,.88,normal.y);
		float lifted = smoothstep(.027,.22,p.y);
		vec3 joints = palette(vec3(.21,.32,.39));
		vec3 fracture = palette(vec3(.53,.71,.76));
		vec3 white_frost = palette(vec3(.80,.88,.90));
		vec3 rubble = mix(joints,fracture,clamp(.17+.49*lifted+.25*face,0.,1.));
		rubble = mix(rubble,rgb,.24) * (.89+.20*grain);
		ALBEDO = mix(rubble,white_frost,face*lifted*(.30+.24*grain));
		ROUGHNESS = mix(.94,.78,face*lifted);
		SPECULAR = .17;
	} else if (layer==3) {
		// Exposed weaker bed: broad chalky ice lenses parted by slate,
		// not a glowing target, mineral crystals or a surface over the fog.
		vec2 domain=vec2(dot(p.xz,vec2(.78,-.63)),dot(p.xz,vec2(.63,.78)));
		float grain=texture(strata,domain*.56+vec2(p.y*.35,-p.y*.48)).r;
		float tilt=domain.x*.81+domain.y*.35+p.y*.92+(grain-.5)*.49;
		float lens=abs(fract(tilt)-.5);
		float edge=max(fwidth(tilt)*.62,.032);
		float parting=smoothstep(.04-edge,.135+edge,lens);
		vec3 bed=mix(palette(vec3(.44,.55,.57)),palette(vec3(.76,.83,.80)),grain);
		vec3 cleft=palette(vec3(.24,.34,.39));
		ALBEDO=mix(cleft,bed,parting)*mix(.79,1.04,smoothstep(.0,.63,p.y));
		ROUGHNESS=.94;
		SPECULAR=.12;
	} else {
		vec3 w = pow(abs(normal),vec3(5.));
		w /= max(w.x+w.y+w.z,.001);
		vec3 s = p*.44;
		vec4 x = texture(strata,s.zy);
		vec4 y = texture(strata,s.xz);
		vec4 z = texture(strata,s.xy);
		vec4 relief = x*w.x+y*w.y+z*w.z;
		vec2 skew = vec2(dot(p.xz,vec2(.30,-.42)),p.y*.61-p.x*.21+p.z*.16);
		vec4 vein = texture(strata,skew+vec2(.12*relief.a,.44*relief.r));
		vec4 grand = texture(strata,(p.xz+vec2(p.y*.51,-p.y*.36))*.19+vec2(.35,.76));
		float upward = smoothstep(.34,.91,normal.y);
		float buried = smoothstep(-.02,.52,p.y);
		float drift = smoothstep(.49,.69,.65*relief.a+.31*grand.r+.22*upward)*buried;
		float ice = smoothstep(.44,.77,.50*vein.r+.40*vein.a+.19*grand.a);
		vec3 slate = mix(palette(vec3(.23,.30,.40)),palette(vec3(.40,.55,.65)),ice);
		slate = mix(slate,rgb,.17) * mix(.65,1.04,buried) * (.78+.43*relief.r);
		vec3 frost = mix(palette(vec3(.57,.65,.79)),palette(vec3(.78,.84,.91)),upward);
		// Diagonal fracture beds extend in world space across adjoining faces.
		// Broad, noise-broken color planes rather than a repeating normal or a
		// hairline stripe: the original's pale cuts read from the strategy camera.
		float strike = dot(p.xz,vec2(.79,-.61));
		float bedding = p.y*1.67 - strike*1.24 + (grand.r-.5)*.51 + (relief.a-.5)*.24;
		float slow_cut = smoothstep(.22,.61,vein.a*.61 + grand.a*.39);
		float phase = fract(bedding);
		float aa = max(fwidth(bedding)*.63,.045);
		float broken_cut = smoothstep(.22-aa,.38+aa,phase)
		                 * (1.-smoothstep(.60-aa,.89+aa,phase));
		float face = clamp(dot(normal,normalize(vec3(.64,.36,.28)))*.5+.5,0.,1.);
		float ledge = broken_cut * mix(.40,1.,slow_cut) * (.44+.48*face) * buried;
		vec3 cold_shadow = palette(vec3(.26,.26,.45)) * (.70+.36*relief.r);
		vec3 cold_cut = palette(vec3(.53,.58,.77));
		vec3 rock = mix(slate,cold_shadow,(1.-broken_cut)*.49*buried);
		rock = mix(rock,cold_cut,ledge*.71);
		ALBEDO = mix(rock,frost,max(drift*.47,ledge*.37));
		ROUGHNESS = mix(.92,.76,max(ice,ledge))+.04*upward;
		SPECULAR = mix(.20,.11,max(drift,ledge));
	}
}
