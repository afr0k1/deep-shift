extends SceneTree
## Exercise m13's real HUD, including the crew-dependent enemy and live Continue.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Tempo := preload("res://game/pc_tempo.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if FileAccess.file_exists(Save.SLOT):
		push_error("Run this save/continue test with an isolated user data directory.")
		quit(1)
		return
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m13")
	assert(game.sim.stored_crystal_goal and game.sim.workers.size() == 5)
	assert(game.sim.work_tempo == Tempo.AUTHORED_DRILLING_ONLY)
	assert(game.sim.reinforcements_enabled and game.sim.population_slug.den == Vector2i(7,8))
	# Fix only the regression run's roll, then verify it survives real Continue.
	game.sim.population_slug.rng = 12
	_order(game,"power_station",Vector2i(2,8))
	_order(game,"support_station",Vector2i(2,7))
	_order(game,"energy_fence",Vector2i(2,9))
	var destinations := [Vector2i(5,6),Vector2i(5,9),Vector2i(4,6)]
	for i in 3:
		_request_from_store(game)
		if i == 0:
			_ticks(game,8)
			_resume(game)
			assert(game.sim.workers.size() == 5 and not game.sim.pending_reinforcement.is_empty())
		_ticks(game,32)
		assert(game.sim.workers.size() == 6+i and game.sim.pending_reinforcement.is_empty())
		game.world.miner_pressed.emit(5+i)
		game.world.ground_command.emit(destinations[i])
		_ticks(game,50)
		assert(game.sim.workers[5+i].cell == destinations[i])
	var before: Dictionary = game.sim.population_slug.duplicate(true)
	_ticks(game,500)
	assert(game.sim.workers.size() == 8 and _active_slugs(game) == 0)
	assert(game.sim.population_slug == before, "eight workers do not enable rolls")
	_request_from_store(game)
	_ticks(game,30)
	assert(game.sim.workers.size() == 9 and _active_slugs(game) == 0)
	for i in 430:
		_ticks(game,1)
		if _active_slugs(game) > 0: break
	assert(_active_slugs(game) == 1, "ninth worker enables a live emergence")
	var rng: int = game.sim.population_slug.rng
	_resume(game)
	assert(game.sim.workers.size() == 9 and _active_slugs(game) == 1 and game.sim.population_slug.rng == rng)
	for i in 35:
		_ticks(game,1)
		assert(_active_slugs(game) <= 1)
	assert(game.sim.population_slug.rng == rng)
	_check_continued_drill(game, Save.VERSION, Tempo.AUTHORED_DRILLING_ONLY, Vector2i(10,7), 8.0)
	_check_continued_drill(game, Save.VERSION, Tempo.AUTHORED_DRILLING_ONLY, Vector2i(5,7), 4.0)
	for version in [27,28]:
		_check_continued_drill(game, version, Tempo.LEGACY, Vector2i(10,7), 1.5625)
	game.menu.mission_selected.emit("m12")
	_order(game,"dig",game.sim.base)
	assert(not game.hud._reinforcement_button.visible)
	Save.delete_slot()
	print("ROCK_HARD_FRONTEND_OK: 8/9 crew spawn, new wall/host timings, and v27/v28 legacy drill resumes")
	quit(0)

func _request_from_store(game) -> void:
	_order(game,"dig",game.sim.base)
	game._sync_reinforcement_inspection()
	assert(game.hud._reinforcement_button.visible and not game.hud._reinforcement_button.disabled)
	game.hud._reinforcement_button.pressed.emit()
	assert(not game.sim.pending_reinforcement.is_empty() and game.hud._reinforcement_button.disabled)

func _resume(game) -> void:
	game.hud.save_requested.emit()
	assert(Save.read_slot().mission_id == "m13")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m13" and game.world.visible)

func _active_slugs(game) -> int:
	return game.sim.monsters.filter(func(m): return m.kind == "slug" and m.state != "gone").size()

func _order(game, action: String, cell: Vector2i) -> void:
	game.hud.select_mode(action)
	game.world.tile_pressed.emit(cell)

func _ticks(game, count: int) -> void:
	for i in count:
		game.sim.advance(.05)
		if i % 8 == 0: game._update_fog()
	game._update_fog()

func _check_continued_drill(game, version: int, profile: int, tile: Vector2i, seconds: float) -> void:
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m13")
	assert(game.sim.work_tempo == Tempo.AUTHORED_DRILLING_ONLY)
	# Recreate a live old expedition's profile without bypassing the actual dig.
	game.sim.work_tempo = profile
	_order(game,"power_station",Vector2i(2,8))
	_order(game,"support_station",Vector2i(2,7))
	_order(game,"energy_fence",Vector2i(2,9))
	assert(game.sim.revealed.has(tile) and game.sim.cells[tile] in ["wall","crystal"])
	_order(game,"dig",tile)
	var index := -1
	for i in 600:
		_ticks(game,1)
		index = game.sim.workers.find_custom(func(w): return w.state == "digging" and w.target == tile and w.progress > .20 and w.progress < .7)
		if index >= 0:
			break
	assert(index >= 0)
	var worker: Dictionary = game.sim.workers[index]
	var progress: float = worker.progress
	var air: float = game.sim.oxygen_remaining
	if version == Save.VERSION:
		game.hud.save_requested.emit()
	else:
		var slot := Save.capture("m13",game.sim)
		slot.version = version
		var payload := var_to_bytes(slot)
		var file := FileAccess.open(Save.SLOT,FileAccess.WRITE)
		assert(file != null)
		file.store_buffer(Save.MAGIC.to_ascii_buffer())
		file.store_buffer(Save._digest(payload))
		file.store_buffer(payload)
		file.close()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m13" and game.sim.work_tempo == profile and game.sim.oxygen_remaining == air)
	var continued: Dictionary = game.sim.workers[index]
	assert(continued.target == tile and continued.progress == progress)
	assert(game._miner_task_hint(continued).contains("%") == (profile == Tempo.AUTHORED_DRILLING_ONLY))
	assert(not game.sim.can_assign_drill_helper(tile))
	var duration: float = game.sim._dig_duration(continued)
	assert(is_equal_approx(duration/Tempo.CLOCK_RATE,seconds))
	game.sim.advance(duration*(1.0-progress)+.1)
	assert(game.sim.cells[tile] == "floor")
	game.hud.menu_requested.emit()
