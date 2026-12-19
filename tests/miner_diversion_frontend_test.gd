extends SceneTree
# Native mouse dispatch, using the active mission instead of a hand-built worker.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Sim := preload("res://game/mine_sim.gd")
const ICE_WALL := Vector2i(8,13)
const ICE_EXIT := Vector2i(4,15)
const DUET_WALL := Vector2i(11,3)
const DUET_EXIT := Vector2i(9,3)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m09")
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(ICE_WALL)
	for i in 200:
		_advance(game,0.05)
		if game.sim.workers.any(func(w):
			return w.target == ICE_WALL and w.state == "moving" and not w.path.is_empty() and not Vector2(w.pos).is_equal_approx(Vector2(w.cell))):
			break
	var index: int = game.sim.workers.find_custom(func(w): return w.target == ICE_WALL and w.state == "moving")
	assert(index >= 0)
	var driller: Dictionary = game.sim.workers[index]
	var in_flight: Vector2 = driller.pos
	assert(not in_flight.is_equal_approx(Vector2(driller.cell)))
	_select_by_mouse(game,index)
	assert(game._selected_miner == index)
	# Try the wall first. A failed route does not detach the worker from their job.
	_right_by_mouse(game,ICE_WALL,2.0)
	assert(driller.state == "moving" and driller.target == ICE_WALL and driller.pos == in_flight)
	assert(game.sim.queued.has(ICE_WALL))
	_right_by_mouse(game,ICE_EXIT)
	print("M09 manual move: ",driller.state, " / ",game.sim.message)
	if not (driller.state == "direct_move" and driller.target == ICE_EXIT):
		push_error("A valid native right-click refused to release the selected empty-handed driller.")
		quit(23)
		return
	assert(game.sim.queued.has(ICE_WALL) and driller.pos == in_flight)
	game.sim.advance(Sim.STEP)
	assert(Vector2(driller.pos).distance_to(in_flight) <= 0.06 and driller.pos != in_flight)
	var after_step: Vector2 = driller.pos
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m09" and game.sim.queued.has(ICE_WALL))
	assert(game.sim.workers[index].state == "direct_move" and game.sim.workers[index].pos == after_step)
	for i in 300:
		assert(game.sim.workers[index].state == "direct_move", "auto-dispatch must wait until the manual route arrives")
		_advance(game,0.05)
		if game.sim.workers[index].cell == ICE_EXIT: break
	assert(game.sim.workers[index].cell == ICE_EXIT)
	assert(game.sim.workers.any(func(w): return not is_same(w,game.sim.workers[index]) and w.target == ICE_WALL))
	# Once there is a sole actual operator, carry their partial calibrated
	# work on the wall across a second right-click and restore.
	for i in 260:
		index = game.sim.workers.find_custom(func(w): return w.target == ICE_WALL and w.state == "digging" and w.progress > 0.12)
		if index >= 0: break
		_advance(game,0.05)
	assert(index >= 0 and not game.sim.assisted_drill_work.has(ICE_WALL))
	var partial: float = game.sim.workers[index].progress
	_select_by_mouse(game,index)
	assert(game._selected_miner == index)
	_right_by_mouse(game,Vector2i(5,15))
	assert(game.sim.workers[index].state == "direct_move" and game.sim.assisted_drill_work[ICE_WALL] == partial)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.workers[index].state == "direct_move" and game.sim.assisted_drill_work[ICE_WALL] == partial)
	# Keep the queued face and the other operator while one member of a live duet leaves.
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m02")
	game.hud.priority_requested.emit("toggle_auto_collect")
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(DUET_WALL)
	_advance(game,0.35)
	assert(game.sim.request_drill_helper(DUET_WALL))
	for i in 700:
		_advance(game,0.05)
		if game.sim.workers.filter(func(w): return w.target == DUET_WALL and w.state == "digging" and w.path.is_empty()).size() == 2:
			break
	var ids: Array = range(game.sim.workers.size()).filter(func(i):
		return game.sim.workers[i].target == DUET_WALL and game.sim.workers[i].state == "digging" and game.sim.workers[i].path.is_empty())
	assert(ids.size() == 2)
	index = ids[0]
	var other: int = ids[1]
	var shared: float = game.sim.assisted_drill_work[DUET_WALL]
	var completed_walls := []
	game.sim.excavation_sound.connect(func(_cue,cell):
		if cell == DUET_WALL: completed_walls.append(cell))
	_select_by_mouse(game,index)
	assert(game._selected_miner == index)
	_right_by_mouse(game,DUET_EXIT)
	assert(game.sim.workers[index].state == "direct_move" and game.sim.workers[index].target == DUET_EXIT)
	assert(game.sim.workers[other].state == "digging" and game.sim.assisted_drill_work[DUET_WALL] == shared)
	assert(game.sim.queued.has(DUET_WALL))
	game.sim.advance(Sim.STEP)
	assert(is_equal_approx(game.sim.assisted_drill_work[DUET_WALL] - shared,Sim.STEP/6.4))
	for i in 260:
		_advance(game,0.05)
		if game.sim.cells.get(DUET_WALL) == "floor": break
	assert(game.sim.cells.get(DUET_WALL) == "floor" and not game.sim.assisted_drill_work.has(DUET_WALL))
	assert(completed_walls == [DUET_WALL], "the remaining operator completes the wall exactly once")
	# Highlighting a miner with his hands full must not throw away a live haul.
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m02")
	for i in 300:
		index = game.sim.workers.find_custom(func(w): return w.state == "hauling" and not w.cargo.is_empty())
		if index >= 0: break
		_advance(game,0.05)
	assert(index >= 0)
	var cargo: Array = game.sim.workers[index].cargo_units.duplicate()
	_select_by_mouse(game,index)
	assert(game._selected_miner == index)
	_right_by_mouse(game,Vector2i(4,4))
	assert(game.sim.workers[index].state == "hauling" and game.sim.workers[index].cargo_units == cargo)
	# Nor may an ordinary move discard a charge job.
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m06")
	game.hud.select_mode("dig")
	var approach := Vector2i(4,3)
	game.world.tile_pressed.emit(approach)
	for i in 600:
		if game.sim.cells.get(approach) == "floor": break
		_advance(game,0.05)
	assert(game.sim.cells.get(approach) == "floor")
	# Fresh Explosive Action now requires a real specialist at the upgraded Store.
	for i in 1600:
		if game.sim.ore >= 5 and game.sim.workers.all(func(w): return w.state == "idle"): break
		_advance(game,0.05)
	var depot := Vector2i(2,3)
	game.hud.select_mode("upgrade")
	game.world.tile_pressed.emit(depot)
	assert(game.sim.structures[depot].level == 2)
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(depot)
	assert(game.hud._explosives_action.visible and not game.hud._explosives_action.disabled)
	game.hud._explosives_action.pressed.emit()
	for i in 600:
		if game.sim.workers.any(func(w): return w.get("explosives_expert", false) and w.state == "idle"): break
		_advance(game,0.05)
	assert(game.sim.workers.any(func(w): return w.get("explosives_expert", false)))
	var charge := Vector2i(7,3)
	game.hud.select_mode("dynamite")
	game.world.tile_pressed.emit(charge)
	_advance(game,0.1)
	index = game.sim.workers.find_custom(func(w): return w.target == charge and w.state in ["moving","blasting"])
	assert(index >= 0)
	game.hud.select_mode("dig")
	_select_by_mouse(game,index)
	assert(game._selected_miner == index)
	_right_by_mouse(game,Vector2i(3,2))
	assert(game.sim.workers[index].target == charge and game.sim.blast_cells.has(charge))
	print("MINER_DIVERSION_FRONTEND_OK: real clicks, route, queue, solo/duet partial work, Continue, cargo and charge unaffected")
	quit(0)

func _advance(game, delta: float) -> void:
	game.sim.advance(delta)
	game._update_fog()
	game.world.render(game.sim)

func _select_by_mouse(game, i: int) -> void:
	game.world.render(game.sim)
	var miner: Node3D = game.world.miners[i]
	var at := miner.global_position + Vector3(0,0.4,0)
	_aim(game,at)
	_click(MOUSE_BUTTON_LEFT,game.world.cam.unproject_position(at),true)
	_click(MOUSE_BUTTON_LEFT,game.world.cam.unproject_position(at),false)

func _right_by_mouse(game, cell: Vector2i, height := 0.0) -> void:
	var at := Vector3(cell.x,height,cell.y)
	_aim(game,at)
	var screen: Vector2 = game.world.cam.unproject_position(at)
	assert(game.world._pick(screen) == cell, "reliably pick the actual scenery tile")
	_click(MOUSE_BUTTON_RIGHT,screen,true)
	_click(MOUSE_BUTTON_RIGHT,screen,false)

func _aim(game, at: Vector3) -> void:
	game.world.cam.position = at + Vector3(-0.15,8.0,0.93)
	game.world.cam.look_at(at)

func _click(button: MouseButton, screen: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.position = screen
	e.pressed = down
	root.push_input(e,true)
