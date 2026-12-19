extends SceneTree

const Game := preload("res://game/main.tscn")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.menu.mission_selected.emit("m01")
	assert(game.sim.workers.size() == 3)
	var before: Vector3 = game.world.miners[0].position
	for i in 42:
		game._process(0.05)
	var first: Node3D = game.world.miners[0].get_node("Suit/Head")
	var hat: Node3D = game.world.miners[0].get_node("Suit/HardHat")
	var neighbor: Node3D = game.world.miners[1].get_node("Suit/Head")
	assert(absf(first.rotation.y) > 0.10)
	assert(absf(neighbor.rotation.y - first.rotation.y) > 0.08)
	assert(first.rotation.is_equal_approx(hat.rotation))
	assert(game.world.miners[0].position.is_equal_approx(before))
	var fixed: Vector3 = first.rotation
	game.hud.time_requested.emit("pause")
	for i in 36:
		game._process(.05)
	assert(first.rotation.is_equal_approx(fixed))
	game.hud.time_requested.emit("pause")
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(0)
	var cell: Vector2i = game.sim.workers[0].cell + Vector2i.RIGHT
	if not game.sim.cells.get(cell) in ["base","floor","rubble"]:
		cell = game.sim.workers[0].cell + Vector2i.LEFT
	game.world.ground_command.emit(cell)
	for i in 11:
		game._process(.05)
	assert(absf(first.rotation.y) < absf(fixed.y) * 0.45, "agent pays attention to movement order instead of finishing the idle glance")
	print("MINER_IDLE_GAZE_FRONTEND_OK: individualized glances, fixed boots, pause and immediate handoff")
	quit()
