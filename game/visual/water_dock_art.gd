extends RefCounted
## Open ship-launch gantry; the reserved water berth points toward local +Z.
const BLENDER_PREFIX = "res://game/assets/buildings/docks_"
var _materials := {}
const FOUNDATION := preload("res://game/visual/teleport_foundation.gdshader")
const FOUNDATION_GRAIN := preload("res://game/visual/cave_stone.png")
var _foundation:ShaderMaterial

func _authored(powered: bool, level: int) -> Node3D:
	var pack = load(BLENDER_PREFIX+str(clampi(level,1,2))+".glb")
	if not pack is PackedScene: return null
	var root: Node3D = pack.instantiate()
	root.name = "DockGantry"
	for part in root.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var source: StandardMaterial3D = part.mesh.surface_get_material(i)
			if source.resource_name=="FoundationConcrete":
				if _foundation==null:
					_foundation=ShaderMaterial.new()
					_foundation.shader=FOUNDATION
					_foundation.set_shader_parameter("grain",FOUNDATION_GRAIN)
				part.set_surface_override_material(i,_foundation)
			elif not powered and source.emission_enabled:
				var p = source.duplicate()
				p.emission_enabled = false
				p.albedo_color = Color("655343")
				part.set_surface_override_material(i,p)
	return root
var _box := BoxMesh.new()
var _round := CylinderMesh.new()

func _material(color: String, on: bool) -> StandardMaterial3D:
	var key := color + str(on)
	if not _materials.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		mat.roughness = 0.62
		mat.metallic = 0.44
		mat.emission_enabled = on
		if on:
			mat.emission = Color(color)
			mat.emission_energy_multiplier = 1.15
		_materials[key] = mat
	return _materials[key]

func _part(dock: Node3D, at: Vector3, size: Vector3, color: String, lit := false, round_shape := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _round if round_shape else _box
	part.material_override = _material(color,lit)
	dock.add_child(part)
	part.position = at
	part.scale = size
	return part

func dock(powered: bool, level: int) -> Node3D:
	var authored := _authored(powered,level)
	if authored != null: return authored
	var root := Node3D.new()
	var status := "51efd5" if powered else "b76b37"
	_round.height = 1.0
	_round.radial_segments = 8
	_part(root,Vector3(0,0.070,-0.11),Vector3(0.90,0.14,0.72),"273f49")
	_part(root,Vector3(0,0.148,-0.08),Vector3(0.92,0.045,0.78),"486775")
	_part(root,Vector3(0,0.163,0.40),Vector3(0.56,0.045,0.31),"526875").rotation.x = 0.13
	for i in range(10):
		var z := float(i)*0.073-0.40
		_part(root,Vector3(0,0.176,z),Vector3(0.81,0.014,0.020),"283e4c")
	for i in range(5):
		_part(root,Vector3(0,0.172,0.28+i*0.047),Vector3(0.51,0.014,0.016),"233740")
	for x in [-0.40,0.40]:
		_part(root,Vector3(x,0.204,0.33),Vector3(0.11,0.037,0.15),"cf963e")
		for z in [-0.36,0.15]:
			_part(root,Vector3(x,0.283,z),Vector3(0.043,0.23,0.043),"324b56",false,true)
		_part(root,Vector3(x,0.393,-0.10),Vector3(0.043,0.037,0.57),"647a82")
	for x in [-0.256,0.256]:
		_part(root,Vector3(x,0.083,0.51),Vector3(0.108,0.14,0.081),"253849",false,true)
		_part(root,Vector3(x,0.157,0.51),Vector3(0.16,0.036,0.099),"283640")
		_part(root,Vector3(x,0.181,0.51),Vector3(0.102,0.018,0.055),status,powered)
	_part(root,Vector3(-0.253,0.292,-0.265),Vector3(0.202,0.24,0.19),"304e60")
	_part(root,Vector3(-0.253,0.423,-0.254),Vector3(0.167,0.024,0.122),"96aeb6").rotation.x = 0.16
	_part(root,Vector3(-0.253,0.438,-0.235),Vector3(0.109,0.018,0.059),status,powered)
	if level >= 2:
		_part(root,Vector3(-0.383,0.57,-0.27),Vector3(0.037,0.40,0.037),"516e7b",false,true)
		_part(root,Vector3(-0.383,0.77,-0.27),Vector3(0.082,0.061,0.082),status,powered,true)
	return root

# The retail wet tile is open water, not a long finger pier.
# Short independently authored bumpers at the quay edge mark the berth
# without covering the actual boat's hull or changing collision.
const BerthGeometry = preload("res://game/visual/industrial_art.gd")
var _berth := BerthGeometry.new()
var _berth_meshes: Dictionary = {}

func berth_extension(powered: bool) -> Node3D:
	var root := MeshInstance3D.new()
	root.name = "BerthExtension"
	if not _berth_meshes.has(powered):
		if _berth.mats.is_empty(): _berth._materials()
		_berth.buckets.clear()
		_build_berth(powered)
		var merged := ArrayMesh.new()
		for st in _berth.buckets.values():
			st.index()
			st.commit(merged)
		_berth.buckets.clear()
		_berth_meshes[powered] = merged
	root.mesh = _berth_meshes[powered]
	return root

func _build_berth(powered: bool) -> void:
	var y := Vector3.UP
	var x := Vector3.RIGHT
	for n in [-1,1]:
		var s:float=n
		var edge:=Vector3(s*.414,0,0)
		# Short quay rubbing strips and tiedowns. The center and most of
		# the adjacent water cell remain unoccupied.
		_berth._h(0,edge+Vector3(0,.055,.541),.106,.084,.144,.017)
		_berth._h(1,edge+Vector3(0,.105,.541),.100,.034,.143,.016)
		_berth._disc(0,edge+Vector3(0,.142,.55),.037,.043,y,16)
		_berth._disc(3,edge+Vector3(0,.169,.55),.024,.019,y,16)
		_berth._h(0,edge+Vector3(-s*.041,.08,.56),.028,.075,.096,.014)
		_berth._disc(5 if powered else 8,edge+Vector3(0,.182,.55),.015,.009,y,16)
