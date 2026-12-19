extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var dock := Vector2i(2,1)
	var end := Vector2i(5,1)
	sim.load_mission({"rows":["BW.~~~#","...~~~N","...~~L#"], "goal":9, "ore":14, "crystals":5})
	sim.action_at(Vector2i(0,1),"power_station")
	sim.action_at(Vector2i(1,1),"teleport_pad")
	sim.action_at(dock,"docks")
	sim.action_at(dock,"vehicle_rider")
	var ticks := 0
	while sim.workers[0].state != "ferry_pickup" and ticks < 150:
		sim.advance(1.0/30.0)
		ticks += 1
	assert(sim.workers[0].state == "ferry_pickup" and not sim.rapid_rider_manual(0))
	assert(sim.set_rapid_rider_manual(0,true) and sim.workers[0].state == "idle")
	sim.fog_enabled = true
	sim.revealed[end] = true
	assert(not sim.request_rapid_rider_move(0,end))
	for tile in sim.cells:
		sim.revealed[tile] = true
	assert(not sim.request_rapid_rider_move(0,dock) and not sim.request_rapid_rider_move(0,Vector2i(5,2)))
	assert(sim.request_rapid_rider_move(0,end))
	sim.advance(0.25)
	assert(sim.workers[0].state == "rider_manual_move")
	var file := "user://rapid_rider_manual_test.rrs"
	assert(Save.write_slot("m-rider",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.advance(3.0)
	assert(sim.rapid_rider_manual(0) and sim.workers[0].cell == end and sim.water_rescued == 0)
	assert(sim.set_rapid_rider_manual(0,false))
	sim.advance(0.15)
	assert(sim.workers[0].state == "ferry_return" and not sim.set_rapid_rider_manual(0,true))
	sim.advance(4.0)
	assert(sim.water_rescued == 1 and not sim.rapid_rider_manual(0))
	Save.delete_slot(file)
	print("PASS: Rapid Rider real manual steering, known water only, pending save, preserved automatic passenger rescue")
	quit()
