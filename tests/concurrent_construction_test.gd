extends SceneTree

const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")
const Campaign = preload("res://missions/campaign.gd")
const ROAD := Vector2i(2,3)
const FORWARD_ROAD := Vector2i(2,2)
const PAD := Vector2i(2,1)
const PLANT := Vector2i(1,1)

func _initialize() -> void:
	var sim = Sim.new()
	sim.load_mission(Campaign.PLAYABLE.m02)
	sim.action_at(sim.base,"upgrade")
	# Let the original builder at (2,3) vacate the planned road.
	sim.request_move(0,Vector2i(1,3))
	sim.advance(2.0)
	sim.action_at(ROAD,"road")
	sim.advance(10.0)
	assert(sim.roads.has(ROAD))
	sim.action_at(FORWARD_ROAD,"road")
	sim.advance(10.0)
	assert(sim.roads.has(FORWARD_ROAD))
	var ore_before: int = sim.ore
	sim.action_at(PAD,"teleport_pad")
	sim.advance(0.1)
	assert(sim.workers.filter(func(w): return w.supply_site == PAD).size() == 2, "barriers dispatch first")
	assert(not sim.structures.has(PAD))
	sim.action_at(PAD,"teleport_pad")
	assert(sim.ore == ore_before and not sim.construction_sites.has(PAD))
	assert(sim.workers.all(func(w): return w.supply_site == Sim.NONE and w.cargo == ""))
	sim.action_at(PAD,"teleport_pad")
	var file := "user://concurrent_construction.rrs"
	var spaced := false
	for ignored in 800:
		sim.advance(.025)
		var slots: Array = sim.workers.filter(func(w): return w.state == "supply_deliver" and w.supply_site == PAD and w.cargo=="ore")
		if slots.size() != 3:
			continue
		spaced = true
		for i in slots.size():
			for j in range(i + 1, slots.size()):
				spaced = spaced and Vector2(slots[i].pos).distance_to(Vector2(slots[j].pos)) > .32
		if spaced:
			break
	assert(spaced, "three actual carriers leave room between each other, not three invisible jobs")
	assert(Save.write_slot("m02",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.advance(30.0)
	assert(sim.structures.has(PAD) and sim.ore == ore_before - 8)
	sim.action_at(PAD,"upgrade")
	# Fund the next real m02 project without changing its 12 ore / 2 crystal recipe.
	sim.ore = 12
	sim.crystals = 2
	sim.action_at(PLANT,"power_station")
	assert(sim.construction_sites.has(PLANT) and sim.ore == 0 and sim.crystals == 0)
	var saw_crystal_pair := false
	for _step in range(500):
		sim.advance(0.1)
		var site: Dictionary = sim.construction_sites.get(PLANT,{})
		if site.is_empty():
			break
		var active: Array = sim.workers.filter(func(w): return w.supply_site == PLANT)
		if site.delivered < 12:
			assert(active.all(func(w): return w.cargo != "crystal"))
		elif site.delivered == 12 and active.size() == 2:
			saw_crystal_pair = true
	assert(saw_crystal_pair and sim.structures.has(PLANT) and sim.finished and sim.ore == 0 and sim.crystals == 0)
	Save.delete_slot(file)
	print("PASS: actual m02 parallel three-builder dispatch, cancellation, disk continuation and exact mixed cost")
	quit()
