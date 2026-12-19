extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var s = Sim.new()
	var pad := Vector2i(1,1)
	var support := Vector2i(2,1)
	var docks := Vector2i(3,1)
	s.load_mission({"rows":["BW..~", "....~", "....~"], "goal":9, "ore":16, "crystals":9, "strict_driver":true, "strict_sailor":true})
	s.action_at(Vector2i(0,1),"power_station")
	s.action_at(pad,"teleport_pad")
	s.action_at(support,"support_station")
	s.action_at(docks,"docks")
	var crystals: int = s.crystals
	s.action_at(pad,"vehicle")
	s.action_at(docks,"vehicle_rider")
	assert(s.workers[0].state == "idle" and s.crystals == crystals and s.ore == 2)
	s.action_at(support,"train_driver")
	s.advance(1.0)
	assert(s.workers[0].state == "training_driver" and s.workers[0].cell != support)
	var progress: float = s.workers[0].progress
	s.structures[support].powered = false
	s.advance(3.0)
	assert(s.workers[0].progress == progress)
	var path := "user://vehicle_roles_test.rrs"
	assert(Save.write_slot("m-roles",s,path) == OK and Save.restore(s,Save.read_slot(path)))
	s.structures[support].powered = true
	s.advance(4.0)
	assert(s.workers[0].driver and not s.workers[0].get("sailor",false))
	s.action_at(docks,"vehicle_rider")
	assert(s.crystals == crystals)
	s.action_at(docks,"train_sailor")
	s.advance(4.0)
	assert(s.workers[0].sailor)
	var land = Sim.new()
	assert(Save.restore(land,Save.capture("m-roles",s)))
	land.action_at(pad,"vehicle")
	land.advance(4.0)
	assert(land.workers[0].vehicle == "small_digger" and land.crystals == crystals - 1 and land.ore == 0)
	s.action_at(docks,"vehicle_rider")
	s.advance(4.0)
	assert(s.workers[0].vehicle == "rapid_rider" and s.crystals == crystals - 2)
	Save.delete_slot(path)
	print("PASS: optional Driver/Sailor restrictions, physical training, power pause and live save")
	_migrate_v6_refinery_job()
	quit()

func _migrate_v6_refinery_job() -> void:
	# Written by Save.write_slot from dc33ce4 after delivering two real input units.
	var path := "res://tests/fixtures/pre_vehicle_roles_v6.rrs"
	var old: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(path).slice(Save.HEADER_BYTES))
	assert(old.version == 6 and not old.state.has("strict_driver") and not old.state.has("strict_sailor"))
	assert(old.state.workers[0].refinery_inputs == 2 and old.state.workers[0].refinery_cost == 5 and old.state.ore == 2)
	var migrated := Save.read_slot(path)
	assert(migrated.version == Save.VERSION and not migrated.state.strict_driver and not migrated.state.strict_sailor)
	var s = Sim.new()
	assert(Save.restore(s, migrated))
	assert(s.workers[0].refinery_inputs == 2 and s.workers[0].refinery_cost == 5 and s.ore == 2 and s.studs == 0)
	s.advance(30.0)
	assert(s.studs == 1 and s.ore == 2 and s.workers[0].state == "idle")
	s.advance(30.0)
	assert(s.studs == 1 and s.ore == 2)
	print("PASS: authentic v6 partial refinery order migrates to v7 and credits exactly one stud")
