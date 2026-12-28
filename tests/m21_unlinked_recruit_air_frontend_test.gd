extends "res://tests/m21_air_port_capacity_frontend_test.gd"
# The PC route recommends reconnecting before growing the shift; it does
# not prove the functioning Tool Store stops teleporting while air runs out.
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(20,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m21" and s.resource_priority.get("air_raiders_port",false) and not s.structures[AIR].powered and s.reinforcement_capacity()==9 and s.rubble_depth[GAP]==2)
	s.reinforcement_arrived.connect(func(p,c,i):arrivals.append([g.sim.elapsed_ticks,p,c,i]))
	if "fresh" in a:
		assert(s.active_worker_count()==7 and s.oxygen_remaining==80. and s.oxygen_rate()==-1. and g._known_reinforcement_ports()==[s.base])
		for count in [8,9]:
			if g.hud._main_recruit_button.disabled:clear_exit()
			var level:float=s.oxygen_remaining;var before:int=s.active_worker_count();recruit()
			assert(s.active_worker_count()==before and s.oxygen_remaining==level and s.pending_reinforcement.cell==s.base)
			clock_until("real arrival at unlinked base before restoring oxygen",func():return s.active_worker_count()==count,6.)
			assert(arrivals.back()[1]==s.base and is_equal_approx(s.oxygen_rate(),-float(count)/7.) and s.oxygen_remaining<level)
		assert(g.hud._main_recruit_button.disabled and g.hud._main_recruit_button.tooltip_text.contains("предел") and s.pending_reinforcement.is_empty())
		g.hud.main_reinforcement_requested.emit();assert(s.pending_reinforcement.is_empty())
		var initial:float=s.oxygen_remaining;var at:int=s.elapsed_ticks
		clock_until("unpowered nine-person shift uses measured local reserve",func():return s.elapsed_ticks-at>=210,12.)
		assert(is_equal_approx(initial-s.oxygen_remaining,9.) and s.oxygen_rate()==-9./7. and not s.failed)
		key(KEY_F5);assert(Save.read_slot().state.workers.size()==9)
		print("M21_PORT65_UNLINKED_NINE_OK no free air; true arrivals ",arrivals," 7s at 9 consume 9 authored reserve units; air ",s.oxygen_remaining);quit();return
	assert(s.active_worker_count()==9 and s.oxygen_rate()==-9./7.)
	clock_until("nine people near critical air without a connected station",func():return s.oxygen_remaining<22.,65.)
	assert(g.hud._oxygen.text.contains("Мало воздуха") and s.active_worker_count()==9 and not s.failed)
	var lowest:float=s.oxygen_remaining;var stock:int=s.ore;point(GAP,KEY_1)
	clock_until("working emergency shovel, not free rescue",func():return s.cells[GAP]=="floor",15.)
	assert(not s.structures[AIR].powered and s.oxygen_remaining<lowest)
	# If the original teleport put a worker on the freshly cleared cell,
	# the player must move that idle owner off the actual construction site.
	if s.workers.any(func(w):return w.cell==GAP):
		for step in 12:
			if not s.workers.any(func(w):return w.cell==GAP):break
			clear_exit()
	lowest=s.oxygen_remaining;point(GAP,KEY_2)
	assert(s.roads.has(GAP) and s.ore==stock-1 and s.structures[AIR].powered and s.reinforcement_capacity()==10 and is_equal_approx(s.oxygen_rate(),1./7.))
	var tick:int=s.elapsed_ticks;clock_until("reconnected shift slowly recovers without instant refill",func():return s.elapsed_ticks-tick>=210,13.)
	assert(is_equal_approx(s.oxygen_remaining-lowest,1.) and not s.failed and s.active_worker_count()==9)
	print("M21_PORT65_CRITICAL_RECOVERY_OK real near-empty nine-person shift, oxygen ",lowest," to ",s.oxygen_remaining," over 7sim seconds, road cost 1, same stock and crew");quit()
