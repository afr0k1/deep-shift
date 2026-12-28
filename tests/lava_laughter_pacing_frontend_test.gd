extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Tempo := preload("res://game/pc_tempo.gd")
const Save := preload("res://game/mission_save.gd")
const FIRST := Vector2i(6,8)
const SECOND := Vector2i(17,8)
var game
var transition := {}
var drilled := {}
var first_monsters := {}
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
		_open_mission()
		_check_legacy_gate(version)
		game.hud.menu_requested.emit()
	for route in ["campaign", "south", "unfenced"]:
		_check_route(route)
		game.hud.menu_requested.emit()
	print("LAVA_LAUGHTER_PACING_OK: both native crossings, optional defense, physical 10/20 waves, current/legacy Continue")
	quit(0)

func _open_mission() -> void:
	game.menu.mission_selected.emit("m17")
	assert(game.current_id == "m17" and game.sim.work_tempo == Tempo.AUTHORED_DRILLING_ONLY and game.speed == 1.0)

func _check_route(route: String) -> void:
	_open_mission()
	transition.clear()
	first_monsters.clear()
	drilled.clear()
	assert(game.sim.workers.size() == 7 and game.sim.stored_crystal_goal and game.sim.oxygen_remaining == 200.0 and game.sim.monsters.is_empty() and game.sim.population_slug.is_empty())
	var defended := route != "unfenced"
	if defended:
		act("power_station",Vector2i(3,7))
		act("energy_fence",Vector2i(4,8))
		assert(not game.sim.structures.has(Vector2i(4,8)) and game.sim.construction_sites[Vector2i(4,8)].portable_fence)
		assert(check(func():return game.sim.structures.get(Vector2i(4,8),{}).get("powered",false)))
		assert(game.sim.structures[Vector2i(4,8)].kind == "energy_fence" and game.sim.structures[Vector2i(4,8)].powered)
	var far := Vector2i(13,10) if route == "campaign" else Vector2i(13,14)
	var untouched := Vector2i(13,14) if route == "campaign" else Vector2i(13,10)
	var west := [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2)]
	if not defended: west.pop_back()
	for p in west: act("dig",p)
	assert(check(func(): return game.sim.crystals == 9),game.sim.message)
	assert(game.sim.monsters.is_empty() and not game.sim.stock_lava_ambushes[0].triggered)
	mark("9 no ambush")
	act("dig",Vector2i(10,2))
	assert(check(func(): return game.sim.stock_lava_ambushes[0].triggered))
	assert(game.sim.crystals == 10 and game.sim.monsters.size() == 1 and game.sim.monsters[0].state == "warning"
		and not game.sim.stock_lava_ambushes[1].triggered and not game.sim.revealed.has(SECOND))
	mark("10 real warning before east")
	resume()
	assert(game.sim.crystals == 10 and game.sim.monsters.size() == 1 and game.sim.monsters[0].state == "warning"
		and not game.sim.stock_lava_ambushes[1].triggered)
	if route != "campaign":
		var approach := Vector2i(12,14)
		assert(game.sim.cells[approach] == "crystal" and game.sim.revealed.has(approach))
		act("dig",approach)
		assert(check(func(): return game.sim.cells[approach] in ["floor","rubble"]))
	assert(game.sim.revealed.has(far) and game.sim.cells[far] == "wall")
	act("dig",far)
	assert(check(func(): return game.sim.cells[far] in ["floor","rubble"]),game.sim.message)
	assert(game.sim.revealed.has(SECOND) and game.sim.cells[untouched] == "wall")
	mark("Selected eastward loose gate opened")
	game.hud.priority_requested.emit("prioritize_haul")
	var preserved_second := false
	for wave in 50:
		var eligible := []
		var distance := {}
		for cell in game.sim.cells:
			if game.sim.cells[cell] != "crystal" or not game.sim.revealed.has(cell) or game.sim.queued.has(cell):
				continue
			var path = game.sim._route(game.sim.base,cell,true)
			if path != null:
				eligible.append(cell)
				distance[cell] = path.size()
		eligible.sort_custom(func(a,b): return distance[a] < distance[b])
		for p in eligible.slice(0,maxi(0,9-game.sim.queued.size())): act("dig",p)
		for i in 100:
			if game.sim.finished or game.sim.failed: break
			tick()
			if not preserved_second and game.sim.stock_lava_ambushes[1].triggered:
				assert(game.sim.monsters.filter(func(m):return m.den==SECOND and m.state=="warning").size()==1)
				var snapshot := [game.sim.oxygen_remaining, game.sim.crystals, game.sim.monsters.duplicate(true), game.sim.stock_lava_ambushes.duplicate(true)]
				mark("Live second warning just before Save")
				resume()
				assert(snapshot == [game.sim.oxygen_remaining,game.sim.crystals,game.sim.monsters,game.sim.stock_lava_ambushes])
				preserved_second = true
		if game.sim.finished or game.sim.failed: break
	mark("RESULT "+route+" won="+str(game.sim.finished)+" lost="+str(game.sim.failed))
	assert(preserved_second and game.sim.monsters.filter(func(m):return m.den in [FIRST,SECOND]).size() == 2 and game.sim.monsters.all(func(m): return m.kind == "lava") and game.sim.population_slug.is_empty())
	assert(game.sim.active_worker_count() == 7 and game.sim.cells[untouched] == "wall")
	assert(game.sim.finished and game.sim.crystals == 30 and not game.sim.failed and game.sim.rescued == 0 and game.sim.oxygen_remaining >= (85.0 if defended else 65.0))
	if not defended:
		# Extra real deliveries compensate for losses to monsters: 30 historical
		# deliveries is not a victory, and no fence or Support was required.
		assert(game.sim.delivered_crystals > 30 and game.sim.monsters_repelled == 0)
		assert(not game.sim.structures.values().any(func(b): return b.kind in ["energy_fence", "support_station"]))
	assert(transition[FIRST][1] == 10 and transition[SECOND][1] == 20)
	assert(drilled[str(far)] == ["wall",8.0,0] and drilled[str(Vector2i(10,2))] == ["crystal",4.0,0])
	assert(absf(first_monsters[FIRST]-transition[FIRST][0]-3.125) < .1)
	assert(absf(first_monsters[SECOND]-transition[SECOND][0]-3.125) < .1)

func _check_legacy_gate(version: int) -> void:
	var gate := Vector2i(13,10)
	# Migration-only test: start from an actual pre-meal format, not a
	# current layout with later vehicle/seam/chamber markers mislabeled v27.
	assert(Save.restore(game.sim,Save.read_slot("res://tests/fixtures/pre_lava_meal_m17_v31.rrs")))
	game.sim.work_tempo = Tempo.LEGACY
	game.sim.set_classic_lava_meal(false) # old slots retain the pre-meal schema
	act("dig",gate)
	assert(check(func(): return game.sim.workers.any(func(w): return w.state == "digging" and w.target == gate and w.progress > .2 and w.progress < .7)))
	var index: int = game.sim.workers.find_custom(func(w): return w.target == gate and w.state == "digging")
	assert(index >= 0)
	var progress: float = game.sim.workers[index].progress
	var original_creatures:Array=game.sim.monsters.duplicate(true)
	var slot := Save.capture("m17",game.sim)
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
	assert(worker.target == gate and worker.progress == progress and game.sim.monsters==original_creatures and not game.sim.resource_priority.has("eastern_lava_chamber"))
	var duration: float = game.sim._dig_duration(worker)
	assert(is_equal_approx(duration/Tempo.CLOCK_RATE,1.5625))
	game.sim.advance(duration * (1.0-progress) + .1)
	assert(game.sim.cells[gate] == "floor")

func act(mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func resume(profile: int = Tempo.AUTHORED_DRILLING_ONLY) -> void:
	if profile == Tempo.AUTHORED_DRILLING_ONLY:
		game.hud.save_requested.emit()
	assert(Save.read_slot().mission_id == "m17")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m17" and game.sim.work_tempo == profile)
func check(f: Callable) -> bool:
	for i in 6500:
		if f.call() or game.sim.failed:
			game._update_fog()
			return f.call()
		tick()
	return false
func tick() -> void:
	game.sim.advance(.05)
	game._update_fog()
	for m in game.sim.monsters:
		if m.state == "warning" and not transition.has(m.den): transition[m.den] = [t(),game.sim.crystals]
		if m.state == "roaming" and not first_monsters.has(m.den): first_monsters[m.den] = t()
	for w in game.sim.workers:
		if w.state == "digging" and game.sim.cells.has(w.target):
			drilled[str(w.target)] = [game.sim.cells[w.target],snappedf(game.sim._dig_duration(w)/Tempo.CLOCK_RATE,.0001),game.sim.staged_seam_remaining(w.target)]
func t() -> float:
	return snappedf(game.sim.elapsed_ticks/30.0/Tempo.CLOCK_RATE,.01)
func mark(label: String) -> void:
	print(label," t1x=",t()," stock=",game.sim.crystals," delivered=",game.sim.delivered_crystals," air=",snappedf(game.sim.oxygen_remaining,.01)," repelled=",game.sim.monsters_repelled," msg=",game.sim.message)
