extends RefCounted
## Original small mining cutter, inspired by the 1999 PC six-wheel layout.
## Geometry is game art only. Vehicle local forward is +Z.
const Geometry = preload("res://game/visual/industrial_art.gd")
const Miner = preload("res://game/visual/crew_renderer_model.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
var _geo = Geometry.new()
var _meshes: Dictionary = {}

func create(occupied: bool = true) -> Node3D:
	if _geo.mats.is_empty(): _geo._materials()
	var root := Node3D.new()
	root.name = "SmallMobileLaserCutter"
	_part(root,"Chassis",_mesh("body"))
	for sign_ in [-1,1]:
		var suffix := "Left" if sign_<0 else "Right"
		for i in 3:
			var wheel := _part(root,"Wheel%s%d" % [suffix,i],_mesh("left" if sign_<0 else "right"))
			wheel.position = Vector3(.335*sign_,.148,.331-i*.323)
	var beam := _part(root,"BeamEmitter",_mesh("head"))
	beam.position = Vector3(0,.465,.229)
	_mark(beam,"BeamOrigin",Vector3(0,.068,.265))
	var seat_point := Vector3(0,.389,-.236)
	_mark(root,"Seat",seat_point)
	var rider := Miner.instantiate() as Node3D
	rider.name = "Driver"
	rider.position = seat_point
	rider.scale = Vector3.ONE*.62
	rider.visible = occupied
	for id in ["LegLeft","LegRight","ArmLeft","ArmRight"]:
		var joint := rider.get_node_or_null(id) as Node3D
		if joint != null:
			joint.rotation.x = -1.30 if id.begins_with("Leg") else -.65
	root.add_child(rider)
	return root

func _part(parent: Node3D, label: String, mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = label
	m.mesh = mesh
	parent.add_child(m)
	return m

func _mark(parent: Node3D, label: String, offset: Vector3) -> void:
	var m := Marker3D.new()
	m.name = label
	m.position = offset
	parent.add_child(m)

func _mesh(key: String) -> ArrayMesh:
	if _meshes.has(key): return _meshes[key]
	_geo.buckets.clear()
	match key:
		"body": _body()
		"head": _optic()
		"left": _wheel(-1)
		"right": _wheel(1)
	var result := ArrayMesh.new()
	for st in _geo.buckets.values():
		st.index()
		st.commit(result)
	_meshes[key] = result
	_geo.buckets.clear()
	return result

func _body() -> void:
	_geo._h(0,Vector3(0,.214,-.008),.642,.139,1.091,.066)
	_geo._h(2,Vector3(0,.303,-.016),.728,.094,1.098,.080)
	_geo._h(1,Vector3(0,.354,-.010),.705,.034,1.036,.051)
	_geo._h(3,Vector3(0,.388,.307),.567,.106,.404,.058)
	_geo._h(2,Vector3(0,.439,.267),.466,.043,.303,.041)
	_geo._h(0,Vector3(0,.244,.552),.635,.088,.090,.027)
	_geo._stripes(Vector3(0,.291,.554),.444,.059)
	_geo._h(2,Vector3(0,.403,-.383),.570,.119,.294,.046)
	_geo._h(1,Vector3(0,.465,-.395),.537,.029,.264,.039)
	for i in 5: _geo._h(0,Vector3((i-2)*.079,.485,-.443),.036,.021,.083,.012)
	_geo._h(0,Vector3(0,.397,-.239),.224,.064,.198,.034)
	_geo._h(0,Vector3(0,.476,-.341),.223,.154,.059,.022,Basis(X,-.2))
	_geo._h(3,Vector3(0,.465,-.071),.295,.104,.116,.026,Basis(X,-.14))
	_geo._h(0,Vector3(0,.506,-.052),.236,.028,.075,.014,Basis(X,-.24))
	for i in 4:
		_geo._h(6,Vector3((i-1.5)*.043,.522,-.053),.018,.006,.020,.004)
	_geo._hose(1,.011,[Vector3(-.052,.509,-.104),Vector3(-.052,.531,-.139),Vector3(.052,.531,-.139),Vector3(.052,.509,-.104)])
	for side in [-1,1]:
		var s: float = side
		_geo._h(1,Vector3(s*.341,.325,-.026),.145,.052,.985,.037)
		_geo._h(2,Vector3(s*.353,.357,-.037),.141,.037,.951,.025)
		for j in 5:
			_geo._disc(2,Vector3(s*.350,.383,-.392+j*.168),.022,.023,Y,16)
		_geo._h(0,Vector3(s*.290,.380,.418),.111,.097,.117,.034)
		_geo._disc(1,Vector3(s*.290,.386,.473),.045,.033,Z,24)
		_geo._disc(5,Vector3(s*.290,.386,.494),.033,.017,Z,18)
		_geo._h(3,Vector3(s*.245,.407,-.454),.091,.038,.123,.023)
		_geo._disc(7,Vector3(s*.245,.432,-.456),.022,.021,Y,16)
		_geo._hose(4,.016,[Vector3(s*.177,.412,-.322),Vector3(s*.174,.539,-.323),Vector3(s*.174,.576,-.273),Vector3(s*.164,.562,-.180)])
		_geo._hose(8,.020,[Vector3(s*.281,.398,-.359),Vector3(s*.256,.482,-.306),Vector3(s*.258,.427,.051),Vector3(s*.205,.477,.154)])
		for z in [-.468,.007,.421]:
			_geo._h(0,Vector3(s*.419,.321,z),.033,.063,.110,.013)
			_geo._disc(4,Vector3(s*.441,.327,z),.015,.014,X*s,12)

func _optic() -> void:
	_geo._disc(1,Vector3(0,.001,-.034),.170,.064,Y,16)
	_geo._disc(0,Vector3(0,.026,-.036),.145,.038,Y,16)
	_geo._h(2,Vector3(0,.076,.018),.367,.176,.322,.055)
	_geo._h(3,Vector3(0,.151,-.006),.379,.069,.271,.039)
	_geo._stripes(Vector3(0,.191,.009),.311,.092)
	_geo._h(0,Vector3(0,.072,.178),.328,.134,.069,.037)
	_geo._h(1,Vector3(0,.072,.200),.286,.103,.057,.032)
	_geo._h(0,Vector3(0,.069,.227),.224,.079,.025,.023)
	# Ribbed lime optics are inset and centered in a chunky charcoal window.
	_geo._h(2,Vector3(0,.069,.237),.189,.068,.015,.020)
	_geo._h(6,Vector3(0,.068,.246),.130,.043,.015,.015)
	for x in [-.045,-.015,.015,.045]:
		_geo._h(2,Vector3(x,.067,.254),.005,.034,.006,.002)
	for side in [-1,1]:
		var s: float = side
		_geo._disc(1,Vector3(s*.176,.081,.015),.055,.052,X*s,20)
		_geo._disc(4,Vector3(s*.206,.081,.015),.030,.018,X*s,10)
		_geo._hose(0,.017,[Vector3(s*.134,.014,-.102),Vector3(s*.183,.040,-.061),Vector3(s*.177,.048,.045)])
		for z in [-.099,-.059,.028,.089]:
			_geo._h(0,Vector3(s*.113,.172,z),.064,.024,.021,.007)

func _wheel(side: int) -> void:
	var axis := X*side
	_geo._turn(0,Vector3.ZERO,[[-.067,0],[-.067,.106],[-.054,.129],[-.033,.136],[.033,.136],[.057,.128],[.067,.105],[.067,0]],axis,28)
	for i in 17:
		var rot := Basis(X,i*TAU/17)
		_geo._h(0,rot*Y*.138,.118,.020,.036,.009,rot*Basis(Y,.21 if i%2==0 else -.21))
	_geo._disc(1,axis*.068,.104,.020,axis,24)
	_geo._disc(0,axis*.081,.085,.016,axis,24)
	_geo._disc(3,axis*.092,.060,.019,axis,24)
	_geo._disc(2,axis*.103,.039,.014,axis,16)
	_geo._disc(4,axis*.113,.017,.013,axis,8)
	for i in 5:
		_geo._disc(1,axis*.104+Y.rotated(X,i*TAU/5)*.049,.008,.010,axis,10)
