extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var dock := Vector2i(3,1)
	var water := Vector2i(4,1)
	sim.load_mission({"rows":["BW..~~", "....~~", "....~~"],"goal":99,"ore":13,"crystals":9})
	sim.action_at(Vector2i(0,1),"power_station")
	sim.action_at(Vector2i(1,1),"teleport_pad")
	sim.action_at(dock,"vehicle_cargo_carrier")
	assert(sim.crystals == 7 and sim.workers[0].state == "idle")
	sim.action_at(Vector2i(2,1),"road")
	sim.action_at(dock,"docks")
	sim.action_at(dock,"vehicle_cargo_carrier")
	assert(sim.crystals == 6 and sim.workers[0].state == "idle")
	sim.action_at(dock,"train_sailor")
	sim.advance(5.0)
	sim.fog_enabled = true
	for cell in sim.cells:
		if cell != water:
			sim.revealed[cell] = true
	sim.action_at(dock,"vehicle_cargo_carrier")
	assert(sim.crystals == 6 and sim.workers[0].state == "idle")
	sim.revealed[water] = true
	sim.action_at(dock,"vehicle_cargo_carrier")
	sim.action_at(dock,"vehicle_cargo_carrier")
	assert(sim.crystals == 2 and sim.workers[0].state == "launching" and sim.workers[0].boarding_vehicle == "cargo_carrier")
	var slot := "user://cargo_carrier_commission_test.rrs"
	assert(Save.write_slot("m-commission",sim,slot) == OK and Save.restore(sim,Save.read_slot(slot)))
	sim.structures[dock].powered = false
	sim.advance(3.0)
	assert(sim.crystals == 6 and sim.workers[0].vehicle == "")
	sim.structures[dock].powered = true
	sim.action_at(dock,"vehicle_cargo_carrier")
	sim.advance(3.0)
	assert(sim.workers[0].vehicle == "cargo_carrier" and sim.workers[0].cell == water and sim.crystals == 2)
	assert(not sim.cargo_carrier_recovered and sim.workers.size() == 1)
	assert(Save.write_slot("m-commission",sim,slot) == OK and Save.restore(sim,Save.read_slot(slot)))
	sim.request_move(0,Vector2i(5,2))
	sim.advance(3.0)
	assert(sim.workers[0].cell == Vector2i(5,2) and sim.crystals == 2)
	Save.delete_slot(slot)
	print("PASS: Cargo Carrier commission, Sailor/known water gates, paid launch, power refund and persisted vessel")
	quit()
