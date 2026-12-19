extends SceneTree

const GAME = preload("res://game/main.tscn")

func _initialize() -> void:
	call_deferred("_test_game")

func _test_game() -> void:
	# The sandbox is not an entry in the campaign.
	var game = GAME.instantiate()
	root.add_child(game)
	await process_frame
	game.current_id = "sandbox"
	game.menu.hide()
	game.world.show()
	game.hud.show()
	game._reset()
	game.set_process(false)
	var sim = game.sim
	if not _expect(sim.workers.size() == 3 and sim.goal == 10, "three workers and goal loaded"):
		return
	# Send a real mouse event through the viewport at a projected crystal.
	var crystal := Vector2i(5, 5)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.world.cam.unproject_position(Vector3(crystal.x, 1.08, crystal.y))
	root.push_input(click, true)
	if not _expect(sim.queued.has(crystal), "screen click queues the projected crystal"):
		return
	root.push_input(click, true)
	if not _expect(not sim.queued.has(crystal), "repeat click cancels the queued crystal"):
		return
	# Queue only playable interior tiles, use the same path as a player's click.
	for y in range(1, sim.height - 1):
		for x in range(1, sim.width - 1):
			var cell := Vector2i(x, y)
			if sim.cells.get(cell) in ["wall", "crystal", "ore"]:
				game.world.tile_pressed.emit(cell)
	for tick in range(3000):
		sim.advance(0.1)
		if sim.finished:
			break
	game.world.render(sim)
	game.hud.render(sim)
	if not _expect(sim.finished and sim.crystals == 10, "winning delivery from mission start"):
		print("crystals=", sim.crystals, " ore=", sim.ore, " queued=", sim.queued, " workers=", sim.workers)
		return
	game.hud.restart_requested.emit()
	if not _expect(not sim.finished and sim.crystals == 0 and sim.queued.is_empty(), "restart clears all progress"):
		return
	game._sound.stop()
	game.queue_free()
	await process_frame
	print("PLAYTHROUGH_OK")
	quit(0)

func _expect(condition: bool, label: String) -> bool:
	if not condition:
		push_error("PLAYTHROUGH_FAILED: " + label)
		quit(1)
	return condition
