extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var s = Sim.new()
	var center := Vector2i(3,0)
	var support := Vector2i(2,0)
	var ore := Vector2i(4,0)
	var hidden := Vector2i(6,1)
	var far := Vector2i(8,0)
	var outside := Vector2i(12,0)
	s.load_mission({"rows":["B...O...C...O", "W.#...C......"], "goal":9, "ore":34, "crystals":5})
	s.fog_enabled = true
	s.revealed[ore] = true
	s.revealed[s.base] = true
	var seen: Dictionary = s.revealed.duplicate()
	s.action_at(Vector2i(1,0),"power_station")
	s.action_at(support,"support_station")
	s.action_at(center,"geological_center")
	assert(not s.structures.has(center))
	s.action_at(support,"upgrade")
	s.action_at(center,"geological_center")
	assert(s.structures[center].powered and s.ore == 10 and s.crystals == 0)
	assert(s.geology_contacts() == {ore:"ore",hidden:"crystal"} and s.revealed == seen)
	s.action_at(center,"upgrade")
	assert(s.geology_radius(center) == 6 and s.geology_contacts(center).has(far) and not s.geology_contacts().has(outside) and s.revealed == seen)
	s.action_at(center,"upgrade")
	assert(s.structures[center].level == 3 and not s.geology_contacts().has(outside))
	s.action_at(center,"train_geologist")
	s.advance(1.0)
	assert(s.workers[0].state == "training_geologist" and not s.workers[0].get("geologist",false))
	s.structures[center].powered = false
	s.advance(5.0)
	assert(s.geology_contacts().is_empty() and not s.workers[0].get("geologist",false))
	var path := "user://geology_test.rrs"
	assert(Save.write_slot("m-geology",s,path) == OK and Save.restore(s,Save.read_slot(path)))
	s.structures[center].powered = true
	s.advance(5.0)
	assert(s.workers[0].geologist and s.revealed == seen)
	s.recharge_cells.append(Vector2i(5,1))
	assert(s.geology_contacts(center).get(Vector2i(5,1)) == "recharge" and s.revealed == seen)
	s.cells[hidden] = "floor"
	assert(not s.geology_contacts().has(hidden))
	Save.delete_slot(path)
	print("PASS: powered geological contacts, no visibility leak, range upgrades and physical training save")
	quit()
