extends SceneTree
## Presented body heading only. Use real viewport selection and key events.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const START := Vector2i(4,2)
const MINER := 1
var _game

func _initialize() -> void: call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(1280,720)
	_game = Game.instantiate()
	root.add_child(_game)
	await process_frame
	_game.set_process(false)
	_game.completed = Campaign.PLAYABLE.keys()
	var args := OS.get_cmdline_user_args()
	var baseline := args.has("--baseline")
	_start("m02")
	assert(_mount_foot(START))
	var world = _game.world
	var sim = _game.sim
	var player: Node3D = world.miners[MINER]
	var other: Node3D = world.miners[0]
	_key(KEY_F2)
	_face(MINER,Vector2i.RIGHT)
	# Entering from actual eastbound movement ensures the normal facing is known.
	assert(world.camera_worker == MINER and world.view_mode == "shoulder")
	var world_yaw: float = player.rotation.y
	var other_yaw: float = other.rotation.y
	var state := Save.capture("m02",sim)
	_key(KEY_LEFT)
	_render(100)
	assert(world.follow_cursor_direction(MINER) == Vector2i.UP)
	assert(Save.capture("m02",sim) == state)
	assert(_equal(other.rotation.y,other_yaw))
	var camera_yaw: float = world._follow_yaw
	var display_yaw: float = player.rotation.y
	if baseline:
		assert(_equal(display_yaw,world_yaw) and absf(angle_difference(display_yaw,camera_yaw)) > 1.45)
	else:
		assert(_equal(display_yaw,camera_yaw) and absf(angle_difference(display_yaw,world_yaw)) > 1.45)
	print("FOLLOW_AVATAR_ANGLE ",["baseline", "patched"][int(not baseline)]," terrain=",world_yaw," body=",display_yaw," camera=",camera_yaw," pos=",world.cam.position.snapped(Vector3.ONE*.001))
	await _capture(args,"foot",baseline)
	if baseline:
		assert(await _vehicle_turn(args,true))
		print("FOLLOW_AVATAR_BASELINE_GAP: native camera rotates but neither model follows")
		quit(0)
		return
	# Switching to F3 hides the body during observation but must keep the same
	# heading, and backward movement must not flip that heading.
	_key(KEY_F3)
	assert(world.view_mode == "eye" and not player.get_node("Suit").visible)
	var actor: Dictionary = sim.workers[MINER]
	var dest := START + Vector2i.DOWN
	_key(KEY_DOWN)
	assert(actor.state == "direct_move" and actor.target == dest and actor.path == [dest])
	_frame(.45)
	assert(actor.pos.y > START.y and actor.target == dest and _equal(player.rotation.y,world._follow_yaw))
	assert(world.follow_cursor_direction(MINER) == Vector2i.UP)
	assert(_until(func(): return actor.state == "idle" and actor.cell == dest))
	assert(_equal(player.rotation.y,world._follow_yaw))
	_key(KEY_F2)
	assert(player.get_node("Suit").visible and _equal(player.rotation.y,world._follow_yaw))
	_key(KEY_F1)
	assert(world.view_mode == "top" and player.get_node("Suit").visible and world._follow_body == null)
	assert(_equal(player.rotation.y,0.0),"Top fallback is still the ordinary southbound terrain-facing model")
	assert(await _vehicle_turn(args,false))
	assert(_ordinary_work_pose())
	print("FOLLOW_AVATAR_YAW_FRONTEND_OK: native stationary foot and rig yaw, backward and eye/shoulder/top, work pose precedence, simulation untouched")
	quit(0)

func _vehicle_turn(args: Array, baseline: bool) -> bool:
	_start("m24")
	var sim = _game.sim
	var world = _game.world
	var pad := Vector2i(4,8)
	if sim.auto_collect: _game.hud.priority_requested.emit("toggle_auto_collect")
	_act("power_station",Vector2i(3,7))
	_act("teleport_pad",pad)
	assert(_until(func(): return sim.structures.get(pad,{}).get("powered",false)))
	_act("vehicle",pad)
	assert(_until(func(): return sim.workers.any(func(w): return w.vehicle == "small_digger")))
	var i: int = sim.workers.find_custom(func(w): return w.vehicle == "small_digger")
	_game.hud.select_mode("dig")
	_pick_actor(i)
	assert(_game._selected_vehicle == i)
	# Finish with a true eastbound drive so both captures start at the same yaw.
	assert(_drive(i,Vector2i(6,5)))
	assert(_drive(i,Vector2i(7,5)))
	_key(KEY_F2)
	_face(i,Vector2i.RIGHT)
	var rig: Node3D = world.fleets[i]
	var root_actor: Node3D = world.miners[i]
	var old: float = rig.global_rotation.y
	var state := Save.capture("m24",sim)
	_key(KEY_LEFT)
	_render(100)
	assert(Save.capture("m24",sim) == state)
	assert(world.camera_worker == i and world.follow_cursor_direction(i) == Vector2i.UP)
	assert(rig.is_visible_in_tree())
	if baseline:
		assert(_equal(rig.global_rotation.y,old) and absf(angle_difference(root_actor.rotation.y,world._follow_yaw)) > 1.45)
	else:
		assert(_equal(root_actor.rotation.y,world._follow_yaw) and absf(angle_difference(rig.global_rotation.y,old)) > 1.45)
	print("FOLLOW_RIG_ANGLE ",["baseline","patched"][int(not baseline)]," before=",old," body=",rig.global_rotation.y," camera=",world._follow_yaw," pos=",world.cam.position.snapped(Vector3.ONE*.001))
	await _capture(args,"rig",baseline)
	if baseline: return true
	# Rig backs towards the already revealed, dry west neighbor while
	# retaining its front heading (no new steering/aim or cargo logic).
	_face(i,Vector2i.RIGHT)
	var w: Dictionary = sim.workers[i]
	var before: Vector2 = w.pos
	_key(KEY_DOWN)
	assert(w.state == "direct_move" and w.target == Vector2i(6,5))
	_frame(.20)
	assert(w.pos.x < before.x and _equal(root_actor.rotation.y,world._follow_yaw))
	assert(world.follow_cursor_direction(i) == Vector2i.RIGHT and w.cargo.is_empty())
	assert(_until(func(): return w.cell == Vector2i(6,5) and w.state == "idle"))
	_key(KEY_F1)
	assert(world._follow_body == null and rig.is_visible_in_tree())
	return true

func _ordinary_work_pose() -> bool:
	_start("m02")
	var stand := Vector2i(7,4)
	assert(_mount_foot(stand))
	var world = _game.world
	var sim = _game.sim
	var actor: Dictionary = sim.workers[MINER]
	var target := Vector2i(8,4)
	_key(KEY_F2)
	_face(MINER,Vector2i.RIGHT)
	# Leave the turn far from settled: the real drill face must still
	# become authoritative immediately rather than rendered free-look.
	_key(KEY_UP)
	assert(_until(func(): return actor.state == "digging"))
	assert(actor.target == target and world._follow_body == null and world._cursor_heading_owner == -1)
	assert(_equal(world.miners[MINER].rotation.y,PI*.5))
	assert(_until(func(): return sim.cells[target] == "floor"))
	assert(sim.piles[target] == {"crystal":1,"ore":0} and not world._follow_body)
	return true

func _mount_foot(cell: Vector2i) -> bool:
	_pick_actor(MINER)
	assert(_game._selected_miner == MINER)
	# Reach the test site with a final eastward grid edge.
	assert(_drive(MINER,cell+Vector2i.LEFT))
	assert(_drive(MINER,cell))
	_render(85)
	assert(_equal(_game.world.miners[MINER].rotation.y, PI*.5))
	return true

func _capture(args: Array, kind: String, baseline: bool) -> void:
	if args.size() < 2 or not args[1].begins_with("/") or DisplayServer.get_name() == "headless":
		return
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[1]+"/yaw-"+kind+("-before.png" if baseline else "-after.png")) == OK)

func _equal(a: float,b: float) -> bool:
	return absf(angle_difference(a,b)) < .035

func _start(id: String) -> void:
	_game.menu.mission_selected.emit(id)
	assert(_game.current_id == id)
	if _game.sim.auto_collect: _game.hud.priority_requested.emit("toggle_auto_collect")
	_game._process(0.0)

func _face(i: int, dir: Vector2i) -> void:
	for j in 4:
		if _game.world.follow_cursor_direction(i) == dir: break
		_key(KEY_LEFT)
	assert(_game.world.follow_cursor_direction(i) == dir)

func _render(count: int) -> void:
	for i in count:
		_game.world.render(_game.sim)

func _frame(seconds: float) -> void:
	for i in roundi(seconds/.05):
		_game._process(.05)

func _until(done: Callable) -> bool:
	for i in 850:
		if done.call(): break
		_game.sim.advance(.05)
		_game._update_fog()
	_game._process(0.0)
	return done.call()

func _act(action: String, cell: Vector2i) -> void:
	_game.hud.select_mode(action)
	_game.world.tile_pressed.emit(cell)

func _drive(i: int, tile: Vector2i) -> bool:
	_game.world.ground_command.emit(tile)
	return _until(func(): return _game.sim.workers[i].state == "idle" and _game.sim.workers[i].cell == tile)

func _pick_actor(i: int) -> void:
	var world = _game.world
	world.render(_game.sim)
	var at: Vector3 = world.miners[i].global_position + Vector3(0,.42,0)
	if world.fleets.has(i):
		var rig: Node3D = world.fleets[i]
		var bounds: AABB = rig.get_meta("pick_bounds")
		at = rig.to_global(bounds.get_center())
	var cam: Camera3D = world.cam
	cam.position = at + Vector3(-.15,8.0,.93)
	cam.look_at(at)
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = cam.unproject_position(at)
		mouse.pressed = down
		root.push_input(mouse,true)

func _key(k: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		root.push_input(e,true)
