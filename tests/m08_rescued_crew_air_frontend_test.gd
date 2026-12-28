extends "res://tests/m08_standard_camera_rescue.gd"
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args();var old:bool="old" in args
	if "begin" in args or "untouched" in args:
		assert(Campaign.entry("m08",g.completed).unlocked);await launch_row(7,true);g.set_process(false);g._process(0.)
		assert(g.sim.active_worker_count()==3 and g.sim.rescued==0 and g.sim.oxygen_rate()==-1. and g.sim.oxygen_remaining==82.)
		assert(g.sim.oxygen_economy!=old)
		if "untouched" in args:
			clock_until("untouched three-person air limit",func():return g.sim.failed,110.)
			print("M08_THREE_PERSON_AIR_EXHAUSTED ticks=",g.sim.elapsed_ticks," found=",g.sim.rescued)
			assert(g.sim.elapsed_ticks==2460 and not g.sim.finished and g.sim.rescued==0);quit();return
		assert(not g.sim.revealed.has(Vector2i(12,3)))
		cell(North,KEY_1);clock_until("one genuine miner found on opening north",func():return g.sim.rescued==1,45.)
		assert(g.sim.active_worker_count()==4 and g.sim.revealed.has(Vector2i(12,3)) and not g.sim.revealed.has(Vector2i(12,14)))
		measure_rate(-1. if old else -4./3.);key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m08" and slot.state.rescued==1 and slot.state.oxygen_remaining==g.sim.oxygen_remaining)
		print("M08_NORTH_AIR_SAVED old=",old," tick=",g.sim.elapsed_ticks," air=",g.sim.oxygen_remaining," rate=",g.sim.oxygen_rate());quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m08" and g.sim.oxygen_economy!=old)
	if "south" in args:
		assert(g.sim.active_worker_count()==4 and g.sim.rescued==1 and g._unread_found==0)
		measure_rate(-1. if old else -4./3.)
		point(South);clock_until("second actual miner found on opening south",func():return g.sim.rescued==2 and g.sim.revealed.has(Last),45.)
		assert(g.sim.active_worker_count()==5 and not g.sim.finished and g._unread_found==1)
		measure_rate(-1. if old else -5./3.);key(KEY_F5)
		var slot:=Save.read_slot();assert(slot.mission_id=="m08" and slot.state.rescued==2 and slot.state.oxygen_remaining==g.sim.oxygen_remaining)
		if not old:
			for wrong in [0,2,4,5]:
				var bad:Dictionary=slot.duplicate(true);bad.state.resource_priority.air_reference_crew=wrong
				assert(Save._prepare(bad).is_empty())
		print("M08_SOUTH_AIR_SAVED old=",old," tick=",g.sim.elapsed_ticks," air=",g.sim.oxygen_remaining," rate=",g.sim.oxygen_rate());quit();return
	assert(g.sim.rescued==2 and g.sim.active_worker_count()==5 and g._unread_found==0)
	var station:=Vector2i(2,7)
	if "dark" in args or "restore" in args:
		assert(g.sim.structures.has(station) and g.sim.structures[station].powered==("dark" in args))
		g.world.focus_cell(station,8.,-.7);g.world.render(g.sim,0.);cell(station,KEY_1);await process_frame
		var b:Button=g.hud._power_action;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(g.sim.structures[station].powered==("restore" in args))
		if "dark" in args:
			for i in 3:measure_rate(-1. if old else -5./3.)
			key(KEY_F5);assert(not Save.read_slot().state.structures[station].powered)
			print("M08_DARK_AIR_SAVED old=",old," reserve=",g.sim.oxygen_remaining," rate=",g.sim.oxygen_rate());quit();return
		measure_rate(0. if old else 5./3.)
		print("M08_RETURNED_SUPPLY old=",old," rate=",g.sim.oxygen_rate()," reserve=",g.sim.oxygen_remaining)
	var air:float=g.sim.oxygen_remaining;var start:int=g.sim.elapsed_ticks
	if "loss" in args:
		var rate:float=g.sim.oxygen_rate();var expected:=ceili(air/-rate*30.-.0000001)
		clock_until("waiting with two found consumes the actual reserve",func():return g.sim.failed,125.)
		assert(absi(g.sim.elapsed_ticks-start-expected)<=1 and g.sim.rescued==2 and not g.sim.finished and g.sim.oxygen_remaining==0.)
		print("M08_TWO_FOUND_AIR_LOSS old=",old," starting=",air," rate=",rate," ticks_remaining=",g.sim.elapsed_ticks-start);quit();return
	point(Last);clock_until("physical final discovery",func():return g.sim.finished,76.)
	assert(not g.sim.failed and g.sim.oxygen_remaining>0. and g.sim.rescued==3 and g.sim.active_worker_count()==6 and g.sim.delivered_crystals==0)
	print("M08_POWER_RESCUE_WON old=" if "restore" in args else "M08_NO_STATION_RESCUE_WON old=",old," time=",float(g.sim.elapsed_ticks)/24.," air=",g.sim.oxygen_remaining);quit()
func measure_rate(rate:float):
	var air:float=g.sim.oxygen_remaining;var t:int=g.sim.elapsed_ticks
	assert(is_equal_approx(g.sim.oxygen_rate(),rate))
	while g.sim.elapsed_ticks<t+30:g._process(1./30.)
	assert(is_equal_approx(g.sim.oxygen_remaining,air+rate))
