extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim = Sim.new()
	var plant := Vector2i(1,0)
	var support := Vector2i(2,0)
	var ore := Vector2i(4,1)
	sim.load_mission({"rows":["B....","W...O"],"goal":99,"ore":4,"crystals":2,"food_enabled":true,"food_seconds":30.0})
	sim.action_at(plant,"power_station")
	sim.action_at(support,"support_station")
	sim.action_at(ore,"dig")
	sim.advance(1.05)
	assert(sim.workers[0].state == "digging" and sim.can_feed_worker(0))
	sim.request_feed_worker(0)
	assert(sim.workers[0].state == "feeding" and sim.queued.has(ore))
	sim.advance(0.7)
	var file := "user://nutrition_test.rrs"
	assert(Save.write_slot("m-food",sim,file) == OK and Save.restore(sim,Save.read_slot(file)))
	sim.advance(1.2)
	assert(sim.workers[0].nutrition > 0.98 and sim.workers[0].state != "feeding")
	var t := 0
	while sim.workers[0].state != "hauling" and t < 300:
		sim.advance(1.0/30.0)
		t += 1
	assert(sim.workers[0].cargo == "ore")
	sim.workers[0]["nutrition"] = 0.02
	assert(not sim.can_feed_worker(0))
	sim.request_feed_worker(0)
	assert(sim.workers[0].state == "hauling")
	sim.advance(3.0)
	assert(sim.ore == 1 and sim.workers[0].state == "feeding")
	sim.structures[support].powered = false
	sim.advance(3.0)
	assert(sim.workers[0].state == "idle" and not sim.can_feed_worker(0))
	sim.structures[support].powered = true
	sim.advance(5.0)
	assert(sim.workers[0].nutrition > 0.8)
	sim.load_mission({"rows":["BW."],"goal":99})
	var legacy := Save.capture("m16",sim)
	legacy["version"] = 16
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
	assert(Save.restore(sim,legacy) and not sim.food_enabled and not sim.workers[0].has("nutrition"))
	Save.delete_slot(file)
	print("PASS: saved physical meals, digging resumes, cargo not preempted, power loss and legacy m16")
	quit()
