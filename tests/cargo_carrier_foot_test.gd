extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var near := Vector2i(2,0)
	var far := Vector2i(7,0)
	sim.load_mission({"rows":["BW.~~~~.","W..#...."],"goal":99,"ore":7,"crystals":2,"strict_driver":true,
		"starting_vehicle":"small_digger","cargo_carrier_cell":Vector2i(3,0),"starting_tools":["shovel"]})
	sim.request_move(0,near)
	sim.request_move(1,near)
	sim.advance(3.0)
	assert(sim.cargo_carrier_recovered and sim.workers.size() == 3)
	sim.request_carrier_load(2,0)
	sim.workers[1].cargo = "crystal"
	assert(not sim.can_carrier_load(2,1))
	sim.workers[1].cargo = ""
	assert(sim.can_carrier_load(2,1))
	sim.request_carrier_load(2,1)
	assert(sim.workers[2].carrier_passenger == 0 and sim.workers[2].carrier_foot_passenger == 1)
	assert(not sim.can_carrier_load(2,1))
	sim.request_move(2,Vector2i(6,0))
	sim.advance(0.7)
	assert(sim.workers[0].pos == sim.workers[2].pos and sim.workers[1].pos == sim.workers[2].pos)
	var file := "user://cargo_carrier_foot_test.rrs"
	assert(Save.write_slot("m-foot-ferry",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	var invalid := Save.capture("m-foot-ferry",sim)
	invalid.state.workers[2]["carrier_foot_passenger"] = 0
	assert(not Save.restore(sim,invalid))
	sim.advance(3.0)
	sim.request_carrier_unload_foot(2,Vector2i(5,0))
	assert(sim.workers[2].carrier_foot_passenger == 1)
	sim.request_carrier_unload(2,far)
	sim.request_carrier_unload_foot(2,far)
	assert(sim.workers[0].cell == far and sim.workers[1].state == "carrier_stowed")
	sim.request_move(0,Vector2i(7,1))
	sim.advance(2.0)
	sim.request_carrier_unload_foot(2,far)
	assert(sim.workers[1].cell == far and sim.workers[1].tools == ["shovel"] and sim.workers.size() == 3)
	assert(not sim.workers[2].has("carrier_foot_passenger") and sim.ore == 7 and sim.crystals == 2)
	Save.delete_slot(file)
	print("PASS: Cargo Carrier independent rig and foot seats, shared motion, exact save and occupied shore refusal")
	quit()
