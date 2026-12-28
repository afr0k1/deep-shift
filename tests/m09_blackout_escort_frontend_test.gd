extends "res://tests/m09_ice_digger_partner_frontend_test.gd"
# Start from the parallel opening's genuine native receipt F5. No material,
# actors, clocks, or map state are injected. Both crews learn while powered.
const SOUTH:=Vector2i(11,13)
const SOUTH_GATE:=Vector2i(8,13)
func dark_check():
	var s=g.sim
	assert(s.crystals==0 and s.structures[s.base].powered and not s.structures[PWR].powered and not s.structures[LIFE].powered and not s.structures[BAY].powered and s.oxygen_rate()==-1. and not s.failed)
func save_escort():
	key(KEY_F5);var slot:=Save.read_slot();var s=g.sim
	assert(slot.mission_id=="m09" and slot.state.elapsed_ticks==s.elapsed_ticks and slot.state.workers==s.workers and slot.state.structures==s.structures and slot.state.crystals==s.crystals)
func train_one():
	var s=g.sim;var chosen:=-1
	for i in s.workers.size():
		if s.personal_course_options(i,true).get("driver",{}).get("status","")!="ready":continue
		g.world.focus_cell(s.workers[i].cell,8.,-.7);g.world.render(s,0.)
		if click_worker_pixel(i):chosen=i;break
	assert(chosen>=0 and g._selected_miner==chosen)
	input_click(g.hud._course_action.get_global_rect().get_center());await process_frame;g._process(0.)
	var b:Button=g.hud._course_keys.driver;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(s.workers[chosen].state=="training_driver" and not s.workers[chosen].get("driver",false))
	clock_until("actual selected student graduates before purchase",func():return s.workers[chosen].get("driver",false) and s.workers[chosen].state=="idle",40.)
	assert(s.workers[chosen].get("driver",false) and s.workers[chosen].state=="idle")
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args();var old:=Save.read_slot()
	g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m09" and s.resource_priority.get("frozen_grid_reserve",false) and s.workers==old.state.workers and s.elapsed_ticks==old.state.elapsed_ticks and not s.finished and not s.failed,str([g.current_id,s.resource_priority,s.workers==old.state.workers,s.elapsed_ticks,old.state.elapsed_ticks,s.finished,s.failed]))
	if "fund" in a:
		assert(s.crystals==1 and s.delivered_crystals==1 and s.structures[LIFE].powered and s.oxygen_remaining==100.)
		await auto(true)
		await point_lake(Vector2i(6,10),KEY_1);clock_until("physically fund compact pad ore",func():return s.ore>=2,75.)
		await point_lake(Vector2i(14,4),KEY_1);clock_until("second northern real receipt",func():return s.crystals==2,120.)
		await open_face(Vector2i(17,3));await point_lake(Vector2i(18,5),KEY_1)
		clock_until("third northern real receipt",func():return s.crystals==3,120.)
		await point_lake(BAY,KEY_4);clock_until("paid pad commissioned",func():return s.structures.get(BAY,{}).get("powered",false),95.)
		assert(s.delivered_crystals==3 and s.crystals==2 and s.oxygen_remaining==100. and s.cells[SOUTH]=="crystal")
		await auto(false);await train_one()
		assert(s.workers.filter(func(w):return w.get("driver",false)).size()==1 and s.crystals==2)
		save_escort();print("M09_GRID_ESCORT_FUNDED_TRAINED ",[s.elapsed_ticks,s.crystals,s.delivered_crystals,s.oxygen_remaining,s.workers.map(func(w):return [w.cell,w.get("driver",false)])]);quit();return
	if "truck" in a:
		assert(s.crystals==2 and s.structures[LIFE].powered and s.parked_vehicles.is_empty())
		await ship_ice();dark_check();var p:=hull("small_truck")
		assert(s.parked_vehicles[p].vehicle_paid_crystals==2 and s.delivered_crystals==3)
		await crew("small_truck");clock_until("previously qualified driver boards in blackout",func():return ix("small_truck")>=0,35.)
		var t:=ix("small_truck");dark_check();assert(s.workers[t].driver and s.workers[t].vehicle_paid_crystals==2)
		await open_face(SOUTH_GATE);await drive(t,Vector2i(11,12));await point_lake(SOUTH,KEY_1)
		clock_until("foot worker extracts original southern crystal in blackout",func():return s.piles.get(SOUTH,{}).get("crystal",0)==1,45.)
		await drive(t,SOUTH)
		clock_until("monster watches original southern loose crystal",func():return s.ice_watches_crystal(SOUTH) or not s.piles.has(SOUTH),55.)
		assert(s.ice_watches_crystal(SOUTH) and s.piles[SOUTH].crystal==1);dark_check()
		await auto(true);clock_until("paid Truck picks watched original material",func():return s.workers[t].cargo_units==["crystal"],4.)
		dark_check();assert(s.delivered_crystals==3);save_escort()
		print("M09_GRID_ESCORT_DARK_LOADED_TRUCK_F5 ",[s.elapsed_ticks,s.oxygen_remaining,t,s.workers[t].cell,s.workers[t].cargo_units]);quit();return
	if "receipt" in a:
		var t:=ix("small_truck");dark_check();assert(t>=0 and s.workers[t].cargo_units==["crystal"] and s.delivered_crystals==3)
		var receipts:Array=[];var receipt_watch:=func(i,units,_seconds):receipts.append([s.elapsed_ticks,i,units.duplicate()])
		s.truck_unloaded.connect(receipt_watch)
		for step in 3000:
			if s.crystals==1 or s.failed:break
			dark_check();g._process(1./30.);frame+=1
		assert(not s.failed and s.delivered_crystals==4 and s.crystals==1 and s.workers[t].cargo_units.is_empty() and s.structures[LIFE].powered and s.structures[BAY].powered and receipts.size()==1 and receipts[0][1]==t and receipts[0][2]==["crystal"])
		s.truck_unloaded.disconnect(receipt_watch)
		var air:float=s.oxygen_remaining
		await auto(false);await train_one();assert(s.oxygen_remaining>air and s.crystals==1 and s.structures[LIFE].powered);save_escort();print("M09_GRID_ESCORT_RECEIPT_REPOWERS ",[receipts,air,s.oxygen_remaining,s.elapsed_ticks]);quit();return
	if "digger" in a:
		assert(s.crystals==1 and s.delivered_crystals==4 and s.oxygen_remaining>49. and ix("small_truck")>=0)
		await order_digger();dark_check();assert(s.parked_vehicles[hull("small_digger")].vehicle_paid_crystals==1)
		await crew("small_digger");clock_until("second previously qualified physical driver boards in blackout",func():return ix("small_digger")>=0,35.)
		var d:=ix("small_digger");assert(d!=ix("small_truck") and s.workers[d].driver);dark_check()
		await drive(d,MINE_FACE);face(d,Vector2i.RIGHT);key(KEY_UP)
		clock_until("Digger physically drills the actual recovery gate in blackout",func():return s.workers[d].state=="digging" and s.workers[d].target==PASS and s.workers[d].progress>.2,30.)
		dark_check();save_escort();print("M09_GRID_ESCORT_TWO_DRIVERS_DARK_CUT_F5 ",[s.elapsed_ticks,s.oxygen_remaining,d,s.workers[d].progress]);quit();return
	assert("win" in a);dark_check();var d:=ix("small_digger");var t:=ix("small_truck")
	assert(d>=0 and t>=0 and d!=t and s.workers[d].state=="digging" and s.workers[d].target==PASS)
	clock_until("cold same cut and real vehicle arrival at Tunnel Transport",func():return s.finished,70.)
	assert(not s.failed and s.recovered_vehicle and s.workers[d].cell==s.recover_cell and s.workers[d].vehicle_paid_crystals==1 and s.workers[t].vehicle_paid_crystals==2 and s.crystals==0 and s.delivered_crystals==4 and not s.structures[LIFE].powered and s.oxygen_remaining>0.)
	print("M09_GRID_ESCORT_BLACKOUT_TWO_PAID_MACHINE_WIN ",[s.elapsed_ticks,s.oxygen_remaining,s.delivered_crystals,d,t]);quit()
