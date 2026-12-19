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
	game.menu.mission_selected.emit("m11")
	var dock := Vector2i(3,10)
	for seam in [Vector2i(2,6), Vector2i(4,6), Vector2i(6,6), Vector2i(5,7), Vector2i(6,8),
			Vector2i(5,9), Vector2i(2,2), Vector2i(4,2), Vector2i(6,2), Vector2i(8,2)]:
		_action(game,"dig",seam)
	# Wait for the actual funded stock, not the old excavation stopwatch.
	for i in 1150:
		if game.sim.crystals == 10 or game.sim.failed:
			break
		_tick(game,1)
	assert(game.sim.crystals == 10 and not game.sim.failed)
	var full_dock:bool="--full-dock" in OS.get_cmdline_user_args()
	for build in [["power_station",2,8],["support_station",2,7],["teleport_pad",2,9],["road",2,10]]:
		_action(game,build[0],Vector2i(build[1],build[2]))
	if full_dock:
		game.hud.select_mode("docks")
		game.hud.dock_orientation_requested.emit()
		assert(game.world.dock_preview_enabled and game._dock_facing==Vector2i.RIGHT)
		_action(game,"docks",dock)
		assert(game.sim.construction_sites.has(dock),game.sim.message)
		for _i in 1500:
			_tick(game,1)
			if game.sim.structures.has(dock) and game.sim.workers.all(func(w):return w.cell!=dock) and game.sim.workers.any(func(w):return w.state=="idle"):break
	else:
		_action(game,"docks",dock)
	assert(game.sim.structures.get(dock,{}).get("powered",false),game.sim.message)
	assert(game.hud._mode_selectable("vehicle_cargo_carrier"))
	var before: int = game.sim.crystals
	_action(game,"vehicle_cargo_carrier",dock)
	assert(game.sim.crystals == before and not game.sim.workers.any(func(w): return w.boarding_vehicle == "cargo_carrier"))
	_action(game,"dig",dock)
	assert(game.hud._transport_action.visible and not game.hud._transport_action.disabled)
	game.hud._transport_action.pressed.emit()
	_tick(game,160)
	assert(game.sim.workers.any(func(w): return w.get("sailor",false)))
	before = game.sim.crystals
	_action(game,"vehicle_cargo_carrier",dock)
	var sailor: int = game.sim.workers.find_custom(func(w): return w.boarding_vehicle == "cargo_carrier")
	assert(sailor >= 0 and game.sim.crystals == before - 4)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m11" and game.sim.workers[sailor].boarding_vehicle == "cargo_carrier")
	_tick(game,130)
	var vessel: Dictionary = game.sim.workers[sailor]
	assert(vessel.vehicle == "cargo_carrier" and vessel.sailor and game.sim.cells[vessel.cell] == "water")
	if full_dock:assert(vessel.ferry_home==Vector2i(4,10) and vessel.cell==Vector2i(4,10))
	assert(not game.sim.cargo_carrier_recovered and game.sim.crystals == before - 4)
	game.world.render(game.sim)
	assert(game.world.fleets[sailor].find_child("DeckCargo",true,false) != null)
	var next := Vector2i(-1,-1)
	var launch: Vector2i = vessel.cell
	for d in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
		var p: Vector2i = launch + d
		if game.sim.cells.get(p,"") == "water" and game.sim.revealed.has(p):
			next = p
			break
	assert(next != Vector2i(-1,-1))
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(sailor)
	game.world.ground_command.emit(next)
	_tick(game,60)
	assert(game.sim.workers[sailor].cell == next and game.sim.crystals == before - 4 and not game.sim.finished)
	print("CARRIER_COMMISSION_FRONTEND_OK: dock training, paid launch pending save, real controllable ferry")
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
