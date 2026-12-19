extends SceneTree

const Crew = preload("res://game/visual/crew_art.gd")
const Buildings = preload("res://game/visual/industrial_art.gd")

func _initialize() -> void:
	var crew = Crew.new()
	var miner: Node3D = crew.miner()
	var good := _check(_triangles(miner) > 5000 and miner.has_node("LegLeft") and miner.has_node("ArmRight"),
		"minifigure loads its exported mesh and retains gait pivots")
	miner.free()
	for id in ["small_digger","granite_grinder"]:
		var vehicle: Node3D = crew.vehicle(id)
		var rotor := vehicle.find_child("Bit",true,false) as Node3D
		good = _check(rotor != null and _triangles(vehicle) > 8000 and _triangles(rotor) > 256,
			id + " has imported body and separately animatable drill") and good
		if id == "granite_grinder":
			good = _check(vehicle.find_child("FootLeft",true,false) != null and vehicle.find_child("FootRight",true,false) != null,
				"Granite Grinder has two articulated walking feet") and good
		good = _check(vehicle.find_child("Driver",true,false) != null,"drill vehicle has a visible minifigure driver") and good
		vehicle.free()
	var truck := crew.vehicle("small_truck")
	good = _check(truck.find_child("Wheel0",true,false) != null and truck.find_child("Wheel3",true,false) != null,
		"truck has four driven wheel pivots") and good
	good = _check(truck.find_child("TipBed",true,false) != null and truck.find_child("OreLoad",true,false) != null,
		"new truck preserves cargo and tipping geometry") and good
	truck.free()
	var rider := crew.vehicle("rapid_rider")
	good = _check(rider.find_child("Propeller",true,false) != null and rider.find_child("Passenger",true,false) != null,
		"new Rapid Rider preserves propeller and ferry passenger pivots") and good
	rider.free()
	var structures = Buildings.new()
	for id in ["tool_store","power_station","teleport_pad","support_station"]:
		var active: Node3D = structures.building(id,true)
		var idle: Node3D = structures.building(id,false)
		var active_stats := _triangles(active)
		good = _check(active_stats >= 5000 and active_stats == _triangles(idle),
			id + " retains a consistent model in both power states") and good
		if id in ["teleport_pad","support_station"]:
			var lit_plinth := _foundation_material(active as MeshInstance3D)
			var idle_plinth := _foundation_material(idle as MeshInstance3D)
			good = _check(lit_plinth != null and lit_plinth == idle_plinth,
				"the matte machine foundation does not change or light up with the machine") and good
		active.free()
		idle.free()
	if good:
		print("BLENDER_ASSET_RIG_AND_BUILDINGS_OK")
	quit(0 if good else 1)

func _foundation_material(model: MeshInstance3D) -> ShaderMaterial:
	for i in model.mesh.get_surface_count():
		var material := model.mesh.surface_get_material(i) as ShaderMaterial
		if material != null and material.shader.resource_path.ends_with("/teleport_foundation.gdshader"):
			return material
	return null

func _triangles(node: Node) -> int:
	if node == null:
		return 0
	var result := 0
	if node is MeshInstance3D and node.mesh != null:
		for i in node.mesh.get_surface_count():
			var array: Array = node.mesh.surface_get_arrays(i)
			var indices: Variant = array[Mesh.ARRAY_INDEX]
			var vertices: Variant = array[Mesh.ARRAY_VERTEX]
			result += floori((indices.size() if indices != null and not indices.is_empty() else vertices.size()) / 3.0)
	for child in node.get_children():
		result += _triangles(child)
	return result

func _check(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
	return condition
