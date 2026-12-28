extends "res://tests/support/screen_player.gd"
# Fresh test requires an earned campaign.cfg in an isolated profile.
const Save := preload("res://game/mission_save.gd")
const Tempo := preload("res://game/pc_tempo.gd")
const PLANT := Vector2i(3,7)
const SUPPORT := Vector2i(2,7)
const SOURCE := Vector2i(5,7)
const RUNOUT := Vector2i(4,7)
const SOUTH_LAVA := [Vector2i(8,13), Vector2i(11,15)]
const OPTIONAL_EAST := Vector2i(24,15)
var game
var expected_tempo := Tempo.HOT_STUFF_HEAVY
var old_version := 0
var min_air := 999.0
var burns := {}
var lava_monster := -1.0
var bat := -1.0
var cave_ins := []
var last_bursts := 2
var power := []
var stock := []
var drills := {}
func go() -> void:
	root.size=Vector2i(1280,720)
	var args := OS.get_cmdline_user_args()
	var south := args.has("south")
	for v in args:
		if v in ["27","28","29","30","31"]: old_version = int(v)
	var support := not args.has("no-support")
	g = Game.instantiate()
	game = g
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(Campaign.entry("m24",game.completed).unlocked)
	await launch_row(23,true)
	game.set_process(false)
	game._process(0.)
	assert(game.current_id == "m24" and game.sim.work_tempo == expected_tempo and game.speed == 1.0)
	assert(game.sim.vehicle_parking and game.sim.parked_vehicles.is_empty()
		and game.sim.oxygen_remaining == 235.0 and game.sim.goal == 45 and game.sim.stored_crystal_goal)
	if old_version > 0:
		expected_tempo = Tempo.LEGACY
		game.sim.work_tempo = expected_tempo
	else:
		var bad := Save.capture("m24",game.sim)
		bad.mission_id = "m01"
		assert(Save._prepare(bad).is_empty())
		bad.mission_id = "m24"
		bad.version = 30
		assert(Save._prepare(bad).is_empty())
		assert(Tempo.hand_drill_real_seconds(expected_tempo,"crystal",false) < 0.0)
		assert(Tempo.hand_drill_real_seconds(expected_tempo,"ore",false) < 0.0)
		assert(Tempo.vehicle_sim_tiles_per_second(expected_tempo,"small_digger") < 0.0)
	if support:
		act("power_station",PLANT)
		act("support_station",SUPPORT)
		act("energy_fence",Vector2i(4,8))
		assert(game.sim.structures[PLANT].powered and game.sim.structures[SUPPORT].powered)
	assert(watch(func(): return burns.has(SOUTH_LAVA[0]) and burns.has(SOUTH_LAVA[1])))
	mark("Southern trap actually floods")
	if args.has("delayed"):
		for i in 480: tick()
	var gates := [Vector2i(13,15),Vector2i(22,16)] if south else [Vector2i(13,5),Vector2i(22,5)]
	for p in gates:
		assert(game.sim.revealed.has(p) and game.sim.cells[p] == "wall",str(p))
		act("dig",p)
		if old_version > 0 and p == gates[0]: retain_old_active(p)
		assert(watch(func(): return game.sim.cells[p] in ["floor","rubble"]),game.sim.message)
		assert(drills[p] == ["wall","",1.5625 if old_version > 0 else 8.0])
		mark("Opened "+str(p))
	assert(game.sim.cells[Vector2i(13,5) if south else Vector2i(13,15)] == "wall")
	var saved := false
	game.hud.priority_requested.emit("prioritize_haul")
	for wave in 100:
		var candidates := []
		var lengths := {}
		for p in game.sim.cells:
			# The original north/south routes must still win without opening the optional new cap.
			if p == OPTIONAL_EAST: continue
			if game.sim.cells[p] not in ["crystal","ore"] or not game.sim.revealed.has(p) or game.sim.queued.has(p): continue
			var path = game.sim._route(game.sim.base,p,true)
			if path != null:
				candidates.append(p)
				lengths[p] = path.size() + (8 if game.sim.cells[p] == "ore" else 0)
		candidates.sort_custom(func(a,b): return lengths[a]<lengths[b])
		for p in candidates.slice(0,maxi(0,14-game.sim.queued.size())): act("dig",p)
		for n in 110:
			if game.sim.finished or game.sim.failed: break
			tick()
			if not saved and game.sim.crystals >= 26 and game.sim.crystals < 45:
				resume()
				saved = true
				mark("Continued with actual stock/ore, air, two cave-ins, erosion and crew intact")
		if game.sim.finished or game.sim.failed: break
	mark("Outcome")
	print("M24_METRICS ",args," min_air=",min_air," BURNS ",burns," ROCKFALL ",cave_ins," POWER ",power,
		" LAVA MONSTER ",lava_monster," BAT ",bat," DRILLS ",drills," STOCK ",stock)
	assert(game.sim.cells[OPTIONAL_EAST] == "crystal" and not game.sim.queued.has(OPTIONAL_EAST))
	assert(saved and game.sim.finished and not game.sim.failed and game.sim.crystals == 45 and cave_ins.size() == 2)
	assert(game.sim.active_worker_count() == 9 and is_equal_approx(lava_monster,22.5) and is_equal_approx(bat,22.5))
	assert(burns[SOUTH_LAVA[0]] == 6.25 and burns[SOUTH_LAVA[1]] == 12.5 and min_air > 45.0)
	assert(cave_ins == [[28.75,1,1,65 if support else -1],[43.75,0,2,30 if support else -1]])
	if support:
		assert(power.back()[0] == 43.75 and power.back()[1] == [false,false])
	assert(drills.values().any(func(d): return d == ["crystal","",1.5625]))
	print("M24_PROBE_OK ",args)
	quit(0)
func resume() -> void:
	var snapshot := [game.sim.oxygen_remaining,game.sim.crystals,game.sim.ore,game.sim.elapsed_ticks,
		game.sim.monsters.duplicate(true),game.sim.collapse_sources.duplicate(true),game.sim.structures.duplicate(true),
		game.sim.workers.duplicate(true),game.sim.parked_vehicles.duplicate(true)]
	game.hud.save_requested.emit()
	assert(Save.read_slot().get("mission_id") == "m24")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m24" and game.sim.work_tempo == expected_tempo and game.sim.vehicle_parking)
	assert(snapshot == [game.sim.oxygen_remaining,game.sim.crystals,game.sim.ore,game.sim.elapsed_ticks,
		game.sim.monsters,game.sim.collapse_sources,game.sim.structures,game.sim.workers,game.sim.parked_vehicles])
func retain_old_active(p: Vector2i) -> void:
	assert(watch(func(): return game.sim.workers.any(func(w): return w.target == p and w.state == "digging" and w.progress > .1)))
	var i: int = game.sim.workers.find_custom(func(w): return w.target == p and w.state == "digging")
	var state := [game.sim.elapsed_ticks,game.sim.oxygen_remaining,game.sim.crystals,game.sim.workers[i].progress,game.sim._dig_duration(game.sim.workers[i])]
	var data := Save.capture("m24",game.sim)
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
	assert(game.current_id == "m24" and game.sim.work_tempo == expected_tempo)
	assert(state == [game.sim.elapsed_ticks,game.sim.oxygen_remaining,game.sim.crystals,game.sim.workers[i].progress,game.sim._dig_duration(game.sim.workers[i])])

func act(mode: String,p: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(p)
func tick() -> void:
	game.sim.advance(.05)
	game._update_fog()
	min_air = minf(min_air,game.sim.oxygen_remaining)
	for p in SOUTH_LAVA:
		if not burns.has(p) and game.sim.cells[p] == "lava": burns[p]=t()
	if lava_monster < 0.0 and game.sim.monsters.any(func(m): return m.kind == "lava" and m.state == "roaming"): lava_monster = t()
	if bat < 0.0 and game.sim.monsters.any(func(m): return m.kind == "bat" and m.state == "roaming"): bat = t()
	var bursts: int = game.sim.collapse_sources.get(SOURCE,{}).get("bursts",-1)
	if bursts < last_bursts:
		cave_ins.append([t(),bursts,game.sim.rubble_depth.get(RUNOUT,0),game.sim.structures.get(PLANT,{}).get("integrity",-1)])
		last_bursts = bursts
	var current := [game.sim.structures.get(PLANT,{}).get("powered",false),game.sim.structures.get(SUPPORT,{}).get("powered",false)]
	if power.is_empty() or power.back()[1] != current: power.append([t(),current,game.sim.oxygen_remaining])
	if stock.is_empty() or stock.back()[1] != game.sim.crystals: stock.append([t(),game.sim.crystals,game.sim.delivered_crystals,game.sim.ore])
	for w in game.sim.workers:
		if w.state == "digging": drills[w.target] = [game.sim.cells[w.target],w.vehicle,snappedf(game.sim._dig_duration(w)/Tempo.CLOCK_RATE,.0001)]
func watch(f: Callable) -> bool:
	for i in 7700:
		if f.call() or game.sim.failed: return f.call()
		tick()
	return f.call()
func t() -> float:
	return snappedf(game.sim.elapsed_ticks/30.0/Tempo.CLOCK_RATE,.01)
func mark(message: String) -> void:
	print(message," t1x=",t()," air=",game.sim.oxygen_remaining," stock=",game.sim.crystals," ore=",game.sim.ore,
		" delivered=",game.sim.delivered_crystals," crew=",game.sim.active_worker_count()," ",game.sim.message)
