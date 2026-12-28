extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Tempo := preload("res://game/pc_tempo.gd")
var game
var old_version := 0
var expected_tempo := Tempo.LOOSE_WALL_ONLY
var rock_at := -1.0
var stock := []
var raids := []
var gates_drilled := {}
var crew := 0
var fence_hits := 0
func _initialize() -> void: call_deferred("_probe")
func _probe() -> void:
	var args := OS.get_cmdline_user_args()
	var south := args.has("south")
	var wait_losses := 1 if south else 4
	for arg in args:
		if arg in ["27","28","29","30","31"]: old_version = int(arg)
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys().filter(func(id): return id != "m25")
	game.menu.mission_selected.emit("m25")
	assert(game.current_id == "m25" and game.sim.work_tempo == expected_tempo and game.speed == 1.0)
	assert(game.sim.oxygen_remaining < 0 and game.sim.goal == 50 and game.sim.stored_crystal_goal
		and game.sim.monster_goal == 0 and game.sim.monsters.size() == 3 and not game.sim.finished)
	if old_version > 0:
		expected_tempo = Tempo.LEGACY
		game.sim.work_tempo = expected_tempo
		game.sim.resource_priority.erase("field_fence_kit")
		game.sim.set_classic_rock_meal(false)
		game.sim.set_rock_wall_emergence("")
		game.sim.set_classic_road_stamp(false)
		game.sim.set_classic_all_rock_stamps(false)
	else:
		var invalid := Save.capture("m25",game.sim)
		invalid.mission_id = "m01"
		assert(Save._prepare(invalid).is_empty())
		invalid.mission_id = "m25"
		invalid.version = 30
		assert(Save._prepare(invalid).is_empty())
		for tile in ["dirt","ore","crystal","rubble","hard_rock"]:
			assert(Tempo.hand_drill_real_seconds(expected_tempo,tile,false) < 0.0)
	crew = game.sim.active_worker_count()
	var total := ore_crystal_supply()
	assert(total == 70)
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(watch(func(): return ore_crystal_supply() == total - wait_losses and not game.sim.finished))
	print("RAID_WAIT ",t())
	assert(game.sim.delivered_crystals == 0 and is_equal_approx(t(),34.25 if south else (52.92 if game.sim.classic_rock_meal() else 51.79)))
	mark("Actual Rock Monsters destroy "+str(wait_losses)+" before starting")
	resume()
	assert(ore_crystal_supply() == total - wait_losses and not game.sim.auto_collect)
	act("power_station",Vector2i(3,9))
	assert(game.sim.structures.get(Vector2i(3,9),{}).get("powered",false))
	if game.sim.classic_all_rock_stamps():
		assert(watch(func():return game.sim.monsters.all(func(m):return m.cell.y<5 and m.pos.y<5.)))
		print("SAFE_DEFENSE_WINDOW t=",t()," remaining=",ore_crystal_supply())
	for p in [Vector2i(4,8),Vector2i(4,7),Vector2i(4,6)]: act("road",p)
	act("energy_fence",Vector2i(4,5))
	if old_version==0:
		assert(not game.sim.structures.has(Vector2i(4,5)) and game.sim.construction_sites[Vector2i(4,5)].portable_fence)
		assert(watch(func():return game.sim.structures.get(Vector2i(4,5),{}).get("powered",false)))
	assert(game.sim.structures[Vector2i(4,5)].powered)
	game.hud.priority_requested.emit("toggle_auto_collect")
	if not south:
		var apron := Vector2i(6,6)
		assert(game.sim.revealed.has(apron) and game.sim.cells[apron] == "ore")
		act("dig",apron)
		assert(watch(func(): return game.sim.cells[apron] != "ore"))
	var gates := [Vector2i(11,14),Vector2i(23,14)] if south else [Vector2i(11,6),Vector2i(23,14)]
	for p in gates:
		assert(game.sim.revealed.has(p) and game.sim.cells[p] == "wall",str(p))
		act("dig",p)
		if old_version > 0 and p == gates[0]: restore_old_active(p)
		assert(watch(func(): return game.sim.cells[p] in ["floor","rubble"]))
		assert(gates_drilled[p] == ["wall",1.5625 if old_version > 0 else 8.0])
		mark("Opened actual gallery gate "+str(p))
	assert(game.sim.cells[Vector2i(11,6) if south else Vector2i(11,14)] == "wall")
	game.hud.priority_requested.emit("prioritize_haul")
	# On the new southern itinerary two real couriers sometimes unload on the same tick.
	# Stop at 48 on this route and preserve the original 49 checkpoint on every other branch.
	var last_save:=48 if south and old_version==0 else 49
	var saved := false
	for wave in 70:
		var choices := []
		var lengths := {}
		for p in game.sim.cells:
			if game.sim.cells[p] not in ["ore","crystal"] or not game.sim.revealed.has(p) or game.sim.queued.has(p): continue
			var ground = game.sim._route(game.sim.base,p,true)
			if ground != null:
				choices.append(p)
				lengths[p] = ground.size() + (6 if game.sim.cells[p] == "ore" else 0)
		choices.sort_custom(func(a,b): return lengths[a] < lengths[b])
		for p in choices.slice(0,maxi(0,14-game.sim.queued.size())): act("dig",p)
		for n in 110:
			if game.sim.finished or game.sim.failed: break
			tick()
			if not saved and game.sim.crystals == last_save:
				game._process(0.0)
				assert(not game.sim.finished and not game.hud._victory.visible and not game.completed.has("m25"))
				resume()
				assert(game.sim.crystals == last_save and not game.sim.finished and not game.hud._victory.visible)
				saved = true
		if game.sim.finished or game.sim.failed: break
	game._process(0.0)
	mark("Outcome")
	print("M25_METRICS ",args," initial=",total," remaining_total=",ore_crystal_supply()," ROCK ",rock_at," RAIDS ",raids,
		" FENCE ",fence_hits," DRILL ",gates_drilled," STOCK ",stock)
	if last_save==48:
		assert(stock[-2][1]==48 and stock[-1][1]==50 and stock[-1][2]-stock[-2][2]==2)
	assert(saved and game.sim.finished and not game.sim.failed and game.sim.crystals == 50 and game.sim.active_worker_count() == crew)
	assert(game.hud._victory.visible and game.hud._result.text == "На складе 50 кристаллов." and game.completed.has("m25"))
	assert(is_equal_approx(rock_at,30.0) and fence_hits > 0)
	if not game.sim.classic_all_rock_stamps():
		assert(game.sim.delivered_crystals == (48 if south else 50) and game.sim.ore == 9)
		assert(ore_crystal_supply() == (66 if south else 64))
	else:
		assert(ore_crystal_supply()==(65 if south else 63) and game.sim.delivered_crystals==(49 if south else 51) and game.sim.ore==9 and fence_hits==3)
		assert(game.sim.roads.has(Vector2i(4,6)) and game.sim.structures[Vector2i(4,5)].powered)
	print("M25_PROBE_OK ",args)
	quit(0)
func resume() -> void:
	var state := [game.sim.crystals,game.sim.delivered_crystals,game.sim.ore,game.sim.elapsed_ticks,game.sim.monsters.duplicate(true),
		game.sim.structures.duplicate(true),game.sim.piles.duplicate(true),game.sim.cells.duplicate(true)]
	game.hud.save_requested.emit()
	assert(Save.read_slot().get("mission_id") == "m25")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m25" and game.sim.work_tempo == expected_tempo)
	assert(state == [game.sim.crystals,game.sim.delivered_crystals,game.sim.ore,game.sim.elapsed_ticks,game.sim.monsters,
		game.sim.structures,game.sim.piles,game.sim.cells])
func restore_old_active(p: Vector2i) -> void:
	assert(watch(func(): return game.sim.workers.any(func(w): return w.target == p and w.state == "digging" and w.progress > .1)))
	var i: int = game.sim.workers.find_custom(func(w): return w.target == p and w.state == "digging")
	var state := [game.sim.elapsed_ticks,game.sim.crystals,game.sim.ore,game.sim.workers[i].progress,game.sim._dig_duration(game.sim.workers[i])]
	var data := Save.capture("m25",game.sim)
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
	assert(game.current_id == "m25" and game.sim.work_tempo == expected_tempo)
	assert(state == [game.sim.elapsed_ticks,game.sim.crystals,game.sim.ore,game.sim.workers[i].progress,game.sim._dig_duration(game.sim.workers[i])])

func ore_crystal_supply() -> int:
	var total: int = game.sim.crystals
	for tile in game.sim.cells.values():
		if tile == "crystal": total += 1
	for pile in game.sim.piles.values(): total += int(pile.get("crystal",0))
	for w in game.sim.workers:
		if w.cargo == "crystal" and w.cargo_units.is_empty(): total += 1
		total += w.cargo_units.count("crystal")
	return total
func act(mode: String,p: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(p)
func tick() -> void:
	var previous := ore_crystal_supply()
	# Inspect every individual tick across the victory boundary: a .05 s sample may cover two separate deliveries.
	game.sim.advance(1./30. if game.sim.crystals>=47 else .05)
	game._update_fog()
	if rock_at < 0.0 and game.sim.monsters.any(func(m): return m.kind == "rock" and m.state == "roaming"): rock_at = t()
	var after := ore_crystal_supply()
	if after < previous: raids.append([t(),previous-after,game.sim.crystals])
	if stock.is_empty() or stock.back()[1] != game.sim.crystals: stock.append([t(),game.sim.crystals,game.sim.delivered_crystals])
	fence_hits = maxi(fence_hits,game.sim.monsters_repelled)
	for w in game.sim.workers:
		if w.state == "digging": gates_drilled[w.target] = [game.sim.cells[w.target],snappedf(game.sim._dig_duration(w)/Tempo.CLOCK_RATE,.0001)]
func watch(f: Callable) -> bool:
	for i in 9000:
		if f.call() or game.sim.failed: return f.call()
		tick()
	return f.call()
func t() -> float:
	return snappedf(game.sim.elapsed_ticks/30.0/Tempo.CLOCK_RATE,.01)
func mark(message:String) -> void:
	print(message," t1x=",t()," held=",game.sim.crystals," ore=",game.sim.ore," delivered=",game.sim.delivered_crystals," crew=",game.sim.active_worker_count()," ",game.sim.message)
