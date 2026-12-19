extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const RALLY := Vector2i(7,7)
const OLD_EXIT := Vector2i(2,10)
const FALLBACK := Vector2i(4,12)

func _initialize() -> void: call_deferred("_test")

func _test() -> void:
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(800,480) if args.has("--compact") else Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m14")
	await process_frame
	var sim = game.sim
	var world = game.world
	assert(sim.workers.size() == 5 and sim.revealed.has(RALLY) and not sim.revealed.has(sim.base))
	game._process(0.0)
	assert(game.hud._objective.text.begins_with("0/5 на востоке") and not game.hud._objective.text.contains("склад"))
	var box := Rect2(world.cam.unproject_position(world.miners[0].position+Vector3.UP*.3),Vector2.ZERO)
	for i in range(1,5):
		box = box.expand(world.cam.unproject_position(world.miners[i].position+Vector3.UP*.3))
	var rally := _ground_screen(world,RALLY)
	assert(rally != Vector2.INF)
	print("opening stock box ",box," rally ",rally)
	assert(sim.message.begins_with("ЛКМ: рамка. ПКМ: на восток."))
	var start := box.position-Vector2(12,12)
	var end := box.end+Vector2(12,12)
	assert(root.get_visible_rect().has_point(start) and root.get_visible_rect().has_point(end))
	_drag(start,end)
	assert(world.crew_box_indices.size() == 5, "opening physical drag selects all five: " + str(world.crew_box_indices))
	assert(sim.workers.all(func(w): return w.state == "idle") and sim.queued.is_empty() and not sim.revealed.has(sim.base))
	_press_key(KEY_SPACE)
	assert(game.paused and world.crew_box_indices.is_empty())
	_right(rally)
	assert(sim.workers.all(func(w): return w.state == "idle"))
	_press_key(KEY_SPACE)
	game._process(0.0)
	_drag(start,end)
	assert(world.crew_box_indices.size() == 5)
	game.hud.select_mode("road")
	assert(world.crew_box_indices.is_empty())
	game.hud.select_mode("dig")
	var one := false
	for i in range(5):
		var screen = _miner_screen(world,i)
		if screen == Vector2.INF: continue
		_btn(MOUSE_BUTTON_LEFT,screen,true)
		_btn(MOUSE_BUTTON_LEFT,screen,false)
		if game._selected_miner == i:
			one = true
			break
	assert(one, "ordinary single click still works")
	_drag(start,end)
	assert(world.crew_box_indices.size() == 5)
	var fog: Dictionary = sim.revealed.duplicate()
	# Right-clicking an exposed wall cannot start a group movement or a dig.
	var wall := _ground_screen(world,FALLBACK)
	assert(wall != Vector2.INF and world._pick(wall) == FALLBACK)
	_right(wall)
	# Exercise the command boundary too, since the renderer correctly never picks a hidden base.
	world.ground_command.emit(sim.base)
	assert(sim.workers.all(func(w): return w.state == "idle") and sim.queued.is_empty() and sim.revealed == fog)
	_right(rally)
	assert(sim.workers.all(func(w): return w.state == "direct_move" and w.target == RALLY))
	game._process(0.0)
	assert(game.hud._objective.text.begins_with("0/5"), "an order must not count as arrival")
	var break_tick := -1
	var rally_tick := -1
	for i in range(420):
		game._process(.05)
		if sim.cells.get(OLD_EXIT) == "lava" and break_tick < 0: break_tick = sim.elapsed_ticks
		if rally_tick < 0 and sim.workers.all(func(w): return w.cell == RALLY): rally_tick = sim.elapsed_ticks
		if rally_tick >= 0 and break_tick >= 0: break
	assert(rally_tick > 0 and break_tick > 0 and rally_tick <= break_tick, "All five must arrive before their escape route closes")
	print("M14_CREW_TIMING_OK: all five safe by tick ",rally_tick," before closure at ",break_tick)
	assert(not sim.revealed.has(sim.base) and sim.monsters_repelled == 0 and sim.crystals == 0)
	print("M14_CREW_BOX_OK: all five real right-click orders and safe rally despite closure at tick ",break_tick, ", invalid wall, pause and single click ignored/preserved respectively")

	assert(game.hud._objective.text == "Команда миновала лаву. Найдите склад.")
	assert(world.lesson_display_cell == Vector2i(-1,-1))
	_press_key(KEY_R)
	assert(world.crew_box_indices.is_empty() and game.sim.workers.size() == 5)
	assert(is_equal_approx(world.orbit,.02))
	sim = game.sim
	for i in range(420):
		game._process(.05)
		if sim.cells.get(OLD_EXIT) == "lava": break
	assert(sim.cells.get(OLD_EXIT) == "lava")
	assert(game.hud._objective.text.contains("Лава отрезала выход") and game.hud._objective.text.contains("рыхлую стену"))
	assert(sim.revealed.has(FALLBACK) and not sim.revealed.has(sim.base))
	if DisplayServer.get_name() != "headless":
		for arg in args:
			if not arg.ends_with(".png"): continue
			assert(game.hud._objective.get_line_count() <= 2, "escape guidance must fit in the HUD")
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(arg) == OK)
			break
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.mission_checkpoint_requested.emit("m14")
	assert(game.current_id=="m14" and world.crew_box_indices.is_empty() and is_equal_approx(world.orbit,world.CAMERA_ORBIT))
	game._process(0.0)
	assert(game.hud._objective.text.contains("Лава отрезала выход"))
	sim = game.sim
	wall = _ground_screen(world,FALLBACK)
	_btn(MOUSE_BUTTON_LEFT,wall,true)
	_btn(MOUSE_BUTTON_LEFT,wall,false)
	assert(sim.queued.has(FALLBACK) or sim.workers.any(func(w): return w.target == FALLBACK))
	for i in range(520):
		game._process(.05)
		if sim.cells.get(FALLBACK) in ["floor", "rubble"]: break
	assert(game.hud._objective.text.contains("Проход пробит"))
	assert(not sim.revealed.has(sim.base))
	print("M14_LAVA_GUIDANCE_OK: orders not counted, exit closed and alternative drilled via real click after resume")
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m13")
	assert(world.crew_box_enabled and world.crew_box_indices.is_empty())
	quit()

func _drag(start: Vector2, end: Vector2) -> void:
	_btn(MOUSE_BUTTON_LEFT,start,true)
	var drag := InputEventMouseMotion.new()
	drag.position = end
	drag.global_position = end
	drag.relative = end-start
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(drag,true)
	_btn(MOUSE_BUTTON_LEFT,end,false)

func _right(point: Vector2) -> void:
	_btn(MOUSE_BUTTON_RIGHT,point,true)
	_btn(MOUSE_BUTTON_RIGHT,point,false)

func _press_key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event,true)

func _btn(button: MouseButton, point: Vector2, down: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.position = point
	mouse.global_position = point
	mouse.button_index = button
	mouse.pressed = down
	root.push_input(mouse,true)

func _ground_screen(world, at: Vector2i) -> Vector2:
	for y in [0.0,0.12,0.24,0.45,0.70,0.95,1.20]:
		for z in [0.,-.23,.23]:
			var p: Vector2 = world.cam.unproject_position(Vector3(at.x,y,at.y+z))
			if world._pick(p) == at: return p
	assert(false, "target not reachable by stock camera: " + str(at))
	return Vector2.INF

func _miner_screen(world, index: int) -> Vector2:
	for h in [.45,.60,.25,.8]:
		for x in [0.,-.17,.17]:
			var p: Vector2 = world.cam.unproject_position(world.miners[index].position+Vector3(x,h,0))
			var c: Vector2i = world._pick(p)
			if world._pick_miner(p,world._pick_distance_sq) == index: return p
	return Vector2.INF
