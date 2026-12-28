extends "res://tests/m09_independent_freight_frontend_test.gd"
const PASSAGE:=Vector2i(8,4)
const SAFE_CRYSTAL:=Vector2i(12,3)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(8,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m09" and s.resource_priority.get("frozen_digger_partner",false) and s.active_worker_count()==3)
	if "old" in a:
		assert(not s.resource_priority.has("frozen_grid_reserve") and s.crystals==0 and s.structures[LIFE].powered and not s.failed)
		if "full" in a:
			assert(s.workers.any(func(w):return w.vehicle=="small_digger") and s.workers.any(func(w):return w.vehicle=="small_truck"))
		var h:float=s.oxygen_remaining
		for i in 30:g._process(1./30.)
		assert(s.crystals==0 and s.oxygen_remaining>=h and s.structures[LIFE].powered)
		key(KEY_F5);assert(Save.read_slot().state.structures[LIFE].powered and not Save.read_slot().state.resource_priority.has("frozen_grid_reserve"))
		print("M09_HISTORIC_ZERO_STOCK_WITH_LIVE_SUPPORT_STAYS_LIVE ",[s.crystals,s.oxygen_remaining,s.elapsed_ticks]);quit();return
	assert(s.resource_priority.get("frozen_grid_reserve",false))
	if "parallel" in a:
		assert(s.crystals==2 and s.ore==5 and s.oxygen_remaining==100.)
		await auto(true)
		# The gate can be marked BEFORE the builders return: use actual
		# simultaneous orders, never add air or move a carried crystal.
		await point_lake(PASSAGE,KEY_1)
		await point_lake(PWR,KEY_3)
		clock_until("northern dig and generator construction both started in opening",func():return s.revealed.has(SAFE_CRYSTAL) or s.structures.get(PWR,{}).get("powered",false),40.)
		if s.revealed.has(SAFE_CRYSTAL):await point_lake(SAFE_CRYSTAL,KEY_1)
		if not s.structures.get(PWR,{}).get("powered",false):clock_until("western builders finish generator while crystal dig proceeds",func():return s.structures.get(PWR,{}).get("powered",false),50.)
		assert(s.crystals==1)
		await point_lake(LIFE,KEY_5)
		if not s.revealed.has(SAFE_CRYSTAL):
			clock_until("northern dig opens safe crystal chamber",func():return s.revealed.has(SAFE_CRYSTAL),35.)
			await point_lake(SAFE_CRYSTAL,KEY_1)
		clock_until("new station standing dark and a real original crystal in hand",func():return s.structures.has(LIFE) and s.workers.any(func(w):return w.cargo=="crystal"),75.)
		assert(s.crystals==0 and not s.structures[LIFE].powered and s.oxygen_rate()==-1.)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M09_PARALLEL_OPENING_COLD_CRYSTAL_CARRY ",[s.elapsed_ticks,s.oxygen_remaining,s.workers.map(func(w):return [w.cell,w.state])]);quit();return
	if "fresh" in a:
		assert(s.crystals==2 and s.ore==5 and s.oxygen_remaining==100.)
		await point_lake(PWR,KEY_3);clock_until("fund and physically construct first ice generator from the opening budget",func():return s.structures.get(PWR,{}).get("powered",false),60.)
		assert(s.crystals==1 and s.structures[s.base].powered)
		await point_lake(LIFE,KEY_5)
		clock_until("paid life-support construction completes with no reserve stock",func():return s.structures.has(LIFE),45.)
		assert(s.crystals==0 and s.ore==1 and not s.structures[LIFE].powered and not s.structures[PWR].powered and s.structures[s.base].powered and s.oxygen_rate()==-1.)
		key(KEY_F5);assert(Save.read_slot().state.crystals==0 and not Save.read_slot().state.structures[LIFE].powered)
		print("M09_EMPTY_STOCK_REAL_CONSTRUCTION_DARK_F5 ",[s.elapsed_ticks,s.oxygen_remaining,s.crystals,s.ore]);quit();return
	if "recover" in a:
		assert(s.crystals==0 and not s.structures[LIFE].powered and not s.failed)
		await auto(true)
		await open_face(PASSAGE);assert(s.revealed.has(SAFE_CRYSTAL))
		await point_lake(SAFE_CRYSTAL,KEY_1)
		clock_until("real first crystal is carried but not deposited",func():return s.workers.any(func(w):return w.cargo=="crystal"),72.)
		assert(s.crystals==0 and not s.structures[LIFE].powered and s.oxygen_rate()<0.)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M09_EMPTY_STOCK_REAL_CRYSTAL_IN_FLIGHT network still dark ",[s.elapsed_ticks,s.oxygen_remaining]);quit();return
	if "unescorted" in a:
		assert(s.crystals==0 and not s.structures[LIFE].powered and s.workers.any(func(w):return w.cargo=="crystal"))
		var lost:=[false];var first_lose:=[-1];var initial:float=s.oxygen_remaining
		var carry:int=s.workers.find_custom(func(w):return w.cargo=="crystal")
		for _frame in 5000:
			if s.failed or s.crystals>0:break
			g._process(1./30.)
			if not lost[0] and s.workers[carry].cargo!="crystal":
				lost[0]=true;first_lose[0]=s.elapsed_ticks
				print("M09_UNESCORTED_CARRY_TRANSITION ",[s.elapsed_ticks,s.workers[carry].state,s.workers[carry].cell,s.piles,s.monsters.map(func(m):return [m.cell,m.state]),s.message])
		assert(s.failed and s.elapsed_ticks==3000 and s.crystals==0 and not s.structures[LIFE].powered and s.oxygen_remaining==0.)
		print("M09_NORTH_UNESCORTED_F5_AIR_FAILURE ",[initial,s.elapsed_ticks,first_lose,s.workers[carry].cell,s.workers[carry].cargo]);quit();return
	assert("receipt" in a and s.crystals==0 and s.workers.any(func(w):return w.cargo=="crystal") and not s.structures[LIFE].powered)
	clock_until("cold physical store receipt restarts connected air station",func():return s.crystals==1 and s.structures[LIFE].powered,100.)
	assert(s.delivered_crystals==1 and s.structures[PWR].powered and s.oxygen_rate()>0. and not s.failed)
	var air:float=s.oxygen_remaining
	clock_until("powered air restores the original cap",func():return s.oxygen_remaining==100.,90.)
	key(KEY_F5);assert(Save.read_slot().state.structures[LIFE].powered)
	print("M09_FIRST_RECEIPT_REPOWERS_WITHOUT_EXTRA_CURRENCY ",[air,s.oxygen_remaining,s.crystals,s.delivered_crystals,s.elapsed_ticks]);quit()
