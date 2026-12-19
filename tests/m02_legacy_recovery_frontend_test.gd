extends SceneTree

const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")
const Critical := Vector2i(1,4)
const Extra := Vector2i(1,6)
const Plant := Vector2i(1,2)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m01"]
	if "--real-old-save" not in OS.get_cmdline_user_args():
		game.menu.mission_selected.emit("m02")
		# Portable approximation; the --real-old-save branch uses the unmodified
		# blocked slot produced by the exported PCK and ordinary HUD commands.
		game.sim.piles.clear()
		game.sim.ore = 11
		game.sim.crystals = 4
		for road in [Critical,Vector2i(1,5),Extra]:
			game.sim.roads[road] = false
		game.sim.structures[Vector2i(1,3)] = {"kind":"teleport_pad","powered":false,"level":2}
		game.sim.structures[game.sim.base].level = 2
		game.sim._update_power()
		game.hud.save_requested.emit()
		game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m02" and game.sim.ore == 11 and not game.sim.finished)
	assert(game.hud._objective.text.contains("12 руды"))
	_click(game,"dig",Critical)
	assert(not game.sim.can_reclaim_training_road(Critical))
	assert(not game.sim.reclaim_training_road(Critical) and game.sim.ore == 11)
	_click(game,"dig",Extra)
	assert(game.sim.can_reclaim_training_road(Extra))
	game.hud.road_reclaim_requested.emit()
	assert(game.sim.ore == 13 and not game.sim.roads.has(Extra) and game.sim.roads.has(Critical))
	game.hud.road_reclaim_requested.emit()
	assert(game.sim.ore == 13, "no double refund")
	_click(game,"power_station",Plant)
	assert(game.sim.construction_sites.has(Plant))
	# Observe delivery and completion, rather than assuming old carrier speed.
	for i in ceili(150.0/.05):
		if game.sim.finished or game.sim.failed: break
		game.sim.advance(.05)
	assert(game.sim.finished and game.sim.structures[Plant].powered and game.sim.ore == 1)
	game.hud.menu_requested.emit()
	game.menu.quit_requested.emit()
	assert(game._quit_dialog.visible)
	game._quit_dialog.hide()
	print("M02_LEGACY_RECOVERY_OK: no restart, critical path protected, only one refund, completed power; quit confirmation")
	quit(0)

func _click(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
