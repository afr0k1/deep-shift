extends RefCounted
## Original articulated cave bat; all heights are relative to its floor anchor.
const EAR := Color("805b53")
const FUR := Color("373339")
const DARK := Color("241f24")
const BONE := Color("483b3a")
const SKIN := Color("59474b")
const EYE := Color("ffc477")
const CLAW := Color("967c67")
const STREAK := Color("76565a")
var _prototype: Node3D
var _ball := SphereMesh.new()
var _materials := {}
var _wing_mat := StandardMaterial3D.new()

func _init() -> void:
	_ball.radial_segments = 15
	_ball.rings = 9
	_wing_mat.vertex_color_use_as_albedo = true
	_wing_mat.vertex_color_is_srgb = true
	_wing_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_wing_mat.roughness = .73
	_wing_mat.emission_enabled = true
	_wing_mat.emission = Color("231d20")
	_wing_mat.emission_energy_multiplier = .08

func _joint(parent: Node3D, label: String, p: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = p
	parent.add_child(node)
	return node

func _mat(c: Color) -> StandardMaterial3D:
	if not _materials.has(c):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = c
		mat.roughness = .77
		if c == EYE:
			mat.emission_enabled = true
			mat.emission = EYE
			mat.emission_energy_multiplier = 1.5
			mat.roughness = .25
		_materials[c] = mat
	return _materials[c]

func _ellipsoid(parent: Node3D,p: Vector3,diameters: Vector3,c: Color,rot := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _ball
	node.material_override = _mat(c)
	node.position = p
	node.scale = diameters
	node.rotation = rot
	parent.add_child(node)
	return node

func _vein(tool: SurfaceTool,a: Vector3,b: Vector3,diam: float,c: Color) -> void:
	var rod := CylinderMesh.new()
	rod.radial_segments = 6
	rod.rings = 0
	rod.bottom_radius = diam
	rod.top_radius = diam*.31
	rod.height = a.distance_to(b)
	var xform := Transform3D(Basis(Quaternion(Vector3.UP,a.direction_to(b))),a.lerp(b,.5))
	var arr := rod.surface_get_arrays(0)
	var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for id in arr[Mesh.ARRAY_INDEX]:
		tool.set_color(c)
		tool.set_normal((xform.basis*norms[id]).normalized())
		tool.add_vertex(xform*points[id])

func _leaf(tool: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,rim: Color,skin: Color) -> void:
	var center := (a+b+c)/3.+Vector3.UP*.021
	for edge in [[a,b],[b,c],[c,a]]:
		var normal := (edge[1]-center).cross(edge[0]-center).normalized() as Vector3
		tool.set_normal(normal)
		tool.set_color(skin)
		tool.add_vertex(center)
		tool.set_color(rim)
		tool.add_vertex(edge[0])
		tool.add_vertex(edge[1])

func _finish(parent: Node3D,tool: SurfaceTool) -> void:
	tool.set_material(_wing_mat)
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	parent.add_child(node)

func _wing(parent: Node3D,s: float) -> void:
	var base := _joint(parent,"WingL" if s<0. else "WingR",Vector3(.080*s,.019,-.046))
	var elbow := Vector3(.195*s,.009,-.092)
	var bottom := Vector3(.169*s,-.033,.180)
	var attachment := Vector3(.008*s,-.023,.197)
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	_leaf(t,Vector3.ZERO,elbow,attachment,DARK,SKIN.lightened(.10))
	_leaf(t,elbow,bottom,attachment,DARK,SKIN)
	_vein(t,Vector3.ZERO,elbow,.019,BONE.lightened(.18))
	_vein(t,elbow,attachment,.010,BONE)
	_vein(t,elbow,bottom,.013,BONE)
	_finish(base,t)
	var outer := _joint(base,"Outer",elbow)
	var fingers := [
		Vector3(.302*s,-.019,.043),
		Vector3(.226*s,-.027,.190),
		Vector3(.122*s,-.029,.281),
		bottom-elbow]
	t = SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in fingers.size():
		var a: Vector3 = fingers[i]
		_vein(t,Vector3.ZERO,a,.011 if i else .016,BONE.lightened(.11))
		if i+1 == fingers.size(): continue
		var b: Vector3 = fingers[i+1]
		var notch := (a+b)*.405 + Vector3.UP*.009
		_leaf(t,Vector3.ZERO,a,notch,DARK,SKIN.lightened(.12) if i==0 else SKIN)
		_leaf(t,Vector3.ZERO,notch,b,DARK,SKIN)
		# Delicate splits continue from the spar across the stretched membrane.
		var spur := a*.45 + Vector3.UP*.009
		var split := a*.54 + b*.16 + Vector3.UP*.011
		_vein(t,spur,split,.0045,STREAK)
		_vein(t,split,notch+Vector3.UP*.006,.0032,BONE.lightened(.30))
		_vein(t,b*.63+Vector3.UP*.01,b*.44+a*.31+Vector3.UP*.013,.0035,STREAK)
	_vein(t,Vector3.ZERO,Vector3(.033*s,.023,-.035),.011,CLAW)
	_vein(t,Vector3(.033*s,.023,-.035),Vector3(.057*s,.006,-.050),.007,CLAW)
	_finish(outer,t)

func _pinna(tool: SurfaceTool,side: float) -> void:
	var p := Vector3(side*.068,.080,-.017)
	var contour := PackedVector3Array([
		p+Vector3(-.026*side,-.053,.019),p+Vector3(-.024*side,.026,.004),
		p+Vector3(.007*side,.112,.022),p+Vector3(.048*side,.056,.043),
		p+Vector3(.037*side,-.023,.022)])
	var cavity := p+Vector3(.015*side,.019,.016)
	var back := p+Vector3(.015*side,.017,.041)
	for i in contour.size():
		var a := contour[i]
		var b := contour[(i+1)%contour.size()]
		_leaf(tool,cavity,a,b,FUR.darkened(.16),EAR.darkened(.06+.063*float(i)))
		_leaf(tool,back,b,a,DARK,FUR)
		_vein(tool,a,b,.006 if i!=0 else .009,FUR.lightened(.06))
	_vein(tool,cavity+Vector3.FORWARD*.006,contour[2],.013,EAR.lightened(.15))

func _make() -> Node3D:
	var root := Node3D.new()
	var frame := _joint(root,"Flight",Vector3(0,.84,0))
	_ellipsoid(frame,Vector3(0,0,.017),Vector3(.199,.140,.289),FUR,Vector3(.16,0,0))
	_ellipsoid(frame,Vector3(0,-.045,.007),Vector3(.125,.073,.195),FUR.lightened(.13),Vector3(.16,0,0))
	var head := _joint(frame,"Head",Vector3(0,.063,-.108))
	_ellipsoid(head,Vector3(0,.006,-.007),Vector3(.181,.133,.140),FUR.lightened(.09))
	_ellipsoid(head,Vector3(0,-.023,-.067),Vector3(.082,.064,.078),EAR.darkened(.24))
	_ellipsoid(head,Vector3(0,-.013,-.106),Vector3(.042,.027,.035),DARK)
	var tail := SurfaceTool.new()
	tail.begin(Mesh.PRIMITIVE_TRIANGLES)
	_leaf(tail,Vector3(-.052,-.044,.102),Vector3(.052,-.044,.102),Vector3(0,-.059,.208),DARK,SKIN.lightened(.06))
	for side in [-1.,1.]:
		_wing(frame,side)
		_ellipsoid(head,Vector3(side*.044,.021,-.069),Vector3(.038,.037,.026),DARK)
		_ellipsoid(head,Vector3(side*.045,.024,-.081),Vector3(.020,.021,.020),EYE)
		_ellipsoid(head,Vector3(side*.048,.028,-.089),Vector3(.008,.010,.008),CLAW)
		_ellipsoid(head,Vector3(side*.024,-.049,-.093),Vector3(.011,.028,.009),CLAW,Vector3(.27,0,side*.30))
		for toe in 3:
			var claw := Vector3(side*(.047+toe*.013),-.088,.121+toe*.008)
			_vein(tail,Vector3(side*.044,-.059,.110),claw,.007,CLAW)
		_vein(tail, Vector3(side*.047,-.019,.102),Vector3(side*.092,-.069,.16),.009,BONE)
	_finish(frame,tail)
	var cartilage := SurfaceTool.new()
	cartilage.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.,1.]:
		_pinna(cartilage,side)
		# A wingless bat can still be recognized by its pointed pinnae and
		# paired short facial whiskers framing the muzzle.
		_vein(cartilage,Vector3(.019*side,-.024,-.091),Vector3(.065*side,-.002,-.107),.005,EAR.darkened(.20))
		_vein(cartilage,Vector3(.024*side,-.034,-.094),Vector3(.069*side,-.028,-.104),.004,EAR)
	_finish(head,cartilage)
	return root

func bat(seed: int = 0) -> Node3D:
	if _prototype == null:
		_prototype = _make()
	var model := _prototype.duplicate() as Node3D
	model.set_meta("phase",float(posmod(seed,197))*.32)
	model.scale *= .94 + float(posmod(seed,17))*.006
	pose(model,0.)
	return model

# The manual describes large groups and the original game uses one flock
# actor for contact; each member here is presentation, not a second enemy.
func flock(seed:int=0)->Node3D:
	var root:=Node3D.new()
	root.name="BatFlock"
	for i in 5:
		var member:=bat(seed+37*i)
		member.name="Bat%d"%i
		member.scale*=.35+float(i%3)*.035
		root.add_child(member)
	root.set_meta("flock_phase",float(posmod(seed,197))*.037)
	pose_flock(root,0.)
	return root

func pose_flock(root:Node3D,clock:float,state:String="roaming",dive:float=0.)->void:
	var phase:=float(root.get_meta("flock_phase",0.))
	for i in root.get_child_count():
		var member:Node3D=root.get_child(i)
		var angle:=phase+float(i)*TAU/5.+clock*.95
		var radius:float=(.32+.045*sin(clock*1.8+i))*(1.-.32*dive)
		member.position=Vector3(cos(angle)*radius,.67+.10*sin(angle*1.7+i)-.13*dive,sin(angle)*radius)
		member.rotation.y=-angle+PI*.5+.22*sin(clock*3.1+i)
		pose(member,clock+.11*i,"scare" if dive>.12 else state)

func pose(model: Node3D,time_sec: float,state: String = "idle") -> void:
	var rest := state in ["perch","perched","sleep","sleeping"]
	var dive := state in ["dive","diving","attack","attacking","scare","scaring"]
	var phase := time_sec*(26. if dive else 17.)+float(model.get_meta("phase",0.))
	var stroke := sin(phase)
	var frame := model.get_node("Flight") as Node3D
	frame.position.y = .79 + .083*stroke + .064*sin(time_sec*6.+phase*.1) - (.18 if dive else 0.)
	frame.rotation = Vector3((-.29 if dive else .11)+.145*cos(phase),.15*sin(phase*.24),.12*sin(phase*.28))
	if rest:
		frame.position.y = .30
		frame.rotation = Vector3(.12,0,0)
	var head := frame.get_node("Head") as Node3D
	head.rotation.x = .18*sin(phase+.82)
	for i in 2:
		var s := -1. if i==0 else 1.
		var wing := frame.get_node("WingL" if i==0 else "WingR") as Node3D
		wing.rotation = Vector3(.14*cos(phase),s*.13*cos(phase+.91),s*.77*stroke)
		var outer := wing.get_node("Outer") as Node3D
		outer.rotation = Vector3(.10*sin(phase-.54),s*.25*sin(phase-.42),s*.33*sin(phase-.97))
		if rest:
			wing.rotation = Vector3(0.,-.84*s,-.72*s)
			outer.rotation.y = -1.32*s

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_prototype):
		_prototype.free()
