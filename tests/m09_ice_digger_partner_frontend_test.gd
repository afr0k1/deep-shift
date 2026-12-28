extends "res://tests/m09_independent_freight_frontend_test.gd"
const MINE_FACE:=Vector2i(16,14)
const PASS:=Vector2i(17,14)
const NORTHERN_ORE:=Vector2i(13,5)

func order_digger():
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["vehicle_empty_digger"][0]
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(g.mode=="vehicle_empty_digger")
	await point_preserving_mode(BAY)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m09" and s.resource_priority.get("frozen_truck_fleet",false) and s.vehicle_parking)
	if "old" in a:
		assert(not s.resource_priority.has("frozen_digger_partner") and g.hud._mode_available("vehicle_empty_truck") and not g.hud._mode_available("vehicle_empty_digger") and s.crystals==2 and s.delivered_crystals==3)
		key(KEY_F4);assert(g.pause_menu.reading_brief and not g.pause_menu._brief_text.text.contains("Small Digger"));key(KEY_F4)
		key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
		assert(g.hud._tools["vehicle_empty_truck"][0].is_visible_in_tree() and not g.hud._tools["vehicle_empty_digger"][0].is_visible_in_tree() and s.parked_vehicles.is_empty())
		print("M09_ICE_DIGGER_PARTNER_OLD_COLD_OK original Truck only, untouched paid pad and bank")
		quit();return
	assert(s.resource_priority.get("frozen_digger_partner",false) and g.hud._mode_available("vehicle_empty_digger") and g.hud._mode_available("vehicle_empty_truck"))
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Small Digger за 1 кристалл"));key(KEY_F4)
	var t:=ix("small_truck")
	assert(t>=0 and s.workers[t].get("independent_driver",false) and s.workers[t].vehicle_paid_crystals==2 and s.workers[t].driver and not s.failed and not s.finished)
	if "buy" in a:
		assert(s.crystals==0 and s.delivered_crystals==3 and s.workers[t].cargo_units==["crystal"] and s.parked_vehicles.is_empty())
		clock_until("real fourth crystal physically reaches store",func():return s.crystals==1,120.)
		assert(s.delivered_crystals==4 and s.workers[t].cargo_units.is_empty())
		await auto(false)
		if s.resource_priority.has("frozen_grid_reserve"):
			assert(s.workers.filter(func(w):return w.get("driver",false)).size()>=2)
			# Do not gamble the last exposed crystal on a long wait after
			# the ice raider reaches the bank. Spend only a short safe pause.
			for _i in 90:g._process(1./30.)
			assert(s.crystals==1 and s.structures[LIFE].powered)
		var ore:int=s.ore
		await order_digger()
		var p:=hull("small_digger")
		assert(p!=Vector2i(-1,-1) and s.parked_vehicles[p].vehicle_paid_crystals==1 and s.parked_vehicles[p].independent_driver and s.crystals==0 and s.ore==ore and s.delivered_crystals==4)
		assert(ix("small_digger")<0 and ix("small_truck")==t)
		key(KEY_F5);assert(Save.read_slot().state.parked_vehicles==s.parked_vehicles)
		print("M09_ICE_PARTNER_REAL_PAID_DIGGER_F5 4th crystal credited only by actual arrival; EC 1->0; hull=",p," ore=",ore," truck driver=",t)
	elif "crew" in a:
		assert(hull("small_digger")!=Vector2i(-1,-1) and s.crystals==0 and s.delivered_crystals==4 and not s.auto_collect)
		await crew("small_digger")
		clock_until("another physical driver graduates and boards purchased digger",func():return ix("small_digger")>=0,130.)
		var d:=ix("small_digger")
		assert(d!=t and s.workers[d].driver and s.workers[d].get("independent_driver",false) and s.workers[d].vehicle_paid_crystals==1 and s.parked_vehicles.is_empty())
		assert(s.workers.size()==3 and s.active_worker_count()==3 and s.structures[LIFE].powered!=s.resource_priority.has("frozen_grid_reserve") and s.crystals==0 and s.delivered_crystals==4)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M09_ICE_PARTNER_TWO_REAL_DRIVERS_F5 Truck=",t," Digger=",d)
	elif "late" in a:
		# Independent negative branch: staging the second operator in the
		# remote northern quarry uses the remaining air on his trip home.
		# The affirmative fresh scenario trains at the recently fed station
		# and is exercised by m09_blackout_escort_frontend_test, end to end.
		var d:=ix("small_digger")
		assert(s.resource_priority.has("frozen_grid_reserve") and d>=0 and d!=t and s.oxygen_remaining>0. and s.oxygen_remaining<16. and s.crystals==0 and not s.structures[LIFE].powered)
		pick(d)
		g.world.focus_cell(MINE_FACE,8.,-.7);g.world.render(s,0.)
		var px:=screen_cell(MINE_FACE);assert(px.is_finite())
		right_click(px);await process_frame
		clock_until("late convoy runs out of air before reaching the recovery wall",func():return s.failed,22.)
		assert(not s.finished and s.oxygen_remaining<=0. and not s.recovered_vehicle and s.cells[PASS]=="wall" and s.delivered_crystals==4 and s.crystals==0 and s.workers[d].vehicle=="small_digger" and s.workers[t].vehicle=="small_truck")
		print("M09_TWO_LATE_DRIVERS_GENUINE_OXYGEN_LOSS ",[s.elapsed_ticks,s.oxygen_remaining,s.workers[d].cell])
	elif "drill" in a:
		var d:=ix("small_digger")
		assert(d>=0 and d!=t and s.workers[d].vehicle_paid_crystals==1 and s.workers[d].driver and s.cells[PASS]=="wall" and not s.auto_collect)
		await drive(d,MINE_FACE)
		if s.resource_priority.has("frozen_grid_reserve"):
			assert(s.piles.get(NORTHERN_ORE,{}).get("ore",0)>0)
		else:
			assert(s.cells[NORTHERN_ORE]=="ore" and s.revealed.has(NORTHERN_ORE))
			await point_lake(NORTHERN_ORE,KEY_1)
			clock_until("remaining pedestrian opens real northern ore seam",func():return s.piles.get(NORTHERN_ORE,{}).get("ore",0)>0,130.)
		pick(t)
		var b:Button=g.hud._truck_load_ore;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		assert(g.world.truck_load_aim)
		await point_preserving_mode(NORTHERN_ORE)
		clock_until("independent Truck physically loads real ore",func():return s.workers[t].cargo_units==["ore"],150.)
		clock_until("loaded Truck physically approaches its home store",func():return s.workers[t].cargo_units==["ore"] and s.workers[t].pos.distance_to(Vector2(s.base))<=4.0,150.)
		var old_truck:Vector2=s.workers[t].pos
		var ore:int=s.ore
		assert(s.workers[d].cell==MINE_FACE and s.workers[d].state=="idle")
		face(d,Vector2i.RIGHT);key(KEY_UP)
		var w:Dictionary=s.workers[d]
		clock_until("Digger drills real eastern passage from its own cab",func():return w.state=="digging" and w.target==PASS and w.progress>.2,30.)
		assert(s.cells[PASS]=="wall" and s.workers[t].pos!=old_truck and (s.workers[t].cargo_units==["ore"] or s.ore==ore+1) and s.delivered_crystals==4 and s.crystals==0)
		key(KEY_F5);assert(Save.read_slot().state.workers[d]==w and Save.read_slot().state.workers[t]==s.workers[t])
		print("M09_ICE_PARTNER_PARALLEL_WORK_F5 digger=",d," face=",PASS," progress=",w.progress," truck=",t," moved=",old_truck,"->",s.workers[t].pos," cargo=",s.workers[t].cargo_units)
	elif "finish" in a:
		var d:=ix("small_digger");assert(d>=0 and d!=t and s.workers[d].state=="digging" and s.workers[d].target==PASS)
		clock_until("cold Continue completes same physical Digger cut",func():return s.cells[PASS] in ["floor","rubble"],45.)
		assert(s.workers[d].vehicle=="small_digger" and s.workers[t].vehicle=="small_truck" and s.delivered_crystals==4 and s.crystals==0)
		clock_until("actual ore shipment reaches depot before mission completion",func():return s.workers[t].cargo_units.is_empty() or s.finished,150.)
		assert(s.workers[t].cargo_units.is_empty() and s.ore==1)
		clock_until("actual expedition reaches Tunnel Transport",func():return s.finished and s.recovered_vehicle,160.)
		assert(s.workers[d].cell==s.recover_cell and s.workers[d].vehicle_paid_crystals==1 and s.workers[t].vehicle_paid_crystals==2 and s.delivered_crystals==4 and s.crystals==0 and not s.failed)
		print("M09_ICE_PARTNER_REAL_TWO_MACHINE_WIN EC=",s.crystals," actual receipts=",s.delivered_crystals," ore=",s.ore," air=",s.oxygen_remaining," t=",s.elapsed_ticks," arrival=",s.workers.filter(func(w):return w.cell==s.recover_cell).map(func(w):return w.vehicle))
	else:assert(false,"required mode")
	g.queue_free();await process_frame;await process_frame;quit()
