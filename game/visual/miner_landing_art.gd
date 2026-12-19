extends RefCounted
## A small floor-contact effect, not another collapse or mined rubble.
const DURATION := .40
var _chip := SphereMesh.new()
var _dust := SphereMesh.new()
var _stone := StandardMaterial3D.new()

func _init()->void:
	_chip.radial_segments=5
	_chip.rings=2
	_dust.radial_segments=8
	_dust.rings=3
	_stone.albedo_color=Color("957e5c")
	_stone.roughness=1.

func create(parent:Node3D,cell:Vector2i)->Node3D:
	var root:=Node3D.new()
	root.name="MinerLanding"
	root.position=Vector3(cell.x,.035,cell.y)
	parent.add_child(root)
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(.65,.53,.36,.25)
	for i in 12:
		var part:=MeshInstance3D.new()
		part.name="Chip%d"%i if i<8 else "Dust%d"%(i-8)
		part.mesh=_chip if i<8 else _dust
		part.material_override=_stone if i<8 else mat
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(part)
	return root

func pose(root:Node3D,age:float)->void:
	var t:=clampf(age/DURATION,0.,1.)
	for i in 12:
		var part:=root.get_child(i) as MeshInstance3D
		var angle:=float(i)*2.39996+.2
		var r:=(.07+.10*float(i%3))+.48*t
		var y:=maxf(0.,(.66+.12*float(i%4))*t-1.10*t*t) if i<8 else .025+.17*t
		part.position=Vector3(cos(angle)*r,y,sin(angle)*r)
		part.rotation=Vector3(t*4.9,angle,t*3.2)
		if i<8:part.scale=Vector3(.06,.046,.048)*(1.-smoothstep(.59,1.,t))
		else:
			part.scale=Vector3(.19,.10,.17)*(1.+t*1.35)
			part.material_override.albedo_color.a=.25*(1.-smoothstep(.15,1.,t))
