extends "res://tests/m09_ice_pusher_escort_frontend_test.gd"
const CACHE:=Vector2i(10,1)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(2,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m03" and s.goal==5 and s.stored_crystal_goal)
	if "old" in a:
		key(KEY_F4);assert(g.pause_menu.reading_brief and not g.pause_menu._brief_text.text.contains("тайник"));key(KEY_F4)
		assert(not s.resource_priority.has("northern_cache") and not s.collect_piles and s.cells[CACHE]=="crystal")
		if "fresh" in a:
			await click_map(CACHE);clock_until("old northern single crystal actually being drilled",func():return s.workers.any(func(w):return w.state=="digging" and w.target==CACHE and w.progress>.3),25.)
			key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
			print("HISTORICAL_M03_SINGLE_PARTIAL_F5 t=",s.elapsed_ticks);quit();return
		clock_until("old single crystal carried directly to the original depot",func():return s.delivered_crystals==1,75.)
		assert(s.crystals==1 and s.piles.is_empty() and not s.finished and s.cells[CACHE]=="rubble")
		print("HISTORICAL_M03_STILL_ONE_DIRECT_RECEIPT");quit();return
	assert(s.resource_priority.get("northern_cache")==true and s.collect_piles)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("тайник"));key(KEY_F4)
	if "fresh" in a:
		assert(s.cells[CACHE]=="wall" and not s.piles.has(CACHE) and s.crystals==0)
		await no_auto()
		for p in [Vector2i(3,7),Vector2i(8,3)]:await click_map(p)
		clock_until("ordinary single shown on a real carrier",func():return s.workers.any(func(w):return w.cargo=="crystal" and w.cargo_units.is_empty()),110.)
		clock_until("two unrelated single veins delivered directly",func():return s.crystals==2 and s.delivered_crystals==2,100.)
		assert(s.piles.is_empty() and not s.finished)
		await click_map(CACHE)
		clock_until("genuine cache drilling begins",func():return driller_at(CACHE)>=0,45.)
		await click_map(CACHE)
		assert(not s.queued.has(CACHE) and s.cells[CACHE]=="wall" and s.piles.is_empty() and s.crystals==2)
		await click_map(CACHE)
		clock_until("resumed unbroken face above 30%",func():return s.workers.any(func(w):return w.target==CACHE and w.progress>.30),45.)
		snapshot("unbroken");quit();return
	if "open" in a:
		assert(s.cells[CACHE]=="wall" and not s.auto_collect and s.piles.is_empty() and s.crystals==2)
		assert(s.workers.any(func(w):return w.target==CACHE and w.progress>.30))
		var events:Array=[];s.crystal_excavated.connect(func(p):events.append(p))
		clock_until("buried cache excavated",func():return s.piles.has(CACHE),60.)
		assert(events==[CACHE] and s.cells[CACHE]=="rubble" and s.piles[CACHE]=={"ore":0,"crystal":3})
		steps(120)
		assert(s.workers.all(func(w):return w.cargo=="" and w.cargo_units.is_empty()) and s.crystals==2 and s.delivered_crystals==2 and not s.finished)
		var data=snapshot("three loose, none banked")
		for fault in ["missing","collection","unbroken","four","ore","refund"]:
			var bad:Dictionary=data.duplicate(true)
			match fault:
				"missing":bad.state.resource_priority.erase("northern_cache")
				"collection":bad.state.collect_piles=false
				"unbroken":bad.state.cells[CACHE]="wall"
				"four":bad.state.piles[CACHE].crystal=4
				"ore":bad.state.piles[CACHE].ore=1
				"refund":bad.state.piles[CACHE].return_crystal=1
			assert(Save._prepare(bad).is_empty(),fault)
		quit();return
	if "auto" in a:
		assert(s.piles[CACHE].crystal==3 and s.crystals==2 and not s.auto_collect)
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(s.auto_collect)
		clock_until("normal automatic pickup physically reaches store",func():return s.finished,110.)
		assert(s.crystals==5 and s.delivered_crystals==5 and not s.piles.has(CACHE))
		print("M03_AUTO_CACHE_5_OF_5");quit();return
	if "haul" in a:
		assert(not s.auto_collect and s.piles[CACHE].crystal==3 and s.crystals==2)
		for bank in [3,4,5]:
			var id:int=s.workers.find_custom(func(w):return w.state=="idle" and w.cargo=="")
			assert(id>=0 and not s.finished);await shift_pick(id,CACHE)
			clock_until("one personal load picked up",func():return s.workers[id].cargo=="crystal",60.)
			assert(int(s.piles.get(CACHE,{}).get("crystal",0))==5-bank and s.crystals==bank-1 and s.delivered_crystals==bank-1 and not s.finished)
			if bank==5:
				snapshot("last crystal still carried, four banked");quit();return
			clock_until("one individual load arrives at store",func():return s.crystals==bank,60.)
	if "last" in a:
		assert(s.crystals==4 and not s.piles.has(CACHE) and s.workers.any(func(w):return w.cargo=="crystal") and not s.finished)
		clock_until("final cold-resumed physical arrival",func():return s.finished,60.)
		assert(s.crystals==5 and s.delivered_crystals==5 and s.workers.all(func(w):return w.cargo==""))
		print("M03_PERSONAL_CACHE_5_OF_5");quit();return
	assert(false,"unknown phase")
func snapshot(stage:String)->Dictionary:
	key(KEY_F5);var data:=Save.read_slot()
	assert(not data.is_empty() and data.state.workers==g.sim.workers and data.state.piles==g.sim.piles and data.state.elapsed_ticks==g.sim.elapsed_ticks)
	print("CACHE_NATIVE_F5 ",stage," t=",g.sim.elapsed_ticks," bank=",g.sim.crystals," piles=",g.sim.piles)
	return data
