shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
uniform float phase : hint_range(0.,1.) = 0.;
void fragment() {
	vec2 q = abs(UV * 2.0 - 1.0);
	float d = max(q.x,q.y);
	float veil = (1.0-smoothstep(.57,.98,d)) * (1.0-smoothstep(.08,.57,phase));
	float radius = mix(.55,.89,smoothstep(0.,.67,phase));
	float line = 1.0-smoothstep(.016,.095,abs(d-radius));
	float corners = smoothstep(.44,.80,min(q.x,q.y));
	float envelope = smoothstep(0.,.105,phase)*(1.0-smoothstep(.46,1.,phase));
	ALBEDO = mix(vec3(.08,.59,.97),vec3(.69,.92,1.),clamp(line*.73+veil*.19,0.,1.));
	ALPHA = (.48*veil+line*(.47+.31*corners))*envelope;
}