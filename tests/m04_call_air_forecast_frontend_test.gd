extends "res://tests/m21_perimeter_frontend_test.gd"
const M04_GENERATOR:=Vector2i(1,3)
const M04_SUPPORT:=Vector2i(1,2)

func normalized(t:String)->String:
	return " ".join(t.replace("\n"," ").split(" ",false))

func expected(n:int)->String:
	var rates:={2:"−1",3:"−1,5",4:"−2",5:"−2,5",6:"−3"}
	return "После прибытия: %d → %d чел., воздух %s → %s ед./игр. с. При той же сети."%[n,n+1,rates[n],rates[n+1]]

func state_snapshot()->Array:
	var s=g.sim
	return [s.elapsed_ticks,s.oxygen_remaining,s.workers.duplicate(true),s.pending_reinforcement.duplicate(),s.revealed.duplicate(),s.structures.duplicate(true),s.ore,s.crystals]

func inspect_port():
	await site09(g.sim.base,KEY_1)
	assert(g._selected_structure==g.sim.base)

func inspect_forecast(n:int,pending:bool,with_brief:=true):
	var s=g.sim;var rail:Button=g.hud._main_recruit_button;var port:Button=g.hud._reinforcement_button
	assert(rail.is_visible_in_tree() and port.is_visible_in_tree())
	var before:=state_snapshot()
	var header:="По текущей заявке:" if pending else "С корабля прибудет:"
	for b in [rail,port]:
		var tip:=normalized(b.get_tooltip())
		assert(tip.contains(header) and tip.contains(expected(n)),str([n,pending,tip]))
	if with_brief:
		key(KEY_F4);var note:String=g.pause_menu._brief_text.text
		assert(g.pause_menu.reading_brief and normalized(note).contains(header) and normalized(note).contains(expected(n)),note);key(KEY_F4)
	assert(state_snapshot()==before)
	assert(is_equal_approx(s.oxygen_rate(),-float(n)/2.))

func layout_forecast(n:int,pending:bool):
	var before:=state_snapshot();var h=g.hud
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=size;await process_frame
		for style in ["auto","compact","large"]:
			h.set_ui_scale(style);g.radar.set_ui_scale(style);g._process(0.);await process_frame
			var rail:Rect2=h._main_recruit_button.get_global_rect();var port:Rect2=h._reinforcement_button.get_global_rect()
			assert(root.get_visible_rect().grow(.7).encloses(rail) and root.get_visible_rect().grow(.7).encloses(port) and not rail.intersects(port))
			inspect_forecast(n,pending)
	root.size=Vector2i(1280,720);h.set_ui_scale("auto");g.radar.set_ui_scale("auto");g._process(0.);await process_frame;await process_frame
	assert(state_snapshot()==before)
	print("M04_CALL_AIR_LAYOUTS_OK 18 real layouts crew=",n," pending=",pending)

func queue_call(n:int,rail_button:bool):
	var s=g.sim
	await inspect_port()
	inspect_forecast(n,false)
	var b:Button=g.hud._main_recruit_button if rail_button else g.hud._reinforcement_button
	assert(not b.disabled and s.pending_reinforcement.is_empty() and s.active_worker_count()==n)
	var start:=state_snapshot()
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(not s.pending_reinforcement.is_empty() and s.pending_reinforcement.cell==s.base and s.active_worker_count()==n and s.oxygen_remaining==start[1] and is_equal_approx(s.oxygen_rate(),-float(n)/2.))
	assert(g.hud._main_recruit_button.disabled and g.hud._reinforcement_button.disabled)
	inspect_forecast(n,true)
	var t:int=s.elapsed_ticks;var air:float=s.oxygen_remaining
	steps(8)
	assert(s.active_worker_count()==n and not s.pending_reinforcement.is_empty() and is_equal_approx(s.oxygen_remaining,air-float(n)/2.*float(s.elapsed_ticks-t)*s.STEP))
	print("M04_CALL_AIR_PENDING_ACTUAL crew=",n," rate=",s.oxygen_rate()," air=",s.oxygen_remaining," remaining=",s.pending_reinforcement.remaining)

func wait_call(n:int):
	var s=g.sim
	assert(s.active_worker_count()==n and not s.pending_reinforcement.is_empty())
	var t:int=s.elapsed_ticks;var air:float=s.oxygen_remaining
	clock_until("one actual worker enters via free port",func():return s.active_worker_count()==n+1,8.)
	assert(s.pending_reinforcement.is_empty() and is_equal_approx(s.oxygen_remaining,air-float(n)/2.*float(s.elapsed_ticks-t)*s.STEP) and is_equal_approx(s.oxygen_rate(),-float(n+1)/2.))
	await inspect_port()
	inspect_forecast(n+1,false)
	print("M04_CALL_AIR_REAL_ARRIVAL crew=",n+1," rate=",s.oxygen_rate()," air=",s.oxygen_remaining," bay=",s.workers.back().cell)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(3,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m04" and s.oxygen_economy and not s.failed and not s.finished and s.ore==5 and s.crystals==2)
	if "before" in a:
		assert(s.active_worker_count()==2 and is_equal_approx(s.oxygen_rate(),-1.))
		await inspect_port()
		var rail:Button=g.hud._main_recruit_button;var port:Button=g.hud._reinforcement_button
		assert(rail.is_visible_in_tree() and port.is_visible_in_tree() and not rail.disabled and not port.disabled)
		var b:=state_snapshot();var label:String=rail.get_tooltip();var port_label:String=port.get_tooltip()
		assert(label.contains("С корабля прибудет:") and port_label.contains("С корабля прибудет:") and not label.contains("После прибытия:") and not port_label.contains("После прибытия:"))
		assert(b==state_snapshot())
		key(KEY_F4);assert(g.pause_menu.reading_brief and not g.pause_menu._brief_text.text.contains("После прибытия:"));key(KEY_F4)
		input_click(rail.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not s.pending_reinforcement.is_empty() and s.active_worker_count()==2 and is_equal_approx(s.oxygen_rate(),-1.))
		key(KEY_F5);assert(Save.read_slot().state.pending_reinforcement==s.pending_reinforcement)
		print("M04_CALL_BEFORE_NO_FORECAST ",[label,port_label,s.oxygen_rate(),s.oxygen_remaining,s.elapsed_ticks]);quit();return
	if "fresh" in a:
		assert(s.active_worker_count()==2 and is_equal_approx(s.oxygen_rate(),-1.))
		await inspect_port();await layout_forecast(2,false)
		await queue_call(2,true)
		await layout_forecast(2,true)
		key(KEY_F5);assert(Save.read_slot().state.pending_reinforcement==s.pending_reinforcement and Save.read_slot().state.oxygen_remaining==s.oxygen_remaining)
		print("M04_CALL_AIR_NATIVE_PENDING_F5 crew2, current rate -1, candidate 3")
	elif "pending" in a:
		assert(s.active_worker_count()==2 and not s.pending_reinforcement.is_empty())
		await inspect_port();inspect_forecast(2,true)
		await wait_call(2)
		await queue_call(3,false);await wait_call(3)
		assert(s.active_worker_count()==4 and s._reinforcement_bay(s.base)==s.NONE and g.hud._main_recruit_button.disabled and g.hud._reinforcement_button.disabled)
		inspect_forecast(4,false)
		var blocked:=state_snapshot()
		input_click(g.hud._main_recruit_button.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(state_snapshot()==blocked)
		# Both visible controls are disabled at real crowded exits. The forecast remains conditional.
		input_click(g.hud._reinforcement_button.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(state_snapshot()==blocked and s.pending_reinforcement.is_empty())
		var i:int=s.workers.find_custom(func(w):return w.cell==Vector2i(3,3))
		if i<0:i=s.workers.find_custom(func(w):return w.cell.distance_squared_to(s.base)==1)
		assert(i>=0)
		await route_to(i,Vector2i(4,5))
		clock_until("one actual miner physically frees crowded departure bay",func():return s.workers[i].state=="idle" and s.workers[i].cell==Vector2i(4,5),10.)
		await queue_call(4,true);await wait_call(4)
		assert(s.active_worker_count()==5 and is_equal_approx(s.oxygen_rate(),-2.5) and s.ore==5 and s.crystals==2)
		await layout_forecast(5,false)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers and Save.read_slot().state.oxygen_remaining==s.oxygen_remaining)
		print("M04_CALL_AIR_TRUE_FIVE_F5 air=",s.oxygen_remaining," rate=",s.oxygen_rate()," crew=",s.active_worker_count())
	elif "finish" in a:
		assert(s.active_worker_count()==5 and s.pending_reinforcement.is_empty() and is_equal_approx(s.oxygen_rate(),-2.5))
		await inspect_port();inspect_forecast(5,false)
		for p in [M04_GENERATOR,M04_SUPPORT]:
			var i:int=s.workers.find_custom(func(w):return w.cell==p)
			if i>=0:
				await route_to(i,Vector2i(4,4))
				clock_until("actual crew leaves legal foundation",func():return s.workers[i].state=="idle",10.)
		await site09(M04_GENERATOR,KEY_3)
		clock_until("five real workers deliver supplies to generator",func():return s.structures.get(M04_GENERATOR,{}).get("powered",false),40.)
		assert(not s.failed and not s.finished and s.ore==3 and s.crystals==1 and is_equal_approx(s.oxygen_rate(),-2.5))
		await site09(M04_SUPPORT,KEY_5)
		clock_until("actual support station receives last required material",func():return s.finished,45.)
		assert(not s.failed and s.structures[M04_SUPPORT].powered and s.active_worker_count()==5 and s.ore==1 and s.crystals==0 and s.delivered_crystals==0)
		print("M04_CALL_AIR_FIVE_REAL_WIN_OK crew=",s.active_worker_count()," air=",s.oxygen_remaining," t=",s.elapsed_ticks)
	else:assert(false,"required mode")
	g.queue_free();await process_frame;await process_frame;quit()
