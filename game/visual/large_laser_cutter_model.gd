extends RefCounted
## Original large six-wheel mining cutter; game-only electronics, +Z travel.
const Geometry = preload("res://game/visual/industrial_art.gd")
const Miner = preload("res://game/visual/crew_renderer_model.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
var _geo = Geometry.new()
var _meshes: Dictionary = {}

func create(occupied: bool = true) -> Node3D:
	if _geo.mats.is_empty():
		_geo._materials()
		for value in [Color("25292b"),Color("434b4c"),Color("405b61")]:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = value
			mat.roughness = .73
			mat.metallic = .21
			_geo.mats.append(mat)
	var root := Node3D.new()
	root.name = "LargeMobileLaserCutter"
	_part(root,"Chassis",_mesh("body"))
	for sign_ in [-1,1]:
		var suffix := "Left" if sign_<0 else "Right"
		for i in 3:
			var wheel := _part(root,"Wheel%s%d" % [suffix,i],_mesh("left" if sign_<0 else "right"))
			wheel.position = Vector3(.452*sign_,.219,.553-i*.514)
	var beam := _part(root,"BeamEmitter",_mesh("head"))
	beam.position = Vector3(0,.499,.323)
	_mark(beam,"BeamOrigin",Vector3(0,.391,.412))
	var secondary:=_part(root,"BeamEmitterSecondary",_mesh("head"))
	secondary.position=Vector3(.25,.499,.323)
	secondary.scale=Vector3.ONE*.62
	_mark(secondary,"BeamOriginSecondary",Vector3(0,.391,.412))
	secondary.hide()
	var seat_point := Vector3(0,.598,-.343)
	_mark(root,"Seat",seat_point)
	var rider := Miner.instantiate() as Node3D
	rider.name = "Driver"
	rider.position = seat_point
	rider.scale = Vector3.ONE*.74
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
	_geo._h(0,Vector3(0,.306,-.003),.983,.204,1.680,.117)
	_geo._h(12,Vector3(0,.442,-.015),.990,.112,1.704,.092)
	_geo._h(2,Vector3(0,.511,-.051),.947,.044,1.584,.077)
	_geo._h(0,Vector3(0,.392,.848),.965,.140,.113,.039)
	_geo._h(3,Vector3(0,.475,.835),.911,.037,.120,.021)
	_geo._h(0,Vector3(0,.387,-.873),.948,.129,.100,.034)
	_geo._h(3,Vector3(0,.457,-.866),.903,.031,.079,.014)
	_geo._stripes(Vector3(0,.48,.853),.610,.071)
	_geo._h(1,Vector3(0,.561,.361),.732,.113,.627,.072)
	_geo._h(0,Vector3(0,.617,.375),.658,.048,.568,.061)
	_geo._h(2,Vector3(0,.563,-.567),.750,.103,.447,.067)
	_geo._h(0,Vector3(0,.624,-.602),.419,.045,.268,.044)
	for i in 6:
		_geo._h(1,Vector3((i-2.5)*.060,.648,-.612),.034,.024,.193,.013)
	_geo._h(2,Vector3(0,.567,-.301),.425,.096,.409,.050)
	_geo._h(0,Vector3(0,.631,-.346),.248,.064,.209,.032)
	_geo._h(0,Vector3(0,.728,-.466),.253,.173,.060,.024,Basis(X,-.12))
	_geo._h(1,Vector3(0,.668,-.116),.335,.108,.122,.037,Basis(X,-.18))
	_geo._h(0,Vector3(0,.727,-.115),.294,.037,.088,.020,Basis(X,-.18))
	for i in 5:
		_geo._h(6,Vector3((i-2)*.044,.746,-.099),.019,.008,.031,.008)
	for side in [-1,1]:
		var s: float = side
		_geo._h(0,Vector3(s*.451,.467,.014),.153,.111,1.513,.040)
		_geo._h(2,Vector3(s*.445,.529,.015),.171,.037,1.469,.033)
		_geo._h(3,Vector3(s*.452,.553,.012),.144,.031,1.408,.024)
		for j in 7:
			_geo._disc(3,Vector3(s*.443,.579,-.563+j*.189),.030,.025,Y,18)
		for z in [-.637,-.109,.466]:
			_geo._h(2,Vector3(s*.492,.425,z),.086,.092,.271,.037)
			_geo._h(0,Vector3(s*.538,.428,z),.028,.051,.157,.013)
		_geo._h(0,Vector3(s*.384,.540,.708),.148,.132,.115,.044)
		_geo._disc(4,Vector3(s*.384,.544,.771),.060,.041,Z,24)
		_geo._disc(5,Vector3(s*.384,.544,.797),.048,.022,Z,20)
		_geo._h(0,Vector3(s*.344,.545,-.799),.162,.097,.080,.027)
		_geo._h(7,Vector3(s*.344,.544,-.848),.100,.046,.023,.013)
		_geo._hose(8,.022,[Vector3(s*.305,.558,-.523),Vector3(s*.359,.644,-.384),Vector3(s*.339,.630,-.113),Vector3(s*.313,.621,.192)])
		_geo._hose(1,.028,[Vector3(s*.235,.572,-.609),Vector3(s*.242,.831,-.592),Vector3(s*.211,1.058,-.553),Vector3(s*.194,1.111,-.480),Vector3(s*.194,1.109,-.269),Vector3(s*.207,1.069,-.212),Vector3(s*.260,.758,-.148),Vector3(s*.275,.595,-.135)])
		_geo._h(3,Vector3(s*.210,1.102,-.377),.111,.055,.284,.024)
		_geo._disc(7,Vector3(s*.212,1.136,-.423),.023,.024,Y,18)
	_geo._hose(1,.029,[Vector3(-.198,1.100,-.472),Vector3(0,1.100,-.472),Vector3(.198,1.100,-.472)])
	_geo._hose(1,.024,[Vector3(-.195,1.097,-.250),Vector3(0,1.097,-.250),Vector3(.195,1.097,-.250)])

func _optic() -> void:
	# Blocky raised periscope head, with a folded below-window heat sink.
	_geo._h(2,Vector3(0,.076,.010),.596,.167,.503,.072)
	_geo._h(0,Vector3(0,.144,.071),.546,.188,.330,.059)
	_geo._h(1,Vector3(0,.230,.071),.431,.321,.302,.062)
	_geo._h(0,Vector3(0,.241,.124),.387,.296,.318,.053)
	_geo._h(3,Vector3(0,.375,.148),.547,.184,.324,.054)
	_geo._h(2,Vector3(0,.449,.163),.563,.072,.325,.043)
	_geo._h(0,Vector3(0,.393,.313),.488,.142,.082,.041)
	_geo._h(1,Vector3(0,.394,.344),.409,.119,.054,.037)
	_geo._h(0,Vector3(0,.392,.366),.345,.096,.033,.026)
	_geo._h(6,Vector3(0,.391,.381),.266,.057,.020,.020)
	_geo._h(2,Vector3(0,.391,.393),.167,.020,.011,.007)
	_geo._stripes(Vector3(0,.249,.294),.360,.060)
	for i in 5:
		_geo._h(0,Vector3((i-2)*.071,.490,.163),.035,.017,.155,.018,Basis(Y,.41))
	for side in [-1,1]:
		var s: float = side
		_geo._h(2,Vector3(s*.265,.265,.042),.140,.291,.289,.045)
		_geo._disc(0,Vector3(s*.328,.264,.052),.093,.037,X*s,24)
		_geo._disc(1,Vector3(s*.352,.264,.052),.064,.023,X*s,24)
		_geo._disc(4,Vector3(s*.366,.263,.052),.036,.016,X*s,12)
		_geo._hose(8,.026,[Vector3(s*.249,.033,-.145),Vector3(s*.290,.082,-.153),Vector3(s*.306,.221,-.096),Vector3(s*.273,.332,-.016)])
		for j in 3:
			_geo._h(1,Vector3(s*.280,.128,.004+j*.060),.053,.066,.029,.010,Basis(X,.12))
		_geo._disc(5,Vector3(s*.198,.393,.370),.020,.020,Z,16)

func _wheel(side: int) -> void:
	var axis := X*side
	_geo._turn(10,Vector3.ZERO,[[-.083,0.],[-.083,.165],[-.065,.193],[-.035,.207],[.035,.207],[.065,.193],[.083,.165],[.083,0.]],axis,38)
	for i in 22:
		var rot := Basis(X,i*TAU/22)
		_geo._h(11,rot*Y*.205,.154,.029,.047,.012,rot*Basis(Y,.26 if i%2==0 else -.26))
	_geo._disc(1,axis*.086,.146,.023,axis,30)
	_geo._disc(0,axis*.100,.114,.021,axis,24)
	_geo._disc(12,axis*.116,.089,.023,axis,24)
	_geo._disc(2,axis*.129,.060,.022,axis,16)
	_geo._disc(4,axis*.145,.025,.014,axis,10)
	for j in 7:
		_geo._disc(4,axis*.131+Y.rotated(X,j*TAU/7)*.074,.009,.012,axis,10)
