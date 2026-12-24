extends "support/screen_player.gd"
func go():
	root.size=Vector2i(1280,720);var args=OS.get_cmdline_user_args()
	captures=DisplayServer.get_name()!="headless";g=Game.instantiate();root.add_child(g);await process_frame
	if "graduate" in args or "replay" in args:await graduate()
	else:await deploy("baseline" in args)
	g.queue_free();await process_frame;quit()
func graduate():
	await launch_row(11);assert(g.current_id=="m12");g.set_process(false);g._process(0.)
	cell(Vector2i(2,8),KEY_3);cell(Vector2i(2,7),KEY_5);cell(Vector2i(2,7),KEY_1);g._process(0.);await process_frame
	var train=g.hud._transport_action;assert(train.is_visible_in_tree() and not train.disabled)
	input_click(train.get_global_rect().get_center());clock_until("one driver",func():return g.sim.workers.filter(func(w):return w.get("driver",false)).size()==1,30.)
	for c in [Vector2i(10,4),Vector2i(11,4),Vector2i(18,4)]:
		cell(c,KEY_1);clock_until("new dry gallery",func():return g.sim.cells[c] in ["floor","rubble"],45.)
	for wave in 140:
		if g.sim.finished or g.sim.failed:break
		for c in g.sim.revealed:
			if g.sim.queued.size()>=10:break
			if g.sim.cells[c]=="crystal" and not g.sim.queued.has(c) and g.sim._route(g.sim.base,c,true)!=null:
				var p:=screen_cell(c)
				if p.is_finite():key(KEY_1);input_click(p)
		for n in 75:
			if not g.sim.finished:g._process(1./30.)
	assert(g.sim.finished and not g.sim.failed and g.sim.crystals==20)
	if "replay" in OS.get_cmdline_user_args():assert(g.crew_service.roster.size()==1)
	print("GRADUATE_M12 finished; actual driver index=",g.sim.workers.find_custom(func(w):return w.get("driver",false))," stock=",g.sim.crystals)
	await shot("graduated")
func deploy(baseline:bool):
	await launch_row(12);assert(g.current_id=="m13");g.set_process(false);g._process(0.)
	var u:int=g.sim.workers.size();assert(u==5 and not g.sim.workers.any(func(w):return w.get("driver",false)))
	cell(g.sim.base,KEY_1);await process_frame
	var recruit:Button=g.hud._reinforcement_button;assert(recruit.is_visible_in_tree() and not recruit.disabled)
	input_click(recruit.get_global_rect().get_center());input_click(recruit.get_global_rect().get_center());clock_until("arrival at real depot",func():return g.sim.workers.size()==u+1,12.)
	print("M13_ARRIVAL after cold start driver=",g.sim.workers[u].get("driver",false)," crew=",g.sim.workers.size())
	if baseline:
		assert(not g.sim.workers[u].get("driver",false));print("VETERAN_MISSING_CONFIRMED");return
	assert(g.sim.workers[u].get("driver",false))
	await shot("specialist-arrived")
	var id:String=g.crew_service.assigned[u];assert(id=="m12:0")
	# The older record was never attached to a whole squad. Saving in the field and
	# reopening the checkpoint must preserve exactly this assignment before the next request.
	key(KEY_F5);key(KEY_ESCAPE);await process_frame;await process_frame
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame;input_click(g.menu._continue_button.get_global_rect().get_center())
	assert(g.current_id=="m13" and g.crew_service.assigned[u]==id and g.sim.workers[u].get("driver",false))
	g.set_process(false);g._process(0.)
	# Gather enough crystal, then order a Hover Scout at a powered pad without ever using Train.
	for c in [Vector2i(6,8),Vector2i(5,7),Vector2i(5,5)]:cell(c,KEY_1)
	clock_until("crystals for platform and vehicle",func():return g.sim.crystals>=4,70.)
	cell(Vector2i(2,8),KEY_3);cell(Vector2i(2,7),KEY_5);cell(Vector2i(2,9),KEY_4)
	clock_until("powered pad",func():return g.sim.structures.get(Vector2i(2,9),{}).get("powered",false) and g.sim.workers[u].state=="idle",45.)
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());var buy:Button=g.hud._tools["vehicle_scout"][0]
	assert(buy.is_visible_in_tree());input_click(buy.get_global_rect().get_center());input_click(screen_cell(Vector2i(2,9)))
	clock_until("same graduate actually drives",func():return g.sim.workers[u].vehicle=="hover_scout",45.)
	assert(g.sim.workers.filter(func(w):return w.get("driver",false)).size()==1)
	await shot("veteran-driving")
	cell(g.sim.base,KEY_1);await process_frame;input_click(recruit.get_global_rect().get_center());clock_until("next recruit",func():return g.sim.workers.size()==u+2,15.)
	assert(not g.sim.workers[u+1].get("driver",false) and g.crew_service.assigned.size()==1 and g.crew_service.roster.size()==1)
	print("VETERAN_DRIVER_OK index=",u," ordinary next worker=",u+1);await shot("returned-driver")
