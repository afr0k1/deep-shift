extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var s = Sim.new()
	var station := Vector2i(3,0)
	s.load_mission({"rows":["B....", "W...H"], "goal":9, "ore":44, "crystals":5, "collect_piles":true,
		"auto_collect":false,"initial_piles":[{"cell":Vector2i(3,1),"ore":6},{"cell":Vector2i(4,1),"ore":99}]})
	assert(s.piles.size() == 1 and s.piles[Vector2i(3,1)].ore == 6)
	s.action_at(Vector2i(1,0),"power_station")
	s.action_at(Vector2i(2,0),"support_station")
	s.action_at(Vector2i(2,0),"upgrade")
	s.action_at(station,"upgrade_station")
	s.workers[0].vehicle = "small_truck"
	s.action_at(Vector2i(0,1),"upgrade_vehicle")
	assert(s.ore == 10 and s.workers[0].state == "upgrading_vehicle")
	s.request_vehicle_upgrade(0)
	assert(s.ore == 15 and s.workers[0].state == "idle")
	s.request_vehicle_upgrade(0)
	s.advance(2.0)
	assert(s.workers[0].cell != station and (Vector2i(s.workers[0].cell) - station).length_squared() == 1)
	var progress: float = s.workers[0].progress
	s.structures[station].powered = false
	s.advance(3.0)
	assert(s.workers[0].progress == progress and s.ore == 10)
	var file := "user://vehicle_upgrade_test.rrs"
	assert(Save.write_slot("m-upgrade",s,file) == OK and Save.restore(s,Save.read_slot(file)))
	s.structures[station].powered = true
	s.advance(4.0)
	assert(s.workers[0].vehicle_upgraded)
	var pile := Vector2i(3,1)
	s.action_at(pile,"collect")
	s.advance(0.7)
	assert(s.workers[0].cargo_units.size() == 6 and s.ore == 10)
	assert(Save.write_slot("m-upgrade",s,file) == OK and Save.restore(s,Save.read_slot(file)))
	s.advance(5.0)
	assert(s.truck_delivered == 6 and s.ore == 16)
	# Exercise the distinct Digger effect using identical reachable hard wall timing.
	s.load_mission({"rows":["BWH"], "goal":9})
	s.workers[0].vehicle = "small_digger"
	s.action_at(Vector2i(2,0),"dig")
	s.advance(0.65)
	assert(s.cells[Vector2i(2,0)] == "hard_rock")
	s.load_mission({"rows":["BWH"], "goal":9})
	s.workers[0].vehicle = "small_digger"
	s.workers[0]["vehicle_upgraded"] = true
	s.action_at(Vector2i(2,0),"dig")
	s.advance(0.65)
	assert(s.cells[Vector2i(2,0)] == "floor")
	Save.delete_slot(file)
	print("PASS: physical vehicle upgrades, cost/refund, power pause, six-unit haul, faster Digger and live saves")
	quit()
