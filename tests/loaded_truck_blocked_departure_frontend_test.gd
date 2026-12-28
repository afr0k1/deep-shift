extends "res://tests/loaded_truck_departure_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m24" and not s.auto_collect)
	var a:int=s.workers.find_custom(func(k):return k.vehicle=="small_truck" and (k.state=="upgrading_vehicle" or k.get("vehicle_upgraded",false)));assert(a>=0)
	var w:Dictionary=s.workers[a]
	if "read" in OS.get_cmdline_user_args():
		assert(w.vehicle=="small_truck" and w.state=="hauling" and w.cargo_units==["crystal"] and s.vehicle_return_value(a)==2)
		var prev:int=s.delivered_crystals;var freight:int=s.truck_delivered;var flashes:Array=[]
		s.loaded_truck_returned.connect(func(i,p):flashes.append(i))
		clock_until("obstructed return truck takes its cargo to the actual base",func():return s.truck_delivered==freight+1,60.)
		assert(s.delivered_crystals==prev+1 and w.vehicle=="small_truck" and w.driver and s.vehicle_return_value(a)==2 and flashes.is_empty())
		print("LOADED_RETURN_OBSTACLE_COLD_OK no lost chassis or cargo, warehouse received the newly mined crystal only when delivered");quit();return
	var b:int=s.workers.find_custom(func(k):return k.vehicle=="small_truck" and k.state=="idle" and not k.get("vehicle_upgraded",false));assert(b>=0)
	clock_until("cranes free",func():return w.get("vehicle_upgraded",false) and not s.workers.any(func(k):return k.state=="training_engineer"),45.)
	act("dig",MINE);clock_until("new crystal north",func():return s.piles.get(MINE,{}).get("crystal",0)==1,140.)
	var home=s._route(MINE,s.base,false,false,false,true,false,w);assert(home!=null)
	var options:Array=home.filter(func(p):return p.distance_to(s.base)>=4. and p.distance_to(s.base)<=8. and s._truck_return_floor(w,p) and not s.piles.has(p) and s._route(s.workers[b].cell,p,false,false,false,true)!=null)
	assert(not options.is_empty(),str(home));var drop:Vector2i=options[0]
	move_to(b,drop);await choose(b);assert(s.can_return_vehicle(b));input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
	assert(s.piles[drop].return_crystal==2);move_to(b,Vector2i(2,5))
	await choose(a);await hud_button("crystal");target(MINE)
	clock_until("loaded truck approaches free old hull receipt",func():return w.state=="hauling" and w.cargo_units==["crystal"] and not w.path.is_empty() and w.path.front()==drop and w.pos.distance_to(Vector2(w.cell))>.12 and s.can_return_vehicle(a),90.)
	var bank:=[s.crystals,s.delivered_crystals,s.truck_delivered];var events:Array=[];s.loaded_truck_returned.connect(func(i,p):events.append(i))
	input_click(g.hud._return_action.get_global_rect().get_center());await process_frame;assert(g._evacuation_dialog.visible);await dialog_click(g._evacuation_dialog.get_ok_button())
	assert(w.state=="truck_loaded_departure" and w.path==[drop])
	act("collect",drop);assert(s.priority_order.has(drop) and not s.piles[drop].is_empty())
	clock_until("collection takes precedence over intermediate landing",func():return w.cell==drop and w.state=="hauling",5.)
	assert(w.vehicle=="small_truck" and w.cargo_units==["crystal"] and s.vehicle_return_value(a)==2 and events.is_empty() and bank==[s.crystals,s.delivered_crystals,s.truck_delivered])
	key(KEY_F5);assert(Save.read_slot().state.workers[a].state=="hauling")
	print("LOADED_RETURN_OBSTACLE_OK claim overtook accepted landing ",drop,"; chassis and cargo retained, no banking");quit()
