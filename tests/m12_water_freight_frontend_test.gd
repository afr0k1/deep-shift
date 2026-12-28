extends "res://tests/m18_light_freight_frontend_test.gd"
const WATER_GEN:=Vector2i(2,8)
const WATER_SCHOOL:=Vector2i(2,7)
const WATER_PAD:=Vector2i(2,9)
const NEAR:=Vector2i(6,7)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(11,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m12" and s.goal==20 and s.resource_priority.get("air_reference_crew")==3 and s.vehicle_parking)
	if "fresh" in a:
		await point_lake(WATER_GEN,KEY_3);await point_lake(WATER_SCHOOL,KEY_5);await point_lake(WATER_PAD,KEY_4)
		assert(s.structures[WATER_PAD].powered and s.structures[WATER_SCHOOL].powered and s.crystals==1 and s.ore==0 and s.active_worker_count()==3)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("несколько самосвалов")==("old" not in a));key(KEY_F4)
	if "old" in a:
		assert(not s.collect_piles and not g.hud._mode_available("vehicle_empty_truck") and g.hud._mode_available("vehicle_empty_digger") and g.hud._mode_available("vehicle_empty_scout"))
		if "fresh" in a:
			await point_lake(NEAR,KEY_1)
			clock_until("old pedestrian carries direct from the vein",func():return s.workers.any(func(w):return w.state=="hauling" and w.cargo=="crystal"),45.)
			assert(not s.piles.has(NEAR) and s.crystals==1 and s.delivered_crystals==0);key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
			print("M12_PRE_FREIGHT_WALKING_CRYSTAL t=",s.elapsed_ticks);quit();return
		clock_until("old direct crystal actually banked",func():return s.crystals==2 and s.delivered_crystals==1,30.)
		assert(not s.piles.has(NEAR) and not g.hud._mode_available("vehicle_empty_truck"))
		print("M12_OLD_DIRECT_RECEIPT_WITHOUT_FREIGHT t=",s.elapsed_ticks);quit();return
	assert(s.collect_piles and g.hud._mode_available("vehicle_empty_truck") and g.hud._mode_available("vehicle_empty_scout"))
	var ore_site:=Vector2i(7,10)
	if "layouts" in a:
		var before:=[s.workers.duplicate(true),s.piles.duplicate(true),s.resource_priority.duplicate(true),s.elapsed_ticks]
		key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
			root.size=size
			for scale_type in ["compact","auto","large"]:
				g.hud.set_ui_scale(scale_type);await process_frame;await process_frame
				var boxes:Array=[]
				for button:Button in [g.hud._tools.vehicle_empty_truck[0],g.hud._tools.vehicle_empty_digger[0],g.hud._resource_priority_buttons.toggle_ore,g.hud._resource_priority_buttons.toggle_crystal]:
					var r:=button.get_global_rect();assert(button.is_visible_in_tree() and root.get_visible_rect().grow(.7).encloses(r) and boxes.all(func(o):return not o.intersects(r)),str([size,scale_type,button.name,r]));boxes.append(r)
		assert(before==[s.workers,s.piles,s.resource_priority,s.elapsed_ticks]);print("M12_FREIGHT_AND_PRIORITIES_18_LAYOUTS");quit();return
	if "fresh" in a:
		await ship("truck");assert(s.crystals==1 and s.parked_vehicles.is_empty())
		await ship("digger");assert(s.crystals==0 and s.parked_vehicles.size()==1)
		await crew("small_digger");clock_until("first qualified driver takes paid Digger",func():return ix("small_digger")>=0,55.)
		await auto(false);await point_lake(ore_site,KEY_1);await point_lake(NEAR,KEY_1)
		clock_until("both physical pickup sites without an early receipt",func():return s.piles.get(NEAR,{}).get("crystal",0)==1 and s.piles.get(ore_site,{}).get("ore",0)==1,45.)
		assert(s.crystals==0 and s.ore==0 and s.delivered_crystals==0 and s.workers.all(func(w):return w.cargo.is_empty()))
		var filter:Button=g.hud._resource_priority_buttons.toggle_ore;assert(filter.is_visible_in_tree() and not filter.disabled)
		input_click(filter.get_global_rect().get_center());await process_frame
		assert(not s.resource_priority.ore_enabled and s.resource_priority.crystal_enabled and not s.auto_collect)
		key(KEY_F5);var data:=Save.read_slot();assert(data.state.piles==s.piles and data.state.resource_priority.ore_enabled==false)
		for fault in ["air","crew","rescue_order"]:
			var bad:Dictionary=data.duplicate(true)
			match fault:
				"air":bad.state.resource_priority.erase("air_reference_crew")
				"crew":bad.state.reinforcements_enabled=false
				"rescue_order":bad.state.resource_priority.rescue_port_crew=[1]
			assert(Save._prepare(bad).is_empty(),fault)
		print("M12_SEPARATE_ORE_AND_CRYSTAL_F5 one Digger, no receipt, t=",s.elapsed_ticks);quit();return
	assert(not s.resource_priority.ore_enabled and s.piles.get(ore_site,{}).get("ore",0)==1 and s.ore==0)
	if "fleet" in a:
		assert(s.crystals==0 and s.delivered_crystals==0 and not s.auto_collect and s.piles.get(NEAR,{}).get("crystal",0)==1)
		await auto(true)
		clock_until("resume only real crystal collection",func():return s.crystals==1 and s.delivered_crystals==1,45.)
		for p in [Vector2i(5,5),Vector2i(8,8),Vector2i(9,6)]:await point_lake(p,KEY_1)
		clock_until("three further crystals to fund both trucks",func():return s.crystals==4 and s.delivered_crystals==4,75.)
		await auto(false)
		for n in 2:
			await ship("truck");assert(s.parked_vehicles.size()==1 and s.crystals==2-n*2)
			await crew("small_truck")
			clock_until("qualified paid truck "+str(n+1),func():return s.workers.filter(func(w):return w.vehicle=="small_truck").size()==n+1,60.)
		assert(s.active_worker_count()==3 and s.rescued==0 and s.stranded.size()==4 and s.workers.all(func(w):return w.driver and w.get("independent_driver",false)))
		await ship("truck");assert(s.crystals==0 and s.parked_vehicles.is_empty())
		var d:=ix("small_digger");await drive(d,Vector2i(9,4));face(d,Vector2i.RIGHT);key(KEY_UP)
		clock_until("operator starts cutting actual first dry crossing",func():return s.workers[d].state=="digging" and s.workers[d].progress>.21,30.)
		assert(s.cells[Vector2i(10,4)]=="wall" and s.piles[ore_site].ore==1);key(KEY_F5);assert(Save.read_slot().state.workers[d]==s.workers[d])
		print("M12_TWO_TRUCKS_AND_DIGGER_F5 workers=3 drivers=3 deliveries=4 stock=0 t=",s.elapsed_ticks);quit();return
	var d:=ix("small_digger");var t1:=ix("small_truck");var t2:int=s.workers.rfind_custom(func(w):return w.vehicle=="small_truck")
	assert(t1!=t2 and s.workers[d].driver and not s.auto_collect and s.active_worker_count()==3)
	var far1:=Vector2i(13,3);var far2:=Vector2i(15,4)
	if "cargo" in a:
		clock_until("paid Digger finishes near crossing",func():return s.cells[Vector2i(10,4)] in ["floor","rubble"],45.)
		await drive(d,Vector2i(10,4));face(d,Vector2i.RIGHT);key(KEY_UP)
		clock_until("Digger finishes second wall, no floating hull",func():return s.cells[Vector2i(11,4)] in ["floor","rubble"],45.)
		await drive(d,Vector2i(13,4));face(d,Vector2i.UP);key(KEY_UP)
		clock_until("first far virgin crystal",func():return s.piles.get(far1,{}).get("crystal",0)==1,55.)
		await drive(d,Vector2i(14,4));face(d,Vector2i.RIGHT);key(KEY_UP)
		clock_until("second far virgin crystal",func():return s.piles.get(far2,{}).get("crystal",0)==1,55.)
		await drive(t1,Vector2i(12,4));await drive(t2,Vector2i(14,3))
		await load_one(t1,far1);await load_one(t2,far2)
		clock_until("two separate trucks carrying their chosen crystal",func():return s.workers[t1].cargo_units==["crystal"] and s.workers[t2].cargo_units==["crystal"],45.)
		assert(not s.piles.has(far1) and not s.piles.has(far2) and s.piles[ore_site].ore==1 and s.crystals==0 and s.delivered_crystals==4 and s.rescued==0)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers);print("M12_TWO_FULL_TRUCKS_F5 sites=",far1," and ",far2," no new receipts t=",s.elapsed_ticks);quit();return
	assert("win" in a and s.workers[t1].cargo_units==["crystal"] and s.workers[t2].cargo_units==["crystal"])
	var receipts:Array=[];s.truck_unloaded.connect(func(i,units,_when):receipts.append([i,units.duplicate()]))
	clock_until("distinct genuine bank receipts",func():return s.crystals==2 and s.delivered_crystals==6,75.)
	assert(receipts.size()==2 and receipts[0][0]!=receipts[1][0] and s.ore==0)
	await drive(d,Vector2i(17,4));face(d,Vector2i.RIGHT);key(KEY_UP)
	clock_until("all four people discovered, not hired, through eastern rock",func():return s.rescued==4 and s.active_worker_count()==7,65.)
	await auto(true)
	for wave in 140:
		if s.finished or s.failed:break
		var choices:Array=[]
		for c in s.revealed:
			if s.cells[c]=="crystal" and not s.queued.has(c) and s._route(s.base,c,true)!=null:choices.append(c)
		choices.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
		for c in choices.slice(0,maxi(0,10-s.queued.size())):await point_lake(c,KEY_1)
		for j in 160:g._process(1./30.);frame+=1
	assert(s.finished and not s.failed and s.crystals==20 and s.delivered_crystals==24 and s.active_worker_count()==7 and s.rescued==4 and s.resource_priority.ore_enabled==false and s.piles[ore_site].ore==1 and ix("small_digger")==d and s.workers[t1].vehicle=="small_truck" and s.workers[t2].vehicle=="small_truck",str([s.crystals,s.delivered_crystals,s.active_worker_count(),s.queued,s.message]))
	print("M12_TWO_FREIGHT_WIN stock=",s.crystals," deliveries=",s.delivered_crystals," ore=",s.ore," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit()
func ship(short_name:String):
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var mode:="vehicle_empty_"+short_name;var b:Button=g.hud._tools[mode][0]
	assert(b.is_visible_in_tree() and not b.disabled,str([mode,b.visible,b.disabled]));input_click(b.get_global_rect().get_center());await process_frame
	assert(g.mode==mode);await point_preserving_mode(WATER_PAD)
