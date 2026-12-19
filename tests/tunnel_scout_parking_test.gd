extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var water := Vector2i(3,0)
	var dry := Vector2i(5,0)
	sim.load_mission({"rows":["BW.~~..", "W......"],"goal":99,"ore":7,"crystals":3,"strict_driver":true,
		"starting_vehicle":"tunnel_scout","cargo_carrier_cell":water})
	sim.workers[1]["driver"] = true
	sim.fog_enabled = true
	for cell in sim.cells:
		sim.revealed[cell] = true
	assert(sim.workers[0].pilot and not sim.workers[0].get("driver",false))
	sim.request_move(0,water)
	sim.advance(2.0)
	assert(sim.workers[0].cell == water)
	sim.request_dismount(0)
	assert(sim.workers[0].vehicle == "tunnel_scout" and sim.parked_vehicles.is_empty())
	sim.request_move(0,dry)
	sim.advance(2.0)
	sim.revealed.erase(dry)
	sim.request_dismount(0)
	assert(sim.workers[0].vehicle == "tunnel_scout" and sim.parked_vehicles.is_empty())
	sim.revealed[dry] = true
	sim.request_dismount(0)
	assert(sim.parked_vehicles[dry].kind == "tunnel_scout" and sim.workers[0].vehicle == "")
	sim.request_parked_board(1,dry)
	assert(sim.workers[1].state == "idle" and sim.parked_vehicles.has(dry))
	sim.request_move(0,Vector2i(6,1))
	sim.advance(2.0)
	sim.request_parked_board(0,dry)
	sim.advance(0.1)
	assert(sim.workers[0].state == "boarding_parked" and sim.parked_vehicles.has(dry))
	var file := "user://tunnel_scout_parking_test.rrs"
	assert(Save.write_slot("m-fly-parking",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.advance(3.0)
	assert(sim.workers[0].vehicle == "tunnel_scout" and sim.parked_vehicles.is_empty())
	sim.request_move(0,Vector2i(4,0))
	sim.request_move(1,Vector2i(3,1))
	sim.advance(3.0)
	assert(sim.cargo_carrier_recovered)
	sim.request_carrier_load(2,0)
	assert(not sim.workers[2].has("carrier_passenger") and sim.workers[0].vehicle == "tunnel_scout")
	assert(sim.ore == 7 and sim.crystals == 3)
	Save.delete_slot(file)
	print("PASS: Tunnel Scout dry parking only, Pilot vs Driver, live reboard save, no cargo or charges")
	quit()
