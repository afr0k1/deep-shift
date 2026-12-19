extends SceneTree
## The actual v145 crew rig and HUD route: one idle gesture, no movement clocks.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const STEP := 1.0/60.0
const DIGGER_BAY := Vector2i(9,13)
var game: Node

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	_start_m02()
	if not _test_one_gesture_per_worker():
		quit(1)
		return
	_start_m02()
	if not _test_native_takeover():
		quit(1)
		return
	_start_m02()
	if not _test_hidden() or not _test_parked_driver():
		quit(1)
		return
	print("MINER_IDLE_HELMET_FRONTEND_OK: staggered once, pause, real route and ticks, fog, seated driver unchanged")
	quit()

func _start_m02() -> void:
	game.menu.mission_selected.emit("m02")
	assert(game.current_id == "m02" and game.speed == 1.0)
	if game.sim.auto_collect:
		game.hud.priority_requested.emit("toggle_auto_collect")

func _test_one_gesture_per_worker() -> bool:
	var starts := [-1,-1,-1]
	var counts := [0,0,0]
	var raised := [false,false,false]
	var boots := []
	for i in 3:
		boots.append(_suit(i).get_node("LegRight").global_transform)
	for frame in 1080: # 18 render seconds: no repeat on prolonged idle.
		game._process(STEP)
		for i in 3:
			var suit := _suit(i)
			var moving := _arm(i).rotation.x < -.8
			if moving and not raised[i]:
				counts[i] += 1
				starts[i] = frame
			raised[i] = moving
			assert(suit.get_node("LegRight").global_transform.is_equal_approx(boots[i]))
	assert(counts == [1,1,1] and starts[1]-starts[0] >= 55 and starts[2]-starts[1] >= 55)
	for i in 3:
		assert(absf(_arm(i).rotation.x) < .001 and not _suit(i).has_meta("idle_helmet_rest"))
	return true

func _test_native_takeover() -> bool:
	_move(0,Vector2i(4,3))
	_move(1,Vector2i(4,4))
	assert(_until(func(): return game.sim.workers[0].state == "idle" and game.sim.workers[0].cell == Vector2i(4,3)))
	_tick(251)
	_move(1,Vector2i(7,4))
	_tick(20)
	var arm := _arm(0)
	assert(arm.rotation.x < -2.0 and game.sim.workers[1].state == "direct_move")
	var hold := arm.rotation
	var ticks: int = game.sim.elapsed_ticks
	var walking: Vector2 = game.sim.workers[1].pos
	game.hud.time_requested.emit("pause")
	_tick(22)
	assert(arm.rotation.is_equal_approx(hold) and game.sim.elapsed_ticks == ticks and game.sim.workers[1].pos == walking)
	game.hud.time_requested.emit("pause")
	_move(0,Vector2i(5,3))
	_tick(1)
	assert(not _suit(0).has_meta("idle_helmet_rest") and absf(arm.rotation.x) < .65)
	_tick(11)
	# Positions and tick from an exact, unmodified v145 run of these HUD orders.
	assert(game.sim.workers[0].state == "direct_move" and game.sim.workers[1].state == "direct_move")
	assert(game.sim.elapsed_ticks == 188)
	assert(Vector2(game.sim.workers[0].pos).distance_to(Vector2(4.135417,3.0)) < .0001)
	assert(Vector2(game.sim.workers[1].pos).distance_to(Vector2(4.352084,4.0)) < .0001)
	return true

func _test_hidden() -> bool:
	_tick(270)
	assert(_arm(0).rotation.x < -2.0)
	var cell: Vector2i = game.sim.workers[0].cell
	assert(game.sim.fog_enabled and game.sim.revealed.has(cell))
	# Exercise the exact renderer visibility gate without changing any task.
	game.sim.revealed.erase(cell)
	game.world.render(game.sim,0.0)
	assert(not game.world.miners[0].visible and not _suit(0).has_meta("idle_helmet_rest"))
	game.sim.revealed[cell] = true
	game.world.render(game.sim,0.0)
	assert(game.world.miners[0].visible and not _suit(0).has_meta("idle_helmet_rest"))
	return true

func _test_parked_driver() -> bool:
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	assert(game.current_id == "t07" and game.sim.parked_vehicles.has(DIGGER_BAY))
	_move(0,Vector2i(9,11))
	assert(_until(func(): return game.sim.workers[0].state == "idle" and game.sim.workers[0].cell == Vector2i(9,11)))
	_key(KEY_F2)
	for j in 4:
		if game.world.follow_cursor_direction(0) == Vector2i.DOWN: break
		_key(KEY_LEFT)
	assert(game.world.follow_cursor_direction(0) == Vector2i.DOWN)
	_key(KEY_UP)
	assert(_until(func(): return game.sim.cells.get(Vector2i(9,12)) == "floor"))
	_key(KEY_F1)
	game.world.parked_vehicle_pressed.emit(DIGGER_BAY)
	assert(not game.hud._parking_action.disabled)
	game.hud._parking_action.pressed.emit()
	assert(_until(func(): return game.sim.workers[0].vehicle == "small_digger"))
	game._process(STEP)
	var driver: Node3D = game.world.fleets[0].find_child("Driver",true,false)
	var arm := driver.get_node("ArmRight") as Node3D
	var rest := arm.rotation
	_tick(510)
	assert(game.sim.workers[0].vehicle == "small_digger" and game.sim.workers[0].state == "idle")
	assert(not _suit(0).visible and not _suit(0).has_meta("idle_helmet_rest") and not _suit(0).has_meta("idle_helmet_time"))
	assert(arm.rotation.is_equal_approx(rest))
	return true

func _suit(i: int) -> Node3D:
	return game.world.miners[i].get_node("Suit")

func _arm(i: int) -> Node3D:
	return _suit(i).get_node("ArmRight")

func _move(i: int, cell: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(i)
	game.world.ground_command.emit(cell)

func _tick(frames: int) -> void:
	for i in frames:
		game._process(STEP)

func _until(done: Callable) -> bool:
	for i in 1100:
		if done.call(): return true
		game._process(STEP)
	return false

func _key(k: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = k
		event.physical_keycode = k
		event.pressed = down
		root.push_input(event,true)
