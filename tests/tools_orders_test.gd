extends SceneTree
const Sim = preload("res://game/mine_sim.gd")
const Save = preload("res://game/mission_save.gd")

func _initialize() -> void:
	var s = Sim.new()
	var wall := Vector2i(3,0)
	var floor_tile := Vector2i(2,0)
	s.load_mission({"rows":["BW.#", "...#"], "goal":9, "strict_tools":true, "starting_tools":[]})
	s.fog_enabled = true
	s.revealed[Vector2i(1,0)] = true
	s.request_move(0,floor_tile)
	assert(s.workers[0].state == "idle")
	s.revealed[floor_tile] = true
	s.request_move(0,floor_tile)
	assert(s.workers[0].state == "direct_move")
	s.request_tool(0,"drill")
	assert(s.workers[0].state == "direct_move")
	var alternate := Vector2i(1,1)
	s.revealed[alternate] = true
	s.request_move(0,alternate)
	assert(s.workers[0].target == alternate)
	s.request_move(0,floor_tile)
	assert(s.workers[0].target == floor_tile)
	var file := "user://tools_orders_test.rrs"
	assert(Save.write_slot("m-tools",s,file) == OK and Save.restore(s,Save.read_slot(file)))
	s.advance(1.0)
	assert(s.workers[0].cell == floor_tile)
	s.action_at(wall,"dig")
	s.advance(3.0)
	assert(s.cells[wall] == "wall")
	s.request_tool(0,"drill")
	assert(s.workers[0].state == "idle")
	s.revealed[s.base] = true
	s.revealed.erase(Vector2i(1,0))
	s.request_tool(0,"drill")
	assert(s.workers[0].state == "idle")
	s.revealed[Vector2i(1,0)] = true
	s.request_tool(0,"drill")
	s.advance(0.35)
	assert(not s.workers[0].has("tools") and s.workers[0].state == "fetching_tool")
	assert(Save.write_slot("m-tools",s,file) == OK and Save.restore(s,Save.read_slot(file)))
	s.advance(8.0)
	assert(s.workers[0].tools == ["drill"] and s.cells[wall] == "floor")
	var next_wall := Vector2i(3,1)
	s.revealed[wall] = true
	s.revealed[next_wall] = true # The explicit brace order must target surveyed rock.
	s.request_tool(0,"hammer")
	s.advance(3.0)
	s.action_at(next_wall,"reinforce")
	s.advance(4.0)
	assert(s.reinforced_walls.has(next_wall))
	s.cells[wall] = "rubble"
	s.action_at(wall,"dig")
	s.advance(3.0)
	assert(s.cells[wall] == "rubble")
	s.request_tool(0,"shovel")
	s.advance(8.0)
	assert(s.cells[wall] == "floor")
	s.load_mission({"rows":["BW."],"goal":0,"move_goal_cell":floor_tile,"required_tools":["shovel"]})
	s.request_move(0,floor_tile)
	s.advance(1.0)
	assert(s.move_goal_reached and not s.finished)
	s.request_tool(0,"shovel")
	s.advance(3.0)
	assert(s.finished)
	Save.delete_slot(file)
	print("PASS: direct reveal-safe orders, physical tools, strict eligibility and active save/resume")
	_migrate_v7_training()
	quit()

func _migrate_v7_training() -> void:
	# Written by Save.write_slot from 2d66264 after training a Driver and ordering Sailor training.
	var file := "res://tests/fixtures/pre_tools_v7.rrs"
	var raw: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes(file).slice(Save.HEADER_BYTES))
	assert(raw.version == 7 and raw.state.workers[0].state == "training_sailor")
	var migrated := Save.read_slot(file)
	assert(migrated.version == Save.VERSION and migrated.state.strict_driver and migrated.state.strict_sailor)
	assert(not migrated.state.strict_tools and migrated.state.required_tools.is_empty())
	var s = Sim.new()
	assert(Save.restore(s,migrated))
	assert(s.workers[0].driver and not s.workers[0].get("sailor",false))
	s.advance(4.0)
	assert(s.workers[0].driver and s.workers[0].sailor)
	print("PASS: authentic v7 pending Sailor training migrates and completes under v8")
