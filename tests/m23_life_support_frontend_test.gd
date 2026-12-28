extends "res://tests/m09_ice_pusher_escort_frontend_test.gd"
const DEN:=Vector2i(2,3)
const GEN:=Vector2i(2,8)
const AIR:=Vector2i(2,7)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(22,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m23" and s.goal==45)
	if "old" in a:
		assert(s.active_worker_count()==9 and not s.oxygen_economy and s.oxygen_remaining<0 and s.stock_slug.air_reference<0 and not s.reinforcements_enabled)
		key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Воздух не ограничен"));key(KEY_F4)
		if "fresh" in a:
			await gather_eleven();key(KEY_F5);assert(Save.read_slot().state.oxygen_remaining<0)
		var counted:int=s.crystals;var rng:int=s.stock_slug.rng
		steps(300);assert(s.oxygen_remaining<0 and s.crystals>=counted)
		print("M23_HISTORICAL_STOCK_AND_UNLIMITED_AIR t=",s.elapsed_ticks," bank=",s.crystals," seed at save=",rng);quit();return
	assert(s.oxygen_economy and s.oxygen_capacity==100. and s.resource_priority.get("air_reference_crew")==9 and s.stock_slug.air_reference==100. and s.active_worker_count()==9)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("меньше 30%") and not g.pause_menu._brief_text.text.contains("не ограничен"));key(KEY_F4)
	if "loss" in a:
		assert(s.crystals<11 and is_equal_approx(s.oxygen_rate(),-1.))
		clock_until("all air consumed without support",func():return s.failed,145.);assert(not s.finished and s.oxygen_remaining==0. and s.elapsed_ticks==3000)
		print("M23_NO_STATION_ACTUAL_AIR_LOSS t=",s.elapsed_ticks," bank=",s.crystals);quit();return
	if "fresh" in a:
		await no_auto()
		var before:=[s.ore,s.crystals]
		key(KEY_3);await click_map(GEN);assert(s.structures.get(GEN,{}).get("powered",false),s.message)
		key(KEY_5);await click_map(AIR);assert(s.structures.get(AIR,{}).get("powered",false),s.message)
		assert(s.ore==before[0]-4 and s.crystals==before[1]-2,str([before,s.ore,s.crystals]))
		key(KEY_F);await click_map(Vector2i(2,9));assert(s.structures.get(Vector2i(2,9),{}).get("powered",false),s.message)
		await power_air(false);assert(is_equal_approx(s.oxygen_rate(),-1.))
		key(KEY_1);await click_map(Vector2i(2,10));await mine_local()
		clock_until("all loose crystals await hauling; mining earns no stock",func():return s.workers.all(func(w):return w.state=="idle") and s.piles.values().reduce(func(out,v):return out+v.crystal,0)>=12,60.)
		clock_until("below thirty percent, no collecting yet",func():return s.oxygen_remaining<29.5,120.)
		var existing:Array=s.monsters.filter(func(m):return m.kind=="rock").duplicate(true);assert(existing.size()==2)
		var before_wave:Dictionary=s.stock_slug.duplicate(true)
		await auto_on();clock_until("twelve physically delivered into low-air depot",func():return s.crystals>=12,55.)
		assert(s.stock_slug==before_wave and not s.monsters.any(func(m):return m.kind=="slug") and s.oxygen_remaining<30. and not s.failed)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers and slot.state.oxygen_remaining==s.oxygen_remaining)
		for fault in ["capacity","den","reference","marker"]:
			var bad:=slot.duplicate(true)
			match fault:
				"capacity":bad.state.oxygen_capacity=99.
				"den":bad.state.stock_slug.dens.pop_back()
				"reference":bad.state.stock_slug.air_reference=-1.
				"marker":bad.state.resource_priority.erase("air_reference_crew")
			assert(Save._prepare(bad).is_empty())
		print("M23_LOW_AIR_ELIGIBLE_BANK_F5 t=",s.elapsed_ticks," reserve=",s.oxygen_remaining," bank=",s.crystals," schedule=",s.stock_slug);quit();return
	if "finish" in a:
		assert(s.monsters.any(func(m):return m.kind=="slug" and m.state!="gone") and s.stock_slug.air_reference==s.oxygen_capacity and s.oxygen_remaining>=30.)
		await finish_field()
		assert(s.finished and not s.failed and s.crystals==45 and s.oxygen_remaining>0. and s.active_worker_count()==9)
		print("M23_REAL_AIR_AND_STOCK_WIN t=",s.elapsed_ticks," bank=",s.crystals," mined=",s.delivered_crystals," reserve=",s.oxygen_remaining);quit();return
	var before_wave:Dictionary=s.stock_slug.duplicate(true)
	assert(s.crystals>=11 and s.oxygen_remaining<30. and not s.structures[AIR].powered)
	if "coldloss" in a:
		clock_until("low-air stock cannot attract a new slug before loss",func():return s.failed,55.)
		assert(s.oxygen_remaining==0. and s.stock_slug==before_wave and not s.monsters.any(func(m):return m.kind=="slug"))
		print("M23_COLD_LOW_AIR_STOCK_NO_SLUG_THROUGH_LOSS t=",s.elapsed_ticks," bank=",s.crystals);quit();return
	if "rescue" in a or "live" in a:
		await power_air(true);assert(is_equal_approx(s.oxygen_rate(),1./9.))
		var second:=Vector2i(1,8)
		key(KEY_5);await click_map(second);assert(s.structures.get(second,{}).get("powered",false),s.message)
		assert(is_equal_approx(s.oxygen_rate(),11./9.))
		clock_until("newly paid second support reaches air threshold",func():return s.oxygen_remaining>=30.,55.)
		assert(s.stock_slug.rng==before_wave.rng and s.crystals>=11)
		if "live" in a:await power_air(false,second);assert(is_equal_approx(s.oxygen_rate(),1./9.))
		var first:=[-1.0];var heard:=func(kind,p):if kind=="slug_emerge" and first[0]<0:first[0]=g.sim.oxygen_remaining
		s.creature_audio_event.connect(heard)
		step_until_slug(s);assert(first[0]>=30. and s.stock_slug.rng!=before_wave.rng)
		s.creature_audio_event.disconnect(heard)
		if "live" in a:
			var slug:int=s.monsters.find_custom(func(m):return m.kind=="slug" and m.state!="gone")
			var den:Vector2i=s.monsters[slug].den
			await power_air(false)
			clock_until("oxygen drops below threshold with a living attacker",func():return s.oxygen_remaining<30.,35.)
			assert(s.monsters[slug].kind=="slug" and s.monsters[slug].den==den and s.monsters[slug].state!="gone")
			var from:Vector2=s.monsters[slug].pos
			clock_until("same slug moves below threshold",func():return s.monsters[slug].pos.distance_squared_to(from)>.02,3.)
			assert(s.oxygen_remaining<30. and s.monsters[slug].state!="gone")
			print("M23_BELOW_30_DOES_NOT_REMOVE_EXISTING_SLUG spawn=",first[0]," crossed=",s.oxygen_remaining," pos=",from," -> ",s.monsters[slug].pos);quit();return
		key(KEY_F5);assert(Save.read_slot().state.oxygen_remaining==s.oxygen_remaining)
		print("M23_RECOVERED_AIR_ACTUAL_SLUG reserve=",first[0]," process bank=",s.crystals," t=",s.elapsed_ticks);quit();return
	assert(false,"unknown phase")
func power_air(on:bool,site:=AIR):
	var s=g.sim;key(KEY_1);await click_map(site)
	var b:Button=g.hud._power_action
	assert(b.is_visible_in_tree() and not b.disabled,str([site,s.structures[site],g._selected_miner]))
	input_click(b.get_global_rect().get_center());g._process(0.);await process_frame
	assert(s.structures[site].powered==on)
func auto_on():
	if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;g._process(0.);assert(g.sim.auto_collect)
func step_until_slug(s):
	clock_until("a real new slug comes from a known den after recovery",func():return s.monsters.any(func(m):return m.kind=="slug" and m.state!="gone"),220.)
func mine_local():
	var s=g.sim
	for c in [Vector2i(4,4),Vector2i(6,4),Vector2i(8,4),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(5,6),Vector2i(7,6),Vector2i(5,8),Vector2i(7,8),Vector2i(9,9)]:
		if s.cells[c]=="crystal":await click_map(c)
func gather_eleven():
	await mine_local()
	clock_until("at least eleven actual stored crystals",func():return g.sim.crystals>=11,100.)

func finish_field():
	var s=g.sim;key(KEY_1)
	for c in [Vector2i(10,6),Vector2i(21,12)]:
		await click_map(c);clock_until("breach gallery "+str(c),func():return s.cells[c] in ["floor","rubble"],65.)
	for wave in 100:
		if s.finished or s.failed:break
		var choices:Array=[]
		for c in s.revealed:
			if s.cells[c]=="crystal" and not s.queued.has(c) and s._route(s.base,c,true)!=null:choices.append(c)
		choices.sort_custom(func(i,j):return i.distance_squared_to(s.base)<j.distance_squared_to(s.base))
		for c in choices.slice(0,maxi(0,8-s.queued.size())):await click_map(c)
		steps(120)
