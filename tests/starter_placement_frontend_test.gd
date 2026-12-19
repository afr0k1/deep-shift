extends SceneTree

const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	for id in ["m02","t03"]:
		game.hud.menu_requested.emit()
		game.menu.mission_selected.emit(id)
		assert(game.current_id == id and game.sim.classic_power)
		var m02: bool = id == "m02"
		var road := Vector2i(1,4) if m02 else Vector2i(3,3)
		var pad := Vector2i(1,3) if m02 else Vector2i(4,3)
		var plant := Vector2i(1,2) if m02 else Vector2i(5,3)
		var initial := Save.capture(id,game.sim)
		_hover(game,"power_station",road,"invalid")
		assert(initial == Save.capture(id,game.sim), "hover must not change save state")
		_click(game)
		assert(not game.sim.construction_sites.has(road), "invalid preview stops being merely informational at the same actual order")
		_hover(game,"road",road,"valid")
		_click(game)
		assert(game.sim.construction_sites.get(road,{}).get("kind","") == "road")
		_hover(game,"road",road,"invalid")
		assert(_run(game, func(): return game.sim.roads.get(road,false)))
		_hover(game,"teleport_pad",pad,"invalid")
		_click(game)
		assert(not game.sim.construction_sites.has(pad))
		_order(game,"upgrade",game.sim.base)
		_hover(game,"teleport_pad",pad,"valid")
		_click(game)
		assert(game.sim.construction_sites.get(pad,{}).get("kind","") == "teleport_pad")
		assert(_run(game, func(): return game.sim.structures.has(pad)))
		_order(game,"upgrade",pad)
		if m02:
			assert(game.sim.crystals < 2)
			_hover(game,"power_station",plant,"invalid")
			_click(game)
			assert(not game.sim.construction_sites.has(plant))
			assert(game.sim.preview_single_cell_placement(Campaign.PATH_TO_POWER_RESERVE,"road").is_empty(), "hidden tile has no result")
			_hover(game,"road",Campaign.PATH_TO_POWER_RESERVE,"")
			var c := Vector2i(8,4)
			var q := Vector2i(6,1)
			_order(game,"dig",c)
			_order(game,"dig",q)
			assert(_run(game, func(): return game.sim.crystals >= 2), "mine and carry two crystals via real jobs")
		_hover(game,"power_station",plant,"valid")
		_click(game)
		assert(game.sim.construction_sites.get(plant,{}).get("kind","") == "power_station")
		if not m02:
			assert(_run(game,func(): return game.sim.structures.get(plant,{}).get("powered",false)))
			assert(not game.sim.finished, "The construction lesson still needs its final upgrade.")
			_order(game,"upgrade",plant)
		assert(_run(game,func(): return game.sim.finished))
	print("STARTER_PLACEMENT_FRONTEND_OK m02/t03 camera hover, prerequisites, hidden cells, real clicking")
	quit(0)

func _hover(game, mode: String, cell: Vector2i, role: String) -> void:
	game.world.render(game.sim)
	game.hud.select_mode(mode)
	game.world.cam.position = Vector3(cell.x,9.0,cell.y+2.0)
	game.world.cam.look_at(Vector3(cell.x,0.0,cell.y))
	var event := InputEventMouseMotion.new()
	event.position = game.world.cam.unproject_position(Vector3(cell.x,0.02,cell.y))
	game.world._unhandled_input(event)
	game.world.update_dock_preview()
	var marks: Dictionary = game.world._dock_preview
	for key in ["valid","invalid","land","berth"]:
		var shown: bool = marks.has(key) and marks[key].visible
		assert(shown == (key == role), "%s %s expected %s, found %s=%s" % [mode,cell,role,key,shown])
	if not role.is_empty():
		assert(Vector2(game.world._dock_preview[role].position.x,game.world._dock_preview[role].position.z) == Vector2(cell))

func _click(game) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = game.world.last_mouse
	game.world._unhandled_input(event)

func _order(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _run(game, predicate: Callable) -> bool:
	for i in 2000:
		if predicate.call(): return true
		game.sim.advance(.05)
		if i % 4 == 0: game._update_fog()
	return false
