extends SceneTree

const GAME = preload("res://game/main.tscn")
const CAMPAIGN = preload("res://missions/campaign.gd")
const TEMPO = preload("res://game/pc_tempo.gd")

func _initialize() -> void:
	call_deferred("_test_game")

func _test_game() -> void:
	var game = GAME.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	if "finale-replay" in OS.get_cmdline_user_args():
		assert(game.completed.size()==32 and not game.completed.has("m25"))
		_test_finale(game);return
	game.completed.clear()
	if not _expect(CAMPAIGN.catalog([]).size() == 33 and game.menu.visible and not game.world.visible, "main menu and 33 entries"):
		return
	game.menu.mission_selected.emit("m03")
	if not _expect(game.current_id.is_empty(), "locked mission stays locked"):
		return

	game.menu.mission_selected.emit("m01")
	if not _expect(game.world.visible and not game.menu.visible and game.sim.stored_crystal_goal
			and not game.sim.revealed.has(game.sim.base), "opening mission with hidden store and current-stock objective"):
		return

	game.hud.view_requested.emit("shoulder")
	if not _expect(game.world.view_mode == "shoulder", "HUD activates shoulder camera"):
		return
	game.hud.view_requested.emit("eye")
	if not _expect(game.world.view_mode == "eye", "HUD activates eye camera"):
		return
	game.hud.view_requested.emit("radar")
	if not _expect(game.radar.visible, "radar toggle opens local radar"):
		return
	game.radar.focus_requested.emit(Vector2i(3,5))
	if not _expect(game.world.view_mode == "top", "radar re-centers overview"):
		return
	game.hud.view_requested.emit("radar")
	game.hud.time_requested.emit("pause")
	if not _expect(game.paused, "HUD pauses the mine"):
		return
	game.hud.time_requested.emit("pause")
	game.hud.time_requested.emit("faster")
	if not _expect(not game.paused and game.speed == 1.25, "can resume and gently increase game speed"):
		return
	game.hud.time_requested.emit("slower")
	game.world.reset_framing()
	game.world.render(game.sim)
	if not _expect(_pointer(game, Vector2i(4,4)) and game.sim.queued.has(Vector2i(4,4)), "real viewport click marks visible wall"):
		return
	_until(game, 18.0, func(): return game.sim.cells.get(Vector2i(4,4)) in ["floor","rubble"])
	game._update_fog()
	var far_seam := Vector2i(15, 2)
	var remote_branch := Vector2i(17, 10)
	if not _expect(game.sim.revealed.has(game.sim.base) and not game.sim.revealed.has(far_seam), "first break reveals depot, not the next chamber"):
		return
	_dig_all(game)
	if not _expect(game.sim.delivered_crystals == 3 and not game.sim.finished, "depot and start do not contain enough crystals to win"):
		return
	if not _expect(game.sim.revealed.has(Vector2i(11, 2)) and game.sim.cells.get(Vector2i(11, 2)) == "wall", "second soft seam is on the revealed frontier"):
		return
	_order(game, "dig", Vector2i(11, 2))
	_until(game, 30.0, func(): return game.sim.cells.get(Vector2i(11,2)) in ["floor","rubble"])
	game._update_fog()
	if not _expect(game.sim.revealed.has(far_seam) and game.sim.revealed.has(Vector2i(18, 3)) and not game.sim.revealed.has(remote_branch), "second break reveals an entire cave but leaves the optional branch hidden"):
		return
	_dig_all(game)
	if not _win(game, "m01") or not _expect(game.sim.crystals == 5, "Driller Night victory holds exactly five stored crystals"):
		return
	game.hud.menu_requested.emit()
	if not _expect(game.menu.visible and not game.world.visible and CAMPAIGN.entry("m03", game.completed).unlocked, "victory opens both tier-two branches"):
		return

	_start(game, "m02")
	_dig_all(game)
	_order(game, "upgrade", game.sim.base)
	_order(game, "road", Vector2i(1,4))
	_until(game, 55.0, func(): return game.sim.roads.has(Vector2i(1,4)) and game.sim.ore >= 8)
	_order(game, "teleport_pad", Vector2i(1,3))
	_until(game, 55.0, func(): return game.sim.structures.has(Vector2i(1,3)))
	_order(game, "upgrade", Vector2i(1,3))
	_order(game, "power_station", Vector2i(1,2))
	_ticks(game, 1800)
	if not _win(game, "m02"):
		return

	_start(game, "m03")
	var rubble_cell := Vector2i(6,4)
	_order(game, "dig", Vector2i(3,7))
	# The second slide is deliberately late enough to allow a physical brace.
	# This branch orders no brace: both actual layers must still arrive.
	_until(game, 18.0, func(): return game.sim.rubble_depth.get(rubble_cell, 0) >= 2)
	if not _expect(game.sim.cells.get(rubble_cell) == "rubble" and game.sim.rubble_depth.get(rubble_cell, 0) >= 2, "repeat landslides stack one passable pile"):
		return
	_order(game, "dig", rubble_cell)
	_until(game, 28.0, func(): return game.sim.cells.get(rubble_cell) == "floor" and not game.sim.rubble_depth.has(rubble_cell))
	if not _expect(game.sim.cells.get(rubble_cell) == "floor" and not game.sim.rubble_depth.has(rubble_cell), "optional Rubble Trouble clearance removes the actual layers"):
		return
	_start(game, "m03")
	if not _expect(game.sim.stored_crystal_goal and not game.sim.require_landslide_clear, "Rubble Trouble victory uses stock rather than an invented mandatory clear"):
		return
	# The five ordinary veins still suffice without the new optional northern cache.
	for p in [Vector2i(3,7),Vector2i(8,6),Vector2i(8,3),Vector2i(12,3)]:
		_order(game,"dig",p)
	_until(game, 100.0, func(): return game.sim.crystals >= 4)
	if not _expect(game.sim.crystals == 4 and not game.sim.finished and game.sim.rubble_depth.get(rubble_cell,0) >= 2, "four stored with real rubble is not Rubble Trouble victory"):
		return
	_order(game, "dig", Vector2i(13,4))
	if not _win(game, "m03") or not _expect(game.sim.crystals == 5 and game.sim.cells.get(rubble_cell) == "rubble" and not game.sim.reinforced_walls.has(Vector2i(6,3)), "five stored wins without cleanup or reinforcement"):
		return

	_start(game, "m04")
	if not _expect(not game.sim.finished and game.sim.goal == 0, "m04 needs life support and no extra crystal quota"):
		return
	var m04_plant := Vector2i(1,3)
	var m04_air := Vector2i(1,2)
	_order(game, "power_station", m04_plant)
	if not _expect(game.sim.construction_sites.has(m04_plant) and not game.sim.finished, "m04 lays a physical power-station foundation before victory"):
		return
	if not _expect(_until(game,35.0,func(): return game.sim.structures.get(m04_plant,{}).get("powered",false)) and not game.sim.finished, "m04 not done with just the physically supplied power station"):
		return
	_order(game, "support_station", m04_air)
	if not _expect(game.sim.construction_sites.has(m04_air) and not game.sim.finished, "m04 needs actual deliveries to Support, not only paid materials"):
		return
	if not _win(game, "m04") or not _expect(game.sim.delivered_crystals == 0 and game.sim.oxygen_remaining > 45.0, "m04 finishes with powered support alone and a fair air reserve"):
		return

	_start(game, "m06")
	var recovery_depot := Vector2i(2,3)
	var recovery_support := Vector2i(2,2)
	var recovery_barrier := Vector2i(7,3)
	if not _expect(game.hud._objective.text.contains("доставки руды"), "m06 starts with visible resources for specialists rather than pre-awarding training"):
		return
	_order(game, "dig", Vector2i(4,3))
	_until(game, 40.0, func(): return game.sim.cells.get(Vector2i(4,3)) == "floor")
	game._update_fog()
	_order(game, "dynamite", recovery_barrier)
	if not _expect(not game.sim.queued.has(recovery_barrier) and game.sim.blast_count == 0, "m06 refuses to mark a blast without a specialist"):
		return
	if not _expect(_until(game,135.0,func(): return game.sim.ore>=20 and game.sim.crystals>=2 and game.sim.workers.all(func(w): return w.state=="idle")), "m06 can bring all starting materials back to the Store without entering the blocked chamber"):
		return
	_order(game, "upgrade", recovery_depot)
	_order(game, "dig", recovery_depot)
	game.hud._explosives_action.pressed.emit()
	if not _expect(_until(game,30.0,func(): return game.sim.workers.any(func(w): return w.get("explosives_expert",false))), "m06 trains a real specialist at the level-2 Store"):
		return
	_order(game, "dynamite", recovery_barrier)
	var excavator_seen := func() -> bool:
		game._update_fog()
		return game.sim.revealed.has(game.sim.recover_cell)
	if not _expect(_until(game,35.0,excavator_seen) and not game.sim.finished,"m06 exposes the digger without ending the mission"):
		return
	game._sync_structure_inspection()
	if not _expect(game.hud._objective.text.contains("Постройте станцию воздуха"), "m06 discovery reveals the need for a trained operator"):
		return
	_order(game, "support_station", recovery_support)
	if not _expect(_until(game,35.0,func(): return game.sim.structures.get(recovery_support,{}).get("powered",false)), "m06 resources are sufficient for physical construction and a powered Support Station"):
		return
	_order(game, "dig", recovery_support)
	game.hud._transport_action.pressed.emit()
	if not _expect(_until(game,65.0,func(): return game.sim.workers.any(func(w): return w.state == "recovery_return" and w.get("driver",false))),"m06 a trained driver starts returning"):
		return
	game._sync_structure_inspection()
	if not _expect(game.hud._objective.text == "Экскаватор возвращается на базу.", "m06 reflects the actual return trip"):
		return
	if not _win(game, "m06") or not _expect(game.sim.workers.any(func(w): return w.get("recovery_rig",false) and w.get("driver",false) and w.cell == game.sim.base), "m06 returns the actual marked Small Digger to HQ"):
		return
	if not _expect(game.hud._objective.text == "Экскаватор вернулся на базу.", "m06 live text confirms the real mission win"):
		return

	_start(game, "m07")
	_ticks(game, 1700)
	if not _expect(not game.sim.failed and not game.sim.finished
			and game.sim.oxygen_remaining < 0 and game.sim.goal == 0 and game.sim.rescue_goal == 1
			and game.sim.stranded == [Vector2i(22,11)], "m07 has one target and no crystal quota or oxygen limit"):
		return
	_order(game, "dig", Vector2i(5,14))
	_until(game, 70.0, func(): return game.sim.cells.get(Vector2i(5,14)) == "floor")
	game._update_fog()
	if not _expect(game.sim.revealed.has(Vector2i(19,13)) and not game.sim.revealed.has(Vector2i(22,11))
			and game.sim.rescued == 0 and not game.sim.finished, "m07 opening the empty southern gallery does not win"):
		return
	_order(game, "dig", Vector2i(19,13))
	_until(game, 90.0, func(): return game.sim.cells.get(Vector2i(19,13)) == "floor")
	game._update_fog()
	if not _expect(game.sim.revealed.has(Vector2i(19,10)) and not game.sim.finished, "the surveyed parked Hover Scout is not the lost miner"):
		return
	_order(game, "dig", Vector2i(20,10))
	if not _win(game, "m07") or not _expect(game.sim.rescued == 1 and game.sim.water_rescued == 0
			and game.sim.delivered_crystals == 0, "m07 completes by finding the single miner on a fully dry route"):
		return

	_start(game, "t01")
	game.hud.priority_requested.emit("toggle_auto_collect")
	if not _expect(not game.sim.auto_collect, "HUD turns off auto-collection"):
		return
	_order(game, "dig", Vector2i(4,1))
	_until(game, 25.0, func(): return game.sim.piles.has(Vector2i(4,1)))
	game.loose_resources.render(game.sim)
	if not _expect(game.sim.piles.has(Vector2i(4,1)) and game.sim.delivered_crystals == 0 and game.loose_resources._nodes.has(Vector2i(4,1)), "dig leaves physically visible crystal without auto-haul"):
		return
	_order(game, "collect", Vector2i(4,1))
	_until(game, 35.0, func(): return game.sim.delivered_crystals >= 1)
	if not _expect(game.sim.delivered_crystals == 1 and not game.sim.finished, "hauling alone does not complete movement lesson"):
		return
	game.sim.request_move(0, Vector2i(6,2))
	if not _expect(game.sim.workers[0].state == "direct_move" and not game.sim.move_goal_reached, "movement goal completes on arrival rather than order"):
		return
	if not _win(game, "t01"):
		return

	_start(game, "t02")
	var lesson_wall := Vector2i(4,2)
	_order(game, "dig", lesson_wall)
	_ticks(game, 90)
	if not _expect(game.sim.cells[lesson_wall] == "wall" and not game.sim.workers[0].get("tools", []).has("drill"), "strict lesson cannot dig bare-handed"):
		return
	game.sim.request_tool(0, "drill")
	if not _expect(game.sim.workers[0].state == "fetching_tool" and not game.sim.workers[0].get("tools", []).has("drill"), "the drill is not granted before the miner arrives at the store"):
		return
	_until(game, 22.0, func(): return game.sim.workers[0].get("tools", []).has("drill"))
	if not _expect(game.sim.workers[0].get("tools", []).has("drill"), "miner physically collected the drill"):
		return
	if game.sim.cells[lesson_wall] == "wall" and not game.sim.queued.has(lesson_wall):
		_order(game, "dig", lesson_wall)
	_until(game, 30.0, func(): return game.sim.cells[lesson_wall] == "rubble")
	if not _expect(game.sim.cells[lesson_wall] == "rubble", "the passage opens and leaves a shovel job"):
		return
	game.sim.request_tool(0, "shovel")
	_until(game, 22.0, func(): return game.sim.workers[0].get("tools", []).has("shovel"))
	_order(game, "dig", lesson_wall)
	_until(game, 30.0, func(): return game.sim.cells[lesson_wall] != "rubble")
	if not _expect(game.sim.cells[lesson_wall] != "rubble", "learner fetched a shovel and cleared the spoil"):
		return
	game.sim.request_tool(0, "hammer")
	_until(game, 22.0, func(): return game.sim.workers[0].get("tools", []).has("hammer"))
	_order(game, "reinforce", Vector2i(3,3))
	_until(game, 30.0, func(): return game.sim.reinforced_walls.has(Vector2i(3,3)))
	if not _expect(game.sim.reinforced_walls.has(Vector2i(3,3)), "learner fetched a hammer and reinforced a practice wall"):
		return
	_dig_all(game)
	if not _win(game, "t02"):
		return

	_start(game, "t05")
	_order(game, "upgrade", game.sim.base)
	_order(game, "dig", game.sim.base)
	game.hud.explosives_training_requested.emit()
	_ticks(game,120)
	if not _expect(game.sim.workers.any(func(w): return w.get("explosives_expert",false)), "t05 physically trains a specialist at the upgraded Tool Store"):
		return
	_order(game, "dynamite", Vector2i(4,2))
	_dig_all(game)
	if not _win(game, "t05"):
		return

	_start(game, "t03")
	var lesson_pad := Vector2i(4,3)
	_order(game, "upgrade", game.sim.base)
	_order(game, "road", Vector2i(3,3))
	_until(game, 30.0, func(): return game.sim.roads.has(Vector2i(3,3)))
	_order(game, "teleport_pad", lesson_pad)
	_until(game, 45.0, func(): return game.sim.structures.has(lesson_pad))
	if not _expect(game.sim.structures.has(lesson_pad) and not game.sim.structures[lesson_pad].powered and not game.sim.finished,
			"t03 first builds an unpowered teleport pad through actual supply deliveries"):
		return
	_order(game, "upgrade", lesson_pad)
	var lesson_plant := Vector2i(5,3)
	_order(game, "power_station", lesson_plant)
	if not _expect(_until(game, 220.0, func(): return game.sim.structures.get(lesson_plant,{}).get("powered",false))
			and not game.sim.finished, "t03 final upgrade remains after connecting the plant"):
		return
	_order(game, "upgrade", lesson_plant)
	if not _win(game, "t03"):
		return

	_start(game, "t07")
	var lesson=CAMPAIGN.DrillRelay
	_order(game,"dig",lesson.CLASSIC_HAND_FACE)
	if not _expect(_until(game,30.,func():
		game._update_fog()
		return game.sim.cells[lesson.CLASSIC_HAND_FACE]=="floor" and game.sim.revealed.has(lesson.CLASSIC_DIGGER)
	),"t07 first dirt wall is actually drilled by hand"):
		return
	var drills:Array=[lesson.CLASSIC_DIGGER,lesson.CLASSIC_GRINDER,lesson.CLASSIC_CRUSHER]
	for i in 3:
		if i>0:
			game.world.vehicle_pressed.emit(0)
			game.hud.vehicle_dismount_requested.emit()
		game.world.miner_pressed.emit(0)
		game.world.parked_vehicle_pressed.emit(drills[i])
		game.hud.parked_board_requested.emit()
		if not _expect(_until(game,30.,func():return game.sim.workers[0].vehicle==lesson.VEHICLES[i]),"t07 mount actual vehicle %s"%lesson.VEHICLES[i]):
			return
		var face:Vector2i=lesson.CLASSIC_FACES[i]
		_order(game,"dig",face)
		if not _expect(_until(game,40.,func():
			game._update_fog()
			return game.sim.cells[face]=="floor"
		),"t07 actual vehicle drill %s"%lesson.VEHICLES[i]):
			return
	game.world.vehicle_pressed.emit(0)
	game.world.ground_command.emit(lesson.CLASSIC_EXIT)
	if not _expect(_until(game,25.,func():return game.sim.workers[0].cell==lesson.CLASSIC_EXIT and game.sim.workers[0].state=="idle"),"t07 chrome exit bay"):
		return
	game.world.vehicle_pressed.emit(0)
	game.hud.vehicle_dismount_requested.emit()
	game._update_fog()
	_order(game,"collect",lesson.CLASSIC_CRYSTAL)
	if not _win(game, "t07"):
		return
	for entry in [
		["m05",[Vector2i(4,8),Vector2i(8,7),Vector2i(12,5),Vector2i(15,12),Vector2i(11,3),Vector2i(12,8),Vector2i(13,12),Vector2i(20,12),Vector2i(17,13)]],
		["m08",[]],
		["m09",[Vector2i(8,13),Vector2i(17,14)]],
	]:
		_start(game, entry[0])
		if entry[0] == "m05":
			_ticks(game, 450)
			if not _expect(game.sim.cells[Vector2i(6,6)] == "hard_rock" and game.sim.rubble_depth.get(Vector2i(5,6), 0) >= 2
					and game.sim.delivered_crystals == 0 and not game.sim.require_landslide_clear,
					"repeat hard-rock avalanches occur before any deliveries and do not gate victory"):
				return
		if entry[0] == "m08":
			# Send two people to known opposing faces at once. The last shelter
			# is reachable from the southern opening; the far wall is optional.
			var last_gate := Vector2i(15,13)
			for known in [Vector2i(7,4),Vector2i(7,12)]:
				_order(game, "dig", known)
			var gate_seen := func() -> bool:
				game._update_fog()
				return game.sim.revealed.has(last_gate)
			if not _expect(_until(game,32.0,gate_seen),"Breathless reveals the last rescue route in time"):
				return
			_order(game, "dig", last_gate)
			if not _expect(_until(game,24.0,func(): return game.sim.finished) and game.sim.rescued == 3 and game.sim.oxygen_remaining > 40.0,
					"Breathless rescues all three with meaningful original air reserve"):
				return
		if entry[0] == "m09":
			var unstable := Vector2i(8,12)
			var remote := Vector2i(17,9)
			_ticks(game, 47)
			if not _expect(game.sim.collapse_sources[unstable].warning and not game.sim.collapse_sources[remote].warning
					and game.sim.cells.get(Vector2i(7,13)) == "floor" and not game.sim.revealed.has(game.sim.recover_cell),
					"Frozen Frenzy warns locally while the hidden Transport and second slope stay unrevealed"):
				return
			_ticks(game, 111)
			if not _expect(game.sim.rubble_depth.get(Vector2i(7,13),0) >= 2 and not game.sim.finished,
					"Frozen Frenzy repeats landslides on the main route"):
				return
		for cell in entry[1]:
			if entry[0] == "m05":
				var visible := func() -> bool:
					game._update_fog()
					return game.sim.revealed.has(cell)
				if not _expect(_until(game,70.0,visible),"m05 excavation target becomes visible before the player can order it: %s" % str(cell)):
					return
			_order(game, "dig", cell)
			if entry[0] == "m05":
				if not _expect(game.sim.queued.has(cell)
					and _until(game,70.0,func(): return not game.sim.queued.has(cell))
					and game.sim.cells.get(cell) in ["floor","rubble"],
					"m05 assigned tile really gets excavated: %s" % str(cell)):
					return
				game._update_fog()
			elif entry[0] == "m09" and cell == Vector2i(8,13):
				var s = game.sim
				var next_gate := Vector2i(17,14)
				var active_hazards := func() -> bool:
					game._update_fog()
					return s.revealed.has(next_gate) and s.rubble_depth.get(Vector2i(16,9),0) >= 1 \
						and s.monsters.any(func(m): return m.kind == "ice" and m.cell != m.den)
				if not _expect(_until(game,35.0,active_hazards) and not s.finished and not s.recovered_vehicle
						and not s.revealed.has(s.recover_cell),
						"entering Frozen Frenzy's second chamber exposes another slope and an active Ice Monster, not the Transport"):
					return
			elif entry[0] == "m09":
				if not _expect(game.sim.queued.has(cell), "Frozen Frenzy assigns the second gate only after its reveal"):
					return
				var transport_seen := func() -> bool:
					game._update_fog()
					return game.sim.revealed.has(game.sim.recover_cell)
				if not _expect(_until(game,32.0,transport_seen) and not game.sim.finished,
						"Frozen Frenzy discovery is not recovery"):
					return
			else:
				_ticks(game, 170)
				game._update_fog()
		if not _win(game, entry[0]):
			return
		if entry[0] == "m05" and not _expect(game.sim.rubble_depth.get(Vector2i(5,6),0) >= 2
				and not game.sim.reinforced_walls.has(Vector2i(6,6)), "unworked side rubble does not prevent mission victory"):
			return
		if entry[0] == "m09" and not _expect(game.sim.recovered_vehicle and game.sim.monsters_repelled == 0
				and game.sim.rubble_depth.get(Vector2i(7,13),0) >= 2 and game.sim.rubble_depth.get(Vector2i(16,9),0) >= 2
				and game.sim.oxygen_remaining > 35.0, "Frozen Frenzy keeps both rockfalls, no mandatory fight, and a useful air reserve"):
			return

	_start(game, "t08")
	var fence := Vector2i(5,7)
	_order(game, "energy_fence", fence)
	if not _expect(not game.sim.structures.has(fence), "defense cannot build an unpowered fence"):
		return
	_order(game, "road", Vector2i(4,7))
	_order(game, "power_station", Vector2i(4,6))
	game.hud._tools["energy_fence"][0].pressed.emit()
	game.world.tile_pressed.emit(fence)
	if not _expect(game.sim.structures.get(fence, {}).get("powered", false) and not game.sim.finished,
			"fence construction alone does not win the defense lesson"):
		return
	_ticks(game, 250)
	if not _expect(not game.sim.finished and game.sim.monsters.any(func(m): return m.state == "roaming"),
			"rock monster physically moves toward the powered base"):
		return
	game.world.render(game.sim)
	if not _expect(game.world._monster_models.has(0) and game.world._monster_models[0].visible,
			"active monster has a visible model in the game view"):
		return
	if not _win(game, "t08") or not _expect(game.sim.monsters_repelled == 1, "retreat after powered fence contact counts once"):
		return
	if not _expect(not game.world._monster_models.has(0), "model disappears when the creature reenters the den"):
		return

	var m11_west: Array[Vector2i] = [
		Vector2i(2,6), Vector2i(4,6), Vector2i(6,6), Vector2i(5,7), Vector2i(6,8), Vector2i(5,9),
		Vector2i(3,3), Vector2i(5,3), Vector2i(7,3), Vector2i(7,5), Vector2i(8,5), Vector2i(8,7),
	]
	var m11_hard := CAMPAIGN.WATER_LOT_HARD_FACES
	_start(game, "m11")
	if not _expect(game.sim.stored_crystal_goal and game.sim.crystals == 0 and game.sim.water_rescue_goal == 0 and game.sim.strict_explosives_training, "Water Lot Of Fun counts stock without a rescue quota"):
		return
	_order(game, "upgrade", game.sim.base)
	_order(game, "dig", game.sim.base)
	game.hud.explosives_training_requested.emit()
	if not _expect(_until(game, 20.0, func(): return game.sim.workers.any(func(w): return w.get("explosives_expert",false))) and game.sim.ore == 10, "M11 Store II pays ore and qualifies one real starter"):
		return
	_order(game, "dig", Vector2i(6,4))
	if not _expect(_until(game, 25.0, func(): return game.sim.cells.get(Vector2i(6,4)) in ["floor","rubble"]), "ordinary ore exposes the remaining hard faces"):
		return
	game._update_fog()
	for p in m11_hard:
		_order(game, "dynamite", p)
	for p in m11_west:
		_order(game, "dig", p)
	if not _expect(_until(game, 105.0, func(): return game.sim.blast_count == 4 and game.sim.crystals == 12), "all four local hard pockets physically open; twelve ordinary receipts"):
		return
	game._update_fog()
	for p in m11_hard.slice(0,2):
		_order(game, "dig", p+Vector2i.UP)
	_until(game, 35.0, func(): return game.sim.crystals == 14)
	if not _expect(game.sim.crystals == 14 and not game.sim.finished and not game.sim.revealed.has(Vector2i(12,4)), "14 on starting bank is not a victory"):
		return
	_order(game, "dig", m11_hard[2]+Vector2i.UP)
	if not _win(game, "m11"):
		return
	if not _expect(game.sim.crystals == 15 and game.sim.delivered_crystals == 15 and game.sim.blast_count == 4 and game.sim.water_rescued == 0 and game.sim.stranded.has(Vector2i(10,9)) and not game.sim.revealed.has(Vector2i(12,4)), "15 on starting bank wins without boat, rescue or east-bank excavation"):
		return
	for entry in [
		["m10", [Vector2i(8,7),Vector2i(13,8),Vector2i(17,5),Vector2i(17,13),Vector2i(22,13),Vector2i(23,13)]],
		["m11", [Vector2i(10,3),Vector2i(11,3),Vector2i(19,4)]],
	]:
		_start(game, entry[0])
		if entry[0] == "m10":
			var inlet := Vector2i(5,9)
			var protected := Vector2i(4,9)
			var store := Vector2i(25,14)
			if not _expect(game.sim.hq_cell == store and game.sim.structures[store].kind == "tool_store"
					and not game.sim.revealed.has(store) and not game.world.buildings.has(store)
					and game.sim.stranded.is_empty() and game.sim.stored_crystal_goal,
					"Erode Works has a physical hidden Tool Store, not a stand-in rescue"):
				return
			_order(game, "road", protected)
			_order(game, "dig", Vector2i(8,7))
			_ticks(game, 50)
			if not _expect(game.sim.erosion_cracks.has(inlet) and game.sim.cells.get(inlet) == "floor", "erosion warns before the flow spreads"):
				return
			_ticks(game, 185)
			if not _expect(game.sim.cells.get(inlet) == "lava" and game.sim.roads.get(protected, false), "powered path buys time but neighboring floor erodes"):
				return
			_ticks(game, 108)
			game._update_fog()
			if not _expect(game.sim.cells.get(protected) == "lava" and not game.sim.roads.has(protected), "eroded road burns and safe route remains playable"):
				return
		elif entry[0] == "m11":
			for p in m11_west.slice(0,6):
				_order(game, "dig", p)
			_until(game, 70.0, func(): return game.sim.crystals == 6)
			if not _expect(game.sim.crystals == 6 and not game.sim.finished, "western crystals fund the optional ferry route"):
				return
			_order(game, "power_station", Vector2i(2,8))
			_order(game, "support_station", Vector2i(2,7))
			var dock := Vector2i(3,10)
			_order(game, "teleport_pad", Vector2i(2,9))
			_order(game, "road", Vector2i(2,10))
			_ticks(game, 100)
			if not _expect(game.sim.water_rescued == 0, "ground crew cannot rescue across the river"):
				return
			if not _expect(game.hud._mode_selectable("docks") and game.hud._mode_selectable("vehicle_rider"), "water mission exposes boat controls"):
				return
			game.hud._tools["docks"][0].pressed.emit()
			game.world.tile_pressed.emit(dock)
			_ticks(game, 50)
			var before_rider: int = game.sim.crystals
			game.hud._tools["vehicle_rider"][0].pressed.emit()
			game.world.tile_pressed.emit(dock)
			if not _expect(game.sim.crystals == before_rider and game.sim.message.contains("моряк"), "untrained crew cannot order a boat"):
				return
			_order(game, "dig", dock)
			game.hud.transport_training_requested.emit()
			_ticks(game, 130)
			game.world.render(game.sim)
			if not _expect(game.world.miners.any(func(m): return m.has_node("QualificationBadge") and m.get_node("QualificationBadge").visible), "graduated sailor wears the anchor badge in the mine"):
				return
			game.hud._tools["vehicle_rider"][0].pressed.emit()
			game.world.tile_pressed.emit(dock)
			var optional_ferry_marked := false
			for i in 400:
				_ticks(game, 1)
				if not optional_ferry_marked and game.sim.workers.any(func(w): return w.get("ferry_passenger", false)):
					game._sync_structure_inspection()
					optional_ferry_marked = game.hud._objective.text.ends_with("Спасение необязательно")
			game._update_fog()
			if not _expect(optional_ferry_marked, "an actually boarded rescue is identified as optional while the ferry returns"):
				return
			if not _expect(game.sim.workers.any(func(w): return w.vehicle == "rapid_rider" and w.get("sailor",false)) and game.sim.water_rescued == 1 and not game.sim.finished, "Rapid Rider rescues the optional miner without ending extraction"):
				return
			for p in m11_west.slice(6):
				_order(game, "dig", p)
			_until(game, 100.0, func(): return game.sim.crystals == 6 and game.sim.delivered_crystals == 12)
			if not _expect(game.sim.delivered_crystals == 12 and game.sim.crystals == 6 and not game.sim.finished, "spent crystals do not satisfy the stored-stock objective"):
				return
			game.hud.save_requested.emit()
			game.hud.menu_requested.emit()
			game.menu.continue_requested.emit()
			if not _expect(game.current_id == "m11" and game.sim.stored_crystal_goal and game.sim.crystals == 6 and game.sim.water_rescued == 1 and not game.sim.finished,
					"Continue preserves stored quota and optional rescue across native save"):
				return
			if not _expect(game.hud._objective.text == "На складе: 6/15 крист. · Доп. спасение выполнено",
					"live m11 objective excludes spent crystals and recognizes the finished optional rescue after Continue"):
				return
		for cell in entry[1]:
			_order(game, "dig", cell)
			if entry[0] == "m11":
				_until(game, 35.0, func(): return not game.sim.queued.has(cell))
				if not _expect(game.sim.cells[cell] == "floor", "m11 actual loose-rock crossing opens"):
					return
			else:
				if not _expect(_until(game, 35.0, func(): return game.sim.cells.get(cell) in ["floor", "rubble"]), "m10 opens the actual permanent route instead of assuming legacy drill time"):
					return
			game._update_fog()
		if entry[0] == "m10":
			_ticks(game, 450)
			game._update_fog()
			if not _expect(game.sim.recovered_hq and game.sim.crystals < 15 and not game.sim.finished,
					"finding the safe Tool Store without 15 in stock does not win"):
				return
			game._sync_structure_inspection()
			if not _expect(game.hud._objective.text == "Накопите кристаллы · %d/15 крист." % game.sim.crystals,
					"m10 live objective switches from finding the Tool Store to stocked crystals"):
				return
			game.hud.save_requested.emit()
			game.hud.menu_requested.emit()
			game.menu.continue_requested.emit()
			if not _expect(game.current_id == "m10" and game.sim.recovered_hq and game.sim.stored_crystal_goal
					and game.sim.work_tempo == TEMPO.AUTHORED_DRILLING_ONLY
					and game.sim.structures[game.sim.hq_cell].kind == "tool_store" and not game.sim.finished,
					"Continue preserves the recovered Tool Store without bypassing the reserve goal"):
				return
		if entry[0] == "m11":
			var eastern_seams := [Vector2i(12,4),Vector2i(13,5),Vector2i(16,4),Vector2i(17,3),Vector2i(15,6),Vector2i(21,4)]
			for p in eastern_seams:
				_order(game, "dig", p)
			if not _expect(_until(game, 90.0, func(): return game.sim.crystals == 12 and game.sim.delivered_crystals == 18), "six eastern receipts after spending six crystals"):
				return
			game._update_fog()
			var south_gate := Vector2i(15,7)
			if not _expect(game.sim.revealed.has(south_gate), "real excavation of the northern gem uncovers the south passage"):
				return
			_order(game, "dig", south_gate)
			if not _expect(_until(game, 35.0, func(): return game.sim.cells[south_gate]=="floor"), "real southern gallery passage opens"):
				return
			game._update_fog()
			for p in [Vector2i(14,10),Vector2i(16,11),Vector2i(17,12)]:
				if not _expect(game.sim.revealed.has(p), "southern eastern crystal actually exposed"):
					return
				_order(game, "dig", p)
		else:
			_dig_all(game)
		if not _win(game, entry[0]):
			return
		if entry[0] == "m10" and not _expect(game.sim.recovered_hq and game.sim.crystals >= 15
				and game.sim.rescued == 0 and game.world.buildings.has(game.sim.hq_cell),
				"Erode Works requires stock plus a visit to the abandoned Tool Store"):
			return
		if entry[0] == "m11" and not _expect(game.sim.crystals == 15 and game.sim.delivered_crystals == 21 and game.sim.water_rescued == 1, "east-bank extraction replenishes spent crystals and wins after the optional ferry"):
			return

	_start(game, "t06")
	var training_road := Vector2i(3,7)
	var training_plant := Vector2i(3,6)
	_order(game,"road",training_road)
	if not _expect(_until(game,18.0,func(): return game.sim.roads.get(training_road,false)),"t06 actual powered road before plant"):
		return
	_order(game,"power_station",training_plant)
	if not _expect(_until(game,24.0,func(): return game.sim.structures.get(training_plant,{}).get("powered",false)),"t06 actual powered plant before support station"):
		return
	_order(game,"support_station",Vector2i(3,5))
	if not _expect(_until(game,27.0,func(): return game.sim.finished) and game.sim.oxygen_remaining > 15.0,
			"t06 builds all three objectives with air left under the original timer"):
		return
	if not _win(game, "t06"):
		return
	_start(game, "t04")
	_order(game, "road", Vector2i(1,3))
	_order(game, "power_station", Vector2i(1,2))
	_order(game, "teleport_pad", Vector2i(1,1))
	_order(game, "support_station", Vector2i(2,1))
	var before_truck: int = game.sim.crystals
	_order(game, "vehicle_truck", Vector2i(1,1))
	if not _expect(game.sim.crystals == before_truck and game.sim.message.contains("водител"), "untrained crew cannot order a truck"):
		return
	_order(game, "dig", Vector2i(2,1))
	game.hud.transport_training_requested.emit()
	_ticks(game, 130)
	game.world.render(game.sim)
	if not _expect(game.world.miners.any(func(m): return m.has_node("QualificationBadge") and m.get_node("QualificationBadge").visible), "graduated driver wears the steering-wheel badge in the mine"):
		return
	_order(game, "vehicle_truck", Vector2i(1,1))
	_ticks(game, 140)
	if not _expect(game.sim.workers.any(func(w): return w.vehicle == "small_truck" and w.get("driver",false)), "original truck requisites and qualified boarding"):
		return
	game.hud.priority_requested.emit("prioritize_haul")
	if not _expect(game.sim.job_order[0] == "haul", "HUD promotes hauling"):
		return
	var targets: Array[Vector2i] = [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]
	for c in targets:
		_order(game, "dig", c)
	_ticks(game, 210)
	if not _expect(game.sim.piles.size() >= 3, "excavation leaves several physical resources"):
		return
	game.hud.priority_requested.emit("toggle_auto_collect")
	_until(game,110.0,func():return game.sim.truck_delivered>=2)
	if not _expect(game.sim.truck_delivered>=2 and not game.sim.finished,"truck alone no longer completes original-style lesson"):return
	_until(game,40.0,func():return game.sim.workers.any(func(w):return w.vehicle=="" and w.state=="idle"))
	_order(game,"dig",Vector2i(1,7));game.hud.transport_training_requested.emit()
	if not _until(game,30.0,func():return game.sim.workers.any(func(w):return w.get("sailor",false))):return
	_order(game,"vehicle_rider",Vector2i(1,7))
	if not _until(game,30.0,func():return game.sim.workers.any(func(w):return w.vehicle=="rapid_rider")):return
	var lesson_boat:int=game.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider")
	game._process(0.0);game.hud.select_mode("dig");game.world.vehicle_pressed.emit(lesson_boat)
	game.world.ground_command.emit(Vector2i(4,9))
	if not _until(game,30.0,func():return game.sim.vehicle_lesson().water):return
	_until(game,40.0,func():return game.sim.workers.any(func(w):return w.vehicle=="" and w.state=="idle"))
	_order(game,"dig",Vector2i(1,1));game.hud.transport_training_requested.emit()
	if not _until(game,30.0,func():return game.sim.workers.any(func(w):return w.get("pilot",false))):return
	var lesson_pilot:int=game.sim.workers.find_custom(func(w):return w.get("pilot",false) and w.vehicle=="")
	game._process(0.0);game.hud.select_mode("dig");game.world.miner_pressed.emit(lesson_pilot)
	game.world.parked_vehicle_pressed.emit(Vector2i(13,3));game.hud._parking_action.pressed.emit()
	if not _until(game,40.0,func():return game.sim.workers[lesson_pilot].vehicle=="tunnel_scout"):return
	game._process(0.0);game.hud.select_mode("dig");game.world.vehicle_pressed.emit(lesson_pilot)
	game.world.ground_command.emit(Vector2i(15,3))
	if not _win(game, "t04"):
		return

	_start(game, "m12")
	if not _expect(game.sim.stored_crystal_goal and game.sim.crystals == 4 and game.sim.rescue_goal == 0, "Water Works checks stock without a rescue quota"):
		return
	_order(game, "power_station", Vector2i(2,8))
	game._sync_structure_inspection()
	if not _expect(game.hud._objective.text == "На складе: 3/20 крист. · Расходы уменьшают запас",
			"m12 live objective reacts to a real crystal expense without revealing the hidden rescue"):
		return
	for p in [Vector2i(10,4),Vector2i(11,4)]:
		_order(game, "dig", p)
		_until(game, 35.0, func(): return game.sim.cells[p] == "floor")
		game._update_fog()
		if not _expect(game.sim.cells[p] == "floor", "m12 opens the true loose-rock causeway before mining"):
			return
	var m12_first := [
		Vector2i(6,3),Vector2i(7,4),Vector2i(5,5),Vector2i(9,6),Vector2i(6,7),Vector2i(8,8),
		Vector2i(13,3),Vector2i(16,3),Vector2i(15,4),Vector2i(12,5),Vector2i(14,6),
		Vector2i(16,7),Vector2i(13,8),Vector2i(16,8),Vector2i(16,10),Vector2i(13,11),
	]
	for p in m12_first:
		_order(game, "dig", p)
	_until(game, 120.0, func(): return game.sim.delivered_crystals == 16)
	game._update_fog()
	if not _expect(game.sim.delivered_crystals == 16 and game.sim.crystals == 19 and not game.sim.finished and not game.sim.revealed.has(Vector2i(23,14)), "19 in Water Works is not a win and the rescue cavern stays closed"):
		return
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	if not _expect(game.hud._objective.text == "На складе: 19/20 крист. · Расходы уменьшают запас",
			"m12 Continue preserves the displayed shortfall without surfacing the optional rescue"):
		return
	_order(game,"dig",Vector2i(14,14))
	if not _win(game, "m12") or not _expect(game.sim.crystals == 20 and game.sim.delivered_crystals == 17 and game.sim.rescued == 0 and not game.sim.revealed.has(Vector2i(23,14)), "20 stored wins Water Works without opening the optional rescue cavern"):
		return

	for entry in [
		["m13",[["power_station",2,8],["support_station",2,7],["energy_fence",2,9],["dig",10,7],["dynamite",19,5]]],
		["m14",[["dig",10,7],["dig",19,6]]],
	]:
		_start(game, entry[0])
		if entry[0] == "m14":
			var wave_tip := Vector2i(2,8)
			var old_exit := Vector2i(2,10)
			var rally := Vector2i(7,7)
			if not _expect(game.sim.workers.size() == 5 and game.sim.stored_crystal_goal and game.sim.revealed.has(wave_tip)
					and not game.sim.revealed.has(game.sim.base) and game.sim._route(game.sim.workers[0].cell,rally,false) != null,
					"Don't Panic starts with five marooned miners and a usable escape route"):
				return
			for i in game.sim.workers.size():
				game.world.miner_pressed.emit(i)
				game.world.ground_command.emit(rally)
			_ticks(game, 24)
			if not _expect(game.sim.erosion_cracks.has(wave_tip) and game.sim.cells.get(wave_tip) == "floor", "the escape route warns before lava spreads"):
				return
			_ticks(game, 163)
			if not _expect(game.sim.cells.get(old_exit) == "lava" and game.sim._route(Vector2i(2,11),rally,false) == null
					and game.sim.workers.all(func(w): return w.cell == rally),
					"the crew escaped while lava cut off the formerly usable west passage"):
				return
		for order in entry[1]:
			var tile := Vector2i(order[1],order[2])
			_order(game, order[0], tile)
			if entry[0] == "m13" and order[0] in ["dig", "dynamite"]:
				_until(game, 35.0, func(): return game.sim.cells[tile] in ["floor", "rubble"])
				if not _expect(game.sim.cells[tile] in ["floor", "rubble"], "Rock Hard physically opens the north gate and explosive outer wall"):
					return
			else:
				_ticks(game, 220)
			game._update_fog()
		if entry[0] == "m14":
			if not _expect(game.sim.revealed.has(game.sim.base) and game.sim._route(game.sim.workers[0].cell,game.sim.base,false) != null and game.sim.resource_priority.passage_lava==1 and game.sim.monsters.size()==1,
					"Don't Panic exposes the base without activating the second wave by sight alone"):return
			game.world.miner_pressed.emit(0)
			game.world.ground_command.emit(Vector2i(19,6))
			_until(game,35.,func():return game.sim.resource_priority.passage_lava==2 and game.sim.monsters.any(func(m):return m.kind=="lava" and m.state in ["roaming","retreating"] and m.cell!=m.den))
			if not _expect(game.sim.monsters.size()==2 and game.sim.resource_priority.passage_lava==2 and game.sim.monsters.any(func(m):return m.state in ["roaming","retreating"] and m.cell!=m.den),
					"Don't Panic physically crossing the second divide activates two actual lava threats"):return
		if entry[0] == "m14":
			game._process(0.0)
			if not _expect(game.hud._objective.text.begins_with("На складе 0/20"), "Don't Panic changes from evacuation to actual stock after discovering HQ"):
				return
		_dig_all(game)
		if not _win(game, entry[0]):
			return
		if entry[0] == "m14" and not _expect(game.sim.crystals == 20 and game.sim.monsters_repelled == 0 and game.sim.rescued == 0,
				"Don't Panic uses 20 stored crystals without mandatory defense or rescue"):
			return
		if entry[0] == "m13" and not _expect(game.sim.monsters_repelled == 1, "Rock Hard defense works in the campaign"):
			return

	_start(game, "m14")
	_ticks(game, 187)
	if not _expect(game.sim.cells.get(Vector2i(2,10)) == "lava"
			and game.sim._route(game.sim.workers[0].cell, Vector2i(7,7), false) == null,
			"Don't Panic late escape: lava blocks the old passage"):
		return
	for gate in [Vector2i(4,12), Vector2i(10,13), Vector2i(19,13)]:
		_order(game, "dig", gate)
		_ticks(game, 210 if gate.x == 19 else 125)
		game._update_fog()
	if not _expect(game.sim.revealed.has(game.sim.base) and game.sim._route(game.sim.workers[0].cell, game.sim.base, false) != null,
			"the southern route reaches HQ after the initial passage floods"):
		return
	_dig_all(game)
	if not _win(game, "m14") or not _expect(game.sim.crystals == 20 and game.sim.monsters_repelled == 0,
			"the late southern route wins without mandatory combat"):
		return

	_start(game, "m15")
	if not _expect(game.sim.goal == 25 and game.sim.stored_crystal_goal and game.sim.oxygen_remaining > 0 and
			game.sim.monsters.any(func(m): return m.kind == "ice"), "Ice Spy has air limit, ice monster and 25-crystal goal"):
		return
	for order in [["power_station",2,7],["support_station",2,6],["road",4,7],["road",5,7],["energy_fence",6,7],["dig",4,6]]:
		_order(game, order[0], Vector2i(order[1],order[2]))
	_ticks(game, 260)
	if not _expect(game.sim.cells.get(Vector2i(9,7)) == "rubble", "Ice Spy delivery triggers the central landslide"):
		return
	for cell in [Vector2i(9,7),Vector2i(17,4)]:
		_order(game, "dig", cell)
		_until(game, 35.0, func(): return not game.sim.queued.has(cell))
		game._update_fog()
	if not _expect(game.sim.cells[Vector2i(17,4)] in ["floor","rubble"], "Ice Spy opens the physical eastern passage"):
		return
	# Keep issuing orders to newly surveyed deposits during paced drilling.
	_dig_all(game, 24)
	if not _win(game, "m15") or not _expect(game.sim.crystals == 25, "Ice Spy victory is 25 on hand"):
		return

	_start(game, "m16")
	if not _expect(game.sim.workers.size() == 6 and game.sim.stored_crystal_goal and game.sim.oxygen_remaining < 0 and
			game.sim.workers.filter(func(w): return game.sim._route(w.cell,game.sim.base,false) == null).size() == 3,
			"Split Down The Middle starts with two unconnected groups of three"):
		return
	var remote_seam := Vector2i(15,4)
	_order(game, "dig", remote_seam)
	_ticks(game, 180)
	if not _expect(game.sim.piles.has(remote_seam) and game.sim.delivered_crystals == 0,
			"isolated crew can excavate but cannot deliver through solid rock"):
		return
	var m16_plant := Vector2i(2,8)
	_order(game, "power_station", m16_plant)
	_order(game, "dig", m16_plant)
	var stock_before_fuel: int = game.sim.crystals
	game.hud.energy_requested.emit()
	_ticks(game, 450)
	if not _expect(game.sim.crystals == stock_before_fuel - 1 and game.sim.discharged_crystals == 1
			and game.sim.delivered_crystals == 0, "native fueling genuinely spends a stored crystal and returns it discharged"):
		return
	_order(game, "dig", Vector2i(13,8))
	_ticks(game, 180)
	game._update_fog()
	if not _expect(game.sim.workers.all(func(w): return game.sim._route(w.cell,game.sim.base,false) != null),
			"breaching the divider joins the two working crews"):
		return
	for wave in range(8):
		for seam in game.sim.cells:
			if game.sim.cells[seam] == "crystal" and not game.sim.queued.has(seam):
				_order(game, "dig", seam)
		for step in range(320):
			_ticks(game, 1)
			if game.sim.crystals >= 24:
				break
		game._update_fog()
		if game.sim.crystals >= 24:
			break
	game._process(0.0)
	if not _expect(game.sim.crystals == 24 and not game.sim.finished and not game.hud._victory.visible,
			"after expending a real battery, 24 stored does not finish Split Down The Middle"):
		return
	if not _win(game, "m16") or not _expect(game.sim.crystals == 25 and game.sim.delivered_crystals == 20,
			"25 actually stored finishes regardless of the cumulative delivery counter"):
		return
	_start(game, "m17")
	if not _expect(game.sim.goal == 30 and game.sim.oxygen_remaining > 0 and game.sim.stored_crystal_goal
			and game.sim.monsters.is_empty(), "Lava Laughter starts with no timed monster or slug"):
		return
	if not _expect(game.hud._mode_selectable("energy_fence"), "defenses are available before the first ambush"):
		return
	for order in [["power_station",3,7],["energy_fence",4,8]]:
		_order(game, order[0], Vector2i(order[1],order[2]))
	for p in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2)]:
		_order(game, "dig", p)
	_ticks(game, 500)
	if not _expect(game.sim.crystals == 9 and game.sim.monsters.is_empty(),
			"elapsed time alone cannot trigger the first stock ambush"):
		return
	_order(game, "dig", Vector2i(10,2))
	for i in range(400):
		_ticks(game, 1)
		if not game.sim.monsters.is_empty():
			break
	if not _expect(game.sim.crystals == 10 and game.sim.monsters.size() == 1
			and game.sim.monsters[0].kind == "lava" and game.sim.monsters[0].state == "warning",
			"the tenth stored crystal triggers a real warned Lava Monster"):
		return
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	if not _expect(game.current_id == "m17" and game.sim.monsters.size() == 1
			and game.sim.stock_lava_ambushes[0].triggered and not game.sim.stock_lava_ambushes[1].triggered,
			"Continue preserves the active and dormant waves without duplicate monsters"):
		return
	_order(game, "dig", Vector2i(13,10))
	_ticks(game, 170)
	game._update_fog()
	_dig_all(game)
	if not _win(game, "m17") or not _expect(game.sim.stock_lava_ambushes[1].triggered
			and game.sim.crystals == 30 and game.sim.monsters.all(func(m): return m.kind == "lava"),
			"eastward extraction triggers the second lava wave and advances on current stock"):
		return

	_start(game, "m18")
	var m18_gap := Vector2i(2,8)
	var m18_support := Vector2i(1,6)
	if not _expect(game.sim.rubble_depth.get(m18_gap,0) == 2 and not game.sim.structures[m18_support].powered
			and game.sim.oxygen_remaining > 0, "Oresome has an intact but unpowered life-support station at the starting base"):
		return
	_order(game, "dig", m18_gap)
	_ticks(game,230)
	_order(game, "road", m18_gap)
	if not _expect(game.sim.roads.get(m18_gap,false) and game.sim.structures[m18_support].powered,
			"Oresome reconnects the old base, rather than buying a replacement station"):
		return
	for order in [["energy_fence",2,9],["dig",5,8]]:
		_order(game, order[0], Vector2i(order[1],order[2]))
	_ticks(game, 260)
	if not _expect(game.sim.cells.get(Vector2i(5,10)) == "lava" and game.sim.cells.get(Vector2i(9,7)) == "rubble",
			"Oresome erosion and its scripted cave-in both activate"):
		return
	for cell in [Vector2i(9,7),Vector2i(10,7),Vector2i(21,12)]:
		_order(game, "dig", cell)
		for step in 100:
			if game.sim.cells[cell] == "floor" or (cell != Vector2i(9,7) and game.sim.cells[cell] == "rubble"):
				break
			_ticks(game, 6)
		if not _expect(game.sim.cells[cell] == "floor" or (cell != Vector2i(9,7) and game.sim.cells[cell] == "rubble"),
				"Oresome opens the visible route before queuing the next gate"):
			return
		game._update_fog()
	_dig_all(game)
	if not _win(game, "m18") or not _expect(game.sim.stored_crystal_goal and game.sim.crystals == 35, "Oresome uses 35 in stock, not an ore quota"):
		return

	_start(game, "m19")
	_order(game, "power_station", Vector2i(2,8))
	_order(game, "support_station", Vector2i(2,7))
	_ticks(game, 150)
	if not _expect(game.sim.cells.get(Vector2i(10,8)) == "water" and game.sim.cells.get(Vector2i(20,11)) == "lava" and
			game.sim.cells.get(Vector2i(20,5)) == "wall", "Fire 'n' Water erodes the shortcut but preserves the northern gate"):
		return
	for cell in [Vector2i(10,5),Vector2i(20,5)]:
		_order(game, "dig", cell)
		_until(game, 25.0, func(): return game.sim.cells[cell] != "wall")
		if not _expect(game.sim.cells[cell] != "wall", "Fire n Water opens each visible northern gate"):
			return
		game._update_fog()
	_dig_all(game)
	if not _win(game, "m19") or not _expect(game.sim.stored_crystal_goal and game.sim.crystals == 35, "Fire n Water uses 35 in stock without forcing ferry rescue"):
		return
	_start(game, "m20")
	var scout_start := Vector2i(4,14)
	var park_digger := Vector2i(9,14)
	var hard_ford := Vector2i(14,14)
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
	_order(game, "dig", Vector2i(7,14))
	_until(game, 18.0, func(): return game.sim.cells[Vector2i(7,14)] != "wall")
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
		_order(game, "dig", cell)
		_ticks(game, 220)
		game._update_fog()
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
	_ticks(game, 7)
	var mid_crossing: Vector2 = game.sim.workers[1].pos
	if not _expect(game.sim.workers[1].cell == launch and mid_crossing.distance_to(Vector2(launch)) > .01
			and game.sim.workers[1].carrier_passenger == 0,
			"the loaded carrier is physically moving between launch and destination"):
		return
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	if not _expect(game.current_id == "m20" and game.world.visible and game.sim.workers.size() == 2
			and game.sim.workers[1].pos == mid_crossing and game.sim.workers[1].carrier_passenger == 0,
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
	for p in CAMPAIGN.M20_SHORE_FACES:
		_order(game,"dig",p)
		if not _expect(_until(game,15.,func():return game.sim.cells.get(p) in ["rubble","floor"]),"ferried Small Digger actually opens final shore gallery "+str(p)):return
		game._update_fog()
	if not _win(game, "m20") or not _expect(game.sim.recovered_hq and game.sim.delivered_crystals == 0
			and game.sim.workers[0].cell == game.sim.hq_cell and game.sim.workers[0].vehicle == "small_digger",
			"the ferried Digger physically reaches the hidden HQ without a crystal quota"):
		return

	_start(game, "m20")
	game.world.vehicle_pressed.emit(0)
	game.hud._parking_action.pressed.emit()
	for cell in [Vector2i(7,14),Vector2i(14,4),Vector2i(21,14)]:
		_order(game, "dig", cell)
		if not _expect(_until(game, 22.0, func(): return game.sim.cells[cell] != "wall"), "Run The Gauntlet opens the dry detour in sequence"):
			return
		game._update_fog()
	game.world.miner_pressed.emit(0)
	game.world.ground_command.emit(Vector2i(22,16))
	_ticks(game, 170)
	game._update_fog()
	if not _expect(game.sim.revealed.has(Vector2i(23,17)) and game.sim.cells.get(Vector2i(23,17)) == "wall"
			and not game.sim.finished, "the surveyed south ford is independently accessible but still closed"):
		return
	_order(game, "dig", Vector2i(23,17))
	if not _win(game, "m20") or not _expect(game.sim.recovered_hq and game.sim.workers[0].vehicle.is_empty()
			and game.sim.parked_vehicles.has(park_digger), "the authored dry walking detour remains independent of the Digger"):
		return

	_start(game, "m21")
	var m21_gap := Vector2i(2,8)
	var m21_support := Vector2i(1,8)
	if not _expect(game.sim.rubble_depth.get(m21_gap,0) == 2 and not game.sim.structures[m21_support].powered
			and game.sim.oxygen_remaining > 0, "Air Raiders starts in a partially disconnected HQ with falling oxygen"):
		return
	_order(game, "dig", m21_gap)
	_ticks(game,230)
	_order(game, "road", m21_gap)
	if not _expect(game.sim.roads.get(m21_gap,false) and game.sim.structures[m21_support].powered,
			"restore life support by rebuilding the broken energy path"):
		return
	for order in [["energy_fence",2,7],["dig",5,8]]:
		_order(game, order[0], Vector2i(order[1],order[2]))
	_ticks(game, 195)
	if not _expect(game.sim.cells.get(Vector2i(6,11)) == "lava" and
			game.sim.monsters.any(func(m): return m.kind == "ice"), "Air Raiders starts erosion and an ice encounter"):
		return
	_order(game, "dig", Vector2i(9,6))
	_ticks(game, 200)
	game._update_fog()
	for cell in [Vector2i(10,6),Vector2i(21,12)]:
		_order(game, "dig", cell)
		if not _expect(_until(game, 25.0, func(): return game.sim.cells[cell] != "wall"), "Air Raiders opens each northern route gate before queuing another"):
			return
		game._update_fog()
	_dig_all(game)
	if not _win(game, "m21") or not _expect(game.sim.stored_crystal_goal and game.sim.crystals == 40
			and game.sim.delivered_crystals < 40, "Air Raiders needs 40 on-hand without a Tunnel Scout gate"):
		return

	_start(game, "m22")
	_order(game, "power_station", Vector2i(3,9))
	_order(game, "support_station", Vector2i(2,9))
	_ticks(game, 165)
	if not _expect(game.sim.cells.get(Vector2i(11,12)) == "lava" and
			game.sim.cells.get(Vector2i(22,13)) == "lava", "both southern Lake of Fire crossings erode"):
		return
	for cell in [Vector2i(11,5),Vector2i(22,6)]:
		_order(game, "dig", cell)
		if not _expect(_until(game, 25.0, func(): return game.sim.cells[cell] != "wall"), "Lake of Fire opens the permanent northern route after erosion"):
			return
		game._update_fog()
	for wave in range(12):
		for cell in game.sim.cells:
			if game.sim.cells[cell] in ["crystal","ore"] and not game.sim.queued.has(cell):
				_order(game, "dig", cell)
		for step in range(350):
			_ticks(game, 1)
			if game.sim.crystals >= 39:
				break
		game._update_fog()
		if game.sim.crystals >= 39:
			break
	game._process(0.0)
	if not _expect(game.sim.stored_crystal_goal and game.sim.crystals == 39 and not game.sim.finished
			and not game.hud._victory.visible, "39 held after building life support never wins Lake of Fire"):
		return
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	if not _expect(game.current_id == "m22" and game.sim.stored_crystal_goal and game.sim.crystals == 39
			and not game.sim.finished, "native Continue keeps the held-stock objective at 39"):
		return
	if not _win(game, "m22") or not _expect(game.sim.crystals == 40 and game.sim.delivered_crystals == 39,
			"one more physical deposit wins Lake of Fire at 40 stored and only 39 deliveries"):
		return
	if not _expect(not CAMPAIGN.entry("m25", game.completed).unlocked and
			CAMPAIGN.entry("m23", game.completed).unlocked and CAMPAIGN.entry("m24", game.completed).unlocked,
			"the last campaign tier unlocks before the finale"):
		return
	if not _expect(CAMPAIGN.entry("m25", ["m23"]).unlocked and not CAMPAIGN.entry("m25", ["m24"]).unlocked,
			"the retail Back To Basics route opens Rocky Horror without a second mandatory mission"):
		return
	_start(game, "m23")
	var first_slug_den := Vector2i(2,3)
	if not _expect(game.sim.stored_crystal_goal and game.sim.goal == 45 and game.sim.monster_goal == 0
			and game.sim.oxygen_economy and game.sim.oxygen_capacity==100. and game.sim.revealed.has(first_slug_den)
			and not game.sim.revealed.has(Vector2i(11,9)), "Back To Basics starts with finite crew air, an exposed den and a 45-stock goal without mandatory defense"):
		return
	# Production takes a random seed; this test picks a winning first eligible roll.
	game.sim.stock_slug.rng = 17
	for order in [["power_station",2,8],["energy_fence",2,9],["support_station",1,8]]:
		_order(game, order[0], Vector2i(order[1],order[2]))
	_order(game,"dig",Vector2i(2,10))
	if not _expect(_until(game,30.,func():return game.sim.cells[Vector2i(2,10)]!="wall"),"physically breach the rock den before the defense branch"):return
	game._update_fog()
	_ticks(game, 600)
	for cell in [Vector2i(4,4), Vector2i(6,4), Vector2i(8,4), Vector2i(4,2), Vector2i(8,2)]:
		_order(game, "dig", cell)
		_ticks(game, 240)
		game._update_fog()
	print("M23_TEN_BEFORE_WAVE stock=",game.sim.crystals," actors=",game.sim.monsters.map(func(m):return [m.kind,m.cell,m.state,m.repelled])," power=",game.sim.structures.keys()," rng=",game.sim.stock_slug.rng)
	if not _expect(game.sim.crystals == 10 and not game.sim.finished and game.sim.stock_slug.rng == 17
			and game.sim.monsters.any(func(m): return m.kind == "rock" and m.repelled)
			and not game.sim.monsters.any(func(m): return m.kind == "slug"),
			"actual ten stored crystals and elapsed time never trigger a stock slug; the older Rock Monster threat is live"):
		return
	_order(game, "dig", Vector2i(6,2))
	for step in range(260):
		_ticks(game, 1)
		if game.sim.slug_drains.has(Vector2i(2,8)):
			break
	if not _expect(game.sim.crystals == 11 and not game.sim.finished
			and game.sim.monsters.any(func(m): return m.kind == "slug" and m.den == first_slug_den)
			and not game.sim.structures[Vector2i(2,8)].powered,
			"eleven shipped crystals let a slug emerge from the known den and drain the station"):
		return
	for cell in [Vector2i(10,6), Vector2i(21,12)]:
		_order(game, "dig", cell)
		if not _expect(_until(game, 25.0, func(): return game.sim.cells[cell] != "wall"), "Back To Basics opens each route gate in order"):
			return
		game._update_fog()
	_dig_all(game)
	if not _win(game, "m23") or not _expect(game.sim.crystals == 45 and game.sim.delivered_crystals == 44,
			"back to basics finishes with exactly 45 on-hand, not a cumulative delivery counter"):
		return
	if not _expect(CAMPAIGN.entry("m25",game.completed).unlocked and not game.completed.has("m24"),
			"Rocky Horror is available immediately after Back To Basics"):
		return

	_start(game, "m23")
	game.sim.stock_slug.rng = 17
	for order in [["power_station",2,8],["support_station",1,8]]:
		_order(game,order[0],Vector2i(order[1],order[2]))
	for cell in [Vector2i(10,6), Vector2i(21,12)]:
		_order(game, "dig", cell)
		if not _expect(_until(game, 25.0, func(): return game.sim.cells[cell] != "wall"), "Back To Basics opens each route gate in order"):
			return
		game._update_fog()
	_dig_all(game)
	if not _win(game, "m23") or not _expect(game.sim.crystals == 45 and game.sim.monsters_repelled == 0
			and game.sim.structures.size() == 3 and game.sim.oxygen_remaining>0., "a life-supported route with neither fence nor extermination can still win"):
		return

	_start(game, "m24")
	for order in [["power_station",3,7],["support_station",2,7],["energy_fence",4,8]]:
		_order(game, order[0], Vector2i(order[1],order[2]))
		_ticks(game, 170)
		game._update_fog()
	for cell in [Vector2i(13,10),Vector2i(22,5)]:
		_order(game, "dig", cell)
		if not _expect(_until(game, 25.0, func(): return game.sim.cells[cell] != "wall"), "Hot Stuff opens each playable gate after the lava traps spread"):
			return
		game._update_fog()
	if not _expect(game.sim.cells.get(Vector2i(8,13)) == "lava" and
			game.sim.monsters.any(func(m): return m.kind == "bat"), "Hot Stuff has spreading lava and live bats"):
		return
	# The new optional staged crystal wall is a deliberate lava-cap decision,
	# not an ordinary one-action mineral host. Use the actual haul priority
	# and a replenished short queue of reachable ordinary seams; leave the
	# cap intact on this standard campaign route. The separate native tests
	# exercise all four of its physical outputs and the hazardous alternative.
	if not _mine_hot_stuff_safely(game):
		return
	if not _win(game, "m24") or not _expect(game.sim.stored_crystal_goal and game.sim.crystals == 45
			and game.sim.delivered_crystals < 45, "Hot Stuff needs 45 on-hand without requiring the Loader Dozer"):
		return

	_test_finale(game)

func _test_finale(game)->void:
	_start(game, "m25")
	if not _expect(game.sim.goal == 50 and game.sim.stored_crystal_goal and game.sim.monster_goal == 0
			and game.sim.monsters.size() == 3 and not game.sim.finished,
			"Rocky Horror uses current stock with three threats but no invented boss check"):
		return
	# Let one real raid reach the unattended caches before building an optional defense.
	game.hud.priority_requested.emit("toggle_auto_collect")
	var before_raid: int = game.sim.crystals + _m25_open_crystals(game)
	for step in range(1200):
		_ticks(game, 1)
		if game.sim.crystals + _m25_open_crystals(game) < before_raid:
			break
	if not _expect(game.sim.crystals + _m25_open_crystals(game) == before_raid - 1
			and game.sim.delivered_crystals == 0 and not game.sim.finished,
			"an actual Rock Monster raid reduces the recoverable budget before any defense or hauling"):
		return
	# A retreat window keeps the power chain behind the fence, rather
	# than constructing it beneath a monster already raiding the depot.
	_order(game, "power_station", Vector2i(3,9))
	if not _expect(_until(game,35.0,func():return game.sim.monsters.all(func(m):return m.cell.y<5 and m.pos.y<5.)), "the first real raid retreats north before the new defense is constructed"):return
	for cell in [Vector2i(4,8),Vector2i(4,7),Vector2i(4,6)]:
		_order(game, "road", cell)
	_order(game, "energy_fence", Vector2i(4,5))
	game.hud.priority_requested.emit("toggle_auto_collect")
	# Bank the safer western and middle material before the ground reserve
	# is exposed. Digging every face on both sides at once creates an
	# unattended buffet for the genuine eastern patrol.
	game.hud.priority_requested.emit("prioritize_haul")
	_order(game,"dig",Vector2i(11,14))
	if not _expect(_until(game,35.,func():return game.sim.cells[Vector2i(11,14)] in ["rubble","floor"]),"first open only the central southern corridor"):return
	for wave in 140:
		game._update_fog()
		var choices:Array=game.sim.revealed.keys().filter(func(p):return p.x<23 and game.sim.cells[p] in ["crystal","ore"] and not game.sim.queued.has(p) and game.sim._route(game.sim.base,p,true,false,false,true)!=null)
		choices.sort_custom(func(a,b):return a.distance_squared_to(game.sim.base)<b.distance_squared_to(game.sim.base))
		for p in choices.slice(0,maxi(0,7-game.sim.queued.size())):_order(game,"dig",p)
		_ticks(game,100)
		if game.sim.cells.keys().filter(func(p):return p.x<23 and game.sim.cells[p]=="crystal").is_empty() and game.sim.workers.all(func(w):return w.state=="idle") and game.sim.piles.keys().all(func(p):return p.x>=23):break
	if not _expect(not game.sim.resource_priority.get("finale_cavern_patrol",false) and game.sim.cells[Vector2i(23,7)]=="hard_rock" and game.sim.crystals>=40,"the western stock is real before the remaining cavern opens"):return
	print("M25_WESTERN_STOCK_SECURED ",[game.sim.elapsed_ticks,game.sim.crystals,game.sim.delivered_crystals,game.sim.ore])
	_order(game,"dig",Vector2i(23,14))
	if not _expect(_until(game,35.,func():return game.sim.cells[Vector2i(23,14)] in ["rubble","floor"]),"the remaining soft opening is distinct from the original hard mouth"):return
	game._update_fog()
	# Queue mining through the real HUD, but let one physics boundary lapse at a
	# time so the last crystals remain ordinary deliveries rather than a fixture.
	for wave in range(12):
		for cell in game.sim.cells:
			if game.sim.cells[cell] in ["crystal","ore"] and not game.sim.queued.has(cell):
				_order(game, "dig", cell)
		for step in range(400):
			_ticks(game, 1)
			if game.sim.crystals >= 49:
				break
		game._update_fog()
		if game.sim.crystals >= 49:
			break
	game._process(0.0)
	print("M25_LAST_REAL_LOAD_PENDING ",[game.sim.elapsed_ticks,game.sim.crystals,game.sim.delivered_crystals])
	if not _expect(game.sim.crystals == 49 and not game.sim.finished and not game.hud._victory.visible
			and not game.completed.has("m25"), "49 really held at the depot does not produce the native finale"):
		return
	if not _win(game, "m25") or not _expect(game.hud._victory.visible and game.sim.crystals == 50
			and game.hud._result.text == "На складе 50 кристаллов."
			and game.sim.delivered_crystals < 50, "50 on-hand triggers and is shown in the finale before 50 cumulative deliveries"):
		return
	var ledger:Label=game.hud._ledger;var button:Button=game.hud._ledger_button
	if not _expect(not ledger.visible and button.is_visible_in_tree() and game.hud._report_scene.visible,"compact finale includes optional base ledger"):return
	button.pressed.emit()
	if not _expect(ledger.is_visible_in_tree() and ledger.text.contains("Склад: ЭК 50") and ledger.text.contains("Доставлено добычи: %d ЭК"%game.sim.delivered_crystals) and not ledger.text.contains("Остаток воздуха:") and not ledger.get_global_rect().intersects(game.hud._report_scene.get_global_rect()),"finale has no invented air, separates real cargo receipts and stored stock"):return
	button.pressed.emit()
	var cfg := ConfigFile.new()
	if not _expect(cfg.load(game.SAVE_PATH) == OK and cfg.get_value("campaign", "completed").size() == 33, "all thirty-three wins persisted"):
		return
	game.hud.restart_requested.emit()
	if not _expect(not game.sim.finished and game.sim.delivered_crystals == 0, "restart resets selected mission"):
		return
	print("M25_EARNED_PROFILE_FINALE_OK" if "finale-replay" in OS.get_cmdline_user_args() else "CAMPAIGN_PLAYTHROUGH_OK 33/33")
	quit(0)

func _start(game, id: String) -> void:
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit(id)
	assert(game.current_id == id)

func _win(game, id: String) -> bool:
	var budget := 160.0 if id in ["m10","m11","m12","m13","m14","m15","m16","m17","m18","m19","m20","m21","m22","m23","m24","m25"] else 30.0
	if id in ["m01","m02","m03","m04","m05","m06","m07","t01","t02","t03","t04","t05"]:
		budget = 110.0
	_until(game, budget, func(): return game.sim.finished)
	game._process(0.0)
	print(id, " completed=", game.sim.finished, " delivered=", game.sim.delivered_crystals, " ore=", game.sim.ore, " crystals=", game.sim.crystals, " rescued=", game.sim.rescued, " note=",game.sim.message)
	return _expect(game.sim.finished and game.completed.has(id), "mission victory: " + id)

func _mine_hot_stuff_safely(game) -> bool:
	var cap: Vector2i = game.sim.resource_priority.get("lava_pocket_seam", Vector2i(-1,-1))
	game.hud.priority_requested.emit("prioritize_haul")
	# At most 47 × 90 steps = 211.5 seconds of the same original driver
	# delta, no more than the old four 260-step waves plus 160-second wait.
	for wave in 47:
		if game.sim.finished or game.sim.failed:
			break
		game._update_fog()
		var candidates: Array = []
		for p in game.sim.revealed:
			if p == cap or game.sim.cells.get(p) != "crystal" or game.sim.queued.has(p):
				continue
			if game.sim._route(game.sim.base,p,true,false,false,true) != null:
				candidates.append(p)
		candidates.sort_custom(func(a,b):return a.distance_squared_to(game.sim.base)<b.distance_squared_to(game.sim.base))
		for p in candidates.slice(0,maxi(0,8-game.sim.queued.size())):
			_order(game,"dig",p)
		_ticks(game,90)
	if cap != Vector2i(-1,-1):
		if not _expect(game.sim.staged_seam_remaining(cap)==4 and game.sim.cells[cap]=="crystal" and not game.sim.revealed.has(Vector2i(24,14)), "standard Hot Stuff route leaves the optional hazardous cap intact"):
			return false
	print("M24_SAFE_CAMPAIGN_ROUTE stock=",game.sim.crystals," delivered=",game.sim.delivered_crystals," air=",game.sim.oxygen_remaining," tick=",game.sim.elapsed_ticks)
	return _expect(game.sim.finished and not game.sim.failed, "Hot Stuff safe surveyed mining and haulage completes within the original driver budget")

func _dig_all(game, wave_limit: int = 4) -> void:
	for wave in wave_limit:
		if game.sim.finished or game.sim.failed:
			return
		for cell in game.sim.cells:
			if game.sim.cells[cell] in ["crystal","ore"] and not game.sim.queued.has(cell):
				_order(game, "dig", cell)
		if game.current_id in ["m01","m02","m03","t01","t02","t03"]:
			_until(game, 100.0, func(): return game.sim.queued.is_empty() and game.sim.piles.is_empty() and game.sim.workers.all(func(w): return w.state == "idle"))
		else:
			_ticks(game, 260)
		game._update_fog()

func _until(game, seconds: float, predicate: Callable) -> bool:
	# Same simulation delta as driver; stop as soon as the observed activity occurs.
	for i in ceili(seconds / 0.05):
		if predicate.call() or game.sim.finished or game.sim.failed:
			break
		game.sim.advance(0.05)
	return predicate.call()

func _order(game, action: String, cell: Vector2i) -> void:
	game.hud.select_mode(action)
	game.world.tile_pressed.emit(cell)

func _ticks(game, count: int) -> void:
	for i in count:
		game.sim.advance(0.05)
		if game.sim.finished or game.sim.failed:
			break

func _pointer(game, cell: Vector2i) -> bool:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.world.cam.unproject_position(Vector3(cell.x,0.82,cell.y))
	root.push_input(click, true)
	return game.sim.queued.has(cell)

func _expect(condition: bool, label: String) -> bool:
	if not condition:
		push_error("CAMPAIGN_FAILED: " + label)
		quit(1)
	return condition

func _m25_open_crystals(game) -> int:
	var count := 0
	for pile in game.sim.piles.values():
		count += pile.crystal
	return count
