extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Tempo := preload("res://game/pc_tempo.gd")
const Save := preload("res://game/mission_save.gd")
var game
var old_version := 0
var expected_tempo := Tempo.VEHICLES_AND_LOOSE_WALL
var air_min := 999.0
var durations := {}
var lava_time := -1.0
var stock := []
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var ferry := args.has("ferry")
	for arg in args:
		if arg in ["27","28","29"]: old_version = int(arg)
	var support := not args.has("no-support")
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m19")
	assert(game.current_id == "m19" and game.sim.work_tempo == expected_tempo and game.speed == 1.0)
	assert(game.sim.stored_crystal_goal and game.sim.goal == 35 and game.sim.stranded.size() == 1)
	mark("Mission entry")
	if old_version > 0:
		expected_tempo = Tempo.VEHICLES_ONLY
		game.sim.work_tempo = expected_tempo
	else:
		var impossible := Save.capture("m19",game.sim)
		impossible.mission_id = "m11"
		assert(Save._prepare(impossible).is_empty())
		impossible.mission_id = "m19"
		for version in [27,28,29]:
			impossible.version = version
			assert(Save._prepare(impossible).is_empty())
		assert(Tempo.hand_drill_real_seconds(expected_tempo,"dirt",false) < 0.0)
		assert(Tempo.hand_drill_real_seconds(expected_tempo,"ore",true) < 0.0)
		for vehicle in ["small_digger", "small_truck", "rapid_rider"]:
			assert(Tempo.vehicle_sim_tiles_per_second(expected_tempo,vehicle) == Tempo.vehicle_sim_tiles_per_second(Tempo.VEHICLES_ONLY,vehicle))
		assert(Tempo.small_digger_real_seconds(expected_tempo,"wall",false) == Tempo.small_digger_real_seconds(Tempo.VEHICLES_ONLY,"wall",false))
	if support: act("support_station", Vector2i(2,7))
	var dock := Vector2i(9,8)
	# Work resources on this side while setting up transport.
	for c in [Vector2i(7,6),Vector2i(5,5),Vector2i(4,4),Vector2i(7,10)]:
		if game.sim.revealed.has(c): act("dig", c)
	if ferry:
		act("docks",dock)
		assert(watch(func(): return game.sim.structures.has(dock) and game.sim.structures[dock].powered))
		mark("Native dock physically built")
		act("vehicle_rider",dock)
		assert(watch(func(): return game.sim.workers.any(func(w): return w.vehicle == "rapid_rider")))
		# The full dock introduced a real clear-deck launch wait. Measured
		# against both unchanged v206 and this animation-only candidate.
		assert(is_equal_approx(t(),20.42))
		mark("Rapid Rider in water")
		assert(watch(func(): return game.sim.water_rescued == 1))
		assert(not game.sim.finished and game.sim.stranded.is_empty() and is_equal_approx(t(),30.5))
		resume()
		assert(game.sim.water_rescued == 1)
		mark("Actual optional rescue, dock and sailor retained on Continue")
	for p in [Vector2i(10,5),Vector2i(20,5)]:
		assert(game.sim.revealed.has(p) and game.sim.cells.get(p) == "wall")
		act("dig",p)
		if old_version > 0 and p == Vector2i(10,5): restore_old_active(p)
		assert(watch(func(): return game.sim.cells[p] != "wall"))
		assert(durations[str(p)][1] == (1.5625 if old_version > 0 else 8.0))
		mark("Opened ordinary hand gate "+str(p))
	var saved := false
	game.hud.priority_requested.emit("prioritize_haul")
	for wave in 65:
		var choices := []
		var lengths := {}
		for p in game.sim.cells:
			if game.sim.cells[p] != "crystal" or not game.sim.revealed.has(p) or game.sim.queued.has(p): continue
			var path = game.sim._route(game.sim.base,p,true)
			if path != null:
				choices.append(p)
				lengths[p] = path.size()
		choices.sort_custom(func(a,b): return lengths[a] < lengths[b])
		for p in choices.slice(0,maxi(0,11-game.sim.queued.size())): act("dig",p)
		for n in 110:
			if game.sim.finished or game.sim.failed: break
			tick()
			if not saved and game.sim.crystals >= 23 and game.sim.crystals < 35:
				var before := [game.sim.crystals,game.sim.oxygen_remaining,game.sim.water_rescued,game.sim.active_worker_count()]
				resume()
				assert(before == [game.sim.crystals,game.sim.oxygen_remaining,game.sim.water_rescued,game.sim.active_worker_count()])
				saved = true
		if game.sim.finished or game.sim.failed: break
	mark("Outcome")
	print("MIN AIR ",air_min," LAVA AT ",lava_time," DRILLS ",durations," STOCK ",stock)
	assert(game.sim.finished and not game.sim.failed and game.sim.crystals == 35 and saved and lava_time >= 0.0)
	assert(game.sim.water_rescued == int(ferry) and game.sim.active_worker_count() == 6 + int(ferry))
	assert(durations.values().any(func(d): return d[0] == "crystal" and d[1] == 1.5625))
	assert(air_min > 60.0)
	print("M19_PROBE_OK")
	quit(0)
func act(mode: String, p: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(p)
func resume() -> void:
	game.hud.save_requested.emit()
	assert(Save.read_slot().get("mission_id") == "m19")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m19" and game.sim.work_tempo == expected_tempo)
func restore_old_active(p: Vector2i) -> void:
	assert(watch(func(): return game.sim.workers.any(func(w): return w.target == p and w.state == "digging" and w.progress > .1)))
	var id: int = game.sim.workers.find_custom(func(w): return w.target == p and w.state == "digging")
	var progress: float = game.sim.workers[id].progress
	var data := Save.capture("m19",game.sim)
	data.version = old_version
	var payload := var_to_bytes(data)
	var file := FileAccess.open(Save.SLOT, FileAccess.WRITE)
	file.store_buffer(Save.MAGIC.to_ascii_buffer())
	file.store_buffer(Save._digest(payload))
	file.store_buffer(payload)
	file.close()
	assert(Save.read_slot().state.work_tempo == expected_tempo)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m19" and game.sim.work_tempo == expected_tempo and game.sim.workers[id].progress == progress)

func watch(p: Callable, budget := 4200) -> bool:
	for i in budget:
		if p.call() or game.sim.failed: return p.call()
		tick()
	return p.call()
func tick() -> void:
	game.sim.advance(.05)
	game._update_fog()
	air_min = minf(air_min,game.sim.oxygen_remaining)
	if lava_time < 0.0 and game.sim.cells.get(Vector2i(20,11)) == "lava": lava_time = t()
	if stock.is_empty() or stock.back()[1] != game.sim.crystals: stock.append([t(),game.sim.crystals])
	for w in game.sim.workers:
		if w.state == "digging" and game.sim.cells.has(w.target):
			durations[str(w.target)] = [game.sim.cells[w.target], snappedf(game.sim._dig_duration(w) / Tempo.CLOCK_RATE,.0001)]
func t() -> float:
	return snappedf(game.sim.elapsed_ticks/30.0/Tempo.CLOCK_RATE,.01)
func mark(message: String) -> void:
	print(message," t=",t()," O2=",game.sim.oxygen_remaining," stock=",game.sim.crystals," delivered=",game.sim.delivered_crystals," crew=",game.sim.active_worker_count()," rescued=",game.sim.water_rescued," ",game.sim.message)
