extends Node3D
## Short inbound reinforcement effect. All meshes and gradients authored here.

const GLOW := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;
uniform vec4 tint : source_color;
uniform float strength : hint_range(0.0,1.0) = 0.78;
uniform bool vertical = true;
uniform float phase = 0.0;
void fragment() {
	float edge;
	if (vertical) {
		float core = pow(max(0.0,1.0-abs(2.0*UV.x-1.0)),1.6);
		float crown = smoothstep(0.0,0.07,UV.y)*(1.0-smoothstep(0.64,1.0,UV.y));
		float fall = exp2(-abs(UV.y-(0.96-phase*1.10))*13.0);
		edge = core*crown*(0.45+fall*0.55);
	} else {
		edge = pow(max(0.0,1.0-abs(UV.y*2.0-1.0)),1.42);
	}
	ALBEDO = tint.rgb;
	ALPHA = strength*edge;
}
"""

static var _beam_mesh: ArrayMesh
static var _core_mesh: ArrayMesh
static var _ring_mesh: ArrayMesh
static var _shader: Shader
var _curtain: MeshInstance3D
var _core: MeshInstance3D
var _rings: MeshInstance3D
var _motion: Tween

static func burst() -> Node3D:
	var effect := new()
	effect.name = "MinerTeleportArrival"
	return effect

func _ready() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = GLOW
		_beam_mesh = _curtain_mesh(false)
		_core_mesh = _curtain_mesh(true)
		_ring_mesh = _rings_mesh()
	_curtain = _piece("BeamCurtain",_beam_mesh,Color("8976fe"),true)
	_core = _piece("ArrivalCore",_core_mesh,Color("70c2ff"),true)
	_rings = _piece("GroundRings",_ring_mesh,Color("77beff"),false)
	_animate(0.0)
	_motion = create_tween()
	_motion.tween_method(_animate,0.0,1.0,.76)
	_motion.tween_callback(queue_free)

func _piece(label: String, mesh: Mesh, tint: Color, vertical: bool) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = _shader
	material.set_shader_parameter("tint",tint)
	material.set_shader_parameter("vertical",vertical)
	part.material_override = material
	add_child(part)
	return part

func _animate(t: float) -> void:
	var appear := smoothstep(0.0,.20,t)
	var thin := 1.0-smoothstep(.33,.90,t)
	_curtain.rotation.y = .17+t*1.08
	var radius := lerpf(.55,1.08,smoothstep(.0,.30,t))*lerpf(1.0,.22,smoothstep(.40,.98,t))
	_curtain.scale = Vector3(radius,lerpf(1.11,.61,smoothstep(.42,.98,t)),radius)
	_core.rotation.y = .42-t*.75
	_core.scale = Vector3(1.0-.36*t,1.0-.24*t,1.0-.36*t)
	_rings.scale = Vector3.ONE*lerpf(.53,1.38,smoothstep(.19,1.0,t))
	_rings.position.y = .027
	_strength(_curtain,(.18+appear*.72)*thin,t)
	_strength(_core,appear*thin*.64,t)
	_strength(_rings,smoothstep(.17,.48,t)*(1.0-smoothstep(.58,1.0,t))*.96,t)

func _strength(node: MeshInstance3D, intensity: float, phase: float) -> void:
	var m := node.material_override as ShaderMaterial
	m.set_shader_parameter("strength",intensity)
	m.set_shader_parameter("phase",phase)

static func _curtain_mesh(core: bool) -> ArrayMesh:
	# Twisted tapered ribbons, overlapping rather than forming an opaque wall.
	var sb := SurfaceTool.new()
	sb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns := 4 if core else 7
	for col in columns:
		for i in 12:
			var a := float(i)/12.0
			var b := float(i+1)/12.0
			var x0 := _ribbon(col,columns,a,-1.0,core)
			var x1 := _ribbon(col,columns,a,1.0,core)
			var y0 := _ribbon(col,columns,b,-1.0,core)
			var y1 := _ribbon(col,columns,b,1.0,core)
			_quad(sb,x0,x1,y1,y0,Vector2(0,a),Vector2(1,a),Vector2(1,b),Vector2(0,b))
	return sb.commit()

static func _ribbon(col: int, columns: int, h: float, side: float, core: bool) -> Vector3:
	var band := float(col)*TAU/columns
	var a := band+(h-.48)*.74+side*(.29 if core else .123)
	var r := lerpf(.075,.040,h) if core else (.276+.012*sin(7.0*h+col))*(.82+.18*sin(PI*h))
	return Vector3(cos(a)*r,.014+h*(1.46 if core else 1.67),sin(a)*r)

static func _rings_mesh() -> ArrayMesh:
	var sb := SurfaceTool.new()
	sb.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 2:
		var outer := .437 if row==0 else .307
		var inner := outer-(.074 if row==0 else .049)
		for i in 60:
			var a := TAU*i/60
			var b := TAU*(i+1)/60
			var u := Vector3(cos(a),0,sin(a))
			var v := Vector3(cos(b),0,sin(b))
			_quad(sb,u*inner,u*outer,v*outer,v*inner,Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(1,0))
	return sb.commit()

static func _quad(sb: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	sb.set_uv(ua)
	sb.add_vertex(a)
	sb.set_uv(ub)
	sb.add_vertex(b)
	sb.set_uv(uc)
	sb.add_vertex(c)
	sb.set_uv(ua)
	sb.add_vertex(a)
	sb.set_uv(uc)
	sb.add_vertex(c)
	sb.set_uv(ud)
	sb.add_vertex(d)
