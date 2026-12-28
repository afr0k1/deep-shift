extends SceneTree
## Run the Gauntlet: dry rescue, real loaded crossing, and legacy active-drill checkpoints.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Tempo := preload("res://game/pc_tempo.gd")
const Save := preload("res://game/mission_save.gd")
var first_open_east := -1.0
var monster_at := -1.0
var rubble_at := -1.0
var revealed_source := -1.0
var paces := {}
var minimum_air := 999.0
var saved_dry := false
var old_version := 0
var expected_tempo := Tempo.LOOSE_WALL_ONLY

func _initialize() -> void:
	call_deferred("_test")
func _test() -> void:
	var args := OS.get_cmdline_user_args()
	var route := args[0] if not args.is_empty() else "foot"
	for v in args:
		if v in ["27","28","29","30"]: old_version = int(v)
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	if route == "foot":
		_foot(game)
	else:
		_digger(game)
func _digger(game) -> void:
	_start(game, "m20")
	var scout_start := Vector2i(4,14)
	var park_digger := Vector2i(9,14)
	var hard_ford:=Vector2i(14,13) if OS.get_cmdline_user_args().has("upper-hard") else Vector2i(14,14)
	if not _expect(game.sim.goal == 0 and not game.sim.finished and not game.sim.recovered_hq
			and game.sim.hq_cell == game.sim.base and not game.sim.revealed.has(game.sim.base)
			and game.sim.workers.size() == 1 and game.sim.workers[0].vehicle == "hover_scout"
			and not game.sim.revealed.has(park_digger),
			"Run The Gauntlet starts in one Hover Scout with a physically hidden HQ and parked Digger"):
		return
	game.world.tile_pressed.emit(park_digger)
	if not _expect(game._selected_parked != park_digger, "hidden, parked Digger cannot be selected"):
		return
	game.world.vehicle_pressed.emit(0)
	game.hud._parking_action.pressed.emit()
	if not _expect(game.sim.workers[0].vehicle.is_empty() and game.sim.parked_vehicles[scout_start].kind == "hover_scout",
			"native dismount leaves the same Hover Scout behind"):
		return
	if not _open(game,Vector2i(7,14)): return
	game._update_fog()
	if not _expect(game.sim.revealed.has(park_digger) and game.sim.parked_vehicles.has(park_digger) and not game.sim.finished,
			"mining on foot exposes the real parked Digger, not the HQ"):
		return
	game.world.miner_pressed.emit(0)
	game.world.tile_pressed.emit(scout_start)
	game.hud._parking_action.pressed.emit()
	_ticks(game, 80)
	if not _expect(game.sim.workers[0].vehicle == "hover_scout" and not game.sim.parked_vehicles.has(scout_start), "reboarding transfers the parked Hover Scout"):
		return
	game.world.vehicle_pressed.emit(0)
	game.world.ground_command.emit(Vector2i(8,14))
	_ticks(game, 85)
	game._update_fog()
	game.world.vehicle_pressed.emit(0)
	game.hud._parking_action.pressed.emit()
	game.world.miner_pressed.emit(0)
	game.world.tile_pressed.emit(park_digger)
	game.hud._parking_action.pressed.emit()
	_ticks(game, 90)
	if not _expect(game.sim.workers[0].vehicle == "small_digger" and not game.sim.parked_vehicles.has(park_digger)
			and game.sim.cells.get(hard_ford) == "hard_rock" and game.sim.rubble_depth.get(Vector2i(13,14),0) >= 1,
			"native transfer to Small Digger, hard ford and active landslide are real"):
		return
	for cell in [hard_ford,Vector2i(21,14)]:
		if not _open(game,cell): return
	var west_shore := Vector2i(22,14)
	var launch := Vector2i(23,14)
	var east_water := Vector2i(24,14)
	var east_shore := Vector2i(25,14)
	game.world.render(game.sim)
	var empty_carrier: Node3D = game.world._unclaimed_carrier
	if not _expect(empty_carrier != null and empty_carrier.find_child("Driver",true,false) == null,
			"survey reveals an empty carrier, not a secretly activated second crew"):
		return
	if not _expect(game.sim.workers.size() == 1 and not game.sim.finished,
			"opening the last wall does not remotely recruit a Sailor or reach HQ"):
		return
	game.world.vehicle_pressed.emit(0)
	game.world.ground_command.emit(west_shore)
	_ticks(game, 90)
	game._update_fog()
	if not _expect(game.sim.workers.size() == 2 and game.sim.workers[0].cell == west_shore
			and game.sim.workers[1].vehicle == "cargo_carrier" and game.sim.workers[1].cell == launch,
			"the Digger physically reaches the western shore and discovers the Cargo Carrier's Sailor"):
		return
	game.world.vehicle_pressed.emit(1)
	if not _expect(game.hud._carrier_load.visible and not game.hud._carrier_load.disabled,
			"the native Cargo Carrier panel offers the selected Digger for loading"):
		return
	game.hud._carrier_load.pressed.emit()
	_ticks(game, 20)
	game.world.render(game.sim)
	if not _expect(game.world.miners[0].get_parent() == game.world.fleets[1].find_child("DeckCargo",true,false),
			"actual Digger rig is attached to the visible carrier deck"):
		return
	if not _expect(game.sim.workers[1].carrier_passenger == 0 and not game.sim.finished, "loads the Digger and its original driver together"):
		return
	game._update_fog()
	game.world.ground_command.emit(east_water)
	if not _expect(game.sim.message.begins_with("Паром идёт"), "the command reports a ferry crossing rather than a walking miner"):
		return
	_ticks(game, 7)
	var mid_crossing: Vector2 = game.sim.workers[1].pos
	var underway := [game.sim.oxygen_remaining,game.sim.elapsed_ticks,game.sim.monsters.duplicate(true),game.sim.rubble_depth.duplicate(true)]
	if not _expect(game.sim.workers[1].cell == launch and mid_crossing.distance_to(Vector2(launch)) > .01
			and game.sim.workers[1].carrier_passenger == 0,
			"the loaded carrier is physically moving between launch and destination"):
		return
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	if not _expect(game.current_id == "m20" and game.world.visible and game.sim.workers.size() == 2
			and game.sim.workers[1].pos == mid_crossing and game.sim.workers[1].carrier_passenger == 0
			and game.sim.work_tempo == expected_tempo and underway == [game.sim.oxygen_remaining,game.sim.elapsed_ticks,game.sim.monsters,game.sim.rubble_depth],
			"Save/Continue restores the same in-transit cargo, driver and carrier position"):
		return
	game.world.render(game.sim)
	var continued_rig: Node3D = game.world.fleets[0]
	if not _expect(game.world.miners[0].get_parent() == game.world.fleets[1].find_child("DeckCargo",true,false),
			"Continue renders the Digger on deck, not on both the vessel and mainland"):
		return
	game.world.vehicle_pressed.emit(1)
	_ticks(game, 60)
	game._update_fog()
	if not _expect(game.sim.workers[1].cell == east_water and game.sim.workers[1].carrier_passenger == 0
			and game.sim.revealed.has(east_shore) and not game.sim.finished, "the Digger is still loaded on arrival at the opposite shore"):
		return
	game.world.ground_command.emit(east_shore)
	for step in range(80):
		if int(game.sim.workers[1].get("carrier_passenger",-1)) < 0:
			break
		_ticks(game, 1)
	if not _expect(int(game.sim.workers[1].get("carrier_passenger",-1)) < 0 and game.sim.workers[0].cell == east_shore
			and game.sim.workers[0].vehicle == "small_digger", "unloading restores the same Small Digger and driver on dry land"):
		return
	game.world.render(game.sim)
	if not _expect(game.world.fleets[0] == continued_rig and game.world.miners[0].get_parent() == game.world,
			"the physical rig transfers back to the world rather than being duplicated"):
		return
	if OS.get_cmdline_user_args().has("bank-checkpoint"):
		game._update_fog();game._process(0.);game.hud.save_requested.emit();var arrival:=Save.read_slot()
		assert(arrival.state.workers[0].cell==east_shore and arrival.state.workers[0].vehicle=="small_digger" and not arrival.state.recovered_hq)
		print("M20_NATIVE_EAST_BANK_F5 HQ=",game.sim.hq_cell," t=",game.sim.elapsed_ticks," oxygen=",game.sim.oxygen_remaining);quit();return
	if game.sim.hq_cell==Campaign.M20_SHORE_HQ:
		for p in Campaign.M20_SHORE_FACES:
			if not _open(game,p):return
	if OS.get_cmdline_user_args().has("report"):
		game._update_fog();game._process(0.)
		assert(game.sim.revealed.has(game.sim.hq_cell) and not game.sim.recovered_hq and not game.hud._victory.visible)
		assert(game.hud._operations.text.contains("Штаб обнаружен") and not game.hud._operations.text.contains("Разведчик у штаба"))
	if not _win(game, "m20") or not _expect(game.sim.recovered_hq and game.sim.delivered_crystals == 0
			and game.sim.workers[0].cell == game.sim.hq_cell and game.sim.workers[0].vehicle == "small_digger",
			"the ferried Digger physically reaches the hidden HQ without a crystal quota"):
		return
	await _finish(game,"digger")

func _foot(game) -> void:
	_start(game, "m20")
	var park_digger := Vector2i(9,14)
	game.world.vehicle_pressed.emit(0)
	game.hud._parking_action.pressed.emit()
	for cell in [Vector2i(7,14),Vector2i(14,4),Vector2i(21,14)]:
		if not _open(game,cell): return
	game.world.miner_pressed.emit(0)
	game.world.ground_command.emit(Vector2i(22,16))
	_ticks(game, 170)
	game._update_fog()
	if not _expect(game.sim.revealed.has(Vector2i(23,17)) and game.sim.cells.get(Vector2i(23,17)) == "wall"
			and not game.sim.finished, "the surveyed south ford is independently accessible but still closed"):
		return
	if not _open(game,Vector2i(23,17),true): return
	if not _win(game, "m20") or not _expect(game.sim.recovered_hq and game.sim.workers[0].vehicle.is_empty()
			and game.sim.parked_vehicles.has(park_digger), "the authored dry walking detour remains independent of the Digger"):
		return

	await _finish(game,"foot")

func _finish(game, route: String) -> void:
	assert(route != "foot" or saved_dry)
	assert(game.sim.active_worker_count() == 2)
	if game.sim.resource_priority.has("gauntlet_east_contact"):
		assert(first_open_east>=0. and monster_at>=first_open_east and absf(monster_at-maxf(first_open_east,20.))<.10,str([monster_at,first_open_east]))
	else:assert(is_equal_approx(monster_at,20.0))
	assert(absf(rubble_at - revealed_source - 5.56) < .07 and minimum_air > 28.0)
	assert(paces[Vector2i(7,14)][2] == (1.5625 if old_version > 0 else 8.0))
	if route == "digger":
		assert(paces[Vector2i(14,13) if OS.get_cmdline_user_args().has("upper-hard") else Vector2i(14,14)] == ["hard_rock","small_digger",1.125])
		assert(paces[Vector2i(21,14)] == ["wall","small_digger",0.75])
	if OS.get_cmdline_user_args().has("report") or OS.get_cmdline_user_args().has("report-before"):await preload("res://tests/support/expedition_story_checks.gd").show(self,game,route)
	print("M20_GAUNTLET_PACING_OK ",route," prior_schema=",old_version," finish_1x=",t(game),
		" air=",minimum_air," monster_1x=",monster_at," collapse_1x=",rubble_at," source_reveal_1x=",revealed_source," drills=",paces)
	quit(0)

func _open(game, p: Vector2i, can_win := false) -> bool:
	if not _expect(game.sim.revealed.has(p), "visible gate "+str(p)): return false
	_order(game,"dig",p)
	for i in 1600:
		if game.sim.cells[p] in ["floor","rubble"] or (can_win and game.sim.finished): break
		_ticks(game,1)
		if p == Vector2i(21,14) and game.sim.workers[0].vehicle == "" and not saved_dry and game.sim.workers[0].state == "digging" and game.sim.workers[0].progress > .15:
			_check_active_dry_save(game)
		if game.sim.failed: break
	game._update_fog()
	print("Opened ",p," t1x=",t(game)," air=",game.sim.oxygen_remaining)
	return _expect(game.sim.cells[p] in ["floor","rubble"] or (can_win and game.sim.finished),"excavated "+str(p))

func _check_active_dry_save(game) -> void:
	var state := [game.sim.workers[0].progress,game.sim.elapsed_ticks,game.sim.oxygen_remaining,game.sim.monsters.duplicate(true),game.sim.rubble_depth.duplicate(true)]
	if old_version > 0:
		var data := Save.capture("m20",game.sim)
		data.version = old_version
		var payload := var_to_bytes(data)
		var file := FileAccess.open(Save.SLOT,FileAccess.WRITE)
		file.store_buffer(Save.MAGIC.to_ascii_buffer())
		file.store_buffer(Save._digest(payload))
		file.store_buffer(payload)
		file.close()
	else:
		game.hud.save_requested.emit()
	assert(Save.read_slot().mission_id == "m20")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.work_tempo == expected_tempo and state == [game.sim.workers[0].progress,game.sim.elapsed_ticks,game.sim.oxygen_remaining,game.sim.monsters,game.sim.rubble_depth])
	saved_dry = true

func _start(game,id: String) -> void:
	game.menu.mission_selected.emit(id)
	assert(game.current_id == id and game.sim.work_tempo == expected_tempo and game.speed == 1.0 and game.sim.oxygen_remaining == 105.0)
	if old_version > 0:
		# These deliberately downgraded schema samples start from the historical authored timer.
		var rules:=Campaign.mission("m20");rules.erase("gauntlet_east_contact")
		rules.erase("gauntlet_foot_contact")
		rules.hq_cell=Vector2i(26,14)
		rules.rows[14]="S...W..#......H......#.~~.B.S"
		rules.rows[15]="S......S......S......S.~~...S"
		rules.rows[16]="S..SSS.S......S......S.~~...S"
		game.sim.load_mission(rules)
		expected_tempo = Tempo.LEGACY
		game.sim.work_tempo = expected_tempo
	else:
		var bad := Save.capture("m20",game.sim)
		bad.mission_id = "m19"
		assert(Save._prepare(bad).is_empty())
		bad.mission_id = "m20"
		bad.version = 30
		assert(Save._prepare(bad).is_empty())
		for tile in ["dirt","ore","crystal","hard_rock","rubble"]:
			assert(Tempo.hand_drill_real_seconds(expected_tempo,tile,false) < 0.0)
		assert(Tempo.hand_drill_real_seconds(expected_tempo,"wall",true) < 0.0)
		assert(Tempo.vehicle_sim_tiles_per_second(expected_tempo,"small_digger") < 0.0)
		assert(Tempo.small_digger_real_seconds(expected_tempo,"hard_rock",false) < 0.0)
	if OS.get_cmdline_user_args().has("deliberate"): _ticks(game,480)

func _win(game,_id: String) -> bool:
	for i in 2400:
		if game.sim.finished or game.sim.failed: break
		_ticks(game,1)
	return _expect(game.sim.finished and not game.sim.failed,"physical arrival at HQ")

func _order(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _ticks(game,count: int) -> void:
	for i in count:
		game.sim.advance(.05)
		minimum_air = minf(minimum_air,game.sim.oxygen_remaining)
		if first_open_east<0. and game.sim.resource_priority.get("gauntlet_east_contact",false):first_open_east=t(game)
		if monster_at < 0.0 and game.sim.monsters.any(func(m): return m.kind == "rock" and m.state == "roaming"): monster_at = t(game)
		if revealed_source < 0.0 and game.sim.revealed.has(Vector2i(14,13)): revealed_source = t(game)
		if rubble_at < 0.0 and game.sim.rubble_depth.get(Vector2i(13,14),0) > 0: rubble_at = t(game)
		for w in game.sim.workers:
			if w.state == "digging":
				paces[w.target] = [game.sim.cells[w.target],w.vehicle,snappedf(game.sim._dig_duration(w)/Tempo.CLOCK_RATE,.0001)]
		if game.sim.finished or game.sim.failed: break

func t(game) -> float:
	return snappedf(game.sim.elapsed_ticks/30.0/Tempo.CLOCK_RATE,.01)

func _expect(condition: bool,label: String) -> bool:
	if not condition:
		push_error("M20_FAILED "+label)
		quit(1)
	return condition
