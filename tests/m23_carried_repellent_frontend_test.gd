extends "res://tests/m23_life_support_frontend_test.gd"
const GUARD:=0
const STAND:=Vector2i(2,5)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(22,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;var w:Dictionary=s.workers[GUARD]
	assert(g.current_id=="m23" and s.oxygen_economy and s.resource_priority.has("basics_rock_chamber"))
	if "fresh" in a:
		await no_auto();key(KEY_3);await click_map(GEN);key(KEY_5);await click_map(AIR)
		assert(s.structures[GEN].powered and s.structures[AIR].powered)
		key(KEY_1);await choose(GUARD);var b:Button=g.hud._miner_buttons["pusher"][0]
		assert(b.is_visible_in_tree() and not b.disabled);input_click(b.get_global_rect().get_center());await process_frame
		clock_until("worker physically obtains existing Pusher at tool store",func():return w.state=="idle" and w.tools.has("pusher"),45.)
		assert(w.tools.size()==2);key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M23_REAL_FULL_BELT_PUSHER_GUARD ",[s.elapsed_ticks,w.tools,w.cell]);quit();return
	if "request" in a:
		assert(w.tools==["drill","pusher"] and w.state=="idle" and w.belt_level==0)
		key(KEY_1);await choose(GUARD);var k:Button=g.hud._miner_buttons["sonic"][0]
		assert(k.is_visible_in_tree() and k.disabled)
		input_click(k.get_global_rect().get_center());await process_frame;assert(w.state=="idle" and not w.tools.has("sonic"))
		var b:Button=g.hud._belt_action;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		clock_until("guard obtains third belt slot through regular training",func():return w.state=="idle" and w.belt_level==1,35.)
		await route_to(GUARD,STAND);clock_until("guard starts actual requisition from northern lane",func():return w.state=="idle" and w.cell==STAND,45.)
		await choose(GUARD);assert(k.is_visible_in_tree() and not k.disabled);input_click(k.get_global_rect().get_center());await process_frame
		assert(w.state=="fetching_tool" and w.tool_pending=="sonic" and w.path.back()==s.base and not w.tools.has("sonic"))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers)
		var bad:Dictionary=slot.duplicate(true);bad.state.resource_priority.erase("basics_sonic_belt");assert(Save._prepare(bad).is_empty())
		print("M23_SONIC_EQUIPMENT_REQUIRES_FREE_SLOT_AND_REAL_DEPOT_F5 t=",s.elapsed_ticks);quit();return
	if "kit" in a:
		assert(w.state=="fetching_tool" and w.tool_pending=="sonic")
		clock_until("guard arrives at depot and actually receives kit",func():return w.state=="idle" and w.tools.has("sonic"),45.)
		assert(w.cell==s.base and w.tools==["drill","pusher","sonic"])
		await route_to(GUARD,STAND);clock_until("equipped guard returns to northern field post",func():return w.state=="idle" and w.cell==STAND,45.)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers)
		for issue in ["duplicate","missing","full","initial","false"]:
			var bad:Dictionary=slot.duplicate(true)
			match issue:
				"duplicate":bad.state.workers[GUARD].tools.append("sonic")
				"missing":bad.state.resource_priority.erase("basics_sonic_belt")
				"full":bad.state.workers[GUARD].belt_level=0
				"initial":bad.state._starting_tools=["sonic"]
				"false":bad.state.resource_priority.basics_sonic_belt=false
			assert(Save._prepare(bad).is_empty(),issue)
		print("M23_COLD_PHYSICAL_SONIC_KIT_ON_GUARD t=",s.elapsed_ticks);quit();return
	if "layout" in a:
		assert(w.tools.has("sonic"));key(KEY_1);await choose(GUARD)
		var k:Button=g.hud._miner_buttons["sonic"][0];var snapshot:=[s.workers.duplicate(true),s.elapsed_ticks]
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
			root.size=size
			for scale_type in ["compact","auto","large"]:
				g.hud.set_ui_scale(scale_type);await process_frame;await process_frame
				var r:=k.get_global_rect();var dock:Panel=g.hud._miner_dock
				assert(k.is_visible_in_tree() and k.disabled and k.text.contains("✓") and root.get_visible_rect().grow(.7).encloses(r) and dock.get_global_rect().grow(.7).encloses(r))
				for entry in dock.get_children():
					if entry!=k and entry is Control and entry.is_visible_in_tree():assert(not r.intersects(entry.get_global_rect()),str([size,scale_type,k.name,entry.name,r,entry.get_global_rect()]))
		assert(snapshot==[s.workers,s.elapsed_ticks]);print("M23_SONIC_BELT_18_REAL_EQUIPPED_LAYOUTS");quit();return
	if "mobilize" in a:
		assert(w.tools.has("sonic") and w.state=="idle" and w.cell==STAND and not s.auto_collect)
		await alert(true);assert(s._guard_on_duty(w))
		await auto_on();key(KEY_1);await gather_eleven()
		clock_until("natural slug reaches watched northern approach",func():return s.monsters.any(func(m):return m.kind=="slug" and m.state=="roaming" and m.cell.distance_squared_to(STAND)<=4 and not m.has("sonic_retreat")),280.)
		assert(w.state=="idle" and w.cell==STAND and s._guard_on_duty(w) and s.slug_drains.is_empty())
		key(KEY_F5);assert(Save.read_slot().state.monsters==s.monsters)
		print("M23_EQUIPPED_POST_REAL_ROAMING_SLUG ",[s.crystals,s.oxygen_remaining,s.monsters.map(func(m):return [m.kind,m.cell,m.state]),s.elapsed_ticks]);quit();return
	if "repel" in a or "wait" in a:
		var mob:int=s.monsters.find_custom(func(m):return m.kind=="slug" and m.state=="roaming" and m.cell.distance_squared_to(STAND)<=4)
		assert(mob>=0 and w.tools.has("sonic") and w.cell==STAND and s.slug_drains.is_empty() and s.defense_alert_active)
		var pulses:Array=[];s.sonic_repellent_activated.connect(func(c):pulses.append(c))
		if "wait" in a:
			clock_until("no field order, same real slug reaches the air network",func():return not s.slug_drains.is_empty(),30.)
			assert(pulses.is_empty() and not s.monsters[mob].has("sonic_retreat"))
			print("M23_NO_SONIC_NO_FIELD_PROTECTION drained=",s.slug_drains.keys()," t=",s.elapsed_ticks);quit();return
		await place_at(GUARD,STAND)
		assert(w.state=="sonic_place" and s.monsters[mob].state=="roaming" and s.slug_drains.is_empty())
		clock_until("actual sonic pulse changes the live slug's action",func():return pulses.size()>0,3.)
		assert(pulses==[STAND] and s.monsters[mob].state=="retreating" and s.monsters[mob].sonic_retreat>0. and s.slug_drains.is_empty() and s._guard_on_duty(w) and not s.finished,str([pulses,w.cell,s.monsters[mob],s.slug_drains]))
		key(KEY_F5);assert(Save.read_slot().state.monsters==s.monsters)
		print("M23_REAL_FIELD_REPULSION_NO_NETWORK_DRAIN ",[s.elapsed_ticks,w.cell,s.monsters[mob].cell,s.monsters[mob].sonic_retreat,s.crystals]);quit();return
	if "finish-field" in a:
		assert(w.tools.has("sonic") and s.monsters.any(func(m):return m.kind=="slug" and m.get("sonic_retreat",0.)>0.) and s._guard_on_duty(w))
		clock_until("saved short retreat naturally ends without a second pulse",func():return not s.monsters.any(func(m):return m.get("sonic_retreat",0.)>0.),15.)
		await finish_field()
		assert(s.finished and not s.failed and s.crystals>=45 and w.cell==STAND and w.tools.has("sonic"))
		print("M23_BELT_GUARD_STAYS_ON_POST_THROUGH_FINALE ",[s.crystals,s.delivered_crystals,w.cell,s.elapsed_ticks]);quit();return
	if "direct" in a:
		assert(w.tools.has("sonic") and w.state=="idle" and w.cell==STAND)
		var balance:=[s.crystals,s.ore,s.workers.size()];var t:int=s.elapsed_ticks;var fired:Array=[]
		s.sonic_repellent_activated.connect(func(c):fired.append(c));await place_at(GUARD,STAND)
		assert(w.state=="sonic_place" and w.path.is_empty() and w.target==STAND)
		clock_until("equipped worker arms at own post",func():return w.state=="sonic_arming" and w.progress>.2,5.)
		assert(fired.is_empty() and w.cell==STAND)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		clock_until("equipped worker actually activates at own post",func():return not fired.is_empty(),4.)
		assert(fired==[STAND] and balance==[s.crystals,s.ore,s.workers.size()] and w.cell==STAND and w.tools.has("sonic"))
		print("M23_DIRECT_EQUIPPED_SONIC_NO_DEPOT ",[t,s.elapsed_ticks,s.elapsed_ticks-t]);quit();return
	if "cold-arm" in a:
		assert(w.tools.has("sonic") and w.state=="sonic_arming" and w.progress>.2)
		var fired:Array=[];s.sonic_repellent_activated.connect(func(c):fired.append(c))
		clock_until("cold Continue completes once; no replay",func():return not fired.is_empty(),4.)
		for z in 100:g._process(1./30.)
		assert(fired==[STAND] and w.tools.has("sonic") and w.state=="idle" and w.cell==STAND)
		print("M23_COLD_SONIC_ARMS_EXACTLY_ONCE");quit();return
	if "stage" in a:
		assert(w.tools==["drill","pusher"] and w.state=="idle")
		await route_to(GUARD,STAND);clock_until("guard at northern field station",func():return w.state=="idle" and w.cell==STAND,45.)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers);print("M23_GUARD_POSITIONED_AT_SLUG_APPROACH ",s.elapsed_ticks);quit();return
	if "baseline" in a:
		assert(w.cell==STAND and not w.tools.has("sonic") and not s.auto_collect)
		await place_at(GUARD,STAND);assert(w.state=="sonic_fetch" and w.path.back()==s.base,str([w.state,w.path,s.message]))
		var t:int=s.elapsed_ticks;var visits:Array=[]
		var fired:=[false];s.sonic_repellent_activated.connect(func(c):if c==STAND:fired[0]=true)
		clock_until("unprepared guard returns via depot then activates at original position",func():
			if w.cell==s.base and visits.is_empty():visits.append(s.elapsed_ticks)
			return fired[0],95.)
		assert(visits.size()==1 and w.cell==STAND and w.state=="idle")
		print("M23_BASELINE_UNEQUIPPED_SONIC_VISITS_DEPOT ",[t,visits[0],s.elapsed_ticks,s.elapsed_ticks-t]);quit();return
	assert(false,"unsupported test branch");quit()
func place_at(person:int,site:Vector2i):
	key(KEY_1);await choose(person)
	input_click(g.hud._page_buttons.mine.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["sonic_repellent"][0];assert(b.is_visible_in_tree() and not b.disabled,str([b.visible,b.disabled,g.hud._slug_repellent_allowed]))
	input_click(b.get_global_rect().get_center());await process_frame;assert(g.mode=="sonic_repellent");await click_map(site)
