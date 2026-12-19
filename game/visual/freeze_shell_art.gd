extends RefCounted
## An authored equivalent of the original ice-cube start/hold/melt stages.
## Driven solely by the existing saved remaining time: never extends a freeze.
const FULL_SECONDS := 1.6
const GROW_SECONDS := .30
const MELT_SECONDS := .48
const ICE_SHADER := preload("res://game/visual/freeze_shell.gdshader")
var _shell_mesh: ArrayMesh
var _chip_mesh := BoxMesh.new()
var _chip_mat := StandardMaterial3D.new()

func _init()->void:
	_chip_mat.albedo_color=Color("acddeb")
	_chip_mat.roughness=.24
	_chip_mat.metallic=.08
	_chip_mesh.size=Vector3.ONE
	_shell_mesh=_beveled_block()

func _beveled_block()->ArrayMesh:
	# Octagonal rim, sloping bottom and top shoulders, broad flat faces.
	var profile: Array[Vector2] = [Vector2(-.43,-.48),Vector2(.43,-.48),Vector2(.64,-.29),Vector2(.64,.29),Vector2(.43,.48),Vector2(-.43,.48),Vector2(-.64,.29),Vector2(-.64,-.29)]
	var levels: Array[Vector2]=[Vector2(.014,.83),Vector2(.13,1.),Vector2(.95,1.),Vector2(1.12,.78)]
	var rings:Array[PackedVector3Array]=[]
	for level in levels:
		var ring:=PackedVector3Array()
		for p in profile:ring.append(Vector3(p.x*level.y,level.x,p.y*level.y-.055))
		rings.append(ring)
	var t:=SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	t.set_smooth_group(-1)
	for level in 3:
		for i in 8:
			var j:=(i+1)%8
			for v in [rings[level][i],rings[level+1][j],rings[level+1][i],rings[level][i],rings[level][j],rings[level+1][j]]:t.add_vertex(v)
	for i in 8:
		var j:=(i+1)%8
		for v in [Vector3(0,1.12,-.055),rings[3][i],rings[3][j], Vector3(0,.014,-.055),rings[0][j],rings[0][i]]:t.add_vertex(v)
	# Clockwise front faces and flat normals give readable beveled facets.
	t.generate_normals()
	return t.commit()

func _make(model:Node3D)->Node3D:
	var root:=Node3D.new()
	root.name="ToyFrost"
	model.add_child(root)
	var shell:=MeshInstance3D.new()
	shell.name="IceBlock"
	shell.mesh=_shell_mesh
	var material:=ShaderMaterial.new()
	material.shader=ICE_SHADER
	shell.material_override=material
	shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(shell)
	for i in 10:
		var chip:=MeshInstance3D.new()
		chip.name="IceChip%d"%i
		chip.mesh=_chip_mesh
		chip.material_override=_chip_mat
		chip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(chip)
	return root

func sync(model:Node3D,remaining:float)->void:
	var root:=model.get_node_or_null("ToyFrost") as Node3D
	if remaining<=0.:
		if root!=null:root.hide()
		return
	if root==null:root=_make(model)
	root.show()
	var elapsed:=clampf(FULL_SECONDS-remaining,0.,FULL_SECONDS)
	var growth:=smoothstep(0.,GROW_SECONDS,elapsed)
	var thaw:=1.-smoothstep(0.,MELT_SECONDS,remaining)
	var shell:=root.get_node("IceBlock") as MeshInstance3D
	shell.scale=Vector3(lerpf(.72,1.,growth)*lerpf(1.,.88,thaw),maxf(.045,growth*(1.-thaw)),lerpf(.75,1.,growth)*lerpf(1.,.88,thaw))
	var material:=shell.material_override as ShaderMaterial
	material.set_shader_parameter("thaw",thaw)
	material.set_shader_parameter("opacity",1.-smoothstep(.72,1.,thaw))
	for i in 10:
		var chip:=root.get_node("IceChip%d"%i) as MeshInstance3D
		var u:=clampf((thaw-.05-float(i%4)*.08)*1.6,0.,1.)
		chip.visible=u>.001 and u<.999
		var angle:=float(i)*TAU/10.+.17
		var radius:=.50+.27*u
		chip.position=Vector3(cos(angle)*radius,maxf(.035,1.0-float(i%3)*.17-1.10*u*u),sin(angle)*radius-.055)
		chip.rotation=Vector3(.32+u*4.1,angle+u*2.7,.50-u*3.2)
		chip.scale=Vector3(.065,.13,.048)*(1.-smoothstep(.55,1.,u))
	root.set_meta("growth",growth)
	root.set_meta("thaw",thaw)
