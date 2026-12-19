extends SceneTree

const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")
const Campaign = preload("res://missions/campaign.gd")
const IMPACT := Vector2i(6,7)
var evacuated := 0

func _initialize() -> void:
	var sim = Sim.new()
	sim.load_mission(Campaign.PLAYABLE.m05)
	assert(sim.shield_enabled and sim.workers.size() > 1)
	sim.request_move(0, IMPACT)
	sim.advance(7.1)
	assert(sim.workers[0].cell == IMPACT and sim.worker_shield(0) == 75 and sim.worker_shield(1) == 100)
	var old := Save.capture("m05",sim)
	old.version = 22
	old.state.erase("shield_enabled")
	old.state.erase("docks_footprint_enabled")
	old.state.erase("work_tempo")
	old.state.erase("assisted_drill_work")
	old.state.workers[0].erase("shield")
	var legacy = Sim.new()
	assert(Save.restore(legacy,old) and not legacy.shield_enabled and legacy.worker_shield(0) == 100)
	sim.load_mission(Campaign.PLAYABLE.m05)
	sim.workers[0]["shield"] = 25
	sim.worker_evacuated.connect(func(index,cell):
		assert(index == 0 and cell == IMPACT)
		evacuated += 1)
	sim.request_move(0, IMPACT)
	sim.advance(7.1)
	assert(evacuated == 1 and sim.active_worker_count() == sim.workers.size() - 1 and not sim.failed)
	sim.request_move(0,sim.base)
	assert(sim.workers[0].state == "evacuated")
	var file := "user://worker_shield_test.rrs"
	assert(Save.write_slot("m05",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.advance(1.0)
	assert(sim.workers[0].state == "evacuated" and evacuated == 1)
	var crew = Sim.new()
	crew.load_mission({"rows":["BWW."],"goal":99,"shield_enabled":true})
	var specialist: Dictionary = crew.workers[0]
	specialist.state = "training_engineer"
	assert(not crew.request_evacuate_worker(0))
	specialist.state = "hauling"
	specialist.cargo = "crystal"
	assert(not crew.request_evacuate_worker(0) and specialist.cargo == "crystal" and crew.crystals == 0)
	var charge = Sim.new()
	charge.load_mission({"rows":["BWW...#"],"goal":99,"shield_enabled":true})
	var wall := Vector2i(6,0)
	charge._toggle_blast(wall)
	charge.advance(0.1)
	var bomber: int = charge.workers.find_custom(func(w): return w.target == wall and w.state == "moving")
	assert(bomber >= 0 and charge.blast_cells.has(wall))
	assert(not charge.request_evacuate_worker(bomber) and charge.workers[bomber].target == wall)
	charge.advance(30)
	assert(charge.blast_count == 1 and charge.active_worker_count() == 2)
	var solo = Sim.new()
	solo.load_mission({"rows":["BW."],"goal":99,"shield_enabled":true})
	var carrying: Dictionary = solo.workers[0]
	carrying.shield = 0
	carrying.state = "hauling"
	carrying.cargo = "crystal"
	carrying.path = [solo.base]
	solo.advance(0.1)
	assert(solo.active_worker_count() == 1 and not solo.failed and solo.crystals == 0)
	solo.advance(2.0)
	assert(solo.crystals == 1 and solo.delivered_crystals == 1 and solo.failed and solo.active_worker_count() == 0)
	assert(solo.workers[0].state == "evacuated" and solo.workers[0].cell == solo.base)
	Save.delete_slot(file)
	print("PASS: actual m05 exposed worker shield, evacuation stable by index and disk; legacy unaffected")
	quit()
