extends SceneTree
## Capture an actual in-engine frame using the main scene and mission menu.
## Run with a graphical display: --script res://tools/capture_preview.gd -- plan.json output.png

const Game = preload("res://game/main.tscn")
const Campaign = preload("res://missions/campaign.gd")
const MissionSave := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or DisplayServer.get_name() == "headless":
		_fail("Expected a graphical display, a preview plan and an output path.")
		return
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not plan is Dictionary:
		_fail("Could not read the preview plan.")
		return
	var view := str(plan.get("view", "mine"))
	if view == "mine":
		for key in ["mission", "eye", "look"]:
			if not plan.has(key):
				_fail("Missing preview key: " + key)
				return
	var requested_size: Array = plan.get("window_size", [1420, 900])
	root.size = Vector2i(int(requested_size[0]),int(requested_size[1]))
	root.msaa_3d = Viewport.MSAA_4X
	if plan.get("evacuation_confirmation", false):
		root.gui_embed_subwindows = true
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	if plan.has("hud_scale"):
		game.graphics.set_preferences({"hud_scale":str(plan.hud_scale)})
		game._apply_hud_scale()
	if view in ["menu", "graphics", "campaign_lock", "campaign_checkpoints", "campaign_map"]:
		if view == "graphics":
			game.menu.settings_requested.emit()
		if view in ["campaign_lock", "campaign_checkpoints", "campaign_map"]:
			if view == "campaign_checkpoints":
				game.completed = ["m01"]
				game.menu.mission_selected.emit("m01")
				game.set_process(false)
				game.hud.select_mode("dig")
				game.world.tile_pressed.emit(Vector2i(4,4))
				_tick_game(game,6)
				game.hud.save_requested.emit()
				game.hud.menu_requested.emit()
				game.menu.mission_selected.emit("m02")
				game.hud.save_requested.emit()
				game.hud.menu_requested.emit()
				if not MissionSave.read_checkpoint("m01").state.queued.has(Vector2i(4,4)) or MissionSave.read_slot().get("mission_id","") != "m02":
					_fail("The preview could not retain native checkpoints from both missions.")
					return
			else:
				var progress: Array = plan.get("completed", [])
				game.menu.show_campaign(Campaign.catalog(progress), progress)
			if view == "campaign_map":
				game.menu._map()
			else:
				game.menu._list("mission")
			var selected := clampi(int(plan.get("row", 24)), 0, game.menu._rows.size() - 1)
			var row: Button = game.menu._rows[selected]
			row.grab_focus()
			await process_frame
			var scroll := row.get_parent().get_parent() as ScrollContainer
			if scroll != null:
				scroll.ensure_control_visible(row)
		await _save_frame(view, args[1])
		return
	if plan.has("quality"):
		game.graphics.set_preferences({"quality": plan.quality})
		game.graphics.apply(root, game.light_rig)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit(plan.mission)
	if game.current_id != plan.mission or not game.world.visible:
		_fail("Preview mission did not open: " + str(plan.mission))
		return
	game.set_process(false)
	if plan.has("slug_seed") and not game.sim.population_slug.is_empty():
		# Reproducible capture of the live random encounter; ordinary new missions choose their own seed.
		game.sim.population_slug.rng = clampi(int(plan.slug_seed),1,2147483646)
	if plan.has("stock_slug_seed") and not game.sim.stock_slug.is_empty():
		game.sim.stock_slug.rng = clampi(int(plan.stock_slug_seed),1,2147483646)
	var walking_passenger := -1
	var preview_moored_rider := -1
	for step in plan.get("steps", []):
		var action := str(step[0])
		if action == "auto_collect":
			game.hud.priority_requested.emit("toggle_auto_collect")
			_tick_game(game,int(step[1]))
			continue
		if action == "wait":
			_tick_game(game,int(step[1]))
			continue
		if action == "redirect_drill_team":
			var wall := Vector2i(int(step[1]), int(step[2]))
			var destination := Vector2i(int(step[3]), int(step[4]))
			game.hud.select_mode("dig")
			game.world.drill_helper_pressed.emit(wall)
			var drillers: Array = []
			for i in 700:
				drillers = game.sim.workers.filter(func(w): return w.state == "digging" and w.target == wall and w.get("stun", 0.0) <= 0.0)
				if drillers.size() == 2:
					break
				_tick_game(game, 1)
			if drillers.size() != 2:
				_fail("Two actual miners did not reach the wall.")
				return
			var miner: int = game.sim.workers.find(drillers[0])
			game.world.miner_pressed.emit(miner)
			game.world.ground_command.emit(destination)
			_tick_game(game, int(step[5]))
			var routed: Dictionary = game.sim.workers[miner]
			if routed.state != "direct_move" or routed.target != destination or not game.sim.queued.has(wall) or not game.sim.workers.any(func(w): return w.state == "digging" and w.target == wall):
				_fail("The redirected miner did not depart while work at the wall continued.")
				return
			continue
		if action == "feed_miner":
			var index := int(step[1])
			game.hud.select_mode("dig")
			game.world.miner_pressed.emit(index)
			if not game.hud._food_action.visible or game.hud._food_action.disabled:
				_fail("The selected miner cannot ask for food.")
				return
			game.hud._food_action.pressed.emit()
			_tick_game(game,int(step[2]))
			if game.sim.workers[index].state != "feeding":
				_fail("The miner is not on a real feeding order.")
				return
			continue
		if action == "await_meal":
			var index := int(step[1])
			for j in int(step[2]):
				if game.sim.workers[index].state == "feeding" and game.sim.workers[index].progress > 0.12: break
				_tick_game(game,1)
			if game.sim.workers[index].state != "feeding" or game.sim.workers[index].progress <= 0.12:
				_fail("The miner did not reach the station for the meal.")
				return
			continue
		if action == "stationary_pulse":
			var station := Vector2i(int(step[1]),int(step[2]))
			var wall := Vector2i(int(step[3]),int(step[4]))
			game.world.render(game.sim)
			game.hud.select_mode("dig")
			game.world.tile_pressed.emit(station)
			if not game.hud._stationary_mining_button.visible or game.hud._stationary_mining_button.disabled:
				_fail("The mining installation is not ready.")
				return
			game.hud._stationary_mining_button.pressed.emit()
			game.world.tile_pressed.emit(wall)
			if not game.world.has_node("StationaryMiningPulse") or game.sim.cells.get(wall) not in ["floor","rubble"]:
				_fail("The pulse did not open the target: " + game.sim.message)
				return
			var beam := game.world.get_node("StationaryMiningPulse") as Node3D
			# Preserve this real simulation-triggered pulse for the requested still.
			beam.process_mode = Node.PROCESS_MODE_DISABLED
			continue
		if action == "train_explosives":
			var depot := Vector2i(int(step[1]),int(step[2]))
			game.hud.select_mode("dig")
			game.world.tile_pressed.emit(depot)
			if not game.hud._explosives_action.visible or game.hud._explosives_action.disabled:
				_fail("The selected Tool Store does not offer training.")
				return
			game.hud.explosives_training_requested.emit()
			_tick_game(game,int(step[3]))
			if not game.sim.workers.any(func(w): return w.state == "training_explosives" and w.target == depot):
				_fail("No actual miner is attending this lesson.")
				return
			continue
		if action == "toggle_refinery_auto":
			var refinery := Vector2i(int(step[1]),int(step[2]))
			game.hud.select_mode("dig")
			game.world.tile_pressed.emit(refinery)
			if not game.hud._refinery_auto_button.visible or game.hud._refinery_auto_button.disabled:
				_fail("The auto-routing control cannot be operated.")
				return
			game.hud.refinery_auto_requested.emit()
			if game.sim.refinery_auto_info(refinery).get("enabled",false) != bool(step[3]):
				_fail("The refinery did not change automatic routing as requested.")
				return
			continue
		if action == "await_refinery_input":
			var refinery := Vector2i(int(step[1]),int(step[2]))
			var expected := int(step[3])
			for j in int(step[4]):
				if int(game.sim.refinery_auto_info(refinery).get("input",0)) == expected: break
				_tick_game(game,1)
			if int(game.sim.refinery_auto_info(refinery).get("input",0)) != expected:
				_fail("Fresh ore did not reach the expected buffer.")
				return
			continue
		if action == "return_vehicle":
			var index := _find_vehicle(game,str(step[1]))
			if index < 0:
				_fail("The named vehicle is not staffed.")
				return
			var cell: Vector2i = game.sim.workers[index].cell
			if game.sim.auto_collect:
				game.hud.priority_requested.emit("toggle_auto_collect")
			game.hud.select_mode("dig")
			game.world.vehicle_pressed.emit(index)
			if not game.hud._return_action.visible or game.hud._return_action.disabled:
				_fail("The selected vehicle is not eligible for return.")
				return
			game.hud.vehicle_return_requested.emit()
			if game.sim.workers[index].vehicle != "" or game.sim.piles.get(cell,{}).get("crystal",0) < int(step[2]) or not game.world.has_node("VehicleDeparture"):
				_fail("The vehicle and retained driver did not produce the real return pile.")
				return
			continue
		if action == "await_seam_portions":
			var seam := Vector2i(int(step[1]),int(step[2]))
			var remainder := int(step[3])
			for j in int(step[4]):
				if game.sim.staged_seam_remaining(seam) == remainder: break
				_tick_game(game,1)
			if not game.sim.staged_seams.has(seam) or game.sim.staged_seam_remaining(seam) != remainder or (remainder > 0 and game.sim.cells.get(seam) != "ore"):
				_fail("The staged seam did not yield the requested number of actual portions.")
				return
			continue
		if action == "toggle_structure_power":
			var cell := Vector2i(int(step[1]),int(step[2]))
			game.hud.select_mode("dig")
			game.world.tile_pressed.emit(cell)
			if not game.sim.can_toggle_structure_power(cell):
				_fail("The named building does not have a power switch.")
				return
			game.hud.structure_power_requested.emit()
			if bool(game.sim.structures[cell].get("powered",false)) != bool(step[3]):
				_fail("The named building did not change operating power.")
				return
			if step.size() > 5 and not game.sim.structures.get(Vector2i(int(step[4]),int(step[5])),{}).get("powered",false):
				_fail("The facility beyond the switched building lost grid power.")
				return
			continue
		if action == "resource_priority":
			game.hud.resource_priority_requested.emit(str(step[1]))
			if game.sim.resource_priority_info().first != str(step[2]):
				_fail("The HUD did not apply the requested resource priority.")
				return
			continue
		if action == "manual_rapid_rider":
			var index := -1
			for i in int(step[3]):
				index = _find_vehicle(game,"rapid_rider")
				if index >= 0: break
				_tick_game(game,1)
			if index < 0:
				_fail("The named docks have not commissioned a Rapid Rider.")
				return
			game.hud.select_mode("dig")
			game.world.vehicle_pressed.emit(index)
			if not game.hud._rapid_mode_button.visible or game.hud._rapid_mode_button.disabled:
				_fail("The selected boat cannot switch to manual operation.")
				return
			game.hud.rapid_rider_mode_requested.emit()
			var target := Vector2i(int(step[1]),int(step[2]))
			game.world.ground_command.emit(target)
			if game.sim.workers[index].state != "rider_manual_move":
				_fail("The Rapid Rider did not take a real manual route.")
				return
			_tick_game(game,int(step[4]))
			continue
		if action == "rapid_rider_moor":
			var index := _find_vehicle(game,"rapid_rider")
			if index < 0:
				_fail("The named boat is not staffed.")
				return
			var berth: Vector2i = game.sim.workers[index].cell
			var shore := Vector2i(int(step[1]),int(step[2]))
			game.hud.select_mode("dig")
			game.world.vehicle_pressed.emit(index)
			game.world.ground_command.emit(shore)
			if game.sim.rapid_rider_berth(index) != berth or game.sim.workers[index].cell != shore or game.sim.workers[index].vehicle != "":
				_fail("The same sailor did not disembark onto the shore.")
				return
			preview_moored_rider = index
			continue
		if action == "steer_rapid_rider":
			var index := _find_vehicle(game,"rapid_rider")
			if index < 0:
				_fail("The named boat is not staffed.")
				return
			var target := Vector2i(int(step[1]),int(step[2]))
			game.hud.select_mode("dig")
			game.world.vehicle_pressed.emit(index)
			game.world.ground_command.emit(target)
			if game.sim.workers[index].state != "rider_manual_move":
				_fail("The boat refused the manual water route: " + game.sim.message)
				return
			_tick_game(game,int(step[3]))
			continue
		if action == "move_rapid_owner":
			var target := Vector2i(int(step[1]),int(step[2]))
			game.hud.select_mode("dig")
			game.world.miner_pressed.emit(preview_moored_rider)
			game.world.ground_command.emit(target)
			_tick_game(game,int(step[3]))
			if preview_moored_rider < 0 or game.sim.workers[preview_moored_rider].cell != target:
				_fail("The sailor never made it to the named shore tile.")
				return
			continue
		if action == "take_rapid_cargo":
			game.world.miner_pressed.emit(preview_moored_rider)
			game.hud.rapid_cargo_requested.emit("take")
			if game.sim.rapid_cargo_kind(preview_moored_rider) != str(step[1]):
				_fail("The sailor did not take the intended physical cargo.")
				return
			continue
		if action == "reboard_rapid_rider":
			game.world.miner_pressed.emit(preview_moored_rider)
			game.hud.rapid_rider_mode_requested.emit()
			if preview_moored_rider < 0 or game.sim.workers[preview_moored_rider].vehicle != "rapid_rider":
				_fail("The same sailor did not reboard.")
				return
			continue
		if action == "get_freezer":
			var index := int(step[1])
			game.hud.select_mode("dig")
			game.world.miner_pressed.emit(index)
			var button: Button = game.hud._miner_buttons["freezer"][0]
			if not button.visible or button.disabled:
				_fail("The selected miner cannot fetch the optional tutorial tool.")
				return
			button.pressed.emit()
			_tick_game(game,int(step[2]))
			if not game.sim.workers[index].get("tools",[]).has("freezer"):
				_fail("The selected miner did not finish the physical depot pickup.")
				return
			continue
		if action == "await_defense_freeze":
			game.hud.defense_alert_requested.emit()
			for i in int(step[1]):
				if game.sim.monsters.any(func(m): return m.get("defense_frozen",0.0) > 0.0): break
				_tick_game(game,1)
			if not game.sim.monsters.any(func(m): return m.get("defense_frozen",0.0) > 0.0) or game.sim.finished:
				_fail("No living in-game creature is temporarily frozen.")
				return
			continue
		if action == "await_miner_shield":
			var index := int(step[1])
			var expected := int(step[2])
			for i in int(step[3]):
				if game.sim.worker_shield(index) == expected: break
				_tick_game(game,1)
			if not game.sim.shield_enabled or game.sim.worker_shield(index) != expected:
				_fail("The named active miner did not take the expected in-game shield change.")
				return
			continue
		if action == "place_oriented_dock":
			var dock := Vector2i(int(step[1]), int(step[2]))
			game.hud.select_mode("docks")
			game.world.tile_pressed.emit(dock)
			if game.sim.construction_sites.get(dock, {}).get("dock_facing") != Vector2i.RIGHT:
				_fail("The real shore has no oriented Docks foundation.")
				return
			_tick_game(game, int(step[3]))
			continue
		if action == "await_oriented_dock":
			var dock := Vector2i(int(step[1]), int(step[2]))
			for frame in int(step[3]):
				if game.sim.structures.has(dock):
					break
				_tick_game(game, 1)
			if game.sim.structures.get(dock, {}).get("dock_facing") != Vector2i.RIGHT:
				_fail("The saved Docks did not finish in the commanded orientation.")
				return
			continue
		if action == "await_studs":
			var expected := int(step[1])
			for j in int(step[2]):
				if game.sim.studs >= expected: break
				_tick_game(game,1)
			if game.sim.studs < expected:
				_fail("The refinery did not deliver the expected building blocks.")
				return
			continue
		if action == "await_site_stud":
			var site_cell := Vector2i(int(step[1]),int(step[2]))
			var carrying := func(w): return w.state == "supply_deliver" and w.cargo == "stud" and w.supply_site == site_cell
			if game.sim.construction_sites.get(site_cell,{}).get("studs",0) != 3:
				_fail("The center did not reserve the alternative block cost.")
				return
			for j in int(step[3]):
				if game.sim.workers.any(carrying): break
				_tick_game(game,1)
			if not game.sim.workers.any(carrying):
				_fail("A miner never picked up a block for the selected site.")
				return
			_tick_game(game,int(step[4]) if step.size() > 4 else 0)
			if not game.sim.workers.any(carrying):
				_fail("The worker has already delivered the block.")
				return
			continue
		if action == "await_crystal_loss":
			var total := _visible_crystal_total(game.sim)
			for j in range(int(step[1])):
				_tick_game(game,1)
				if _visible_crystal_total(game.sim) < total:
					break
			if _visible_crystal_total(game.sim) >= total:
				_fail("No actual loss from storage or the loose crystal caches.")
				return
			continue
		if action == "await_lava_monster":
			var target_state := str(step[1])
			var stock := int(step[2])
			var condition := func(m): return m.kind == "lava" and m.state == target_state
			for j in range(int(step[3])):
				if game.sim.crystals == stock and game.sim.monsters.any(condition):
					break
				_tick_game(game,1)
			if game.sim.crystals != stock or not game.sim.monsters.any(condition):
				_fail("The requested Lava Monster event did not occur at the specified stock.")
				return
			continue
		if action == "await_stock_slug":
			var den := Vector2i(int(step[1]),int(step[2]))
			var present := func(m): return m.kind == "slug" and m.den == den and m.state != "gone"
			for j in range(int(step[3])):
				if game.sim.monsters.any(present):
					break
				_tick_game(game,1)
			if not game.sim.monsters.any(present):
				_fail("The named Slug did not emerge.")
				return
			continue
		if action == "place_slug_repellent":
			var closest := -1
			var best: int = 0x7fffffff
			for j in game.sim.workers.size():
				var worker: Dictionary = game.sim.workers[j]
				if worker.state == "idle" and worker.vehicle.is_empty():
					var d: int = worker.cell.distance_squared_to(game.sim.base)
					if d < best:
						closest = j
						best = d
			if closest < 0:
				_fail("No free miner available for the repellent.")
				return
			game.hud.select_mode("dig")
			game.world.miner_pressed.emit(closest)
			game.hud.select_mode("sonic_repellent")
			game.world.tile_pressed.emit(Vector2i(int(step[1]),int(step[2])))
			if game.sim.workers[closest].state != "sonic_fetch":
				_fail("No actual Tool Store fetch for the repellent: " + game.sim.message)
				return
			for j in range(int(step[3])):
				if game.sim.monsters.any(func(m): return m.kind == "slug" and m.get("sonic_retreat",0) > 0):
					break
				_tick_game(game,1)
			if not game.sim.monsters.any(func(m): return m.kind == "slug" and m.get("sonic_retreat",0) > 0):
				_fail("No active Slug retreated after the device countdown.")
				return
			continue
		if action == "request_reinforcement":
			game.hud.select_mode("dig")
			game.world.tile_pressed.emit(Vector2i(int(step[1]),int(step[2])))
			if not game.hud._reinforcement_button.visible or game.hud._reinforcement_button.disabled:
				_fail("No usable reinforcement action on the requested structure.")
				return
			game.hud._reinforcement_button.pressed.emit()
			if game.sim.pending_reinforcement.is_empty():
				_fail("Reinforcement could not depart: " + game.sim.message)
				return
			_tick_game(game,int(step[3]))
			game._sync_reinforcement_inspection()
			continue
		if action == "leave_vehicle":
			var rider := _find_vehicle(game,str(step[1])) if step[1] is String else int(step[1])
			if rider < 0:
				_fail("The requested vehicle is not staffed.")
				return
			game.hud.select_mode("dig")
			game.world.vehicle_pressed.emit(rider)
			if not game.hud._parking_action.visible or game.hud._parking_action.disabled:
				_fail("The driver does not currently have a valid exit from this vehicle.")
				return
			game.hud._parking_action.pressed.emit()
			if not game.sim.workers[rider].vehicle.is_empty():
				_fail("The driver could not leave the vehicle: " + game.sim.message)
				return
			continue
		if action == "board_parked":
			var miner := int(step[1])
			var parking := Vector2i(int(step[2]),int(step[3]))
			game.hud.select_mode("dig")
			game.world.miner_pressed.emit(miner)
			game.world.tile_pressed.emit(parking)
			if not game.hud._parking_action.visible or game.hud._parking_action.disabled or not game.sim.parked_vehicles.has(parking):
				_fail("The miner could not inspect the requested parked vehicle.")
				return
			var vehicle_kind: String = game.sim.parked_vehicles[parking].kind
			game.hud._parking_action.pressed.emit()
			_tick_game(game,int(step[4]))
			if game.sim.workers[miner].vehicle != vehicle_kind or game.sim.parked_vehicles.has(parking):
				_fail("The miner did not reach and board the parked vehicle.")
				return
			continue
		if action == "walk_idle_passenger":
			walking_passenger = game.sim.workers.find_custom(func(w): return w.vehicle.is_empty() and w.state == "idle" and w.cargo.is_empty())
			if walking_passenger < 0:
				_fail("No unladen miner is available for this crossing.")
				return
			var shore := Vector2i(int(step[1]), int(step[2]))
			game.hud.select_mode("dig")
			game.world.miner_pressed.emit(walking_passenger)
			game.world.ground_command.emit(shore)
			_tick_game(game,int(step[3]))
			if game.sim.workers[walking_passenger].cell != shore:
				_fail("The miner did not reach the shore.")
				return
			continue
		if action in ["load_carrier", "load_foot_carrier"]:
			var on_foot: bool = action == "load_foot_carrier"
			var passenger := walking_passenger if on_foot else _preview_worker(game,step[1])
			var operator := _preview_worker(game,step[2])
			if passenger < 0 or operator < 0:
				_fail("The selected ferry or passenger is unavailable.")
				return
			game.hud.select_mode("dig")
			if on_foot:
				game.world.miner_pressed.emit(passenger)
			else:
				game.world.vehicle_pressed.emit(passenger)
			game.world.vehicle_pressed.emit(operator)
			if not game.hud._carrier_load.visible or game.hud._carrier_load.disabled:
				_fail("The carrier has no usable load action at this shore.")
				return
			game.hud._carrier_load.pressed.emit()
			_tick_game(game,int(step[3]))
			var seat := "carrier_foot_passenger" if on_foot else "carrier_passenger"
			if game.sim.workers[operator].get(seat,-1) != passenger:
				_fail("The selected passenger did not load onto the carrier.")
				return
			continue
		if action in ["steer_carrier","unload_carrier"]:
			var operator := _preview_worker(game,step[1])
			if operator < 0:
				_fail("The ferry is not available.")
				return
			var destination := Vector2i(int(step[2]),int(step[3]))
			game.hud.select_mode("dig")
			game.world.vehicle_pressed.emit(operator)
			game.world.ground_command.emit(destination)
			_tick_game(game,int(step[4]))
			var carrier: Dictionary = game.sim.workers[operator]
			if action == "steer_carrier" and carrier.cell != destination and carrier.target != destination:
				_fail("The carrier did not take the requested water route from %s to %s: %s" % [carrier.cell,destination,game.sim.message])
				return
			if action == "unload_carrier" and carrier.get("carrier_passenger",-1) >= 0:
				_fail("The carrier did not unload to the named shore.")
				return
			continue
		if action == "save_continue":
			if FileAccess.file_exists(MissionSave.SLOT):
				_fail("Use an isolated user data directory for a save/continue capture.")
				return
			game.hud.save_requested.emit()
			if MissionSave.read_slot().get("mission_id","") != plan.mission:
				_fail("The capture sequence could not write a live mission save.")
				return
			game.hud.menu_requested.emit()
			game.menu.continue_requested.emit()
			if game.current_id != plan.mission or not game.world.visible:
				_fail("The capture sequence could not reopen the saved mission.")
				return
			MissionSave.delete_slot()
			continue
		if action == "move_miner" or action.begins_with("fetch_"):
			var index := int(step[1])
			game.hud.select_mode("dig")
			game.world.miner_pressed.emit(index)
			if game._selected_miner != index:
				_fail("Could not select the specified foot miner.")
				return
			if action == "move_miner":
				game.world.ground_command.emit(Vector2i(int(step[2]),int(step[3])))
				_tick_game(game, int(step[4]))
			else:
				var intended := action.trim_prefix("fetch_")
				game.hud.miner_tool_requested.emit(intended)
				_tick_game(game, int(step[2]))
				if not game.sim.workers[index].get("tools",[]).has(intended):
					_fail("Selected miner did not pick up " + intended + ".")
					return
			continue
		if action == "clear_dozer":
			var dozer := _find_vehicle(game,"loader_dozer")
			if dozer < 0:
				_fail("No Loader Dozer with a trained driver.")
				return
			var target := Vector2i(int(step[1]),int(step[2]))
			game.hud.select_mode("dig")
			game.world.vehicle_pressed.emit(dozer)
			game.world.ground_command.emit(target)
			if game.sim.workers[dozer].state != "dozer_clearing":
				_fail("Loader Dozer did not take the rubble order: " + game.sim.message)
				return
			_tick_game(game,int(step[3]))
			continue
		if action in ["drive_scout","fly_scout","drive_digger","drive_truck","drive_crusher","drive_small_cutter","drive_large_cutter"]:
			var kind: String = {"drive_scout":"hover_scout", "fly_scout":"tunnel_scout",
				"drive_digger":"small_digger", "drive_truck":"small_truck", "drive_crusher":"chrome_crusher",
				"drive_small_cutter":"small_laser_cutter", "drive_large_cutter":"large_laser_cutter"}[action]
			var scout := _find_vehicle(game,kind)
			if scout < 0:
				_fail("No commissioned %s: %s (%d crystals, %d ore)." % [kind, game.sim.message, game.sim.crystals, game.sim.ore])
				return
			var target := Vector2i(int(step[1]), int(step[2]))
			game.hud.select_mode("dig")
			game.world.vehicle_pressed.emit(scout)
			game.world.ground_command.emit(target)
			if game.sim.workers[scout].target != target:
				_fail("Vehicle could not plot a route to %s from %s: %s" % [target, game.sim.workers[scout].cell, game.sim.message])
				return
			_tick_game(game,int(step[3]))
			if game.sim.workers[scout].state != "direct_move" and game.sim.workers[scout].cell != target:
				_fail("Vehicle did not reach the ordered tile.")
				return
			continue
		if action == "upgrade_truck" or action == "upgrade_digger":
			var intended := "small_truck" if action == "upgrade_truck" else "small_digger"
			var index: int = _find_vehicle(game,intended)
			if index < 0:
				_fail("No boardable " + intended + " to upgrade.")
				return
			game.hud.select_mode("dig")
			game.world.vehicle_pressed.emit(index)
			game.hud.vehicle_upgrade_requested.emit()
			_tick_game(game, int(step[3]))
			if not game.sim.workers[index].get("vehicle_upgraded", false):
				_fail("Selected vehicle did not finish its workshop upgrade: " + game.sim.message)
				return
			continue
		if action == "crusher_beam":
			game.world.render(game.sim)
		game.hud.select_mode("dig" if action in ["train_engineer","train_geologist","refine_ore","train_driver","train_sailor","train_pilot","fuel_station","recharge_crystal"] else action)
		game.world.tile_pressed.emit(Vector2i(int(step[1]), int(step[2])))
		if action == "crusher_beam":
			var wall := Vector2i(int(step[1]), int(step[2]))
			if game.sim.cells.get(wall, "") not in ["floor","rubble"] or not game.world.has_node("CrusherMiningPulse"):
				_fail("The named wall did not open through a real mining pulse: " + game.sim.message)
				return
		if action == "train_engineer":
			game.hud.engineer_training_requested.emit()
		if action == "train_geologist":
			game.hud.geologist_training_requested.emit()
		if action == "refine_ore":
			game.hud.refinery_requested.emit()
		if action in ["train_driver","train_sailor","train_pilot"]:
			game.hud.transport_training_requested.emit()
		if action in ["fuel_station","recharge_crystal"]:
			game.hud.energy_requested.emit()
		_tick_game(game, int(step[3]))
	var stop_at_stock := int(plan.get("sweep_stop_at_stock", -1))
	for wave in clampi(int(plan.get("sweep_crystals", 0)), 0, 12):
		if stop_at_stock >= 0 and game.sim.crystals >= stop_at_stock:
			break
		for cell in game.sim.cells:
			if game.sim.cells[cell] in ["crystal", "ore"] and not game.sim.queued.has(cell):
				game.hud.select_mode("dig")
				game.world.tile_pressed.emit(cell)
		var budget := clampi(int(plan.get("sweep_ticks",260)),1,600)
		if stop_at_stock < 0:
			_tick_game(game, budget)
		else:
			for j in budget:
				if game.sim.crystals >= stop_at_stock:
					break
				_tick_game(game,1)
	_tick_game(game, int(plan.get("ticks", 0)))
	if plan.has("seek_chamber_discovery"):
		var request: Array = plan.seek_chamber_discovery
		var surveyed := Vector2i(int(request[0]), int(request[1]))
		for i in int(request[2]):
			if game._last_discovered.has(surveyed):
				break
			_tick_game(game, 1)
		if not game._last_discovered.has(surveyed):
			_fail("The named chamber was not revealed by ordinary excavation.")
			return
	for pair in plan.get("require_hidden_cells", []):
		var hidden := Vector2i(int(pair[0]),int(pair[1]))
		if not game.sim.cells.has(hidden) or game.sim.revealed.has(hidden):
			_fail("The named cell is not still hidden: " + str(hidden))
			return
	if bool(plan.get("require_active_stock", false)) and (game.sim.finished or game.sim.failed or game.sim.crystals != stop_at_stock):
		_fail("Expected the requested stock in an active mission.")
		return
	if plan.has("seek_recovery_return"):
		var returning := false
		for i in int(plan.seek_recovery_return):
			if game.sim.workers.any(func(w): return w.get("recovery_rig",false) and w.state == "recovery_return"):
				returning = true
				break
			_tick_game(game,1)
		if not returning or game.sim.recovered_vehicle:
			_fail("Expected the marked Small Digger returning, before mission completion.")
			return
	if plan.has("require_oxygen_trend"):
		var direction := int(plan.require_oxygen_trend)
		if not game.sim.oxygen_economy or signi(int(game.sim.oxygen_rate()*1000.0)) != direction:
			_fail("The expedition does not have the requested real oxygen trend.")
			return
	if plan.has("seek_hand_drill_contact"):
		var interest: Array = plan.seek_hand_drill_contact
		var cell := Vector2i(int(interest[0]),int(interest[1]))
		var operator := -1
		for i in int(interest[2]):
			_tick_game(game,1)
			game.world.render(game.sim)
			operator = game.sim.workers.find_custom(func(w): return w.state == "digging" and w.target == cell 				and w.path.is_empty() and w.progress >= .31 and w.progress < .65)
			if operator >= 0 and game.world._miner_drill_fx._active.has(operator):
				break
		if operator < 0 or not game.world._miner_drill_fx._active.has(operator):
			_fail("Expected physical powder on the surveyed wall during foot drilling.")
			return
		game.hud.select_mode("dig")
		game.world.miner_pressed.emit(operator)
	if plan.has("reinforcement_arrival_sample"):
		if game.world._arrival_effects.is_empty():
			_fail("Expected a visible arrival from a completed reinforcement order.")
			return
		var effect: Node3D = game.world._arrival_effects.back()
		effect._motion.pause()
		effect._animate(clampf(float(plan.reinforcement_arrival_sample),0.0,1.0))
	if plan.has("require_ore_delivery_team"):
		var expectation: Array = plan.require_ore_delivery_team
		var cell := Vector2i(int(expectation[0]), int(expectation[1]))
		var clear_of_store := float(expectation[4]) if expectation.size() > 4 else 0.0
		var dispatched := func() -> int:
			return game.sim.workers.filter(func(w): return w.supply_site == cell and w.cargo == "ore" 				and Vector2(w.pos).distance_to(Vector2(game.sim.base)) >= clear_of_store).size()
		for j in int(expectation[3]):
			if dispatched.call() >= int(expectation[2]):
				break
			_tick_game(game, 1)
		if dispatched.call() < int(expectation[2]):
			_fail("The named site did not have the requested number of real simultaneous ore deliveries.")
			return
	if plan.has("require_site"):
		var expectation: Array = plan.require_site
		var cell := Vector2i(int(expectation[1]),int(expectation[2]))
		var site: Dictionary = game.sim.construction_sites.get(cell,{})
		if site.get("kind") != str(expectation[0]) or int(site.get("delivered",0)) < int(expectation[3]) or game.sim.finished:
			_fail("The named building is not still undergoing physical construction.")
			return
	if bool(plan.get("require_victory", false)) and not game.sim.finished:
		_fail("Preview actions did not reach victory.")
		return
	for requirement in plan.get("require_rubble", []):
		var cell := Vector2i(int(requirement[0]), int(requirement[1]))
		if game.sim.cells.get(cell, "") != "rubble" or int(game.sim.rubble_depth.get(cell, 1)) < int(requirement[2]):
			_fail("Expected physical rubble at %s with at least %d layers." % [cell, requirement[2]])
			return
	if plan.has("inspect"):
		var data: Array = plan.inspect
		var cell := Vector2i(int(data[0]), int(data[1]))
		game.hud.select_mode("dig")
		game.world.tile_pressed.emit(cell)
		if game._selected_structure != cell:
			_fail("Could not inspect built structure at " + str(cell))
			return
		if bool(plan.get("train_engineer", false)):
			game.hud.engineer_training_requested.emit()
			_tick_game(game, int(plan.get("training_ticks", 0)))
			var engineers: Array = game.sim.workers.filter(func(w): return w.get("engineer", false))
			if engineers.is_empty():
				_fail("No Engineer graduated at the powered Upgrade Station.")
				return
		if plan.has("seek_refinery_phase"):
			if not game.sim.workers.any(func(w): return str(w.state).begins_with("refinery_") and w.target == cell):
				game.hud.refinery_requested.emit()
			var target_phase := str(plan.seek_refinery_phase)
			var found := false
			for i in int(plan.get("refine_budget", 600)):
				if game.sim.workers.any(func(w): return w.state == target_phase and w.target == cell):
					found = true
					break
				_tick_game(game,1)
			if not found:
				_fail("Refinery did not reach phase " + target_phase + ": " + str(game.sim.message))
				return
		if bool(plan.get("repair", false)):
			game.hud.repair_requested.emit()
			_tick_game(game, int(plan.get("repair_ticks", 0)))
			if bool(plan.get("require_active_repair", false)) and not game.sim.workers.any(func(w): return w.state == "repairing" and w.target == cell):
				_fail("No miner is repairing the inspected building.")
				return
		game._sync_structure_inspection()
		var integrity := int(game.sim.structures[cell].get("integrity", 100))
		if data.size() > 2 and integrity != int(data[2]):
			_fail("Structure integrity is %d%%, expected %d%% at %s." % [integrity, int(data[2]), cell])
			return
	if int(game.sim.studs) < int(plan.get("require_studs",0)):
		_fail("A completed building stud was not delivered to storage.")
		return
	if plan.has("energy_inspect"):
		var data: Array = plan.energy_inspect
		var target := Vector2i(int(data[0]),int(data[1]))
		game.hud.select_mode("dig")
		game.world.tile_pressed.emit(target)
		if game._selected_structure != target or game._energy_context().is_empty():
			_fail("Could not inspect the requested energy asset.")
			return
		if plan.has("seek_energy_phase"):
			var expected := str(plan.seek_energy_phase)
			var ran := false
			for j in int(plan.get("energy_budget",300)):
				if game.sim.workers.any(func(w): return w.state == expected and w.target == target):
					ran = true
					break
				_tick_game(game,1)
			if not ran:
				_fail("Energy worker did not reach phase " + expected + ": " + str(game.sim.message))
				return
		if plan.get("expect_energized",false) and float(game.sim.station_charge.get(target,0.0)) <= 0.0:
			_fail("Power Station must have received a charged crystal.")
			return
		game._sync_structure_inspection()
	for required in plan.get("require_hidden_geology", []):
		var cell := Vector2i(int(required[0]),int(required[1]))
		if game.sim.revealed.has(cell) or game.sim.geology_contacts().get(cell,"") != str(required[2]):
			_fail("Expected a visible radar contact in still-hidden terrain at %s: %s." % [cell, game.sim.message])
			return
	if plan.has("require_role"):
		var role := str(plan.require_role)
		if not game.sim.workers.any(func(w): return w.get(role,false)):
			_fail("Expected at least one trained " + role + ".")
			return
	if int(game.sim.water_rescued) < int(plan.get("require_water_rescue",0)):
		_fail("The rider has not returned the stranded miner.")
		return
	var selected_vehicle := -1
	if plan.has("follow_vehicle"):
		selected_vehicle = _find_vehicle(game,str(plan.follow_vehicle))
		if selected_vehicle < 0 or (plan.get("require_vehicle_upgrade", true) and not game.sim.workers[selected_vehicle].get("vehicle_upgraded", false)):
			_fail("Expected the requested upgraded vehicle.")
			return
		if plan.has("require_rapid_cargo") and game.sim.rapid_cargo_kind(selected_vehicle) != str(plan.require_rapid_cargo):
			_fail("The saved boat did not retain the named piece of cargo.")
			return
		if bool(plan.get("require_two_deck_slots",false)):
			var ferry_worker: Dictionary = game.sim.workers[selected_vehicle]
			if ferry_worker.get("carrier_passenger",-1) < 0 or ferry_worker.get("carrier_foot_passenger",-1) < 0:
				_fail("The ferry did not retain both riders.")
				return
		if plan.has("require_over"):
			var over: Vector2i = game.sim.workers[selected_vehicle].cell
			if game.sim.cells.get(over,"") != str(plan.require_over):
				_fail("Expected the vehicle over %s, got %s at %s." % [plan.require_over,game.sim.cells.get(over,""),over])
				return
		if plan.has("seek_ferry_passenger"):
			for i in int(plan.seek_ferry_passenger):
				if game.sim.workers[selected_vehicle].get("ferry_passenger",false):
					break
				_tick_game(game,1)
			if not game.sim.workers[selected_vehicle].get("ferry_passenger",false):
				_fail("Expected the trained sailor and rescued miner aboard.")
				return
		for i in int(plan.get("seek_full_cargo", 0)):
			if game.sim.workers[selected_vehicle].cargo_units.size() == 6:
				break
			_tick_game(game,1)
		if plan.has("seek_full_cargo") and game.sim.workers[selected_vehicle].cargo_units.size() != 6:
			_fail("Expected six physical units in the upgraded truck.")
			return
		if plan.has("seek_scooping"):
			var working := false
			for i in int(plan.seek_scooping):
				var driver: Dictionary = game.sim.workers[selected_vehicle]
				if driver.state == "dozer_clearing" and driver.path.is_empty() and driver.progress > 0.41:
					working = true
					break
				_tick_game(game,1)
			if not working:
				_fail("Expected the Loader Dozer physically scooping mine rubble.")
				return
		if plan.has("seek_drilling"):
			var cutting := false
			for i in int(plan.seek_drilling):
				var driver: Dictionary = game.sim.workers[selected_vehicle]
				if driver.state == "digging" and driver.path.is_empty() and driver.progress > 0.21:
					cutting = true
					break
				_tick_game(game,1)
			if not cutting:
				_fail("Expected the upgraded Digger physically drilling a wall.")
				return
		game.hud.select_mode("dig")
		game.world.vehicle_pressed.emit(selected_vehicle)
	if bool(plan.get("inspect_moored_rider",false)):
		if preview_moored_rider < 0 or game.sim.rapid_rider_berth(preview_moored_rider) == Vector2i(-1,-1):
			_fail("The saved berth is empty or the sailor has reboarded.")
			return
		game.hud.select_mode("dig")
		game.world.miner_pressed.emit(preview_moored_rider)
		if not game.hud._rapid_mode_button.visible or game.hud._rapid_mode_button.disabled:
			_fail("The adjacent sailor cannot reboard this saved boat.")
			return
	if plan.has("inspect_miner"):
		var index := int(plan.inspect_miner)
		game.hud.select_mode("dig")
		game.world.miner_pressed.emit(index)
		if game._selected_miner != index:
			_fail("Could not inspect the specified miner.")
			return
		if bool(plan.get("expect_direct_move",false)) and game.sim.workers[index].state != "direct_move":
			_fail("Expected the selected miner still moving along the direct route.")
			return
	if game.sim.finished:
		game._process(0.0)
	game.world.render(game.sim)
	game.light_rig.render(game.sim,game.world.terrain_revision())
	game.construction.render(game.sim)
	game.loose_resources.render(game.sim)
	game._sync_structure_inspection()
	game.hud.render(game.sim)
	if plan.has("require_rockfall_warning"):
		var coords: Array = plan.require_rockfall_warning
		var source := Vector2i(int(coords[0]), int(coords[1]))
		var warning: Node3D = game.world._collapse_warnings.get(source)
		var landing := warning.get_node_or_null("RockfallRunout") as Node3D if warning != null else null
		if landing == null or not landing.is_visible_in_tree():
			_fail("Expected the actual rockfall landing to be marked before impact.")
			return
	var cam: Camera3D = game.world.cam
	cam.fov = float(plan.get("fov", 49.0))
	var anchor := Vector3.ZERO
	if selected_vehicle >= 0:
		var p: Vector2 = game.sim.workers[selected_vehicle].pos
		anchor = Vector3(p.x,0,p.y)
	if plan.has("follow_food_miner"):
		var index := int(plan.follow_food_miner)
		var worker: Dictionary = game.sim.workers[index]
		if worker.state != "feeding" or not game.hud._food_action.visible:
			_fail("There is no active feeding order selected for this preview.")
			return
		var point: Vector2 = worker.pos
		anchor = Vector3(point.x,0,point.y)
	if plan.has("follow_carrier"):
		var kind := str(plan.follow_carrier)
		var worker: int = game.sim.workers.find_custom(func(w): return w.vehicle.is_empty() and w.get("cargo","") == kind)
		if worker < 0:
			_fail("No actual foot miner carrying " + kind + ".")
			return
		var m: Node3D = game.world.miners[worker]
		var load := m.get_node_or_null("StudCargo" if kind == "stud" else "HandCargo") as Node3D
		if load == null or not load.visible or load.get_meta("resource_kind","") != kind:
			_fail("Actual miner has no visible model in their hands.")
			return
		anchor = m.position
		# This camera stays front three-quarter to the worker, regardless of travel direction.
		cam.position = anchor + m.basis * _vec3(plan.eye)
		cam.look_at(anchor + m.basis * _vec3(plan.look))
		if game.world.has_method("refresh_cutaway"):
			game.world.refresh_cutaway()
		if plan.get("radar",true):
			game.hud.view_requested.emit("radar")
		await _save_frame(view,args[1])
		return
	if plan.has("follow_monster"):
		var slot := int(plan.follow_monster)
		if plan.has("seek_population_slug"):
			for j in range(int(plan.seek_population_slug)):
				if game.sim.monsters.any(func(m): return m.kind == "slug" and m.state == "roaming" and m.cell != m.den):
					break
				_tick_game(game,1)
			slot = game.sim.monsters.find_custom(func(m): return m.kind == "slug" and m.state == "roaming" and m.cell != m.den)
			if slot >= 0:
				game.world.render(game.sim)
				game.light_rig.render(game.sim,game.world.terrain_revision())
				game.hud.render(game.sim)
		if slot < 0 or slot >= game.sim.monsters.size() or game.sim.monsters[slot].state == "gone":
			_fail("Preview monster is not active.")
			return
		var pos: Vector2 = game.sim.monsters[slot].pos
		anchor = Vector3(pos.x, 0.0, pos.y)
	cam.position = anchor + _vec3(plan.eye)
	cam.look_at(anchor + _vec3(plan.look))
	if game.world.has_method("refresh_cutaway"):
		game.world.refresh_cutaway()
	if plan.has("seek_hand_drill_contact") and game._selected_miner >= 0:
		var fx_bank = game.world._miner_drill_fx
		var active_drill: Dictionary = fx_bank._active.get(game._selected_miner,{})
		if not active_drill.is_empty():
			var pulse: Dictionary = active_drill.groups[int(active_drill.slot) % int(fx_bank.BANKS)]
			pulse.age = .115
			fx_bank._update(active_drill,0.0,cam.global_basis)
	if bool(plan.get("require_cutaway",false)) and game.world._wall_cutaway.is_empty():
		_fail("The named view has no active wall cutaway.")
		return
	if plan.get("radar", true):
		game.hud.view_requested.emit("radar")
	if plan.has("preview_placement"):
		var data: Array = plan.preview_placement
		var cell := Vector2i(int(data[1]), int(data[2]))
		game.hud.select_mode(str(data[0]))
		var motion := InputEventMouseMotion.new()
		motion.position = cam.unproject_position(Vector3(cell.x,0.03,cell.y))
		game.world._unhandled_input(motion)
		game.world.update_dock_preview()
		var marker: Node3D = game.world._dock_preview.get(str(data[3]))
		if marker == null or not marker.visible or Vector2i(roundi(marker.position.x),roundi(marker.position.z)) != cell:
			_fail("Expected live placement marker at the requested cell.")
			return
		if plan.has("require_reason") and game.hud._hint.text != str(plan.require_reason):
			_fail("Expected actual hint " + str(plan.require_reason) + "; got " + game.hud._hint.text)
			return
	var effect_time := clampf(float(plan.get("effect_time", 0.0)), 0.0, 1.2)
	if effect_time > 0.0:
		# Scrub actual spawned effects for a stable still even on slow renderers.
		var now := Time.get_ticks_msec() * 0.001
		if plan.get("require_rockfall", false) and game.world._collapse_bursts.is_empty():
			_fail("Expected the rendered rockfall from the authored simulation.")
			return
		for burst in game.world._collapse_bursts:
			burst.start = now - effect_time
		game.world._sync_collapse(game.sim)
	if plan.has("ceiling_effect_time"):
		if game.world._ceiling_bursts.is_empty():
			_fail("Expected a visible ceiling cave-in from an actual mission event.")
			return
		var now := Time.get_ticks_msec()*0.001
		for burst in game.world._ceiling_bursts.values():
			burst.start = now-clampf(float(plan.ceiling_effect_time),0.0,1.65)
		game.world._sync_ceiling(game.sim)
	if plan.has("require_ceiling_warning"):
		var position: Array = plan.require_ceiling_warning
		if not game.world._ceiling_warnings.has(Vector2i(int(position[0]),int(position[1]))):
			_fail("Expected a live ceiling warning in the viewed room.")
			return
	if plan.has("fluid_frames") or plan.has("fluid_time"):
		var mats: Array = game.world._water_materials.values() + game.world._lava_materials.values()
		if mats.is_empty():
			_fail("No visible liquid materials to preview.")
			return
		var clock: float = float(plan.get("fluid_time", 0.0))
		var frames := clampi(int(plan.get("fluid_frames", 1)),1,60)
		var step := clampf(float(plan.get("fluid_step", .10)),.016,.9)
		for j in frames:
			for mat in mats:
				mat.set_shader_parameter("capture_time", clock+float(j)*step)
			await process_frame
			await RenderingServer.frame_post_draw
			var target_path: String = args[1] if frames == 1 else "%s-%03d.png" % [args[1].get_basename(),j]
			if root.get_texture().get_image().save_png(target_path) != OK:
				_fail("Could not save an actual fluid sample.")
				return
		print("FLUID_PREVIEW ",plan.mission," frames=",frames," size=",root.size)
		quit(0)
		return
	if bool(plan.get("show_pause_menu",false)):
		var key := InputEventKey.new()
		key.keycode = KEY_ESCAPE
		key.pressed = true
		game._unhandled_key_input(key)
		if not game.pause_menu.visible or not game.paused:
			_fail("The real Escape input did not open the mission pause menu.")
			return
	if int(plan.get("motion_samples", 0)) > 1:
		var camera_pose: Transform3D = cam.global_transform
		var first := Vector3.ZERO
		if selected_vehicle >= 0:
			first = game.world.miners[selected_vehicle].position
		for j in clampi(int(plan.motion_samples), 2, 96):
			if j > 0:
				_tick_game(game, clampi(int(plan.get("motion_ticks_per_sample", 4)), 1, 30))
				game.world.render(game.sim)
				game.light_rig.render(game.sim,game.world.terrain_revision())
				game.construction.render(game.sim)
				game.loose_resources.render(game.sim)
				game._sync_structure_inspection()
				game.hud.render(game.sim)
				cam.global_transform = camera_pose
			await process_frame
			await RenderingServer.frame_post_draw
			var target_path: String = args[1] if j == 0 else "%s-%02d.png" % [args[1].get_basename(),j]
			var result := root.get_texture().get_image().save_png(target_path)
			if result != OK:
				_fail("Could not save an actual motion sample.")
				return
		if selected_vehicle >= 0 and game.world.miners[selected_vehicle].position.distance_to(first) <= 0.18:
			_fail("Expected the vehicle to advance between sampled frames.")
			return
		print("GAME_MOTION_FRAMES ",str(plan.mission)," ",str(root.size))
		quit(0)
		return
	if plan.get("evacuation_confirmation", false):
		game.hud._miner_evacuation.pressed.emit()
		if not game._evacuation_dialog.visible:
			_fail("Expected the real evacuation confirmation.")
			return
		var cancel: Button = game._evacuation_dialog.get_cancel_button()
		await _save_frame(str(plan.mission), args[1], func(): cancel.pressed.emit())
		return
	await _save_frame(str(plan.mission), args[1])

func _save_frame(view: String, path: String, cleanup := Callable()) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var pic := root.get_texture().get_image()
	var result := pic.save_png(path)
	print("GAME_PREVIEW ", view, " ", pic.get_size(), " ", result)
	if cleanup.is_valid():
		cleanup.call()
		await process_frame
	quit(result)

func _preview_worker(game, worker_ref: Variant) -> int:
	return _find_vehicle(game,str(worker_ref)) if worker_ref is String else int(worker_ref)

func _find_vehicle(game, expected: String) -> int:
	return game.sim.workers.find_custom(func(w): return w.vehicle == expected)

func _tick_game(game, count: int) -> void:
	for i in count:
		if game.sim.finished or game.sim.failed:
			break
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()

func _visible_crystal_total(sim) -> int:
	var total: int = sim.crystals
	for cell in sim.piles:
		if not sim.fog_enabled or sim.revealed.has(cell):
			total += int(sim.piles[cell].get("crystal",0))
	return total

func _vec3(values: Array) -> Vector3:
	return Vector3(float(values[0]), float(values[1]), float(values[2]))

func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
