extends "res://tests/selected_driller_hold_frontend_test.gd"
const PASS:=[Vector2i(10,4),Vector2i(11,4)]
const EAST:=Vector2i(18,4)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(11,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m12" and s.rescue_goal==0 and s.goal==20)
	var n:=1 if "old" in a else 4
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("действующая команда")==("old" not in a));key(KEY_F4)
	if "win" in a or "loss" in a:
		await run_after_group("loss" in a);return
	if "untouched" in a:
		assert(s.workers.size()==3 and s.stranded.size()==4 and s.crystals==4)
		clock_until("unchanged untouched air deadline",func():return s.failed,190.)
		assert(s.elapsed_ticks==4500 and s.rescued==0 and s.crystals==4);print("M12_UNTOUCHED_AIR_4500");quit();return
	if "fresh" in a:
		assert(s.stranded.size()==n and s.workers.size()==3 and s.rescued==0 and is_equal_approx(s.oxygen_rate(),-1.))
		for p in PASS:
			await click_map(p);clock_until("dry crossing",func():return s.cells[p] in ["rubble","floor"],50.)
		assert(s.stranded.size()==n and s.rescued==0)
		await click_map(EAST)
		clock_until("eastern wall drilled but still shut",func():return s.workers.any(func(w):return w.target==EAST and w.progress>.3),50.)
		key(KEY_F5);var data:=Save.read_slot();assert(data.state.workers==s.workers)
		if n==4:
			assert(not g.hud._objective.text.contains("шахт"))
			for fault in ["missing","elsewhere","duplicate","false_goal","extra_crew"]:
				var bad:Dictionary=data.duplicate(true)
				match fault:
					"missing":bad.state.resource_priority.erase("air_reference_crew")
					"elsewhere":bad.state.stranded[0]=Vector2i(17,10)
					"duplicate":bad.state.stranded[0]=bad.state.stranded[1]
					"false_goal":bad.state.rescue_goal=4
					"extra_crew":bad.state.workers.append(bad.state.workers[0].duplicate(true))
				assert(Save._prepare(bad).is_empty(),fault)
		print("M12_SEALED_PARTIAL_F5 allocated=",s.workers.size()," captives=",s.stranded.size()," t=",s.elapsed_ticks," oxygen=",s.oxygen_remaining)
		quit();return
	assert(s.stranded.size()==n and s.workers.size()==3 and s.rescued==0 and s.cells[EAST]=="wall")
	var signals:Array=[];s.worker_rescued.connect(func(i,p,sea):signals.append([i,p,sea]))
	clock_until("actual eastern wall opens",func():return s.rescued==n,55.)
	assert(s.stranded.is_empty() and s.workers.size()==3+n and signals.size()==n and s.crystals==4 and not s.finished and s.water_rescued==0)
	print("M12_DISCOVERED ",signals," t=",s.elapsed_ticks," oxygen=",s.oxygen_remaining," rate=",s.oxygen_rate())
	if "old" in a:
		assert(is_equal_approx(s.oxygen_rate(),-1.));print("M12_OLD_SINGLE_CONTINUE_OK");quit();return
	assert(is_equal_approx(s.oxygen_rate(),-7./3.) and g.hud._objective.text.contains("Найдено шахтёров: 4"))
	var found:Dictionary={}
	for i in 4:
		var record:Array=signals[i];assert(record[0]==3+i and record[2]==false and not found.has(record[1]) and s.workers[3+i].cell==record[1])
		found[record[1]]=true
	var tick:int=s.elapsed_ticks;var air:float=s.oxygen_remaining;key(KEY_SPACE);steps(60)
	assert(s.elapsed_ticks==tick and is_equal_approx(air,s.oxygen_remaining));key(KEY_SPACE)
	steps(30);assert(is_equal_approx(air-s.oxygen_remaining,24./30.*7./3.))
	key(KEY_F5);assert(Save.read_slot().state.workers==s.workers);print("M12_FOUR_ALIVE_F5 t=",s.elapsed_ticks," oxygen=",s.oxygen_remaining);quit()
func run_after_group(starve:bool):
	var s=g.sim
	assert(s.rescued==4 and s.active_worker_count()==7 and s.stranded.is_empty() and is_equal_approx(s.oxygen_rate(),-7./3.))
	var signals:Array=[];s.worker_rescued.connect(func(i,p,sea):signals.append([i,p,sea]))
	if starve:
		var limit:int=s.elapsed_ticks+ceili(s.oxygen_remaining*30.*3./7.-.0000001)
		clock_until("seven live people run out of air without a station",func():return s.failed,100.)
		assert(s.elapsed_ticks==limit and s.oxygen_remaining==0. and s.crystals==4 and s.rescued==4 and signals.is_empty())
		print("M12_SEVEN_AIR_LOSS t=",s.elapsed_ticks);quit();return
	key(KEY_3);await click_map(Vector2i(2,8));clock_until("Power Station powered",func():return s._has_powered_building("power_station"),30.)
	key(KEY_5);await click_map(Vector2i(2,7));clock_until("Support Station powered",func():return s._has_powered_building("support_station"),30.)
	assert(is_equal_approx(s.oxygen_rate(),1.))
	# Select one of the newly joined miners, run him to a separate floor
	# tile, then mine and deliver with the ordinary mission-wide orders.
	await hold_click(3);assert(g._selected_miner==3);var target:=Vector2i(23,11);await click_right(target)
	assert(s.workers[3].state=="direct_move");clock_until("newly joined worker follows a real ground order",func():return s.workers[3].cell==target and s.workers[3].state=="idle",30.)
	key(KEY_1)
	var before:int=s.crystals
	for wave in 18:
		if s.finished:break
		for p in s.revealed.keys():
			if s.queued.size()>=8:break
			if s.cells.get(p)=="crystal" and not s.queued.has(p) and s._route(s.base,p,true,false,false,true)!=null:
				await click_map(p)
		steps(250)
	assert(s.finished and not s.failed and s.crystals==20 and s.delivered_crystals==20-before and s.rescued==4 and s.active_worker_count()==7 and signals.is_empty())
	print("M12_FOUR_WIN stock=",s.crystals," deliveries=",s.delivered_crystals," reserves_before=",before," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit()
