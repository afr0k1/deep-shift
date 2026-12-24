extends RefCounted
## Original heavy, six-wheel mining rig. +Z travel; all pivots in model space.
const Industrial = preload("res://game/visual/industrial_art.gd")
const Miner = preload("res://game/visual/crew_renderer_model.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
var _geo = Industrial.new()
var _cache: Dictionary = {}

func create(occupied: bool = true) -> Node3D:
	if _geo.mats.is_empty():
		_geo._materials()
		for value in [Color("1a2529"),Color("384449"),Color("778c8e")]:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = value
			mat.roughness = .73
			mat.metallic = .12
			_geo.mats.append(mat)
	var root := Node3D.new()
	root.name = "ChromeCrusher"
	_attach(root,"Chassis",_part("chassis"))
	var kit := _attach(root,"EngineKit",_part("engine_kit"))
	kit.position=Vector3(.09,.80,-.48)
	kit.hide()
	for sign_ in [-1,1]:
		var suffix := "Left" if sign_<0 else "Right"
		for i in 3:
			var wheel := _attach(root,"Wheel%s%d" % [suffix,i],_part("left" if sign_<0 else "right"))
			wheel.position = Vector3(sign_*.467,.229,.474-i*.454)
	# Upper nose auger: moved only the mechanical module. The original deck,
	# tyres, cab, beam emitter and their transforms stay untouched.
	var mount := _attach(root,"DrillMount",_part("recessed_drill_mount"))
	mount.position = Vector3(-.174,.700,.101)
	var slide := Node3D.new()
	slide.name = "DrillCarriage"
	mount.add_child(slide)
	slide.position.z = .027
	_attach(slide,"SpindleHousing",_part("drill_carriage"))
	var drill := _attach(slide,"DrillHead",_part("drill"))
	# The visible drill keeps the original chrome helical flutes, recomposed
	# as a short high-torque auger. Its rotation still uses the original axis.
	drill.position.z = .027
	drill.scale = Vector3(.78,.78,.370)
	var emitter := _attach(root,"BeamEmitter",_part("emitter"))
	emitter.position = Vector3(-.152,.683,-.167)
	var origin := Marker3D.new()
	origin.name = "BeamOrigin"
	origin.position = Vector3(0,.176,.282)
	emitter.add_child(origin)
	var seat := Marker3D.new()
	seat.name = "Seat"
	seat.position = Vector3(.157,.630,.125)
	root.add_child(seat)
	var driver := Miner.instantiate() as Node3D
	driver.name = "Driver"
	driver.scale = Vector3.ONE*.66
	driver.position = seat.position
	for id in ["LegLeft","LegRight","ArmLeft","ArmRight"]:
		var joint := driver.get_node_or_null(id) as Node3D
		if joint != null: joint.rotation.x = -1.30 if id.begins_with("Leg") else -.65
	driver.visible = occupied
	root.add_child(driver)
	return root

func _attach(parent: Node3D, label: String, mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = label
	m.mesh = mesh
	parent.add_child(m)
	return m

func _part(id: String) -> ArrayMesh:
	if _cache.has(id): return _cache[id]
	_geo.buckets.clear()
	match id:
		"chassis": _chassis()
		"engine_kit": _engine_kit()
		"left": _wheel(-1)
		"right": _wheel(1)
		"recessed_drill_mount": _recessed_drill_mount()
		"drill_carriage": _drill_carriage()
		"drill": _drill()
		"emitter": _emitter()
	var result := ArrayMesh.new()
	for st in _geo.buckets.values():
		st.index()
		st.commit(result)
	_cache[id] = result
	_geo.buckets.clear()
	return result

func _engine_kit() -> void:
	# Two separately finned engine cylinders on an alloy mounting saddle.
	_geo._h(0,Vector3(0,.006,0),.40,.065,.30,.025)
	_geo._h(3,Vector3(0,.040,0),.38,.025,.27,.014)
	for x in [-.109,.109]:
		_geo._disc(10,Vector3(x,.09,0),.073,.245,Z,24)
		_geo._disc(12,Vector3(x,.09,-.132),.079,.024,Z,24)
		_geo._disc(4,Vector3(x,.09,.133),.059,.028,Z,24)
		for j in 5:
			_geo._disc(11,Vector3(x,.09,-.09+j*.044),.082,.016,Z,24)
		_geo._h(2,Vector3(x,.16,-.091),.091,.042,.118,.016)
		_geo._hose(8,.014,[Vector3(x,.15,-.12),Vector3(x,.20,-.08),Vector3(x,.20,.075),Vector3(0,.122,.115)])
	_geo._h(0,Vector3(0,.085,.135),.098,.070,.047,.012)
	_geo._disc(4,Vector3(0,.087,.164),.027,.023,Z,16)

func _chassis() -> void:
	_geo._h(0,Vector3(0,.305,-.01),.883,.181,1.411,.079)
	_geo._h(3,Vector3(0,.429,-.014),.912,.121,1.449,.081)
	_geo._h(1,Vector3(0,.506,-.05),.869,.042,1.343,.066)
	_geo._h(2,Vector3(0,.556,-.223),.839,.081,1.018,.081)
	_geo._h(2,Vector3(-.105,.552,.378),.671,.095,.476,.062)
	_geo._h(3,Vector3(-.09,.591,.488),.585,.047,.240,.046)
	for s_ in [-1,1]:
		var s: float = s_
		var x := s*.402
		_geo._h(0,Vector3(x,.506,-.011),.127,.072,1.292,.031)
		_geo._h(3,Vector3(x,.557,-.011),.149,.033,1.309,.019)
		for j in 7:
			_geo._disc(3,Vector3(x,.584,-.55+j*.178),.029,.025,Y,20)
		for z in [-.566,-.102,.368]:
			_geo._h(2,Vector3(s*.451,.449,z),.084,.095,.222,.027)
			_geo._h(0,Vector3(s*.494,.449,z),.015,.043,.144,.006)
		_geo._h(0,Vector3(s*.317,.504,.680),.186,.104,.110,.026)
		_geo._disc(5,Vector3(s*.325,.516,.740),.043,.022,Z,24)
		_geo._disc(3,Vector3(s*.318,.628,-.581),.046,.029,Y,24)
		_geo._disc(7,Vector3(s*.318,.661,-.581),.026,.041,Y,16)
		_geo._hose(8,.022,[Vector3(s*.318,.580,-.466),Vector3(s*.346,.631,-.334),Vector3(s*.331,.622,-.167),Vector3(s*.302,.562,-.035)])
		_geo._h(0,Vector3(s*.358,.444,-.751),.111,.083,.045,.013)
		_geo._h(7,Vector3(s*.358,.449,-.781),.070,.041,.016,.009)
	# Chunky engine/intake cover and mechanical latches.
	_geo._h(0,Vector3(.019,.625,-.442),.663,.160,.489,.071)
	_geo._h(2,Vector3(.054,.698,-.452),.644,.102,.456,.072)
	_geo._h(1,Vector3(.061,.754,-.436),.443,.029,.302,.038)
	for j in 7:
		_geo._h(0,Vector3(.059,.772,-.548+j*.040),.351,.016,.017,.007)
	for s_ in [-1,1]:
		var x: float = .05+s_*.244
		_geo._disc(4,Vector3(x,.733,-.494),.030,.029,Y,8)
		_geo._disc(3,Vector3(x,.747,-.407),.034,.024,Y,16)
	# Open off-center cabin; keep forward workflow and operator unoccluded.
	_geo._h(2,Vector3(.158,.605,.155),.355,.124,.373,.046)
	_geo._h(0,Vector3(.158,.669,.119),.248,.064,.209,.027)
	_geo._h(0,Vector3(.159,.745,.012),.250,.172,.051,.021,Basis(X,-.12))
	_geo._h(3,Vector3(.173,.715,.315),.298,.114,.092,.032,Basis(X,-.26))
	_geo._h(0,Vector3(.171,.763,.319),.246,.026,.067,.013,Basis(X,-.26))
	for j in 4:
		_geo._h(5,Vector3(.099+j*.051,.78,.316),.019,.008,.021,.005)
	for x in [.007,.309]:
		_geo._hose(4,.019,[Vector3(x,.608,.007),Vector3(x,.775,.015),Vector3(x,.854,.056),Vector3(x,.865,.159)])
	_geo._hose(0,.018,[Vector3(.111,.774,.301),Vector3(.111,.816,.239),Vector3(.215,.816,.237),Vector3(.215,.774,.301)])

# Track-scale tread mesh with clipped side corners and a single raised bevel.
# It avoids four arc interpolants per corner repeated for six wheels.
func _lug(k: int, p: Vector3, w: float, h: float, d: float, basis: Basis) -> void:
	var rings := []
	for j in 3:
		var b := 0.003 if j==2 else 0.0
		var sx := w*.5-b
		var sz := d*.5-b
		var y := [-h*.5,h*.5-.004,h*.5][j] as float
		var clip := 0.005
		var row: Array[Vector3] = []
		for v in [Vector2(sx-clip,sz),Vector2(-sx+clip,sz),Vector2(-sx,sz-clip),Vector2(-sx,-sz+clip),
			Vector2(-sx+clip,-sz),Vector2(sx-clip,-sz),Vector2(sx,-sz+clip),Vector2(sx,sz-clip)]:
			row.append(p+basis*Vector3(v.x,y,v.y))
		rings.append(row)
	for i in 8:
		var j := (i+1)%8
		for row in 2:
			var a: Vector3 = rings[row][i]
			var b: Vector3 = rings[row][j]
			var c: Vector3 = rings[row+1][j]
			var d_: Vector3 = rings[row+1][i]
			var n := (b-a).cross(c-a).normalized()
			if n.dot((a+b+c+d_)*.25-p)<0.0: n = -n
			_geo._face(k,a,b,c,d_,n)
	for i in range(1,7,2):
		_geo._face(k,rings[2][0],rings[2][i],rings[2][i+1],rings[2][i+2],basis*Y)

func _wheel(side: int) -> void:
	var axis := X*side
	_geo._turn(10,Vector3.ZERO,[[-.081,0.],[-.081,.177],[-.067,.200],[-.041,.213],[.041,.213],[.067,.200],[.081,.177],[.081,0.]],axis,44)
	for i in 26:
		var rot := Basis(X,i*TAU/26)
		for s_ in [-1,1]:
			var s: float = s_
			var p := axis*.041*s+rot*Vector3(0,.212,.008*s)
			_lug(11,p,.076,.027,.039,rot*Basis(Y,s*.29))
			_lug(10,axis*.073*s+rot*Vector3(0,.198,.007*s),.026,.018,.042,rot)
	_geo._disc(1,axis*.083,.138,.025,axis,32)
	_geo._disc(0,axis*.100,.114,.021,axis,32)
	_geo._disc(3,axis*.116,.089,.023,axis,24)
	_geo._disc(1,axis*.128,.063,.017,axis,24)
	_geo._disc(2,axis*.141,.041,.018,axis,12)
	_geo._disc(4,axis*.154,.023,.012,axis,8)
	for j in 6:
		_geo._disc(12,axis*.131+Y.rotated(X,j*TAU/6)*.072,.012,.014,axis,10)

func _recessed_drill_mount() -> void:
	_geo._h(0,Vector3(0,-.085,-.029),.370,.196,.202,.049)
	_geo._h(2,Vector3(0,-.022,-.092),.315,.085,.098,.036)
	_geo._disc(3,Z*-.012,.123,.107,Z,16)
	for side in [-1,1]:
		var x: float = side*.126
		_geo._disc(0,Vector3(x,-.076,.045),.036,.135,Z,24)
		_geo._disc(4,Vector3(x,-.076,.112),.027,.017,Z,24)
		_geo._hose(8,.016,[Vector3(x,-.02,-.102),Vector3(x*.98,.030,-.075),Vector3(x*.95,.015,.001)])
		_geo._disc(4,Vector3(x,-.001,-.059),.012,.018,Y,16)
	for x in [-.065,-.031,0.0,.031,.065]:
		_geo._h(3,Vector3(x,.021,-.090),.014,.011,.041,.002,Basis(Y,.30))

func _drill_carriage() -> void:
	_geo._disc(1,Vector3(0,0,-.025),.102,.069,Z,24)
	_geo._disc(3,Vector3(0,0,.015),.104,.035,Z,18)
	_geo._disc(4,Vector3(0,0,.036),.084,.022,Z,24)
	for side in [-1,1]:
		var x: float = side*.126
		_geo._disc(4,Vector3(x,-.076,.005),.018,.151,Z,20)
		_geo._h(0,Vector3(x*.74,-.064,.052),.077,.048,.045,.011)

func _drill() -> void:
	_geo._disc(4,Z*.012,.127,.067,Z,32)
	_geo._disc(1,Z*.063,.150,.053,Z,24)
	_geo._turn(1,Vector3.ZERO,[[.068,.135],[.118,.148],[.216,.123],[.315,.096],[.424,.063],[.514,.019],[.532,0.]],Z,32)
	# Two swept helical flutes. Twin edge surfaces are continuous mesh quads.
	for helix in 2:
		var older: Array[Vector3] = []
		for i in 74:
			var u := float(i)/73.0
			var turn := u*TAU*1.52+helix*PI
			var shell := lerpf(.179,.023,pow(u,1.10))
			var radial := X.rotated(Z,turn)
			var z := .109+u*.415
			var row: Array[Vector3] = [
				radial*shell*.69+Z*(z-.014),radial*shell+Z*(z-.027),
				radial*shell*.98+Z*(z-.003),radial*shell*.72+Z*(z+.021)]
			if not older.is_empty():
				for j in 4:
					var k := (j+1)%4
					var a := older[j]
					var b := row[j]
					var c := row[k]
					var d := older[k]
					var n := (b-a).cross(c-a).normalized()
					_geo._face(4 if j==1 else 1,a,b,c,d,n)
			older = row
	_geo._disc(4,Z*.516,.018,.031,Z,10)

func _emitter() -> void:
	# Amber-backed optical head set apart from the drill's metal gearbox.
	_geo._disc(0,Y*.022,.153,.064,Y,16)
	_geo._disc(3,Y*.059,.139,.028,Y,16)
	_geo._h(2,Vector3(0,.126,.025),.257,.140,.264,.039)
	_geo._h(1,Vector3(0,.175,.094),.237,.113,.238,.035)
	_geo._h(3,Vector3(0,.244,.065),.242,.042,.201,.026)
	for i in 4:
		_geo._h(0,Vector3((i-1.5)*.043,.269,.064),.023,.013,.126,.005,Basis(Y,.42))
	_geo._h(0,Vector3(0,.170,.225),.202,.107,.041,.028)
	_geo._h(2,Vector3(0,.172,.249),.174,.081,.021,.020)
	_geo._h(6,Vector3(0,.174,.262),.117,.049,.015,.013)
	for x in [-.079,.079]:
		_geo._disc(4,Vector3(x,.181,.266),.010,.012,Z,12)
