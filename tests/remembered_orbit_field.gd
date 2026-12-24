extends "res://tests/support/screen_player.gd"
# Run twice with one disposable profile: first "write", then "read" in a NEW process.
const Save=preload("res://game/mission_save.gd")
const CUE="user://camera_control.cfg"
func test(ok:bool,msg:String)->bool:
	if not ok:
		push_error("ORBIT_FIELD_FAILED "+msg);quit(1)
	return ok
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false)
	var control:=ConfigFile.new()
	if "read" in OS.get_cmdline_user_args():
		if not test(control.load(CUE)==OK,"control file missing"):return
		var b:Button=g.menu._continue_button
		if not test(b.is_visible_in_tree() and not b.disabled,"Continue disabled"):return
		input_click(b.get_global_rect().get_center());await process_frame
		var yaw:float=control.get_value("field","yaw")
		var zoom:float=control.get_value("field","zoom")
		var got:float=g.world.orbit
		print("COLD_CONTINUE yaw expected=",yaw," actual=",got," zoom expected=",zoom," actual=",g.world.zoom," mission=",g.current_id)
		if not test(g.current_id=="m01" and is_equal_approx(got,yaw) and is_equal_approx(g.world.zoom,zoom),"camera reset after restart"):return
		if not test(g.sim.revealed.size()==int(control.get_value("field","known")),"revealed map changed"):return
		key(KEY_F5);var saved:Dictionary=Save.read_slot()
		if not test(saved.has("manual_orbit") and is_equal_approx(saved.manual_orbit,yaw),"second save forgot angle"):return
		for bad in [INF,-INF,NAN,4.0,12,"0.77"]:
			var corrupt:Dictionary=saved.duplicate(true);corrupt["manual_orbit"]=bad
			if not test(Save._prepare(corrupt).is_empty(),"malformed azimuth accepted"):return
		print("ORBIT_FIELD_COLD_OK")
	else:
		await launch_row(0)
		if not test(g.current_id=="m01","launch M01"):return
		key(KEY_F5);var initial:Dictionary=Save.read_slot()
		if not test(not initial.is_empty() and not initial.has("manual_orbit"),"any default must stay absent"):return
		var initial_yaw:float=g.world.orbit
		var initial_zoom:float=g.world.zoom
		key(KEY_Q);key(KEY_Q);key(KEY_Q);key(KEY_E)
		var m:=InputEventMouseMotion.new();m.position=Vector2(650,275);root.push_input(m,true)
		var scroll:=InputEventMouseButton.new();scroll.position=m.position;scroll.button_index=MOUSE_BUTTON_WHEEL_UP;scroll.pressed=true;root.push_input(scroll,true)
		if not test(not is_equal_approx(initial_yaw,g.world.orbit) and not is_equal_approx(initial_zoom,g.world.zoom),"keyboard/wheel did not change camera"):return
		control.set_value("field","yaw",g.world.orbit);control.set_value("field","zoom",g.world.zoom);control.set_value("field","known",g.sim.revealed.size())
		if not test(control.save(CUE)==OK,"saving test controls"):return
		key(KEY_F5);print("SAVED_THROUGH_F5 default=",initial_yaw," yaw=",g.world.orbit," zoom=",g.world.zoom," known=",g.sim.revealed.size())
	g.queue_free();await process_frame;await process_frame;quit()
