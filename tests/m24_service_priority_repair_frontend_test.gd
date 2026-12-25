extends "res://tests/m24_auto_repair_course.gd"
const BRACE:=Vector2i(5,7)

func press(b:Button):
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g.set_process(false)

func open_desk():
	if not g.hud._jobs_open:await press(g.hud._job_disclosure)

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
		await launch_row(23);g.set_process(false)
		act("power_station",PLANT);act("support_station",SUPPORT);act("upgrade",SUPPORT)
		for tile in [Vector2i(1,8),Vector2i(1,7)]:act("road",tile)
		g.hud.select_mode("upgrade_station")
		while g._dock_facing!=Vector2i.LEFT:g.hud.dock_orientation_requested.emit()
		act("upgrade_station",WORKSHOP)
		if not check(g.sim.structures.get(WORKSHOP,{}).get("powered",false),"real powered workshop"):return
		for i in 720:g.sim.advance(.05);g._update_fog()
		g._process(0.)
		if not check(g.sim.structures[PLANT].get("integrity",100)==30 and not g.sim.structures[WORKSHOP].powered and not g.sim.workers.any(func(w):return w.get("engineer",false)),"actual natural collapse damage dark workshop"):return
		await open_desk();await press(g.hud._service_jobs_button)
		if not check(g.sim.job_order==["repair","brace","driver","dig","clear","build","haul"],"opt-in explicit service rows actual UI"):return
		await press(g.hud._job_rows.brace[3]);await press(g.hud._job_rows.repair[0])
		if not check(g.sim.job_order.front()=="brace" and not g.sim.job_enabled("repair"),"real priority and pause"):return
		await repair_button()
		act("reinforce",BRACE)
		if not check(PLANT in g.sim.pending_repairs() and BRACE in g.sim.pending_wall_braces() and not g.sim.workers.any(func(w):return w.state in ["repairing","training_engineer","reinforcing"]),"actual requests queued without premature claim"):return
		clock_until("actual high-priority wall secured",func():return g.sim.reinforced_walls.has(BRACE),20.)
		if not check(g.sim.reinforced_walls.has(BRACE) and PLANT in g.sim.pending_repairs() and not g.sim.workers.any(func(w):return w.state in ["repairing","training_engineer"]),"physical brace while repair paused"):return
		key(KEY_F5)
		print("SERVICE_M24_REPAIR_COLD_READY real damaged plant30, brace secured, saved repair pause")
	elif "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.current_id=="m24" and g.sim.service_jobs_enabled() and not g.sim.job_enabled("repair") and PLANT in g.sim.pending_repairs() and g.sim.reinforced_walls.has(BRACE),"cold advanced order, structural work and pause"):return
		g.world.focus_cell(Vector2i(2,2),8.0,-.7);g.world.render(g.sim,0.)
		cell(Vector2i(2,2),KEY_1)
		clock_until("freshly mined real energy delivered",func():return g.sim.crystals>=1,75.)
		act("road",Vector2i(1,6));act("power_station",Vector2i(2,6))
		if not check(g.sim.structures.get(Vector2i(2,6),{}).get("powered",false) and g.sim.structures[WORKSHOP].powered,"actual backup generator powers school"):return
		for i in 180:g._process(1./30.)
		if not check(PLANT in g.sim.pending_repairs() and g.sim.structures[PLANT].get("integrity",100)==30 and not g.sim.workers.any(func(w):return w.state in ["training_engineer","repairing"] or w.get("engineer",false)),"paused service prevents automatic retraining despite available power"):return
		await open_desk();await press(g.hud._job_rows.repair[3]);await press(g.hud._job_rows.repair[0])
		if not check(g.sim.job_order.front()=="repair" and g.sim.job_enabled("repair"),"actual raised and resumed repair"):return
		var candidate:=-1
		for i in 2000:
			g._process(1./30.)
			candidate=g.sim.workers.find_custom(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="spanner")
			if candidate>=0:break
		if not check(candidate>=0 and g.sim.workers[candidate].get("engineer",false) and not g.sim.workers[candidate].get("tools",[]).has("spanner") and PLANT in g.sim.pending_repairs(),"after resume actual trained engineer on physical tool trip"):return
		key(KEY_F5)
		print("SERVICE_M24_REPAIR_RESUMED_COLD_READY real training then physical Spanner trip")
	elif "finish" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var candidate:int=g.sim.workers.find_custom(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="spanner")
		if not check(candidate>=0 and g.sim.job_order.front()=="repair" and g.sim.job_enabled("repair") and PLANT in g.sim.pending_repairs() and not g.sim.workers[candidate].get("tools",[]).has("spanner"),"cold tool transit and service priority"):return
		var reached:=false
		for i in 2000:
			var w:Dictionary=g.sim.workers[candidate]
			if w.state=="fetching_tool" and w.cell==g.sim.base and w.path.is_empty():reached=true
			if w.get("tools",[]).has("spanner") and not reached:check(false,"tool cannot appear before physical store");return
			g._process(1./30.)
			if g.sim.structures[PLANT].get("integrity",100)==100:break
		if not check(reached and g.sim.workers[candidate].get("tools",[]).count("spanner")==1 and g.sim.structures[PLANT].powered and g.sim.structures[PLANT].get("integrity",100)==100,"actual resumed repair completed and power restored"):return
		await open_desk();await press(g.hud._service_jobs_button)
		if not check(g.sim.job_order==["dig","clear","build","haul"] and not g.sim.service_jobs_enabled(),"merge optional service rows preserves old base order"):return
		print("SERVICE_M24_REPAIR_REAL_OK natural damage30→100 and old default after restore")
	g.queue_free();await process_frame;await process_frame;quit()
