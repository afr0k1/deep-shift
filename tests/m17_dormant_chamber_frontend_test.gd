extends "res://tests/m17_paid_seam_digger_frontend_test.gd"

const EAST_GATE:=Vector2i(13,10)
const FIRST_SLEEPER:=Vector2i(19,11)
const SECOND_SLEEPER:=Vector2i(23,11)

func go():
	root.size=Vector2i(1280,720)
	var args:=OS.get_cmdline_user_args()
	g=Game.instantiate();root.add_child(g);await process_frame
	if "begin" in args:
		assert(Campaign.entry("m17",g.completed).unlocked);await launch_row(16,true)
	else:
		assert(g.menu._continue_button.visible and not g.menu._continue_button.disabled)
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m17" and s.goal==30 and s.active_worker_count()==7)
	if "begin" in args or "truck" in args:
		assert(not s.revealed.has(FIRST_SLEEPER) and not s.revealed.has(SECOND_SLEEPER))
		if "legacy" not in args and "truck" not in args:
			clock_until("all four nearby loose crystals actually reach the depot",func():return s.crystals==6 and s.workers.all(func(w):return w.state=="idle"),30.)
			if "far" in args:
				point(Vector2i(2,2));point(Vector2i(4,2));point(Vector2i(6,2));point(Vector2i(8,2))
				clock_until("a real west stock wave occurs before seeing the cave",func():return s.stock_lava_ambushes[0].triggered,60.)
			assert(s.auto_collect);input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
			assert(not s.auto_collect)
		point(EAST_GATE)
		clock_until("discover the eastern cave without mining stock",func():return s.cells[EAST_GATE] in ["floor","rubble"],45.)
		assert(s.revealed.has(FIRST_SLEEPER) and s.revealed.has(SECOND_SLEEPER) and (s.crystals<10 or "far" in args))
	key(KEY_F4);assert(g.pause_menu._brief_text.text.contains("выключите автосбор")==("legacy" not in args));key(KEY_F4)
	print("M17_CHAMBER_INSPECT t=",s.elapsed_ticks," bank=",s.crystals," east=",s.cells[EAST_GATE]," sites=",s.cells[FIRST_SLEEPER],",",s.cells[SECOND_SLEEPER]," actors=",s.monsters)
	if "legacy" in args:
		assert(s.monsters.is_empty() and not s.stock_lava_ambushes.any(func(a):return a.triggered))
		if "begin" in args:key(KEY_F5);assert(Save.read_slot().state.monsters.is_empty())
		print("M17_LEGACY_EAST_EMPTY_OK");quit();return
	assert(s.resource_priority.eastern_lava_chamber)
	var sleepers:Array=s.monsters.filter(func(m):return m.den in [FIRST_SLEEPER,SECOND_SLEEPER])
	assert(sleepers.size()==2)
	var first:Dictionary=sleepers.filter(func(m):return m.den==FIRST_SLEEPER)[0]
	var second:Dictionary=sleepers.filter(func(m):return m.den==SECOND_SLEEPER)[0]
	if "begin" in args or "far" in args:
		assert(first.state=="sleeping" and second.state=="sleeping")
		for den in [FIRST_SLEEPER,SECOND_SLEEPER]:
			var idx:int=s.monsters.find_custom(func(m):return m.den==den)
			var model:Node3D=g.world._monster_models[idx]
			assert(model.visible and is_equal_approx(model.get_meta("lava_den_curl"),1.) and not model.get_node("Body/Head/LavaEye1").visible and model.get_node_or_null("LavaDenSparks")==null)
		if "far" in args:
			var b:Button=g.hud._defense_button;assert(b.is_visible_in_tree() and not b.disabled)
			input_click(b.get_global_rect().get_center());await process_frame
			assert(s.stock_lava_ambushes[0].triggered)
			for i in 150:g._process(1./30.)
			assert(first.state=="sleeping" and second.state=="sleeping" and s.monsters.any(func(m):return m.den==Vector2i(6,8) and m.state!="sleeping"))
			print("M17_EAST_DISTANT_WAVE_OK bank=",s.crystals," actors=",s.monsters.size()," t=",s.elapsed_ticks)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m17" and slot.state.monsters.filter(func(m):return m.state=="sleeping").size()==2)
		for issue in ["duplicate","missing","moving","foreign","clock","disabled"]:
			var bad:Dictionary=slot.duplicate(true)
			var m:Dictionary=bad.state.monsters.filter(func(x):return x.den==FIRST_SLEEPER)[0]
			match issue:
				"duplicate":bad.state.monsters.append(m.duplicate(true))
				"missing":bad.state.monsters.erase(m)
				"moving":m.pos+=Vector2(.25,0.)
				"foreign":m.den=Vector2i(2,7)
				"clock":m.warning=1.
				"disabled":bad.state.resource_priority.erase("eastern_lava_chamber")
			assert(Save._prepare(bad).is_empty())
		print("M17_SLEEPING_EAST_OK t=",s.elapsed_ticks," bank=",s.crystals);quit();return
	if "collection" in args:
		assert(not s.auto_collect and first.state=="sleeping" and second.state=="sleeping")
		for i in 150:g._process(1./30.)
		assert(first.state=="sleeping" and second.state=="sleeping")
		var before:int=s.crystals
		input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		assert(s.auto_collect)
		clock_until("automatic hauler actually approaches the cache",func():return first.state=="warning",30.)
		var nearby:Array=s.workers.filter(func(w):return w.pos.distance_to(Vector2(FIRST_SLEEPER))<s.EAST_LAVA_WAKE_DISTANCE+.1)
		assert(not nearby.is_empty() and nearby.any(func(w):return w.state in ["collecting","hauling_pile","returning"] or w.get("target",Vector2i(-1,-1)).x>=16) and second.state=="sleeping",str(nearby))
		print("M17_REAL_AUTOMATIC_HAULER_WAKE_OK t=",s.elapsed_ticks," bank before=",before," now=",s.crystals," approach=",nearby[0].pos," job=",nearby[0].state);quit();return
	if "foot" in args or "truck" in args:
		assert(first.state=="sleeping" and second.state=="sleeping")
		var i:int=s.workers.find_custom(func(w):return w.state=="idle" and (w.vehicle=="small_truck" if "truck" in args else w.vehicle=="") and s._route(w.cell,Vector2i(17,11),false)!=null)
		assert(i>=0)
		if "truck" in args:assert(s.workers[i].driver and s.workers[i].vehicle_paid_crystals==2 and s.workers[i].cargo_units.is_empty())
		await visit(i,Vector2i(17,11))
		assert(first.state=="sleeping" and second.state=="sleeping")
		await visit(i,Vector2i(18,11))
		assert(first.state=="warning" and second.state=="sleeping" and not s.stock_lava_ambushes.any(func(a):return a.triggered))
		key(KEY_F5);var warn:=Save.read_slot();assert(warn.state.monsters.filter(func(m):return m.state=="warning").size()==1)
		print("M17_PROXIMITY_WAKE_OK who=",i," vehicle=",s.workers[i].vehicle," bank=",s.crystals," t=",s.elapsed_ticks," first=",first.warning," other=",second.state);quit();return
	if "rise" in args:
		assert(first.state=="warning" and second.state=="sleeping")
		var n:=[0]
		s.creature_audio_event.connect(func(c,p):if c=="monster_roar" and p==FIRST_SLEEPER:n[0]+=1)
		var prev:float=first.warning
		key(KEY_SPACE);for i in 60:g._process(1./30.)
		assert(is_equal_approx(first.warning,prev) and n[0]==0);key(KEY_SPACE)
		clock_until("same awakened individual gets up and roars",func():return first.state=="roaming",6.)
		assert(s.message=="Лавовый монстр проснулся!" and n[0]==1 and second.state=="sleeping" and not s.stock_lava_ambushes.any(func(a):return a.triggered))
		var i:int=s.workers.find_custom(func(w):return w.cell==Vector2i(18,11) and w.state=="idle")
		assert(i>=0);await visit(i,Vector2i(22,11))
		assert(second.state=="warning" and first.state!="sleeping")
		print("M17_TWO_SEPARATE_WAKES_OK t=",s.elapsed_ticks," second=",second.warning," single roar=",n[0]);quit();return
	push_error("Unsupported stage");quit(1)

func visit(i:int,target:Vector2i):
	pick_actor(i);var clicked:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(target,8.,yaw);g.world.render(g.sim,0.)
		var at:=screen_cell(target)
		if not at.is_finite() or g.world._is_crew_pointer_blocked(at):continue
		for pressed in [true,false]:
			var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.position=at;e.global_position=at;e.pressed=pressed;root.push_input(e,true)
		clicked=true;break
	assert(clicked);await process_frame
	var w:Dictionary=g.sim.workers[i];assert(w.state=="direct_move" and w.target==target,str([i,w.cell,w.state,w.target,g._selected_miner,g._selected_vehicle,g.sim.message]))
	clock_until("real arrival at "+str(target),func():return w.cell==target and w.state=="idle",55.)
