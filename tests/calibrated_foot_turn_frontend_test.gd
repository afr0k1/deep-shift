extends SceneTree

const Game := preload("res://game/main.tscn")
const Sim := preload("res://game/mine_sim.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.menu.mission_selected.emit("t01")
	var miner: Node3D = game.world.miners[0]
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(0)
	game.world.ground_command.emit(Vector2i(6,2))
	var turning := false
	for i in 300:
		var old_cell: Vector2 = game.sim.workers[0].pos
		var old_yaw := miner.rotation.y
		game.sim.advance(Sim.STEP)
		game._update_fog()
		game.world.render(game.sim)
		var motion: Vector2 = game.sim.workers[0].pos - old_cell
		if motion.x > .008 and absf(angle_difference(old_yaw,PI*.5)) > .85:
			assert(miner.has_meta("turn_heading"))
			assert(absf(angle_difference(old_yaw,miner.rotation.y)) > .03)
			assert(absf(angle_difference(old_yaw,miner.rotation.y)) < .80, "don't snap perpendicular on the first step")
			turning = true
			break
	assert(turning)
	for i in 60:
		game.sim.advance(Sim.STEP)
		game.world.render(game.sim)
	assert(absf(angle_difference(miner.rotation.y,PI*.5)) < .16)
	print("CALIBRATED_FOOT_TURN_OK: the actual miner turns gradually along its path, without changing movement.")
	quit()
