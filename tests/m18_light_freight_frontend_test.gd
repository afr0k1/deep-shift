extends "res://tests/m22_light_freight_frontend_test.gd"
const ORE_PAD:=Vector2i(1,8)
const ORE_AIR:=Vector2i(1,6)
const GAP:=Vector2i(2,8)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(17,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m18" and s.goal==35)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("несколько малых самосвалов")==("old" not in a));key(KEY_F4)
	if "fresh" in a:
		assert(not s.structures[ORE_PAD].powered and not s.structures[ORE_AIR].powered and s.crystals==2)
		if "old" not in a:
			await ship("digger");assert(s.parked_vehicles.is_empty() and s.crystals==2)
		await point_lake(GAP,KEY_1);clock_until("worker retrieves shovel and clears both layers of the real power break",func():return s.cells[GAP]=="floor",65.)
		await point_lake(GAP,KEY_2);assert(s.structures[ORE_PAD].powered and s.structures[ORE_AIR].powered and s.oxygen_remaining<125.)
		for c in [Vector2i(3,4),Vector2i(5,4),Vector2i(5,8)]:await point_lake(c,KEY_1)
		clock_until("three actual crystal deliveries after repair",func():return s.crystals==5 and s.delivered_crystals==3,70.)
		await auto(false)
	if "old" in a:
		assert(not s.vehicle_parking and not g.hud._mode_available("vehicle_empty_digger") and not g.hud._mode_available("vehicle_empty_truck") and s.parked_vehicles.is_empty() and s.crystals==5)
		key(KEY_F5);assert(Save.read_slot().state.oxygen_remaining==s.oxygen_remaining)
		print("M18_PRE_FLEET_REPAIRED_PORT_BANK_FIVE t=",s.elapsed_ticks," bank=",s.crystals," air=",s.oxygen_remaining);quit();return
	assert(s.resource_priority.get("oresome_light_fleet")==true and s.vehicle_parking and not g.hud._mode_available("vehicle_empty_dozer"))
	if "fresh" in a:
		await ship("digger");assert(s.parked_vehicles.size()==1 and s.crystals==4)
		await ship("truck");assert(s.parked_vehicles.size()==2 and s.crystals==2,str([s.parked_vehicles,s.message]))
		await ship("truck");assert(s.parked_vehicles.size()==2 and s.crystals==2 and s.message.contains("свободной"),str([s.parked_vehicles,s.message]))
		key(KEY_F5);var data:=Save.read_slot();assert(data.state.parked_vehicles==s.parked_vehicles)
		for fault in ["missing","heavy","price"]:
			var bad:Dictionary=data.duplicate(true);var cell:=hull("small_truck")
			match fault:
				"missing":bad.state.resource_priority.erase("oresome_light_fleet")
				"heavy":bad.state.parked_vehicles[cell].kind="loader_dozer";bad.state.parked_vehicles[cell].vehicle_paid_crystals=3
				"price":bad.state.parked_vehicles[cell].vehicle_paid_crystals=1
			assert(Save._prepare(bad).is_empty(),fault)
		print("M18_TWO_EMPTY_FULL_BAYS_F5 t=",s.elapsed_ticks," bank=",s.crystals," hulls=",s.parked_vehicles.keys());quit();return
	if "layouts" in a:
		var before:=[s.workers.duplicate(true),s.revealed.duplicate(),s.elapsed_ticks,s.crystals,s.parked_vehicles.duplicate(true)]
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
			root.size=size
			for density in ["compact","auto","large"]:
				g.hud.set_ui_scale(density);await process_frame
				var boxes:Array=[]
				for mode in ["vehicle_empty_digger","vehicle_empty_truck","vehicle_loader_dozer"]:
					key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
					if mode=="vehicle_loader_dozer":
						var nav:Button=g.hud._page_buttons.vehicles_heavy;assert(nav.is_visible_in_tree());input_click(nav.get_global_rect().get_center());await process_frame
						boxes.clear()
					var b:Button=g.hud._tools[mode][0];var box:=b.get_global_rect();assert(b.is_visible_in_tree() and root.get_visible_rect().grow(.7).encloses(box) and boxes.all(func(r):return not r.intersects(box)),str([size,density,mode,box]))
					input_click(box.get_center());await process_frame;assert(g.mode==mode);boxes.append(box)
		assert(before==[s.workers,s.revealed,s.elapsed_ticks,s.crystals,s.parked_vehicles]);print("M18_THREE_ORDER_TYPES_18_LAYOUTS_OK");quit();return
	if "crew" in a:
		await crew("small_digger");await crew("small_truck")
		clock_until("two separately qualified crews",func():return ix("small_digger")>=0 and ix("small_truck")>=0,75.)
		var d:=ix("small_digger");await drive(d,Vector2i(9,7))
		if s.crystals<2:
			await ship("truck");assert(s.parked_vehicles.is_empty() and s.crystals==1 and s.message.contains("Не хватает"))
			await auto(true);await point_lake(Vector2i(7,4),KEY_1)
			clock_until("replace crystal lost in real lava attack",func():return s.crystals==2 and s.delivered_crystals==4,75.);await auto(false)
		await ship("truck");assert(s.parked_vehicles.size()==1 and s.crystals==0,str([s.parked_vehicles,s.message]))
		await crew("small_truck");clock_until("second independent truck driver",func():return s.workers.filter(func(w):return w.vehicle=="small_truck").size()==2,60.)
		assert(s.workers.filter(func(w):return w.get("driver",false) and w.get("independent_driver",false)).size()==3,str(s.workers.map(func(w):return [w.vehicle,w.get("driver",false),w.get("vehicle_independent_driver"),w.keys().filter(func(k):return "independent" in k)])))
		if s.workers[d].cell!=Vector2i(9,7) or s.workers[d].state!="idle":await drive(d,Vector2i(9,7))
		face(d,Vector2i.RIGHT);key(KEY_UP);var w:Dictionary=s.workers[d]
		print("M18_INPUT_GATE ",[w.cell,w.state,w.target,s.cells[Vector2i(10,7)],s.message])
		clock_until("Small Digger is cutting the actual north gate",func():return w.state=="digging" and w.target==Vector2i(10,7) and w.progress>.2,30.)
		assert(s.cells[w.target]=="wall");key(KEY_F5);assert(Save.read_slot().state.workers[d]==w)
		print("M18_DIGGER_TWO_TRUCKS_GATE_F5 t=",s.elapsed_ticks," progress=",w.progress);quit();return
	if "cargo" in a:
		var d:=ix("small_digger");var first:=ix("small_truck");var last:int=s.workers.rfind_custom(func(w):return w.vehicle=="small_truck")
		assert(last!=first and s.workers[d].state=="digging" and s.crystals==0 and not s.auto_collect)
		clock_until("Digger finishes crossing into the central gallery",func():return s.cells[Vector2i(10,7)] in ["rubble","floor"],50.)
		var east:=Vector2i(12,6);var west:=Vector2i(6,2)
		await drive(d,Vector2i(11,6));face(d,Vector2i.RIGHT);key(KEY_UP)
		clock_until("actual Digger releases a virgin crystal in central gallery",func():return s.piles.get(east,{}).get("crystal",0)==1,85.)
		key(KEY_F1);await point_lake(west,KEY_1);clock_until("foot crew release another in home gallery",func():return s.piles.get(west,{}).get("crystal",0)==1,75.)
		var before:int=s.delivered_crystals;await load_one(first,east);await load_one(last,west)
		var history:Dictionary={};clock_until("two selected paid trucks pick separate real loads",func():
			for i in [first,last]:
				if s.workers[i].cargo_units==["crystal"] and not history.has(i):history[i]=s.workers[i].cell
			return history.size()==2,90.)
		assert(history[first]==east and history[last]==west and s.delivered_crystals==before+s.crystals,str([history,s.crystals,s.delivered_crystals,before]))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers)
		print("M18_TWO_TRUCKS_PICK_F5 far=",history[first]," near=",history[last]," stock=",s.crystals," count=",s.delivered_crystals," t=",s.elapsed_ticks);quit();return
	assert("win" in a)
	var t:=ix("small_truck");var d:=ix("small_digger");assert(t>=0 and d>=0 and s.workers.filter(func(w):return w.vehicle=="small_truck").size()==2)
	var old_deliveries:int=s.delivered_crystals;var receipts:Array=[]
	s.resource_handled.connect(func(cue,k):
		if cue in ["deposit_crystal","store_crystal_seat"]:receipts.append([cue,k]))
	clock_until("both selected cargoes actually reach a powered store",func():return s.delivered_crystals>=old_deliveries+2,90.)
	print("M18_TRUCK_RECEIPTS ",[s.crystals,s.delivered_crystals,receipts,s.workers.filter(func(w):return w.vehicle=="small_truck").map(func(w):return [w.cell,w.state,w.cargo_units,w.target]),s.message])
	assert(s.workers.filter(func(w):return w.vehicle=="small_truck" and not w.cargo_units.is_empty()).is_empty() and receipts.size()>=2)
	await auto(true);await point_lake(Vector2i(21,12),KEY_1)
	clock_until("pedestrians open eastern approach",func():return s.cells[Vector2i(21,12)] in ["rubble","floor"],90.)
	for wave in 100:
		if s.finished or s.failed:break
		var choices:Array=[]
		for c in s.revealed:
			if s.cells[c]=="crystal" and not s.queued.has(c) and s._route(s.base,c,true)!=null:choices.append(c)
		choices.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
		for c in choices.slice(0,maxi(0,10-s.queued.size())):await point_lake(c,KEY_1)
		for step in 155:g._process(1./30.);frame+=1
	assert(s.finished and not s.failed and g.hud._victory.visible and s.crystals>=35 and ix("small_digger")==d and s.workers.filter(func(w):return w.vehicle=="small_truck").size()==2,str([s.crystals,s.delivered_crystals,s.message,s.queued]))
	print("M18_ORESOME_LIGHT_FLEET_WIN stock=",s.crystals," mining=",s.delivered_crystals," crew=",s.active_worker_count()," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit()
func pick(i:int):
	key(KEY_F1);key(KEY_1)
	var w:Dictionary=g.sim.workers[i];var hit:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(w.cell,8.,yaw);g.world.render(g.sim,0.)
		if select_digger(i):hit=true;break
	assert(hit,str([i,w.cell,g.sim.workers.map(func(u):return [u.cell,u.vehicle,u.state]),g._selected_vehicle]));g._process(0.)
func drive(i:int,p:Vector2i):
	pick(i);var clicked:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(p)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):right_click(at);clicked=true;break
	assert(clicked,str(p));await process_frame
	var w:Dictionary=g.sim.workers[i];assert(w.state=="direct_move",str([p,w.state,g.sim.message]))
	clock_until("drive "+str(p),func():return w.cell==p and w.state=="idle",55.)
func load_one(i:int,p:Vector2i):
	pick(i);var b:Button=g.hud._truck_load_crystal;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(g.world.truck_load_aim);await point_preserving_mode(p)
func crew(kind:String):
	var p:=hull(kind);var picked:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.)
		if select_empty(p):picked=true;break
	assert(picked,str(p));await process_frame
	var b:Button=g.hud._parking_action;assert(b.is_visible_in_tree() and not b.disabled and b.text=="Водитель",str([b.text,b.visible,b.disabled]))
	input_click(b.get_global_rect().get_center());await process_frame
func ship(short_name:String):
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var mode:="vehicle_empty_"+short_name;var b:Button=g.hud._tools[mode][0]
	assert(b.is_visible_in_tree() and not b.disabled,str([mode,b.visible,b.disabled]));input_click(b.get_global_rect().get_center());await process_frame
	assert(g.mode==mode);await point_preserving_mode(ORE_PAD)
