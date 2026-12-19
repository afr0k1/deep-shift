extends RefCounted

const Industrial = preload("res://game/visual/industrial_art.gd")
const Y = Vector3.UP
const Z = Vector3.BACK
const ClassicCrystal := preload("res://game/visual/classic_energy_crystal_art.gd")
var _geo = Industrial.new()
var _seam: ArrayMesh
var _gem: Dictionary = {}

func create_seam() -> Node3D:
	if _seam == null: _seam = _build_seam()
	var model := MeshInstance3D.new()
	model.name = "RechargeSeam"
	model.mesh = _seam
	var marker := Marker3D.new()
	marker.name = "Cradle"
	marker.position = Vector3(.057,.234,.155)
	model.add_child(marker)
	return model

func create_crystal(depleted: bool) -> Node3D:
	if not _gem.has(depleted): _gem[depleted] = _build_gem(depleted)
	var gem := MeshInstance3D.new()
	gem.name = "DischargedEnergyCrystal" if depleted else "ChargedEnergyCrystal"
	gem.mesh = _gem[depleted]
	return gem

func _init_materials() -> void:
	if not _geo.mats.is_empty(): return
	_geo._materials()
	for c in ["2b363c","465965","57737a","45ceb4"]:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(c)
		m.roughness = .29 if _geo.mats.size()>12 else .88
		m.metallic = .10
		if _geo.mats.size()>12:
			m.emission_enabled = true
			m.emission = m.albedo_color
			m.emission_energy_multiplier = .61
		else:
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE*4.2
			m.albedo_texture = _geo.mats[1].albedo_texture
		_geo.mats.append(m)


func _face(k:int,a:Vector3,b:Vector3,c:Vector3,inside:Vector3) -> void:
	var n := (b-a).cross(c-a).normalized()
	if n.dot((a+b+c)/3.0-inside)<0.0: n = -n
	_geo._face(k,a,b,c,c,n)

func _slate(rng:RandomNumberGenerator,p:Vector3,x:float,z:float,h:float,tilt:float) -> void:
	var rows := []
	for j in 3:
		var row := []
		for i in 7:
			var a := i*TAU/7+tilt
			var r := rng.randf_range(.8,1.12)
			var s := [.86,1.0,.62][j] as float
			row.append(p+Vector3(cos(a)*x*r*s+.052*j,
				[0.0,h*.46,h][j]+rng.randf_range(-.10,.10)*h,sin(a)*z*r*s-.015*j))
		rows.append(row)
	var pivot := p+Y*h*.49
	var crown := p+Vector3(.095,h*1.02,-.028)
	for i in 7:
		var k := (i+1)%7
		for j in 2:
			_face(10+rng.randi_range(0,2),rows[j][i],rows[j][k],rows[j+1][i],pivot)
			_face(10+rng.randi_range(0,2),rows[j][k],rows[j+1][k],rows[j+1][i],pivot)
		_face(rng.randi_range(11,12),rows[2][i],rows[2][k],crown,pivot)

func _finish() -> ArrayMesh:
	var result := ArrayMesh.new()
	for st in _geo.buckets.values():
		st.index()
		st.commit(result)
	_geo.buckets.clear()
	return result

func _build_seam() -> ArrayMesh:
	_init_materials()
	var rng := RandomNumberGenerator.new()
	rng.seed = 190638
	_slate(rng,Vector3(-.198,.001,-.077),.161,.247,.442,.17)
	_slate(rng,Vector3(-.064,.001,-.192),.176,.179,.587,.81)
	_slate(rng,Vector3(.181,.001,-.156),.149,.172,.412,.18)
	_slate(rng,Vector3(-.217,.001,.137),.126,.102,.265,1.21)
	_slate(rng,Vector3(.264,.001,.011),.095,.148,.258,1.95)
	_slate(rng,Vector3(.252,.001,.17),.085,.102,.152,.8)
	var p := Vector3(.057,0,.155)
	_geo._disc(10,p+Y*.116,.204,.191,Y,12)
	_geo._disc(1,p+Y*.189,.141,.058,Y,12)
	_geo._disc(0,p+Y*.216,.108,.028,Y,12)
	# Recessed load seat, luminous annulus, and exposed contact screws.
	_geo._turn(13,p,[[.228,.092],[.235,.088],[.235,.065],[.229,.062]],Y,28)
	_geo._disc(0,p+Y*.226,.064,.015,Y,12)
	for i in 6:
		var a := i*TAU/6
		var d := Vector3(cos(a),0,sin(a))
		_geo._disc(4,p+d*.119+Y*.233,.010,.009,Y,8)
		if i%2==0:
			_geo._h(3,p+d*.077+Y*.238,.020,.013,.028,.004,Basis(Y,-a))
	_geo._hose(13,.018,[Vector3(-.176,.360,.113),Vector3(-.131,.475,.015),Vector3(-.025,.488,-.063),Vector3(.022,.52,-.082),Vector3(.083,.454,-.052),Vector3(.141,.388,-.020),Vector3(.132,.313,.036),p+Vector3(.041,.236,-.116)])
	_geo._hose(13,.012,[Vector3(-.135,.478,.013),Vector3(-.201,.403,.055),Vector3(-.236,.356,.072)])
	_geo._hose(6,.009,[Vector3(.122,.399,-.033),Vector3(.201,.375,-.022),Vector3(.229,.322,.013)])
	for s in [-1,1]:
		var q := p+Vector3(s*.121,.198,.01)
		_geo._h(2,q,.07,.07,.141,.025)
		_geo._h(3,q+Y*.026,.052,.025,.104,.012)
		_geo._disc(5,q+Y*.043,.016,.013,Y,12)
	return _finish()

func _build_gem(depleted: bool) -> ArrayMesh:
	return ClassicCrystal.build(.080,.238,depleted)
