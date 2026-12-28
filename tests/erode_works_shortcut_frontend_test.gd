extends SceneTree
const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")
const Campaign := preload("res://missions/campaign.gd")
const HARD := Vector2i(23,4)
const SOFT := [Vector2i(17,13),Vector2i(23,13)]

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if FileAccess.file_exists(Save.SLOT):
		push_error("Run this save/continue test with an isolated user data directory.")
		quit(1)
		return
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	for queued: bool in [false, true]:
		var fixture := "res://tests/fixtures/pre_specialist_m10_%s_v31.rrs" % ("queued_blast" if queued else "unrevealed")
		var old := Save.read_slot(fixture)
		assert(old.version == 31 and old.mission_id == "m10" and not old.state.strict_explosives_training)
		assert(FileAccess.get_file_as_bytes(fixture).size() > 0)
		var file := FileAccess.open(Save.SLOT, FileAccess.WRITE)
		assert(file != null)
		file.store_buffer(FileAccess.get_file_as_bytes(fixture))
		file.close()
		game.menu.continue_requested.emit()
		assert(game.current_id == "m10" and not game.sim.strict_explosives_training)
		assert(game.world._unknown_material.get_shader_parameter("eroded_transition"))
		assert(game.sim.blast_cells.has(HARD) == queued)
		assert(game.sim.revealed.has(HARD) == queued)
		assert(not game.sim.revealed.has(game.sim.hq_cell))
		if not queued:
			assert(_open_north(game))
			_order(game,"dynamite",HARD)
			assert(game.sim.blast_cells.has(HARD))
		assert(_wait(game, func(): return game.sim.recovered_hq))
		assert(game.sim.blast_count == 1 and not game.sim.finished)
		game.hud.menu_requested.emit()
		Save.delete_slot()
	print("ERODE_WORKS_GENUINE_V31_FIXTURES_OK: pre-reveal and queued unqualified blast retain original rule")
	var args := OS.get_cmdline_user_args()
	var screen := args[1] if args.size() == 2 and args[0] == "--screenshot" else ""
	assert(await _fresh(game, false, ""))
	game.hud.menu_requested.emit()
	assert(await _fresh(game, true, screen))
	Save.delete_slot()
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m02")
	assert(game.current_id == "m02" and not game.world._unknown_material.get_shader_parameter("eroded_transition"))
	print("ERODE_WORKS_SHORTCUT_FRONTEND_OK")
	quit(0)

func _open_north(game) -> bool:
	for p in [Vector2i(8,7),Vector2i(13,8),Vector2i(17,5)]:
		_order(game,"dig",p)
		assert(_wait(game,func(): return game.sim.cells[p] in ["floor","rubble"]))
		game._update_fog()
	return game.sim.revealed.has(HARD) and not game.sim.revealed.has(game.sim.hq_cell)

func _fresh(game, buy_road: bool, screenshot_path: String) -> bool:
	game.menu.mission_selected.emit("m10")
	var store: Vector2i = game.sim.base
	assert(game.sim.ore == 1 and game.sim.goal == 15 and not game.sim.revealed.has(HARD))
	assert(game.world._unknown_material.get_shader_parameter("eroded_transition"))
	if not buy_road:
		_expect_opaque_rim(game)
	if buy_road:
		_order(game,"road",Vector2i(4,9))
		assert(game.sim.ore == 0 and game.sim.roads.has(Vector2i(4,9)))
	var expected_ore := 0 if buy_road else 1
	assert(_open_north(game))
	assert(game.sim.strict_explosives_training)
	_order(game,"dynamite",HARD)
	assert(not game.sim.blast_cells.has(HARD) and game.sim.ore == expected_ore)
	_order(game,"upgrade",store)
	assert(game.sim.structures[store].level == 1 and game.sim.ore == expected_ore)
	assert(game.sim.cells[Vector2i(4,9)] == "lava")
	var veins := [Vector2i(2,4),Vector2i(4,4),Vector2i(11,6),Vector2i(19,6)]
	if buy_road:
		veins.append(Vector2i(20,6))
	for p in veins:
		_order(game, "dig", p)
	assert(_wait(game, func(): return game.sim.ore == 5))
	_order(game, "upgrade", store)
	assert(game.sim.ore == 0 and game.sim.structures[store].level == 2)
	_order(game,"dig",store)
	assert(game.hud._explosives_action.visible and not game.hud._explosives_action.disabled)
	if not screenshot_path.is_empty() and DisplayServer.get_name() != "headless":
		game.world.render(game.sim)
		game.world.focus_cell(store,7.0)
		game.hud.render(game.sim)
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(screenshot_path) == OK)
	game.hud._explosives_action.pressed.emit()
	assert(_wait(game,func(): return game.sim.workers.any(func(w): return w.get("explosives_expert",false))))
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m10" and game.sim.strict_explosives_training)
	assert(game.sim.structures[store].level == 2 and game.sim.workers.any(func(w): return w.get("explosives_expert",false)))
	assert(game.sim.cells[HARD] == "hard_rock" and not game.sim.blast_cells.has(HARD))
	_order(game,"dynamite",HARD)
	assert(game.sim.blast_cells.has(HARD))
	assert(_wait(game,func(): return game.sim.blast_count == 1))
	assert(_wait(game,func(): return game.sim.recovered_hq))
	assert(SOFT.all(func(p): return game.sim.cells[p] == "wall") and not game.sim.finished)
	game._update_fog()
	for p in game.sim.cells:
		if game.sim.cells[p] == "crystal" and game.sim.revealed.has(p):
			_order(game,"dig",p)
	assert(_wait(game,func(): return game.sim.finished))
	assert(game.sim.crystals == 15 and game.sim.rescued == 0 and SOFT.all(func(p): return game.sim.cells[p] == "wall"))
	if OS.get_cmdline_user_args().has("report"):
		game._process(0.);await process_frame
		assert(game.hud._report_heading.text=="Задача выполнена" and game.hud._result.text.begins_with("На складе: 15 кр.") and not game.hud._result.text.contains("Воздух:"))
	print("ERODE_WORKS_SHORTCUT_OK: bought road=", buy_road, ", qualified after Continue, stock 15, soft bypass untouched")
	return true

func _expect_opaque_rim(game) -> void:
	# The art profile does not sample the structure or identity of hidden room cells.
	var cap: MeshInstance3D = game.world._unknown_cap
	var before := cap.mesh.surface_get_arrays(0)
	var original := {}
	for cell in game.sim.cells:
		if game.sim.revealed.has(cell): continue
		original[cell] = game.sim.cells[cell]
		game.sim.cells[cell] = "floor" if original[cell] != "floor" else "crystal"
	assert(not original.is_empty())
	game.world.render(game.sim)
	assert(cap.mesh.surface_get_arrays(0) == before)
	for cell in original: game.sim.cells[cell] = original[cell]
	game.world.render(game.sim)
	print("ERODE_WORKS_RIM_OPAQUE_OK: ",original.size()," substituted hidden cells preserve cap geometry")

func _order(game, mode: String, p: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(p)

func _wait(game, cond: Callable) -> bool:
	for i in 4200:
		if cond.call():
			return true
		game.sim.advance(.05)
		if i % 4 == 0:
			game._update_fog()
	game._update_fog()
	return cond.call()
