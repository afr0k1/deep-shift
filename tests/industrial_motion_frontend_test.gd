extends SceneTree

const Game := preload("res://game/main.tscn")
const POWER := Vector2i(2,8)
const AIR := Vector2i(2,7)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m10","m11","m12"]
	game.menu.mission_selected.emit("m13")
	assert(game.current_id == "m13")
	_order(game,"power_station",POWER)
	_order(game,"support_station",AIR)
	game._process(0.0)
	var depot: Node3D = game.world.buildings[game.sim.base].mechanism
	var station: Node3D = game.world.buildings[POWER].mechanism
	var support: Node3D = game.world.buildings[AIR].mechanism
	assert(depot.powered and station.powered and support.powered)
	assert(depot.has_node("RoofRotor") and station.has_node("ExciterRotor") and support.has_node("VentRotorLeft"))
	var angle: float = support.radians
	support._process(.20)
	assert(support.velocity > 0.1 and support.radians != angle)
	angle = support.radians
	game._open_pause_menu()
	support._process(.35)
	assert(support.radians == angle)
	game._close_pause_menu()
	_order(game,"dig",AIR)
	game.hud.structure_power_requested.emit()
	game._process(0)
	var rebuilt: Node3D = game.world.buildings[AIR].mechanism
	assert(rebuilt != support and not rebuilt.powered and rebuilt.radians == angle and rebuilt.velocity > 0.1)
	rebuilt._process(1.0)
	assert(is_zero_approx(rebuilt.velocity))
	print("INDUSTRIAL_MOTION_FRONTEND_OK: live powered equipment, local pause, smooth phase through off switch")
	quit(0)

func _order(game: Node, action: String, cell: Vector2i) -> void:
	game.hud.select_mode(action)
	game.world.tile_pressed.emit(cell)
