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
	game.menu.mission_selected.emit("m20")
	var truck := Vector2i(17,15)
	assert(not game.sim.revealed.has(truck) and not game.world.parked.has(truck))
	game.world.vehicle_pressed.emit(0)
	game.hud._parking_action.pressed.emit()
	for gate in [Vector2i(7,14)]:
		_action(game,"dig",gate)
		for frame in 360:
			if game.sim.cells[gate] != "wall": break
			_tick(game,1)
		assert(game.sim.cells[gate] in ["rubble","floor"])
	_board(game,Vector2i(9,14))
	for gate in [Vector2i(14,14),Vector2i(21,14)]:
		_action(game,"dig",gate)
		_tick(game,220)
	assert(game.sim.revealed.has(truck) and game.sim.parked_vehicles[truck].kind == "small_truck")
	var parked_digger := Vector2i(17,14)
	_move(game,0,parked_digger,100)
	game.world.vehicle_pressed.emit(0)
	game.hud._parking_action.pressed.emit()
	_board(game,truck)
	assert(game.sim.workers[0].vehicle == "small_truck" and game.sim.workers[0].driver
		and game.sim.parked_vehicles[parked_digger].kind == "small_digger")
	_move(game,0,Vector2i(22,14),120)
	assert(game.sim.workers[1].vehicle == "cargo_carrier")
	game.world.vehicle_pressed.emit(1)
	assert(game.hud._carrier_load.visible and not game.hud._carrier_load.disabled)
	game.hud._carrier_load.pressed.emit()
	_tick(game,6)
	game.world.render(game.sim)
	assert(game.sim.workers[1].carrier_passenger == 0 and game.sim.workers[0].vehicle == "small_truck")
	assert(game.world.miners[0].get_parent() == game.world.fleets[1].find_child("DeckCargo",true,false))
	_move(game,1,Vector2i(24,14),7)
	var crossing: Vector2 = game.sim.workers[1].pos
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.workers[1].pos == crossing and game.sim.workers[1].carrier_passenger == 0
		and game.sim.workers[0].vehicle == "small_truck")
	_tick(game,50)
	_move(game,1,Vector2i(25,14),0)
	assert(not game.sim.workers[1].has("carrier_passenger") and game.sim.workers[0].cell == Vector2i(25,14),
		"unload failure: %s carrier=%s truck=%s" % [game.sim.message,game.sim.workers[1].cell,game.sim.workers[0].cell])
	_move(game,0,Vector2i(26,14),80)
	assert(game.sim.finished and game.sim.recovered_hq and game.sim.workers[0].vehicle == "small_truck"
		and game.sim.delivered_crystals == 0 and game.sim.parked_vehicles.has(parked_digger))
	if "report" in OS.get_cmdline_user_args() or "report-before" in OS.get_cmdline_user_args():await preload("res://tests/support/expedition_story_checks.gd").show(self,game,"truck")
	print("CARRIER_TRUCK_FRONTEND_OK: found and boarded a real truck, crossed, continued and unloaded")
	quit(0)

func _action(game, action: String, cell: Vector2i) -> void:
	game.hud.select_mode(action)
	game.world.tile_pressed.emit(cell)

func _board(game, cell: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(0)
	game.world.tile_pressed.emit(cell)
	assert(game.hud._parking_action.visible and not game.hud._parking_action.disabled)
	game.hud._parking_action.pressed.emit()
	_tick(game,90)

func _move(game, index: int, cell: Vector2i, frames: int) -> void:
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	game.world.ground_command.emit(cell)
	_tick(game,frames)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
