shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform float stress : hint_range(0.0,1.0) = 0.0;
uniform vec3 outward = vec3(0.,0.,1.);
uniform float phase_seed = 0.0;
varying vec3 local_p;
varying vec3 local_n;
float branch(float y, float s) {
	return sin(y*7.2+s)*.093+sin(y*17.1+s*2.7)*.034+sin(y*38.0+s*.8)*.013;
}
void vertex() {
	local_p=VERTEX;
	local_n=NORMAL;
	VERTEX+=NORMAL*.007;
}
void fragment() {
	if(local_p.y<.14) discard;
	vec3 tangent=cross(outward,vec3(0,1,0));
	float u=dot(local_p,tangent);
	float y=local_p.y;
	float face=smoothstep(.15,.43,dot(local_p,outward));
	float trunk=abs(u-branch(y,phase_seed));
	float limb_a=abs(u-branch(y,phase_seed)-max(0.,y-.55)*.32);
	float limb_b=abs(u-branch(y,phase_seed)+max(0.,y-.76)*.39);
	float width=.009+.010*stress;
	float aa=max(fwidth(u),.004);
	float main=(1.-smoothstep(width,width+aa,trunk))*smoothstep(.15,.28,y)*(1.-smoothstep(.38+stress*1.72,.59+stress*1.72,y));
	float arms=(1.-smoothstep(width*.66,width*.66+aa,min(limb_a,limb_b)))*smoothstep(.54,.70,y)*(1.-smoothstep(.86+stress*.72,1.08+stress*.72,y));
	float dark=max(main,arms*smoothstep(.42,.9,stress));
	ALBEDO=vec3(.019,.022,.024);
	ALPHA=dark*face*smoothstep(.05,.4,stress)*.94;
	if(ALPHA<.003) discard;
}
