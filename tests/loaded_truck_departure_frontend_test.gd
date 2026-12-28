extends "res://tests/chosen_truck_freight_frontend_test.gd"
func dialog_click(b:Button):
	var d:Window=g._evacuation_dialog;input_click(Vector2(d.position)+b.get_global_transform_with_canvas()*(b.size/2.));await process_frame;await process_frame
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	var old:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var args:=OS.get_cmdline_user_args()
	var flash:Array=[];var receipts:Array=[];s.vehicle_teleported.connect(func(kind,p):if kind=="teleport_depart":flash.append(p))
	s.truck_unloaded.connect(func(i,units,t):receipts.append(units.duplicate()))
	if "warehouse" in args:
		assert(g.current_id=="m24" and not s.auto_collect and g.world._departure_shimmers.is_empty())
		var sites:Array=s.piles.keys().filter(func(c):return s.piles[c].get("return_crystal",0)==2 and s.piles[c].crystal==8)
		assert(sites.size()==1)
		var point:Vector2i=sites[0];var bank:=[s.crystals,s.delivered_crystals];var drivers:int=s.workers.filter(func(w):return w.get("driver",false)).size()
		for i in 45:g._process(1./30.)
		assert(s.piles[point].crystal==8 and flash.is_empty() and [s.crystals,s.delivered_crystals]==bank)
		act("collect",point);clock_until("all eight loose crystals physically reach depot",func():return s.crystals==bank[0]+8,90.)
		assert(s.delivered_crystals==bank[1]+6 and not s.piles.has(point) and flash.is_empty() and s.workers.filter(func(w):return w.get("driver",false)).size()==drivers)
		print("LOADED_RETURN_WAREHOUSE_OK +8 in stock, +6 mined, +2 returned only; former driver remained in crew");quit();return
	var a:int=s.workers.find_custom(func(k):return k.vehicle=="small_truck" and not k.cargo_units.is_empty());assert(a>=0)
	var w:Dictionary=s.workers[a]
	if "tutorial" in args:
		assert(g.current_id=="t04" and w.cargo_units==["ore","crystal"] and s.truck_delivered==0)
		clock_until("sole tutorial truck holding its real mixed bed",func():return s.truck_loading_remaining(w)==0. and w.pos.distance_to(Vector2(w.cell))>.12,10.)
		await choose(a);assert(s.vehicle_return_value(a)==2 and not s.can_return_vehicle(a) and not s.request_return_vehicle(a) and g.hud._return_action.disabled and g.hud._return_action.tooltip_text.contains("упражнения") and s.truck_field_unload_status(a)=="ready")
		print("LOADED_RETURN_T04_PROGRESS_GUARD_OK sole necessary loaded truck kept; ordinary field unload still available");quit();return
	assert(g.current_id=="m24" and w.cargo_units.count("crystal")==6 and s.vehicle_return_value(a)==2)
	if "cold" in args:
		assert(w.state=="truck_loaded_departure" and w.pos==old.state.workers[a].pos and not s.can_return_vehicle(a))
		var point:Vector2i=w.target;var bank:=[s.crystals,s.ore,s.delivered_crystals,s.truck_delivered];var num:int=s.active_worker_count()
		key(KEY_SPACE);for k in 45:g._process(1./30.)
		assert(w.pos==old.state.workers[a].pos and flash.is_empty());key(KEY_SPACE)
		clock_until("paid chassis departs exactly at reserved edge",func():return w.vehicle=="",8.)
		assert(w.cell==point and w.pos==Vector2(point) and w.driver and w.cargo_units.is_empty() and w.cargo=="" and not w.has("vehicle_upgraded") and not w.has("vehicle_paid_crystals") and not w.has("refund_crystals"))
		assert(s.piles[point]=={"ore":0,"crystal":8,"return_crystal":2} and [s.crystals,s.ore,s.delivered_crystals,s.truck_delivered]==bank)
		assert(s.active_worker_count()==num and flash==[point] and receipts.is_empty() and g.world.has_node("VehicleDeparture") and not s.request_return_vehicle(a))
		key(KEY_F5);assert(Save.read_slot().state.workers[a].vehicle=="" and Save.read_slot().state.piles[point].return_crystal==2)
		print("LOADED_RETURN_COLD_EIGHT_ON_FLOOR_OK point=",point," six ordinary plus 2 paid, no bank, driver=",a," stayed");quit();return
	await choose(a)
	assert(w.cargo_units.size()==6);clock_until("safely past loading contact in open gallery",func():return w.state=="hauling" and s.truck_loading_remaining(w)==0. and w.pos.distance_to(Vector2(w.cell))>.12 and s.can_return_vehicle(a),15.)
	var pos:Vector2=w.pos;var next:Vector2i=w.path.front();var state:=[s.elapsed_ticks,w.cargo_units.duplicate(),s.piles.duplicate(true),s.crystals,s.ore,s.delivered_crystals,s.truck_delivered]
	var action:Button=g.hud._return_action
	assert(action.is_visible_in_tree() and not action.disabled and g.hud._return_label.text=="Груз + 2 ЭК")
	input_click(action.get_global_rect().get_center());await process_frame
	assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("кристаллы: 6") and g._evacuation_dialog.dialog_text.contains("ещё 2 ЭК") and g._loaded_to_return==a)
	for _k in 50:g._process(1./30.)
	assert(w.pos==pos and state==[s.elapsed_ticks,w.cargo_units,s.piles,s.crystals,s.ore,s.delivered_crystals,s.truck_delivered]);await dialog_click(g._evacuation_dialog.get_cancel_button())
	assert(not g._evacuation_dialog.visible and g._loaded_to_return<0 and w.vehicle=="small_truck" and w.state=="hauling" and flash.is_empty())
	input_click(action.get_global_rect().get_center());await process_frame;await dialog_click(g._evacuation_dialog.get_ok_button())
	assert(w.pos==pos and w.state=="truck_loaded_departure" and w.path==[next] and w.cargo_units.size()==6 and flash.is_empty() and state==[s.elapsed_ticks,w.cargo_units,s.piles,s.crystals,s.ore,s.delivered_crystals,s.truck_delivered])
	assert(not s.request_return_vehicle(a));key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[a].state=="truck_loaded_departure")
	for invalid in ["paid","cargo","extra","claim","driver","refund"]:
		var x:=slot.duplicate(true);var q:Dictionary=x.state.workers[a]
		match invalid:
			"paid":q.vehicle_paid_crystals=1
			"cargo":q.cargo="ore"
			"extra":q.path.append(s.base)
			"claim":q["truck_pickup_order"]=true
			"driver":q.driver=false
			"refund":q["refund_crystals"]=7
		assert(Save._prepare(x).is_empty())
	print("LOADED_RETURN_MID_CONFIRMED_OK ",pos," -> ",next," prior cancel did nothing; six cargo + paid hull only when stopped");quit()
