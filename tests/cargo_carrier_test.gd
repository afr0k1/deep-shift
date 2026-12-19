extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var boat := Vector2i(3,0)
	var near := Vector2i(2,0)
	var far := Vector2i(7,0)
	var east := Vector2i(6,0)
	sim.load_mission({"rows":["BW.~~~~.","...#...."],"goal":99,"ore":7,"crystals":2,"strict_driver":true,
		"starting_vehicle":"small_digger","cargo_carrier_cell":boat})
	sim.workers[0]["vehicle_upgraded"] = true
	sim.fog_enabled = true
	sim.revealed[near] = true
	sim.revealed[boat] = true
	sim.advance(5.0)
	assert(sim.workers.size() == 1 and not sim.cargo_carrier_recovered)
	sim.request_move(0,Vector2i(4,0))
	assert(sim.workers[0].state == "idle")
	sim.request_move(0,near)
	sim.advance(2.0)
	assert(sim.cargo_carrier_recovered and sim.workers.size() == 2 and sim.workers[1].sailor)
	sim.request_carrier_load(1,0)
	sim.request_carrier_load(1,0)
	assert(sim.workers.size() == 2 and sim.workers[0].state == "carrier_stowed" and sim.workers[1].carrier_passenger == 0)
	sim.request_carrier_unload(1,far)
	assert(sim.workers[0].state == "carrier_stowed")
	sim.request_move(1,east)
	assert(sim.workers[1].state == "idle")
	for tile in sim.cells:
		sim.revealed[tile] = true
	sim.request_move(1,Vector2i(3,1))
	assert(sim.workers[1].state == "idle")
	sim.request_move(1,east)
	sim.advance(0.7)
	assert(sim.workers[1].state == "direct_move" and sim.workers[0].pos == sim.workers[1].pos)
	var file := "user://cargo_carrier_test.rrs"
	assert(Save.write_slot("m-cargo",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	var bad := Save.capture("m-cargo",sim)
	bad.state.workers[1]["carrier_passenger"] = 1
	assert(not Save.restore(sim,bad))
	sim.advance(4.0)
	assert(sim.workers[1].cell == east and sim.workers[0].cell == east)
	sim.request_carrier_unload(1,far)
	sim.request_carrier_unload(1,far)
	assert(sim.workers[0].cell == far and sim.workers[0].vehicle == "small_digger" and sim.workers[0].vehicle_upgraded)
	assert(sim.workers[0].driver and not sim.workers[1].has("carrier_passenger") and sim.workers.size() == 2)
	assert(sim.ore == 7 and sim.crystals == 2 and sim.rescued == 0)
	Save.delete_slot(file)
	print("PASS: Cargo Carrier discovery, physical loading, wet save, dry unloading and no duplicated rig")
	_truck_crossing()
	quit()

func _truck_crossing() -> void:
	var sim = Sim.new()
	sim.load_mission({"rows":["BW.~~~~.","...#...."],"goal":99,"ore":9,"crystals":3,"strict_driver":true,
		"starting_vehicle":"small_truck","cargo_carrier_cell":Vector2i(3,0)})
	sim.workers[0]["vehicle_upgraded"] = true
	sim.request_move(0,Vector2i(2,0))
	sim.advance(2.0)
	assert(sim.cargo_carrier_recovered)
	sim.workers[0].cargo = "ore"
	sim.workers[0].cargo_units = ["ore"]
	sim.request_carrier_load(1,0)
	assert(not sim.workers[1].has("carrier_passenger") and sim.workers[0].cargo_units == ["ore"])
	sim.workers[0].cargo = ""
	sim.workers[0].cargo_units.clear()
	sim.request_carrier_load(1,0)
	sim.request_move(1,Vector2i(6,0))
	sim.advance(0.7)
	assert(sim.workers[0].state == "carrier_stowed" and sim.workers[1].state == "direct_move")
	var file := "user://cargo_truck_test.rrs"
	assert(Save.write_slot("m-cargo-truck",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.advance(3.0)
	sim.request_carrier_unload(1,Vector2i(7,0))
	assert(sim.workers.size() == 2 and sim.workers[0].cell == Vector2i(7,0) and sim.workers[0].vehicle == "small_truck")
	assert(sim.workers[0].driver and sim.workers[0].vehicle_upgraded and not sim.workers[1].has("carrier_passenger"))
	assert(sim.ore == 9 and sim.crystals == 3)
	Save.delete_slot(file)
	print("PASS: Cargo Carrier rejects loaded Truck, preserves upgraded empty Truck through mid-water save and unload")
