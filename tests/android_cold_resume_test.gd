extends SceneTree
const Game:=preload("res://game/main.tscn")
const Save:=preload("res://game/mission_save.gd")
const WALL:=Vector2i(4,4)
func _initialize()->void:call_deferred("_test")
func tap_button(button:Button)->void:
	var p:=button.get_global_rect().get_center()
	print("GUI_TOUCH target=",button.text," rect=",button.get_global_rect())
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=0;e.position=p;e.pressed=down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		await process_frame
func _test()->void:
	root.size=Vector2i(1280,720)
	var game:=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var write_mode:bool="write" in OS.get_cmdline_user_args()
	if write_mode:
		game.menu.mission_selected.emit("m01")
		await process_frame
		game.world.touch_modal=false
		game.world.render(game.sim,0.0)
		var point:Vector2=game.world.cam.unproject_position(Vector3(WALL.x,.5,WALL.y))
		for down in [true,false]:
			var e:=InputEventScreenTouch.new()
			e.position=point;e.index=0;e.pressed=down
			root.push_input(e,true)
		assert(game.sim.queued.has(WALL),"native tap creates real drill order")
		for i in 12:game.sim.advance(.1)
		game.world._pan_pixels(Vector2(50,10))
		game.world._zoom_scale(1.12)
		game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		var slot:=Save.read_slot()
		assert(game.paused and game.pause_menu.visible and not slot.is_empty())
		var at:int=game.sim.elapsed_ticks
		assert(at>0 and slot.state.elapsed_ticks==at and slot.state.queued.has(WALL))
		game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		game._process(.5)
		assert(game.sim.elapsed_ticks==at and game.paused)
		await process_frame
		await process_frame
		await tap_button(game.pause_menu._resume)
		await process_frame
		assert(not game.paused and not game.pause_menu.visible)
		game._process(.5)
		assert(game.sim.elapsed_ticks>at)
		game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		slot=Save.read_slot()
		assert(slot.state.elapsed_ticks==game.sim.elapsed_ticks)
		print("ANDROID_BACKGROUND_RESUME_OK ticks=",slot.state.elapsed_ticks," zoom=",slot.manual_zoom)
	else:
		var slot:=Save.read_slot()
		assert(not slot.is_empty() and not game.menu._continue_button.disabled)
		await tap_button(game.menu._continue_button)
		await process_frame
		assert(game.world.visible and game.current_id==slot.mission_id and game.sim.elapsed_ticks==slot.state.elapsed_ticks)
		assert(game.sim.queued==slot.state.queued and game.sim.crystals==slot.state.crystals and game.sim.ore==slot.state.ore)
		assert(is_equal_approx(game.world.zoom,slot.manual_zoom))
		assert(game.world.manual_top_focus().at.is_equal_approx(slot.manual_focus.at))
		print("ANDROID_COLD_CONTINUE_OK ticks=",game.sim.elapsed_ticks," queued=",game.sim.queued)
	quit()
