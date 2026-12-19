extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var s = Sim.new()
	var pad := Vector2i(1,1)
	var support := Vector2i(2,1)
	var ore := Vector2i(4,1)
	var target := Vector2i(4,0)
	s.load_mission({"rows":["BW...~", ".....L", "....#."], "goal":9, "ore":6, "crystals":5,
		"collect_piles":true, "initial_piles":[{"cell":ore,"ore":2}], "auto_collect":false})
	s.action_at(Vector2i(0,1),"power_station")
	s.action_at(pad,"teleport_pad")
	s.action_at(pad,"vehicle_scout")
	assert(s.crystals == 3 and s.workers[0].state == "idle")
	s.action_at(support,"support_station")
	s.action_at(pad,"vehicle_scout")
	assert(s.crystals == 2 and s.workers[0].state == "idle")
	s.action_at(support,"train_driver")
	s.advance(5.0)
	assert(s.workers[0].driver)
	s.action_at(pad,"vehicle_scout")
	assert(s.crystals == 1 and s.workers[0].state == "boarding")
	var path := "user://hover_scout_test.rrs"
	assert(Save.write_slot("m-scout",s,path) == OK and Save.restore(s,Save.read_slot(path)))
	s.advance(5.0)
	assert(s.workers[0].vehicle == "hover_scout" and s.workers[0].cell == pad)
	s.fog_enabled = true
	for cell in s.cells:
		if cell != target:
			s.revealed[cell] = true
	s.request_move(0,target)
	assert(s.workers[0].state == "idle")
	s.revealed[target] = true
	s.request_move(0,Vector2i(5,0))
	assert(s.workers[0].state == "idle")
	s.request_move(0,Vector2i(5,1))
	assert(s.workers[0].state == "idle")
	s.request_move(0,target)
	s.advance(0.3)
	assert(s.workers[0].state == "direct_move" and Vector2(s.workers[0].pos).distance_to(Vector2(pad)) >= 1.0)
	assert(Save.write_slot("m-scout",s,path) == OK and Save.restore(s,Save.read_slot(path)))
	s.advance(2.0)
	assert(s.workers[0].cell == target)
	s.action_at(ore,"collect")
	s.action_at(Vector2i(4,2),"dig")
	s.advance(3.0)
	assert(s.cells[Vector2i(4,2)] == "wall" and s.piles[ore].ore == 2 and s.workers[0].state == "idle")
	Save.delete_slot(path)
	print("PASS: Driver-gated physical Hover Scout boarding, fast known-ground movement, save/resume and utility exclusions")
	quit()
