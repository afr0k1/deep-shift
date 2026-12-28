extends "res://tests/m13_recruit_air_frontend_test.gd"

const GENERATOR:=Vector2i(2,7)
const STATION:=Vector2i(2,6)

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:
		assert(Campaign.entry("m15",g.completed).unlocked);await launch_row(14,true)
	else:
		assert(g.menu._continue_button.visible and not g.menu._continue_button.disabled)
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	print("M15_LOADED ",g.current_id," goal=",g.sim.goal," stockgoal=",g.sim.stored_crystal_goal," air=",g.sim.oxygen_remaining," cap=",g.sim.oxygen_capacity," enabled=",g.sim.reinforcements_enabled)
	assert(g.current_id=="m15" and g.sim.stored_crystal_goal and g.sim.goal==25 and (not g.sim.oxygen_economy or g.sim.oxygen_capacity==140.))
	var recruit:Button=g.hud._main_recruit_button
	if "legacy" in args:
		assert(not g.sim.oxygen_economy and not g.sim.reinforcements_enabled and not recruit.is_visible_in_tree() and g.sim.active_worker_count()==3)
		assert(g.sim.oxygen_rate()==-1. and g.sim.crystals==4)
		if "fresh" in args:
			clock_until("three original crew use reserve",func():return g.sim.elapsed_ticks>=150,10.)
			key(KEY_F5);assert(Save.read_slot().state.oxygen_economy==false)
		else:
			assert(g.sim.elapsed_ticks==150 and is_equal_approx(g.sim.oxygen_remaining,135.))
			cell(GENERATOR,KEY_3);cell(STATION,KEY_5)
			assert(g.sim.structures[STATION].powered and g.sim.oxygen_rate()==0.)
			var reserve:float=g.sim.oxygen_remaining
			for i in 150:g._process(1./30.)
			assert(is_equal_approx(reserve,g.sim.oxygen_remaining))
		print("ICE_AIR_LEGACY_OK ticks=",g.sim.elapsed_ticks," reserve=",g.sim.oxygen_remaining);quit();return
	assert(g.sim.oxygen_economy and g.sim.reinforcements_enabled and recruit.is_visible_in_tree())
	if "untouched" in args:
		clock_until("no orders, no new people",func():return g.sim.failed,177.)
		assert(g.sim.elapsed_ticks==4200 and g.sim.crystals<g.sim.goal and not g.sim.finished and g.sim.active_worker_count()==3)
		print("ICE_AIR_UNTOUCHED_OK t=",g.sim.elapsed_ticks," stock=",g.sim.crystals);quit();return
	if "fresh" in args:
		assert(g.sim.active_worker_count()==3 and g.sim.oxygen_rate()==-1. and not recruit.disabled)
		input_click(recruit.get_global_rect().get_center());await process_frame
		assert(g.sim.active_worker_count()==3 and not g.sim.pending_reinforcement.is_empty() and g.sim.oxygen_rate()==-1.)
		for i in 12:g._process(1./30.)
		assert(g.sim.active_worker_count()==3 and not g.sim.pending_reinforcement.is_empty())
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m15" and slot.state.workers.size()==3 and not slot.state.pending_reinforcement.is_empty())
		for bad_kind in ["ref","crew","power","quota"]:
			var bad:Dictionary=slot.duplicate(true)
			match bad_kind:
				"ref":bad.state.resource_priority.air_reference_crew=4
				"crew":bad.state.workers.pop_back()
				"power":bad.state.reinforcements_enabled=false
				"quota":bad.state.goal=24
			assert(Save._prepare(bad).is_empty())
		print("ICE_AIR_PENDING_OK t=",g.sim.elapsed_ticks," reserve=",g.sim.oxygen_remaining);quit();return
	if "pending" in args:
		assert(g.sim.active_worker_count()==3 and not g.sim.pending_reinforcement.is_empty() and g.sim.oxygen_rate()==-1.)
		clock_until("fourth miner lands",func():return g.sim.active_worker_count()==4,5.)
		assert(is_equal_approx(g.sim.oxygen_rate(),-4./3.) and g.sim.ore==13 and g.sim.crystals==4)
		await step_aside(3,Vector2i(5,6))
		assert(not recruit.disabled);input_click(recruit.get_global_rect().get_center());await process_frame
		assert(is_equal_approx(g.sim.oxygen_rate(),-4./3.))
		clock_until("fifth miner lands",func():return g.sim.active_worker_count()==5,5.)
		assert(is_equal_approx(g.sim.oxygen_rate(),-5./3.))
		key(KEY_F5);assert(Save.read_slot().state.workers.size()==5)
		print("ICE_AIR_FIVE_OK t=",g.sim.elapsed_ticks," reserve=",g.sim.oxygen_remaining," stock=",g.sim.crystals);quit();return
	if "capacity" in args:
		assert(g.sim.active_worker_count()==5 and g.sim.structures[STATION].powered)
		for target in [Vector2i(5,9),Vector2i(4,5),Vector2i(6,7),Vector2i(5,8)]:
			var before:int=g.sim.active_worker_count()
			await step_aside(before-1,target)
			assert(not recruit.disabled);input_click(recruit.get_global_rect().get_center());await process_frame
			clock_until("next at local port",func():return g.sim.active_worker_count()==before+1,5.)
		assert(g.sim.active_worker_count()==9)
		cell(STATION,KEY_1);await process_frame
		var power_button:Button=g.hud._power_action
		input_click(power_button.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not g.sim.structures[STATION].powered and g.sim.reinforcement_capacity()==9 and is_equal_approx(g.sim.oxygen_rate(),-3.) and recruit.disabled)
		for i in 150:g._process(1./30.)
		input_click(power_button.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(g.sim.structures[STATION].powered and g.sim.reinforcement_capacity()==10 and is_equal_approx(g.sim.oxygen_rate(),1./3.))
		await step_aside(8,Vector2i(5,10))
		assert(not recruit.disabled);input_click(recruit.get_global_rect().get_center());await process_frame
		clock_until("last supported worker lands",func():return g.sim.active_worker_count()==10,5.)
		var plateau:float=g.sim.oxygen_remaining
		assert(plateau<140. and is_zero_approx(g.sim.oxygen_rate()) and recruit.disabled)
		for i in 150:g._process(1./30.)
		assert(is_equal_approx(g.sim.oxygen_remaining,plateau) and g.sim.active_worker_count()==10)
		key(KEY_F5);assert(Save.read_slot().state.workers.size()==10)
		print("ICE_AIR_CAPACITY_OK nine unpowered -3, nine powered +1/3, ten at plateau=",plateau," t=",g.sim.elapsed_ticks);quit();return
	assert(g.sim.active_worker_count()==5 and is_equal_approx(g.sim.oxygen_rate(),-5./3.) and g.sim.ore==13 and g.sim.crystals==4)
	if "loss" in args:
		clock_until("five crew run out",func():return g.sim.failed,130.)
		assert(g.sim.oxygen_remaining==0. and g.sim.elapsed_ticks<4200 and not g.sim.finished)
		print("ICE_AIR_FIVE_LOSS_OK t=",g.sim.elapsed_ticks," stock=",g.sim.crystals);quit();return
	var reserve:float=g.sim.oxygen_remaining
	cell(GENERATOR,KEY_3);cell(STATION,KEY_5)
	assert(g.sim.structures[STATION].powered and is_equal_approx(g.sim.oxygen_rate(),5./3.))
	for i in 30:g._process(1./30.)
	assert(is_equal_approx(g.sim.oxygen_remaining,reserve+(24./30.)*(5./3.)))
	cell(STATION,KEY_1);await process_frame
	var power:Button=g.hud._power_action
	assert(power.is_visible_in_tree() and not power.disabled)
	input_click(power.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(not g.sim.structures[STATION].powered and is_equal_approx(g.sim.oxygen_rate(),-5./3.))
	input_click(power.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.sim.structures[STATION].powered and is_equal_approx(g.sim.oxygen_rate(),5./3.))
	key(KEY_F5);assert(Save.read_slot().state.structures[STATION].powered)
	print("ICE_AIR_POWER_OK t=",g.sim.elapsed_ticks," reserve=",g.sim.oxygen_remaining," stock=",g.sim.crystals," ore=",g.sim.ore);quit()
