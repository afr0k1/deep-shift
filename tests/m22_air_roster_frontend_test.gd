extends "res://tests/m22_light_freight_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(21,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m22" and s.goal==40 and s.resource_priority.get("lake_light_fleet")==true)
	if "old" in a:
		assert(s.active_worker_count()==6 and not s.oxygen_economy and not s.reinforcements_enabled and not g.hud._main_recruit_button.visible)
		key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("пустые Small Digger") and not g.pause_menu._brief_text.text.contains("Девять шахтёров"));key(KEY_F4)
		if "fresh" in a:
			clock_until("natural initial depletion",func():return s.oxygen_remaining<=145.,40.)
			await point_lake(GEN,KEY_3);await point_lake(CLINIC,KEY_5)
		assert(s.structures[CLINIC].powered and is_zero_approx(s.oxygen_rate()) and s.oxygen_remaining>144. and s.oxygen_remaining<=145.)
		var air:float=s.oxygen_remaining;var start:int=s.elapsed_ticks
		clock_until("old air stays still for 150 ticks",func():return s.elapsed_ticks>=start+150,10.)
		assert(s.oxygen_remaining==air and s.pending_reinforcement.is_empty());key(KEY_F5);assert(Save.read_slot().state.oxygen_economy==false)
		print("M22_LEGACY_SIX_SUSTAINED_NO_RECHARGE crew=6 air=",air," t=",s.elapsed_ticks);quit();return
	assert(s.oxygen_economy and s.resource_priority.get("air_reference_crew")==6 and s.oxygen_capacity==165. and s.reinforcements_enabled)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Девять шахтёров"));key(KEY_F4)
	var arrivals:Array=[];s.reinforcement_arrived.connect(func(port,cell,i):arrivals.append([port,cell,i]))
	var b:Button=g.hud._main_recruit_button
	if "layouts" in a:
		assert(s.active_worker_count()==9 and s.pending_reinforcement.is_empty())
		await point_lake(LAKE.STORE,KEY_1);var port:Button=g.hud._reinforcement_button
		var before:=[s.workers.duplicate(true),s.revealed.duplicate(),s.elapsed_ticks,s.oxygen_remaining]
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
			root.size=size
			for scale_type in ["compact","auto","large"]:
				g.hud.set_ui_scale(scale_type);await process_frame;await process_frame
				var boxes:Array=[]
				for button:Button in [port,b]:
					var r:=button.get_global_rect()
					assert(button.is_visible_in_tree() and button.disabled and root.get_visible_rect().grow(.7).encloses(r) and boxes.all(func(o):return not o.intersects(r)),str([size,scale_type,button.name,r]));boxes.append(r)
		assert(before==[s.workers,s.revealed,s.elapsed_ticks,s.oxygen_remaining])
		print("M22_BLOCKED_LANDING_18_LAYOUTS");quit();return
	if "loss" in a:
		assert(s.active_worker_count()==6 and s.crystals==3 and is_equal_approx(s.oxygen_rate(),-1.))
		clock_until("natural initial oxygen depletion, no orders",func():return s.failed,220.)
		assert(s.elapsed_ticks==4950 and s.active_worker_count()==6 and not s.finished and s.oxygen_remaining==0. and s.crystals==3 and s.cells[LAKE.SOUTH[0]]=="lava" and s.cells[LAKE.SOUTH[1]]=="lava")
		print("M22_SIX_NO_ORDERS_LOSS tick=",s.elapsed_ticks);quit();return
	if "fresh" in a:
		clock_until("unassisted oxygen loses twenty",func():return s.oxygen_remaining<=145.,40.)
		await point_lake(GEN,KEY_3);await point_lake(CLINIC,KEY_5)
		assert(s.structures[CLINIC].powered and s.reinforcement_capacity()==10 and is_equal_approx(s.oxygen_rate(),2./3.))
		var air:float=s.oxygen_remaining;var start:int=s.elapsed_ticks;until_ticks(150)
		assert(is_equal_approx(s.oxygen_remaining-air,(s.elapsed_ticks-start)*2./90.))
		key(KEY_1);g._process(0.);await process_frame
		assert(b.is_visible_in_tree() and b.disabled and b.tooltip_text.contains("свободного выхода"),str([b.visible,b.disabled,b.tooltip_text,s.workers.map(func(w):return w.cell)]))
		await point_lake(LAKE.STORE,KEY_1);var port:Button=g.hud._reinforcement_button
		assert(port.is_visible_in_tree() and port.disabled and s.pending_reinforcement.is_empty())
		await drive(1,Vector2i(6,8))
		for target in [7,8]:
			await hire_lake(target==7)
			assert(s.active_worker_count()==target-1 and is_equal_approx(s.oxygen_rate(),(11.-target)/6.))
			clock_until("physical landing "+str(target),func():return s.active_worker_count()==target,4.)
			assert(arrivals.back()==[LAKE.STORE,Vector2i(4,8),target-1])
			await drive(target-1,Vector2i(target,8))
		await hire_lake(false)
		clock_until("third actual order in flight",func():return s.pending_reinforcement.remaining<=.65,2.)
		assert(arrivals.size()==2 and s.active_worker_count()==8 and is_equal_approx(s.oxygen_rate(),1./3.));key(KEY_F5)
		var data:=Save.read_slot();assert(data.state.workers.size()==8 and data.state.pending_reinforcement==s.pending_reinforcement)
		for fault in ["ref","crew","origin","missing","capacity","fleet"]:
			var bad:Dictionary=data.duplicate(true)
			match fault:
				"ref":bad.state.resource_priority.air_reference_crew=9
				"crew":bad.state.reinforcements_enabled=false
				"origin":bad.state.pending_reinforcement.cell=CLINIC
				"missing":bad.state.resource_priority.erase("air_reference_crew")
				"capacity":bad.state.oxygen_capacity=200.
				"fleet":bad.state.resource_priority.erase("lake_light_fleet")
			assert(Save._prepare(bad).is_empty(),fault)
		print("M22_EIGHT_WAIT_FOR_NINTH arrivals=",arrivals," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	if "nine" in a:
		assert(s.active_worker_count()==8 and is_equal_approx(s.oxygen_rate(),1./3.) and not s.pending_reinforcement.is_empty())
		clock_until("ninth actually arrives",func():return s.active_worker_count()==9,3.)
		assert(arrivals==[[LAKE.STORE,Vector2i(4,8),8]] and is_equal_approx(s.oxygen_rate(),1./6.) and s.rescued==0)
		var air:float=s.oxygen_remaining;var start:int=s.elapsed_ticks;until_ticks(150)
		assert(is_equal_approx(s.oxygen_remaining-air,(s.elapsed_ticks-start)/180.))
		await flip_school();assert(is_equal_approx(s.oxygen_rate(),-1.5))
		air=s.oxygen_remaining;start=s.elapsed_ticks;until_ticks(90);assert(is_equal_approx(air-s.oxygen_remaining,(s.elapsed_ticks-start)*.05))
		await flip_school();assert(is_equal_approx(s.oxygen_rate(),1./6.));key(KEY_F5)
		assert(Save.read_slot().state.workers.size()==9);print("M22_NINE_CONFIRMED_RECOVERY rate=",s.oxygen_rate()," loss_on_outage=1.5 air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	if "ten" in a:
		assert(s.active_worker_count()==9);await drive(8,Vector2i(6,9));await hire_lake(false)
		await flip_school();assert(not s.pending_reinforcement.is_empty() and s.reinforcement_capacity()==9)
		var remaining:float=s.pending_reinforcement.remaining;until_ticks(100)
		assert(s.active_worker_count()==9 and s.pending_reinforcement.remaining==remaining and arrivals.is_empty())
		key(KEY_F5);assert(Save.read_slot().state.pending_reinforcement==s.pending_reinforcement)
		print("M22_TENTH_HELD_WITHOUT_SCHOOL ",remaining);quit();return
	if "hold" in a:
		assert(s.active_worker_count()==9 and not s.pending_reinforcement.is_empty() and not s.structures[CLINIC].powered)
		await flip_school();clock_until("held tenth arrives",func():return s.active_worker_count()==10,4.)
		assert(arrivals.size()==1 and arrivals.front()[2]==9 and is_zero_approx(s.oxygen_rate()) and b.disabled and b.tooltip_text.contains("предел"))
		var air:float=s.oxygen_remaining;until_ticks(200);assert(s.oxygen_remaining==air)
		print("M22_TEN_NO_REGEN t=",s.elapsed_ticks," air=",air);quit();return
	assert("win" in a and s.active_worker_count()==9 and s.crystals==1 and s.delivered_crystals==0)
	await point_lake(LANDING,KEY_4);assert(s.structures[LANDING].powered and s.crystals==0)
	for p in [Vector2i(4,3),Vector2i(6,7),Vector2i(6,10),Vector2i(9,9)]:await point_lake(p,KEY_1)
	clock_until("four mined crystals",func():return s.crystals==4,75.)
	await purchase("digger");await purchase("truck");assert(s.crystals==1 and s.parked_vehicles.size()==2)
	for kind in ["small_digger","small_truck"]:
		var p:=hull(kind);var found:=false
		for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
			g.world.focus_cell(p,8.,yaw);g.world.render(s,0.)
			if select_empty(p):found=true;break
		assert(found);await process_frame;var crew:Button=g.hud._parking_action;assert(crew.is_visible_in_tree() and not crew.disabled);input_click(crew.get_global_rect().get_center());await process_frame
	clock_until("trained Digger and Truck",func():return ix("small_digger")>=0 and ix("small_truck")>=0,75.)
	var driver:=ix("small_digger");await drive(driver,Vector2i(10,5));face(driver,Vector2i.RIGHT);key(KEY_UP)
	clock_until("real Digger opens first north wall",func():return s.cells[LAKE.NORTH[0]] in ["floor","rubble"],65.)
	key(KEY_F1);await point_lake(LAKE.NORTH[1],KEY_1)
	clock_until("north second crossing",func():return s.cells[LAKE.NORTH[1]] in ["floor","rubble"],75.)
	for wave in 35:
		if s.finished:break
		for p in s.revealed.keys():
			if s.queued.size()>=10:break
			if s.cells.get(p)=="crystal" and not s.queued.has(p) and s._route(s.base,p,true,false,false,true)!=null:await point_lake(p,KEY_1)
		for j in 210:g._process(1./30.);frame+=1
	assert(s.finished and not s.failed and s.active_worker_count()==9 and s.crystals==40 and s.delivered_crystals==43 and s.workers[driver].vehicle=="small_digger" and ix("small_truck")>=0 and s.cells[LAKE.SOUTH[0]]=="lava" and s.cells[LAKE.SOUTH[1]]=="lava")
	print("M22_LAKE_NINE_FLEET_WIN bank=",s.crystals," delivered=",s.delivered_crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit()
func pick(i:int):
	if not g.sim.workers[i].vehicle.is_empty():super.pick(i);return
	key(KEY_F1);key(KEY_1);g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.);assert(click_worker_pixel(i));g._process(0.)
func until_ticks(n:int):
	var start:int=g.sim.elapsed_ticks;clock_until("native fixed interval "+str(n),func():return g.sim.elapsed_ticks>=start+n,n/20.+2.)
func hire_lake(local:bool):
	var b:Button=g.hud._main_recruit_button
	if local:await point_lake(LAKE.STORE,KEY_1);b=g.hud._reinforcement_button
	assert(b.is_visible_in_tree() and not b.disabled,str([local,b.visible,b.disabled,b.tooltip_text,g.sim._reinforcement_bay(LAKE.STORE)]))
	input_click(b.get_global_rect().get_center());g._process(0.);await process_frame;assert(g.sim.pending_reinforcement.cell==LAKE.STORE)
func flip_school():
	await point_lake(CLINIC,KEY_1);var b:Button=g.hud._power_action
	assert(b.is_visible_in_tree() and not b.disabled);input_click(b.get_global_rect().get_center());g._process(0.);await process_frame
