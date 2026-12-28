extends "res://tests/m19_shore_air_return_frontend_test.gd"
func select_who(i:int)->bool:
	key(KEY_F1);key(KEY_1)
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(g.sim.workers[i].cell,8.,yaw);g.world.render(g.sim,0.)
		if click_worker_pixel(i) and g._selected_miner==i:g._process(0.);return true
	return false
func send_away(i:int):
	assert(select_who(i),str([i,g.sim.workers[i].cell]));var b:Button=g.hud._miner_evacuation
	assert(b.is_visible_in_tree() and not b.disabled,str([i,g.sim.workers[i].state]))
	await click_action(b);assert(g._evacuation_index==i and g._evacuation_dialog.visible);await answer(g._evacuation_dialog.get_ok_button())
	assert(g.sim.workers[i].state=="evacuated" and g._selected_miner!=i)
func walk(i:int,destination:Vector2i):
	assert(select_who(i));var clicked:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(destination,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(destination)
		if not at.is_finite() or g.world._is_crew_pointer_blocked(at):continue
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
		clicked=true;break
	assert(clicked);await process_frame
	var w:Dictionary=g.sim.workers[i];assert(w.state=="direct_move");clock_until("clear selected shore landing",func():return w.state=="idle" and w.cell==destination,40.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var a:=OS.get_cmdline_user_args();var s=g.sim;var founder:=founder_id()
	var door:Vector2i=FIELD+s.structures[FIELD].field_store_front;assert(g.current_id=="m19" and s.structures[FIELD].powered and s.structures[SOUTH].powered and not s.structures[HOME_AIR].powered and s.cells[GATE]=="wall" and s.rescued==0 and s.water_rescued==0)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Свободных шахтёров со старого")==("old" not in a));key(KEY_F4)
	if "old" in a:
		assert(s.active_worker_count()==7 and not s.voluntary_evacuation_enabled());assert(select_who(0));assert(not g.hud._miner_evacuation.is_visible_in_tree())
		assert(s.building_return_value(HOME_AIR)==Vector2i(2,1) and s.resource_priority.shore_port_crew==[6] and not s.can_evacuate_worker(0))
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("voluntary_evacuation"));print("M19_HISTORIC_TWO_BANKS_SEVEN_NO_DEPARTURE t=",s.elapsed_ticks);quit();return
	assert(s.voluntary_evacuation_enabled() and founder>=0 and s.workers[founder].rapid_berth==WATER)
	if "north" in a:
		assert(s.crystals==0 and s.active_worker_count()==7 and s.workers[6].cell==door)
		var saved:int=s.delivered_crystals
		for wave in 18:
			var choices:Array=[]
			for p in s.revealed:
				if p.x<10 and s.cells[p]=="crystal" and not s.queued.has(p) and s._route(s.base,p,true,false,false,true)!=null:choices.append(p)
			for p in choices:tile(p)
			clock_until("physical receipt of all revealed northern ore batches",func():return s.queued.is_empty() and s.workers.all(func(w):return w.state=="idle" and w.cargo=="") and s.piles.keys().all(func(p):return p.x>=10 or s.piles[p].get("crystal",0)==0),170.)
			if choices.is_empty():break
		print("M19_NORTHERN_CLEANUP bank=",s.crystals," mined=",s.delivered_crystals," remaining=",s.cells.keys().filter(func(p):return p.x<10 and s.cells[p]=="crystal"))
		assert(s.crystals>=9 and s.delivered_crystals==saved+s.crystals and s.cells[GATE]=="wall" and no_land_route(s.workers[6],door))
		await look(SOUTH);await click_action(g.hud._power_action);assert(is_equal_approx(s.oxygen_rate(),-7./6.))
		assert(select_who(founder) and g.hud._miner_evacuation.disabled and g.hud._miner_evacuation.tooltip_text.contains("пришвартованный катер") and not s.can_evacuate_worker(founder))
		var list:Array=[]
		for i in s.workers.size():
			if s.workers[i].cell.x<10:list.append(i)
		assert(list.size()==5)
		var count:int=s.active_worker_count();var unchanged:=[s.crystals,s.ore,s.delivered_crystals,s.revealed.duplicate(),s.elapsed_ticks,s.oxygen_remaining]
		var first:int=list[0];assert(select_who(first));await click_action(g.hud._miner_evacuation);await answer(g._evacuation_dialog.get_cancel_button());assert(s.active_worker_count()==count and s.workers[first].state=="idle")
		while not list.is_empty():
			var pick:int=list.find_custom(func(i):return select_who(i));assert(pick>=0,str(list))
			await send_away(list.pop_at(pick));count-=1;assert(s.active_worker_count()==count and is_equal_approx(s.oxygen_rate(),-float(count)/6.))
		assert(unchanged==[s.crystals,s.ore,s.delivered_crystals,s.revealed,s.elapsed_ticks,s.oxygen_remaining] and s.active_worker_count()==2 and s.resource_priority.shore_port_crew==[6] and s.pending_reinforcement.is_empty())
		var start:int=s.elapsed_ticks;var air:float=s.oxygen_remaining;clock_until("exact second with two live shore workers and no air",func():return s.elapsed_ticks-start>=30,3.);assert(is_equal_approx(air-s.oxygen_remaining,1./3.))
		await look(SOUTH);await click_action(g.hud._power_action);assert(s.structures[SOUTH].powered)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers.filter(func(w):return w.state=="evacuated").size()==5)
		var bad:=slot.duplicate(true);bad.state.resource_priority.erase("voluntary_evacuation");assert(Save._prepare(bad).is_empty())
		print("M19_NORTH_FIVE_LEFT_SHIP_F5 bank=",s.crystals," active=2, no rescue, founder still moored, t=",s.elapsed_ticks);quit();return
	if "crew" in a:
		assert(s.active_worker_count()==2 and s.resource_priority.shore_port_crew==[6] and s.workers[6].cell==door and s.cells[EAST_GATE]=="wall")
		await look(FIELD);assert(g.hud._reinforcement_button.is_visible_in_tree() and g.hud._reinforcement_button.disabled)
		var startbank:int=s.crystals
		for p in [Vector2i(12,9),Vector2i(12,11),Vector2i(14,11)]:
			var at:int=s.workers.size()-1;await walk(at,p);await look(FIELD);var before:int=s.active_worker_count();await click_action(g.hud._reinforcement_button)
			assert(s.pending_reinforcement.cell==FIELD and s.active_worker_count()==before)
			clock_until("new landing, not a transfer and not a rescue",func():return s.active_worker_count()==before+1,8.)
			assert(s.workers.size()==at+2 and s.workers.back().cell==door and no_land_route(s.workers.back(),door))
		assert(s.active_worker_count()==5 and s.workers.size()==10 and s.resource_priority.shore_port_crew==[6,7,8,9] and s.crystals==startbank and s.workers.filter(func(w):return w.state=="evacuated").size()==5)
		tile(EAST_GATE);clock_until("new shore team opens only the eastern gate",func():return s.cells[EAST_GATE] in ["floor","rubble"],90.)
		key(KEY_F5);assert(Save.read_slot().state.resource_priority.shore_port_crew==[6,7,8,9]);print("M19_FIVE_ACTIVE_ON_ISOLATED_BANK no west bridge, three new landings, t=",s.elapsed_ticks);quit();return
	assert("win" in a)
	var initial:int=s.crystals;var seen:Array=[]
	s.resource_handled.connect(func(c,p):if c in ["deposit_crystal","store_crystal_seat"]:seen.append(p))
	for wave in 130:
		if s.finished or s.failed:break
		var choices:Array=[]
		for p in s.revealed:
			if p.x>10 and s.cells[p]=="crystal" and not s.queued.has(p) and s._route(door,p,true,false,false,true)!=null:choices.append(p)
		choices.sort_custom(func(x,y):return x.distance_squared_to(door)<y.distance_squared_to(door))
		for p in choices.slice(0,maxi(0,8-s.queued.size())):tile(p)
		for step in 90:g._process(1./30.);frame+=1
	assert(s.finished and not s.failed and s.crystals==35 and g.hud._victory.visible and s.workers.size()==10 and s.active_worker_count()==5 and s.water_rescued==0 and s.cells[GATE]=="wall",str([s.crystals,s.oxygen_remaining,s.queued,s.message,s.workers.map(func(w):return [w.cell,w.state,w.cargo,w.target])]))
	assert(seen.size()==35-initial and seen.all(func(p):return p==FIELD or p==door),str(seen))
	print("M19_ISOLATED_SOUTH_WIN_35 original north gate still intact, start=",initial," actual shore receipts=",seen.size()," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit()
