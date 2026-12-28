extends "res://tests/fire_water_forward_base_frontend_test.gd"
const HOME_AIR:=Vector2i(2,7)
func inspect(p:Vector2i):
	g.hud.select_mode("dig");g.world.tile_pressed.emit(p);g._process(0.);assert(g._selected_structure==p)
func switch_air(p:Vector2i):
	inspect(p);assert(g.hud._power_action.visible and not g.hud._power_action.disabled);input_click(g.hud._power_action.get_global_rect().get_center());g._process(0.)
func request_shore():
	inspect(FIELD);assert(g.hud._reinforcement_button.is_visible_in_tree() and not g.hud._reinforcement_button.disabled);input_click(g.hud._reinforcement_button.get_global_rect().get_center());g._process(0.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(18,true)
	else:g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m19")
	var note:String=preload("res://missions/fire_n_water.gd").SHORE_CREW_NOTE
	assert(g._continued_briefing(Campaign.mission("m19").briefing).contains(note)==s.resource_priority.has("shore_port_crew"))
	if "historic" in a:
		assert(s.field_stores_enabled() and s.resource_priority.get("shore_road_material",false) and not s.resource_priority.has("shore_port_crew") and not s.reinforcements_enabled and not s.oxygen_economy)
		s.request_reinforcement(s.base);assert(s.pending_reinforcement.is_empty());key(KEY_F5);assert(not Save.read_slot().state.reinforcements_enabled)
		print("M19_SHORE_CREW_HISTORIC_OK previous earned shore depot still works; no new arrivals, no retroactive per-person oxygen");quit();return
	assert(s.reinforcements_enabled and s.oxygen_economy and s.resource_priority.get("air_reference_crew")==6)
	if "fresh" in a:
		assert(s.oxygen_remaining==180. and is_equal_approx(s.oxygen_rate(),-1.) and s.active_worker_count()==6 and s.resource_priority.shore_port_crew.is_empty())
		var start:int=s.elapsed_ticks;clock_until("unchanged six-person opening without orders",func():return s.failed,280.)
		assert(s.elapsed_ticks-start==5400 and s.active_worker_count()==6 and s.rescued==0)
		print("M19_SHORE_CREW_FIXED_OPENING_OK same six without orders use 180 air in 5400 game ticks");quit();return
	assert(s.cells[GATE]=="wall" and not s.finished and s.stranded.size()==(0 if "boat" in a else 1))
	var j:int=s.workers.find_custom(func(k):return k.has("rapid_berth") or k.vehicle=="rapid_rider");assert(j>=0);var sailor:Dictionary=s.workers[j]
	if "write" in a:
		assert(sailor.state=="building_field_store");clock_until("only sailor finishes isolated tool store",func():return s.structures.has(FIELD),12.)
		var door:Vector2i=FIELD+s.structures[FIELD].field_store_front;assert(s._route(door,s.base,false)==null and sailor.cell==door)
		inspect(FIELD);assert(g.hud._reinforcement_button.visible and g.hud._reinforcement_button.disabled and g.hud._reinforcement_button.tooltip_text.contains("вход"))
		g.hud.reinforcement_requested.emit();assert(s.pending_reinforcement.is_empty() and s.active_worker_count()==6)
		g.world.miner_pressed.emit(j);g.world.ground_command.emit(SHORE);clock_until("founder moves out of landing bay",func():return sailor.cell==SHORE and sailor.state=="idle",25.)
		# The normal tutorial route built life support on the original bank.
		assert(s.structures[HOME_AIR].powered);switch_air(HOME_AIR);assert(is_equal_approx(s.oxygen_rate(),-1.))
		request_shore();g.hud.reinforcement_requested.emit();g.hud.main_reinforcement_requested.emit();assert(s.pending_reinforcement.cell==FIELD and s.active_worker_count()==6 and s.rescued==0)
		clock_until("physical field arrival pending before save",func():return s.pending_reinforcement.remaining<=.72,5.)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m19" and slot.state.pending_reinforcement.cell==FIELD and slot.state.resource_priority.shore_port_crew.is_empty())
		for issue in ["floor","markers","arrived"]:
			var broken:=slot.duplicate(true)
			match issue:
				"floor":broken.state.pending_reinforcement.cell=SHORE
				"markers":broken.state.resource_priority.erase("shore_port_crew")
				"arrived":broken.state.resource_priority.shore_port_crew=[6]
			assert(Save._prepare(broken).is_empty())
		print("M19_SHORE_CREW_PENDING_OK founder occupied then cleared only front ",door,"; no dry route, duplicate ignored, remaining=",s.pending_reinforcement.remaining," stock ",[s.crystals,s.ore]);quit();return
	var door:Vector2i=FIELD+s.structures[FIELD].field_store_front
	if "boat" in a:
		assert(sailor.ferry_passenger and s.resource_priority.shore_port_crew==[6] and s.active_worker_count()==7 and s.rescued==0)
		clock_until("actual ferry unload after new shore arrival",func():return s.water_rescued==1,45.)
		assert(s.rescued==1 and s.active_worker_count()==8 and s.resource_priority.shore_port_crew==[6] and not g.crew_service.assigned.has(7) and s.stranded.is_empty())
		assert(s._route(door,s.base,false)==null);key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers.size()==8 and slot.state.resource_priority.shore_port_crew==[6] and slot.state.water_rescued==1)
		var bad:=slot.duplicate(true);bad.state.resource_priority.shore_port_crew=[7];assert(Save._prepare(bad).is_empty())
		print("M19_SHORE_CREW_AND_FERRY_OK newcomer remains distinct from actual optional passenger; 8 total, 1 ship + 1 rescued, no walking crossing");quit();return
	if "blocked" in a:
		assert(s.pending_reinforcement.cell==FIELD and sailor.cell==SHORE and not s.structures[HOME_AIR].powered)
		g.hud.select_mode("dig");g.world.miner_pressed.emit(j);g.world.ground_command.emit(door)
		clock_until("sailor returns to only landing entrance before touchdown",func():return sailor.cell==door and sailor.state=="idle",10.)
		clock_until("queued ship waiting for shore door",func():return not s.pending_reinforcement.is_empty() and s.pending_reinforcement.remaining==0.,12.)
		assert(s.active_worker_count()==6 and s.rescued==0 and s.resource_priority.shore_port_crew.is_empty())
		var south:=Vector2i(13,11);var bill:Dictionary=s._construction_terms(south,"support_station");assert(not bill.has("error"),str(bill))
		var bank:=[s.ore,s.crystals];point(south,KEY_5)
		assert(bank==[s.ore+bill.ore,s.crystals+bill.crystals] and s._route(south,s.base,false)==null and not s.structures[HOME_AIR].powered)
		if s.resource_priority.get("field_site_supply",false):assert(s.construction_sites.get(south,{}).get("field_bill_depot")==FIELD and not s.structures.has(south))
		else:assert(s.structures.get(south,{}).get("powered",false))
		inspect(FIELD);assert(g.hud._reinforcement_label.text=="Ожидает места" and g.hud._reinforcement_button.disabled and s.active_worker_count()==6)
		key(KEY_F5);assert(Save.read_slot().state.pending_reinforcement.remaining==0.)
		print("M19_SHORE_CREW_BLOCKED_OK active transit actually blocked by entering founder; wait at zero, no alternative flank/port; paid south Support Station ",south," cost ",[bill.ore,bill.crystals]);quit();return
	if "unblock" in a:
		assert(s.pending_reinforcement.cell==FIELD and s.pending_reinforcement.remaining==0. and sailor.cell==door and s.active_worker_count()==6)
		var south:=Vector2i(13,11)
		var events:Array=[];s.reinforcement_arrived.connect(func(p,b,i):events.append([p,b,i]))
		if s.construction_sites.get(south,{}).has("field_bill"):
			assert(not s.structures.has(south) and not s.structures[HOME_AIR].powered)
			clock_until("founder moving real supply clears entrance; one recruit arrives",func():return events.size()==1,25.)
			assert(events==[[FIELD,door,6]] and s.resource_priority.shore_port_crew==[6] and s.rescued==0)
			clock_until("real crew finishes support before the recovery ferry",func():return s.structures.get(south,{}).get("powered",false) and sailor.state=="idle",45.)
			g.hud.select_mode("dig");g.world.miner_pressed.emit(j);g.world.ground_command.emit(SHORE)
		else:
			assert(s.structures[south].powered and not s.structures[HOME_AIR].powered)
			for n in 40:g._process(1./30.)
			assert(events.is_empty() and s.active_worker_count()==6 and sailor.cell==door and s.rescued==0)
			g.hud.select_mode("dig");g.world.miner_pressed.emit(j);g.world.ground_command.emit(SHORE)
			clock_until("arrival only after founder clears original chosen entrance",func():return events.size()==1,30.)
			assert(events==[[FIELD,door,6]] and s.resource_priority.shore_port_crew==[6] and s.workers[6].cell==door)
		assert(is_equal_approx(s.oxygen_rate(),.5))
		clock_until("sailor gets back to actual mooring",func():return sailor.state=="idle" and sailor.cell==SHORE,20.)
		g.world.miner_pressed.emit(j);g._process(0.);assert(not g.hud._rapid_mode_button.disabled);input_click(g.hud._rapid_mode_button.get_global_rect().get_center());assert(sailor.vehicle=="rapid_rider" and s.rapid_rider_manual(j))
		input_click(g.hud._rapid_mode_button.get_global_rect().get_center());clock_until("ferry gets optional survivor without new ship crew",func():return sailor.ferry_passenger,50.)
		assert(s.active_worker_count()==7 and s.water_rescued==0);key(KEY_F5);assert(Save.read_slot().state.workers[j].ferry_passenger)
		print("M19_SHORE_CREW_UNBLOCK_OK zero-pending survived cold wait; sole new worker at chosen entrance after founder leaves, south life support sustained seven, same paid boat physically picked up distinct passenger");quit();return
	if "win" in a:
		assert(s.resource_priority.shore_port_crew==[6] and s.active_worker_count()==7 and s.water_rescued==0 and s.rescued==0)
		assert(s._route(s.workers[6].cell,s.base,false)==null and s.structures[HOME_AIR].powered and (is_equal_approx(s.oxygen_remaining,s.oxygen_capacity) or is_equal_approx(s.oxygen_rate(),.5)),str([s.workers[6].cell,s.oxygen_remaining,s.oxygen_rate()]))
		for gate in [GATE,Vector2i(20,5)]:point(gate);clock_until("real dry gate later",func():return s.cells[gate] in ["floor","rubble"],65.)
		await collect(35);assert(s.crystals==35 and not s.failed and s.resource_priority.shore_port_crew==[6] and s.water_rescued==0 and near_end)
		print("M19_SHORE_CREW_WIN_OK two isolated banks joined later by real dig; 34 cold and actual 35/35; sole ship arrival not miscounted as a boat passenger");quit();return
	assert(s.pending_reinforcement.cell==FIELD and s.resource_priority.shore_port_crew.is_empty() and s._route(door,s.base,false)==null)
	var fog:Dictionary=s.revealed.duplicate();var stock:=[s.crystals,s.ore,s.delivered_crystals];var events:Array=[];s.reinforcement_arrived.connect(func(p,b,i):events.append([p,b,i]))
	var start:int=s.elapsed_ticks;key(KEY_SPACE);for n in 40:g._process(1./30.)
	assert(s.elapsed_ticks==start and s.active_worker_count()==6 and events.is_empty());key(KEY_SPACE)
	clock_until("actual miner appears at isolated depot door",func():return not events.is_empty(),7.)
	assert(events==[[FIELD,door,6]] and s.active_worker_count()==7 and s.resource_priority.shore_port_crew==[6] and s.workers[6].cell==door and s.stranded.size()==1 and s.rescued==0 and s.water_rescued==0)
	assert(is_equal_approx(s.oxygen_rate(),-7./6.) and fog==s.revealed and stock==[s.crystals,s.ore,s.delivered_crystals] and s._route(door,s.base,false)==null)
	inspect(FIELD);assert(g.hud._reinforcement_button.disabled);g.hud.reinforcement_requested.emit();assert(s.pending_reinforcement.is_empty())
	switch_air(HOME_AIR);assert(is_equal_approx(s.oxygen_rate(),.5))
	# Put the new miner on an actual order on this bank without a rescue credit.
	point(SEAM);clock_until("shore seam physically opened by the island crew",func():return s.cells[SEAM] in ["floor","rubble"],60.)
	clock_until("arrival or founder carries real mineral to the local door",func():return s.workers.any(func(k):return k.get("field_store_receipt")==FIELD and k.cargo=="crystal"),35.)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.resource_priority.shore_port_crew==[6] and slot.state.rescued==0 and slot.state.workers.size()==7)
	print("M19_SHORE_CREW_COLD_OK only one at actual shore ",door," after ",s.elapsed_ticks-start," elapsed game ticks incl mining; seven consume 7/6 without station, refill 1/2 with station; real mineral in flight, gate still intact");quit()
