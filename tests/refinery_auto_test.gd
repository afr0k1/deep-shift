extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var plant := Vector2i(1,0)
	var support := Vector2i(2,0)
	var refinery := Vector2i(3,0)
	var pile := Vector2i(4,1)
	sim.load_mission({"rows":["B....","W...."],"goal":99,"ore":39,"crystals":5,"collect_piles":true,
		"auto_collect":false,"initial_piles":[{"cell":pile,"ore":4}]})
	sim.action_at(plant,"power_station")
	sim.action_at(support,"support_station")
	sim.action_at(support,"upgrade")
	sim.action_at(refinery,"ore_refinery")
	assert(sim.ore == 10 and sim.toggle_refinery_auto(refinery))
	sim.advance(5.0)
	assert(sim.refinery_auto_info(refinery).input == 0 and sim.ore == 10)
	sim.action_at(pile,"collect")
	sim.advance(20.0)
	assert(sim.refinery_auto_info(refinery).input == 4 and sim.studs == 0 and sim.ore == 10)
	assert(sim.expedition_ore_delivered()==0 and sim.expedition_buildings_completed()==3)
	var file := "user://refinery_auto_test.rrs"
	assert(Save.write_slot("m-auto",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.piles[pile] = {"ore":1,"crystal":0}
	sim.action_at(pile,"collect")
	var ticks := 0
	while sim.workers[0].state != "auto_refine_deliver" and ticks < 150:
		sim.advance(1.0/30.0)
		ticks += 1
	assert(sim.refinery_auto_info(refinery).reserved == 1)
	sim.structures[refinery].powered = false
	sim.advance(6.0)
	assert(sim.ore == 11 and sim.refinery_auto_info(refinery).input == 4 and sim.studs == 0)
	assert(sim.expedition_ore_delivered()==1)
	sim.structures[refinery].powered = true
	sim.piles[pile] = {"ore":1,"crystal":0}
	sim.action_at(pile,"collect")
	ticks = 0
	while sim.workers[0].state != "auto_refine_cast" and ticks < 150:
		sim.advance(1.0/30.0)
		ticks += 1
	assert(sim.refinery_auto_info(refinery).casting and sim.studs == 0)
	assert(Save.write_slot("m-auto",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.advance(8.0)
	assert(sim.refinery_auto_info(refinery).input == 0 and sim.studs == 1 and sim.ore == 11)
	assert(sim.expedition_ore_delivered()==1)
	sim.advance(12.0)
	assert(sim.studs == 1 and sim.ore == 11)
	sim.load_mission({"rows":["B.....","W....."],"goal":99,"collect_piles":true,
		"starting_vehicle":"small_truck","initial_structures":[{"cell":Vector2i(1,0),"kind":"ore_refinery"}],
		"initial_piles":[{"cell":pile,"ore":2,"crystal":1}]})
	assert(sim.toggle_refinery_auto(Vector2i(1,0)))
	sim.advance(12.0)
	assert(sim.ore == 2 and sim.crystals == 1 and sim.studs == 0 and sim.refinery_auto_info(Vector2i(1,0)).input == 0)
	assert(sim.expedition_ore_delivered()==2 and sim.expedition_buildings_completed()==0)
	Save.delete_slot(file)
	print("PASS: physical automatic refinery, fourth/fifth units, reserved capacity, outage depot fallback and saved buffer/casting")
	quit()
