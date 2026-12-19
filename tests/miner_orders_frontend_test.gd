extends SceneTree
## Actual mouse clicks and Tool Store inspection in the first two tutorials.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("t01")
	game.set_process(false)
	var miner: Node3D = game.world.miners[0]
	var cursor: Vector2 = game.world.cam.unproject_position(miner.position + Vector3(0,0.41,0))
	_click(game, MOUSE_BUTTON_LEFT, cursor, true)
	assert(game._selected_miner == 0 and game.hud._miner_dock.visible)
	var cell := Vector2i(6,2)
	var screen: Vector2 = game.world.cam.unproject_position(Vector3(cell.x,0.0,cell.y))
	_click(game, MOUSE_BUTTON_RIGHT, screen, true)
	var drag := InputEventMouseMotion.new()
	drag.position = screen + Vector2(17,0)
	drag.relative = Vector2(17,0)
	drag.button_mask = MOUSE_BUTTON_MASK_RIGHT
	var old_orbit: float = game.world.orbit
	game.world._unhandled_input(drag)
	_click(game, MOUSE_BUTTON_RIGHT, drag.position, false)
	assert(game.world.orbit != old_orbit and game.sim.workers[0].state == "idle", "orbit drag does not issue orders")
	game.world.cam.position = Vector3(6,8,2.4)
	game.world.cam.look_at(Vector3(cell.x,0.0,cell.y))
	screen = game.world.cam.unproject_position(Vector3(cell.x,0.0,cell.y))
	_click(game, MOUSE_BUTTON_RIGHT, screen, true)
	_click(game, MOUSE_BUTTON_RIGHT, screen, false)
	assert(game.sim.workers[0].state == "direct_move" and game.sim.workers[0].target == cell)
	assert(not game.sim.move_goal_reached)
	game.world.render(game.sim)
	assert(game.world._movement_target.visible and game.world._movement_marks[0].visible)
	_tick(game,170)
	game._process(0.0)
	assert(game.sim.move_goal_reached and game.sim.workers[0].cell == cell)
	assert(not game.world._movement_target.visible and not game.world._lesson_beacon.visible)
	game.menu.mission_selected.emit("t02")
	assert(game._selected_miner == -1 and not game.hud._miner_dock.visible)
	game.world.miner_pressed.emit(0)
	assert(game.hud._miner_buttons["drill"][0].visible and not game.hud._miner_buttons["drill"][0].disabled)
	var tools_before: Array = game.sim.workers[0].get("tools",[])
	assert(tools_before.is_empty())
	game.hud._miner_buttons["drill"][0].pressed.emit()
	assert(game.sim.workers[0].get("tool_pending","") == "drill" and not game.sim.workers[0].get("tools",[]).has("drill"))
	assert(game.hud._miner_buttons["drill"][0].disabled)
	_tick(game,135)
	game._process(0.0)
	assert(game.sim.workers[0].get("tools",[]).has("drill"))
	var drill: Node3D = game.world.miners[0].get_node("Suit/ArmRight/GripRight/DrillTool")
	assert(drill.visible)
	for tool in ["shovel","hammer"]:
		game.hud._miner_buttons[tool][0].pressed.emit()
		_tick(game,135)
		game._process(0.0)
		assert(game.sim.workers[0].get("tools",[]).has(tool))
	assert(game.world.miners[0].get_node("Suit/ArmRight/GripRight/HammerTool").visible)
	print("MINER_ORDERS_FRONTEND_OK: real left/right clicks, no orders on drag, route in scene, Tool Store pickup and held art")
	quit(0)

func _click(game, button: MouseButton, at: Vector2, down: bool) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.position = at
	click.pressed = down
	game.world._unhandled_input(click)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()
