extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const WALL := Vector2i(8,12)
const LANDING := Vector2i(7,13)
const BASE := Vector2i(7,8)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m09")
	game.paused = true
	var hud = game.hud
	var world = game.world
	var sim = game.sim
	var button: Button = hud._rockfall_warning
	assert(not button.visible)
	for i in 200:
		sim.advance(0.05)
		game._update_fog()
		if sim.collapse_sources[WALL].warning:
			break
	assert(sim.collapse_sources[WALL].warning)
	world.render(sim)
	hud.render(sim)
	await process_frame
	assert(button.is_visible_in_tree() and button.tooltip_text.ends_with("(F8)"))
	var badge := button.get_global_rect().get_center()
	# Exercise real UI dispatch, not a hand-invoked signal.
	world.focus_cell(BASE)
	world.set_view_mode("shoulder")
	var queue: Array = sim.queued.duplicate()
	var surveyed: Dictionary = sim.revealed.duplicate()
	var remaining: float = sim.collapse_sources[WALL].remaining
	_click(badge)
	assert(_focus(world) == LANDING and world.view_mode == "top")
	var ground := Vector3(LANDING.x,0.12,LANDING.y)
	var ground_span: float = world.cam.unproject_position(ground).distance_to(world.cam.unproject_position(ground + Vector3.RIGHT))
	assert(ground_span >= 32.0, "local framing must make the actual landing readable at 720p")
	assert(game.paused and sim.queued == queue and sim.revealed == surveyed and sim.collapse_sources[WALL].remaining == remaining)
	var user_args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and user_args.size() >= 2:
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(user_args[1]) == OK)
	# Pointer-neutral F8 supports keyboards without taking over Space or Tab.
	world.focus_cell(BASE)
	_key(KEY_F8)
	assert(_focus(world) == LANDING)
	_key(KEY_SPACE)
	assert(not game.paused)
	_key(KEY_SPACE)
	assert(game.paused)
	# Exercise Esc and F10 through the gameplay viewport. Both modals own input.
	world.focus_cell(BASE)
	_key(KEY_ESCAPE)
	assert(game.pause_menu.visible)
	_click(badge)
	_key(KEY_F8)
	assert(_focus(world) == BASE)
	_key(KEY_F10)
	assert(game.graphics_menu.visible)
	_click(badge)
	_key(KEY_F8)
	assert(_focus(world) == BASE)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	assert(not game.pause_menu.visible and not game.graphics_menu.visible and game.paused)
	# Hidden or newly blocked landing: go to the exposed source, never into fog.
	sim.revealed.erase(LANDING)
	_click(badge)
	assert(_focus(world) == WALL and not sim.revealed.has(LANDING))
	sim.revealed[LANDING] = true
	sim.roads[LANDING] = true
	world.focus_cell(BASE)
	_click(badge)
	assert(_focus(world) == WALL)
	sim.roads.erase(LANDING)
	sim.revealed.erase(WALL)
	world.focus_cell(BASE)
	_click(badge)
	assert(_focus(world) == BASE and not sim.revealed.has(WALL))
	sim.revealed[WALL] = true
	# Impact can happen between a render and the player's click.
	for i in 50:
		sim.advance(0.05)
		if sim.rubble_depth.get(LANDING,0) == 1:
			break
	assert(sim.rubble_depth.get(LANDING,0) == 1 and button.visible)
	_click(badge)
	_key(KEY_F8)
	assert(_focus(world) == BASE)
	world.render(sim)
	hud.render(sim)
	assert(not button.visible and hud._erosion_warning.visible and hud._erosion_warning.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	_click(badge)
	_key(KEY_F8)
	assert(_focus(world) == BASE)
	print("ROCKFALL_FOCUS_FRONTEND_OK: viewport mouse and F8, aim and fog safe, paused and modal behavior, stale and rubble not actionable")
	quit(0)

func _focus(world) -> Vector2i:
	var p: Vector3 = world.center + world.pan
	return Vector2i(roundi(p.x),roundi(p.z))

func _click(pos: Vector2) -> void:
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.position = pos
		mouse.global_position = pos
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		root.push_input(mouse,true)

func _key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event,true)
