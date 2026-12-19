extends SceneTree
## Oresome: a powered GUI switch routes only actual fresh ore, not depot stock.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m18")
	game.set_process(false)
	var support := Vector2i(1,6)
	var refinery := Vector2i(2,9)
	var rear := refinery+Vector2i.DOWN
	var gap := Vector2i(2,8)
	_order(game,"dig",gap)
	_for(game,200)
	_order(game,"road",gap)
	_order(game,"dig",Vector2i(5,8))
	for c in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(3,4),Vector2i(5,4)]:
		_order(game,"dig",c)
	_for(game,540)
	_order(game,"upgrade",support)
	game.hud.select_mode("ore_refinery")
	assert(game.hud._refinery_orientation_active)
	assert(game._dock_facing==Vector2i.RIGHT)
	for rotation in 3: game.hud._dock_heading_button.pressed.emit()
	assert(game._dock_facing==Vector2i.UP)
	_order(game,"ore_refinery",refinery)
	_order(game,"dig",rear)
	assert(game._selected_structure==refinery and game.sim.structures[refinery].refinery_facing==Vector2i.UP)
	assert(game.hud._refinery_action.visible and not game.sim.refinery_auto_info(refinery).enabled)
	var stock: int = game.sim.ore
	game.hud.refinery_auto_requested.emit()
	assert(game.sim.refinery_auto_info(refinery).enabled)
	_for(game,30)
	assert(game.sim.ore == stock and game.sim.refinery_auto_info(refinery).input == 0 and game.sim.studs == 0)
	_move_idle(game,Vector2i(7,7))
	var seams := [Vector2i(5,6),Vector2i(7,6),Vector2i(7,8),Vector2i(8,8)]
	for c in seams:
		assert(game.sim.revealed.has(c) and game.sim.cells[c] == "ore","unavailable ore: %s" % c)
		_order(game,"dig",c)
	assert(_to(game,func(): return game.sim.refinery_auto_info(refinery).input == 4,800),game.sim.message)
	assert(game.sim.ore == stock and game.sim.studs == 0)
	game.hud.save_requested.emit()
	assert(Save.read_slot().version==Save.REFINERY_FOOTPRINT_VERSION and Save.read_slot().state.structures[refinery].auto_refine_ore == 4)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.refinery_back_owner(rear)==refinery and game.sim.refinery_auto_info(refinery).input == 4 and game.sim.ore == stock)
	_order(game,"dig",refinery)
	game.hud.refinery_auto_requested.emit()
	assert(not game.sim.refinery_auto_info(refinery).enabled and game.sim.refinery_auto_info(refinery).input == 4)
	game.hud.refinery_auto_requested.emit()
	_move_idle(game,Vector2i(9,7))
	_order(game,"dig",Vector2i(10,7))
	assert(_to(game,func(): return game.sim.cells[Vector2i(10,7)] in ["floor","rubble"],220))
	_move_idle(game,Vector2i(11,8))
	var final_seam := Vector2i(11,10)
	assert(game.sim.revealed.has(final_seam) and game.sim.cells[final_seam] == "ore")
	_order(game,"dig",final_seam)
	assert(_to(game,func(): return game.sim.workers.any(func(w): return w.state == "auto_refine_cast"),500))
	game.world.render(game.sim)
	assert(game.world._refinery_glows.has(refinery) and game.sim.studs == 0 and game.sim.workers.any(func(w): return w.state=="auto_refine_cast" and w.cell==gap))
	var casting:int=game.sim.workers.find_custom(func(w): return w.state=="auto_refine_cast")
	var progress:float=game.sim.workers[casting].progress
	game.hud.save_requested.emit()
	assert(Save.read_slot().version==Save.REFINERY_FOOTPRINT_VERSION)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.workers[casting].state=="auto_refine_cast" and game.sim.workers[casting].progress==progress)
	assert(game.sim.refinery_back_owner(rear)==refinery)
	assert(_to(game,func(): return game.sim.workers.any(func(w): return w.state == "auto_refine_return"),100))
	game.world.render(game.sim)
	assert(game.world.miners.any(func(m): return m.has_node("StudCargo") and m.get_node("StudCargo").visible))
	assert(_to(game,func(): return game.sim.studs == 1,160) and game.sim.ore == stock)
	assert(not game.sim.finished and game.sim.goal == 35)
	print("REFINERY_AUTO_FRONTEND_OK: new ore only, 4/5 saved, physical casting, return and goal unchanged")
	quit(0)

func _order(game, command: String, cell: Vector2i) -> void:
	game.hud.select_mode(command)
	game.world.tile_pressed.emit(cell)

func _move_idle(game, cell: Vector2i) -> void:
	var worker: int = game.sim.workers.find_custom(func(w): return w.state == "idle" and w.vehicle.is_empty())
	assert(worker >= 0)
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(worker)
	game.world.ground_command.emit(cell)
	assert(_to(game,func(): return game.sim.workers[worker].cell == cell,280),game.sim.message)

func _for(game, steps: int) -> void:
	for i in steps:
		game.sim.advance(0.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()

func _to(game, condition: Callable, frames: int) -> bool:
	for i in frames:
		if condition.call(): return true
		_for(game,1)
	return condition.call()
