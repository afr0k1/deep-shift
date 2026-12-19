extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")
const SLOT := "user://mechanics_resume_test.rrs"
const PLANT := Vector2i(0,1)
const PAD := Vector2i(1,1)
const SUPPORT := Vector2i(2,1)
const SUPER := Vector2i(3,1)
const IMPACT := Vector2i(6,1)
const SEAM := Vector2i(7,0)
var impacts := 0

func _initialize() -> void:
	var sim = Sim.new()
	sim.load_mission({"rows":["BW.....W","........","........"],"goal":99,"ore":31,"crystals":10,
		"battery_mode":true,"charge_seconds":12.0,"recharge_cells":[SEAM],
		"ceiling_hazards":[{"target":IMPACT,"delay":7.0,"warning":2.0}]})
	sim.action_at(PLANT,"power_station")
	assert(not sim.structures[PLANT].powered)
	sim.action_at(PLANT,"fuel_station")
	assert(_wait(sim,func(): return sim.structures[PLANT].powered,3))
	if sim.workers[0].cell == PAD:
		sim.request_move(0,Vector2i(4,0))
		sim.advance(1.2)
	sim.action_at(PAD,"teleport_pad")
	sim.action_at(SUPPORT,"support_station")
	sim.action_at(SUPPORT,"upgrade")
	sim.action_at(SUPER,"super_teleport")
	assert(sim.structures[SUPER].powered and sim.crystals == 4 and sim.ore == 0)
	sim.action_at(Vector2i(0,2),"support_station")
	assert(not sim.structures.has(Vector2i(0,2)) and sim.message.contains("Оставьте"))
	sim.action_at(SUPPORT,"train_driver")
	assert(_wait(sim,func(): return sim.workers.any(func(w): return w.get("driver",false)),4))
	sim.action_at(SUPER,"vehicle_loader_dozer")
	assert(sim.workers.any(func(w): return w.state == "boarding") and sim.crystals == 0)
	sim = _reload(sim)
	sim.ceiling_collapse.connect(func(_cell): impacts += 1)
	assert(_wait(sim,func(): return sim.ceiling_hazards[IMPACT].warning,6))
	assert(sim.rubble_depth.is_empty() and sim.structures[SUPER].powered)
	sim = _reload(sim)
	sim.ceiling_collapse.connect(func(_cell): impacts += 1)
	assert(_wait(sim,func(): return sim.rubble_depth.get(IMPACT,0) == 2,3))
	assert(impacts == 1)
	var dozer := 0 if sim.workers[0].vehicle == "loader_dozer" else 1
	sim.request_dozer_clear(dozer,IMPACT)
	assert(_wait(sim,func(): return sim.rubble_depth.get(IMPACT,0) == 1,4))
	sim = _reload(sim)
	sim.ceiling_collapse.connect(func(_cell): impacts += 1)
	assert(_wait(sim,func(): return sim.cells[IMPACT] == "floor",2))
	assert(_wait(sim,func(): return sim.workers.any(func(w): return w.state == "spent_return"),10))
	assert(not sim.structures[SUPER].powered and sim.discharged_crystals == 0 and sim.delivered_crystals == 0)
	sim = _reload(sim)
	sim.ceiling_collapse.connect(func(_cell): impacts += 1)
	assert(_wait(sim,func(): return sim.discharged_crystals == 1,4))
	sim.action_at(SEAM,"recharge_crystal")
	assert(_wait(sim,func(): return sim.workers.any(func(w): return w.state == "recharge_return"),10))
	assert(sim.crystals == 0 and sim.discharged_crystals == 0)
	var reference = sim
	sim = _reload(sim)
	sim.ceiling_collapse.connect(func(_cell): impacts += 1)
	for branch in [reference,sim]:
		branch.advance(8.0)
		assert(branch.crystals == 1 and branch.discharged_crystals == 0 and branch.delivered_crystals == 0)
		branch.action_at(PLANT,"fuel_station")
		branch.advance(3.0)
		assert(branch.crystals == 0 and branch.structures[SUPER].powered and branch.cells[IMPACT] == "floor")
	assert(Save.capture("m-integrated",reference) == Save.capture("m-integrated",sim) and impacts == 1)
	Save.delete_slot(SLOT)
	print("PASS: integrated power, Super Teleport/Loader Dozer, ceiling, spent return and crystal recharge over five disk resumes")
	quit()

func _reload(sim):
	var expected := Save.capture("m-integrated",sim)
	assert(Save.write_slot("m-integrated",sim,SLOT) == OK)
	var resumed = Sim.new()
	assert(Save.restore(resumed,Save.read_slot(SLOT)) and Save.capture("m-integrated",resumed) == expected)
	return resumed

func _wait(sim, predicate: Callable, seconds: int) -> bool:
	for i in range(30 * seconds):
		if predicate.call():
			return true
		sim.advance(1.0 / 30.0)
	return predicate.call()
