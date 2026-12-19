extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m23")
	var den := Vector2i(2,3)
	var powered := Vector2i(2,8)
	var placement := Vector2i(2,5)
	game.sim.stock_slug.rng = 17
	_action(game,"power_station",powered)
	_action(game,"energy_fence",Vector2i(2,9))
	_ticks(game,600)
	for seam in [Vector2i(4,4),Vector2i(6,4),Vector2i(8,4),Vector2i(4,2)]:
		_action(game,"dig",seam)
		_ticks(game,240)
	assert(game.sim.crystals == 10 and game.hud._mode_selectable("sonic_repellent"))
	_action(game,"dig",Vector2i(6,2))
	for _i in range(260):
		_ticks(game,1)
		if _active_slug(game,den).size() > 0:
			break
	assert(game.sim.crystals == 11 and not _active_slug(game,den).is_empty() and not game.sim.slug_drains.has(powered))
	var stock: int = game.sim.crystals
	var prepare_index := -1
	var distance := 999
	for i in game.sim.workers.size():
		var worker: Dictionary = game.sim.workers[i]
		if worker.state == "idle" and worker.vehicle.is_empty():
			var d: int = worker.cell.distance_squared_to(game.sim.base)
			if d < distance:
				prepare_index = i
				distance = d
	assert(prepare_index >= 0)
	game.world.miner_pressed.emit(prepare_index)
	_action(game,"sonic_repellent",placement)
	assert(game.sim.workers[prepare_index].state == "sonic_fetch",game.sim.message)
	for _i in range(160):
		_ticks(game,1)
		if game.sim.workers[prepare_index].state == "sonic_arming":
			break
	assert(game.sim.workers[prepare_index].state == "sonic_arming",game.sim.message)
	game.world.render(game.sim)
	assert(game.world._sonic_devices.has(placement))
	assert(not _active_slug(game,den).is_empty() and _active_slug(game,den).get("sonic_retreat",0) <= 0.0)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m23" and game.sim.workers[prepare_index].state == "sonic_arming")
	var defence: int = game.sim.monsters_repelled
	for _i in range(60):
		_ticks(game,1)
		if _active_slug(game,den).get("sonic_retreat",0) > 0.0:
			break
	var slug := _active_slug(game,den)
	assert(not slug.is_empty() and slug.get("sonic_retreat",0) > 0 and slug.state == "retreating",game.sim.message)
	assert(game.world.has_node("SlugRepellentWave") and game.sim.structures[powered].powered
			and not game.sim.slug_drains.has(powered) and game.sim.crystals == stock and game.sim.monsters_repelled == defence)
	print("SLUG_REPELLENT_FRONTEND_OK: real Tool Store fetch, visual placement, saved countdown and Slug retreat")
	quit(0)

func _active_slug(game, den: Vector2i) -> Dictionary:
	for actor in game.sim.monsters:
		if actor.kind == "slug" and actor.den == den and actor.state != "gone":
			return actor
	return {}

func _action(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _ticks(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
