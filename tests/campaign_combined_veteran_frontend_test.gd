extends "res://tests/campaign_field_belt_frontend_test.gd"
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "graduate" in args:
		# Explicit unlock fixture only. No career/worker qualifications seeded.
		assert(g.crew_service.roster.is_empty())
		g.completed=["m01","m02","m03","m04","m05","m06","m07","m08","m09","m10","m11"]
		g._show_menu();await process_frame
		await launch_row(11);assert(g.current_id=="m12");g.set_process(false);g._process(0.)
		assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
		cell(Vector2i(2,8),KEY_3);cell(Vector2i(2,7),KEY_5);cell(Vector2i(2,7),KEY_1);g._process(0.);await process_frame
		var train:Button=g.hud._transport_action;assert(train.is_visible_in_tree() and not train.disabled)
		input_click(train.get_global_rect().get_center());await process_frame
		clock_until("one actual driver",func():return g.sim.workers.filter(func(w):return w.get("driver",false)).size()==1,30.)
		var ix:int=g.sim.workers.find_custom(func(w):return w.get("driver",false))
		assert(ix>=0 and g.sim.workers[ix].state=="idle")
		await upgrade(ix)
		clock_until("same driver earns third tool slot",func():return g.sim.workers[ix].belt_level==1,30.)
		assert(g.crew_service.earned[ix]==65 and g.sim.workers[ix].driver)
		for c in [Vector2i(10,4),Vector2i(11,4),Vector2i(18,4)]:
			cell(c,KEY_1);clock_until("new dry gallery",func():return g.sim.cells[c] in ["floor","rubble"],45.)
		for wave in 140:
			if g.sim.finished or g.sim.failed:break
			for c in g.sim.revealed:
				if g.sim.queued.size()>=10:break
				if g.sim.cells[c]=="crystal" and not g.sim.queued.has(c) and g.sim._route(g.sim.base,c,true)!=null:
					var at:=screen_cell(c)
					if at.is_finite():key(KEY_1);input_click(at)
			for k in 75:
				if not g.sim.finished:g._process(1./30.)
		assert(g.sim.finished and not g.sim.failed and g.sim.crystals==20)
		assert(g.crew_service.roster.size()==1 and g.crew_service.roster["m12:%d"%ix]==65)
		print("COMBINED_VETERAN_GRADUATED M12 20/20 same worker actual Driver and level 1 belt; oxygen=",g.sim.oxygen_remaining)
		quit();return
	if "deploy" in args:
		await launch_row(12);assert(g.current_id=="m13");g.set_process(false);g._process(0.)
		assert(g.crew_service.roster.size()==1 and g.crew_service.roster.values()[0]==65)
		var n:int=g.sim.workers.size()
		cell(g.sim.base,KEY_1);await process_frame
		var recruit:Button=g.hud._reinforcement_button;assert(recruit.is_visible_in_tree() and not recruit.disabled)
		input_click(recruit.get_global_rect().get_center());await process_frame
		clock_until("actual compound veteran arrives",func():return g.sim.workers.size()==n+1,20.)
		if "named" in args:assert(g._worker_names.get(n)=="Искра")
		assert(g.sim.workers[n].driver and g.sim.workers[n].belt_level==1 and g.sim.workers[n].tools==["drill"])
		key(KEY_F5);assert(not Save.read_slot().is_empty())
		print("COMBINED_VETERAN_DEPLOYED M13 actual arrival both driver and belt; stock untouched")
		quit();return
	if "drive" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m13" and g.crew_service.assigned.size()==1)
		var ix:int=g.crew_service.assigned.keys()[0]
		if "named" in args:assert(g._worker_names.get(ix)=="Искра")
		assert(g.sim.workers[ix].driver and g.sim.workers[ix].belt_level==1)
		for c in [Vector2i(6,8),Vector2i(5,7),Vector2i(5,5)]:cell(c,KEY_1)
		clock_until("crystals for platform and vehicle",func():return g.sim.crystals>=4,70.)
		cell(Vector2i(2,8),KEY_3);cell(Vector2i(2,7),KEY_5);cell(Vector2i(2,9),KEY_4)
		clock_until("powered pad",func():return g.sim.structures.get(Vector2i(2,9),{}).get("powered",false) and g.sim.workers[ix].state=="idle",45.)
		key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
		var buy:Button=g.hud._tools["vehicle_scout"][0]
		assert(buy.is_visible_in_tree());input_click(buy.get_global_rect().get_center());input_click(screen_cell(Vector2i(2,9)))
		clock_until("same graduate actually drives",func():return g.sim.workers[ix].vehicle=="hover_scout",45.)
		assert(g.sim.workers[ix].belt_level==1 and g.sim.workers.filter(func(w):return w.get("driver",false)).size()==1)
		print("COMBINED_VETERAN_COLD_DRIVES M13 actual Hover Scout without retraining, same three-slot driver")
		quit();return
	assert(false,"required test mode")
