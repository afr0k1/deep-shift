extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var den := Vector2i(1,1)
	sim.load_mission({"rows":["B..WWWWWWWW","..........."],"goal":99,"reinforcements_enabled":true,
		"population_slug_den":den,"population_slug_seed":100,"population_slug_cadence":1.0,"crystals":50})
	sim.advance(5.0)
	assert(sim.workers.size() == 8 and sim.monsters.is_empty() and sim.population_slug.rng == 100)
	sim.request_reinforcement(sim.base)
	sim.advance(1.3)
	assert(sim.workers.size() == 9 and sim.monsters.is_empty())
	sim.fog_enabled = true
	sim.advance(3.0)
	assert(sim.monsters.is_empty() and sim.population_slug.rng == 100)
	sim.revealed[den] = true
	sim.advance(0.4)
	assert(sim.monsters.is_empty() and sim.population_slug.remaining < 0.7)
	var file := "user://population_slug_test.rrs"
	var expected := Save.capture("m13",sim)
	assert(Save.write_slot("m13",sim,file) == OK)
	var resumed = Sim.new()
	assert(Save.restore(resumed,Save.read_slot(file)) and Save.capture("m13",resumed) == expected)
	for branch in [sim,resumed]:
		branch.advance(2.0)
		assert(branch.monsters.size() == 1 and branch.monsters[0].kind == "slug")
		assert(branch.monsters[0].cell == den and branch.population_slug.rng == 4827100)
		branch.advance(5.0)
		assert(branch.monsters.size() == 1 and branch.population_slug.rng == 4827100)
	assert(Save.capture("m13",sim) == Save.capture("m13",resumed))
	var invalid := Save.capture("m13",sim)
	invalid.state.erase("stored_crystal_goal")
	assert(not Save.restore(resumed,invalid))
	var old := Save.capture("m11",sim)
	old["version"] = 10
	for key in ["reinforcements_enabled","pending_reinforcement","population_slug","parked_vehicles","vehicle_parking","cargo_carrier_cell","cargo_carrier_recovered","stock_slug","stock_lava_ambushes","elapsed_ticks","food_enabled","food_seconds","strict_explosives_training","staged_seams","resource_priority","oxygen_economy","oxygen_capacity","defense_alert_enabled","defense_alert_active","shield_enabled","docks_footprint_enabled","work_tempo","assisted_drill_work"]:
		old.state.erase(key)
	old.state.monsters.clear()
	old.state["stored_crystal_goal"] = true
	assert(Save.restore(resumed,old) and resumed.stored_crystal_goal and resumed.population_slug.is_empty())
	Save.delete_slot(file)
	print("PASS: population Slug threshold, no concurrent/fog spawn, deterministic save and exact v11 schema")
	quit()
