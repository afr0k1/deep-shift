extends SceneTree
## The refreshed meshes remain native, articulated, and mount compatible.
const C := preload("res://game/visual/crew_art.gd")
const B := preload("res://game/visual/industrial_art.gd")

func _initialize() -> void:
	var crew := C.new()
	for name in ["small_digger","small_truck","loader_dozer","granite_grinder","hover_scout","tunnel_scout","rapid_rider"]:
		var vehicle: Node3D = crew.vehicle(name)
		assert(vehicle.find_child("Driver",true,false) != null)
		var anchors: Array = {
			"small_digger":["Wheel0","Wheel1","Wheel2","Wheel3"],
			"small_truck":["Wheel0","Wheel1","Wheel2","Wheel3","TipBed"],
			"loader_dozer":["LoaderBoom","Blade","Wheel0","Wheel1","Wheel2","Wheel3"],
			"granite_grinder":["FootLeft","FootRight"],
			"hover_scout":["HoverRotorLeft","HoverRotorRight"],
			"tunnel_scout":["MainRotor","ThrusterLeft","ThrusterRight"],
			"rapid_rider":["Passenger","Propeller"]
		}[name]
		for anchor in anchors:
			assert(vehicle.find_child(anchor,true,false) != null, name+" misses "+anchor)
		for mesh in vehicle.find_children("*","MeshInstance3D",true,false):
			assert(mesh.mesh != null and mesh.mesh.get_surface_count() > 0)
		vehicle.free()
	var art := B.new()
	for name in B.BLENDER_MODELS:
		var model: MeshInstance3D = art.building(name,true)
		var bounds := model.mesh.get_aabb()
		assert(bounds.has_volume() and bounds.size.x < 1.01 and (bounds.size.z>1.9 and bounds.size.z<2.01 if name=="ore_refinery_expanded" else bounds.size.z<1.01),name+" invalid footprint")
		model.free()
	print("MODEL_PASS_OK: seven vehicle rigs, four-wheel loader hardware, crew seats, and eight Blender building footprints including expanded refinery")
	quit(0)
