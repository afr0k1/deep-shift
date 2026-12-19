extends RefCounted
## Short dielectric discharge linking real energized electrode caps to an
## affected creature. Original-inspired original geometry, no retail assets.
const DURATION:=.65
const SEGMENTS:=6
var _unit:=BoxMesh.new()
var _blue:=StandardMaterial3D.new()
var _white:=StandardMaterial3D.new()
func _init()->void:
	_unit.size=Vector3.ONE
	for mat in [_blue,_white]:
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled=true
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	_blue.albedo_color=Color("31a5ff")
	_blue.emission=Color("2598ff")
	_blue.emission_energy_multiplier=1.6
	_white.albedo_color=Color("e1fdff")
	_white.emission=Color("c4faff")
	_white.emission_energy_multiplier=1.5
func _create(model:Node3D)->Node3D:
	var root:=Node3D.new()
	root.name="FenceDischarge"
	model.add_child(root)
	for branch in 4:
		for i in SEGMENTS:
			for layer in 2:
				var beam:=MeshInstance3D.new()
				beam.name="Arc%d_%d_%d"%[branch,i,layer]
				beam.mesh=_unit
				beam.material_override=_blue if layer==0 else _white
				beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(beam)
	var flash:=OmniLight3D.new()
	flash.name="ContactLight"
	flash.position=Vector3(0,.60,0)
	flash.light_color=Color("64c7ff")
	flash.omni_range=1.25
	flash.omni_attenuation=1.7
	root.add_child(flash)
	return root
func hide_effect(model:Node3D)->void:
	var root:=model.get_node_or_null("FenceDischarge") as Node3D
	if root!=null:root.hide()
	if model.has_meta("fence_shock_progress"):model.remove_meta("fence_shock_progress")
func show_effect(model:Node3D,fence:Node3D,age:float,powered:bool)->void:
	var root:=model.get_node_or_null("FenceDischarge") as Node3D
	if root==null:
		if not powered:return
		root=_create(model)
	if not powered:
		root.hide()
		return
	root.show()
	var brilliance:=1.-smoothstep(.20,DURATION,age)
	var strength:=brilliance*(.78+.22*sin(age*TAU*11.))
	var body:=model.get_node("Body") as Node3D
	var left:=body.get_node("ArmL") as Node3D
	var right:=body.get_node("ArmR") as Node3D
	var starts:Array[Vector3]=[
		model.to_local(fence.to_global(Vector3(-.369,.523,0))),
		model.to_local(fence.to_global(Vector3(.369,.523,0))),
		model.to_local(left.to_global(Vector3(-.20,.12,-.20))),
		model.to_local(left.to_global(Vector3(-.19,.12,.19)))]
	var ends:Array[Vector3]=[
		model.to_local(left.to_global(Vector3(-.20,.12,-.20))),
		model.to_local(right.to_global(Vector3(.20,.12,-.20))),
		model.to_local(right.to_global(Vector3(.20,.12,-.20))),
		model.to_local(right.to_global(Vector3(.19,.12,.19)))]
	for branch in 4:
		var points:Array[Vector3]=[]
		for i in range(SEGMENTS+1):
			var u:=float(i)/SEGMENTS
			var envelope:=sin(PI*u)
			var j:=Vector3(sin(i*3.17+age*38.+branch*2.7),cos(i*4.81-age*44.+branch),sin(i*4.21+age*27.-branch*3.))
			var point:=starts[branch].lerp(ends[branch],u)+j*.073*envelope
			# Follow the outside of the bulky stone silhouette rather than
			# burying the middle of the discharge inside its torso.
			if branch<2:
				point.x+=( -.13 if branch==0 else .13)*envelope
				point.z-=.09*envelope
			elif branch==2:
				point.y+=.19*envelope
				point.z-=.31*envelope
			else:
				point.y+=.16*envelope
				point.z+=.28*envelope
			points.append(point)
		for i in SEGMENTS:
			var a:=points[i]
			var b:=points[i+1]
			var span:=b-a
			var dir:=span.normalized()
			var up:=Vector3.FORWARD if absf(dir.dot(Vector3.UP))>.95 else Vector3.UP
			for layer in 2:
				var beam:=root.get_child((branch*SEGMENTS+i)*2+layer) as MeshInstance3D
				var thickness:=lerpf(.004,.027 if layer==0 else .011,strength)
				beam.visible=brilliance>.045 and span.length()>.0001
				if beam.visible:
					beam.position=(a+b)*.5
					beam.basis=Basis.looking_at(-dir,up).scaled_local(Vector3(thickness,thickness,span.length()+.01))
	var flash:=root.get_node("ContactLight") as OmniLight3D
	flash.light_energy=.33*strength
