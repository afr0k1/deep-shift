extends SceneTree
## Exercise physical modifier events through MineView's terrain picker.
const Game := preload("res://game/main.tscn")
const PcTempo := preload("res://game/pc_tempo.gd")
const WALL := Vector2i(3, 2)
const ROWS := ["SSSSSSS", "SB....S", "S.W#W.S", "SSSSSSS"]

func _initialize() -> void:
	call_deferred("_test")


func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = preload("res://missions/campaign.gd").PLAYABLE.keys()
	game.menu.mission_selected.emit("m02")
	_start_fixture(game, PcTempo.STANDARD)
	assert(game.hud._tools["dig"][0].tooltip_text.contains("Shift+ЛКМ"))
	_click(game, true)
	assert(game.sim.queued.has(WALL) and not game.sim.assisted_drill_work.has(WALL),
		"Shift on a fresh wall remains ordinary first selection")
	game.sim.advance(1.0 / 30.0)
	assert(game.sim.can_assign_drill_helper(WALL))
	_click(game, true)
	assert(game.sim.queued.has(WALL) and game.sim.assisted_drill_work.has(WALL))
	assert(game.mode == "dig")
	# A helper en route is not an active driller.
	var helper := 0 if game.sim.workers[0].state == "moving" else 1
	var primary := 1 - helper
	game.sim.assisted_drill_work[WALL] = 0.37
	game.world.miner_pressed.emit(helper)
	assert(game.hud._miner_task == "Идёт к стене")
	game.world.miner_pressed.emit(primary)
	assert(game.hud._miner_task == "Бурит · 30%")
	game.sim.advance(1.0 / 30.0)
	# Different personal strokes now share the same active wall readout.
	game.sim.assisted_drill_work[WALL] = 0.37
	game.sim.workers[0].progress = 0.16
	game.sim.workers[1].progress = 0.24
	for i in 2:
		game.world.miner_pressed.emit(i)
		assert(game.hud._miner_task == "Бурят вдвоём · 30%", "both selected miners read the common wall progress")
	game.sim.workers[helper].stun = 1.0
	game.world.miner_pressed.emit(helper)
	assert(game.hud._miner_task == "Оглушён")
	game.world.miner_pressed.emit(primary)
	assert(game.hud._miner_task == "Бурит · 30%")
	game.sim.workers[helper].stun = 0.0
	game.sim.workers[helper].state = "direct_move"
	game.world.miner_pressed.emit(primary)
	assert(game.hud._miner_task == "Бурит · 30%")
	game.sim.workers[helper].state = "digging"
	_click(game, true)
	assert(game.sim.queued.has(WALL), "an unavailable third helper must not cancel the job")
	_click(game, false)
	assert(not game.sim.queued.has(WALL) and not game.sim.assisted_drill_work.has(WALL),
		"normal second click still clears the entire drill order")

	_start_fixture(game, PcTempo.LEGACY)
	assert(not game.hud._tools["dig"][0].tooltip_text.contains("Shift+ЛКМ"))
	_click(game, false)
	_click(game, true)
	assert(not game.sim.queued.has(WALL), "legacy modifier behaves like an ordinary click")
	print("DRILL_HELPER_FRONTEND_OK")
	quit()


func _start_fixture(game, tempo: int) -> void:
	game.sim.load_mission({"rows": ROWS, "goal": 99, "work_tempo": tempo})
	game._present_mission()
	game.hud.select_mode("dig")
	var point := Vector3(WALL.x, 1.8, WALL.y)
	game.world.cam.position = point + Vector3(0, 9.0, 4.0)
	game.world.cam.look_at(point)


func _click(game, shift: bool) -> void:
	var point: Vector2 = game.world.cam.unproject_position(Vector3(WALL.x, 1.8, WALL.y))
	assert(game.world._pick(point) == WALL)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = point
	click.pressed = true
	click.shift_pressed = shift
	game.world._unhandled_input(click)
