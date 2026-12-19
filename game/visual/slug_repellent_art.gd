extends RefCounted
## Compact in-game floor prop. All geometry is original; no functional hardware.
const Geometry = preload("res://game/visual/industrial_art.gd")
const Y = Vector3.UP
const Z = Vector3.BACK
var _geo = Geometry.new()
var _cache: Dictionary = {}

func create() -> Node3D:
	if _geo.mats.is_empty():
		_geo._materials()
		var cyan := StandardMaterial3D.new()
		cyan.albedo_color = Color("49bbbd")
		cyan.emission_enabled = true
		cyan.emission = Color("5adede")
		cyan.emission_energy_multiplier = .66
		cyan.roughness = .32
		_geo.mats.append(cyan)
	var root := Node3D.new()
	root.name = "SlugRepellent"
	_attach(root,"Housing",_mesh(false))
	var status := _attach(root,"StatusLight",_mesh(true))
	status.position = Vector3(.149,.154,-.125)
	var wave := Marker3D.new()
	wave.name = "WaveOrigin"
	wave.position = Vector3(0,.239,-.018)
	root.add_child(wave)
	return root

func _attach(parent: Node3D, label: String, mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = label
	m.mesh = mesh
	parent.add_child(m)
	return m

func _mesh(status: bool) -> ArrayMesh:
	if _cache.has(status): return _cache[status]
	_geo.buckets.clear()
	if status:
		_geo._disc(10,Y*.009,.019,.016,Y,18)
		_geo._disc(10,Y*.018,.013,.008,Y,16)
	else:
		_housing()
	var result := ArrayMesh.new()
	for st in _geo.buckets.values():
		st.index()
		st.commit(result)
	_cache[status] = result
	_geo.buckets.clear()
	return result

func _housing() -> void:
	_geo._h(0,Vector3(0,.031,0),.462,.058,.448,.077)
	_geo._h(1,Vector3(0,.059,0),.474,.031,.459,.077)
	_geo._h(2,Vector3(0,.093,-.012),.413,.070,.378,.058)
	_geo._h(3,Vector3(0,.133,-.012),.385,.045,.346,.057)
	_geo._h(0,Vector3(0,.117,.169),.239,.049,.043,.018)
	_geo._h(10,Vector3(0,.119,.193),.139,.018,.009,.006)
	for s_ in [-1,1]:
		var s: float = s_
		_geo._h(8,Vector3(s*.183,.098,-.066),.064,.078,.183,.026)
		_geo._h(3,Vector3(s*.212,.109,-.066),.025,.055,.139,.009)
		for z in [-.142,.092]:
			_geo._disc(1,Vector3(s*.147,.147,z),.023,.022,Y,12)
			_geo._disc(4,Vector3(s*.147,.159,z),.011,.010,Y,8)
		for j in 3:
			_geo._h(0,Vector3(s*.176,.159,-.008+j*.034),.034,.015,.013,.004)
	_geo._disc(0,Vector3(0,.156,-.018),.139,.037,Y,16)
	_geo._disc(8,Vector3(0,.179,-.018),.130,.032,Y,16)
	_geo._disc(2,Vector3(0,.202,-.018),.113,.029,Y,24)
	_geo._disc(0,Vector3(0,.218,-.018),.097,.017,Y,24)
	# Fully enclosed face; two cyan lines are recessed decorative rings.
	_geo._turn(10,Vector3(0,0,-.018),[[.226,.099],[.232,.095],[.232,.086],[.226,.083]],Y,28)
	_geo._turn(10,Vector3(0,0,-.018),[[.226,.066],[.232,.063],[.232,.058],[.226,.055]],Y,28)
	_geo._disc(2,Vector3(0,.229,-.018),.047,.015,Y,18)
	_geo._disc(1,Vector3(0,.237,-.018),.027,.007,Y,18)
	_geo._disc(0,Vector3(.149,.146,-.125),.026,.018,Y,16)
