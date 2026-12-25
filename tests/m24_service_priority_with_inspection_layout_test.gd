extends "res://tests/m24_auto_repair_course.gd"
func press(b:Button):
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g.set_process(false)
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	if not check(g.current_id=="m24" and g.sim.structures[PLANT].get("integrity",100)==30,"real cold damaged plant"):return
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			g.hud.set_ui_scale(density);await process_frame
			if not g.sim.split_resource_jobs():await press(g.hud._split_jobs_button)
			if not g.hud._jobs_open:await press(g.hud._job_disclosure)
			if not g.sim.service_jobs_enabled():await press(g.hud._service_jobs_button)
			act("dig",PLANT);g._process(0.);await process_frame
			if not check(g.hud._inspection.visible and g.hud._repair.visible,"actual damaged plant inspector visible"):return
			var desk:Rect2=g.hud._priority.get_global_rect();var inspector:Rect2=g.hud._inspection.get_global_rect()
			if not check(not desk.intersects(inspector) and not desk.intersects(g.hud._repair.get_global_rect()),"service desk collides repair inspector "+str(size)+density+" "+str(desk)+" "+str(inspector)):return
			print("SERVICE_WITH_REPAIR_INSPECTION_OK ",size," ",density," desk ",desk," inspection ",inspector)
	print("SERVICE_REPAIR_INSPECTION_12_OK")
	quit()
