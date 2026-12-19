extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var truck := Vector2i(5,0)
	var park := Vector2i(2,0)
	sim.load_mission({"rows":["BW....","W....."],"goal":99,"ore":7,"crystals":3,"strict_driver":true,
		"starting_vehicle":"hover_scout","parked_vehicles":[{"cell":truck,"kind":"small_truck","upgraded":true}]})
	assert(sim.vehicle_parking and sim.workers[0].vehicle == "hover_scout" and sim.workers[0].driver)
	sim.request_move(0,park)
	sim.advance(2.0)
	sim.request_dismount(0)
	assert(sim.parked_vehicles[park].kind == "hover_scout" and sim.workers[0].vehicle == "")
	sim.request_parked_board(1,truck)
	assert(sim.workers[1].state == "idle")
	sim.fog_enabled = true
	sim.revealed[truck] = true
	sim.request_parked_board(0,truck)
	assert(sim.workers[0].state == "idle")
	for tile in sim.cells:
		sim.revealed[tile] = true
	sim.request_parked_board(0,truck)
	sim.advance(0.35)
	assert(sim.workers[0].state == "boarding_parked" and sim.parked_vehicles.has(truck))
	var file := "user://parked_vehicle_test.rrs"
	assert(Save.write_slot("m-parked",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.advance(5.0)
	assert(sim.workers[0].vehicle == "small_truck" and sim.workers[0].vehicle_upgraded and not sim.parked_vehicles.has(truck))
	sim.request_dismount(0)
	assert(sim.parked_vehicles[truck].upgraded and not sim.workers[0].has("vehicle_upgraded"))
	sim.request_dismount(0)
	assert(sim.parked_vehicles.size() == 2 and sim.ore == 7 and sim.crystals == 3)
	Save.delete_slot(file)
	print("PASS: real parked vehicle handoff, role/fog checks, save, upgrades persist and no double rig")
	quit()
