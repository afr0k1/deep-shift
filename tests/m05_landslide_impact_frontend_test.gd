extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const WALL := Vector2i(6,6)
const LANDING := Vector2i(5,6)
const BASE := Vector2i(2,8)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(800,480)
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m05")
	game.paused = true
	var hud = game.hud
	var world = game.world
	var sim = game.sim
	assert(game.current_id == "m05" and sim.collapse_sources.has(WALL) and sim.revealed.has(LANDING))
	assert(not hud.can_use_landslide_impact())
	for i in 300:
		sim.advance(0.1)
		if sim.collapse_sources[WALL].warning:
			break
	world.render(sim)
	hud.render(sim)
	assert(hud._rockfall_warning.visible and not hud._landslide_impact.visible)
	world.focus_cell(BASE)
	for i in 30:
		sim.advance(0.1)
		if game._unread_landslides == 1:
			break
	world.render(sim)
	hud.render(sim)
	await process_frame
	assert(not hud._rockfall_warning.visible and hud.can_use_landslide_impact())
	assert(sim.rubble_depth[LANDING] == 1 and game._unread_landslides == 1 and _focus(world) == BASE)
	assert(hud._landslide_impact.get_global_rect().end.x < hud._landslide_dismiss.get_global_rect().position.x)
	world.focus_cell(BASE)
	var surveyed: Dictionary = sim.revealed.duplicate()
	_click(hud._landslide_impact.get_global_rect().get_center())
	assert(_focus(world) == LANDING and sim.revealed == surveyed and game._unread_landslides == 1)
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and not args.is_empty():
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[0]) == OK)
	for i in 130:
		sim.advance(0.1)
		if sim.collapse_sources[WALL].warning:
			break
	world.render(sim)
	hud.render(sim)
	assert(hud._rockfall_warning.visible and not hud._landslide_dismiss.visible and game._unread_landslides == 1)
	for i in 30:
		sim.advance(0.1)
		if game._unread_landslides == 2:
			break
	world.render(sim)
	hud.render(sim)
	assert(game._unread_landslides == 2 and hud._landslide_impact.text.contains("2"))
	_key(KEY_F5)
	assert(Save.read_slot().mission_id == "m05")
	_click(hud._landslide_dismiss.get_global_rect().get_center())
	assert(game._unread_landslides == 0 and not hud.can_use_landslide_impact() and hud._erosion_warning.visible)
	sim.revealed.erase(LANDING)
	for i in 130:
		sim.advance(0.1)
		if sim.collapse_sources[WALL].bursts == 0:
			break
	assert(sim.collapse_sources[WALL].bursts == 0 and game._unread_landslides == 0 and not sim.revealed.has(LANDING))
	game.hud.menu_requested.emit()
	await process_frame
	_click(game.menu._continue_button.get_global_rect().get_center())
	await process_frame
	assert(game.current_id == "m05" and world.visible and sim.rubble_depth[LANDING] == 2 and game._unread_landslides == 0 and not hud.can_use_landslide_impact())
	print("M05_LANDSLIDE_IMPACT_OK: real recurring impacts, visible count, warning priority, camera only on click, dismiss, fog, F5 and Continue")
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
