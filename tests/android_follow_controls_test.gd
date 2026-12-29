extends "res://tests/follow_held_arrows_frontend_test.gd"
# Exercise the unchanged direction controller via the Android GUI touch
# path, not synthetic keyboard autorepeat. Other setup controls use existing
# keyboard fixture to position the actor precisely.
func _test()->void:
	root.size=Vector2i(1280,720)
	_game=Game.instantiate()
	root.add_child(_game)
	await process_frame
	_game.set_process(false)
	_game.completed=Campaign.PLAYABLE.keys()
	assert(_frame_rate_and_release())
	assert(_held_backward())
	assert(_modal_and_context())
	print("ANDROID_FOLLOW_CONTROL_OK 10/30/120Hz, forward/back/release/modal/selection")
	quit()
func _send(k:Key, down:bool, echo:=false)->void:
	var directions:Dictionary={KEY_UP:"touch_move",KEY_DOWN:"touch_pickup"}
	if directions.has(k) and _game.world.view_mode!="top":
		if echo:return
		var b:Button=_game.hud._touch_keys[directions[k]]
		var event:=InputEventScreenTouch.new()
		event.index=0
		event.position=b.get_global_rect().get_center()
		event.pressed=down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	else:super._send(k,down,echo)
