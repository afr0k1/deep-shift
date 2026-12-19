extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var s = Sim.new()
	var plant := Vector2i(1,0)
	var support := Vector2i(1,1)
	var seam := Vector2i(4,1)
	s.load_mission({"rows":["B....", "W...."], "goal":9, "ore":4, "crystals":3, "battery_mode":true,
		"charge_seconds":2.0,"recharge_cells":[seam]})
	s.action_at(plant,"power_station")
	assert(not s.structures[plant].powered and s.crystals == 2)
	s.action_at(plant,"fuel_station")
	s.action_at(plant,"fuel_station")
	assert(s.crystals == 1 and not s.structures[plant].powered)
	s.advance(1.4)
	assert(s.structures[plant].powered and s.station_charge.has(plant))
	s.action_at(support,"support_station")
	assert(s.structures[support].powered and s.crystals == 0)
	var ticks := 0
	while s.workers[0].state != "spent_return" and ticks < 150:
		s.advance(1.0 / 30.0)
		ticks += 1
	assert(s.workers[0].state == "spent_return" and s.workers[0].cargo == "discharged")
	assert(not s.structures[plant].powered and not s.structures[support].powered and s.discharged_crystals == 0)
	var recovery := "user://spent_return_test.rrs"
	assert(Save.write_slot("m-spent",s,recovery) == OK and Save.restore(s,Save.read_slot(recovery)))
	s.advance(3.0)
	assert(s.discharged_crystals == 1 and s.spent_at_station.is_empty())
	Save.delete_slot(recovery)
	s.action_at(seam,"recharge_crystal")
	s.advance(1.4)
	assert(s.workers[0].cargo == "discharged" and s.discharged_crystals == 0 and s.crystals == 0)
	var file := "user://crystal_charge_test.rrs"
	assert(Save.write_slot("m-charge",s,file) == OK and Save.restore(s,Save.read_slot(file)))
	var stock_goal = Sim.new()
	assert(Save.restore(stock_goal,Save.read_slot(file)))
	stock_goal.goal = 1
	stock_goal.stored_crystal_goal = true
	assert(stock_goal.crystals == 0 and not stock_goal.finished)
	var return_ticks := 0
	while stock_goal.workers[0].state != "recharge_return" and return_ticks < 240:
		stock_goal.advance(Sim.STEP)
		return_ticks += 1
	assert(stock_goal.workers[0].state == "recharge_return" and stock_goal.crystals == 0 and not stock_goal.finished)
	var return_slot := "user://crystal_stock_recharge_return.rrs"
	assert(Save.write_slot("m-stock",stock_goal,return_slot) == OK and Save.restore(stock_goal,Save.read_slot(return_slot)))
	stock_goal.advance(8.0)
	assert(stock_goal.finished and stock_goal.crystals == 1 and stock_goal.delivered_crystals == 0)
	Save.delete_slot(return_slot)
	s.advance(8.0)
	assert(s.crystals == 1 and s.delivered_crystals == 0 and s.discharged_crystals == 0)
	s.action_at(plant,"fuel_station")
	s.advance(1.4)
	assert(s.structures[support].powered)
	s.advance(4.0)
	assert(s.discharged_crystals == 1 and s.crystals == 0 and s.delivered_crystals == 0)
	Save.delete_slot(file)
	print("PASS: physical fuel, depletion, powerless recharge, pending save, exact currency and score")
	_migrate_v8_tool_pickup()
	quit()

func _migrate_v8_tool_pickup() -> void:
	# Written by Save.write_slot from 633dd8b after issuing a real Tool Store request.
	var path := "res://tests/fixtures/pre_battery_v8.rrs"
	var raw: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(path).slice(Save.HEADER_BYTES))
	assert(raw.version == 8 and raw.state.workers[0].state == "fetching_tool")
	var data := Save.read_slot(path)
	assert(data.version == Save.VERSION and not data.state.battery_mode and data.state.station_charge.is_empty())
	assert(data.state.discharged_crystals == 0 and data.state.spent_at_station.is_empty())
	var s = Sim.new()
	assert(Save.restore(s,data))
	assert(s.strict_tools and s.workers[0].tool_pending == "shovel")
	s.advance(5.0)
	assert(s.workers[0].tools == ["shovel"] and s.ore == 7 and s.crystals == 3 and s.delivered_crystals == 0)
	print("PASS: authentic v8 Tool Store order migrates to v9 without changing currency")
