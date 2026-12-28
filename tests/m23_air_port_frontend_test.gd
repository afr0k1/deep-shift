extends "res://tests/m23_life_support_frontend_test.gd"
const SECOND:=Vector2i(1,8)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(22,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m23" and s.oxygen_economy and s.stock_slug.air_reference==100.)
	if "old" in a:
		assert(s.active_worker_count()==9 and not s.reinforcements_enabled and s.structures[AIR].powered and s.structures[SECOND].powered and s.reinforcement_capacity()==20 and s.pending_reinforcement.is_empty() and not g.hud._main_recruit_button.is_visible_in_tree())
		var actual:=[s.workers.size(),s.ore,s.crystals];g.hud.main_reinforcement_requested.emit();assert(s.pending_reinforcement.is_empty() and actual==[s.workers.size(),s.ore,s.crystals])
		key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("меньше 30%") and not g.pause_menu._brief_text.text.contains("свободного выхода"));key(KEY_F4)
		print("M23_PRE_PORT_FINITE_AIR_TWO_STATIONS_KEEP_NINE t=",s.elapsed_ticks," bank=",s.crystals," air=",s.oxygen_remaining);quit();return
	assert(s.reinforcements_enabled and s.resource_priority.get("basics_crew_port")==true and s.resource_priority.air_reference_crew==9)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("свободного выхода"));key(KEY_F4)
	var button:Button=g.hud._main_recruit_button
	if "fresh" in a:
		await no_auto();steps(90)
		assert(button.is_visible_in_tree() and button.disabled and button.tooltip_text.contains("предел") and s.active_worker_count()==9 and s.oxygen_remaining<100. and is_equal_approx(s.oxygen_rate(),-1.))
		input_click(button.get_global_rect().get_center());assert(s.pending_reinforcement.is_empty())
		key(KEY_3);await click_map(GEN);assert(s.structures[GEN].powered)
		key(KEY_5);await click_map(AIR);assert(s.structures[AIR].powered)
		key(KEY_F);await click_map(Vector2i(2,9));assert(s.structures[Vector2i(2,9)].powered)
		await known_exit();assert(s.active_worker_count()==9 and s.reinforcement_capacity()==10)
		var before:=[s.ore,s.crystals,s.delivered_crystals];await hire()
		assert(s.active_worker_count()==9 and is_equal_approx(s.oxygen_rate(),1./9.) and s.pending_reinforcement.cell==s.base)
		clock_until("tenth miner arrives from the actual Tool Store",func():return s.active_worker_count()==10,5.)
		assert(s.oxygen_rate()==0. and before==[s.ore,s.crystals,s.delivered_crystals] and s.pending_reinforcement.is_empty() and s.workers[9].cell.distance_squared_to(s.base)==1)
		var air:float=s.oxygen_remaining;steps(120)
		assert(s.oxygen_remaining==air and button.disabled and button.tooltip_text.contains("предел"))
		input_click(button.get_global_rect().get_center());assert(s.pending_reinforcement.is_empty())
		key(KEY_5);await click_map(SECOND);assert(s.structures.get(SECOND,{}).get("powered",false) and s.reinforcement_capacity()==20,s.message)
		await known_exit();await hire();assert(s.active_worker_count()==10 and (is_equal_approx(s.oxygen_rate(),10./9.) or s.oxygen_remaining==100.))
		await power_air(false,SECOND);var order:Dictionary=s.pending_reinforcement.duplicate(true);var flat:float=s.oxygen_remaining
		steps(120);assert(s.pending_reinforcement==order and s.active_worker_count()==10 and s.oxygen_remaining==flat and s.reinforcement_capacity()==10)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.pending_reinforcement==order and slot.state.workers==s.workers)
		for fault in ["missing","port","shape","crew","air"]:
			var bad:=slot.duplicate(true)
			match fault:
				"missing":bad.state.resource_priority.erase("basics_crew_port")
				"port":bad.state.pending_reinforcement.cell=AIR
				"shape":bad.state.resource_priority.basics_crew_port=1
				"crew":bad.state.reinforcements_enabled=false
				"air":bad.state.resource_priority.erase("air_reference_crew")
			assert(Save._prepare(bad).is_empty())
		print("M23_TEN_AND_STALLED_ELEVENTH_COLD_F5 t=",s.elapsed_ticks," bank=",s.crystals," air=",flat);quit();return
	if "arrive" in a:
		assert(s.active_worker_count()==10 and not s.structures[SECOND].powered and not s.pending_reinforcement.is_empty() and s.oxygen_rate()==0. and s.reinforcement_capacity()==10)
		var arrivals:Array=[];var arrived:=func(port,cell,i):arrivals.append([port,cell,i])
		s.reinforcement_arrived.connect(arrived);var stock:=[s.ore,s.crystals,s.delivered_crystals]
		await power_air(true,SECOND);clock_until("stalled eleventh arrival after restoring capacity",func():return s.active_worker_count()==11,7.)
		assert(arrivals.size()==1 and arrivals[0][0]==s.base and arrivals[0][2]==10 and s.workers[10].cell==arrivals[0][1] and s.workers[10].cell.distance_squared_to(s.base)==1 and s.pending_reinforcement.is_empty())
		await power_air(false,SECOND);assert(is_equal_approx(s.oxygen_rate(),-1./9.) and s.reinforcement_capacity()==10 and s.active_worker_count()==11)
		var before:float=s.oxygen_remaining;steps(90);assert(s.oxygen_remaining<before and s.active_worker_count()==11);await power_air(true,SECOND)
		for n in range(12,21):
			await known_exit();await hire()
			clock_until("field crew "+str(n),func():return s.active_worker_count()==n,6.)
			assert(arrivals.size()==n-10 and arrivals.back()[2]==n-1 and s.workers[n-1].cell==arrivals.back()[1])
		s.reinforcement_arrived.disconnect(arrived)
		assert(stock==[s.ore,s.crystals,s.delivered_crystals] and s.oxygen_rate()==0. and s.reinforcement_capacity()==20 and button.disabled and button.tooltip_text.contains("предел"))
		key(KEY_F5);assert(Save.read_slot().state.workers.size()==20)
		print("M23_TWENTY_FROM_TWO_STATIONS exactly ten arrivals after cold, reserve=",s.oxygen_remaining," stock=",stock," tick=",s.elapsed_ticks);quit();return
	if "finish" in a:
		assert(s.active_worker_count()==20 and s.reinforcement_capacity()==20 and s.oxygen_rate()==0. and not s.auto_collect)
		await auto_on();await finish_field()
		assert(s.finished and not s.failed and s.crystals==45 and s.active_worker_count()==20 and s.oxygen_remaining>0.)
		print("M23_PLAYER_GROWN_CREW_WIN count=",s.active_worker_count()," bank=",s.crystals," mined=",s.delivered_crystals," reserve=",s.oxygen_remaining," tick=",s.elapsed_ticks);quit();return
	assert(false,"unknown phase")
func hire():
	var b:Button=g.hud._main_recruit_button;assert(b.is_visible_in_tree() and not b.disabled,str([b.visible,b.disabled,b.tooltip_text,g._known_reinforcement_ports()]))
	input_click(b.get_global_rect().get_center());g._process(0.);await process_frame
	assert(not g.sim.pending_reinforcement.is_empty())
func known_exit():
	var s=g.sim
	if s._reinforcement_bay(s.base)!=s.NONE:return
	var near:Array=range(s.workers.size());near.reverse()
	for i in near:
		var w:Dictionary=s.workers[i]
		if w.cell.distance_squared_to(s.base)!=1 or not s.can_order_pickup(w):continue
		key(KEY_1);g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.)
		if not click_worker_pixel(i):continue
		var tiles:Array=s.revealed.keys();tiles.sort_custom(func(c,d):return c.distance_squared_to(s.base)<d.distance_squared_to(s.base))
		for c in tiles:
			if c in [SECOND,AIR,GEN,Vector2i(2,9)] or s.cells.get(c)!="floor" or c.distance_squared_to(s.base)<4 or s.structures.has(c) or s.piles.has(c) or s.workers.any(func(k):return k.cell==c) or s._route(w.cell,c,false)==null:continue
			await click_right(c)
			if w.state!="direct_move":continue
			clock_until("selected miner clears crew exit",func():return w.state=="idle" and w.cell==c,25.)
			assert(s._reinforcement_bay(s.base)!=s.NONE);return
	assert(false,"no physical action cleared Tool Store door")
