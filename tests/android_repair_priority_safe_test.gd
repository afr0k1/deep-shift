extends "res://tests/m24_auto_repair_course.gd"
func press(b:Button):
	assert(b.is_visible_in_tree() and not b.disabled)
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=0;e.position=b.get_global_rect().get_center();e.pressed=down
		Input.parse_input_event(e);Input.flush_buffered_events();await process_frame
	g.set_process(false)
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	await press(g.menu._continue_button)
	if not check(g.current_id=="m24" and g.sim.structures[PLANT].get("integrity",100)==30,"real cold damaged plant"):return
	var misses:PackedStringArray=[]
	var checks:=0
	for case in [[Vector2i(1280,720),Vector4(60,12,16,24)],[Vector2i(1600,720),Vector4(72,0,20,28)],[Vector2i(1024,600),Vector4(38,18,24,24)],[Vector2i(960,540),Vector4(32,16,20,20)]]:
		var size:Vector2i=case[0]
		var inset:Vector4=case[1]
		var safe:=Rect2(Vector2(inset.x,inset.y),Vector2(size)-Vector2(inset.x+inset.z,inset.y+inset.w))
		root.size=size;await process_frame;await process_frame
		root.set_meta("deep_shift_test_safe_rect",safe)
		g._refresh_touch_safe_area()
		for density in ["compact","auto","large"]:
			g.hud.set_ui_scale(density);await process_frame
			if not g.sim.split_resource_jobs():await press(g.hud._split_jobs_button)
			if not g.hud._jobs_open:await press(g.hud._job_disclosure)
			if not g.sim.service_jobs_enabled():await press(g.hud._service_jobs_button)
			act("dig",PLANT);g._process(0.);await process_frame
			if not check(g.hud._inspection.visible and g.hud._repair.visible,"actual damaged plant inspector visible"):return
			var desk:Rect2=g.hud._priority.get_global_rect()
			var inspector:Rect2=g.hud._inspection.get_global_rect()
			var rail:Rect2=g.hud._rail.get_global_rect()
			var steering:Rect2=g.hud._steering.get_global_rect()
			var foot:Rect2=g.hud._foot.get_global_rect()
			checks+=1
			if desk.intersects(inspector) or desk.intersects(rail) or desk.intersects(steering) or desk.intersects(foot) or not safe.encloses(desk) or not safe.encloses(inspector):
				misses.append("%s %s desk=%s inspector=%s rail=%s steering=%s foot=%s"%[size,density,desk,inspector,rail,steering,foot])
			print("MOBILE_REPAIR_LAYOUT ",size," ",density," desk=",desk," inspector=",inspector)
	print("ANDROID_REPAIR_LAYOUT checks=",checks," misses=",misses.size())
	for issue in misses:print(issue)
	quit(0 if misses.is_empty() else 1)
