extends SceneTree

const Game := preload("res://game/main.tscn")
const Store := Vector2i(3, 7)
const Road := Vector2i(4, 7)
const Plant := Vector2i(4, 6)
const Fence := Vector2i(5, 7)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.menu.mission_selected.emit("t08")
	game.set_process(false)
	var strikes: Array[Vector2i] = []
	game.sim.defense_store_struck.connect(func(cell): strikes.append(cell))
	var started := func() -> bool:
		return game.sim.monsters[0].state == "roaming" and game.sim.monsters[0].cell != Store
	assert(_until(game, started, 16.0) and not game.sim.defense_alert_active)
	assert(not game.sim.structures[Store].has("integrity") and strikes.is_empty())
	var hit := func() -> bool: return not strikes.is_empty()
	assert(_until(game, hit, 12.0) and strikes == [Store])
	assert(game.sim.monsters[0].cell == Store and game.sim.monsters[0].state == "retreating")
	assert(game.sim.structures[Store].integrity == 90 and game.sim.defense_alert_active)
	assert(game.sim.crystals == 1 and not game.sim.finished and game.sim.monsters_repelled == 0)
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(Store)
	game.world.render(game.sim)
	game._sync_structure_inspection()
	game.hud.render(game.sim)
	assert(game.world._damage_markers.has(Store) and game.hud._defense_button.text == "Отбой")
	if DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().size() == 2:
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[1]) == OK)
	game.hud.defense_alert_requested.emit()
	assert(not game.sim.defense_alert_active)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.structures[Store].integrity == 90 and not game.sim.defense_alert_active)
	assert(game.hud._defense_button.text == "Тревога")
	assert(_until(game, func(): return game.sim.monsters[0].state == "warning", 12.0))
	assert(not game.sim.defense_alert_active and strikes == [Store])
	assert(_until(game, func(): return strikes.size() == 2, 20.0))
	assert(game.sim.structures[Store].integrity == 80 and game.sim.defense_alert_active)
	_order(game, "road", Road)
	_order(game, "power_station", Plant)
	_order(game, "energy_fence", Fence)
	assert(game.sim.structures[Fence].powered)
	assert(_until(game, func(): return game.sim.finished, 35.0) and game.sim.monsters_repelled == 1)
	assert(strikes == [Store, Store] and game.sim.structures[Store].integrity == 80)
	print("T08_STORE_STRIKE_FRONTEND_OK: contact damage, Off survives Continue, next strike re-arms, late fence wins")
	quit(0)

func _order(game, action: String, cell: Vector2i) -> void:
	game.hud.select_mode(action)
	game.world.tile_pressed.emit(cell)

func _until(game, predicate: Callable, cap_seconds: float) -> bool:
	for i in ceili(cap_seconds / .05):
		if predicate.call(): return true
		game.sim.advance(.05)
		if i % 4 == 0: game._update_fog()
	return predicate.call()
