extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")
const Campaign = preload("res://missions/campaign.gd")

func _initialize() -> void:
	var sim = Sim.new()
	sim.load_mission(Campaign.PLAYABLE.m18)
	var plant := Vector2i(1,7)
	var support := Vector2i(1,6)
	var pad := Vector2i(1,8)
	var gap := Vector2i(2,8)
	assert(not sim.structures[pad].powered)
	sim.action_at(gap,"dig")
	sim.advance(5.0)
	if sim.cells[gap] == "rubble":
		sim.action_at(gap,"dig")
		sim.advance(5.0)
	sim.action_at(gap,"road")
	assert(sim.structures[plant].powered and sim.structures[support].powered and sim.structures[pad].powered and sim.roads[gap])
	assert(not sim.toggle_structure_power(sim.base) and not sim.toggle_structure_power(plant))
	assert(sim.toggle_structure_power(pad))
	assert(sim.structures[pad].manual_off and not sim.structures[pad].powered and sim.structures[plant].powered and sim.structures[support].powered and sim.roads[gap])
	var file := "user://manual_structure_power_test.rrs"
	assert(Save.write_slot("m18",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	assert(not sim.structures[pad].powered and sim.structures[support].powered and sim.toggle_structure_power(pad))
	assert(sim.structures[pad].powered)
	# A live casting job remains reserved, pauses without power, then finishes once.
	var refinery := Vector2i(3,0)
	sim.load_mission({"rows":["B....","W...."],"goal":99,"ore":34,"crystals":5})
	sim.action_at(Vector2i(1,0),"power_station")
	sim.action_at(Vector2i(2,0),"support_station")
	sim.action_at(Vector2i(2,0),"upgrade")
	sim.action_at(refinery,"ore_refinery")
	sim.action_at(refinery,"refine_ore")
	var limit := 500
	while sim.workers[0].state != "refinery_processing" and limit > 0:
		sim.advance(1.0/30.0)
		limit -= 1
	assert(sim.workers[0].state == "refinery_processing" and sim.ore == 0)
	assert(sim.toggle_structure_power(refinery))
	sim.advance(5.0)
	assert(sim.workers[0].state == "refinery_processing" and sim.workers[0].progress == 0.0 and sim.studs == 0)
	assert(sim.toggle_structure_power(refinery))
	sim.advance(6.0)
	assert(sim.studs == 1 and sim.ore == 0)
	Save.delete_slot(file)
	print("PASS: real m18 topology, persistent consumer off, source exclusions and physically paused refinery")
	quit()
