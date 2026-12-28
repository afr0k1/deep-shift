extends "res://tests/campaign_field_belt_frontend_test.gd"
const PLANT:=Vector2i(2,8)
const AIR:=Vector2i(2,7)
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	var old:bool="old" in args
	if "begin" in args or "loss" in args:
		assert(Campaign.entry("m13",g.completed).unlocked);await launch_row(12)
		g.set_process(false);g._process(0.)
		assert(g.sim.active_worker_count()==5 and is_equal_approx(g.sim.oxygen_rate(),-1.0))
		if "loss" in args:
			clock_until("untouched Rock Hard reserve",func():return g.sim.failed,215.)
			print("M13_AIR_LOSS ticks=",g.sim.elapsed_ticks," oxygen=",g.sim.oxygen_remaining)
			assert(g.sim.elapsed_ticks==4950 and not g.sim.finished and g.sim.oxygen_remaining==0.)
			quit();return
		var b:Button=g.hud._main_recruit_button
		assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		assert(not g.sim.pending_reinforcement.is_empty() and g.sim.oxygen_rate()==-1.)
		clock_until("first real reinforcement",func():return g.sim.active_worker_count()==6,5.)
		assert(is_equal_approx(g.sim.oxygen_rate(),-1.0 if old else -1.2))
		var reserve:float=g.sim.oxygen_remaining;var tick:int=g.sim.elapsed_ticks
		for i in 75:g._process(1./30.)
		assert(g.sim.elapsed_ticks-tick==60 and is_equal_approx(g.sim.oxygen_remaining,reserve+(2.*(-1.0 if old else -1.2))))
		key(KEY_F5);var stored:=Save.read_slot()
		print("M13_SAVE_STATE mission=",stored.get("mission_id")," economy=",stored.get("state",{}).get("oxygen_economy")," status=",g.sim.message," active=",g.sim.active_worker_count())
		assert(stored.mission_id=="m13" and stored.state.oxygen_economy!=old)
		if not old:
			for bad_ref in [0,4,6]:
				var bad:=stored.duplicate(true);bad.state.resource_priority.air_reference_crew=bad_ref
				assert(Save._prepare(bad).is_empty())
		print("M13_AIR_SIX_SAVED old=",old," rate=",g.sim.oxygen_rate()," reserve=",g.sim.oxygen_remaining)
		quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	if "nine-read" in args:
		assert(g.sim.active_worker_count()==9 and g.sim.oxygen_capacity==165. and is_equal_approx(g.sim.oxygen_rate(),-1.8))
		var air:float=g.sim.oxygen_remaining
		for i in 75:g._process(1./30.)
		assert(is_equal_approx(g.sim.oxygen_remaining,air-3.6))
		cell(AIR,KEY_1);await process_frame
		input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(g.sim.structures[AIR].powered and is_equal_approx(g.sim.oxygen_rate(),.2))
		if "ten" in args:
			await step_aside(8,Vector2i(6,6))
			var button:Button=g.hud._main_recruit_button
			assert(button.visible and not button.disabled)
			input_click(button.get_global_rect().get_center());await process_frame
			clock_until("tenth miner arrives with powered support",func():return g.sim.active_worker_count()==10,5.)
			assert(g.sim.reinforcement_capacity()==10 and is_zero_approx(g.sim.oxygen_rate()))
			var plateau:float=g.sim.oxygen_remaining
			for i in 75:g._process(1./30.)
			assert(g.sim.structures[AIR].powered and is_equal_approx(g.sim.oxygen_remaining,plateau))
			assert(button.disabled)
			print("M13_AIR_TEN_PLATEAU_OK ten actual crew, one powered support, no surplus; reserve=",plateau)
		print("M13_AIR_NINE_COLD_OK no station -1.8, real station +0.2; role preserved=",g.sim.workers[5].get("explosives_expert",false))
		quit();return
	assert(g.current_id=="m13" and g.sim.active_worker_count()==6 and is_equal_approx(g.sim.oxygen_rate(),-1.0 if old else -1.2))
	cell(PLANT,KEY_3);cell(AIR,KEY_5)
	assert(g.sim.structures.get(AIR,{}).get("powered",false) and g.sim.construction_sites.is_empty())
	assert(is_equal_approx(g.sim.oxygen_rate(),0. if old else .8))
	var reserve:float=g.sim.oxygen_remaining
	for i in 75:g._process(1./30.)
	assert(is_equal_approx(g.sim.oxygen_remaining,reserve+(0. if old else 1.6)))
	cell(AIR,KEY_1);await process_frame
	var b:Button=g.hud._power_action
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(is_equal_approx(g.sim.oxygen_rate(),-1.0 if old else -1.2))
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(is_equal_approx(g.sim.oxygen_rate(),0. if old else .8))
	if "nine" in args:
		assert(not old)
		var bays:=[Vector2i(5,6),Vector2i(5,9),Vector2i(4,6)]
		for i in 3:
			await step_aside(5+i,bays[i])
			var button:Button=g.hud._main_recruit_button
			assert(button.visible and not button.disabled)
			var before:int=g.sim.active_worker_count()
			input_click(button.get_global_rect().get_center());await process_frame
			assert(not g.sim.pending_reinforcement.is_empty())
			clock_until("next recruit reaches port "+str(before+1),func():return g.sim.active_worker_count()==before+1,4.)
			assert(is_equal_approx(g.sim.oxygen_rate(),(10.-before-1)/5.) or g.sim.oxygen_remaining==165.)
		assert(g.sim.active_worker_count()==9 and g.sim.reinforcement_capacity()==10)
		cell(AIR,KEY_1);await process_frame
		input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not g.sim.structures[AIR].powered and is_equal_approx(g.sim.oxygen_rate(),-1.8))
		var air:float=g.sim.oxygen_remaining;var rng_before=g.sim.population_slug.rng
		clock_until("actual nine-person encounter checks",func():return g.sim.population_slug.rng!=rng_before,15.)
		assert(g.sim.oxygen_remaining<air and g.sim.crystals<20)
		key(KEY_F5);assert(Save.read_slot().state.workers.size()==9)
		print("M13_AIR_NINE_SAVED nine entered normally; real ninth enabled encounter checks; off=-1.8")
		quit();return
	print("M13_AIR_SIX_STATION_OK old=",old," rate=",g.sim.oxygen_rate()," reserve=",g.sim.oxygen_remaining)
	quit()

func step_aside(index:int,target:Vector2i):
	assert(select_worker(index),"newly arrived worker must be visible")
	var p:=screen_cell(target);assert(p.is_finite())
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
	assert(g.sim.workers[index].state=="direct_move" and g.sim.workers[index].target==target)
	clock_until("new miner frees the physical bay",func():return g.sim.workers[index].cell==target and g.sim.workers[index].state=="idle",20.)
