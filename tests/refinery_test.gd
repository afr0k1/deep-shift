extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var s = Sim.new()
	var refinery := Vector2i(3,0)
	var support := Vector2i(2,0)
	s.load_mission({"rows":["B....", "W...."], "goal":9, "ore":36, "crystals":6})
	s.action_at(Vector2i(1,0),"power_station")
	s.action_at(support,"support_station")
	s.action_at(refinery,"ore_refinery")
	assert(not s.structures.has(refinery))
	s.action_at(support,"upgrade")
	s.action_at(refinery,"ore_refinery")
	s.action_at(refinery,"refine_ore")
	assert(s.ore == 2 and s.studs == 0)
	s.advance(1.0)
	assert(s.workers[0].cargo == "ore" and s.workers[0].refinery_inputs == 0)
	s.action_at(refinery,"refine_ore")
	assert(s.ore == 7 and s.workers[0].state == "idle")
	s.action_at(refinery,"refine_ore")
	var limit := 500
	while s.workers[0].state != "refinery_processing" and limit > 0:
		s.advance(1.0/30.0)
		limit -= 1
	assert(s.workers[0].refinery_inputs == 5 and s.studs == 0)
	assert((Vector2i(s.workers[0].cell) - refinery).length_squared() == 1 and not s.structures.has(s.workers[0].cell))
	s.structures[refinery].powered = false
	s.advance(4.0)
	assert(s.workers[0].progress == 0.0)
	var path := "user://refinery_test.rrs"
	assert(Save.write_slot("m-refinery",s,path) == OK and Save.restore(s,Save.read_slot(path)))
	s.structures[refinery].powered = true
	s.advance(2.3)
	assert(s.studs == 0 and s.workers[0].cargo == "stud")
	s.advance(4.0)
	assert(s.studs == 1 and s.ore == 2 and s.workers[0].state == "idle")
	# Opt in to legacy Tool Store upgrade: the actual ore balance cannot pay it.
	s.classic_power = true
	s.action_at(s.base,"upgrade")
	assert(s.structures[s.base].level == 2 and s.studs == 0 and s.ore == 2)
	s.ore = 9
	s.action_at(refinery,"refine_ore")
	assert(s.workers[0].refinery_cost == 5 and s.ore == 4)
	s.studs = 3
	for expected in [4,3,2]:
		s.action_at(refinery,"upgrade")
		assert(s.refinery_recipe(refinery) == expected)
	assert(s.workers[0].refinery_cost == 5)
	s.action_at(refinery,"refine_ore")
	assert(s.ore == 9)
	s.action_at(refinery,"refine_ore")
	assert(s.ore == 7 and s.workers[0].refinery_cost == 2)
	Save.delete_slot(path)
	print("PASS: physical refinery conversion, power pause, save, refund and real stud upgrade")
	_migrate_v5_vehicle_upgrade()
	quit()

func _migrate_v5_vehicle_upgrade() -> void:
	# Written by Save.write_slot from 6e41368 after boarding a truck and ordering its upgrade.
	var path := "res://tests/fixtures/pre_refinery_v5.rrs"
	var old: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(path).slice(Save.HEADER_BYTES))
	assert(old.version == 5 and not old.state.has("studs") and old.state.workers[0].state == "upgrading_vehicle")
	var data := Save.read_slot(path)
	assert(data.version == Save.VERSION and data.state.studs == 0)
	var s = Sim.new()
	assert(Save.restore(s, data))
	assert(s.workers[0].state == "upgrading_vehicle" and not s.workers[0].get("vehicle_upgraded", false))
	var reserved_balance: int = s.ore
	s.advance(8.0)
	assert(s.workers[0].vehicle_upgraded and s.workers[0].state == "idle" and s.ore == reserved_balance and s.studs == 0)
	print("PASS: authentic v5 workshop job migrates to v6, completes once, and starts with zero studs")
