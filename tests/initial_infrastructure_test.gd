extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var gap := Vector2i(1,0)
	var support := Vector2i(2,0)
	var plant := Vector2i(3,0)
	var pad := Vector2i(4,0)
	sim.load_mission({"rows":["B.....", "WEO..."],"goal":99,"ore":1,"oxygen_seconds":30.0,"initial_structures":[
		{"cell":support,"kind":"support_station","level":2},{"cell":plant,"kind":"power_station"},{"cell":pad,"kind":"teleport_pad"},
		{"cell":Vector2i(0,1),"kind":"power_station"},{"cell":Vector2i(1,1),"kind":"power_station"},
		{"cell":Vector2i(5,0),"kind":"teleport_pad","level":9}],
		"initial_rubble":[{"cell":gap,"depth":2},{"cell":plant,"depth":3},{"cell":Vector2i(9,9),"depth":1}]})
	assert(sim.structures.size() == 4 and sim.structures[support].level == 2)
	assert(not sim.structures[support].powered and not sim.structures[plant].powered and not sim.structures[pad].powered)
	assert(sim.rubble_depth == {gap:2} and sim.cells[plant] == "floor")
	sim.advance(2.0)
	assert(sim.oxygen_remaining < 29.0)
	sim.action_at(gap,"dig")
	sim.advance(4.0)
	if sim.cells[gap] == "rubble":
		sim.action_at(gap,"dig")
		sim.advance(4.0)
	assert(sim.cells[gap] == "floor" and not sim.structures[support].powered)
	sim.action_at(gap,"road")
	assert(sim.structures[support].powered and sim.structures[plant].powered and sim.structures[pad].powered)
	var oxygen: float = sim.oxygen_remaining
	sim.advance(5.0)
	assert(sim.oxygen_remaining == oxygen)
	var save := "user://initial_infrastructure.rrs"
	assert(Save.write_slot("m-initial",sim,save) == OK and Save.restore(sim,Save.read_slot(save)))
	assert(sim.structures[support].powered and sim.structures[support].level == 2)
	Save.delete_slot(save)
	print("PASS: safe initial disconnected infrastructure, rubble clearance, real relight and finite air pause")
	quit()
