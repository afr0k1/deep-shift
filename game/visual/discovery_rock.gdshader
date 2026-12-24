shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
uniform float elapsed = 0.0;
uniform float arrival = 0.0;
varying float height;
void vertex(){height=VERTEX.y;}
void fragment(){
	// The dark floor opens into the existing textured rock (no gold ring).
	// Upper faces trail their foot slightly; no new light or visible geometry.
	float t=elapsed-arrival-clamp(height,0.0,1.4)*0.065;
	ALBEDO=vec3(0.013,0.015,0.018);
	ALPHA=.77*(1.0-smoothstep(-.05,.34,t));
}
