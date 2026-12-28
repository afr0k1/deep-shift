extends "res://tests/m21_air_port_capacity_frontend_test.gd"
# A pending teleport explicitly belongs to the selected pad. Power/fog/stock
# and living oxygen evolve normally; a still-functioning store cannot steal it.
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(20,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m21" and s.resource_priority.get("air_raiders_port",false))
	s.reinforcement_arrived.connect(func(p,c,i):arrivals.append([g.sim.elapsed_ticks,p,c,i]))
	if "fresh" in a:
		point(GAP,KEY_1);clock_until("shovel opens M21 gap",func():return s.cells[GAP]=="floor",25.)
		point(GAP,KEY_2);assert(s.structures[PORT].powered and s.structures[AIR].powered)
		point(PORT,KEY_1);assert(g._selected_structure==PORT and g.hud._reinforcement_button.is_visible_in_tree() and not g.hud._reinforcement_button.disabled)
		key(KEY_SPACE);g._process(0.);assert(g.paused);g.hud.reinforcement_requested.emit();assert(s.pending_reinforcement.is_empty());key(KEY_SPACE)
		input_click(g.hud._reinforcement_button.get_global_rect().get_center());g._process(0.)
		assert(s.pending_reinforcement.cell==PORT)
		clock_until("selected pad partly through countdown",func():return s.pending_reinforcement.remaining<=.8,2.)
		var wait_left:float=s.pending_reinforcement.remaining;var ore:int=s.ore;var before:float=s.oxygen_remaining
		point(GAP,KEY_1);assert(g._selected_structure==GAP and g.hud._road_reclaim_button.is_visible_in_tree())
		input_click(g.hud._road_reclaim_button.get_global_rect().get_center());g._process(0.)
		assert(s.cells[GAP]=="rubble" and s.rubble_depth[GAP]==1 and not s.structures[PORT].powered and not s.structures[AIR].powered and s.ore==ore)
		var t:int=s.elapsed_ticks;clock_until("dark pending pad waits for two seconds",func():return s.elapsed_ticks-t>=60,4.)
		assert(s.pending_reinforcement.cell==PORT and s.pending_reinforcement.remaining==wait_left and s.active_worker_count()==7 and s._reinforcement_port_powered(s.base) and arrivals.is_empty() and is_equal_approx(before-s.oxygen_remaining,2.))
		g.hud.main_reinforcement_requested.emit();assert(s.pending_reinforcement.cell==PORT and s.pending_reinforcement.remaining==wait_left)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.pending_reinforcement==s.pending_reinforcement and not slot.state.structures[PORT].powered)
		print("M21_PORT65_PAD_OUTAGE_F5_OK pad=",PORT," countdown frozen ",wait_left," real road broken, store still active, oxygen ",s.oxygen_remaining);quit();return
	assert(not s.structures[PORT].powered and not s.structures[AIR].powered and s.pending_reinforcement.cell==PORT and s.active_worker_count()==7)
	var left:float=s.pending_reinforcement.remaining;var ore:int=s.ore
	point(GAP,KEY_1);clock_until("shovel clears route back to paid pad",func():return s.cells[GAP]=="floor",20.)
	assert(s.pending_reinforcement.remaining==left and s.active_worker_count()==7 and s.ore==ore and s.oxygen_rate()==-1.)
	point(GAP,KEY_2);assert(s.ore==ore-1 and s.structures[PORT].powered and s.structures[AIR].powered and s.pending_reinforcement.remaining==left)
	var t:int=s.elapsed_ticks;clock_until("original pad and no other delivers its one crewmember",func():return s.active_worker_count()==8,4.)
	assert(arrivals.size()==1 and arrivals[0][1]==PORT and arrivals[0][3]==7 and s.workers[7].cell==arrivals[0][2] and arrivals[0][2].distance_squared_to(PORT)==1)
	assert(s.elapsed_ticks-t==roundi(left*30.) and s.pending_reinforcement.is_empty() and is_equal_approx(s.oxygen_rate(),2./7.))
	var travel:int=s.elapsed_ticks-t
	point(PORT,KEY_1);var b:Button=g.hud._reinforcement_button
	assert(s._reinforcement_bay(PORT)==Vector2i(-1,-1) and s.active_worker_count()==8 and s.reinforcement_capacity()==10 and b.disabled and b.tooltip_text.contains("Освободите выход") and not b.tooltip_text.contains("берег"))
	input_click(b.get_global_rect().get_center());g.hud.reinforcement_requested.emit();assert(s.pending_reinforcement.is_empty() and s.active_worker_count()==8)
	assert(not g.hud._main_recruit_button.disabled and s._reinforcement_bay(s.base)!=Vector2i(-1,-1))
	g.world.focus_cell(s.workers[7].cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(7))
	var dest:=Vector2i(-1,-1);var pt:=Vector2.INF
	for target:Vector2i in [Vector2i(2,10),Vector2i(3,10),Vector2i(2,11),Vector2i(4,11),Vector2i(5,9)]:
		if not s.revealed.has(target) or s.cells.get(target)!="floor" or s.workers.any(func(w):return w.cell==target) or s._route(s.workers[7].cell,target,false,false,false,true)==null:continue
		for heading in [-.7,0.,.7,1.4,2.1,2.8,-1.4,-2.1,-2.8]:
			g.world.focus_cell(target,8.,heading);g.world.render(s,0.);pt=screen_cell(target)
			if pt.is_finite() and not g.world._is_crew_pointer_blocked(pt):dest=target;break
		if dest!=Vector2i(-1,-1):break
	assert(dest!=Vector2i(-1,-1),"surveyed reachable open floor required")
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=pt;e.global_position=pt;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
	assert(s.workers[7].state=="direct_move");clock_until("newly arrived worker leaves pad door",func():return s.workers[7].cell==dest and s.workers[7].state=="idle",8.)
	point(PORT,KEY_1);assert(s._reinforcement_bay(PORT)!=Vector2i(-1,-1) and not b.disabled)
	print("M21_PORT65_PAD_RECOVERED_OK exact ",travel," remaining ticks, same source and bay ",arrivals," paid road ore ",ore," to ",s.ore," air ",s.oxygen_remaining,"; occupied pad disabled while alternate store remained available, actual new worker freed the door");quit()
