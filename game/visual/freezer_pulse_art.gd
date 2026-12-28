extends RefCounted
## Purely cosmetic pulse for the fantasy crystal tool. Only the authoritative
## freeze event creates it; the regular shell owns the saved effect.
const DURATION := .36
var _beam := BoxMesh.new()
var _spark := SphereMesh.new()
var _blue := StandardMaterial3D.new()
var _white := StandardMaterial3D.new()

func _init(warm:=false,radiant:=false)->void:
	_beam.size=Vector3.ONE
	_spark.radius=.5
	_spark.height=1.
	_spark.radial_segments=8
	_spark.rings=4
	for mat in [_blue,_white]:
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_blue.albedo_color=Color("c48bfa") if radiant else Color("f6aa39") if warm else Color("4fcbea")
	_white.albedo_color=Color("fff1ff") if radiant else Color("fff0af") if warm else Color("d9fcff")

func create()->Node3D:
	var root:=Node3D.new()
	root.name="FreezerPulse"
	for i in 12:
		var part:=MeshInstance3D.new()
		part.mesh=_beam if i<2 else _spark
		part.material_override=_white if i==1 or i%3==0 else _blue
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.name=["Ribbon","Core"][i] if i<2 else "Glint%d"%(i-2)
		root.add_child(part)
	return root

func pose(root:Node3D,origin:Vector3,target:Vector3,age:float)->void:
	var direction:=target-origin
	var head:=origin.lerp(target,smoothstep(0.,.11,age))
	var tail:=origin.lerp(target,smoothstep(.105,.23,age))
	var d:=head.distance_to(tail)
	var pulse:=1.-smoothstep(.10,.23,age)
	for i in 2:
		var beam:=root.get_child(i) as Node3D
		beam.visible=d>.006 and pulse>.01
		if beam.visible:
			var width:float=[.065,.020][i]*pulse
			beam.position=(head+tail)*.5
			beam.look_at(head,Vector3.UP if absf(direction.normalized().y)<.97 else Vector3.RIGHT)
			beam.scale=Vector3(width,width,d)
	var bloom:=smoothstep(.05,.13,age)*(1.-smoothstep(.15,DURATION,age))
	for i in 10:
		var glint:=root.get_child(i+2) as Node3D
		glint.visible=bloom>.005
		var angle:=TAU*float(i)/10.
		var spread:=maxf(0.,age-.06)
		glint.position=target+Vector3(cos(angle)*spread,spread*(.1+float(i%3)*.65),sin(angle)*spread)
		glint.scale=Vector3(.058,.096,.058)*bloom
