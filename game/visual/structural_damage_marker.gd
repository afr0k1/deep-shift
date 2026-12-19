extends Node3D
## World-space repair tag. Its origin is the finished model's roof, not the tile.
## Parent visibility controls whether this is shown through fog at all.
var _head: Node3D

var _glint: StandardMaterial3D
var _pockets: Array[MeshInstance3D] = []
var _full: StandardMaterial3D
var _spent: StandardMaterial3D
var _health := 100
var _phase := 0.0

func configure(integrity: int, cell_size: float) -> void:
	_health = clampi(integrity,0,100)
	if _head == null: _construct()
	scale = Vector3.ONE*maxf(0.01,cell_size)
	visible = _health < 100
	set_process(visible)
	var critical := _health <= 35
	var c := Color("ff5638") if critical else Color("ffb336")
	_glint.albedo_color = c
	_glint.emission = c
	var segments := clampi(ceili(_health/20.0),0,5)
	for i in _pockets.size():
		_pockets[i].material_override = _full if i % 5 < segments else _spent

func _mat(c: Color, emissive: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.43
	if emissive > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emissive
	return m

func _part(p: Vector3, mesh: Mesh, m: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = m
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(part)
	part.position = p
	return part

func _disc(p: Vector3, r: float, h: float, m: Material, taper: float = 1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r*taper
	mesh.bottom_radius = r
	mesh.height = h
	mesh.radial_segments = 24
	mesh.rings = 1
	return _part(p,mesh,m)

func _construct() -> void:
	_head = Node3D.new()
	_head.name = "ServiceScanner"
	add_child(_head)
	var body := _mat(Color("29343a"))
	var metal := _mat(Color("79929b"))
	var warning := _mat(Color("ff9c27"),0.6)
	_glint = _mat(Color("ffbb32"),1.5)
	_full = _mat(Color("ffc970"),1.0)
	_spent = _mat(Color("53342c"))
	_disc(Vector3(0,0.038,0),0.027,0.072,metal)
	_disc(Vector3(0,0.083,0),0.122,0.042,body)
	_disc(Vector3(0,0.111,0),0.128,0.024,warning)
	_disc(Vector3(0,0.133,0),0.105,0.030,body,0.85)
	_disc(Vector3(0,0.176,0),0.067,0.062,_glint,0.66)
	_disc(Vector3(0,0.207,0),0.045,0.019,metal,0.78)
	# Opposing health-strip faces make the sign readable after orbiting the mine.
	var back := BoxMesh.new()
	back.size = Vector3(0.219,0.053,0.066)
	_part(Vector3(0,0.13,0),back,body).rotation.y = PI*0.25
	var pip := BoxMesh.new()
	pip.size = Vector3(0.029,0.021,0.005)
	var yaw := Basis.from_euler(Vector3(0,PI*0.25,0))
	for i in range(5):
		_pockets.append(_part(yaw*Vector3((i-2)*0.036,0.128,0.034),pip,_spent))
		_pockets.back().rotation.y = PI*0.25
	# Both signs show the same segment pattern using the same index modulo five.
	for i in range(5):
		var sign := _part(yaw*Vector3((2-i)*0.036,0.128,-0.034),pip,_spent)
		sign.rotation.y = PI*0.25
		_pockets.append(sign)

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_phase = fmod(_phase+dt,12.0)
	var beat := sin(_phase*(TAU*1.35 if _health <= 35 else TAU*0.72))*0.5+0.5
	_glint.emission_energy_multiplier = 1.0+beat*beat*1.75
