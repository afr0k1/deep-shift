extends SceneTree

const Game := preload("res://game/main.tscn")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	game.set_process(false)
	game.menu.mission_selected.emit("m01")
	assert(game.sim.elapsed_ticks == 0 and game.speed == 1.0)
	game._process(1.0)
	assert(game.sim.elapsed_ticks == 24, "normal game time advances 0.8 seconds per real second")
	game.hud.time_requested.emit("slower")
	game._process(1.0)
	assert(game.speed == 0.75 and game.sim.elapsed_ticks == 42)
	game.hud.time_requested.emit("pause")
	game._process(1.0)
	assert(game.sim.elapsed_ticks == 42)
	game.hud.time_requested.emit("pause")
	game.hud.time_requested.emit("faster")
	assert(game.speed == 1.0)
	var world = game.world
	world.set_process(false)
	var mouse := InputEventMouseMotion.new()
	mouse.button_mask = MOUSE_BUTTON_MASK_RIGHT
	var width: float = get_root().get_visible_rect().size.x
	var start := Vector2(width * 0.40, 100)
	mouse.position = start + Vector2(width * 0.10, 0)
	mouse.relative.x = width * 0.10
	var original: float = world.orbit
	world._unhandled_input(mouse)
	if not is_equal_approx(float(world.orbit), original):
		push_error("Right-drag over the mine rotated the view without a press in the mine.")
		quit(11)
		return
	_right(world, start, true)
	# Crossing the threshold with multiple tiny events retains the full drag.
	mouse.position = start + Vector2(4, 0)
	mouse.relative.x = 4.0
	world._unhandled_input(mouse)
	assert(is_equal_approx(float(world.orbit), original))
	mouse.position = start + Vector2(width * 0.10, 0)
	mouse.relative.x = width * 0.10 - 4.0
	world._unhandled_input(mouse)
	var drag: float = absf(angle_difference(original, world.orbit))
	assert(is_equal_approx(drag, TAU * 0.095), "10% of viewport is about 34 degrees regardless of mouse event subdivision")
	_right(world, mouse.position, false)
	_right(world, start, true)
	game.hud.time_requested.emit("pause_menu")
	assert(game.pause_menu.visible and not world._right_held, "an open pause menu cancels the unfinished ground gesture")
	game.pause_menu.continue_requested.emit()
	assert(not world._right_held and not world.orbit_input_blocked)
	_right(world, start, true)
	var f10 := InputEventKey.new()
	f10.keycode = KEY_F10
	f10.pressed = true
	game._unhandled_key_input(f10)
	assert(game.graphics_menu.visible and not world._right_held)
	game.graphics_menu.close_requested.emit()
	assert(not game.graphics_menu.visible and not world.orbit_input_blocked)
	world.reset_framing()
	original = world.orbit
	var q := InputEventKey.new()
	q.physical_keycode = KEY_Q
	q.pressed = true
	world._unhandled_input(q)
	assert(is_equal_approx(angle_difference(original, world.orbit), 0.075))
	q.echo = true
	world._unhandled_input(q)
	assert(is_equal_approx(angle_difference(original, world.orbit), 0.075), "OS key repeat cannot accelerate the orbit")
	for i in 60:
		world._update_keyboard_orbit(1, 1.0 / 60.0)
	var one_second: float = angle_difference(original, world.orbit)
	world.reset_framing()
	world.orbit = original
	world._update_keyboard_orbit(0, 0.0)
	for i in 15:
		world._update_keyboard_orbit(1, 1.0 / 15.0)
	assert(is_equal_approx(float(world.orbit) - original + 0.075, one_second), "angular velocity has no frame-rate dependency")
	game._unhandled_key_input(f10)
	game.graphics_menu._orbit_speed.value = 50
	game.graphics_menu._apply.pressed.emit()
	assert(game.graphics_menu._orbit_readout.text == "50%" and game.speed == 1.0)
	game.graphics_menu.close_requested.emit()
	world.orbit = original
	q.echo = false
	world._unhandled_input(q)
	for i in 15:
		world._update_keyboard_orbit(1, 1.0 / 15.0)
	assert(is_equal_approx(angle_difference(original, world.orbit), one_second * 0.5))
	world.orbit = original
	_right(world, start, true)
	mouse.relative.x = width * 0.10
	world._unhandled_input(mouse)
	_right(world, mouse.position, false)
	assert(is_equal_approx(absf(angle_difference(original, world.orbit)), drag * 0.5))
	print("DELIBERATE_PACING_FRONTEND_OK")
	quit()

func _right(world, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.position = at
	event.pressed = down
	world._unhandled_input(event)
