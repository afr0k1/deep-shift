extends "res://tests/m18_light_freight_frontend_test.gd"

const LAVA_PAD:=Vector2i(2,8)
const AIR_SCHOOL:=Vector2i(4,8)
const LAVA_GEN:=Vector2i(3,7)
const PASSAGE:=Vector2i(13,10)
func order_truck():
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["vehicle_empty_truck"][0];assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;assert(g.mode=="vehicle_empty_truck");await point_preserving_mode(LAVA_PAD)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(16,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m17" and s.goal==30 and s.active_worker_count()==7)
	key(KEY_F4);var note:String=g.pause_menu._brief_text.text;assert(note.contains("в виде из кабины") and note.contains("пустых самосвалов")==("old" not in a));key(KEY_F4)
	if "fresh" in a:
		await point_lake(LAVA_GEN,KEY_3);assert(s.structures[LAVA_GEN].powered)
		clock_until("all four original floor gems reach the new generator",func():return s.delivered_crystals==4 and s.crystals==5,55.)
		await point_lake(LAVA_PAD,KEY_4);await point_lake(AIR_SCHOOL,KEY_5);assert(s.structures[LAVA_PAD].powered and s.structures[AIR_SCHOOL].powered)
		for p in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2)]:await point_lake(p,KEY_1)
		clock_until("fund transport with three additionally mined and hauled crystals",func():return s.crystals==6 and s.delivered_crystals==7 and s.workers.all(func(w):return w.state=="idle"),75.)
		await auto(false);assert(s.cells[PASSAGE]=="wall" and not s.finished and s.monsters.is_empty());key(KEY_F5);assert(Save.read_slot().state.crystals==6)
		print("M17_REAL_FLEET_BUDGET old=","old" in a," ready stock=6, 7 delivered, 7 workers t=",s.elapsed_ticks);quit();return
	if "old" in a:
		assert(s.crystals==6 and not s.vehicle_parking and not g.hud._mode_available("vehicle_empty_truck") and g.hud._mode_available("vehicle_truck"))
		print("M17_OLD_NO_INDEPENDENT_FREIGHT legacy crewed orders preserved");quit();return
	assert(s.vehicle_parking and s.resource_priority.get("lava_truck_fleet")==true and g.hud._mode_available("vehicle_empty_truck") and not g.hud._mode_available("vehicle_empty_digger") and not g.hud._mode_available("vehicle_empty_dozer"))
	if "layouts" in a:
		var before:=[s.workers.duplicate(true),s.parked_vehicles.duplicate(),s.crystals,s.elapsed_ticks]
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
			root.size=size
			for scale_type in ["compact","auto","large"]:
				g.hud.set_ui_scale(scale_type);await process_frame;await process_frame
				var boxes:Array=[]
				for mode in ["vehicle_empty_truck","vehicle"]:
					key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
					var b:Button=g.hud._tools[mode][0];var box:=b.get_global_rect()
					assert(b.is_visible_in_tree() and root.get_visible_rect().grow(.7).encloses(box) and boxes.all(func(r):return not r.intersects(box)),str([size,scale_type,mode,box]))
					input_click(box.get_center());await process_frame;assert(g.mode==mode);boxes.append(box)
		assert(before==[s.workers,s.parked_vehicles,s.crystals,s.elapsed_ticks]);print("M17_PAID_TRUCK_AND_EXISTING_DIGGER_18_LAYOUTS");quit();return
	if "orders" in a:
		assert(s.parked_vehicles.is_empty() and s.crystals==6)
		await point_lake(AIR_SCHOOL,KEY_1);var sw:Button=g.hud._power_action;assert(sw.is_visible_in_tree() and not sw.disabled)
		input_click(sw.get_global_rect().get_center());await process_frame;assert(not s.structures[AIR_SCHOOL].powered)
		await order_truck();assert(s.parked_vehicles.is_empty() and s.crystals==6 and s.message.contains("станци"))
		await point_lake(AIR_SCHOOL,KEY_1);input_click(sw.get_global_rect().get_center());await process_frame;assert(s.structures[AIR_SCHOOL].powered)
		await order_truck();await order_truck();assert(s.parked_vehicles.size()==2 and s.crystals==2,str([s.parked_vehicles,s.message]))
		assert(s.parked_vehicles.values().all(func(h):return h.kind=="small_truck" and h.vehicle_paid_crystals==2 and h.independent_driver) and s.workers.all(func(w):return w.vehicle==""))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.parked_vehicles==s.parked_vehicles)
		for bad_kind in ["small_digger","loader_dozer"]:
			var edit:=slot.duplicate(true);var h:Dictionary=edit.state.parked_vehicles.values()[0];h.kind=bad_kind;h.vehicle_paid_crystals=1 if bad_kind=="small_digger" else 3;assert(Save._prepare(edit).is_empty())
		var bad:=slot.duplicate(true);bad.state.resource_priority.erase("lava_truck_fleet");assert(Save._prepare(bad).is_empty())
		print("M17_TWO_SEPARATELY_PAID_EMPTY_TRUCKS F5 bays=",s.parked_vehicles.keys()," t=",s.elapsed_ticks);quit();return
	if "crew" in a:
		assert(s.parked_vehicles.size()==2 and s.crystals==2)
		await crew("small_truck");clock_until("first licensed actual truck driver",func():return ix("small_truck")>=0,65.)
		await drive(ix("small_truck"),Vector2i(6,5))
		await order_truck();assert(s.parked_vehicles.size()==2 and s.crystals==0,str([s.parked_vehicles,s.message]))
		await crew("small_truck");clock_until("second real crew boards",func():return s.workers.filter(func(w):return w.vehicle=="small_truck").size()==2,60.)
		await crew("small_truck");clock_until("three distinct licensed truck drivers",func():return s.workers.filter(func(w):return w.vehicle=="small_truck").size()==3,60.)
		assert(s.parked_vehicles.is_empty() and s.workers.filter(func(w):return w.vehicle=="small_truck").all(func(w):return w.driver and w.vehicle_paid_crystals==2 and w.independent_driver))
		var last:int=s.workers.rfind_custom(func(w):return w.vehicle=="small_truck")
		await drive(last,Vector2i(6,10));await order_truck()
		assert(s.crystals==0 and s.parked_vehicles.is_empty() and s.message.contains("Не хватает"),s.message)
		assert(s.cells[PASSAGE]=="wall" and not s.revealed.has(Vector2i(15,12)) and s.monsters.is_empty());key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M17_THREE_TRUCKS_PREPARED_BEFORE_DISCOVERY 3 trained, bank 0, t=",s.elapsed_ticks);quit();return
	var drivers:Array=[]
	for i in s.workers.size():
		if s.workers[i].vehicle=="small_truck":drivers.append(i)
	assert(drivers.size()==3)
	if "loads" in a:
		await point_lake(PASSAGE,KEY_1);clock_until("opens the eastern collection gallery",func():return s.cells[PASSAGE] in ["floor","rubble"] and s.revealed.has(Vector2i(15,12)),26.)
		var east:=[Vector2i(15,12),Vector2i(17,12),Vector2i(19,12)]
		for p in east:await point_lake(p,KEY_1)
		clock_until("three far-shore miners produce three separate virgin crystals",func():return east.all(func(p):return s.piles.get(p,{}).get("crystal",0)==1),110.)
		var t:int=s.delivered_crystals
		for i in drivers.size():await load_one(drivers[i],east[i])
		var carried:Dictionary={}
		clock_until("each assigned truck physically reaches its own eastern pickup",func():
			for i in drivers.size():
				var w:Dictionary=s.workers[drivers[i]]
				if w.cargo_units==["crystal"] and not carried.has(drivers[i]):carried[drivers[i]]=w.cell
			return carried.size()==3,80.)
		for i in drivers.size():assert(carried[drivers[i]]==east[i],str(carried))
		assert(s.delivered_crystals==t+s.crystals);key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M17_THREE_FAR_TRUCK_LOADS_F5 ",carried," bank=",s.crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	assert("win" in a)
	clock_until("three paid haulers finish their actual receipts",func():return s.crystals==3 and s.delivered_crystals==10,95.)
	assert(drivers.all(func(i):return s.workers[i].cargo_units.is_empty()));await auto(true)
	for wave in 90:
		if s.finished or s.failed:break
		var choices:Array=[]
		for p in s.revealed:
			if s.cells[p]=="crystal" and not s.queued.has(p) and s._route(s.base,p,true)!=null:choices.append(p)
		choices.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
		for p in choices.slice(0,maxi(0,10-s.queued.size())):await point_lake(p,KEY_1)
		for j in 160:g._process(1./30.);frame+=1
	assert(s.finished and not s.failed and s.crystals>=30 and s.stock_lava_ambushes.all(func(w):return w.triggered) and s.active_worker_count()==7 and drivers.all(func(i):return s.workers[i].vehicle=="small_truck"),str([s.crystals,s.delivered_crystals,s.oxygen_remaining,s.monsters,s.piles,s.message]))
	print("M17_THREE_TRUCK_FLEET_VICTORY stock=",s.crystals," true receipts=",s.delivered_crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit()
