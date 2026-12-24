extends SceneTree
## Real Hot Stuff scenario: strict engineer repair through the native HUD.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m24")
	game.set_process(false)
	assert(game.current_id == "m24" and game.sim.strict_repair)
	var plant := Vector2i(3,7)
	var support := Vector2i(2,8)
	var workshop := Vector2i(2,7)
	_act(game, "power_station", plant)
	_act(game, "support_station", support)
	_act(game, "upgrade_station", workshop)
	assert(not game.sim.structures.has(workshop))
	_act(game, "upgrade", support)
	assert(game.sim.structures[support].level == 2)
	for tile in [Vector2i(1,8),Vector2i(1,7)]:
		_act(game,"road",tile)
		assert(game.sim.roads.get(tile,false),game.sim.message)
	game.hud.select_mode("upgrade_station")
	while game._dock_facing!=Vector2i.LEFT: game.hud.dock_orientation_requested.emit()
	_act(game, "upgrade_station", workshop)
	assert(game.sim.structures.get(workshop,{}).get("powered",false),game.sim.message)
	_act(game, "dig", workshop)
	assert(game.hud._training.visible and not game.hud._training.disabled)
	game.hud._training.pressed.emit()
	assert(game.hud._training.disabled)
	_tick(game, 90)
	game._process(0.0)
	assert(game.hud._engineers == 1 and game.hud._training.visible and not game.hud._training.disabled)
	assert(game.world.miners.any(func(m): return m.has_node("EngineerBadge") and m.get_node("EngineerBadge").visible))
	var rendered: Dictionary = game.world.buildings[workshop]
	assert(rendered.kind == "upgrade_station" and rendered.bounds.size.y > 1.0)
	_tick(game, 620)
	game._process(0.0)
	assert(game.sim.structures[plant].integrity == 30 and not game.sim.structures[plant].powered)
	_act(game, "dig", plant)
	assert(game.hud._repair.visible)
	game.hud._repair.pressed.emit()
	assert(game.sim.workers.any(func(w): return w.state == "fetching_tool" and w.get("tool_pending")=="spanner" and w.get("engineer", false)))
	_tick(game, 300)
	game._process(0.0)
	assert(game.sim.structures[plant].powered and not game.hud._repair.visible)
	print("ENGINEER_FRONTEND_OK: Hot Stuff workshop, trained engineer, recurring cave-in and restored power")
	quit(0)

func _act(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
