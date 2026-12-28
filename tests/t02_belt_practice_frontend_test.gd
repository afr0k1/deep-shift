extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
var game

func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(Campaign.catalog([]).size() == 33 and Campaign.TRAINING.size() == 8)
	game.menu.mission_selected.emit("t02")
	game.hud.save_requested.emit()
	var original := Save.read_checkpoint("t02")
	assert(original.mission_id == "t02" and not original.state.workers[0].has("belt_level"))
	game.hud.menu_requested.emit()
	open_practice("Практика: пояс инструментов")
	assert(game.current_id == Campaign.BELT_PRACTICE_ID and not game.sim.finished)
	var miner: Dictionary = game.sim.workers[0]
	game.world.miner_pressed.emit(0)
	assert(game.hud._belt_action.visible and game.hud._belt_action.text.begins_with("2/2"))
	assert(game.hud._objective.text.contains("Улучшить пояс"))
	assert(game.hud._miner_buttons["hammer"][0].disabled)
	game.hud.miner_tool_requested.emit("hammer")
	assert(miner.state == "idle" and miner.tools == ["drill","shovel"])
	game.hud._belt_action.pressed.emit()
	assert(miner.state == "upgrading_belt" and miner.belt_level == 0 and not miner.path.is_empty())
	assert(game.hud._objective.text.contains("тренировку"))
	step(0.1)
	assert(miner.cell != game.sim.base and miner.progress == 0.0 and miner.belt_level == 0)
	assert(until(func(): return miner.progress > 0.2,12.0))
	assert(miner.cell == game.sim.base and miner.belt_level == 0 and not game.sim.finished)
	var manual:Dictionary={}
	if "--manual-view" in OS.get_cmdline_user_args():
		for pressed in [true,false]:
			var e:=InputEventKey.new();e.keycode=KEY_RIGHT;e.physical_keycode=KEY_RIGHT;e.pressed=pressed;root.push_input(e,true)
		manual=game.world.manual_top_focus()
		assert(not manual.is_empty())
	game.hud.save_requested.emit()
	var saved := Save.read_slot(game.BELT_PRACTICE_SLOT)
	if not manual.is_empty():assert(saved.manual_focus==manual and not original.has("manual_focus"))
	assert(saved.mission_id == "t11" and saved.state.workers[0].progress > 0.2)
	assert(Save.write_slot("t02",game.sim,"user://bad_belt.rrs") == ERR_INVALID_DATA)
	var impossible := saved.duplicate(true)
	impossible.state.workers[0].belt_level = 4
	assert(not Save.restore(game.sim,impossible))
	assert(Save.read_slot() == original and Save.read_checkpoint("t02") == original)
	game.hud.menu_requested.emit()
	open_practice("Продолжить практику")
	if not manual.is_empty():assert(game.world.manual_top_focus().at.is_equal_approx(manual.at))
	miner = game.sim.workers[0]
	assert(miner.state == "upgrading_belt" and miner.belt_level == 0 and miner.progress == saved.state.workers[0].progress)
	assert(until(func(): return miner.belt_level == 1, 8.0))
	game.world.miner_pressed.emit(0)
	assert(game.hud._belt_action.text.begins_with("2/3") and not game.hud._miner_buttons["hammer"][0].disabled)
	assert(game.hud._objective.text.contains("заберите молоток"))
	game.hud._miner_buttons["hammer"][0].pressed.emit()
	assert(miner.state == "fetching_tool" and not miner.tools.has("hammer"))
	assert(until(func(): return miner.tools.has("hammer"), 4.0))
	assert(not game.sim.finished and game.hud._belt_action.text.begins_with("3/3"))
	assert(game.hud._objective.text.contains("Откройте проход"))
	if "--screenshot" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1]) == OK)
	if "--max" in OS.get_cmdline_user_args():
		for level in [2,3]:
			game.hud._belt_action.pressed.emit()
			assert(until(func(): return miner.belt_level == level, 12.0))
		assert(game.hud._belt_action.disabled and game.hud._belt_action.text.begins_with("3/5"))
		assert(not game.sim.request_belt_upgrade(0))
	game.world.tile_pressed.emit(Vector2i(5,2))
	assert(until(func(): return game.sim.cells[Vector2i(5,2)] == "floor", 30.0))
	game.world.tile_pressed.emit(Vector2i(6,2))
	assert(until(func(): return game.sim.finished, 35.0) and game.sim.crystals == 1)
	assert(game.completed.is_empty() and game.completed_practices==[Campaign.BELT_PRACTICE_ID] and preload("res://game/campaign_slots.gd").profile(1).practices==[Campaign.BELT_PRACTICE_ID])
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "t02" and not game.sim.workers[0].has("belt_level"))
	assert(Save.read_checkpoint("t02") == original)
	var legacy_path := OS.get_environment("RR_LEGACY_T02")
	if legacy_path.is_empty():
		legacy_path = "res://tests/fixtures/pre_belt_practice_t02_v31.rrs"
	var legacy := Save.read_slot(legacy_path)
	assert(legacy.version == 31 and legacy.state.workers[0].state == "fetching_tool")
	assert(game._restore_mission_slot(legacy))
	assert(not game.sim.workers[0].has("belt_level"))
	assert(until(func(): return game.sim.workers[0].get("tools", []).has("drill"),15.0))
	print("T02_C6D9477_V31_RESTORED")
	print("T02_BELT_PRACTICE_OK: full belt rejects before upgrade; physical exercise resumes; three tools and real crystal win without campaign credit")
	quit()

func open_practice(caption: String) -> void:
	game.menu._list("training")
	game.menu._rows[1].pressed.emit()
	var launch := find_button(game.menu._brief, caption)
	assert(is_instance_valid(launch) and launch.visible)
	launch.pressed.emit()

func find_button(node: Node, caption: String) -> Button:
	if node is Button and node.text == caption: return node
	for child in node.get_children():
		var found := find_button(child, caption)
		if found != null: return found
	return null

func step(seconds: float) -> void:
	game.sim.advance(seconds)
	game._process(0.0)

func until(predicate: Callable, period: float) -> bool:
	for i in range(ceili(period * 10)):
		step(0.1)
		if predicate.call(): return true
	return predicate.call()
