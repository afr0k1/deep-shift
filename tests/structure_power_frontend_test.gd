extends SceneTree
## The actual Oresome! network routes through the test Pad to two other structures.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m18")
	game.set_process(false)
	var plant := Vector2i(1,7)
	var support := Vector2i(1,6)
	var pad := Vector2i(1,8)
	var gap := Vector2i(2,8)
	_order(game,"dig",gap)
	for i in 200:
		game.sim.advance(.05)
		if i % 6 == 0: game._update_fog()
	_order(game,"road",gap)
	assert(game.sim.structures[pad].powered and game.sim.structures[plant].powered and game.sim.structures[support].powered)
	_order(game,"dig",game.sim.base)
	assert(not game.sim.can_toggle_structure_power(game.sim.base))
	_order(game,"dig",plant)
	assert(not game.sim.can_toggle_structure_power(plant) and game.sim.structures[plant].powered)
	_order(game,"dig",pad)
	assert(game.sim.can_toggle_structure_power(pad))
	var stock: int = game.sim.crystals
	var air: float = game.sim.oxygen_remaining
	game.hud.structure_power_requested.emit()
	assert(not game.sim.structures[pad].powered and game.sim.structures[pad].manual_off)
	assert(game.sim._connected.has(pad) and game.sim.structures[plant].powered and game.sim.structures[support].powered)
	game.sim.advance(1.0)
	assert(game.sim.oxygen_remaining == air)
	_order(game,"vehicle",pad)
	assert(game.sim.crystals == stock)
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.structures[pad].manual_off)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and not game.sim.structures[pad].powered and game.sim.structures[support].powered)
	_order(game,"dig",pad)
	game.hud.structure_power_requested.emit()
	assert(game.sim.structures[pad].powered and not game.sim.structures[pad].get("manual_off",false))
	_order(game,"vehicle",pad)
	assert(game.sim.crystals == stock-1 and game.sim.workers.any(func(w): return w.state == "boarding"))
	print("STRUCTURE_POWER_FRONTEND_OK: off pad doesn't break relay; old source and life support stay on; saved state and real order")
	quit(0)

func _order(game, command: String, cell: Vector2i) -> void:
	game.hud.select_mode(command)
	game.world.tile_pressed.emit(cell)
