extends "res://tests/m12_water_freight_frontend_test.gd"
# Continue from the native M12 two-loaded-Trucks checkpoint, not a synthetic arena.
# Set all orders through actual mouse or keyboard; save before any new receipt.
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var d:=ix("small_digger");var t1:=ix("small_truck");var t2:int=s.workers.rfind_custom(func(w):return w.vehicle=="small_truck")
	assert(g.current_id=="m12" and s.active_worker_count()==3 and s.workers[t1].cargo_units==["crystal"] and s.workers[t2].cargo_units==["crystal"])
	clock_until("both previous receipts",func():return s.crystals==2 and s.delivered_crystals==6,75.)
	await drive(d,Vector2i(17,4));face(d,Vector2i.RIGHT);key(KEY_UP)
	clock_until("four foot workers discovered",func():return s.rescued==4 and s.active_worker_count()==7,65.)
	var site1:=Vector2i(21,6);var site2:=Vector2i(22,7)
	await drive(d,Vector2i(20,6));face(d,Vector2i.RIGHT);key(KEY_UP)
	clock_until("first freight ready",func():return s.piles.get(site1,{}).get("crystal",0)==1,45.)
	await drive(d,Vector2i(21,7));face(d,Vector2i.RIGHT);key(KEY_UP)
	clock_until("second freight ready",func():return s.piles.get(site2,{}).get("crystal",0)==1,45.)
	await drive(t1,Vector2i(19,13));await drive(t2,Vector2i(24,12));await drive(d,Vector2i(22,10))
	face(d,Vector2i.RIGHT);key(KEY_UP);key(KEY_F1)
	await load_one(t1,site1);await load_one(t2,site2)
	await point_lake(Vector2i(21,12),KEY_1);await point_lake(Vector2i(24,13),KEY_1)
	clock_until("all vehicle orders and two human work orders dispatched",func():return s.workers.filter(func(w):return w.vehicle=="" and w.state in ["moving","digging"]).size()>=2 and s.workers[d].state=="digging" and s.workers[t1].state=="collecting" and s.workers[t2].state=="collecting",2.)
	assert(s.crystals==2 and s.delivered_crystals==6 and s.workers[t1].cargo_units.is_empty() and s.workers[t2].cargo_units.is_empty())
	key(KEY_F5);var data:=Save.read_slot();assert(data.state.workers==s.workers)
	print("M12_LIVE_MIX_NATIVE_F5 t=",s.elapsed_ticks," jobs=",s.workers.map(func(w):return [w.vehicle,w.cell,w.state,w.target])," ready=",site1,"/",site2);quit()
