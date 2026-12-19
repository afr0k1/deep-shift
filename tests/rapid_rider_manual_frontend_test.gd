extends SceneTree
## Commission the boat in shipped m11; click a surveyed water route, reload and let the existing rescue finish.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m11")
	game.set_process(false)
	var dock := Vector2i(3,10)
	for seam in [Vector2i(2,6), Vector2i(4,6), Vector2i(6,6), Vector2i(5,7), Vector2i(6,8),
			Vector2i(5,9), Vector2i(2,2), Vector2i(4,2), Vector2i(6,2), Vector2i(8,2)]:
		_order(game,"dig",seam)
	_for(game,650)
	var full_dock:bool="--full-dock" in OS.get_cmdline_user_args()
	for build in [["power_station",2,8],["support_station",2,7],["teleport_pad",2,9],["road",2,10]]:
		_order(game,build[0],Vector2i(build[1],build[2]))
	if full_dock:
		game.hud.select_mode("docks")
		game.hud.dock_orientation_requested.emit()
		_order(game,"docks",dock)
		assert(game.sim.construction_sites.has(dock),game.sim.message)
		assert(_to(game,func():return game.sim.structures.has(dock) and game.sim.workers.all(func(w):return w.cell!=dock) and game.sim.workers.any(func(w):return w.state=="idle"),1500))
	else:
		_order(game,"docks",dock)
	_order(game,"dig",dock)
	game.hud._transport_action.pressed.emit()
	_for(game,165)
	_order(game,"vehicle_rider",dock)
	assert(_to(game,func(): return game.sim.workers.any(func(w): return w.vehicle == "rapid_rider"),250),game.sim.message)
	var index: int = game.sim.workers.find_custom(func(w): return w.vehicle == "rapid_rider")
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	assert(game._selected_vehicle == index and game.hud._rapid_mode_button.visible)
	game.hud.rapid_rider_mode_requested.emit()
	assert(game.sim.rapid_rider_manual(index))
	var water := Vector2i(7,10)
	game.world.render(game.sim)
	assert(not game.world.rescue.is_empty())
	for miner in game.world.rescue.values():
		assert(miner.has_node("RescueGroundMarker") and miner.get_node("RescueGroundMarker").position.y < 0.1)
	var point := Vector3(water.x,0,water.y)
	game.world.cam.position = point + Vector3(0,7,.65)
	game.world.cam.look_at(point)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.position = game.world.cam.unproject_position(point)
	click.pressed = true
	game.world._unhandled_input(click)
	click.pressed = false
	game.world._unhandled_input(click)
	assert(game.sim.workers[index].state == "rider_manual_move",game.sim.message)
	_for(game,12)
	var position: Vector2 = game.sim.workers[index].pos
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.workers[index].rider_manual)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.rapid_rider_manual(index) and game.sim.workers[index].pos == position)
	assert(_to(game,func(): return game.sim.workers[index].cell == water and game.sim.workers[index].state == "idle",160))
	assert(game.sim.water_rescued == 0)
	game.world.vehicle_pressed.emit(index)
	game.world.ground_command.emit(Vector2i(3,8))
	assert(game.sim.workers[index].cell == water and game.sim.workers[index].state == "idle")
	var shore := Vector2i(7,9)
	var stock: int = game.sim.crystals
	game.world.ground_command.emit(shore)
	assert(game._selected_miner == index and game.sim.workers[index].vehicle == "" and game.sim.workers[index].cell == shore)
	assert(game.sim.rapid_rider_berth(index) == water and game.hud._rapid_mode_button.visible and not game.hud._rapid_mode_button.disabled)
	game.world.render(game.sim)
	var moored: Node3D = game.world.moored_rapid_riders[index]
	assert(moored.position.x == water.x and moored.position.z == water.y and not moored.find_child("Driver",true,false).visible)
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.workers[index].rapid_berth == water)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.rapid_rider_berth(index) == water and game.sim.workers[index].cell == shore)
	game.world.miner_pressed.emit(index)
	game.hud.rapid_rider_mode_requested.emit()
	assert(game._selected_vehicle == index and game.sim.rapid_rider_manual(index) and game.sim.crystals == stock)
	game.world.render(game.sim)
	assert(not game.world.moored_rapid_riders.has(index))
	game.hud.rapid_rider_mode_requested.emit()
	assert(not game.sim.rapid_rider_manual(index))
	assert(_to(game,func(): return game.sim.workers[index].get("ferry_passenger",false),360))
	game.world.render(game.sim)
	var passenger := game.world.fleets[index].find_child("Passenger",true,false) as Node3D
	assert(passenger != null and passenger.is_visible_in_tree() and passenger.position.y > .17)
	game.world.vehicle_pressed.emit(index)
	assert(game.hud._rapid_mode_button.disabled and not game.sim.set_rapid_rider_manual(index,true))
	assert(_to(game,func(): return game.sim.water_rescued == 1,430) and game.sim.goal == 15 and not game.sim.finished)
	if full_dock:
		var rescued_index:int=game.sim.workers.size()-1
		assert(game.sim.workers[rescued_index].cell==dock and game.sim.workers[rescued_index].path.front()==Vector2i(2,10))
	print("RAPID_RIDER_MANUAL_FRONTEND_OK: native click, known water, saved empty berth, same sailor reboards, automatic rescue still works")
	quit(0)

func _order(game, command: String, cell: Vector2i) -> void:
	game.hud.select_mode(command)
	game.world.tile_pressed.emit(cell)

func _for(game, steps: int) -> void:
	for i in steps:
		game.sim.advance(.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()

func _to(game, predicate: Callable, frames: int) -> bool:
	for i in frames:
		if predicate.call(): return true
		_for(game,1)
	return predicate.call()
