extends "res://tests/field_site_supply_frontend_test.gd"
func motion(p:Vector2):
	var e:=InputEventMouseMotion.new();e.position=p;root.push_input(e,true);g._process(0.)
func worker_point(i:int)->Vector2:
	for rotation in 12:
		g.world.render(g.sim,0.)
		var m:Node3D=g.world.miners[i]
		for lift in [.4,.25,.5,.6]:
			var center:Vector2=g.world.cam.unproject_position(m.global_position+Vector3.UP*lift)
			for y in range(-16,17,2):
				for x in range(-16,17,2):
					var at:=center+Vector2(x,y)
					if not Rect2(Vector2(10,12),Vector2(root.size)-Vector2(20,24)).has_point(at) or g.hud.blocks_crew_pointer(at):continue
					var c:Vector2i=g.world._pick(at)
					if g.world._pick_vehicle(at,g.world._pick_distance_sq,c)<0 and g.world._pick_miner(at,g.world._pick_distance_sq)==i:return at
		key(KEY_Q)
	return Vector2.INF
func snapshot()->Dictionary:
	return Save.capture("m06",g.sim)
func card(i:int,expected:String):
	assert(i>=0)
	var s=g.sim
	key(KEY_1);g._process(0.)
	var before:=snapshot();var selected:int=g._selected_miner
	assert(not g.world.crew_vitals_enabled and g.world._crew_vitals.is_empty())
	g.world.focus_cell(s.workers[i].cell,7.,-.7);g.world.render(s,0.)
	var at:=Vector2.INF
	var hovered:=false
	for yaw in [-.7,.7,1.4,-1.4,2.3,-2.3,PI,0.]:
		# Clear prior dwell before evaluating the actual projected worker.
		motion(g.hud._menu.get_global_rect().get_center())
		g.world.focus_cell(s.workers[i].cell,7.,yaw);g.world.render(s,0.)
		at=worker_point(i)
		if not at.is_finite():continue
		motion(at)
		# Near a foundation an otherwise valid geometric sample can
		# resolve to a building after render; rotate camera, not the miner.
		if g.world._field_tip.visible and g.world._field_tip.text=="ЛКМ · Шахтёр" and g.world._tip_unit_index==i:
			hovered=true;break
	if not hovered:
		push_error("No actual unit hover for "+str([i,s.workers[i].state,g.world._field_tip.text]));quit(1);return
	OS.delay_msec(420);g.world._process(0.);g._process(0.)
	var tip:Label=g.world._field_tip
	print("M06_TASK_CARD worker=",i," state=",s.workers[i].state," t=",s.elapsed_ticks," text=",tip.text.replace("\n"," | ")," expected=",expected)
	assert(tip.visible and tip.text.contains("Шахтёр %d"%(i+1)) and tip.text.contains("Сейчас: "+expected) and tip.mouse_filter==Control.MOUSE_FILTER_IGNORE,tip.text)
	assert(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(tip.get_global_rect()))
	assert(snapshot()==before and g._selected_miner==selected and g.world._crew_vitals.is_empty())
	# A click is a real selection, not a task command. No supply, training,
	# or kit phase may move, reserve additional work, or consume material.
	input_click(at);g._process(0.)
	assert(g._selected_miner==i and g.hud._miner_task==expected and g.hud._miner_label.tooltip_text.contains(expected),str([g._selected_miner,i,g.hud._miner_task,expected]))
	assert(snapshot()==before and not g.world.crew_vitals_enabled and g.world._crew_vitals.is_empty())
	motion(g.hud._menu.get_global_rect().get_center());assert(not tip.visible)
func layouts(i:int,expected:String):
	var count:=0
	for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=size;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			g.hud.set_ui_scale(density);g.radar.set_ui_scale(density);g._process(0.);await process_frame
			card(i,expected);count+=1
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame
	print("M06_TASK_18_LAYOUTS_OK count=",count)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(5,true);g.set_process(false);g._process(0.)
	else:await cold()
	var s=g.sim;assert(g.current_id=="m06" and not g.world.crew_vitals_enabled)
	if "fresh" in a:
		assert(Vector2i(s.ore,s.crystals)==Vector2i.ZERO)
		focus_tile(SITE,KEY_5);check_site()
		clock_until("actual field pickup worker",func():return not intakes().is_empty(),10.)
		var pick:int=s.workers.find_custom(func(w):return w.supply_site==SITE and w.state=="supply_pickup")
		await layouts(pick,"Идёт за грузом")
		clock_until("actual outbound loaded field worker",func():return carriers().any(func(w):return not w.path.is_empty()),30.)
		var carry:int=s.workers.find_custom(func(w):return w.supply_site==SITE and w.state=="supply_deliver" and not w.path.is_empty())
		card(carry,"Несёт на стройку")
		clock_until("physical setdown before completion",func():return carriers().any(func(w):return w.path.is_empty() and w.progress>.03 and w.progress<.9),35.)
		var place:int=s.workers.find_custom(func(w):return w.supply_site==SITE and w.state=="supply_deliver" and w.path.is_empty() and w.progress>.03 and w.progress<.9)
		card(place,"Кладёт груз")
		clock_until("one actual item placed and another in flight",func():return site().get("delivered",0)>0 and site().get("delivered",0)<3 and carriers().any(func(w):return not w.path.is_empty()),40.)
		save_marker("M06_UNIT_TASK_PARTIAL_F5_OK");quit();return
	assert("finish" in a and not s.finished and not carriers().is_empty())
	var carry:int=s.workers.find_custom(func(w):return w.supply_site==SITE and w.state=="supply_deliver" and not w.path.is_empty())
	card(carry,"Несёт на стройку")
	clock_until("field station completed by actual workers",func():return s.structures.get(SITE,{}).get("powered",false),90.)
	clock_until("remaining independent loot arrives",func():return s.crystals==1 and s.ore==18 and s.workers.all(func(w):return w.state=="idle"),150.)
	focus_tile(SITE,KEY_1);await process_frame;await click_action(g.hud._transport_action)
	var trainee:int=s.workers.find_custom(func(w):return w.state=="training_driver")
	assert(trainee>=0)
	if not s.workers[trainee].path.is_empty():card(trainee,"Идёт учиться вождению")
	clock_until("actual training underway at support",func():return s.workers[trainee].state=="training_driver" and s.workers[trainee].path.is_empty() and s.workers[trainee].progress>.05,30.)
	card(trainee,"Учится вождению")
	clock_until("qualified driver",func():return s.workers[trainee].get("driver",false) and s.workers[trainee].state=="idle",40.)
	card(trainee,"Свободен")
	focus_tile(DEPOT,KEY_7);assert(s.structures[DEPOT].level==2 and s.ore==13)
	focus_tile(DEPOT,KEY_1);await process_frame;await click_action(g.hud._explosives_action)
	clock_until("actual specialist certified",func():return s.workers.any(func(w):return w.get("explosives_expert",false) and w.state=="idle"),90.)
	focus_tile(Vector2i(4,3),KEY_1);clock_until("actual approach to quarry",func():return s.revealed.has(BARRIER),90.)
	focus_tile(BARRIER,KEY_9)
	clock_until("specialist walks to fetch kit",func():return s.workers.any(func(w):return w.state=="collect_quarry_kit" and not w.path.is_empty()),60.)
	var specialist:int=s.workers.find_custom(func(w):return w.state=="collect_quarry_kit" and not w.path.is_empty())
	card(specialist,"Идёт за комплектом")
	clock_until("specialist physically carries kit",func():return s.workers[specialist].state=="carry_quarry_kit" and not s.workers[specialist].path.is_empty(),80.)
	card(specialist,"Несёт комплект к стене")
	clock_until("driver physically boards authentic Small Digger",func():return s.workers.any(func(w):return w.state=="recovery_return" and w.get("driver",false) and w.vehicle=="small_digger"),180.)
	clock_until("actual objective rig returns",func():return s.finished and s.recovered_vehicle,110.)
	assert(s.workers.any(func(w):return w.cell==DEPOT and w.get("driver",false) and w.get("recovery_rig",false)))
	print("M06_LIVE_SELECTED_AND_HOVER_TASK_WIN_OK t=",s.elapsed_ticks," U off, no permanent plates");quit()
