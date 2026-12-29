extends SceneTree
# Cold process, companion to android_twist_camera_frontend_test.gd.
const Game:=preload("res://game/main.tscn")
const Save:=preload("res://game/mission_save.gd")
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	var game:=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false)
	var slot:=Save.read_slot()
	assert(slot.mission_id=="m02" and slot.has("manual_focus") and slot.has("manual_orbit") and slot.has("manual_zoom"))
	var p:Vector2=game.menu._continue_button.get_global_rect().get_center()
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=0;e.position=p;e.pressed=down
		Input.parse_input_event(e);Input.flush_buffered_events();await process_frame
	assert(game.world.visible and game.current_id==slot.mission_id and game.sim.elapsed_ticks==slot.state.elapsed_ticks)
	var world=game.world
	assert(world.center.is_finite() and world.manual_top_focus().at.is_equal_approx(slot.manual_focus.at))
	assert(world.focus_cells.is_equal_approx(slot.manual_focus.extent))
	assert(is_equal_approx(world.orbit,slot.manual_orbit) and is_equal_approx(world.zoom,slot.manual_zoom))
	var qa:=FileAccess.open("user://twist_qa_projection.bin",FileAccess.READ)
	var points:Dictionary=qa.get_var()
	assert(world.cam.unproject_position(Vector3(5,0,4)).distance_to(points.a)<.1)
	assert(world.cam.unproject_position(Vector3(7,0,3)).distance_to(points.b)<.1)
	print("ANDROID_TWIST_COLD_RESTORE_OK original camera fields, two screen projections, no tick loss")
	quit()
