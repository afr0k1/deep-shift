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
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(Vector2i(4,4))
	# The warehouse can only be inspected after the wall is opened and fog lifts.
	for i in 300:
		game.sim.advance(0.1)
		game._update_fog()
		if game.sim.revealed.has(game.sim.base):
			break
	assert(game.sim.revealed.has(game.sim.base), "the opening dig must reveal the warehouse")
	game._process(0.0)
	var initial: int = game.hud._inspection_draws
	for _i in 60:
		game._sync_structure_inspection()
	assert(game.hud._inspection_draws == initial)
	game.world.tile_pressed.emit(game.sim.base)
	assert(game.hud._inspection.visible and game.hud._integrity_line.text == "Прочность  100%")
	assert(game.hud._inspection_draws == initial + 1)
	game.sim.structures[game.sim.base]["integrity"] = 68
	game._sync_structure_inspection()
	assert(game.hud._inspection_draws == initial + 2 and game.hud._integrity_line.text == "Прочность  68%")
	game.hud.set_reinforcement_inspection(true,true,2,9,0.42)
	var at_countdown: int = game.hud._inspection_draws
	game.hud.set_reinforcement_inspection(true,true,2,9,0.41)
	assert(game.hud._inspection_draws == at_countdown)
	game.hud.set_reinforcement_inspection(true,true,2,9,0.3)
	assert(game.hud._inspection_draws == at_countdown + 1 and game.hud._reinforcement_label.text.contains("0.3"))
	print("INSPECTION_BATCH_FRONTEND_OK: unchanged frames, one render per panel update, accurate countdown")
	quit(0)
