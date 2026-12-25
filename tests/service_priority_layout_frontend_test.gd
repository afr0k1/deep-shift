extends "res://tests/m02_split_resource_priority_frontend_test.gd"

func go():
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		g.completed=["m01"];g._show_menu();await process_frame
		await launch_row(1);g.set_process(false)
		for density in ["compact","auto","large"]:
			g.hud.set_ui_scale(density);await process_frame
			if not g.sim.split_resource_jobs():await split_on()
			await get_job_desk()
			if g.sim.service_jobs_enabled():await press(g.hud._service_jobs_button)
			await press(g.hud._service_jobs_button)
			if not check(g.sim.service_jobs_enabled() and g.sim.job_order.size()==8,"real eight row activation "+str(size)+density):return
			var controls:Array=[]
			for id in g.sim.job_order:
				for control in g.hud._job_rows[id]:controls.append(control)
			controls.append_array([g.hud._split_jobs_button,g.hud._job_reset,g.hud._job_disclosure,g.hud._auto_button,g.hud._service_jobs_button])
			var rect:=root.get_visible_rect()
			for i in controls.size():
				var a:Button=controls[i]
				if not check(a.is_visible_in_tree() and rect.grow(.5).encloses(a.get_global_rect()),"service control outside screen "+a.text+" "+str(size)+" "+density+" "+str(a.get_global_rect())):return
				for j in range(i+1,controls.size()):
					if not check(not a.get_global_rect().intersects(controls[j].get_global_rect()),"service desk overlap "+a.text+" "+str(a.get_global_rect())+" "+controls[j].text+" "+str(controls[j].get_global_rect())):return
			for panel in [g.hud._head,g.hud._foot,g.hud._steering,g.hud._rail,g.hud._flight]:
				if not check(not g.hud._priority.get_global_rect().intersects(panel.get_global_rect()),"service desk blocks panel "+str(panel.name)+" "+str(panel.get_global_rect())+" "+str(g.hud._priority.get_global_rect())):return
			await press(g.hud._job_rows.driver[3]);await press(g.hud._job_rows.driver[0]);await press(g.hud._job_rows.driver[0])
			if not check(g.sim.job_order.front()=="driver" and g.sim.job_enabled("driver"),"real new button selection, pause and resume"):return
			print("SERVICE_DESK_LAYOUT_OK ",size," ",density," desk=",g.hud._priority.get_global_rect())
	print("SERVICE_DESK_12_LAYOUTS_OK")
	quit()
