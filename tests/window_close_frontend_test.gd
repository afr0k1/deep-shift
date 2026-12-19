extends SceneTree

const Game := preload("res://game/main.tscn")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	root.close_requested.emit()
	assert(game._quit_dialog.visible and game.menu.visible)
	assert(not game._quit_dialog.dialog_text.contains("Несохранённые"))
	await _cancel(game)
	assert(game.menu.visible and not game._quit_dialog.visible)

	game.menu.mission_selected.emit("m01")
	game._process(0.5)
	var elapsed: int = game.sim.elapsed_ticks
	root.close_requested.emit()
	assert(game._quit_dialog.visible and game.world.visible and not game.pause_menu.visible)
	assert(game._quit_dialog.dialog_text.contains("Несохранённые"))
	assert(game.world.animation_paused and game.world.orbit_input_blocked)
	game._process(2.0)
	assert(game.sim.elapsed_ticks == elapsed)
	root.close_requested.emit()
	assert(game._quit_dialog.visible)
	await _cancel(game)
	assert(not game._quit_dialog.visible and not game.world.animation_paused and not game.world.orbit_input_blocked)
	game._process(0.5)
	assert(game.sim.elapsed_ticks > elapsed)

	game._open_pause_menu()
	game.pause_menu.settings_requested.emit()
	assert(game.graphics_menu.visible)
	root.close_requested.emit()
	assert(game._quit_dialog.visible and game.graphics_menu.visible)
	await _cancel(game)
	assert(game.graphics_menu.visible and game.pause_menu.visible and game.paused)
	assert(game.world.animation_paused and game.world.orbit_input_blocked)
	game._close_graphics()
	game._close_pause_menu()
	assert(not game.paused)

	var worker_count: int = game.sim.workers.size()
	game._evacuation_index = 0
	game._evacuation_dialog.popup_centered()
	root.close_requested.emit()
	await process_frame
	assert(game._quit_dialog.visible and not game._evacuation_dialog.visible)
	await _cancel(game)
	assert(game._evacuation_index == -1 and worker_count == game.sim.workers.size())
	assert(game.world.visible and not game.paused and not game.world.animation_paused)
	print("NATIVE_WINDOW_CLOSE_FRONTEND_OK: home and live mine, window cancellation, graphics return, no evacuation")
	quit(0)

func _cancel(game: Node) -> void:
	game._quit_dialog.get_cancel_button().pressed.emit()
	await process_frame
