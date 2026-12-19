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
	game.menu.mission_selected.emit("m24")
	var super_pad := Vector2i(3,9)
	var support := Vector2i(2,7)
	for order in [["reinforce",5,7],["power_station",3,7],["support_station",2,7],["teleport_pad",2,6],["upgrade",2,7],["energy_fence",4,8]]:
		_action(game,order[0],Vector2i(order[1],order[2]))
	_tick(game,105)
	_action(game,"dig",support)
	game.hud._transport_action.pressed.emit()
	for seam in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(10,2),
			Vector2i(12,2),Vector2i(3,4),Vector2i(5,4),Vector2i(7,4)]:
		_action(game,"dig",seam)
	_tick(game,685)
	for i in game.sim.workers.size():
		if game.sim.workers[i].cell == super_pad:
			game.world.miner_pressed.emit(i)
			game.world.ground_command.emit(Vector2i(1,8))
			_tick(game,120)
	for tile in [Vector2i(4,9),Vector2i(4,10)]:
		for i in game.sim.workers.size():
			if game.sim.workers[i].cell in [tile,Vector2i(3,10),super_pad]:
				_action(game,"dig",game.sim.workers[i].cell)
				game.world.miner_pressed.emit(i)
				game.world.ground_command.emit(Vector2i(1,8))
				_tick(game,100)
		_action(game,"road",tile)
		assert(game.sim.roads.get(tile,false),"%s %s stock %s" % [tile,game.sim.message,game.sim.ore])
	_action(game,"super_teleport",super_pad)
	assert(game.sim.structures.get(super_pad,{}).has("super_facing"),game.sim.message)
	assert(game.sim.structures.get(super_pad,{}).get("powered",false),game.sim.message)
	var stock: int = game.sim.crystals
	_action(game,"vehicle_large_laser_cutter",super_pad)
	assert(game.sim.crystals == stock)
	_action(game,"upgrade",super_pad)
	var commissioned_stock:=Vector2i(game.sim.ore,game.sim.crystals)
	var ordinary_pad:=Vector2i(2,6)
	var service:=Vector2i(2,7)
	for dependency in [ordinary_pad,service]:
		game.sim.toggle_structure_power(dependency)
		_action(game,"vehicle_large_laser_cutter",super_pad)
		assert(Vector2i(game.sim.ore,game.sim.crystals)==commissioned_stock and not game.sim.workers.any(func(w):return w.boarding_vehicle=="large_laser_cutter"))
		game.sim.toggle_structure_power(dependency)
	_action(game,"vehicle_large_laser_cutter",super_pad)
	var pending:int=game.sim.workers.find_custom(func(w):return w.boarding_vehicle=="large_laser_cutter")
	assert(pending>=0 and game.sim.workers[pending].boarding_cost==Vector2i(0,4))
	assert(Vector2i(game.sim.ore,game.sim.crystals)==commissioned_stock-Vector2i(0,4))
	game.sim.toggle_structure_power(service)
	for _i in 200:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[pending].boarding_vehicle=="":break
	assert(game.sim.workers[pending].vehicle=="" and Vector2i(game.sim.ore,game.sim.crystals)==commissioned_stock)
	_tick(game,5);assert(Vector2i(game.sim.ore,game.sim.crystals)==commissioned_stock)
	game.sim.toggle_structure_power(service)
	_action(game,"vehicle_large_laser_cutter",super_pad)
	_tick(game,145)
	var index: int = game.sim.workers.find_custom(func(w): return w.vehicle == "large_laser_cutter")
	assert(index >= 0 and game.sim.crystals == stock - 4 and game.sim.workers[index].driver)
	game.world.render(game.sim)
	var rig: Node3D = game.world.fleets[index]
	assert(rig.find_child("BeamOrigin",true,false) != null and rig.find_child("Driver",true,false) != null
			and rig.find_child("DrillHead",true,false) == null)
	var post := Vector2i(9,6)
	var wall := Vector2i(10,6)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	game.world.ground_command.emit(post)
	_tick(game,250)
	assert(game.sim.workers[index].cell == post and game.sim.cells[wall] == "hard_rock")
	_action(game,"dig",wall)
	_tick(game,55)
	assert(game.sim.cells[wall] == "hard_rock")
	if game.sim.queued.has(wall):
		game.world.tile_pressed.emit(wall)
	game.world.render(game.sim)
	game.world.vehicle_pressed.emit(index)
	assert(game.hud._scout_status.text == "Импульсы: 4 за 1 ЭК")
	_action(game,"crusher_beam",wall)
	assert(game.sim.cells[wall] == "floor" and game.sim.crystals == stock - 5
			and game.sim.workers[index].crusher_pulses == 3 and game.world.has_node("CrusherMiningPulse"))
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m24" and game.sim.workers[index].vehicle == "large_laser_cutter"
			and game.sim.workers[index].crusher_pulses == 3)
	assert(game.sim.vehicle_return_value(index) == 4 and game.sim.workers[index].cell == post)
	game.world.vehicle_pressed.emit(index)
	game.sim.set_auto_collect(false)
	assert(game.hud._return_action.visible and not game.hud._return_action.disabled)
	game.hud.vehicle_return_requested.emit()
	assert(game.world.has_node("VehicleDeparture") and game._selected_miner == index)
	assert(game.sim.workers[index].vehicle == "" and game.sim.workers[index].driver
			and game.sim.workers[index].cell == post and not game.sim.workers[index].has("crusher_pulses"))
	assert(game.sim.crystals == stock - 5 and game.sim.piles.get(post,{}).get("crystal",0) == 4
			and not game.sim.request_return_vehicle(index))
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m24" and game.sim.piles.get(post,{}).get("crystal",0) == 4
			and game.sim.workers[index].vehicle == "")
	print("M24_HEAVY_PREREQUISITES_OK: no debit when dependencies off, once-only cancellation refund, genuine landing; LARGE_LASER_CUTTER_FRONTEND_OK: heavy pad, four-use charge, mid-charge resume and physical return at exact dry tile")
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
