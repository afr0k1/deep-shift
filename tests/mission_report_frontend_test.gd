extends SceneTree

const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.menu.mission_selected.emit("t01")
	assert(game.sim.elapsed_ticks == 0)
	game.hud.time_requested.emit("pause")
	game._process(3.0)
	assert(game.sim.elapsed_ticks == 0)
	game.hud.time_requested.emit("pause")
	game.hud.time_requested.emit("faster")
	game._process(0.40)
	assert(is_equal_approx(game.sim.elapsed_active_seconds(),0.4))
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(is_equal_approx(game.sim.elapsed_active_seconds(),0.4))
	_complete_lesson(game)
	assert(game.hud._victory.visible and game.hud._report_runtime.text.begins_with("Время 00:")
		and game.hud._report_survey.text.begins_with("Разведано:"))
	var final_time: int = game.sim.elapsed_ticks
	game._process(6.0)
	assert(game.sim.elapsed_ticks == final_time)
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("t01")
	var legacy := Save.capture("t01",game.sim)
	legacy.version = 15
	legacy.state.erase("elapsed_ticks")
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
	var bytes := var_to_bytes(legacy)
	var file := FileAccess.open(Save.SLOT,FileAccess.WRITE)
	file.store_buffer(Save.MAGIC.to_ascii_buffer())
	file.store_buffer(Save._digest(bytes))
	file.store_buffer(bytes)
	file.close()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.elapsed_ticks == -1)
	_complete_lesson(game)
	assert(game.hud._victory.visible and game.hud._report_runtime.text == "Время не записано")
	print("MISSION_REPORT_FRONTEND_OK: paused and accelerated time, saved timing, results and legacy unknown")
	quit(0)

func _complete_lesson(game) -> void:
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(Vector2i(4,1))
	assert(_wait_until(game, func(): return game.sim.crystals >= 1, 45.0),
		"the lesson crystal must be mined and delivered before the move order")
	game.world.miner_pressed.emit(0)
	game.world.ground_command.emit(Vector2i(6,2))
	assert(_wait_until(game, func(): return game.sim.finished, 35.0),
		"the worker must actually reach the move objective")
	game._process(0.0)
	assert(game.sim.finished)

func _wait_until(game, condition: Callable, seconds: float) -> bool:
	for i in ceili(seconds / 0.1):
		if condition.call():
			return true
		game.sim.advance(0.1)
		if i % 3 == 0:
			game._update_fog()
	game._update_fog()
	return condition.call()
