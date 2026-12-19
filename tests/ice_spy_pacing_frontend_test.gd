extends SceneTree
## Real no-Support route, plus a pre-change mid-drill game on the same layout.
const Game = preload("res://game/main.tscn")
const Campaign = preload("res://missions/campaign.gd")
const Save = preload("res://game/mission_save.gd")
const Tempo = preload("res://game/pc_tempo.gd")
const SOURCE := Vector2i(9,6)
const FALL := Vector2i(9,7)
const GATE := Vector2i(17,4)
var game
var saw_ice_move := false

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	assert(not FileAccess.file_exists(Save.SLOT))
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	for version in [27,28]:
		_game()
		_check_prior_drill(version)
		game.hud.menu_requested.emit()
	_game()
	assert(game.sim.stored_crystal_goal and game.sim.goal == 25 and game.sim.oxygen_remaining == 140.0)
	_order("power_station",Vector2i(2,7))
	game.hud.priority_requested.emit("prioritize_haul")
	_order("road",Vector2i(4,7))
	_order("road",Vector2i(5,7))
	_order("energy_fence",Vector2i(6,7))
	_order("dig",Vector2i(4,6))
	_order("reinforce",SOURCE)
	assert(_until(func(): return game.sim.reinforced_walls.has(SOURCE)))
	_order("dig",GATE)
	assert(_until(func(): return game.sim.cells[GATE] in ["floor","rubble"]))
	var saved := false
	for wave in 35:
		var nearby := []
		var distances := {}
		for cell in game.sim.cells:
			if game.sim.cells[cell] != "crystal" or not game.sim.revealed.has(cell) or game.sim.queued.has(cell):
				continue
			var approach = game.sim._route(game.sim.base,cell,true)
			if approach != null:
				nearby.append(cell)
				distances[cell] = approach.size()
		nearby.sort_custom(func(a,b): return distances[a] < distances[b])
		for cell in nearby.slice(0,maxi(0,4-game.sim.queued.size())):
			_order("dig",cell)
		for i in 75:
			if game.sim.finished or game.sim.failed: break
			_tick()
			if not saved and game.sim.crystals >= 17 and game.sim.crystals < 25:
				var live := [game.sim.crystals,game.sim.oxygen_remaining,game.sim.monsters.duplicate(true),
					game.sim.reinforced_walls.duplicate(true),game.sim.collapse_sources.duplicate(true),game.sim.cells[FALL]]
				game.hud.save_requested.emit()
				assert(Save.read_slot().mission_id == "m15")
				_continue()
				assert(game.sim.work_tempo == Tempo.AUTHORED_DRILLING_ONLY and not game.sim.finished)
				assert(live == [game.sim.crystals,game.sim.oxygen_remaining,game.sim.monsters,
					game.sim.reinforced_walls,game.sim.collapse_sources,game.sim.cells[FALL]])
				saved = true
		if game.sim.finished or game.sim.failed: break
	assert(saved and saw_ice_move and game.sim.active_worker_count() == 3)
	assert(game.sim.finished and not game.sim.failed and game.sim.crystals == 25 and game.sim.delivered_crystals == 22)
	assert(game.sim.reinforced_walls.has(SOURCE) and game.sim.rubble_depth.get(FALL,0) == 0)
	assert(not game.sim.structures.values().any(func(b): return b.kind == "support_station") and game.sim.oxygen_remaining >= 40.0)
	print("ICE_SPY_PACING_OK: own 25 crystals, v27/v28 legacy mid-drill, no Support, reinforced collapse and live ice preserved; 1x=",game.sim.elapsed_active_seconds()/Tempo.CLOCK_RATE," air=",game.sim.oxygen_remaining)
	quit(0)

func _game() -> void:
	game.menu.mission_selected.emit("m15")
	assert(game.current_id == "m15" and game.sim.work_tempo == Tempo.AUTHORED_DRILLING_ONLY)

func _check_prior_drill(version: int) -> void:
	var host := Vector2i(4,6)
	game.sim.work_tempo = Tempo.LEGACY
	_order("dig",host)
	assert(_until(func(): return game.sim.workers.any(func(w): return w.state == "digging" and w.target == host and w.progress > .20 and w.progress < .7)))
	var index: int = game.sim.workers.find_custom(func(w): return w.target == host)
	assert(index >= 0)
	var progress: float = game.sim.workers[index].progress
	var slot := Save.capture("m15",game.sim)
	slot.version = version
	var bytes := var_to_bytes(slot)
	var file := FileAccess.open(Save.SLOT,FileAccess.WRITE)
	assert(file != null)
	file.store_buffer(Save.MAGIC.to_ascii_buffer())
	file.store_buffer(Save._digest(bytes))
	file.store_buffer(bytes)
	file.close()
	_continue()
	assert(game.sim.work_tempo == Tempo.LEGACY and game.sim.workers[index].progress == progress)
	assert(game.sim.workers[index].target == host and is_equal_approx(game.sim._dig_duration(game.sim.workers[index])/Tempo.CLOCK_RATE,1.5625))

func _continue() -> void:
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m15" and game.world.visible)

func _order(mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _tick() -> void:
	game.sim.advance(.05)
	game._update_fog()
	saw_ice_move = saw_ice_move or game.sim.monsters.any(func(m): return m.kind == "ice" and m.state == "roaming" and m.cell != m.den)

func _until(predicate: Callable) -> bool:
	for i in 1600:
		if predicate.call() or game.sim.failed: return predicate.call()
		_tick()
	return false
