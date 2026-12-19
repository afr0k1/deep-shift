extends SceneTree
## Exercise m05 warning and restart/continue without replaying an applied impact.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m05")
	game.set_process(false)
	var cell := Vector2i(6,7)
	var support := Vector2i(6,6)
	assert(game.sim.revealed.has(cell) and not game.sim.ceiling_hazards[cell].warning)
	_tick(game,105)
	game._process(0.0)
	assert(game.world._ceiling_warnings.has(cell) and not game.world._collapse_warnings.has(support))
	assert(game.sim.cells[cell] == "floor")
	game.hud.save_requested.emit()
	game._show_menu()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.ceiling_hazards[cell].warning)
	_tick(game,44)
	assert(game.sim.ceiling_hazards[cell].done and game.sim.rubble_depth[cell] == 2)
	game._process(0.0)
	assert(game.world._ceiling_bursts.has(cell) and not game.world._ceiling_warnings.has(cell))
	for side_fall in game.world._collapse_bursts:
		assert(side_fall.cell != cell)
	game.hud.save_requested.emit()
	game._show_menu()
	game.menu.continue_requested.emit()
	_tick(game,160)
	game._process(0.0)
	assert(game.sim.rubble_depth[cell] == 2 and game.world._ceiling_bursts.is_empty())
	game.menu.mission_selected.emit("m05")
	game.hud.select_mode("reinforce")
	game.world.tile_pressed.emit(support)
	_tick(game,480)
	game._process(0.0)
	assert(game.sim.reinforced_walls.has(support) and game.sim.cells[cell] == "floor")
	assert(game.sim.cells[Vector2i(5,6)] == "floor" and not game.world._collapse_warnings.has(support))
	assert(not game.world._ceiling_warnings.has(cell) and not game.world._ceiling_bursts.has(cell))
	print("CEILING_FRONTEND_OK: original-style alert, real falling debris, save/continue once and support prevention")
	quit(0)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()
