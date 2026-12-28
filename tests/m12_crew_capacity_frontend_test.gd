extends "res://tests/selected_driller_hold_frontend_test.gd"
const PASS:=[Vector2i(10,4),Vector2i(11,4),Vector2i(18,4)]
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(11,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m12" and s.oxygen_economy and s.rescue_goal==0)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Если после спасения людей больше десяти")==("old" not in a));key(KEY_F4)
	if "old" in a:
		assert(s.rescued==4 and s.workers.size()==7 and not s.reinforcements_enabled and not s.voluntary_evacuation_enabled())
		assert(not g.hud._main_recruit_button.visible);await hold_click(3);assert(not g.hud._miner_evacuation.visible)
		print("M12_OLD_GROUP_STILL_NO_PORT_OR_DEPARTURE");quit();return
	assert(s.reinforcements_enabled and s.voluntary_evacuation_enabled())
	var arrivals:Array=[];s.reinforcement_arrived.connect(func(p,c,i):arrivals.append([p,c,i]))
	if "fresh" in a:
		assert(s.stranded.size()==4 and s.rescued==0 and s.active_worker_count()==3)
		for i in 3:await move(i,[Vector2i(6,8),Vector2i(6,9),Vector2i(5,9)][i])
		key(KEY_3);await click_map(Vector2i(2,8));key(KEY_5);await click_map(Vector2i(2,7))
		assert(s._has_powered_building("support_station") and s.reinforcement_capacity()==10)
		assert(s.resource_priority.rescue_port_crew.is_empty() and s.crystals==2 and s.ore==2)
		key(KEY_1);g._process(0.);order();assert(not s.pending_reinforcement.is_empty());clock_until("port halfway ready",func():return s.pending_reinforcement.remaining<=.7,2.)
		assert(arrivals.is_empty() and s.workers.size()==3 and s.rescued==0)
		key(KEY_F5);var data:=Save.read_slot()
		assert(data.state.pending_reinforcement==s.pending_reinforcement and data.state.resource_priority.rescue_port_crew.is_empty());print("M12_PORT_PREPARING_F5");quit();return
	if "seven" in a:
		assert(not s.pending_reinforcement.is_empty() and s.active_worker_count()==3)
		for target in [4,5,6,7]:
			if target!=4:order()
			clock_until("real arrival gives "+str(target),func():return s.active_worker_count()==target,4.)
			assert(arrivals.back()[0]==s.base and arrivals.back()[1].distance_squared_to(s.base)==1 and arrivals.back()[2]==target-1 and s.rescued==0)
			await move(target-1,[Vector2i(4,6),Vector2i(5,6),Vector2i(6,6),Vector2i(7,6)][target-4])
		assert(s.resource_priority.rescue_port_crew==[3,4,5,6] and s.stranded.size()==4 and s.workers.size()==7)
		var fresh:Array=[];s.worker_rescued.connect(func(i,p,sea):fresh.append([i,p,sea]))
		for p in PASS:
			key(KEY_1);await click_map(p);clock_until("authored crossing "+str(p),func():return s.cells[p] in ["rubble","floor"],50.)
			if p!=PASS[2]:assert(s.active_worker_count()==7 and s.rescued==0)
		assert(s.active_worker_count()==11 and s.rescued==4 and s.reinforcement_capacity()==10 and fresh.size()==4 and arrivals.size()==4)
		for i in 4:assert(fresh[i][0]==7+i and fresh[i][2]==false)
		assert(g.hud._main_recruit_button.disabled and is_equal_approx(s.oxygen_rate(),-1./3.))
		var air:float=s.oxygen_remaining;steps(150);assert(is_equal_approx(air-s.oxygen_remaining,4./3.))
		key(KEY_F5);var data:=Save.read_slot();assert(data.state.workers.size()==11)
		for fault in ["missing","duplicate","out","feature","no_rescue"]:
			var bad:Dictionary=data.duplicate(true)
			match fault:
				"missing":bad.state.resource_priority.erase("rescue_port_crew")
				"duplicate":bad.state.resource_priority.rescue_port_crew=[3,3,5,6]
				"out":bad.state.resource_priority.rescue_port_crew=[3,4,5,11]
				"feature":bad.state.resource_priority.erase("voluntary_evacuation")
				"no_rescue":bad.state.rescued=0
			assert(Save._prepare(bad).is_empty(),fault)
		print("M12_SEVEN_PLUS_FOUR_F5 arrivals=",arrivals," discovered=",fresh," bank=",s.crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	if "recall" in a or "second" in a:
		assert(s.active_worker_count()==11 and s.reinforcement_capacity()==10 and is_equal_approx(s.oxygen_rate(),-1./3.))
		if "recall" in a:
			await leave(7,false);assert(s.active_worker_count()==11)
			await leave(7,true);assert(s.active_worker_count()==10 and is_zero_approx(s.oxygen_rate()))
			var air:float=s.oxygen_remaining;steps(120);assert(is_equal_approx(air,s.oxygen_remaining))
			await leave(9,true);assert(s.active_worker_count()==9 and is_equal_approx(s.oxygen_rate(),1./3.))
			print("M12_RECALL_TWO nine running with one station, rescues=",s.rescued," bank=",s.crystals)
		else:
			var before:Vector2i=Vector2i(s.ore,s.crystals);key(KEY_5);await click_map(Vector2i(2,9))
			assert(s.structures[Vector2i(2,9)].powered and s.structures[Vector2i(2,7)].powered and s.active_worker_count()==11 and s.reinforcement_capacity()==20)
			assert(Vector2i(s.ore,s.crystals)==before-Vector2i(2,1) and is_equal_approx(s.oxygen_rate(),3.));print("M12_SECOND_STATION eleven running, bank=",s.crystals," air=",s.oxygen_remaining)
		assert(s.rescued==4 and arrivals.is_empty() and not s.finished)
		key(KEY_F5);var data:=Save.read_slot();assert(data.state.workers==s.workers);quit();return
	assert("win" in a and s.rescued==4 and s.active_worker_count() in [9,11])
	var count:int=s.active_worker_count();var stock:int=s.crystals
	for wave in 18:
		if s.finished:break
		key(KEY_1)
		for p in s.revealed.keys():
			if s.queued.size()>=10:break
			if s.cells.get(p)=="crystal" and not s.queued.has(p) and s._route(s.base,p,true,false,false,true)!=null:await click_map(p)
		steps(250)
	assert(s.finished and s.crystals==20 and s.delivered_crystals==20-stock and s.active_worker_count()==count and s.rescued==4 and arrivals.is_empty())
	print("M12_CREW_WIN crew=",count," stock=",s.crystals," deliveries=",s.delivered_crystals," air=",s.oxygen_remaining);quit()
func order():
	var b:Button=g.hud._main_recruit_button;assert(b.is_visible_in_tree() and not b.disabled,str([b.visible,b.disabled,b.tooltip_text,g._known_reinforcement_ports(),g.sim.base,g.sim.structures.get(g.sim.base),g.sim._reinforcement_bay(g.sim.base),g.mode]))
	input_click(b.get_global_rect().get_center());g._process(0.);assert(g.sim.pending_reinforcement.cell==g.sim.base)
func move(i:int,p:Vector2i):
	await hold_click(i);await click_right(p);var w:Dictionary=g.sim.workers[i];assert(w.state=="direct_move");clock_until("free crew clears landing",func():return w.state=="idle" and w.cell==p,25.)
func leave(i:int,confirm:bool):
	await hold_click(i);var b:Button=g.hud._miner_evacuation;assert(b.is_visible_in_tree() and not b.disabled)
	var tick:int=g.sim.elapsed_ticks;input_click(b.get_global_rect().get_center());await process_frame
	var d:Window=g._evacuation_dialog;assert(d.visible and g._evacuation_index==i)
	if confirm:d.get_ok_button().grab_focus()
	else:d.get_cancel_button().grab_focus()
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=KEY_ENTER;e.physical_keycode=KEY_ENTER;e.pressed=down;d.push_input(e,true)
	await process_frame;await process_frame;assert(not d.visible and g.sim.elapsed_ticks==tick and (g.sim.workers[i].state=="evacuated")==confirm);g._process(0.)
