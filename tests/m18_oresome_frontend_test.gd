extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Tempo := preload("res://game/pc_tempo.gd")
const SEAM := Vector2i(1,3)
const AIR := Vector2i(1,6)
const GAP := Vector2i(2,8)
const RUBBLE := Vector2i(9,7)
var game
var legacy := false
var expected_tempo := Tempo.SEAMS_AND_LOOSE_ROCK
var yields := []
var depot_returns := []
var drills := {}
var stock_last := -1
var cargo_trace := []
var initial_erosion := -1.0
var min_air := 999.0
var hazard := false
func _initialize() -> void:
	call_deferred("_probe")
func _probe() -> void:
	var args := OS.get_cmdline_user_args()
	var route := args[0] if not args.is_empty() else "normal"
	legacy = args.has("v28")
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m18")
	assert(game.current_id == "m18" and game.sim.work_tempo == Tempo.SEAMS_AND_LOOSE_ROCK and game.speed == 1.0)
	assert(game.sim.stored_crystal_goal and game.sim.goal == 35 and game.sim.oxygen_remaining == 125.0
		and not game.sim.structures[AIR].powered and game.sim.staged_seam_remaining(SEAM) == 4)
	game.sim.staged_seam_yielded.connect(_yielded)
	if legacy:
		# Emulate an older session's active drill; write its real v28 envelope
		# and reopen through Continue, not a direct set after loading.
		expected_tempo = Tempo.SEAMS_ONLY
		game.sim.work_tempo = expected_tempo
	else:
		var data := Save.capture("m18",game.sim)
		data.mission_id = "m17"
		assert(Save._prepare(data).is_empty())
		data.mission_id = "m18"
		data.version = 28
		assert(Save._prepare(data).is_empty())
		data.state.work_tempo = Tempo.SEAMS_ONLY
		assert(not Save._prepare(data).is_empty())
		data.state.erase("docks_footprint_enabled")
		assert(Save._prepare(data).is_empty())
	var types := {}
	for kind in game.sim.cells.values(): types[kind] = int(types.get(kind,0))+1
	assert(not types.has("dirt"))
	act("dig",GAP)
	for i in 230: tick()
	assert(watch(func(): return game.sim.cells[GAP] == "floor"))
	act("road",GAP)
	mark("Road ordered")
	assert(watch(func(): return game.sim.roads.get(GAP,false) and game.sim.structures[AIR].powered),game.sim.message)
	mark("Old unpowered HQ relit")
	act("energy_fence",Vector2i(2,9))
	act("dig",Vector2i(5,8))
	assert(watch(func(): return game.sim.cells.get(Vector2i(5,10)) == "lava" and game.sim.cells[RUBBLE] == "rubble"))
	mark("Live lava erosion + rockfall")
	if route == "seam":
		_seam_route()
		_open(Vector2i(10,15))
		_open(Vector2i(21,16))
		assert(game.sim.cells[Vector2i(10,7)] == "wall")
	else:
		act("dig",RUBBLE)
		assert(watch(func(): return game.sim.cells[RUBBLE] == "floor"))
		_open(Vector2i(10,7))
		_open(Vector2i(21,12))
		assert(game.sim.staged_seam_remaining(SEAM) == 4)
	var saved := false
	game.hud.priority_requested.emit("prioritize_haul")
	for wave in 45:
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
			if not saved and game.sim.crystals >= 22 and game.sim.crystals < 35:
				var snapshot := [game.sim.crystals,game.sim.oxygen_remaining,game.sim.monsters.duplicate(true),game.sim.staged_seam_remaining(SEAM)]
				resume()
				assert(snapshot == [game.sim.crystals,game.sim.oxygen_remaining,game.sim.monsters,game.sim.staged_seam_remaining(SEAM)])
				saved = true
				mark("Stock, air, enemies, ore seam retained on Continue")
		if game.sim.finished or game.sim.failed: break
	mark("RESULT "+route+" won="+str(game.sim.finished)+" lost="+str(game.sim.failed))
	print("DRILLS ",drills," STOCK ",cargo_trace," EROSION_AT ",initial_erosion," MIN_AIR ",min_air, " STAGED_YIELDS ",yields," STAGED_DEPOT ",depot_returns)
	assert(drills.values().any(func(d): return d[0] == "crystal" and absf(d[1] - 1.5625) < .0001))
	assert(saved and game.sim.finished and not game.sim.failed and game.sim.crystals == 35 and hazard)
	assert(game.sim.active_worker_count() == 8)
	print("M18_ORESOME_FRONTEND_OK ", route, " legacy=", legacy)
	quit(0)
func _seam_route() -> void:
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(not game.sim.auto_collect)
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(0)
	game.world.ground_command.emit(Vector2i(1,4))
	assert(watch(func(): return game.sim.workers[0].cell == Vector2i(1,4)))
	var baseline: int = game.sim.ore
	assert(not game.sim.piles.has(Vector2i(1,4)))
	act("dig",SEAM)
	for i in 4:
		if legacy and i == 0:
			_resume_active(SEAM)
		assert(watch(func(): return yields.size() == i+1))
		assert(game.sim.staged_seam_remaining(SEAM) == 3-i)
		assert(game.sim.cells[SEAM] == ("ore" if i < 3 else "rubble"))
		assert(game.sim.ore == baseline+i and game.sim.piles[yields[i][1]].ore == 1)
		if i == 1:
			var keep := [game.sim.staged_seam_remaining(SEAM),game.sim.piles.duplicate(true),game.sim.ore]
			resume()
			assert(keep == [game.sim.staged_seam_remaining(SEAM),game.sim.piles,game.sim.ore])
		act("collect",yields[i][1])
		assert(watch(func(): return game.sim.ore == baseline+i+1))
		depot_returns.append(t())
		if i>0: assert(absf(yields[i][0]-yields[i-1][0]-10.0) < .13)
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(game.sim.auto_collect and game.sim.ore == baseline+4)
	mark("Four separately yielded and physically delivered units")
func _yielded(cell: Vector2i, pile: Vector2i, left: int) -> void:
	if cell == SEAM: yields.append([t(),pile,left])
func _open(c: Vector2i) -> void:
	if not game.sim.revealed.has(c):
		mark("Hidden gate attempted")
	assert(game.sim.revealed.has(c) and game.sim.cells[c] == "wall")
	act("dig",c)
	if legacy and c in [Vector2i(10,7),Vector2i(10,15)]:
		_resume_active(c)
	assert(watch(func(): return game.sim.cells[c] in ["rubble","floor"]))
	assert(drills[str(c)][1] == (1.5625 if legacy else 8.0))
	mark("Ordinary gate "+str(c))
func act(mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func resume() -> void:
	game.hud.save_requested.emit()
	assert(Save.read_slot().mission_id == "m18")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m18" and game.sim.work_tempo == expected_tempo)
func _resume_active(c: Vector2i) -> void:
	assert(watch(func(): return game.sim.workers.any(func(w):
		return w.target == c and w.state == "digging" and w.progress > 0.1)))
	var i: int = game.sim.workers.find_custom(func(w): return w.target == c and w.state == "digging")
	var progress: float = game.sim.workers[i].progress
	var duration: float = game.sim._dig_duration(game.sim.workers[i])
	var remaining: int = game.sim.staged_seam_remaining(c)
	var data := Save.capture("m18",game.sim)
	data.version = 28
	var payload := var_to_bytes(data)
	var file := FileAccess.open(Save.SLOT, FileAccess.WRITE)
	file.store_buffer(Save.MAGIC.to_ascii_buffer())
	file.store_buffer(Save._digest(payload))
	file.store_buffer(payload)
	file.close()
	assert(Save.read_slot().state.work_tempo == expected_tempo)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.work_tempo == expected_tempo and game.sim.workers[i].progress == progress
		and game.sim._dig_duration(game.sim.workers[i]) == duration
		and game.sim.staged_seam_remaining(c) == remaining)

func tick() -> void:
	game.sim.advance(.05)
	game._update_fog()
	min_air = minf(min_air,game.sim.oxygen_remaining)
	if initial_erosion < 0.0 and game.sim.cells.get(Vector2i(5,10)) == "lava": initial_erosion = t()
	if game.sim.crystals != stock_last:
		stock_last = game.sim.crystals
		cargo_trace.append([t(),stock_last])
	hazard = hazard or game.sim.monsters.any(func(m): return m.kind == "lava" and m.state in ["roaming","retreating"] and m.cell != m.den)
	for w in game.sim.workers:
		if w.state == "digging" and game.sim.cells.has(w.target):
			drills[str(w.target)]=[game.sim.cells[w.target],snappedf(game.sim._dig_duration(w)/Tempo.CLOCK_RATE,.0001),game.sim.staged_seam_remaining(w.target)]
func watch(p: Callable) -> bool:
	for i in 8500:
		if p.call() or game.sim.failed:
			game._update_fog()
			return p.call()
		tick()
	return false
func t() -> float:
	return snappedf(game.sim.elapsed_ticks/30.0/Tempo.CLOCK_RATE,.01)
func mark(label: String) -> void:
	print(label," t1x=",t()," O2=",snappedf(game.sim.oxygen_remaining,.01)," stock=",game.sim.crystals," ore=",game.sim.ore," delivered=",game.sim.delivered_crystals," message=",game.sim.message)
