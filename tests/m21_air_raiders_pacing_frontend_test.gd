extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Tempo := preload("res://game/pc_tempo.gd")
const GAP := Vector2i(2,8)
const SUPPORT := Vector2i(1,8)
const LAVA := Vector2i(6,11)
const PAD := Vector2i(1,9)
var game
var old_version := 0
var expected_tempo := Tempo.LOOSE_WALL_ONLY
var min_air := 999.0
var lava_at := -1.0
var ice_at := -1.0
var rates := []
var drill := {}
var stock := []
func _initialize() -> void:
	call_deferred("_probe")
func _probe() -> void:
	var args := OS.get_cmdline_user_args()
	var south := args.has("south")
	for v in args:
		if v in ["27","28","29","30"]: old_version = int(v)
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m21")
	assert(game.current_id == "m21" and game.sim.work_tempo == expected_tempo and game.speed == 1.0)
	assert(game.sim.oxygen_economy and game.sim.oxygen_remaining == 80.0 and game.sim.oxygen_capacity == 80.0
		and game.sim.active_worker_count() == 7 and game.sim.rubble_depth.get(GAP) == 2
		and game.sim.goal == 40 and game.sim.stored_crystal_goal and game.sim.oxygen_rate() < 0)
	if old_version > 0:
		expected_tempo = Tempo.LEGACY
		game.sim.work_tempo = expected_tempo
	else:
		var data := Save.capture("m21",game.sim)
		data.mission_id = "m19"
		assert(Save._prepare(data).is_empty())
		data.mission_id = "m21"
		data.version = 30
		assert(Save._prepare(data).is_empty())
		assert(Tempo.hand_drill_real_seconds(expected_tempo,"dirt",false) < 0.0)
		assert(Tempo.hand_drill_real_seconds(expected_tempo,"ore",false) < 0.0)
		assert(Tempo.hand_drill_real_seconds(expected_tempo,"crystal",false) < 0.0)
		assert(Tempo.vehicle_sim_tiles_per_second(expected_tempo,"small_digger") < 0.0)
	game._process(0.0)
	assert(game.hud._oxygen.text.contains("↓"))
	var ore_at_start: int = game.sim.ore
	act("road",GAP)
	assert(not game.sim.roads.has(GAP) and game.sim.ore == ore_at_start)
	if args.has("delayed"):
		for i in 409: tick()
	act("dig",GAP)
	for i in 230: tick()
	assert(game.sim.cells[GAP] == "floor" and not game.sim.structures[SUPPORT].powered)
	var pre_reconnect: float = game.sim.oxygen_remaining
	assert(absf(pre_reconnect - (48.0666666667 if args.has("delayed") else 68.5)) < .001)
	act("road",GAP)
	assert(game.sim.roads[GAP] and game.sim.structures[SUPPORT].powered and game.sim.structures[PAD].powered
		and game.sim.oxygen_rate() > 0.0 and not game.sim.finished)
	game._process(0.0)
	assert(game.hud._oxygen.text.contains("↑"))
	mark("Existing HQ reconnected")
	act("energy_fence",Vector2i(2,7))
	act("dig",Vector2i(5,8))
	for i in 70: tick()
	assert(game.sim.oxygen_remaining > pre_reconnect)
	act("dig",SUPPORT)
	game.hud.structure_power_requested.emit()
	assert(not game.sim.structures[SUPPORT].powered and game.sim.oxygen_rate() < 0)
	resume()
	assert(not game.sim.structures[SUPPORT].powered and game.sim.oxygen_rate() < 0)
	act("dig",SUPPORT)
	game.hud.structure_power_requested.emit()
	assert(game.sim.structures[SUPPORT].powered and game.sim.oxygen_rate() > 0)
	var path := [Vector2i(10,15),Vector2i(21,16)] if south else [Vector2i(10,6),Vector2i(21,3)]
	for p in path:
		mark("Before gate "+str(p)+" revealed="+str(game.sim.revealed.has(p)))
		assert(game.sim.revealed.has(p) and game.sim.cells[p] == "wall",str(p))
		act("dig",p)
		if old_version > 0 and p == path[0]:
			retain_old_active(p)
		assert(watch(func(): return game.sim.cells[p] in ["floor","rubble"]),game.sim.message)
		assert(drill[p][1] == (1.5625 if old_version > 0 else 8.0))
		mark("Opened "+str(p))
	var opposite := Vector2i(10,6) if south else Vector2i(10,15)
	assert(game.sim.cells[opposite] == "wall")
	var saved := false
	game.hud.priority_requested.emit("prioritize_haul")
	for wave in 70:
		var choices := []
		var lengths := {}
		for p in game.sim.cells:
			if game.sim.cells[p] != "crystal" or not game.sim.revealed.has(p) or game.sim.queued.has(p): continue
			var ground = game.sim._route(game.sim.base,p,true)
			if ground != null:
				choices.append(p)
				lengths[p] = ground.size()
		choices.sort_custom(func(a,b): return lengths[a] < lengths[b])
		for p in choices.slice(0,maxi(0,11-game.sim.queued.size())): act("dig",p)
		for n in 110:
			if game.sim.finished or game.sim.failed: break
			tick()
			if not saved and game.sim.crystals >= 24 and game.sim.crystals < 40:
				resume()
				saved = true
		if game.sim.finished or game.sim.failed: break
	mark("Outcome")
	print("M21_METRICS ",args," min_air=",min_air," lava_at=",lava_at," ice_at=",ice_at," rates=",rates," drills=",drill," stock=",stock)
	assert(game.sim.finished and not game.sim.failed and saved and game.sim.crystals == 40)
	assert(game.sim.oxygen_remaining == 80.0 and game.sim.oxygen_capacity == 80.0
		and game.sim.active_worker_count() == 7 and is_equal_approx(ice_at,21.25) and is_equal_approx(lava_at,6.25))
	assert(game.sim.delivered_crystals == 34)
	assert(drill.values().any(func(d): return d == ["crystal",1.5625]))
	print("M21_PROBE_OK ",args)
	quit(0)
func resume() -> void:
	var snapshot := [game.sim.oxygen_remaining,game.sim.oxygen_capacity,game.sim.crystals,game.sim.monsters.duplicate(true),game.sim.cells.duplicate(true),game.sim.elapsed_ticks]
	game.hud.save_requested.emit()
	assert(Save.read_slot().get("mission_id") == "m21")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m21" and game.sim.work_tempo == expected_tempo)
	assert(snapshot == [game.sim.oxygen_remaining,game.sim.oxygen_capacity,game.sim.crystals,game.sim.monsters,game.sim.cells,game.sim.elapsed_ticks])
func retain_old_active(p: Vector2i) -> void:
	assert(watch(func(): return game.sim.workers.any(func(w): return w.target == p and w.state == "digging" and w.progress > .1)))
	var i: int = game.sim.workers.find_custom(func(w): return w.target == p and w.state == "digging")
	var state := [game.sim.elapsed_ticks,game.sim.oxygen_remaining,game.sim.oxygen_capacity,game.sim.workers[i].progress,game.sim._dig_duration(game.sim.workers[i])]
	var data := Save.capture("m21",game.sim)
	data.version = old_version
	var payload := var_to_bytes(data)
	var file := FileAccess.open(Save.SLOT,FileAccess.WRITE)
	file.store_buffer(Save.MAGIC.to_ascii_buffer())
	file.store_buffer(Save._digest(payload))
	file.store_buffer(payload)
	file.close()
	assert(Save.read_slot().state.work_tempo == expected_tempo)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m21" and game.sim.work_tempo == expected_tempo)
	assert(state == [game.sim.elapsed_ticks,game.sim.oxygen_remaining,game.sim.oxygen_capacity,game.sim.workers[i].progress,game.sim._dig_duration(game.sim.workers[i])])

func act(mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func tick() -> void:
	game.sim.advance(.05)
	game._update_fog()
	min_air = minf(min_air,game.sim.oxygen_remaining)
	if lava_at < 0.0 and game.sim.cells.get(LAVA) == "lava": lava_at = t()
	if ice_at < 0.0 and game.sim.monsters.any(func(m): return m.kind == "ice" and m.state == "roaming"): ice_at = t()
	if stock.is_empty() or stock.back()[1] != game.sim.crystals: stock.append([t(),game.sim.crystals])
	var rate: float = game.sim.oxygen_rate()
	if rates.is_empty() or rates.back()[1] != rate: rates.append([t(),rate,game.sim.oxygen_remaining])
	for w in game.sim.workers:
		if w.state == "digging": drill[w.target] = [game.sim.cells[w.target],snappedf(game.sim._dig_duration(w)/Tempo.CLOCK_RATE,.0001)]
func watch(f: Callable) -> bool:
	for i in 7000:
		if f.call() or game.sim.failed: return f.call()
		tick()
	return f.call()
func t() -> float:
	return snappedf(game.sim.elapsed_ticks/30.0/Tempo.CLOCK_RATE,.01)
func mark(message: String) -> void:
	print(message," t1x=",t()," air=",game.sim.oxygen_remaining," rate=",game.sim.oxygen_rate()," stock=",game.sim.crystals," deliveries=",game.sim.delivered_crystals," ",game.sim.message)
