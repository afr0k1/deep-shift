extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")
const Campaign = preload("res://missions/campaign.gd")
const CENTER := Vector2i(9,8)
const BERTH := Vector2i(10,8)
const ENTRY := Vector2i(8,8)

func _initialize() -> void:
	var sim = Sim.new()
	sim.load_mission(Campaign.PLAYABLE.m19)
	sim.fog_enabled = true
	sim.revealed.clear()
	assert(not sim.preview_dock_footprint(CENTER,Vector2i.RIGHT).valid)
	for p in sim.cells:
		sim.revealed[p] = true
	var before := Vector2i(sim.ore,sim.crystals)
	assert(not sim.request_oriented_dock(CENTER,Vector2i.UP) and Vector2i(sim.ore,sim.crystals) == before)
	var preview: Dictionary = sim.preview_dock_footprint(CENTER,Vector2i.RIGHT)
	assert(preview.valid and preview.land == ENTRY and preview.berth == BERTH)
	assert(sim.request_oriented_dock(CENTER,Vector2i.RIGHT) and not sim.structures.has(CENTER))
	assert(not sim.request_oriented_dock(CENTER,Vector2i.RIGHT) and Vector2i(sim.ore,sim.crystals) == before - Vector2i(8,1))
	var file := "user://oriented_docks_test.rrs"
	sim.advance(5.0)
	assert(sim.construction_sites.has(CENTER) and Save.write_slot("m19",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	var tick_bound := 0
	while sim.construction_sites.has(CENTER) and tick_bound < 90:
		sim.advance(1.0)
		tick_bound += 1
	assert(sim.structures.has(CENTER) and sim.structures[CENTER].powered and sim.roads[ENTRY])
	assert(sim.structures[CENTER].dock_facing == Vector2i.RIGHT and sim._dock_water(CENTER) == BERTH and sim._cargo_launch_water(CENTER) == BERTH)
	assert(Save.write_slot("m19",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.action_at(CENTER,"vehicle_rider")
	assert(sim.workers.any(func(w): return w.state == "launching" and w.ferry_home == BERTH))
	sim.advance(12.0)
	assert(sim.workers.any(func(w): return w.vehicle == "rapid_rider" and w.ferry_home == BERTH))
	assert(sim._dock_water(CENTER) == Sim.NONE and sim._cargo_launch_water(CENTER) == Sim.NONE)
	Save.delete_slot(file)
	print("PASS: actual m19 oriented dock rejects unseen/wrong rotations, builds physically, resumes and launches only at reserved berth")
	quit()
