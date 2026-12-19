extends SceneTree
const G=preload("res://game/main.tscn")
const S=preload("res://game/mine_sim.gd")
const C=preload("res://missions/campaign.gd")
const SAVE=preload("res://game/mission_save.gd")
const TEMPO=preload("res://game/pc_tempo.gd")
# Authored previous m11 geometry (before the stock-goal flag); no retail map data.
const LEGACY_ROWS := ["SSSSSSSSSSSSSSSSSSSSSSSSSS",
				"S..................S.....S",
				"S.........~~.......S.....S",
				"S.........##.....C.S.....S",
				"S.....O...~~C...C..#.C...S",
				"S......C..~~.C.....S.....S",
				"S.........~~...C...S..C..S",
				"S..W.C....~~SSS#SSSS.....S",
				"S..BW.C...~~.......S.....S",
				"S..W.....~N~.......S.....S",
				"S...~~~~~~~~..C....S...C.S",
				"S.......C.~~....C..S.....S",
				"S.........~~.....C.#.....S",
				"S.........##....O..S....CS",
				"S........C~~.......S.....S",
				"S..................S.....S",
				"SSSSSSSSSSSSSSSSSSSSSSSSSS"]
func _initialize():
	call_deferred("_test")
func _test():
	SAVE.delete_slot()
	var game=G.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=["m09"]
	game.menu.mission_selected.emit("m11")
	assert(game.sim.stored_crystal_goal and game.sim.water_rescue_goal==0)
	assert(game.sim.work_tempo == TEMPO.VEHICLES_AND_AUTHORED_DRILLING)
	assert(game.hud._objective.text.begins_with("На складе: 0/15"))
	if not game.sim.revealed.has(Vector2i(10,9)):
		assert(not game.hud._objective.text.to_lower().contains("спасение"))
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(Vector2i(2,6))
	var host_miner := -1
	for i in 200:
		game.sim.advance(0.05)
		host_miner = game.sim.workers.find_custom(func(w): return w.state == "digging" and w.target == Vector2i(2,6) and w.progress > .2)
		if host_miner >= 0:
			break
	assert(host_miner >= 0 and game._miner_task_hint(game.sim.workers[host_miner]).contains("%"))
	assert(is_equal_approx(game.sim._dig_duration(game.sim.workers[host_miner])/TEMPO.CLOCK_RATE,4.0))
	game.sim.advance(6.0)
	assert(game.sim.crystals==1 and not game.sim.finished)
	game.hud.save_requested.emit()
	assert(SAVE.read_slot().state.stored_crystal_goal)
	assert(SAVE.read_slot().state.work_tempo == TEMPO.VEHICLES_AND_AUTHORED_DRILLING)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.stored_crystal_goal and game.sim.crystals==1 and game.sim.water_rescue_goal==0)
	assert(game.hud._objective.text.begins_with("На складе: 1/15"))
	assert(game.sim.work_tempo == TEMPO.VEHICLES_AND_AUTHORED_DRILLING)
	assert(TEMPO.hand_drill_real_seconds(TEMPO.VEHICLES_AND_SOFT_ROCK,"dirt",false) == 4.0)
	assert(TEMPO.hand_drill_real_seconds(TEMPO.VEHICLES_AND_AUTHORED_DRILLING,"crystal",false) == 4.0)
	assert(TEMPO.hand_drill_real_seconds(TEMPO.VEHICLES_AND_SOFT_ROCK,"wall",true) < 0.0)
	assert(C.tempo_for_mission("t04") == TEMPO.VEHICLES_ONLY and C.tempo_for_mission("m09") == TEMPO.STANDARD)
	assert(not SAVE.restore(S.new(),SAVE.capture("m09",game.sim)), "new saved profile belongs to m11 only")
	var mislabeled := SAVE.capture("m11", game.sim)
	mislabeled.version = 27
	assert(not SAVE.restore(S.new(),mislabeled), "v27 could never have written the new profile")
	for candidate in [[SAVE.VERSION,TEMPO.VEHICLES_AND_AUTHORED_DRILLING], [27,TEMPO.VEHICLES_AND_SOFT_ROCK], [26,TEMPO.VEHICLES_ONLY],[27,TEMPO.VEHICLES_ONLY]]:
		_check_drill_save(game,candidate[0],candidate[1],Vector2i(10,3),"wall")
	_check_drill_save(game,27,TEMPO.VEHICLES_AND_SOFT_ROCK,Vector2i(2,6),"crystal")
	_check_drill_save(game,SAVE.VERSION,TEMPO.VEHICLES_AND_AUTHORED_DRILLING,Vector2i(2,6),"crystal")
	game.menu.mission_selected.emit("m11")
	assert(game.sim.work_tempo == TEMPO.VEHICLES_AND_AUTHORED_DRILLING, "fresh restart uses the new pacing again")
	var legacy=S.new()
	var old_data: Dictionary = C.mission("m11")
	old_data.rows = LEGACY_ROWS
	old_data.erase("initial_structures")
	old_data.crystals = 6
	old_data.water_rescue_goal = 1
	old_data.erase("stored_crystal_goal")
	legacy.load_mission(old_data)
	assert(legacy.water_rescue_goal==1 and legacy.crystals==6)
	var slot=SAVE.capture("m11",legacy)
	slot.version = 10
	slot.state.erase("stored_crystal_goal")
	slot.state.erase("reinforcements_enabled")
	slot.state.erase("pending_reinforcement")
	slot.state.erase("population_slug")
	slot.state.erase("vehicle_parking")
	slot.state.erase("parked_vehicles")
	slot.state.erase("cargo_carrier_cell")
	slot.state.erase("cargo_carrier_recovered")
	slot.state.erase("stock_slug")
	slot.state.erase("stock_lava_ambushes")
	slot.state.erase("elapsed_ticks")
	slot.state.erase("food_enabled")
	slot.state.erase("food_seconds")
	slot.state.erase("strict_explosives_training")
	slot.state.erase("staged_seams")
	slot.state.erase("resource_priority")
	slot.state.erase("oxygen_economy")
	slot.state.erase("oxygen_capacity")
	slot.state.erase("defense_alert_enabled")
	slot.state.erase("defense_alert_active")
	slot.state.erase("shield_enabled")
	slot.state.erase("docks_footprint_enabled")
	slot.state.erase("work_tempo")
	slot.state.erase("assisted_drill_work")
	_write_slot(slot)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id=="m11" and game.sim.crystals==6 and not game.sim.stored_crystal_goal and game.sim.water_rescue_goal==1)
	assert(game.hud._objective.text.contains("Переправьте шахтёра") and not game.hud._objective.text.contains("На складе:"))
	SAVE.delete_slot()
	print("M11_STOCK_NATIVE_SAVE_CONTINUE_OK: old map/ferry and v26/v27 gate pacing retained")
	quit()

func _check_drill_save(game, version: int, profile: int, gate: Vector2i, kind: String) -> void:
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m11")
	game.sim.work_tempo = profile
	assert(game.sim.revealed.has(gate) and game.sim.cells[gate] == kind)
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(gate)
	var active := -1
	for i in range(600):
		game.sim.advance(0.05)
		active = game.sim.workers.find_custom(func(w): return w.target == gate and w.state == "digging" and w.progress > 0.2 and w.progress < 0.7)
		if active >= 0:
			break
	assert(active >= 0, "actual miner is mid-drill before saving")
	var progress: float = game.sim.workers[active].progress
	var calibrated := profile == TEMPO.VEHICLES_AND_AUTHORED_DRILLING or (kind == "wall" and profile == TEMPO.VEHICLES_AND_SOFT_ROCK)
	var duration: float = game.sim._dig_duration(game.sim.workers[active])
	assert(is_equal_approx(duration / TEMPO.CLOCK_RATE, (8.0 if kind == "wall" else 4.0) if calibrated else 1.5625))
	assert(game._miner_task_hint(game.sim.workers[active]).contains("%") == calibrated)
	assert(not game.sim.can_assign_drill_helper(gate), "m11 does not receive co-op drills")
	var slot := SAVE.capture("m11",game.sim)
	slot.version = version
	_write_slot(slot)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m11" and game.sim.work_tempo == profile)
	assert(game.sim.workers[active].target == gate and game.sim.workers[active].progress == progress)
	assert(game.sim._dig_duration(game.sim.workers[active]) == duration)
	game.sim.advance(duration * (1.0 - progress) + 0.1)
	assert(game.sim.cells[gate] == "floor", "continued drill opens the same passage")
	game.hud.menu_requested.emit()

func _write_slot(slot: Dictionary) -> void:
	var file=FileAccess.open(SAVE.SLOT,FileAccess.WRITE)
	var bytes=var_to_bytes(slot)
	file.store_buffer(SAVE.MAGIC.to_ascii_buffer())
	file.store_buffer(SAVE._digest(bytes))
	file.store_buffer(bytes)
	file.close()
