extends "res://tests/m24_empty_digger.gd"
const LAKE=preload("res://missions/lake_of_fire.gd")
const GEN:=Vector2i(3,9)
const CLINIC:=Vector2i(2,9)
const LANDING:=Vector2i(2,8)
func point_lake(p:Vector2i, code:Key):
	key(code)
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(p)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):input_click(at);g._process(0.);await process_frame;return
	assert(false,"not pickable "+str(p))
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(21,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m22" and s.goal==40 and s.stored_crystal_goal)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("пустые Small Digger")==("old" not in a));key(KEY_F4)
	if "fresh" in a:
		assert(s.crystals==3 and s.ore==10 and s.active_worker_count()==6)
		await point_lake(GEN,KEY_3);await point_lake(CLINIC,KEY_5);await point_lake(LANDING,KEY_4)
		assert(s.structures[LANDING].powered and s.structures[CLINIC].powered and s.crystals==0 and s.ore==4)
		for p in [Vector2i(4,3),Vector2i(6,7),Vector2i(6,10),Vector2i(9,9)]:await point_lake(p,KEY_1)
		clock_until("four genuine isolated-shore crystals reach store",func():return s.crystals==4,75.)
		clock_until("natural loss of first southern bridge",func():return s.cells[LAKE.SOUTH[0]]=="lava",16.)
		assert(s.cells[LAKE.SOUTH[0]]=="lava" and s.cells[LAKE.NORTH[0]]=="wall" and not s.finished and s.parked_vehicles.is_empty())
	if "old" in a:
		assert(not s.vehicle_parking and not s.resource_priority.has("lake_light_fleet"))
		key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
		assert(not g.hud._mode_available("vehicle_empty_digger") and not g.hud._mode_available("vehicle_empty_truck"))
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M22_HISTORICAL_WEST_BANK old store/pad/air, 4 EC, no separate pair, t=",s.elapsed_ticks);quit();return
	assert(s.vehicle_parking and s.resource_priority.get("lake_light_fleet")==true and g.hud._mode_available("vehicle_empty_digger") and g.hud._mode_available("vehicle_empty_truck"))
	for mode in ["vehicle_empty_scout","vehicle_empty_tunnel","vehicle_empty_dozer","vehicle_empty_grinder","vehicle_empty_chrome","vehicle_empty_large_cutter","vehicle_empty_small_cutter"]:assert(not g.hud._mode_available(mode))
	if "fresh" in a:
		await auto(false)
		await point_lake(CLINIC,KEY_1);var sw:Button=g.hud._power_action
		assert(sw.is_visible_in_tree() and not sw.disabled);input_click(sw.get_global_rect().get_center());await process_frame
		assert(not s.structures[CLINIC].powered)
		await purchase("digger");assert(s.parked_vehicles.is_empty() and s.crystals==4)
		await point_lake(CLINIC,KEY_1);input_click(sw.get_global_rect().get_center());await process_frame;assert(s.structures[CLINIC].powered)
		await purchase("digger");await purchase("truck")
		assert(s.crystals==1 and s.delivered_crystals==4 and s.ore==4 and s.parked_vehicles.size()==2 and s.workers.all(func(w):return w.vehicle==""))
		key(KEY_F5);var data:=Save.read_slot();assert(data.state.parked_vehicles==s.parked_vehicles)
		var d:Vector2i=hull("small_digger");var t:Vector2i=hull("small_truck")
		assert(d!=t and s.parked_vehicles[d].vehicle_paid_crystals==1 and s.parked_vehicles[t].vehicle_paid_crystals==2)
		for fault in ["missing","other","price"]:
			var bad:Dictionary=data.duplicate(true)
			match fault:
				"missing":bad.state.resource_priority.erase("lake_light_fleet")
				"other":bad.state.parked_vehicles[d].kind="tunnel_scout";bad.state.parked_vehicles[d].vehicle_paid_crystals=3
				"price":bad.state.parked_vehicles[t].vehicle_paid_crystals=1
			assert(Save._prepare(bad).is_empty(),fault)
		print("M22_TWO_EMPTY_F5 digger=",d," truck=",t," bank=1/4");quit();return
	if "layouts" in a:
		var before:=[s.workers.duplicate(true),s.revealed.duplicate(),s.elapsed_ticks,s.crystals,s.parked_vehicles.duplicate(true)]
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
			root.size=size
			for density in ["compact","auto","large"]:
				g.hud.set_ui_scale(density);await process_frame
				key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
				var boxes:Array=[]
				for mode in ["vehicle_empty_digger","vehicle_empty_truck"]:
					var button:Button=g.hud._tools[mode][0];var box:=button.get_global_rect()
					assert(button.is_visible_in_tree() and root.get_visible_rect().grow(.7).encloses(box) and boxes.all(func(r):return not r.intersects(box)),str([size,density,mode,box]))
					input_click(box.get_center());await process_frame;assert(g.mode==mode)
					boxes.append(box)
					input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
				assert(not g.hud._tools.vehicle_empty_grinder[0].is_visible_in_tree())
		assert(before==[s.workers,s.revealed,s.elapsed_ticks,s.crystals,s.parked_vehicles]);print("M22_PAIR_UI_18_OK");quit();return
	if "crew" in a:
		assert(s.parked_vehicles.size()==2 and s.crystals==1 and g.world._empty_vehicle_arrivals.is_empty())
		for kind in ["small_digger","small_truck"]:
			var p:=hull(kind);g.world.focus_cell(p,8.,-.7);g.world.render(s,0.)
			var picked:=false
			for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
				g.world.focus_cell(p,8.,yaw);g.world.render(s,0.)
				if select_empty(p):picked=true;break
			assert(picked,str([kind,p,g.world.parked.keys(),g._selected_parked]))
			await process_frame;var b:Button=g.hud._parking_action
			assert(b.is_visible_in_tree() and b.text=="Водитель" and not b.disabled,str([kind,b.text,b.visible,b.disabled,g._selected_miner]))
			input_click(b.get_global_rect().get_center());await process_frame
		clock_until("two separately trained drivers in two distinct paid hulls",func():return ix("small_digger")>=0 and ix("small_truck")>=0,45.)
		assert(ix("small_truck")!=ix("small_digger") and s.workers[ix("small_truck")].driver and s.workers[ix("small_digger")].driver and s.parked_vehicles.is_empty() and s.active_worker_count()==6 and s.crystals==1)
		var d:=ix("small_digger");await drive(d,Vector2i(10,5));face(d,Vector2i.RIGHT);key(KEY_UP)
		var w:Dictionary=s.workers[d];clock_until("real Digger on northern land gate",func():return w.state=="digging" and w.target==LAKE.NORTH[0] and w.progress>.2,30.)
		assert(s.cells[LAKE.NORTH[0]]=="wall" and not s.queued.has(LAKE.NORTH[1]));key(KEY_F5)
		assert(Save.read_slot().state.workers[d]==w);print("M22_DIGGER_NORTH_F5 paid and licensed, progress=",w.progress," t=",s.elapsed_ticks);quit();return
	if "ore" in a:
		var d:=ix("small_digger");var t:=ix("small_truck");var w:Dictionary=s.workers[d];assert(w.state=="digging" and w.target==LAKE.NORTH[0] and w.progress>.2)
		clock_until("Digger opens first real northern link",func():return s.cells[LAKE.NORTH[0]] in ["floor","rubble"],45.)
		await drive(d,Vector2i(13,5));var face_cell:=Vector2i(14,5);assert(s.cells[face_cell]=="crystal" and not s.auto_collect)
		face(d,Vector2i.RIGHT);key(KEY_UP)
		clock_until("Digger releases one crystal on far shore",func():return s.piles.has(face_cell),90.)
		assert(s.piles[face_cell].crystal==1 and s.crystals==1 and s.delivered_crystals==4)
		key(KEY_F1);pick(t);var b:Button=g.hud._truck_load_crystal;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		assert(g.world.truck_load_aim);await point_preserving_mode(face_cell)
		var truck:Dictionary=s.workers[t]
		clock_until("separate trained truck crosses north, picks Digger crystal",func():return truck.cargo_units==["crystal"] and truck.cell.x>=11,60.)
		assert(not s.piles.has(face_cell) and s.crystals==1 and s.delivered_crystals==4);key(KEY_F5);assert(Save.read_slot().state.workers[t]==truck)
		print("M22_FAR_SHORE_TRUCK_F5 real load, no receipt yet, cell=",truck.cell," t=",s.elapsed_ticks);quit();return
	assert("win" in a)
	var d:=ix("small_digger");var t:=ix("small_truck");assert(s.workers[t].cargo_units==["crystal"])
	clock_until("truck cargo physically banked",func():return s.crystals==2 and s.delivered_crystals==5,90.)
	await drive(d,Vector2i(5,9));pick(d);var b:Button=g.hud._return_action
	assert(b.is_visible_in_tree() and not b.disabled);input_click(b.get_global_rect().get_center());await process_frame
	var refund:=Vector2i(5,9);assert(s.workers[d].vehicle=="" and s.piles.get(refund,{}).get("return_crystal",0)==1 and s.crystals==2 and s.delivered_crystals==5)
	await auto(true);clock_until("actual chassis crystal reaches warehouse without mining credit",func():return s.crystals==3 and s.delivered_crystals==5,60.)
	await point_lake(LAKE.NORTH[1],KEY_1);clock_until("second northern land link",func():return s.cells[LAKE.NORTH[1]] in ["floor","rubble"],90.)
	for wave in 35:
		if s.finished:break
		for p in s.revealed.keys():
			if s.queued.size()>=10:break
			if s.cells.get(p)=="crystal" and not s.queued.has(p) and s._route(s.base,p,true,false,false,true)!=null:await point_lake(p,KEY_1)
		for step in 210:g._process(1./30.);frame+=1
	assert(s.finished and not s.failed and s.crystals==40 and s.delivered_crystals==42 and s.workers[t].vehicle=="small_truck" and s.active_worker_count()==6)
	print("M22_FREIGHT_40 stock=",s.crystals," deliveries=",s.delivered_crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit()
func ix(kind:String)->int:return g.sim.workers.find_custom(func(w):return w.vehicle==kind)
func hull(kind:String)->Vector2i:
	for p in g.sim.parked_vehicles:
		if g.sim.parked_vehicles[p].kind==kind:return p
	return Vector2i(-1,-1)
func auto(value:bool):
	if g.sim.auto_collect==value:return
	if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._auto_button;assert(b.is_visible_in_tree());input_click(b.get_global_rect().get_center());await process_frame;g._process(0.);assert(g.sim.auto_collect==value)
func purchase(short_name:String):
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var mode:="vehicle_empty_"+short_name;var b:Button=g.hud._tools[mode][0]
	assert(b.is_visible_in_tree() and not b.disabled,str([mode,b.visible,b.disabled]));input_click(b.get_global_rect().get_center());await process_frame
	assert(g.mode==mode);await point_preserving_mode(LANDING)
func point_preserving_mode(p:Vector2i):
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(p)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):input_click(at);g._process(0.);await process_frame;return
	assert(false,str(p))
func pick(i:int):
	key(KEY_F1);key(KEY_1);g.world.focus_cell(g.sim.workers[i].cell,8.,-.7);g.world.render(g.sim,0.);assert(select_digger(i));g._process(0.)
func drive(i:int,p:Vector2i):
	pick(i);g.world.focus_cell(p,8.,-.7);g.world.render(g.sim,0.)
	var at:=screen_cell(p);assert(at.is_finite());right_click(at);await process_frame
	var w:Dictionary=g.sim.workers[i];assert(w.state=="direct_move");clock_until("drive "+str(p),func():return w.cell==p and w.state=="idle",55.)
func face(i:int,dir:Vector2i):
	pick(i);key(KEY_F3);assert(g.world.view_mode=="eye" and g.world.camera_worker==i)
	for k in 4:
		if g.world.follow_cursor_direction(i)==dir:break
		key(KEY_LEFT)
	assert(g.world.follow_cursor_direction(i)==dir)
