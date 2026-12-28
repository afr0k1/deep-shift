extends "res://tests/m13_recruit_air_frontend_test.gd"
func check_meal_layout():
	var count:=0
	for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for mode in ["auto","compact","large"]:
			g.hud.set_ui_scale(mode);g.radar.set_ui_scale(mode);g._process(0.);await process_frame
			var food:Button=g.hud._food_action
			assert(food.is_visible_in_tree() and root.get_visible_rect().encloses(food.get_global_rect()))
			var box:Rect2=g.hud._miner_dock.get_global_rect()
			for c in [food,g.hud._food_label,g.hud._food_gauge,g.hud._belt_action,g.hud._miner_buttons["freezer"][0],g.hud._miner_buttons["pusher"][0]]:
				assert(c.is_visible_in_tree() and box.grow(1.).encloses(c.get_global_rect()))
				if c!=food:assert(not c.get_global_rect().intersects(food.get_global_rect()))
			count+=1
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto")
	await process_frame;await process_frame;g._process(0.)
	print("M13_CANTEEN_LAYOUT_OK ",count," real 6-person card states")
func go():
	await setup();var args:=OS.get_cmdline_user_args()
	if "fresh" in args:
		assert(Campaign.entry("m13",g.completed).unlocked);await launch_row(12,true)
		g.set_process(false);g._process(0.)
		assert(g.current_id=="m13" and g.sim.active_worker_count()==5 and not g.world.crew_vitals_enabled)
		if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
		# Let the original five work up an appetite independently of a later arrival.
		for i in 300:g._process(1./30.)
		assert(select_worker(0))
		if "old" in args:assert(not g.hud._food_action.is_visible_in_tree() and not g.sim.food_enabled)
		else:assert(g.hud._food_action.is_visible_in_tree() and g.hud._food_action.disabled and g.hud._food_action.text=="Нет станции" and g.sim.workers[0].nutrition<.98)
		var btn:Button=g.hud._main_recruit_button;assert(btn.is_visible_in_tree() and not btn.disabled)
		input_click(btn.get_global_rect().get_center());await process_frame
		clock_until("sixth real miner has arrived",func():return g.sim.active_worker_count()==6,5.)
		if "old" not in args:assert(float(g.sim.workers[5].get("nutrition",1.))>.995 and g.sim.workers[0].nutrition<.97)
		cell(PLANT,KEY_3);cell(AIR,KEY_5)
		assert(g.sim.structures[AIR].powered and is_equal_approx(g.sim.oxygen_rate(),.8))
		if "old" in args:
			assert(select_worker(0) and not g.hud._food_action.is_visible_in_tree())
			key(KEY_F5);assert(not Save.read_slot().state.food_enabled)
			print("M13_OLD_NO_CANTEEN six miners, powered support, no food button or nutrition");quit();return
		cell(AIR,KEY_1);await process_frame;input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(select_worker(0) and g.hud._food_action.disabled and g.hud._food_action.text=="Нет питания" and is_equal_approx(g.sim.oxygen_rate(),-1.2))
		cell(AIR,KEY_1);await process_frame;input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(select_worker(0) and g.hud._food_action.is_visible_in_tree() and not g.hud._food_action.disabled)
		var other:float=g.sim.workers[1].nutrition
		input_click(g.hud._food_action.get_global_rect().get_center());await process_frame
		clock_until("selected miner is physically eating beside support",func():return g.sim.workers[0].state=="feeding" and g.sim.workers[0].progress>.25,20.)
		assert((g.sim.workers[0].cell-AIR).length_squared()==1 and g.sim.workers[0].target==AIR and g.world.miners[0].get_node("Meal").visible)
		assert(g.sim.workers[1].state!="feeding" and g.sim.workers[1].nutrition<other and g.sim.crystals<20 and not g.sim.finished)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m13" and slot.state.food_enabled and slot.state.workers[0].progress==g.sim.workers[0].progress)
		for bad_kind in ["period","air","goal","nofood"]:
			var bad:Dictionary=slot.duplicate(true)
			match bad_kind:
				"period":bad.state.food_seconds+=1.
				"air":bad.state.resource_priority.erase("air_reference_crew")
				"goal":bad.state.goal=15
				"nofood":bad.state.food_enabled=false
			assert(Save._prepare(bad).is_empty(),bad_kind)
		print("M13_CANTEEN_MEAL_SAVED active crew=6 progress=",g.sim.workers[0].progress," bay=",g.sim.workers[0].cell," other=",g.sim.workers[1].nutrition," sixth=",g.sim.workers[5].nutrition);quit();return
	var slot:=Save.read_slot()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m13" and g.sim.structures[AIR].powered and g.sim.active_worker_count()==6)
	if "legacy" in args:
		assert(not g.sim.food_enabled and select_worker(0) and not g.hud._food_action.is_visible_in_tree())
		for i in 180:g._process(1./30.)
		assert(g.sim.workers.all(func(k):return not k.has("nutrition")) and is_equal_approx(g.sim.oxygen_rate(),.8))
		print("M13_OLD_CANTEEN_REMAINS_OFF actual previous slot, independent crew air still enabled");quit();return
	assert(g.sim.workers[0].progress==slot.state.workers[0].progress and g.sim.workers[0].cell==slot.state.workers[0].cell and g.sim.workers[0].state=="feeding")
	key(KEY_SPACE);for k in 45:g._process(1./30.)
	assert(g.sim.workers[0].progress==slot.state.workers[0].progress and g.sim.elapsed_ticks==slot.state.elapsed_ticks);key(KEY_SPACE)
	clock_until("actual miner finishes the meal",func():return g.sim.workers[0].state=="idle" and g.sim.workers[0].nutrition>=.995,5.)
	assert(select_worker(0) and g.hud._food_action.disabled and g.hud._food_label.text=="Еда 100%" and not g.world.miners[0].get_node("Meal").visible and g.sim.workers[1].nutrition<.97)
	await check_meal_layout()
	print("M13_CANTEEN_COLD_OK reserve=",g.sim.oxygen_remaining," stock=",g.sim.crystals," crew=",g.sim.active_worker_count()," others not fed")
	quit()
