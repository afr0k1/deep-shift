extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Tempo := preload("res://game/pc_tempo.gd")
const SOUTH_A := Vector2i(11,12)
const SOUTH_B := Vector2i(22,13)
const NORTH_A := Vector2i(11,5)
const NORTH_B := Vector2i(22,6)
const MID_BANK := Vector2i(12,11)
const SCOUT_CRYSTAL := Vector2i(14,10)
const PLANT := Vector2i(3,9)
const SUPPORT := Vector2i(2,9)
var game
var expected_tempo := Tempo.LOOSE_WALL_ONLY
var old_version := 0
var min_air := 999.0
var burned := {}
var drill := {}
var stock := []
var contact := []
func _initialize() -> void:
	call_deferred("_probe")
func _probe() -> void:
	var args := OS.get_cmdline_user_args()
	var early := args.has("early")
	for v in args:
		if v in ["27","28","29","30","31"]: old_version = int(v)
	var support := not args.has("no-support")
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m22")
	assert(game.current_id == "m22" and game.sim.work_tempo == expected_tempo and game.speed == 1.0)
	assert(game.sim.oxygen_remaining == 165.0 and game.sim.goal == 40 and game.sim.stored_crystal_goal)
	assert(game.sim.cells[SOUTH_A] == "floor" and game.sim.cells[SOUTH_B] == "floor" and game.sim.cells[NORTH_A] == "wall" and game.sim.cells[NORTH_B] == "wall")
	if old_version > 0:
		expected_tempo = Tempo.LEGACY
		game.sim.work_tempo = expected_tempo
	else:
		var bad := Save.capture("m22",game.sim)
		bad.mission_id = "m01"
		assert(Save._prepare(bad).is_empty())
		bad.mission_id = "m22"
		bad.version = 30
		assert(Save._prepare(bad).is_empty())
		assert(Tempo.hand_drill_real_seconds(expected_tempo,"ore",false) < 0.0)
		assert(Tempo.hand_drill_real_seconds(expected_tempo,"crystal",false) < 0.0)
		assert(Tempo.small_digger_real_seconds(expected_tempo,"wall",false) < 0.0)
	print("ENTRY crew ",game.sim.active_worker_count()," mid revealed=",game.sim.revealed.has(MID_BANK)," paths=",game.sim._route(game.sim.base,MID_BANK,false))
	var actor := 0
	if args.has("paved"):
		var lead = game.sim._route(game.sim.base,SOUTH_A,false)
		assert(lead != null and lead.size() <= game.sim.ore)
		for cell in lead:
			for i in game.sim.workers.size():
				if game.sim.workers[i].cell != cell: continue
				for adj in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
					var park: Vector2i = cell+adj
					if park in lead or game.sim.cells.get(park) not in ["floor","base"] or game.sim.workers.any(func(w): return w.cell == park): continue
					move(i,park)
					assert(watch(func(): return game.sim.workers[i].cell == park,70))
					break
			act("road",cell)
			assert(game.sim.roads.has(cell),str(cell)+" "+game.sim.message)
		assert(watch(func(): return burned.has(SOUTH_B)))
		assert(game.sim.roads.has(SOUTH_A) and game.sim._erosion_bonus_cells.has(SOUTH_A))
		assert(watch(func(): return burned.has(SOUTH_A)))
		assert(not game.sim.roads.has(SOUTH_A) and burned[SOUTH_A] == 13.75 and burned[SOUTH_B] == 8.75)
		print("M22_PAVED_OK ",burned)
		quit(0)
		return
	if args.has("far-crossing"):
		# Request the actual far shore at t=0 through the HUD, no force reveal,
		# edits or teleport. This determines whether both temporary crossings
		# form an end-to-end alternative on the current authored map.
		var far := Vector2i(24,13)
		assert(game.sim.revealed.has(far) and game.sim._route(game.sim.workers[0].cell,far,false) != null)
		move(actor,far)
		print("FAR initial queued ",game.sim.workers[actor].path)
		for i in 365: tick()
		print("FAR state ",game.sim.workers[actor].cell," ",game.sim.workers[actor].state," burns=",burned)
		assert(game.sim.workers[actor].cell.x < 22 and burned.has(SOUTH_A) and burned.has(SOUTH_B))
		quit(0)
		return
	if early:
		move(actor,MID_BANK)
		assert(watch(func(): return game.sim.workers[actor].cell == MID_BANK,160),game.sim.message)
		assert(not burned.has(SOUTH_A) and is_equal_approx(t(),5.88) and game.sim.cells[NORTH_A] == "wall")
		mark("Early scout physically across while both northern gates sealed")
		assert(game.sim.revealed.has(SCOUT_CRYSTAL) and game.sim.cells[SCOUT_CRYSTAL] == "crystal")
		act("dig",SCOUT_CRYSTAL)
		assert(watch(func(): return game.sim.cells[SCOUT_CRYSTAL] != "crystal"))
		assert(drill[SCOUT_CRYSTAL] == ["crystal",1.5625] and is_equal_approx(t(),8.29))
		assert(game.sim.piles.get(SCOUT_CRYSTAL,{}).get("crystal",0) == 1)
		mark("Physical central vein opened by early scout")
		assert(watch(func(): return burned.has(SOUTH_A) and burned.has(SOUTH_B)))
		assert(game.sim._route(game.sim.workers[actor].cell,game.sim.base,false) == null)
		resume()
		assert(game.sim.workers[actor].cell.x > SOUTH_A.x and game.sim.cells[SOUTH_A] == "lava")
		mark("Scout isolated by real southern closure; persisted")
	if args.has("deliberate"):
		for i in 545: tick()
	if support:
		act("power_station",PLANT)
		act("support_station",SUPPORT)
	if not early:
		assert(watch(func(): return burned.has(SOUTH_A) and burned.has(SOUTH_B)))
	assert(game.sim.cells[SOUTH_A] == "lava" and game.sim.cells[SOUTH_B] == "lava" and burned[SOUTH_A] == 8.75 and burned[SOUTH_B] == 8.75)
	assert(game.sim.cells[NORTH_A] == "wall" and game.sim.cells[NORTH_B] == "wall")
	for p in [NORTH_A,NORTH_B]:
		assert(game.sim.revealed.has(p))
		act("dig",p)
		if old_version > 0 and p == NORTH_A: retain_old_active(p)
		assert(watch(func(): return game.sim.cells[p] in ["floor","rubble"]),game.sim.message)
		assert(drill[p] == ["wall",1.5625 if old_version > 0 else 8.0])
		mark("Opened safe north gate "+str(p))
	if early:
		assert(game.sim._route(game.sim.workers[actor].cell,game.sim.base,false) != null)
		mark("Safe northern gallery reconnects the early scout")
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
			if not saved and game.sim.crystals == 39:
				game._process(0.0)
				assert(not game.hud._victory.visible and not game.sim.finished)
				resume()
				assert(game.sim.crystals == 39)
				saved = true
		if game.sim.finished or game.sim.failed: break
	mark("Outcome")
	print("M22_METRICS ",args," min_air=",min_air," burns=",burned," early_path=",contact," drills=",drill," stock=",stock)
	assert(game.sim.finished and not game.sim.failed and saved and game.sim.crystals == 40)
	assert(not support or game.sim.structures[SUPPORT].powered)
	assert(game.sim.active_worker_count() == 6 and min_air > 34.0)
	assert(game.sim.delivered_crystals == (39 if support else 37))
	if early: assert(not game.sim.piles.has(SCOUT_CRYSTAL))
	print("M22_PROBE_OK ",args)
	quit(0)
func move(index: int,p: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(index)
	game.world.ground_command.emit(p)
func resume() -> void:
	var snapshot := [game.sim.oxygen_remaining,game.sim.crystals,game.sim.cells.duplicate(true),game.sim.elapsed_ticks,game.sim.workers.duplicate(true)]
	game.hud.save_requested.emit()
	assert(Save.read_slot().get("mission_id") == "m22")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m22" and game.sim.work_tempo == expected_tempo)
	assert(snapshot == [game.sim.oxygen_remaining,game.sim.crystals,game.sim.cells,game.sim.elapsed_ticks,game.sim.workers])
func retain_old_active(p: Vector2i) -> void:
	assert(watch(func(): return game.sim.workers.any(func(w): return w.target == p and w.state == "digging" and w.progress > .1)))
	var i: int = game.sim.workers.find_custom(func(w): return w.target == p and w.state == "digging")
	var state := [game.sim.elapsed_ticks,game.sim.oxygen_remaining,game.sim.crystals,game.sim.workers[i].progress,game.sim._dig_duration(game.sim.workers[i])]
	var data := Save.capture("m22",game.sim)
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
	assert(game.current_id == "m22" and game.sim.work_tempo == expected_tempo)
	assert(state == [game.sim.elapsed_ticks,game.sim.oxygen_remaining,game.sim.crystals,game.sim.workers[i].progress,game.sim._dig_duration(game.sim.workers[i])])

func act(mode: String,p: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(p)
func tick() -> void:
	game.sim.advance(.05)
	game._update_fog()
	min_air = minf(min_air,game.sim.oxygen_remaining)
	for c in [SOUTH_A,SOUTH_B]:
		if not burned.has(c) and game.sim.cells[c] == "lava": burned[c] = t()
	if game.sim.workers[0].cell.y == 12 and (contact.is_empty() or contact.back()[0] != game.sim.workers[0].cell):
		contact.append([game.sim.workers[0].cell,t()])
	if stock.is_empty() or stock.back()[1] != game.sim.crystals: stock.append([t(),game.sim.crystals])
	for w in game.sim.workers:
		if w.state == "digging": drill[w.target] = [game.sim.cells[w.target],snappedf(game.sim._dig_duration(w)/Tempo.CLOCK_RATE,.0001)]
func watch(f: Callable,budget := 7000) -> bool:
	for i in budget:
		if f.call() or game.sim.failed: return f.call()
		tick()
	return f.call()
func t() -> float:
	return snappedf(game.sim.elapsed_ticks/30.0/Tempo.CLOCK_RATE,.01)
func mark(message: String) -> void:
	print(message," t1x=",t()," air=",game.sim.oxygen_remaining," stock=",game.sim.crystals," deliveries=",game.sim.delivered_crystals," crew=",game.sim.active_worker_count()," ",game.sim.message)
