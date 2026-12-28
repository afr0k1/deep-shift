extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Tempo := preload("res://game/pc_tempo.gd")
const PLANT := Vector2i(2,8)
const FENCE := Vector2i(2,9)
const DEN := Vector2i(2,3)
var game
var stock := []
var slugs := []
var drains := []
var rock_at := -1.0
var maximum_slugs := 0
var drill := {}
var previous_drained := false
var first_drain_ticks := -1
var first_refill_ticks := -1
var sector := []
var expected_tempo := Tempo.LOOSE_WALL_ONLY
var old_version := 0
func _initialize() -> void:
	call_deferred("_probe")
func _probe() -> void:
	var args := OS.get_cmdline_user_args()
	var powered := args.has("powered")
	var south := args.has("south")
	for v in args:
		if v in ["27","28","29","30","31"]: old_version = int(v)
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m23")
	assert(game.current_id == "m23" and game.sim.work_tempo == expected_tempo and game.speed == 1.0)
	if old_version>0:
		# Synthetic legacy-format test below; restore previous authored
		# scenario before constructing its simulated old-format save.
		var old:=Campaign.mission("m23")
		for flag in ["basics_rock_chamber","basics_crew_port","reinforcements_enabled","air_reference_crew","oxygen_economy","oxygen_seconds"]:old.erase(flag)
		old.rows[10]=old.rows[10].replace("#",".")
		game.sim.load_mission(old);game._update_fog()
	assert((game.sim.oxygen_remaining<0. if old_version>0 else game.sim.oxygen_remaining==100.) and game.sim.goal == 45 and game.sim.stored_crystal_goal
		and game.sim.monster_goal == 0 and game.sim.revealed.has(DEN) and not game.sim.revealed.has(Vector2i(11,9)))
	assert(game.sim.crystals == 3 and game.sim.stock_slug.cadence == 1.0)
	game.sim.stock_slug.rng = 17
	for v in args:
		if not powered and v.begins_with("seed="): game.sim.stock_slug.rng = int(v.substr(5))
	if old_version > 0:
		expected_tempo = Tempo.LEGACY
		game.sim.work_tempo = expected_tempo
	else:
		var data := Save.capture("m23",game.sim)
		data.mission_id = "m01"
		assert(Save._prepare(data).is_empty())
		data.mission_id = "m23"
		data.version = 30
		assert(Save._prepare(data).is_empty())
		for tile in ["dirt","ore","crystal","rubble","hard_rock"]:
			assert(Tempo.hand_drill_real_seconds(expected_tempo,tile,false) < 0.0)
		assert(Tempo.vehicle_sim_tiles_per_second(expected_tempo,"small_digger") < 0.0)
	if powered:
		act("power_station",PLANT)
		act("energy_fence",FENCE)
		if not old_version:
			act("support_station",Vector2i(1,8));act("dig",Vector2i(2,10))
		for i in 600: tick()
		var first_faces:=[Vector2i(4,4),Vector2i(6,4),Vector2i(8,4),Vector2i(4,2)]
		if not old_version:first_faces.append(Vector2i(8,2)) # actual price of the air station
		for p in first_faces:
			act("dig",p)
			for i in 240: tick()
		assert(game.sim.crystals == 10 and game.sim.delivered_crystals == (8 if old_version else 9) and game.sim.stock_slug.rng == 17
			and game.sim.stock_slug.remaining == 1.0 and not game.sim.finished
			and game.sim.monsters.any(func(m): return m.kind == "rock" and m.repelled)
			and not game.sim.monsters.any(func(m): return m.kind == "slug"))
		mark("Waited at physical stock 10 without slug or RNG advance")
		resume()
		act("dig",Vector2i(6,2))
		assert(watch(func(): return game.sim.slug_drains.has(PLANT)))
		assert(game.sim.crystals == 11 and game.sim.delivered_crystals == (9 if old_version else 10)
			and game.sim.monsters.any(func(m): return m.kind == "slug" and m.den == DEN)
			and not game.sim.structures[PLANT].powered)
		mark("Actual 11th stocked crystal enabled first slug and plant drain")
		resume()
		assert(not game.sim.structures[PLANT].powered)
	if not powered and not old_version:
		act("power_station",PLANT);act("support_station",Vector2i(1,8))
	var gates := [Vector2i(10,15),Vector2i(21,17)] if south else [Vector2i(10,6),Vector2i(21,12)]
	for p in gates:
		assert(game.sim.revealed.has(p) and game.sim.cells[p] == "wall",str(p))
		act("dig",p)
		if old_version > 0 and p == gates[0]: save_old_active(p)
		assert(watch(func(): return game.sim.cells[p] in ["rubble","floor"]))
		assert(drill[p] == ["wall",1.5625 if old_version > 0 else 8.0])
		mark("Opened gate "+str(p))
	assert(game.sim.cells[Vector2i(10,6) if south else Vector2i(10,15)] == "wall")
	game.hud.priority_requested.emit("prioritize_haul")
	var saved := false
	for wave in 70:
		var candidates := []
		var lengths := {}
		for p in game.sim.cells:
			if game.sim.cells[p] not in ["ore","crystal"] or not game.sim.revealed.has(p) or game.sim.queued.has(p): continue
			var path = game.sim._route(game.sim.base,p,true)
			if path != null:
				candidates.append(p)
				lengths[p] = path.size() + (4 if game.sim.cells[p] == "ore" else 0)
		candidates.sort_custom(func(a,b): return lengths[a] < lengths[b])
		for p in candidates.slice(0,maxi(0,14-game.sim.queued.size())): act("dig",p)
		for n in 110:
			if game.sim.finished or game.sim.failed: break
			tick()
			if not saved and game.sim.crystals >= 24 and game.sim.crystals < 45:
				resume()
				saved = true
				mark("Current held count/tier clock/slug RNG/actor and ore survived Continue")
		if game.sim.finished or game.sim.failed: break
	mark("Outcome")
	print("M23_METRICS ",args," gates/hosts=",drill," STOCK ",stock," WAVES ",slugs," DRAINS ",drains," ROCK ",rock_at," MAX SLUGS ",maximum_slugs)
	assert(saved and game.sim.finished and not game.sim.failed and game.sim.crystals == 45 and (game.sim.oxygen_remaining < 0 if old_version else game.sim.oxygen_remaining>0))
	assert((is_equal_approx(rock_at,22.5) if old_version else (rock_at>22.5 if powered else rock_at<0.)) and maximum_slugs == 3 and game.sim.active_worker_count() == 9)
	assert(drill.values().any(func(d): return d == ["crystal",1.5625]))
	assert(game.sim.ore == ((6 if powered else 10) if old_version else (4 if powered else 6)))
	if powered:
		assert((is_equal_approx(snappedf(first_drain_ticks/24.0,.01),113.54) if old_version else first_drain_ticks>0)
			and first_refill_ticks - first_drain_ticks == 150 and game.sim.monsters_repelled > 0)
	else:
		assert(game.sim.structures.size() == (1 if old_version else 3) and game.sim.monsters_repelled == 0)
	print("M23_PROBE_OK ",args)
	quit(0)
func same_state() -> Array:
	return [game.sim.crystals,game.sim.delivered_crystals,game.sim.elapsed_ticks,game.sim.ore,game.sim.stock_slug.duplicate(true),game.sim.monsters.duplicate(true),game.sim.slug_drains.duplicate(true),game.sim.structures.duplicate(true)]
func resume() -> void:
	var state := same_state()
	game.hud.save_requested.emit()
	assert(Save.read_slot().get("mission_id") == "m23")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m23" and game.sim.work_tempo == expected_tempo and same_state() == state)
func save_old_active(p:Vector2i) -> void:
	assert(watch(func(): return game.sim.workers.any(func(w): return w.target == p and w.state == "digging" and w.progress > .1)))
	var i: int = game.sim.workers.find_custom(func(w): return w.target == p and w.state == "digging")
	var work := [game.sim.workers[i].progress,game.sim._dig_duration(game.sim.workers[i])]
	var state := same_state()
	var data := Save.capture("m23",game.sim)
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
	assert(game.current_id == "m23" and game.sim.work_tempo == expected_tempo and same_state() == state
		and work == [game.sim.workers[i].progress,game.sim._dig_duration(game.sim.workers[i])])
func act(mode: String,p: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(p)
func tick() -> void:
	var prior: Dictionary = game.sim.stock_slug.duplicate()
	var pre_tick_stock: int = game.sim.crystals
	game.sim.advance(.05)
	game._update_fog()
	if rock_at < 0.0 and game.sim.monsters.any(func(m): return m.kind == "rock" and m.state == "roaming"): rock_at = t()
	if stock.is_empty() or stock.back()[1] != game.sim.crystals:
		stock.append([t(),game.sim.crystals,game.sim.delivered_crystals,game.sim.ore])
	var active: Array = game.sim.monsters.filter(func(m): return m.kind == "slug" and m.state != "gone")
	var now := active.map(func(m): return m.den)
	if now != sector:
		slugs.append([t(),game.sim.crystals,now])
		sector = now
	assert(active.size() <= game.sim.stock_slug.dens.size())
	maximum_slugs = maxi(maximum_slugs,active.size())
	if game.sim.stock_slug.rng != prior.rng:
		assert(pre_tick_stock > 10)
	var drained: bool = game.sim.slug_drains.has(PLANT)
	if drained != previous_drained:
		drains.append([t(),game.sim.crystals,drained])
		if drained and first_drain_ticks < 0: first_drain_ticks = game.sim.elapsed_ticks
		elif not drained and first_refill_ticks < 0: first_refill_ticks = game.sim.elapsed_ticks
	previous_drained = drained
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
	print(message," t1x=",t()," stock=",game.sim.crystals," deliveries=",game.sim.delivered_crystals," ore=",game.sim.ore," crew=",game.sim.active_worker_count()," ",game.sim.message)
