extends SceneTree
## Stock tutorial objective remains the fence; a cartoon pause is strictly optional.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(800,480)
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("t08")
	game.set_process(false)
	assert(root.get_visible_rect().size.y < 640)
	assert(game.world.pan.is_equal_approx(Vector3(0,0,2.1)))
	assert(is_equal_approx(game.world.top_camera_elevation,1.03) and is_equal_approx(game.world.orbit,-.08))
	var post := Vector2i(10,7)
	var fence := Vector2i(5,7)
	assert(game.sim.defense_alert_enabled and not game.sim.defense_alert_active)
	_order(game,"road",Vector2i(4,7))
	_order(game,"power_station",Vector2i(4,6))
	_order(game,"energy_fence",fence)
	assert(game.sim.structures[fence].powered and not game.sim.finished)
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(0)
	var freezer: Button = game.hud._miner_buttons["freezer"][0]
	assert(freezer.visible and not freezer.disabled)
	freezer.pressed.emit()
	assert(game.sim.workers[0].state == "fetching_tool" and not game.sim.workers[0].get("tools",[]).has("freezer"))
	assert(_to(game,func(): return game.sim.workers[0].get("tools",[]).has("freezer"),210))
	game.world.ground_command.emit(post)
	assert(_to(game,func(): return game.sim.workers[0].cell == post,230))
	game.hud.defense_alert_requested.emit()
	assert(game.sim.defense_alert_active)
	assert(_to(game,func(): return game.sim.monsters.any(func(m): return m.get("defense_frozen",0.0) > 0.0),350))
	var monster: Dictionary = game.sim.monsters[0]
	var held: Vector2 = monster.pos
	game.world.render(game.sim)
	assert(game.world._monster_models[0].get_node("ToyFrost").visible and not game.sim.finished and game.sim.monsters_repelled == 0)
	game.hud.defense_alert_requested.emit()
	_for(game,10)
	assert(not game.sim.defense_alert_active and monster.pos == held and monster.defense_frozen > 0.0)
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.monsters[0].defense_frozen > 0.0)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.monsters[0].pos == held and not game.sim.defense_alert_active)
	assert(game.world.pan.is_zero_approx() and is_equal_approx(game.world.orbit,-.20))
	assert(is_equal_approx(game.world.top_camera_elevation,game.world.CAMERA_ELEVATION))
	assert(_to(game,func(): return not game.sim.monsters[0].has("defense_frozen") and game.sim.monsters[0].pos != held,100))
	assert(_to(game,func(): return game.sim.finished,300) and game.sim.monsters_repelled == 1)
	assert(not game.sim.structures[game.sim.base].has("integrity"), "a powered fence intercepts the monster before store damage")
	root.size = Vector2i(1280,800)
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("t08")
	assert(root.get_visible_rect().size.y >= 640 and game.world.pan.is_zero_approx())
	assert(is_equal_approx(game.world.orbit,-.20) and is_equal_approx(game.world.top_camera_elevation,game.world.CAMERA_ELEVATION))
	print("T08_DEFENSE_ALERT_FRONTEND_OK: compact fresh fit, unchanged desktop & Continue, real tool, saved thaw, fence-only victory")
	quit(0)

func _order(game, action: String, cell: Vector2i) -> void:
	game.hud.select_mode(action)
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
