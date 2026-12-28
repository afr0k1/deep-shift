extends "res://tests/fire_water_shore_supply_absence_frontend_test.gd"
const REPLACEMENT:=Vector2i(13,11)

func answer(b:Button):
	var d:Window=g._evacuation_dialog
	input_click(Vector2(d.position)+b.get_global_transform_with_canvas()*(b.size/2.));await process_frame;await process_frame;g._process(0.)
func inspect_native(p:Vector2i):
	await focus_point(p,KEY_1);assert(g._selected_structure==p)
func enable_hauling():
	if not g.sim.job_enabled("haul"):
		if not g.hud._job_rows["haul"][0].is_visible_in_tree():
			input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		await click_action(g.hud._job_rows["haul"][0])
	assert(g.sim.job_enabled("haul"))
	if not g.sim.auto_collect:
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		await click_action(g.hud._auto_button)
	assert(g.sim.auto_collect)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;var a:=OS.get_cmdline_user_args();var id:=founder_id()
	assert(g.current_id=="m19" and id>=0 and s.structures[HOME_AIR].powered and s.structures[FIELD].powered and s.active_worker_count()==6)
	var w:Dictionary=s.workers[id];var door:Vector2i=FIELD+s.structures[FIELD].field_store_front
	assert(door==Vector2i(12,10) and w.vehicle=="" and w.rapid_berth==WATER and w.water_paid_crystals==2 and no_land_route(w,door))
	if "complete_return" in a:
		assert(site().has("field_bill") and site().field_bill_depot==FIELD and not site().field_bill.stored_crystal and s.crystals==0 and not s.job_enabled("haul"))
		var credit:int=s.delivered_crystals;var ore_credit:int=s.expedition_ore_delivered();var bank:int=s.ore
		clock_until("all real mixed ore and raw crystal delivered to isolated station",func():return s.structures.get(SOUTH,{}).get("powered",false),95.)
		assert(s.crystals==0 and s.ore==bank and s.delivered_crystals==credit and s.expedition_ore_delivered()==ore_credit and s.building_return_value(SOUTH)==Vector2i(2,1))
		assert(no_land_route(w,door) and s.structures[HOME_AIR].powered and s.piles.get(SEAM,{}).get("crystal",0)==0)
		if w.cell==SOUTH:
			move_founder(id,SHORE);clock_until("founder vacates completed building",func():return w.cell==SHORE and w.state=="idle",40.)
		await inspect_native(SOUTH);var b:Button=g.hud._return_action
		assert(b.is_visible_in_tree() and not b.disabled,s.building_return_error(SOUTH))
		var before:=[s.ore,s.crystals,s.delivered_crystals,s.expedition_ore_delivered(),s.elapsed_ticks,s.oxygen_remaining]
		await click_action(b);assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("2 руды и 1"))
		await answer(g._evacuation_dialog.get_cancel_button())
		assert(s.structures[SOUTH].powered and not s.piles.has(SOUTH) and before==[s.ore,s.crystals,s.delivered_crystals,s.expedition_ore_delivered(),s.elapsed_ticks,s.oxygen_remaining])
		await click_action(b);await answer(g._evacuation_dialog.get_ok_button())
		assert(not s.structures.has(SOUTH) and s.piles[SOUTH]=={"ore":2,"crystal":1,"return_crystal":1} and no_land_route(w,door))
		assert(s.structures[HOME_AIR].powered and before==[s.ore,s.crystals,s.delivered_crystals,s.expedition_ore_delivered(),s.elapsed_ticks,s.oxygen_remaining])
		key(KEY_F5);assert(Save.read_slot().state.piles[SOUTH].return_crystal==1)
		print("M19_MIXED_SHORE_RETURN_GROUND_F5 bank=",Vector2i(s.ore,s.crystals)," credit=",Vector2i(s.expedition_ore_delivered(),s.delivered_crystals)," hull=",WATER," t=",s.elapsed_ticks);quit();return
	if "receipt" in a:
		assert(not s.structures.has(SOUTH) and s.piles[SOUTH]=={"ore":2,"crystal":1,"return_crystal":1} and not s.job_enabled("haul") and s.crystals==0)
		var credit:int=s.delivered_crystals;var ore_credit:int=s.expedition_ore_delivered();var bank:int=s.ore
		var receipts:Array=[];var watch:=func(c,p):if c in ["pickup_crystal","deposit_crystal","store_crystal_seat"]:receipts.append([c,p])
		s.resource_handled.connect(watch)
		assert(s.piles.keys().all(func(p):return p==SOUTH or s.piles[p].ore+s.piles[p].crystal==0),str(s.piles))
		await enable_hauling()
		clock_until("landed founder picks actual returned crystal without new stock",func():return w.get("refund_crystals",0)==1,40.)
		assert(s.crystals==0 and s.delivered_crystals==credit and s.expedition_ore_delivered()==ore_credit and w.cargo=="crystal" and w.cell==SOUTH and w.field_store_receipt==FIELD and no_land_route(w,door))
		key(KEY_F5);assert(Save.read_slot().state.workers[id].refund_crystals==1 and Save.read_slot().state.workers[id].field_store_receipt==FIELD)
		s.resource_handled.disconnect(watch)
		print("M19_SHORE_RETURN_CARRIER_F5 holder=",id," cargo=",w.cargo," position=",w.pos," door=",door," receipts=",receipts," t=",s.elapsed_ticks);quit();return
	if "reinvest" in a:
		assert(w.get("refund_crystals",0)==1 and w.cargo=="crystal" and w.field_store_receipt==FIELD and s.crystals==0)
		var credit:int=s.delivered_crystals;var ore_credit:int=s.expedition_ore_delivered();var bank:int=s.ore;var remaining_ore:int=s.piles.get(SOUTH,{}).get("ore",0);var receipts:Array=[]
		var watch:=func(c,p):if c in ["deposit_crystal","store_crystal_seat"]:receipts.append([c,p])
		s.resource_handled.connect(watch)
		clock_until("local cold delivery credits actual shared bank via isolated door",func():return s.crystals==1,40.)
		assert(w.cell==door and w.cargo=="" and w.get("refund_crystals",0)==0 and s.delivered_crystals==credit and no_land_route(w,door) and receipts.size()==1 and receipts[0][1]==FIELD)
		clock_until("all remaining returned ore units physically delivered",func():return s.ore==bank+remaining_ore and not s.piles.has(SOUTH) and w.state=="idle",55.)
		assert(s.delivered_crystals==credit and s.expedition_ore_delivered()==ore_credit and s.crystals==1 and not s.piles.has(SOUTH) and no_land_route(w,door))
		s.resource_handled.disconnect(watch)
		var before:=Vector2i(s.ore,s.crystals);assert(before.x>=2 and before.y==1)
		await focus_point(REPLACEMENT,KEY_5);var q:Dictionary=s.construction_sites.get(REPLACEMENT,{})
		assert(q.has("field_bill") and q.field_bill_depot==FIELD and q.field_bill.bank==Vector2i(2,1) and q.field_bill.ground.is_empty() and Vector2i(s.ore,s.crystals)==before-Vector2i(2,1),str([q,s.message,before,Vector2i(s.ore,s.crystals)]))
		clock_until("reclaimed funds physically taken to replacement station",func():return w.state=="supply_deliver" and w.supply_site==REPLACEMENT,35.)
		assert(w.field_bill_source==door and w.water_paid_crystals==2 and no_land_route(w,door))
		key(KEY_F5);assert(Save.read_slot().state.workers[id].supply_site==REPLACEMENT)
		print("M19_MIXED_LOCAL_REFUND_REINVEST_F5 old=",before," receipt=",receipts," credit=",Vector2i(ore_credit,credit)," replacement=",REPLACEMENT," t=",s.elapsed_ticks);quit();return
	assert("win" in a and w.supply_site==REPLACEMENT and w.water_paid_crystals==2 and not s.structures.has(SOUTH))
	var credit:int=s.delivered_crystals;var ore_credit:int=s.expedition_ore_delivered()
	clock_until("replacement completed by same physical founder",func():return s.structures.get(REPLACEMENT,{}).get("powered",false),95.)
	assert(s.structures[HOME_AIR].powered and s.building_return_value(REPLACEMENT)==Vector2i(2,1) and s.delivered_crystals==credit and s.expedition_ore_delivered()==ore_credit and s.crystals==0 and no_land_route(w,door) and w.rapid_berth==WATER)
	for target in [GATE,EAST_GATE]:
		await focus_point(target,KEY_1);clock_until("late actual dry crossing "+str(target),func():return s.cells[target] in ["floor","rubble"],90.)
	await collect(35)
	assert(s.finished and not s.failed and s.crystals==35 and s.active_worker_count()==6 and s.water_rescued==0 and w.water_paid_crystals==2 and s.structures[REPLACEMENT].powered and s.structures[HOME_AIR].powered)
	print("M19_MIXED_SHORE_RETURN_REAL_35_WIN bank=",s.crystals," mined=",s.delivered_crystals," ore_mined=",s.expedition_ore_delivered()," paid_hull=",w.water_paid_crystals," t=",s.elapsed_ticks);quit()
