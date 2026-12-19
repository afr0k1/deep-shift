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
	game.menu.mission_selected.emit("m01")
	game._process(.5)
	var prior: int = game.sim.elapsed_ticks
	key(game,KEY_ESCAPE)
	assert(game.pause_menu.visible and game.paused and game.world.animation_paused and game.world.visible and not game.menu.visible)
	game._process(2.0)
	assert(game.sim.elapsed_ticks == prior)
	var before: int = game.sim.queued.size()
	game.world.tile_pressed.emit(Vector2i(4,4))
	assert(game.sim.queued.size() == before)
	key(game,KEY_F5)
	assert(Save.read_slot().state.elapsed_ticks == prior and game.pause_menu._status.text == "Сохранено.")
	game.pause_menu.settings_requested.emit()
	assert(game.graphics_menu.visible and game.pause_menu.visible)
	key(game,KEY_ESCAPE)
	assert(not game.graphics_menu.visible and game.pause_menu.visible and game.paused)
	game.pause_menu.quit_requested.emit()
	assert(game._quit_dialog.visible and game.pause_menu.visible)
	game._quit_dialog.hide()
	key(game,KEY_ESCAPE)
	assert(not game.pause_menu.visible and not game.paused and not game.world.animation_paused)
	game._process(.5)
	assert(game.sim.elapsed_ticks > prior)
	game.hud.time_requested.emit("pause")
	key(game,KEY_ESCAPE)
	game.pause_menu.continue_requested.emit()
	assert(game.paused, "return to intentional prior pause instead of resuming unexpectedly")
	var toolbar_pause: Array = game.hud._flight.find_children("*","Button",true,false).filter(
		func(b): return b.tooltip_text == "Пауза и выход (Esc)")
	assert(toolbar_pause.size() == 1)
	toolbar_pause[0].pressed.emit()
	assert(game.pause_menu.visible, "the mouse-accessible pause button also opens the menu")
	game.pause_menu.menu_requested.emit()
	assert(game.menu.visible and not game.world.visible and not game.pause_menu.visible)
	print("NATIVE_PAUSE_FRONTEND_OK: Escape modal, pause, Save, settings focus, exit confirmation, resume")
	quit(0)

func key(game: Node, code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_key_input(event)
