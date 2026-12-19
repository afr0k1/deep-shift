extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Tempo := preload("res://game/pc_tempo.gd")
const Save := preload("res://game/mission_save.gd")
const NORTH := Vector2i(13,8)
const SOUTH := Vector2i(13,12)
const REMOTE := Vector2i(15,4)
const PLANT := Vector2i(2,8)
const RECHARGE := Vector2i(5,8)
var game
var cargo := 0.0
var last_stock := -1
var timeline := []
var drilled := {}
var lowest_food := 1.0
func _initialize() -> void:
	call_deferred("_probe")
func _probe() -> void:
	assert(not FileAccess.file_exists(Save.SLOT))
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	for version in [27,28]:
		_mission()
		_check_legacy_gate(version)
		game.hud.menu_requested.emit()
	for route in ["north", "south"]:
		_check_route(route)
		game.hud.menu_requested.emit()
	print("SPLIT_DOWN_THE_MIDDLE_PACING_OK: v27/v28 mid-wall saves, both stock routes, physical charge and Save/Continue")
	quit(0)

func _mission() -> void:
	game.menu.mission_selected.emit("m16")
	assert(game.current_id == "m16" and game.sim.work_tempo == Tempo.AUTHORED_DRILLING_ONLY and game.speed == 1.0)

func _check_route(route: String) -> void:
	_mission()
	cargo = 0.0
	last_stock = -1
	timeline.clear()
	drilled.clear()
	lowest_food = 1.0
	assert(game.sim.active_worker_count() == 6 and isolated() == 3 and game.sim.goal == 25 and game.sim.stored_crystal_goal and game.sim.oxygen_remaining < 0)
	assert(game.sim.battery_mode and game.sim.food_enabled and game.sim.recharge_cells.has(RECHARGE))
	act("dig",REMOTE)
	assert(watch(func(): return game.sim.piles.has(REMOTE)))
	assert(game.sim.delivered_crystals == 0 and isolated() == 3)
	mark("Disconnected miners really excavate, cannot deliver")
	if route == "north":
		act("power_station",PLANT)
		act("dig",PLANT)
		var stock: int = game.sim.crystals
		game.hud.energy_requested.emit()
		assert(game.sim.crystals == stock-1 and game.sim.delivered_crystals == 0)
		assert(watch(func(): return game.sim.structures[PLANT].powered))
		mark("Plant fueled")
		assert(watch(func(): return game.sim.discharged_crystals == 1))
		assert(game.sim.delivered_crystals == 0 and not game.sim.structures[PLANT].powered)
		mark("Spent battery returned")
		var renew: int = game.sim.crystals
		act("dig",RECHARGE)
		game.hud.energy_requested.emit()
		assert(watch(func(): return game.sim.workers.any(func(w): return w.state == "recharging")))
		resume()
		assert(game.sim.workers.any(func(w): return w.state == "recharging") and game.sim.discharged_crystals == 0)
		assert(watch(func(): return game.sim.crystals == renew+1) and game.sim.delivered_crystals == 0)
		mark("Renewed battery in stock (not delivered mining)")
	var gate := NORTH if route == "north" else SOUTH
	var other := SOUTH if route == "north" else NORTH
	assert(game.sim.cells[gate] == "wall" and game.sim.revealed.has(gate))
	act("dig",gate)
	assert(watch(func(): return game.sim.cells[gate] in ["floor","rubble"] and isolated() == 0))
	assert(game.sim.cells[other] == "wall")
	mark("One divider gate connects both crews")
	assert(watch(func(): return game.sim.delivered_crystals == 1))
	mark("Remote stock physically reaches the depot")
	game.hud.priority_requested.emit("prioritize_haul")
	var reachable := []
	var distances := {}
	for cell in game.sim.cells:
		if game.sim.cells[cell] == "crystal" and game.sim.revealed.has(cell):
			var approach = game.sim._route(game.sim.base,cell,true)
			if approach != null:
				reachable.append(cell)
				distances[cell]=approach.size()
	reachable.sort_custom(func(a,b): return distances[a] < distances[b])
	var count: int = 24-game.sim.crystals
	assert(count < reachable.size())
	for i in range(count):
		act("dig",reachable[i])
	assert(watch(func(): return game.sim.crystals == 24) and not game.sim.finished)
	var delivered: int = game.sim.delivered_crystals
	mark("24 stock before real Save/Continue")
	resume()
	assert(game.sim.crystals == 24 and game.sim.delivered_crystals == delivered and not game.sim.finished and isolated() == 0)
	assert(game.sim.oxygen_remaining < 0 and game.sim.cells[other] == "wall")
	act("dig",reachable[count])
	assert(watch(func(): return game.sim.finished) and game.sim.crystals == 25 and game.sim.delivered_crystals == delivered+1)
	assert(game.sim.active_worker_count() == 6 and game.sim.rescued == 0 and game.sim.oxygen_remaining < 0)
	assert(game.sim.monsters.is_empty() and game.sim.cells[other] == "wall")
	mark("RESULT WON "+route)
	assert(drilled[str(gate)][0] == "wall" and drilled[str(gate)][2] == 0)
	assert(drilled[str(REMOTE)][0] == "crystal" and drilled[str(REMOTE)][2] == 0)
	assert(drilled[str(gate)][1] >= 8.0 and drilled[str(gate)][1] < 8.4)
	assert(drilled[str(REMOTE)][1] >= 4.0 and drilled[str(REMOTE)][1] < 4.1)
	assert(lowest_food > .5)
	print("M16 carry worker-seconds @1x ",snappedf(cargo/Tempo.CLOCK_RATE,.01)," min nutrition ",lowest_food)

func _check_legacy_gate(version: int) -> void:
	game.sim.work_tempo = Tempo.LEGACY
	act("dig",NORTH)
	assert(watch(func(): return game.sim.workers.any(func(w): return w.state == "digging" and w.target == NORTH and w.progress > .2 and w.progress < .7)))
	var index: int = game.sim.workers.find_custom(func(w): return w.target == NORTH)
	assert(index >= 0)
	var progress: float = game.sim.workers[index].progress
	var slot := Save.capture("m16",game.sim)
	slot.version = version
	var bytes := var_to_bytes(slot)
	var file := FileAccess.open(Save.SLOT,FileAccess.WRITE)
	assert(file != null)
	file.store_buffer(Save.MAGIC.to_ascii_buffer())
	file.store_buffer(Save._digest(bytes))
	file.store_buffer(bytes)
	file.close()
	resume(Tempo.LEGACY)
	var worker: Dictionary = game.sim.workers[index]
	assert(worker.target == NORTH and worker.progress == progress and isolated() == 3)
	var duration: float = game.sim._dig_duration(worker)
	var nutrition_factor := .8 + .2 * float(worker.get("nutrition",1.0))
	assert(is_equal_approx(duration*nutrition_factor/Tempo.CLOCK_RATE,1.5625))
	game.sim.advance(duration*(1.0-progress)+.1)
	game._update_fog()
	assert(isolated() == 0 and game.sim.cells[SOUTH] == "wall")

func act(mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func resume(profile: int = Tempo.AUTHORED_DRILLING_ONLY) -> void:
	if profile == Tempo.AUTHORED_DRILLING_ONLY:
		game.hud.save_requested.emit()
	assert(Save.read_slot().mission_id == "m16")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m16" and game.sim.work_tempo == profile)
func isolated() -> int:
	return game.sim.workers.filter(func(w): return game.sim._route(w.cell,game.sim.base,false) == null).size()
func t() -> float:
	return snappedf(game.sim.elapsed_ticks/30.0/Tempo.CLOCK_RATE,.01)
func watch(p: Callable) -> bool:
	for i in 6000:
		if p.call() or game.sim.failed:
			game._update_fog()
			return p.call()
		var before: int = game.sim.elapsed_ticks
		game.sim.advance(.05)
		if i%6 == 0:game._update_fog()
		for w in game.sim.workers:
			lowest_food = minf(lowest_food,float(w.get("nutrition",1.0)))
			if w.state == "digging" and game.sim.cells.has(w.target):
				drilled[str(w.target)] = [game.sim.cells[w.target],snappedf(game.sim._dig_duration(w)/Tempo.CLOCK_RATE,.0001),game.sim.staged_seam_remaining(w.target)]
			if not w.cargo.is_empty() or not w.cargo_units.is_empty():
				cargo += (game.sim.elapsed_ticks-before)/30.0
		if last_stock != game.sim.crystals:
			last_stock = game.sim.crystals
			timeline.append([t(),last_stock])
	mark("TIMEOUT")
	return false
func mark(label: String) -> void:
	print(label," t1x=",t()," stock=",game.sim.crystals," delivered=",game.sim.delivered_crystals," O2=",game.sim.oxygen_remaining," separated=",isolated()," msg=",game.sim.message)
