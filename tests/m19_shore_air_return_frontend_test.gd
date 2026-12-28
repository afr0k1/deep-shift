extends "res://tests/fire_water_shore_supply_frontend_test.gd"
const SECOND_SOUTH:=Vector2i(14,11)
const NEW_PLANT:=Vector2i(2,8)
const OLD_PAD:=Vector2i(4,7)
func tile(p:Vector2i,k:=KEY_1):
	key(k)
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(p)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):input_click(at);g._process(0.);return
	assert(false,str([p,g.mode]))
func look(p:Vector2i):
	tile(p);await process_frame;g._process(0.);assert(g._selected_structure==p,str([p,g._selected_structure]))
func auto(v:bool):
	if g.sim.auto_collect==v:return
	if not g.hud._auto_button.is_visible_in_tree():await click_action(g.hud._job_disclosure)
	await click_action(g.hud._auto_button);assert(g.sim.auto_collect==v)
func answer(b:Button):
	var dialog:Window=g._evacuation_dialog
	input_click(Vector2(dialog.position)+b.get_global_transform_with_canvas()*(b.size/2.));await process_frame;await process_frame;g._process(0.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var a:=OS.get_cmdline_user_args();var s=g.sim
	assert(g.current_id=="m19" and s.structures[FIELD].powered and s.structures.has(SOUTH) and s.active_worker_count()==7 and s.water_rescued==0)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("вернуть старую станцию")==("old" not in a));key(KEY_F4)
	if "last" in a:
		assert(s.crystals==34 and not s.finished and s.structures[SECOND_SOUTH].powered and not s.structures.has(HOME_AIR))
		clock_until("new process, next genuine delivery after 34",func():return s.finished,90.)
		assert(not s.failed and s.crystals==35 and g.hud._victory.visible and s.active_worker_count()==7 and s.water_rescued==0)
		print("M19_TWO_AIR_COLD_34_TO_35 actual last receipt; air=",s.oxygen_remaining," mining=",s.delivered_crystals," t=",s.elapsed_ticks);quit();return
	var door:Vector2i=FIELD+s.structures[FIELD].field_store_front;assert(no_land_route(s.workers[founder_id()],door))
	if "old" in a:
		assert(s.crystals==0 and s.ore==5 and not s.structures[HOME_AIR].powered and s.structures[SOUTH].powered)
		for p in [HOME_AIR,SOUTH]:
			assert(s.building_return_value(p)==Vector2i.ZERO);await look(p);assert(not g.hud._return_action.is_visible_in_tree())
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("paid_air_salvage"))
		print("M19_HISTORIC_TWO_BANKS_NO_INVENTED_RECEIPTS t=",s.elapsed_ticks," crew=",s.active_worker_count());quit();return
	assert(s.resource_priority.get("paid_air_salvage")==true)
	if "remove" in a:
		assert(s.crystals==0 and s.ore==5 and s.structures[SOUTH].powered and not s.structures[HOME_AIR].powered)
		assert(s.building_return_value(HOME_AIR)==Vector2i(2,1) and s.building_return_value(SOUTH)==Vector2i(2,1))
		assert(s.building_return_value(DOCK)==(Vector2i(8,1) if s.resource_priority.has("shore_dock_return") else Vector2i.ZERO))
		for p in [NEW_PLANT,OLD_PAD,FIELD]:
			assert(s.building_return_value(p)==Vector2i.ZERO)
		var prev:=Save.read_slot()
		for issue in ["invented","double","wrong_mission","missing","false"]:
			var edit:=prev.duplicate(true);var q:Dictionary=edit.state
			match issue:
				"invented":q.structures[NEW_PLANT].building_paid=Vector2i(2,1)
				"double":q.structures[SOUTH].building_paid=Vector2i(4,2)
				"wrong_mission":edit.mission_id="m21"
				"missing":q.resource_priority.erase("paid_air_salvage")
				"false":q.resource_priority.paid_air_salvage=false
			assert(Save._prepare(edit).is_empty(),issue)
		tile(SECOND_SOUTH,KEY_5);assert(not s.construction_sites.has(SECOND_SOUTH) and not s.structures.has(SECOND_SOUTH) and s.crystals==0 and s.ore==5,str([s.message,s.construction_sites]))
		await auto(false);await look(HOME_AIR);await click_action(g.hud._power_action);assert(s.structures[HOME_AIR].powered)
		await look(HOME_AIR);var b:Button=g.hud._return_action;assert(b.is_visible_in_tree() and not b.disabled,str([b.visible,b.disabled,s.building_return_error(HOME_AIR)]))
		var before:=[s.crystals,s.ore,s.delivered_crystals,s.elapsed_ticks,s.oxygen_remaining]
		await click_action(b);assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("7"));await answer(g._evacuation_dialog.get_cancel_button())
		assert(s.structures[HOME_AIR].powered and not s.piles.has(HOME_AIR) and before==[s.crystals,s.ore,s.delivered_crystals,s.elapsed_ticks,s.oxygen_remaining])
		await click_action(b);await answer(g._evacuation_dialog.get_ok_button())
		assert(not s.structures.has(HOME_AIR) and s.structures[SOUTH].powered and s.piles[HOME_AIR]=={"ore":2,"crystal":1,"return_crystal":1})
		assert(before==[s.crystals,s.ore,s.delivered_crystals,s.elapsed_ticks,s.oxygen_remaining] and s.reinforcement_capacity()==10 and no_land_route(s.workers[founder_id()],door))
		key(KEY_F5);assert(Save.read_slot().state.piles[HOME_AIR].return_crystal==1);print("M19_NORTHERN_STATION_RETURN_F5 ground 2+1; bank=",Vector2i(s.ore,s.crystals)," south still powered, crew=7 t=",s.elapsed_ticks);quit();return
	if "pickup" in a:
		assert(s.crystals==0 and s.piles[HOME_AIR].return_crystal==1 and not s.auto_collect)
		await auto(true);clock_until("a real home-side worker picks the returned crystal",func():return s.workers.any(func(w):return w.get("refund_crystals",0)==1),60.)
		var i:int=s.workers.find_custom(func(w):return w.get("refund_crystals",0)==1)
		assert(s.crystals==0 and not [founder_id(),6].has(i) and s.workers[i].cargo=="crystal" and not s.workers[i].has("field_store_receipt"))
		key(KEY_F5);assert(Save.read_slot().state.workers[i].refund_crystals==1);print("M19_NORTH_REFUND_HAUL_NOT_BANKED worker=",i," t=",s.elapsed_ticks);quit();return
	if "reinvest" in a:
		assert(s.crystals==1 and s.ore==7 and not s.structures.has(HOME_AIR) and s.structures[SOUTH].powered)
		var count:int=s.delivered_crystals;tile(SECOND_SOUTH,KEY_5);var site2:Dictionary=s.construction_sites.get(SECOND_SOUTH,{})
		assert(site2.has("field_bill") and site2.field_bill_depot==FIELD and site2.field_bill.bank==Vector2i(2,1) and site2.field_bill.ground.is_empty() and s.crystals==0 and s.ore==5,str([site2,s.message]))
		clock_until("the ship arrival or founder personally carries reclaimed stock from the isolated store",func():return s.workers.any(func(w):return w.state=="supply_deliver" and w.target==SECOND_SOUTH and w.cargo=="ore"),60.)
		var i:int=s.workers.find_custom(func(w):return w.state=="supply_deliver" and w.target==SECOND_SOUTH)
		assert(i in [founder_id(),6] and s.workers[i].field_bill_source==door and no_land_route(s.workers[i],door) and s.delivered_crystals==count)
		key(KEY_F5);assert(Save.read_slot().state.workers[i].supply_site==SECOND_SOUTH)
		print("M19_REFUNDED_NORTHERN_STOCK_SOUTH_DELIVERY_F5 who=",i," bill=",site2.field_bill," t=",s.elapsed_ticks);quit();return
	if "complete" in a:
		var old:int=s.delivered_crystals;var loads:Array=[]
		s.construction_audio_event.connect(func(c,p):if p==SECOND_SOUTH:loads.append(c))
		clock_until("all three real loads finish second south station",func():return s.structures.get(SECOND_SOUTH,{}).get("powered",false),60.)
		assert(loads.count("construction_crystal")==1 and loads.count("construction_complete")==1 and s.ore==5 and s.crystals==0 and s.delivered_crystals==old)
		assert(s.building_return_value(SECOND_SOUTH)==Vector2i(2,1) and s.structures[SOUTH].powered and not s.structures.has(HOME_AIR) and s.reinforcement_capacity()==20 and s.active_worker_count()==7 and no_land_route(s.workers[6],door))
		for target in [GATE,EAST_GATE]:
			tile(target);clock_until("open real dry gate only after return and reinvestment",func():return s.cells[target] in ["floor","rubble"],90.)
		await collect(35)
		assert(s.finished and not s.failed and s.crystals==35 and s.water_rescued==0 and s.active_worker_count()==7 and s.structures[SECOND_SOUTH].powered and s.structures[SOUTH].powered)
		print("M19_TWO_AIR_ON_NEW_BANK_35 completed seven, no passenger, 34 menu Continue ->35; mining=",s.delivered_crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks," loads=",loads);quit();return
	assert("bank" in a)
	var old:int=s.delivered_crystals;var evidence:Array=[]
	s.resource_handled.connect(func(c,p):if c in ["deposit_crystal","store_crystal_seat"]:evidence.append([c,p]))
	clock_until("receipt at old home bank, not new mining or rescued passenger",func():return s.crystals==1,60.)
	clock_until("both returned ore physically collected",func():return s.ore==7,60.)
	assert(evidence.size()==1 and evidence[0][1]==s.base and s.delivered_crystals==old and not s.piles.has(HOME_AIR))
	print("M19_TRUE_REFUND_SHARED_BANK ",evidence," cash=",Vector2i(s.ore,s.crystals)," candidates=",s.revealed.keys().filter(func(p):return p.x>10 and not s._construction_terms(p,"support_station").has("error")))
	key(KEY_F5);assert(Save.read_slot().state.crystals==1);quit()
