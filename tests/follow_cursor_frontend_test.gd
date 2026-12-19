extends SceneTree
# Drive the actual game Window with keyboard and camera-projected pointer events.
const Game := preload("res://game/main.tscn")
const GraphicsTestPreferences := preload("res://game/graphics_settings.gd")
const Campaign := preload("res://missions/campaign.gd")
const DIRECTIONS := [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]
const UNSURVEYED := Vector2i(-1,-1)
var _game
func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	root.size = Vector2i(1280,720)
	_game = Game.instantiate()
	root.add_child(_game)
	await process_frame
	_game.set_process(false)
	_game.completed = Campaign.PLAYABLE.keys()
	_game.menu.mission_selected.emit("m02")
	var world = _game.world
	var sim = _game.sim
	assert(sim.workers.size() >= 2 and world.camera_worker == 0)
	_game.hud.priority_requested.emit("toggle_auto_collect")
	_pick_miner(1)
	assert(_game._selected_miner == 1)
	var w: Dictionary = sim.workers[1]
	var origin: Vector2i = w.cell
	var overview_pan: Vector3 = world.pan
	_key(KEY_UP)
	assert(world.pan != overview_pan and w.state == "idle" and w.cell == origin, "Top-view arrows still pan")
	_key(KEY_F2)
	assert(world.view_mode == "shoulder")
	if OS.get_cmdline_user_args().has("--baseline"):
		assert(world.camera_worker != 1)
		var prev := world.cam.global_transform as Transform3D
		_key(KEY_LEFT)
		_key(KEY_UP)
		assert(world.cam.global_transform == prev and w.state == "idle")
		print("FOLLOW_CURSOR_BASELINE_GAP: F2 stayed on miner 0; arrows inert with miner 1 selected")
		quit(0)
		return
	assert(world.camera_worker == 1)
	var heading: Vector2i = _visible_heading()
	_key(KEY_LEFT)
	assert(_visible_heading() == heading)
	var turned: Vector2i = DIRECTIONS[(DIRECTIONS.find(heading)+1)%4]
	var yaw: float = world._follow_yaw
	_game.graphics.set_preferences({"orbit_speed": GraphicsTestPreferences.CAMERA_SPEED_MIN})
	world.orbit_speed_scale = float(_game.graphics.snapshot().orbit_speed) / 100.0
	world.render(sim)
	var slow := absf(angle_difference(yaw, world._follow_yaw))
	world._follow_yaw = yaw
	_game.graphics.set_preferences({"orbit_speed": GraphicsTestPreferences.CAMERA_SPEED_MAX})
	world.orbit_speed_scale = float(_game.graphics.snapshot().orbit_speed) / 100.0
	world.render(sim)
	assert(absf(angle_difference(yaw, world._follow_yaw)) > slow and slow > 0.0)
	world.orbit_speed_scale = 1.0
	for i in 35: world.render(sim)
	assert(_visible_heading() == turned)
	_key(KEY_RIGHT)
	for i in 35: world.render(sim)
	assert(_visible_heading() == heading)
	var first: Vector2i = _choose_walkable_neighbour(w.cell)
	assert(first != UNSURVEYED)
	_face(first-w.cell)
	var move_origin: Vector2 = w.pos
	var keep_stock: int = sim.ore
	var keep_tasks: Array = sim.queued.duplicate()
	_key(KEY_UP)
	assert(w.state == "direct_move" and w.target == first and w.path == [first] and w.pos == move_origin)
	_key(KEY_DOWN)
	assert(w.target == first and w.path == [first], "new arrows must not teleport or interrupt the last step")
	assert(_tick_until(func(): return w.state == "idle"))
	assert(w.cell == first and sim.ore == keep_stock and sim.queued == keep_tasks)
	_key(KEY_F3)
	assert(world.view_mode == "eye" and world.camera_worker == 1)
	_key(KEY_DOWN)
	assert(w.state == "direct_move" and w.target == origin, "Backward uses the captured view heading")
	assert(_tick_until(func(): return w.state == "idle"))
	assert(w.cell == origin)
	assert(_visible_heading() == first-origin, "Walking backwards must not flip heading")
	# Hide a neighbor without otherwise changing terrain; arrows must not sense/reveal it.
	var previous_vis: bool = sim.revealed.has(first)
	sim.revealed.erase(first)
	world.render(sim)
	_key(KEY_UP)
	assert(w.state == "idle" and w.cell == origin and not sim.revealed.has(first) and sim.queued == keep_tasks)
	if previous_vis: sim.revealed[first] = true
	world.render(sim)
	# Modal ownership and active UI focus take priority over follow input.
	_key(KEY_SPACE)
	assert(_game.paused)
	_key(KEY_UP)
	assert(w.state == "idle" and w.cell == origin)
	_key(KEY_SPACE)
	_key(KEY_ESCAPE)
	assert(_game.pause_menu.visible)
	_key(KEY_UP)
	assert(w.state == "idle" and w.cell == origin)
	_key(KEY_F10)
	assert(_game.graphics_menu.visible)
	_key(KEY_UP)
	assert(w.state == "idle" and w.cell == origin)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	assert(not _game.pause_menu.visible and not _game.graphics_menu.visible and not _game.paused)
	var edit := LineEdit.new()
	root.add_child(edit)
	edit.grab_focus()
	_key(KEY_UP)
	assert(w.state == "idle" and w.cell == origin)
	edit.release_focus()
	root.remove_child(edit)
	edit.queue_free()
	# Switching spectator with Tab does not secretly move the original selection or newly observed miner.
	_key(KEY_TAB)
	assert(world.camera_worker != 1)
	var others_before: Array = sim.workers.map(func(worker): return [worker.state,worker.target])
	_key(KEY_UP)
	assert(sim.workers.map(func(worker): return [worker.state,worker.target]) == others_before)
	_key(KEY_F1)
	assert(_assert_busy_wall())
	assert(_assert_loaded())
	assert(_assert_hover())
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[-1].ends_with(".png") and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1]) == OK)
	print("FOLLOW_CURSOR_FRONTEND_OK: top pan, selected shoulder/eye, forward/back/turn, busy cargo, no fog reveal, modal/text focus, vehicle shore")
	quit(0)
func _assert_busy_wall() -> bool:
	_game.menu.mission_selected.emit("m02")
	var sim = _game.sim
	var wall := Vector2i(11,3)
	_act("dig",wall)
	assert(_tick_until(func(): return sim.workers.any(func(w): return w.state == "digging" and w.target==wall)))
	var i: int = sim.workers.find_custom(func(w): return w.state == "digging" and w.target==wall)
	_pick_miner(i)
	assert(_game._selected_miner == i)
	var w: Dictionary = sim.workers[i]
	_key(KEY_F2)
	_key(KEY_UP)
	_key(KEY_LEFT)
	assert(w.state == "digging" and w.target==wall and sim.queued.has(wall) and _game.world._cursor_heading_owner == -1)
	return true
func _assert_loaded() -> bool:
	# Mine an actual authored resource, not a fictional cargo/state fixture.
	var sim = _game.sim
	_key(KEY_F1)
	_act("dig",Vector2i(8,4))
	assert(_tick_until(func(): return sim.workers.any(func(w): return w.state=="hauling" and not w.cargo.is_empty()),1100))
	_key(KEY_F1)
	var i: int = sim.workers.find_custom(func(w): return w.state=="hauling" and not w.cargo.is_empty())
	var w: Dictionary = sim.workers[i]
	# This scenario has several actors at the same pickup. Use the same HUD
	# selection signal; the earlier foot and vehicle cases exercise picking.
	_game.world.miner_pressed.emit(i)
	assert(_game._selected_miner == i)
	_key(KEY_F3)
	var before := [w.cargo,w.target,w.state,w.path.duplicate()]
	_key(KEY_UP)
	_key(KEY_RIGHT)
	assert([w.cargo,w.target,w.state,w.path] == before and _game.world._cursor_heading_owner == -1)
	return true
func _assert_hover() -> bool:
	_game.menu.mission_selected.emit("m12")
	var sim = _game.sim
	var world = _game.world
	var pad := Vector2i(2,9)
	var shore := Vector2i(9,8)
	var river := Vector2i(10,8)
	_act("power_station",Vector2i(2,8))
	_act("support_station",Vector2i(2,7))
	_act("teleport_pad",pad)
	_act("dig",Vector2i(2,7))
	_game.hud._transport_action.pressed.emit()
	_tick(100)
	_act("vehicle_scout",pad)
	_tick(80)
	var i: int = sim.workers.find_custom(func(w): return w.vehicle=="hover_scout")
	assert(i>=0)
	var car: Node3D = world.fleets[i]
	var bounds: AABB = car.get_meta("pick_bounds")
	_game.hud.select_mode("dig")
	_pick_at(car.to_global(bounds.get_center()))
	assert(_game._selected_vehicle == i)
	var w: Dictionary = sim.workers[i]
	var origin: Vector2i = w.cell
	_key(KEY_F2)
	assert(world.camera_worker == i)
	var next: Vector2i = _choose_walkable_neighbour(origin)
	assert(next != UNSURVEYED)
	_face(next-origin)
	_key(KEY_UP)
	assert(w.state=="direct_move" and w.target==next and w.vehicle=="hover_scout")
	assert(_tick_until(func(): return w.state=="idle"))
	assert(w.cell==next)
	# Take the existing normal navigation route to the known real shore.
	_key(KEY_F1)
	_game.world.ground_command.emit(shore)
	assert(_tick_until(func(): return w.cell==shore and w.state=="idle"))
	_key(KEY_F3)
	assert(world.camera_worker == i)
	_face(river-shore)
	var queue: Array = sim.queued.duplicate()
	_key(KEY_UP)
	assert(w.state=="idle" and w.cell==shore and sim.queued == queue)
	return true
func _act(action: String, p: Vector2i) -> void:
	_game.hud.select_mode(action)
	_game.world.tile_pressed.emit(p)
func _visible_heading() -> Vector2i:
	var dir: Vector3 = -_game.world.cam.global_basis.z
	return Vector2i(signi(roundi(dir.x)),0) if absf(dir.x) > absf(dir.z) else Vector2i(0,signi(roundi(dir.z)))
func _face(direction: Vector2i) -> void:
	for i in 4:
		if _visible_heading() == direction: return
		_key(KEY_LEFT)
		for j in 35: _game.world.render(_game.sim)
	assert(_visible_heading() == direction)
func _choose_walkable_neighbour(origin: Vector2i) -> Vector2i:
	for d: Vector2i in DIRECTIONS:
		var candidate := origin+d
		if _game.sim.cells.get(candidate) in ["floor","base","rubble"] and _game.sim.revealed.has(candidate):
			return candidate
	return UNSURVEYED
func _pick_miner(i: int) -> void:
	_game.world.render(_game.sim)
	_pick_at(_game.world.miners[i].global_position + Vector3(0,0.42,0))
func _pick_at(at: Vector3) -> void:
	var cam: Camera3D = _game.world.cam
	cam.position = at + Vector3(-0.15,8.0,0.93)
	cam.look_at(at)
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.pressed = down
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = cam.unproject_position(at)
		root.push_input(e,true)
func _key(k: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		root.push_input(e,true)
func _tick_until(done: Callable, cap := 600) -> bool:
	for i in cap:
		if done.call(): break
		_game.sim.advance(.05)
		_game._update_fog()
	_game._process(0.0)
	return done.call()
func _tick(frames: int) -> void:
	for i in frames:
		_game.sim.advance(.05)
		_game._update_fog()
	_game._process(0.0)
