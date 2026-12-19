extends SceneTree
## Start from a real earlier save and mine the workshop costs in the live mission.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const FIXTURE := "res://tests/fixtures/pre_large_cutter_scanner_m24_v31.rrs"
const WORKSHOP := Vector2i(2, 8)
const ORE_GATE := Vector2i(13, 5)
const ORE_PILE := Vector2i(16, 5)
var game

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	var old := Save.read_slot(FIXTURE)
	assert(old.version == 31 and old.mission_id == "m24" and old.state.ore == 11)
	assert(game._restore_mission_slot(old))
	var index: int = game.sim.workers.find_custom(func(w): return w.vehicle == "large_laser_cutter")
	assert(index >= 0 and not game.sim.workers[index].has("cutter_scanner"))
	assert(game.sim.workers[index].crusher_pulses == 3 and game.sim.geology_contacts().is_empty())
	assert(game.sim.revealed.has(ORE_GATE) and not game.sim.revealed.has(ORE_PILE))
	_action("dig", ORE_GATE)
	assert(_wait(func(): return game.sim.revealed.has(ORE_PILE), 40.0))
	_action("collect", ORE_PILE)
	assert(_wait(func(): return game.sim.ore >= 31, 130.0), "real ore delivery must fund the workshop and the scanner")
	for tile in [Vector2i(1,7),Vector2i(1,8)]:
		_action("road",tile)
		assert(game.sim.roads.get(tile,false),game.sim.message)
	game.hud.select_mode("upgrade_station")
	while game._dock_facing!=Vector2i.LEFT: game.hud.dock_orientation_requested.emit()
	var crystals: int = game.sim.crystals
	var ore: int = game.sim.ore
	_action("upgrade_station", WORKSHOP)
	assert(_wait(func(): return game.sim.structures.get(WORKSHOP, {}).get("powered", false), 28.0))
	assert(game.sim.ore == ore - 20 and game.sim.crystals == crystals - 3)
	ore -= 20
	crystals -= 3
	_select_rig(index)
	assert(game.hud._vehicle_action.visible and not game.hud._vehicle_action.disabled)
	assert(game.hud._vehicle_action.text.contains("5 руды") and game.hud._vehicle_info.text.contains("Сканер"))
	game.hud._vehicle_action.pressed.emit()
	assert(game.sim.ore == ore - 5 and game.sim.crystals == crystals)
	assert(game.sim.workers[index].state == "upgrading_vehicle" and not game.sim.workers[index].has("cutter_scanner"))
	# Arriving at a dark station queues the paid service; it cannot grant the upgrade early.
	_action("dig", WORKSHOP)
	assert(game.hud._power_action.visible)
	game.hud._power_action.pressed.emit()
	assert(not game.sim.structures[WORKSHOP].powered)
	assert(_wait(func(): return game.sim.workers[index].path.is_empty(), 28.0))
	game.sim.advance(4.0)
	assert(game.sim.workers[index].state == "upgrading_vehicle" and not game.sim.workers[index].has("cutter_scanner"))
	assert(game.sim.workers[index].crusher_pulses == 3)
	_continue()
	assert(game.sim.workers[index].state == "upgrading_vehicle" and not game.sim.workers[index].has("cutter_scanner"))
	assert(not game.sim.structures[WORKSHOP].powered and game.sim.ore == ore - 5 and game.sim.crystals == crystals, "stable stock %s/%s and power %s" % [game.sim.ore, game.sim.crystals, game.sim.structures[WORKSHOP].powered])
	_action("dig", WORKSHOP)
	game.hud._power_action.pressed.emit()
	assert(game.sim.structures[WORKSHOP].powered)
	assert(_wait(func(): return game.sim.workers[index].get("cutter_scanner", false), 6.0))
	assert(game.sim.workers[index].crusher_pulses == 3 and not game.sim.workers[index].has("vehicle_upgraded"))
	assert(_wait(func():return game.sim.workers[index].state=="idle",8.0))
	assert(game.sim.ore == ore - 5 and game.sim.crystals == crystals)
	_select_rig(index)
	assert(game.hud._vehicle_action.disabled)
	game.sim.request_vehicle_upgrade(index)
	assert(game.sim.ore == ore - 5)
	var miner: Dictionary = game.sim.workers[index]
	var in_range: Vector2i = miner.cell + Vector2i(5, 0)
	var out_range: Vector2i = miner.cell + Vector2i(6, 0)
	var cells: Dictionary = game.sim.cells.duplicate()
	var revealed: Dictionary = game.sim.revealed.duplicate()
	game.sim.cells[in_range] = "crystal"
	game.sim.cells[out_range] = "ore"
	game.sim.revealed.erase(in_range)
	var hidden_before: Dictionary = game.sim.revealed.duplicate()
	var contacts: Dictionary = game.sim.geology_contacts()
	assert(contacts.get(in_range) == "crystal" and not contacts.has(out_range))
	assert(game.sim.revealed == hidden_before, "scanner reports resources, never uncovers terrain")
	game.sim.revealed.erase(miner.cell)
	assert(game.sim.geology_contacts().is_empty(), "a hidden scanner cannot report remotely")
	game.sim.revealed = revealed
	miner.state = "evacuated"
	assert(game.sim.geology_contacts().is_empty())
	miner.state = "idle"
	game.sim.cells = cells
	var actual_contacts: Dictionary = game.sim.geology_contacts()
	assert(not actual_contacts.is_empty())
	_continue()
	assert(game.sim.workers[index].cutter_scanner and game.sim.workers[index].crusher_pulses == 3)
	assert(game.sim.geology_contacts() == actual_contacts and game.sim.crystals == crystals and game.sim.ore == ore - 5)
	_select_rig(index)
	if "--screenshot" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		var cell: Vector2i = game.sim.workers[index].cell
		game._view_action("radar")
		game.world.focus_cell(cell, 6.8)
		var focus := Vector3(cell.x, 0.3, cell.y)
		game.world.cam.position = focus + Vector3(3.2, 7.5, 4.7)
		game.world.cam.look_at(focus)
		game.world.refresh_cutaway()
		for i in 5: await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1]) == OK)
	assert(game.sim.request_return_vehicle(index))
	assert(not game.sim.workers[index].has("cutter_scanner") and not game.sim.workers[index].has("crusher_pulses"))
	assert(game.sim.geology_contacts().is_empty())
	print("LARGE_CUTTER_SCANNER_FRONTEND_OK authentic v31, real ore, paid station, radius5, unchanged fog and fuel, save/restore and vehicle return")
	quit(0)

func _continue() -> void:
	assert(game._save_current_mission())
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m24" and game.world.visible)

func _select_rig(index: int) -> void:
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	assert(game._selected_vehicle == index)

func _action(mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _wait(pred: Callable, seconds: float) -> bool:
	for i in ceili(seconds / 0.1):
		if pred.call():
			game._process(0.0)
			return true
		game.sim.advance(0.1)
		game._update_fog()
	return pred.call()
