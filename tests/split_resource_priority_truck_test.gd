extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func until(sim, predicate: Callable) -> bool:
	for i in range(500):
		if predicate.call(): return true
		sim.advance(0.05)
	return false

func _initialize() -> void:
	var sim = Sim.new()
	var diamond := Vector2i(6,0)
	var ore := Vector2i(2,0)
	var data := {"rows":["BW........"],"goal":99,"collect_piles":true,
		"starting_vehicle":"small_truck","initial_piles":[{"cell":ore,"ore":2},{"cell":diamond,"crystal":2}]}
	sim.load_mission(data)
	sim.set_resource_priority("ore")
	sim.toggle_split_resource_jobs()
	sim.prioritize_job("crystal")
	assert(sim.resource_priority_info().first == "ore")
	assert(until(sim,func(): return sim.workers[0].cargo_units.size() == 1))
	assert(sim.workers[0].cargo_units == ["crystal"] and sim.workers[0].pile_cell == diamond and sim.workers[0].pile_kind == "crystal")
	# Reorder in between the contacts, without withdrawing the second claim.
	sim.prioritize_job("ore")
	assert(sim.workers[0].pile_kind == "crystal")
	var file := "user://split_truck_test.rrs"
	assert(Save.write_slot("m-split-truck",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	assert(sim.job_order.front() == "ore" and sim.workers[0].pile_kind == "crystal")
	assert(until(sim,func(): return sim.workers[0].cargo_units.size() == 2))
	assert(sim.workers[0].cargo_units == ["crystal","crystal"] and sim.workers[0].pile_cell == ore and sim.workers[0].pile_kind == "ore")
	# The last unit is committed, but no new haul should start after it.
	sim.toggle_resource_collection("ore")
	assert(until(sim,func(): return sim.crystals == 2 and sim.ore == 1))
	sim.advance(8.0)
	assert(sim.piles[ore].ore == 1 and sim.ore == 1)
	sim.action_at(ore,"collect")
	assert(until(sim,func(): return sim.ore == 2 and sim.piles.is_empty()))
	Save.delete_slot(file)
	print("SPLIT_TRUCK_OK two crystal claims despite old ore preference, cold new ore rank, committed units, manual override")
	quit()
