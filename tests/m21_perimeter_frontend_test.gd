extends "res://tests/m09_powered_ice_field_frontend_test.gd"

const CLINIC21:=Vector2i(1,8)
const PAD21:=Vector2i(1,9)
const NETWORK21:=Vector2i(2,8)
const GAP21:=Vector2i(2,7)
const POWER21:=Vector2i(1,7)
const FENCE21:=Vector2i(3,7)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(20,true)
	else:
		var old:=Save.read_slot()
		input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
		assert(g.sim.workers==old.state.workers and g.sim.monsters==old.state.monsters and g.sim.structures==old.state.structures and g.sim.elapsed_ticks==old.state.elapsed_ticks)
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m21" and s.oxygen_capacity==80. and s.active_worker_count()==7 and not s.finished and not s.failed and s.stored_crystal_goal)
	assert(not s.defense_alert_enabled)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Защитите подход к базе")==s.resource_priority.has("fence_spans"));key(KEY_F4)
	if "fresh" in a:
		assert(s.cells[NETWORK21]=="rubble" and s.rubble_depth[NETWORK21]==2 and not s.structures[CLINIC21].powered)
		await site09(NETWORK21,KEY_1)
		clock_until("same real shovel order clears two layers",func():return s.cells[NETWORK21]=="floor",34.)
		var blocked:int=s.workers.find_custom(func(w):return w.cell==NETWORK21)
		if blocked>=0:await route_to(blocked,Vector2i(1,10));clock_until("real worker clears broken network",func():return s.workers[blocked].state=="idle",15.)
		await site09(NETWORK21,KEY_2);assert(s.roads[NETWORK21] and s.structures[POWER21].powered and s.structures[CLINIC21].powered and s.structures[PAD21].powered and s.oxygen_rate()>0.)
		var occupant:int=s.workers.find_custom(func(w):return w.cell==FENCE21)
		if occupant>=0:
			await route_to(occupant,Vector2i(6,7));clock_until("worker physically vacates fence site",func():return s.workers[occupant].state=="idle" and s.workers[occupant].cell==Vector2i(6,7),18.)
		assert(s.cells[GAP21]=="floor" and s.cells[FENCE21]=="floor" and s.revealed.has(FENCE21) and not s.structures.has(FENCE21) and not s.structures.has(GAP21))
		print("M21_FENCE_BEFORE_REAL_ORDER t=",s.elapsed_ticks," bank=",s.crystals," ore=",s.ore," monster=",s.monsters[0]," path=",s.monsters[0].get("next",s.NONE)," workers=",s.workers.map(func(w):return [w.cell,w.state]))
		var bank:int=s.ore;await site09(FENCE21,KEY_F)
		assert(s.ore==bank-2)
		if s.resource_priority.has("fence_spans"):
			assert(s.resource_priority.has("field_fence_kit") and s.construction_sites[FENCE21].portable_fence and not s.structures.has(FENCE21))
			clock_until("worker physically fetches the paid fence section",func():return s.workers.any(func(w):return w.cargo=="fence_kit" and w.pos!=Vector2(w.cell)),15.)
			assert(not s.structures.has(FENCE21) and s.fence_gap_endpoints(GAP21,Vector2i.RIGHT).is_empty() and g.world._fence_spans.is_empty())
			var slot:Dictionary=save21()
			for flag in ["field_fence_kit","fence_spans"]:
				var malformed:=slot.duplicate(true);malformed.state.resource_priority.erase(flag);assert(Save._prepare(malformed).is_empty(),flag)
			print("M21_PORTABLE_PERIMETER_KIT_F5 t=",s.elapsed_ticks," ore=",s.ore," porter=",s.workers.find_custom(func(w):return w.cargo=="fence_kit")," in motion=",s.workers.filter(func(w):return w.cargo=="fence_kit").map(func(w):return w.pos));quit();return
		assert(s.structures[FENCE21].powered and not s.construction_sites.has(FENCE21) and s.fence_gap_endpoints(GAP21,Vector2i.RIGHT).is_empty())
		save21()
		print("M21_OLD_PERIMETER_IMMEDIATE_POST_F5 t=",s.elapsed_ticks," ore=",s.ore," crystal stock=",s.crystals);quit();return
	if "kit" in a or "cancel" in a:
		assert(s.ore==10 and s.crystals==6 and s.construction_sites[FENCE21].portable_fence and not s.structures.has(FENCE21) and s.workers.any(func(w):return w.cargo=="fence_kit"))
		if "cancel" in a:
			await site09(FENCE21,KEY_F);steps(150)
			assert(s.ore==12 and s.crystals==6 and not s.construction_sites.has(FENCE21) and not s.structures.has(FENCE21) and g.world._fence_spans.is_empty() and not s.workers.any(func(w):return w.cargo=="fence_kit"))
			print("M21_PERIMETER_CANCEL_PHYSICAL_SECTION_OK t=",s.elapsed_ticks);quit();return
		clock_until("actual fence construction completed",func():return s.structures.get(FENCE21,{}).get("powered",false),30.)
		assert(s.fence_gap_endpoints(GAP21,Vector2i.RIGHT)==[FENCE21,POWER21] and not s.structures.has(GAP21) and g.world._fence_spans.size()==1)
		var installer:int=s.workers.find_custom(func(w):return w.cell==FENCE21)
		if installer>=0:
			await route_to(installer,Vector2i(6,7));clock_until("installer actually leaves post",func():return s.workers[installer].state=="idle",18.)
		clock_until("actual ice monster approaches repaired HQ field gap",func():return s.monsters[0].state=="roaming" and s.monsters[0].cell==Vector2i(2,6) and s.monsters[0].next==GAP21,45.)
		assert(s.structures[CLINIC21].powered and s.structures[FENCE21].powered and s.crystals==6 and not s.monsters[0].repelled and s.monsters_repelled==0)
		save21();print("M21_REAL_ICE_APPROACH_F5 t=",s.elapsed_ticks," position=",s.monsters[0].pos," gap=",GAP21);quit();return
	if "win" in a:
		assert(s.monsters[0].state=="retreating" and s.monsters[0].repelled and s.monsters_repelled==0 and s.structures[FENCE21].powered and s.crystals==6)
		s.creature_audio_event.connect(heard)
		clock_until("ice returns to its den before repulsion credit",func():return s.monsters_repelled==1,45.)
		assert(s.monsters[0].state=="gone" and s.monsters[0].cell==s.monsters[0].den and s.crystals==6 and zaps.is_empty() and bites.is_empty() and s.structures[CLINIC21].powered)
		for p in [Vector2i(10,6),Vector2i(21,3)]:
			await site09(p,KEY_1);clock_until("natural gallery opening "+str(p),func():return s.cells[p] in ["floor","rubble"],90.)
		for wave in 160:
			if s.finished or s.failed:break
			var options:Array[Vector2i]=[]
			for p:Vector2i in s.revealed:
				if s.cells[p]=="crystal" and not s.queued.has(p) and s._route(s.base,p,true)!=null:options.append(p)
			options.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
			for p:Vector2i in options.slice(0,maxi(0,8-s.queued.size())):await site09(p,KEY_1)
			steps(150)
		assert(s.finished and not s.failed and s.crystals==40 and s.delivered_crystals==34 and s.active_worker_count()==7 and s.oxygen_remaining==80. and s.structures[CLINIC21].powered and s.structures[FENCE21].powered and s.monsters_repelled==1)
		print("M21_PERIMETER_GENUINE_WIN_OK stock=",s.crystals," mined=",s.delivered_crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	if "dark" in a or "protected" in a:
		assert(s.monsters[0].state=="roaming" and s.monsters[0].cell==Vector2i(2,6) and s.monsters[0].next==GAP21 and s.fence_gap_endpoints(GAP21,Vector2i.RIGHT)==[FENCE21,POWER21])
		if "dark" in a:
			await site09(FENCE21,KEY_1);var b:Button=g.hud._power_action
			assert(b.is_visible_in_tree() and not b.disabled);input_click(b.get_global_rect().get_center());g._process(0.)
			assert(not s.structures[FENCE21].powered and s.structures[POWER21].powered and s.structures[CLINIC21].powered and s.fence_gap_endpoints(GAP21,Vector2i.RIGHT).is_empty())
			# Continue to the same actual bite assertion below.
		else:
			s.creature_audio_event.connect(heard)
			clock_until("ice contacts energized field midpoint",func():return not zaps.is_empty(),15.)
			assert(zaps.size()==1 and zaps[0][1]==GAP21 and bites.is_empty() and s.monsters[0].cell==GAP21 and s.monsters[0].repelled and s.monsters_repelled==0 and s.crystals==6 and not s.finished and s.structures[CLINIC21].powered)
			save21();print("M21_LIVE_GAP_REPELLED_OK real gap=",zaps," protected stock=",s.crystals);quit();return
	else:
		assert("legacy" in a and s.structures[FENCE21].powered and not s.resource_priority.has("fence_spans"))
	s.creature_audio_event.connect(heard)
	var initial:int=s.crystals;var path:Array[Vector2i]=[];var entered:=false
	for k in 2500:
		steps(1)
		var m:Dictionary=s.monsters[0]
		if path.is_empty() or path.back()!=m.cell:path.append(m.cell)
		if m.cell==GAP21:entered=true
		if s.crystals<initial or not zaps.is_empty() or s.failed or m.state=="gone":break
	print("M21_ICE_UNPROTECTED_PERIMETER_PATH ",a," ",path," crossed=",entered," stock=",initial,"->",s.crystals," bite=",bites," zaps=",zaps," mon=",s.monsters[0])
	assert(entered and s.crystals==initial-1 and s.monsters[0].cell==POWER21 and zaps.is_empty() and bites.size()==1 and bites[0][1]==POWER21 and not s.failed)
	quit()

func save21()->Dictionary:
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.mission_id=="m21" and slot.state.elapsed_ticks==g.sim.elapsed_ticks and slot.state.workers==g.sim.workers and slot.state.monsters==g.sim.monsters and slot.state.structures==g.sim.structures and slot.state.ore==g.sim.ore and slot.state.crystals==g.sim.crystals)
	return slot
