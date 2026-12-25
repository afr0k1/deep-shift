extends RefCounted
## Slug model; motion and draining animations only, no simulation logic.

const SKIN := preload("res://game/visual/slug_gel.gdshader")
const STRATA := preload("res://game/visual/cave_stone.png")

var _prototype: Node3D
var _gel := ShaderMaterial.new()
var _charged := ShaderMaterial.new()
var _iris := StandardMaterial3D.new()
var _pupil := StandardMaterial3D.new()
var _node_glow := StandardMaterial3D.new()
var _light := SphereMesh.new()
var _mesh: SurfaceTool
var _last_pose_clock := -1.0

func _init() -> void:
	_gel.shader = SKIN
	_gel.set_shader_parameter("relief", STRATA)
	_gel.set_shader_parameter("draining", .07)
	_charged.shader = SKIN
	_charged.set_shader_parameter("relief", STRATA)
	_charged.set_shader_parameter("draining", .84)
	_iris.albedo_color = Color("ccea61")
	_iris.emission_enabled = true
	_iris.emission = Color("c8ed56")
	_iris.emission_energy_multiplier = .92
	_pupil.albedo_color = Color("231232")
	_pupil.roughness = .24
	_node_glow.albedo_color = Color("bf78f7")
	_node_glow.emission_enabled = true
	_node_glow.emission = Color("be6af2")
	_node_glow.emission_energy_multiplier = 1.0
	_light.radial_segments = 12
	_light.rings = 7

func _joint(node: Node3D, label: String, p: Vector3) -> Node3D:
	var part := Node3D.new()
	part.name = label
	part.position = p
	node.add_child(part)
	return part

func _orb(node: Node3D,p: Vector3,r: Vector3,mat: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _light
	part.material_override = mat
	part.position = p
	part.scale = r
	node.add_child(part)
	return part

func _start() -> void:
	_mesh = SurfaceTool.new()
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	_mesh.set_smooth_group(0)

func _pt(v: Vector3,col: Color) -> void:
	_mesh.set_color(col)
	_mesh.add_vertex(v)

func _tri(a: Vector3,b: Vector3,c: Vector3,col: Color) -> void:
	_pt(a,col); _pt(b,col); _pt(c,col)

func _skin(node: Node3D,label: String) -> MeshInstance3D:
	_mesh.index()
	_mesh.generate_normals()
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = _mesh.commit()
	part.material_override = _gel
	node.add_child(part)
	return part

# Drafted rings share a smooth axis so the body reads as continuous wet skin.
func _loft(parent: Node3D) -> void:
	var rings: Array[PackedVector3Array] = []
	const N := 28
	const LEN := 32
	for j in LEN:
		var s := float(j)/(LEN-1)
		var z := lerpf(-.45,.59,s)
		var width := lerpf(.209,.069,s) + .073*sin(PI*s)
		var crown := lerpf(.33,.073,s)+.056*sin(PI*s)
		var endcap := (.065 + .935*pow(maxf(sin(PI*s),0.),.43))
		var ripple := 1. + sin(s*TAU*5.7)*.053
		var loop := PackedVector3Array()
		for i in N:
			var a := TAU*float(i)/N
			var x := sin(a)*width*endcap*ripple
			var h := crown*endcap*lerpf(1.,ripple,.84)
			var y := (cos(a)*.5+.5)*h + .014
			y -= pow(1.-absf(sin(a)),2.)*.012 * smoothstep(.05,.4,s)
			loop.append(Vector3(x+.016*sin(PI*1.6*s),y,z))
		rings.append(loop)
	_start()
	for j in LEN-1:
		for i in N:
			var k := (i+1)%N
			var arc := absf(cos(PI*float(i)/N))
			var lateral := smoothstep(.50,.73,arc) * (1.-smoothstep(.76,.91,arc))
			var pulse := .5+.5*cos(TAU*float(j)/LEN*5.7)
			var col := Color("7550a4",0.).lerp(Color("473154",0.),1.-arc).lightened(.10*pulse)
			col = col.lerp(Color("362957",.50),lateral*(.36+.50*pulse))
			_tri(rings[j][i],rings[j][k],rings[j+1][i],col)
			_tri(rings[j][k],rings[j+1][k],rings[j+1][i],col)
	for i in N:
		var k := (i+1)%N
		_tri(Vector3(0,.026,-.454),rings[0][k],rings[0][i],Color("523b69",.27))
		_tri(Vector3(-.003,.016,.592),rings[-1][i],rings[-1][k],Color("3c3057",.19))
	_skin(parent,"Mantle")

func _tube(points: Array[Vector3], radii: Array[float], color: Color) -> void:
	var rings: Array[PackedVector3Array] = []
	const SIDES := 10
	for i in points.size():
		var axis := (points[mini(i+1,points.size()-1)] - points[maxi(i-1,0)]).normalized()
		var u := axis.cross(Vector3.RIGHT).normalized()
		var v := u.cross(axis)
		var ring := PackedVector3Array()
		for j in SIDES:
			var angle := TAU*float(j)/SIDES
			ring.append(points[i]+(u*cos(angle)+v*sin(angle))*radii[i])
		rings.append(ring)
	for i in rings.size()-1:
		for j in SIDES:
			var k := (j+1)%SIDES
			_tri(rings[i][j],rings[i][k],rings[i+1][k],color)
			_tri(rings[i][j],rings[i+1][k],rings[i+1][j],color)
	for j in SIDES:
		_tri(points[-1],rings[-1][j],rings[-1][(j+1)%SIDES],color)

# Radial folds around the siphon are extruded skin, not an isolated dark sphere.
func _suction_fold(p: Vector3,r: float,z_weight: float,col: Color) -> void:
	var ribs: Array[PackedVector3Array] = []
	for row in 4:
		var ring := PackedVector3Array()
		for i in 18:
			var angle := TAU*float(i)/18.
			var radii := [.74,1.0,.94,.64][row] as float
			var wave := 1.+.068*cos(angle*6.)
			var z := z_weight*float(row)/3.+sin(angle*6.)*.002
			ring.append(p+Vector3(cos(angle)*r*radii*wave,sin(angle)*r*radii*.91*wave,-z))
		ribs.append(ring)
	for row in 3:
		for i in 18:
			var next := (i+1)%18
			var pigment := col.lightened(.13 if row==1 else .018)
			_tri(ribs[row][i],ribs[row][next],ribs[row+1][next],pigment)
			_tri(ribs[row][i],ribs[row+1][next],ribs[row+1][i],pigment)

func _make() -> Node3D:
	var root := Node3D.new()
	var mantle := _joint(root, "Slime", Vector3.ZERO)
	_loft(mantle)
	# Rib-like slime papillae and embedded drain glands across the flanks.
	_start()
	for side in [-1,1]:
		for i in 6:
			var z := -.21 + .101*float(i)
			var w := .177-.014*float(i)
			_tube([Vector3(side*w,.048,z+.031),Vector3(side*(w+.025),.067,z+.014),Vector3(side*(w+.031),.103,z),Vector3(side*(w+.017),.139,z-.020)],
				[.027,.034,.031,.018], Color("694289",.57))
			_orb(mantle,Vector3(side*(w+.043),.077,z+.004),Vector3(.034,.032,.039),_node_glow)
	# Spiral gland platelets stand out above the broad flank ridges.
	for j in 8:
		var k := float(j)
		var z := -.283 + k*.092
		var y := .298 - k*.019
		var x := sin(k*1.94)*(.087 - k*.007)
		_tube([Vector3(x,y-.033,z+.037),Vector3(x,y+.008,z+.018),
			Vector3(x+.008,y+.022,z-.023),Vector3(x+.012,y+.004,z-.046)],
			[.023,.031,.026,.008],Color("ad72bb",.37))
		if j % 2 == 0:
			_orb(mantle,Vector3(x+.018,y+.018,z-.024),Vector3(.020,.016,.022),_node_glow)
	_skin(mantle,"Ridges")
	var head := _joint(mantle,"Face",Vector3(0,.110,-.335))
	_start()
	_tube([Vector3(0,-.038,.106),Vector3(0,-.033,.013),Vector3(0,-.044,-.035),Vector3(0,-.059,-.090)],
			[.100,.120,.097,.034], Color("8057a6",.28))
	for side in [-1,1]:
		_tube([Vector3(side*.069,-.041,-.015),Vector3(side*.101,-.063,-.077),Vector3(side*.113,-.067,-.130),Vector3(side*.087,-.078,-.151)],
				[.044,.039,.025,.009], Color("9b60ae",.65))
		for i in 3:
			var offset := float(i)
			_tube([Vector3(side*(.063+offset*.012),-.034,-.046-offset*.035),
				Vector3(side*(.089+offset*.013),-.044,-.046-offset*.035),
				Vector3(side*(.106+offset*.007),-.072,-.061-offset*.035)],
				[.008,.013,.008],Color("d185be",.54))
	_skin(head,"Muzzle")
	var snout := _joint(head,"Siphon",Vector3(0,-.040,-.089))
	_start()
	_tube([Vector3(0,0,.026),Vector3(0,0,.012),Vector3(0,-.007,-.021),Vector3(0,-.010,-.058),Vector3(0,-.012,-.066)],
			[.034,.046,.026,.041,.039],Color("6d3e87",.89))
	_suction_fold(Vector3(0,-.012,-.051),.050,.032,Color("9c597f",.88))
	_suction_fold(Vector3(0,-.012,-.064),.031,.020,Color("613a76",.89))
	_skin(snout,"Lip")
	_orb(snout,Vector3(0,-.01,-.065),Vector3(.044,.045,.02),_pupil)
	var glint := _orb(snout,Vector3(0,-.014,-.079),Vector3(.023,.026,.023),_node_glow)
	glint.name = "Spark"
	for side in [-1,1]:
		var antenna := _joint(head,"FeelerL" if side<0 else "FeelerR",Vector3(side*.080,.065,.03))
		_start()
		_tube([Vector3(0,-.052,.011),Vector3(side*.023,.028,-.006),Vector3(side*.048,.103,-.012),Vector3(side*.055,.183,-.038),Vector3(side*.066,.211,-.062)],
				[.046,.036,.027,.023,.032], Color("9861b4",.41))
		# Sensory stalk terminates in soft cartilage supporting the eye.
		_tube([Vector3(side*.043,.166,-.044),Vector3(side*.066,.186,-.064),Vector3(side*.087,.207,-.064),Vector3(side*.099,.220,-.059)],
			[.018,.025,.023,.009],Color("a15c91",.14))
		_skin(antenna,"Stalk")
		_orb(antenna,Vector3(side*.067,.213,-.069),Vector3(.086,.090,.082),_iris)
		_orb(antenna,Vector3(side*.070,.216,-.105),Vector3(.042,.065,.022),_pupil)
		_orb(antenna,Vector3(side*.065,.234,-.113),Vector3(.016,.015,.013),_node_glow)
		_orb(antenna,Vector3(side*.064,.184,-.093),Vector3(.025,.013,.020),_node_glow)
	return root

func slug(seed: int = 0) -> Node3D:
	if _prototype == null:
		_prototype = _make()
	var model := _prototype.duplicate() as Node3D
	model.set_meta("phase",float(posmod(seed,79))*.276)
	model.scale *= .94 + .011 * float(posmod(seed,13))
	pose(model,0.)
	return model

func pose(model: Node3D,time_sec: float,state: String = "idle") -> void:
	if not is_equal_approx(time_sec,_last_pose_clock):
		_last_pose_clock=time_sec
		_gel.set_shader_parameter("sim_time",time_sec)
		_charged.set_shader_parameter("sim_time",time_sec)
	var offset := float(model.get_meta("phase",0.))
	var walking := state in ["moving","move","walk","walking","chase","chasing","seeking"]
	var draining := state in ["drain","draining","feeding","eat","eating","attack","attacking"]
	var ripple := sin(time_sec*(8.9 if walking else 3.2)+offset)
	var wave := (.5+.5*sin(time_sec*14.)) if draining else 0.
	var mantle := model.get_node("Slime") as Node3D
	mantle.scale = Vector3(1.+ripple*.045,1.+ripple*.082 - wave*.10,1.-ripple*.065+wave*.05)
	mantle.rotation.y = (.059 if walking else .025)*ripple
	var head := mantle.get_node("Face") as Node3D
	head.position.z = -.335 - ripple*.03 - wave*.06
	head.rotation.x = (-.19-.24*wave) if draining else -.11*ripple
	for i in 2:
		var part := head.get_node("FeelerL" if i==0 else "FeelerR") as Node3D
		part.rotation.z = (.14+.13*sin(time_sec*4.+offset+i))*signf(.5-i)
		part.rotation.x = .18*sin(time_sec*(8. if walking else 3.)+offset+i) - .40*wave
	var snout := head.get_node("Siphon") as Node3D
	snout.scale = Vector3(1.-.24*wave,1.-.12*wave,1.+1.45*wave)
	var spark := snout.get_node("Spark") as MeshInstance3D
	spark.visible = draining and wave>.26
	if model.get_meta("charged",false) != draining:
		model.set_meta("charged",draining)
		var pulse_material := _charged if draining else _gel
		(mantle.get_node("Mantle") as MeshInstance3D).material_override = pulse_material
		(mantle.get_node("Ridges") as MeshInstance3D).material_override = pulse_material
		(snout.get_node("Lip") as MeshInstance3D).material_override = pulse_material

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_prototype):
		_prototype.free()
