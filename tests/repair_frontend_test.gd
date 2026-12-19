extends SceneTree
## Build next to the route of an authored Ice Spy rockfall and repair via the HUD.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m15")
	game.set_process(false)
	var plant := Vector2i(8,7)
	game.hud.select_mode("road")
	for x in range(4,8):
		game.world.tile_pressed.emit(Vector2i(x,7))
	game.hud.select_mode("power_station")
	game.world.tile_pressed.emit(plant)
	assert(game.sim.structures[plant].powered)
	_tick(game,445)
	game.world.render(game.sim)
	assert(game.world._damage_markers.has(plant) and game.world._damage_markers[plant].visible)
	assert(game.sim.structures[plant].integrity == 30 and not game.sim.structures[plant].powered)
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(plant)
	assert(game.hud._inspection.visible and game.hud._repair.visible)
	assert(game.hud._integrity_line.text.contains("30%"))
	game.hud._repair.pressed.emit()
	assert(game.hud._repair.disabled)
	_tick(game,105)
	game._process(0.0)
	assert(game.sim.structures[plant].powered)
	assert(not game.world._damage_markers.has(plant))
	assert(game.hud._integrity_line.text.contains("100%") and not game.hud._repair.visible)
	game.hud.restart_requested.emit()
	assert(not game.hud._inspection.visible and game.world._damage_markers.is_empty())
	print("REPAIR_FRONTEND_OK: authored cave-in, visible marker, repair command and restored power")
	quit(0)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
