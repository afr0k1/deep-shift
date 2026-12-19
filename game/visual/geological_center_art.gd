extends RefCounted

## Own Blender parts, separated at turntable for existing powered scanner.
const BODY := preload("res://game/assets/geological_center_body.glb")
const SENSOR := preload("res://game/assets/geological_center_dish.glb")
const FOUNDATION := preload("res://game/visual/teleport_foundation.gdshader")
const FOUNDATION_GRAIN := preload("res://game/visual/cave_stone.png")
var _body := {}
var _sensor := {}
var _foundation: ShaderMaterial
var paused := false

class RadarDrive extends Node3D:
	var active := false
	var sweep := PI*.22
	var host: RefCounted
	func _ready() -> void:
		set_process(active)
	func _process(dt: float) -> void:
		if active and not host.paused and is_visible_in_tree():
			sweep = fmod(sweep+dt*.39,TAU)
			rotation.y = sweep

func create(powered: bool, extended := false) -> Node3D:
	var key := [powered,extended]
	if not _body.has(key):
		_body[key] = _pack(BODY,powered,extended)
	if not _sensor.has(powered):
		_sensor[powered] = _pack(SENSOR,powered)
	var root := Node3D.new()
	root.name = "GeologicalCenter"
	root.set_meta("pick_extents",Vector3(.85,1.30,.95))
	root.add_child(_part("SurveyBase",_body[key]))
	var turntable := RadarDrive.new()
	turntable.name = "RadarDrive"
	turntable.active = powered
	turntable.host = self
	turntable.rotation.y = turntable.sweep
	turntable.position = Vector3(0,.784,-.224)
	root.add_child(turntable)
	turntable.set_process(powered)
	turntable.add_child(_part("ScanningDish",_sensor[powered]))
	return root

func _part(label_text: String, mesh: Mesh) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = label_text
	item.mesh = mesh
	return item

func _pack(source: PackedScene, powered: bool, omit_foundation := false) -> ArrayMesh:
	# Exporter joined meshes by material. Collapse into one local body/dish
	# while retaining separate materials and the independent turntable anchor.
	var root:Node3D = source.instantiate()
	var baked := ArrayMesh.new()
	for part in root.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var material:StandardMaterial3D=part.mesh.surface_get_material(i)
			if omit_foundation and material.resource_name in ["FoundationConcrete","FoundationRim"]:
				continue
			var arr:Array = part.mesh.surface_get_arrays(i)
			var vertices:PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var normals:PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for v in vertices.size():
				vertices[v] = part.transform*vertices[v]
				normals[v] = (part.transform.basis*normals[v]).normalized()
			arr[Mesh.ARRAY_VERTEX]=vertices
			arr[Mesh.ARRAY_NORMAL]=normals
			baked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
			if not powered and material.emission_enabled:
				material=material.duplicate()
				material.emission_enabled=false
				material.albedo_color=material.albedo_color.darkened(.68)
			if material.resource_name=="FoundationConcrete":
				baked.surface_set_material(baked.get_surface_count()-1,_foundation_material())
			else:
				baked.surface_set_material(baked.get_surface_count()-1,material)
	root.free()
	return baked


func _foundation_material() -> ShaderMaterial:
	if _foundation==null:
		_foundation=ShaderMaterial.new()
		_foundation.shader=FOUNDATION
		_foundation.set_shader_parameter("grain",FOUNDATION_GRAIN)
	return _foundation

# The clear front block and the scanner share one slab. Visual bounds of the
# scanner are measured separately so the empty approach isn't a tall pick box.
func extended_foundation(finished: bool, powered := false) -> Node3D:
	var root := Node3D.new()
	root.name = "SurveyFoundation"
	var rim := StandardMaterial3D.new()
	rim.albedo_color=Color("858b87") if finished else Color("4c5452")
	rim.roughness=.82
	var top: Material = _foundation_material() if finished else rim
	_slab(root,"BaseRim",Vector3(.90,.052,1.96),Vector3(0,.026,.50),rim)
	_slab(root,"ConcreteApron",Vector3(.88,.040,1.94),Vector3(0,.067,.50),top)
	if finished:
		var edge := StandardMaterial3D.new()
		edge.albedo_color=Color("69bfc8") if powered else Color("4a5656")
		edge.emission_enabled=powered
		edge.emission=Color("5eb6d1")
		edge.emission_energy_multiplier=.45
		edge.roughness=.68
		for x in [-.454,.454]:
			_slab(root,"PowerContact",Vector3(.012,.012,1.96),Vector3(x,.018,.50),edge)
		for z in [-.484,1.484]:
			_slab(root,"PowerContactEnd",Vector3(.90,.012,.012),Vector3(0,.018,z),edge)
	if not finished:
		var marker := StandardMaterial3D.new()
		marker.albedo_color=Color("d5ac42")
		for z in [-.36,.40,1.34]:
			for x in [-.37,.37]:
				_slab(root,"SurveyStake",Vector3(.09,.045,.09),Vector3(x,.104,z),marker)
	return root

func _slab(parent: Node3D,label_text:String,size:Vector3,at:Vector3,material:Material) -> void:
	var box:=BoxMesh.new()
	box.size=size
	box.material=material
	var item:=_part(label_text,box)
	item.position=at
	parent.add_child(item)
