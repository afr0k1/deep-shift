extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m18")
	var pad := Vector2i(1,8)
	var support := Vector2i(1,6)
	var gap := Vector2i(2,8)
	_action(game,"dig",gap)
	_tick(game,200)
	_action(game,"road",gap)
	assert(game.sim.structures[pad].powered)
	_action(game,"energy_fence",Vector2i(2,9))
	_action(game,"dig",support)
	game.hud._transport_action.pressed.emit()
	for seam in [Vector2i(5,8),Vector2i(2,2),Vector2i(4,2),Vector2i(6,2)]:
		_action(game,"dig",seam)
	_tick(game,565)
	var supply: int = game.sim.crystals
	assert(supply >= 4 and game.sim.workers.any(func(w): return w.get("driver",false)))
	_action(game,"vehicle_small_laser_cutter",pad)
	assert(game.sim.crystals == supply and not game.sim.workers.any(func(w): return w.boarding_vehicle == "small_laser_cutter"))
	_action(game,"upgrade",pad)
	_action(game,"vehicle_small_laser_cutter",pad)
	_tick(game,130)
	var index: int = game.sim.workers.find_custom(func(w): return w.vehicle == "small_laser_cutter")
	assert(index >= 0 and game.sim.crystals == supply - 3 and game.sim.workers[index].driver)
	game.world.render(game.sim)
	var rig: Node3D = game.world.fleets[index]
	assert(rig.find_child("BeamOrigin",true,false) != null and rig.find_child("DrillHead",true,false) == null)
	var post := Vector2i(9,6)
	var wall := Vector2i(10,6)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	game.world.ground_command.emit(post)
	_tick(game,230)
	assert(game.sim.workers[index].cell == post and game.sim.cells[wall] == "hard_rock")
	_action(game,"dig",wall)
	_tick(game,50)
	assert(game.sim.cells[wall] == "hard_rock" and game.sim.workers[index].state == "idle", "no mechanical drill")
	if game.sim.queued.has(wall):
		game.world.tile_pressed.emit(wall)
	game.world.render(game.sim)
	game.world.vehicle_pressed.emit(index)
	assert(game.hud._scout_status.text == "Импульсы: 2 за 1 ЭК")
	_action(game,"crusher_beam",wall)
	assert(game.sim.cells[wall] in ["floor","rubble"] and game.sim.workers[index].crusher_pulses == 1
		and game.sim.crystals == supply - 4 and game.world.has_node("CrusherMiningPulse"))
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m18" and game.sim.workers[index].vehicle == "small_laser_cutter"
		and game.sim.workers[index].crusher_pulses == 1)
	print("MOBILE_LASER_CUTTER_FRONTEND_OK: two-use mining charge, native model and checkpoint")
	quit(0)

func _action(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
