extends RefCounted
## Embedded output-contact rails for the stored-crystal practice generator.
## Static lenses, no extra light node, animation, or new pick footprint.

var _rail_back := BoxMesh.new()
var _rail_lens := BoxMesh.new()
var _socket := StandardMaterial3D.new()
var _live := StandardMaterial3D.new()
var _dead := StandardMaterial3D.new()

func _init() -> void:
	_rail_back.size = Vector3(.384,.025,.077)
	_rail_lens.size = Vector3(.108,.010,.058)
	_socket.albedo_color = Color("#19262b")
	_socket.roughness = .61
	_socket.metallic = .25
	_live.albedo_color = Color("#37b9ad")
	_live.emission_enabled = true
	_live.emission = Color("#38e6ce")
	_live.emission_energy_multiplier = 1.18
	_live.roughness = .38
	_dead.albedo_color = Color("#2d5454")
	_dead.roughness = .51
	_rail_back.material = _socket

func create(powered: bool) -> Node3D:
	var bus := Node3D.new()
	bus.name = "ReserveOutputContacts"
	for side in 4:
		var frame := Node3D.new()
		frame.rotation.y = TAU*float(side)/4.0
		bus.add_child(frame)
		_piece(frame,_rail_back,Vector3(0,.202,.350))
		for terminal in [-.121,0.0,.121]:
			var contact := _piece(frame,_rail_lens,Vector3(terminal,.217,.350))
			contact.material_override = _live if powered else _dead
	return bus

func _piece(parent: Node3D, mesh: Mesh, point: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = point
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part
