extends "res://tests/m24_empty_small_cutter.gd"
const FIRST:=Vector2i(9,4)
const SECOND:=Vector2i(11,4)

func press(b:Button):
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g.set_process(false)

func open_desk():
	if not g.hud._jobs_open:await press(g.hud._job_disclosure)

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	if "queue" in args:
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
		if not check(g.current_id=="m24" and g.sim.parked_vehicles[bay].kind=="small_laser_cutter" and g.sim.parked_vehicles[bay].vehicle_paid_crystals==3 and g.sim.structures[SUPPORT].powered,"actual paid empty cutter and powered driver school"):return
		await open_desk();await press(g.hud._service_jobs_button)
		await press(g.hud._job_rows.driver[3]);await press(g.hud._job_rows.driver[0])
		if not check(g.sim.service_jobs_enabled() and g.sim.job_order.front()=="driver" and not g.sim.job_enabled("driver"),"actual top-ranked but paused driver task"):return
		if not check(pick_rig(g.world.parked[bay],-1,bay) and g.hud._parking_action.text=="Водитель","actual paid hull request control"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.parked_vehicles[bay].get("driver_requested",false) and not g.sim.workers.any(func(w):return w.state in ["training_driver","boarding_parked"]),"paused driver's actual request stays pending with power"):return
		# Keep all but one free operator occupied with real long surveyed
		# ground moves, so two marked dig tasks genuinely compete for the
		# next worker. No worker states or paths are assigned by the test.
		var idle:Array=[]
		for i in g.sim.workers.size():
			if g.sim.workers[i].state=="idle" and g.sim.workers[i].vehicle=="":idle.append(i)
		if not check(idle.size()>=2,"actual free crew available"):return
		var destinations:Array=[]
		for c in g.sim.revealed:
			if g.sim.cells.get(c,"") in ["floor","rubble"] and not g.sim.structures.has(c) and not g.sim.construction_sites.has(c):destinations.append(c)
		for i in idle.slice(1):
			var w:Dictionary=g.sim.workers[i];var best:=Vector2i(-1,-1);var distance:=0
			for c in destinations:
				var route=g.sim._route(w.cell,c,false,false,false,true,false,w)
				if route!=null and route.size()>distance:best=c;distance=route.size()
			if not check(distance>=4,"real long path for competing worker "+str(i)):return
			key(KEY_1);g.world.miner_pressed.emit(i);g.world.ground_command.emit(best)
			if not check(w.state=="direct_move","physical work assigned through input"):return
		if not check(g.sim.revealed.has(FIRST) and g.sim.revealed.has(SECOND) and g.sim.cells[FIRST]=="crystal" and g.sim.cells[SECOND]=="crystal","actual accessible crystal seams"):return
		act("dig",FIRST);act("dig",SECOND)
		g.sim.advance(.05);g._update_fog();g._process(0.)
		if not check(g.sim.workers.any(func(w):return w.target==FIRST and w.state in ["moving","digging"]) and not g.sim.workers.any(func(w):return w.target==SECOND and w.state in ["moving","digging"]) and g.sim.parked_vehicles[bay].get("driver_requested",false) and not g.sim.workers.any(func(w):return w.state in ["training_driver","boarding_parked"]),"one actual excavator claims first seam, second and driver wait"):return
		key(KEY_F5)
		print("SERVICE_M24_DRIVER_COLD_READY actual paid hull, powered school, one excavator, second drill and driver wait")
	elif "read" in args:
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
		if not check(g.sim.service_jobs_enabled() and g.sim.job_order.front()=="driver" and not g.sim.job_enabled("driver") and g.sim.parked_vehicles[bay].get("driver_requested",false) and SECOND in g.sim.queued,"cold rank, pause, real request and waiting dig"):return
		await open_desk();await press(g.hud._job_rows.driver[0])
		if not check(g.sim.job_enabled("driver") and g.sim.job_order.front()=="driver","real highest-priority driver resumed"):return
		var driver_tick:=-1;var second_tick:=-1
		for t in 1500:
			g._process(1./30.)
			if driver_tick<0 and g.sim.workers.any(func(w):return w.state in ["training_driver","boarding_parked"]):driver_tick=t
			if second_tick<0 and g.sim.workers.any(func(w):return w.target==SECOND and w.state in ["moving","digging"]):second_tick=t
			if driver_tick>=0:break
		if not check(driver_tick>=0 and (second_tick<0 or second_tick>=driver_tick),"first free operator sent to higher-ranked real driving order before next dig: "+str(driver_tick)+" / "+str(second_tick)):return
		key(KEY_F5)
		print("SERVICE_M24_DRIVER_COURSE_COLD_READY driver at tick ",driver_tick," second seam claimant ",second_tick)
	elif "finish" in args:
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
		var stock:int=g.sim.crystals
		if not check(g.sim.job_order.front()=="driver" and g.sim.job_enabled("driver") and g.sim.workers.any(func(w):return w.state in ["training_driver","boarding_parked"]),"cold real driving course/boarding order"):return
		clock_until("actual driver completes qualification and mounts previously paid vehicle",func():return g.sim.workers.any(func(w):return w.vehicle=="small_laser_cutter"),60.)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_laser_cutter")
		if not check(index>=0 and g.sim.workers[index].get("driver",false) and g.sim.workers[index].vehicle_paid_crystals==3 and not g.sim.parked_vehicles.has(bay) and g.sim.crystals>=stock,"physical unique paid hull boarded without further debit"):return
		await open_desk();await press(g.hud._service_jobs_button)
		if not check(not g.sim.service_jobs_enabled() and g.sim.job_order==["dig","clear","build","haul"],"old default restored without removing mounted vehicle"):return
		print("SERVICE_M24_DRIVER_REAL_OK unique trained mounted cutter, older dig orders remain ordinary")
	g.queue_free();await process_frame;await process_frame;quit()
