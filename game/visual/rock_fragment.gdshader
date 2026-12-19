shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 stone_tint : source_color = vec4(.25,.28,.31,1.);
uniform sampler2D strata : repeat_enable, filter_linear_mipmap;
uniform float stone_roughness = .91;
varying vec3 p;
varying vec3 n;
void vertex(){p=VERTEX;n=NORMAL;}
void fragment(){
	vec3 w=pow(abs(normalize(n)),vec3(3.));w/=max(.001,w.x+w.y+w.z);
	vec3 q=p*.62;
	vec4 g=texture(strata,q.zy)*w.x+texture(strata,q.xz)*w.y+texture(strata,q.xy)*w.z;
	float ridge=texture(strata,vec2(p.x*.22+p.z*.16,p.y*1.65+p.z*.28+g.r*.19)).a;
	float band=mix(.72,1.08,smoothstep(.31,.71,ridge));
	ALBEDO=stone_tint.rgb*(.62+g.r*.48)*band*COLOR.rgb;
	ROUGHNESS=stone_roughness;
	SPECULAR=.21;
}
