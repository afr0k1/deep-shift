extends SceneTree

const Game := preload("res://game/main.tscn")
const POWER := Vector2i(1,3)
const AIR := Vector2i(1,4)
const PAD := Vector2i(2,4)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(800,480)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.menu.mission_selected.emit("t04")
	assert(game.current_id == "t04" and not game.sim.auto_collect)
	assert(_hint(game).contains("электростанцию") and _hint(game).contains("(3)"))
	_order(game, "power_station", POWER)
	assert(game.sim.structures.get(POWER,{}).get("powered",false) and _hint(game).contains("станцию воздуха"))
	_order(game, "support_station", AIR)
	assert(game.sim.structures.get(AIR,{}).get("powered",false) and _hint(game).contains("телеплощадку"))
	_order(game, "teleport_pad", PAD)
	assert(game.sim.structures.get(PAD,{}).get("powered",false) and _hint(game).contains("«Обучить»"))
	_order(game, "dig", AIR)
	game.hud.transport_training_requested.emit()
	assert(_hint(game).contains("закончит обучение"))
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id=="t04" and _hint(game).contains("закончит обучение"))
	assert(_until(game,func(): return game.sim.workers.any(func(w): return w.get("driver",false)),65.0))
	assert(_hint(game).contains("Закажите самосвал"))
	_order(game, "vehicle_truck", PAD)
	assert(_hint(game).contains("идёт за самосвалом"))
	assert(_until(game,func(): return game.sim.workers.any(func(w): return w.vehicle == "small_truck"),65.0))
	assert(_hint(game).contains("Пробурите стену"))
	_order(game, "dig", Vector2i(9,2))
	_order(game, "dig", Vector2i(10,2))
	_order(game, "dig", Vector2i(9,3))
	_order(game, "dig", Vector2i(10,3))
	assert(_until(game,func(): return game.sim.piles.size()>=2,140.0))
	assert(_hint(game).contains("автосбор"))
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(_hint(game).contains("самосвала") or _hint(game).contains("в рейсе"))
	assert(_until(game,func():return game.sim.truck_delivered>=2,220.0))
	assert(not game.sim.finished and _hint(game).contains("доки"))
	print("T04_LIVE_HINT_OK: power, support, pad, driver, truck, real two deliveries by alternate route")
	quit(0)

func _hint(game) -> String:
	game._sync_structure_inspection()
	return game.hud._objective.text

func _order(game,mode,tile) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(tile)

func _until(game,condition:Callable,max_seconds:float) -> bool:
	for i in ceili(max_seconds/.05):
		if condition.call(): return true
		if game.sim.failed: return false
		game.sim.advance(.05)
	return condition.call()
