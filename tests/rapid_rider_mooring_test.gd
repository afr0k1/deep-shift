extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var dock := Vector2i(2,1)
	var water := Vector2i(3,1)
	var shore := Vector2i(3,2)
	sim.load_mission({"rows":["BW.~~~.","...~~~.","......."], "goal":9, "ore":14, "crystals":5})
	sim.action_at(Vector2i(0,1),"power_station")
	sim.action_at(Vector2i(1,1),"teleport_pad")
	sim.action_at(dock,"docks")
	sim.action_at(dock,"vehicle_rider")
	sim.advance(3.0)
	assert(sim.workers[0].vehicle == "rapid_rider" and not sim.request_rapid_rider_exit(0,shore))
	assert(sim.set_rapid_rider_manual(0,true))
	sim.fog_enabled = true
	sim.revealed[water] = true
	assert(not sim.request_rapid_rider_exit(0,shore))
	sim.revealed[shore] = true
	assert(sim.request_rapid_rider_exit(0,shore) and sim.workers[0].cell == shore)
	assert(sim.rapid_rider_berth(0) == water and sim.workers[0].vehicle == "" and sim.can_reboard_rapid_rider(0))
	var file := "user://rapid_rider_mooring_test.rrs"
	assert(Save.write_slot("m-berth",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	var elsewhere := Vector2i(4,2)
	sim.revealed[elsewhere] = true
	sim.request_move(0,elsewhere)
	sim.advance(2.0)
	assert(not sim.can_reboard_rapid_rider(0) and sim.rapid_rider_berth(0) == water)
	sim.request_move(0,shore)
	sim.advance(2.0)
	assert(sim.request_reboard_rapid_rider(0) and not sim.request_reboard_rapid_rider(0))
	assert(sim.rapid_rider_manual(0) and sim.workers[0].cell == water and sim.rapid_rider_berth(0) == Vector2i(-1,-1))
	assert(sim.workers.size() == 1 and sim.crystals == 0)
	Save.delete_slot(file)
	print("PASS: Rapid Rider known shore exit, persisted owner berth, safe reboard and no replacement craft")
	quit()
