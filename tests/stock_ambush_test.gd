extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var den := Vector2i(4,0)
	var second := Vector2i(4,1)
	sim.load_mission({"rows":["BW..L","....."],"goal":99,"ore":2,"crystals":9,
		"stock_lava_ambushes":[{"threshold":10,"den":den,"warning":2.0},{"threshold":20,"den":second}]})
	sim.fog_enabled = true
	sim.revealed[den] = true
	sim.advance(5.0)
	assert(sim.monsters.is_empty())
	sim.revealed.erase(den)
	sim.crystals = 10
	sim.advance(5.0)
	assert(sim.monsters.is_empty() and not sim.stock_lava_ambushes[0].triggered)
	var file := "user://stock_ambush_test.rrs"
	assert(Save.write_slot("m-stock-ambush",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.revealed[den] = true
	sim.advance(0.1)
	assert(sim.stock_lava_ambushes[0].triggered and sim.monsters.size() == 1 and sim.monsters[0].kind == "lava" and sim.monsters[0].state == "warning")
	assert(not sim.stock_lava_ambushes[1].triggered)
	sim.action_at(Vector2i(0,1),"power_station")
	assert(sim.crystals == 9)
	assert(Save.write_slot("m-stock-ambush",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.crystals = 10
	sim.advance(4.0)
	assert(sim.monsters.size() == 1 and sim.stock_lava_ambushes[0].triggered)
	sim.crystals = 20
	sim.revealed[second] = true
	sim.advance(0.1)
	assert(sim.monsters.size() == 2 and sim.stock_lava_ambushes[1].triggered)
	var legacy := Save.capture("m17",sim)
	legacy["version"] = 14
	legacy.state.erase("stock_lava_ambushes")
	legacy.state.erase("elapsed_ticks")
	legacy.state.erase("food_enabled")
	legacy.state.erase("food_seconds")
	legacy.state.erase("strict_explosives_training")
	legacy.state.erase("staged_seams")
	legacy.state.erase("resource_priority")
	legacy.state.erase("oxygen_economy")
	legacy.state.erase("oxygen_capacity")
	legacy.state.erase("defense_alert_enabled")
	legacy.state.erase("defense_alert_active")
	legacy.state.erase("shield_enabled")
	legacy.state.erase("docks_footprint_enabled")
	legacy.state.erase("work_tempo")
	legacy.state.erase("assisted_drill_work")
	assert(Save.restore(sim,legacy) and sim.stock_lava_ambushes.is_empty())
	Save.delete_slot(file)
	print("PASS: stock milestone and exposure, one-shot ambush and pre/post-save, v14 migration")
	quit()
