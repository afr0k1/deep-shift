extends "res://tests/m09_independent_freight_frontend_test.gd"

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	assert(not g.menu._continue_button.disabled);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m09" and s.resource_priority.get("frozen_digger_partner",false) and s.active_worker_count()==3 and not s.finished and not s.recovered_vehicle)
	if "receipt" in a:
		assert(s.crystals==1 and s.delivered_crystals==3 and s.parked_vehicles.is_empty() and not s.auto_collect)
		await auto(true);clock_until("worker physically banks returned chassis crystal",func():return s.crystals==2,45.)
		assert(s.delivered_crystals==3 and s.parked_vehicles.is_empty() and not s.finished)
		print("M09_REFUND_REACHES_BANK_NOT_MINING ",[s.crystals,s.delivered_crystals,s.elapsed_ticks]);quit();return
	if "return" in a:
		var p:=hull("small_digger");assert(p!=s.NONE and s.crystals==1 and s.workers.all(func(w):return w.vehicle==""))
		var clicked:=false
		for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
			g.world.focus_cell(p,8.,yaw);g.world.render(s,0.)
			if select_empty(p):clicked=true;break
		assert(clicked);await process_frame;g._process(0.)
		var b:Button=g.hud._return_action;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		if g._evacuation_dialog!=null and g._evacuation_dialog.visible:
			var d:ConfirmationDialog=g._evacuation_dialog;var ok:=d.get_ok_button()
			input_click(Vector2(d.position)+ok.get_global_transform_with_canvas()*(ok.size/2.));await process_frame;await process_frame
		assert(s.parked_vehicles.is_empty() and s.crystals==1 and s.piles[p].get("return_crystal",0)==1 and s.delivered_crystals==3,str([s.parked_vehicles,s.piles,s.message]))
		key(KEY_F5);assert(Save.read_slot().state.piles==s.piles)
		print("M09_EMPTY_DIGGER_COLD_RETURN floor=",p," no score / stock until delivery");quit();return
	assert(s.crystals==2 and s.delivered_crystals==3 and not s.auto_collect and s.structures[BAY].powered and s.structures[LIFE].powered and s.structures[PWR].powered and s.parked_vehicles.is_empty())
	key(KEY_F4);assert(g.pause_menu._brief_text.text.contains("Small Digger за 1 кристалл"));key(KEY_F4)
	if "dark" in a:
		await point_lake(LIFE,KEY_1);var sw:Button=g.hud._power_action;assert(sw.is_visible_in_tree() and not sw.disabled)
		input_click(sw.get_global_rect().get_center());await process_frame;assert(not s.structures[LIFE].powered and s.oxygen_rate()<0.)
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	assert(not g.hud._tools.vehicle_empty_scout[0].is_visible_in_tree() and not g.hud._tools.vehicle_empty_dozer[0].is_visible_in_tree())
	var buy:Button=g.hud._tools.vehicle_empty_digger[0];assert(buy.is_visible_in_tree() and not buy.disabled)
	input_click(buy.get_global_rect().get_center());await process_frame;assert(g.mode=="vehicle_empty_digger");await point_preserving_mode(BAY)
	if "dark" in a:
		assert(s.crystals==2 and s.parked_vehicles.is_empty() and not s.finished,str([s.crystals,s.message]));print("M09_DIGGER_NO_AIR_STATION_NO_CHARGE");quit();return
	var p:=hull("small_digger");assert(p!=s.NONE and s.crystals==1 and s.parked_vehicles[p].vehicle_paid_crystals==1 and s.workers.all(func(w):return w.vehicle==""))
	await ship_ice();assert(s.crystals==1 and s.parked_vehicles.size()==1 and s.delivered_crystals==3)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.parked_vehicles==s.parked_vehicles)
	for issue in ["cost","no_pair","no_truck","marker","hull"]:
		var bad:Dictionary=slot.duplicate(true)
		match issue:
			"cost":bad.state.parked_vehicles[p].vehicle_paid_crystals=2
			"no_pair":bad.state.resource_priority.erase("frozen_digger_partner")
			"no_truck":bad.state.resource_priority.erase("frozen_truck_fleet")
			"marker":bad.state.resource_priority["frozen_digger_partner"]=1
			"hull":bad.state.parked_vehicles[p].kind="hover_scout"
		assert(Save._prepare(bad).is_empty(),issue)
	print("M09_DIGGER_FIRST_PAID_ONE_TRUCK_SHORT ",[s.crystals,p,s.delivered_crystals,s.elapsed_ticks]);quit()
