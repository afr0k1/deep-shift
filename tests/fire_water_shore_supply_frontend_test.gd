extends "res://tests/fire_water_shore_arrivals_frontend_test.gd"
const SOUTH:=Vector2i(13,11)
const EAST_GATE:=Vector2i(20,5)
var cues:Array=[]
func site()->Dictionary:return g.sim.construction_sites.get(SOUTH,{})
func founder_id()->int:return g.sim.workers.find_custom(func(k):return k.has("rapid_berth") or k.vehicle=="rapid_rider")
func no_land_route(w:Dictionary,door:Vector2i)->bool:
	return g.sim.cells[GATE]=="wall" and g.sim.cells[EAST_GATE]=="wall" and g.sim._route(door,g.sim.base,false)==null and g.sim._route(w.cell,g.sim.base,false)==null
func move_founder(i:int,p:Vector2i):
	g.hud.select_mode("dig");g.world.miner_pressed.emit(i);g.world.ground_command.emit(p);g._process(0.)
func click_action(b:Button):
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
func check_site(door:Vector2i):
	var s=g.sim
	assert(site().has("field_bill") and site().field_bill_depot==FIELD and site().ore==2 and site().crystals==1 and site().total==3)
	assert(not s.structures.has(SOUTH) and not s.finished and not s.failed and s.oxygen_remaining>0. and s.oxygen_rate()<0.)
	assert(site().field_bill.ground.is_empty())
	var placed:Vector2i=site().field_bill.placed
	assert(site().delivered==placed.x+placed.y and s.site_remaining_materials(SOUTH)==Vector3i(2-placed.x,0,1-placed.y))
	var carriers:Array=s.workers.filter(func(w):return w.supply_site==SOUTH)
	assert(carriers.size()<=1 and carriers.all(func(w):return w.vehicle=="" and w.rapid_berth==WATER and w.field_bill_source==door and w.field_bill_kind in ["ore","crystal"]))
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(18,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m19" and s.resource_priority.has("shore_port_crew") and s.active_worker_count()==(7 if "boat" in a else 6))
	if "fresh" in a:
		assert(s.oxygen_remaining==180. and is_equal_approx(s.oxygen_rate(),-1.) and not s.structures.has(FIELD))
		# Same genuine fresh ferry/shore progression used by the proven #48 route.
		point(HOME_AIR,KEY_5);assert(s.structures[HOME_AIR].powered)
		for p in [Vector2i(7,6),Vector2i(5,5),Vector2i(4,4),Vector2i(7,10)]:
			if s.revealed.has(p):point(p)
		point(DOCK,KEY_B);clock_until("native powered dock",func():return s.structures.get(DOCK,{}).get("powered",false),40.)
		point(DOCK,KEY_V);clock_until("actual paid Rapid Rider launches",func():return s.workers.any(func(k):return k.vehicle=="rapid_rider"),65.)
		var i:=founder_id();assert(i>=0);var w:Dictionary=s.workers[i]
		key(KEY_1);g.world.vehicle_pressed.emit(i);g._process(0.)
		await click_action(g.hud._rapid_mode_button);assert(s.rapid_rider_manual(i) and not w.ferry_passenger and s.water_rescued==0)
		g.world.ground_command.emit(WATER)
		clock_until("actual craft crosses water without opening gate",func():return w.cell==WATER and w.state=="idle",45.)
		g.world.vehicle_pressed.emit(i);g.world.ground_command.emit(SHORE);g._process(0.);g._update_fog()
		assert(w.vehicle=="" and w.cell==SHORE and w.rapid_berth==WATER and s.revealed.has(FIELD) and s._route(SHORE,s.base,false)==null and s.water_rescued==0)
		await place_field()
		clock_until("only landed sailor constructs genuine remote depot",func():return s.structures.has(FIELD),60.)
		var door:Vector2i=FIELD+s.structures[FIELD].field_store_front;assert(door==Vector2i(12,10) and w.cell==door and no_land_route(w,door))
		inspect(FIELD);assert(g.hud._reinforcement_button.is_visible_in_tree() and g.hud._reinforcement_button.disabled)
		clock_until("other workers finish previous legitimate cargo jobs",func():return s.ore>=2 and s.crystals>=1 and s.workers.all(func(k):return k.state=="idle" and k.cargo==""),80.)
		# Occupied landing entrance rejects travel; clear it, but do not call a miner yet.
		move_founder(i,SHORE);clock_until("sole founder on bank clear of entrance",func():return w.cell==SHORE and w.state=="idle",30.)
		assert(no_land_route(w,door));switch_air(HOME_AIR);assert(not s.structures[HOME_AIR].powered and is_equal_approx(s.oxygen_rate(),-1.))
		var money:=Vector2i(s.ore,s.crystals);var before:=float(s.oxygen_remaining);var fog:Dictionary=s.revealed.duplicate(true)
		# Site is legal beside the actual independent warehouse. Old west-bank rules stay instant.
		var bill:Dictionary=s._construction_terms(SOUTH,"support_station");assert(not bill.has("error") and bill.ore==2 and bill.crystals==1)
		point(SOUTH,KEY_5);check_site(door)
		assert(site().field_bill.bank==Vector2i(2,1) and site().field_bill.placed==Vector2i.ZERO and Vector2i(s.ore,s.crystals)==money-Vector2i(2,1) and s.oxygen_remaining==before and s.revealed==fog)
		clock_until("actual isolated sailor dispatched to real east warehouse door",func():return w.state=="supply_pickup" and w.supply_site==SOUTH,15.)
		check_site(door)
		assert(w.field_bill_source==door and w.target==door and (w.path.back() if not w.path.is_empty() else w.cell)==door and w.cargo=="" and w.vehicle=="" and w.rapid_berth==WATER and no_land_route(w,door))
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.mission_id=="m19" and slot.state.construction_sites[SOUTH].field_bill_depot==FIELD and slot.state.workers[i].field_bill_source==door and slot.state.workers[i].state=="supply_pickup")
		print("M19_SHORE_SUPPORT_PICKUP_OK field store anchor=",FIELD," door=",door," cost=",money-Vector2i(s.ore,s.crystals)," air=",s.oxygen_remaining," tick=",s.elapsed_ticks);quit();return
	assert(s.structures.has(FIELD) and s.structures[FIELD].powered and not s.structures[HOME_AIR].powered)
	var i:=founder_id();assert(i>=0);var w:Dictionary=s.workers[i];var door:Vector2i=FIELD+s.structures[FIELD].field_store_front;assert(no_land_route(w,door))
	if "boat" in a:
		assert(s.structures[SOUTH].powered and w.cell==SHORE and w.state=="idle" and w.rapid_berth==WATER and s.rapid_rider_berth(i)==WATER and w.vehicle=="" and s.resource_priority.shore_port_crew==[6] and s.rescued==0)
		var stock:=Vector2i(s.ore,s.crystals)
		g.world.miner_pressed.emit(i);g._process(0.);await click_action(g.hud._rapid_mode_button)
		assert(w.vehicle=="rapid_rider" and s.rapid_rider_manual(i) and w.cell==WATER and Vector2i(s.ore,s.crystals)==stock)
		g.world.ground_command.emit(Vector2i(10,9));clock_until("returning sailor physically pilots his existing craft",func():return w.cell==Vector2i(10,9) and w.state=="idle",20.)
		assert(s.active_worker_count()==7 and s.water_rescued==0 and s.rescued==0 and Vector2i(s.ore,s.crystals)==stock and s.structures[SOUTH].powered)
		print("M19_SHORE_SUPPORT_SAME_HULL_COLD_OK founder resumed existing paid boat after local supply and new miner arrival; no purchase or rescue");quit();return
	if "outbound" in a:
		check_site(door);assert(w.state=="supply_pickup" and w.target==door and w.cargo=="")
		clock_until("physical material lifted from remote door and carried",func():return w.state=="supply_deliver" and w.supply_site==SOUTH and not w.path.is_empty() and w.pos.distance_to(Vector2(w.cell))>.08,40.)
		check_site(door);assert(w.field_bill_source==door and w.target==SOUTH and w.cargo==w.field_bill_kind and w.path.back()==SOUTH and w.vehicle=="" and w.rapid_berth==WATER and no_land_route(w,door))
		g.hud.select_mode("dig");g.world.miner_pressed.emit(i);g._process(0.);await process_frame
		assert(g.hud._rapid_mode_button.is_visible_in_tree() and g.hud._rapid_mode_button.disabled and not s.can_reboard_rapid_rider(i))
		var actual_cargo:String=w.cargo;g.hud.rapid_rider_mode_requested.emit()
		assert(w.vehicle=="" and w.state=="supply_deliver" and w.cargo==actual_cargo and w.rapid_berth==WATER and w.supply_site==SOUTH)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[i].field_bill_source==door and slot.state.workers[i].state=="supply_deliver" and slot.state.workers[i].cargo==w.cargo)
		print("M19_SHORE_SUPPORT_OUTBOUND_OK physical loaded miner ",w.cargo," pos=",w.pos," air=",s.oxygen_remaining," tick=",s.elapsed_ticks);quit();return
	assert("win" in a and w.state=="supply_deliver" and s.active_worker_count()==6 and s.resource_priority.shore_port_crew.is_empty())
	check_site(door);var air:float=s.oxygen_remaining;var money:=Vector2i(s.ore,s.crystals);var credited:int=s.delivered_crystals;var seen:Array=[]
	s.construction_audio_event.connect(func(c,p):if p==SOUTH:cues.append(c))
	while s.construction_sites.has(SOUTH) and frame<2700:
		g._process(1./30.);frame+=1
		if s.construction_sites.has(SOUTH):
			check_site(door);assert(no_land_route(w,door))
			var delivered:int=site().delivered
			if not seen.has(delivered):seen.append(delivered)
			assert(w.vehicle=="" and w.rapid_berth==WATER and Vector2i(s.ore,s.crystals)==money and s.delivered_crystals==credited and s.oxygen_remaining<=air)
	assert(s.structures.get(SOUTH,{}).get("powered",false) and not s.finished and not s.failed and no_land_route(w,door) and not s.structures[HOME_AIR].powered)
	assert(seen==[0,1,2] and cues.count("construction_ore")==2 and cues.count("construction_crystal")==1 and cues.count("construction_complete")==1 and s.oxygen_remaining<air and is_equal_approx(s.oxygen_rate(),2./3.) and Vector2i(s.ore,s.crystals)==money)
	print("M19_SHORE_SUPPORT_COLD_BUILT_OK three physical shipments ",cues," at actual dry site; bank=",money," air=",s.oxygen_remaining," tick=",s.elapsed_ticks)
	# Revisit the blocked sole port after genuine construction, no duplicate founder or rescue.
	move_founder(i,door);clock_until("founder occupies old entrance",func():return w.cell==door and w.state=="idle",30.)
	inspect(FIELD);assert(g.hud._reinforcement_button.disabled and s.pending_reinforcement.is_empty() and s.active_worker_count()==6)
	g.hud.reinforcement_requested.emit();assert(s.pending_reinforcement.is_empty())
	move_founder(i,SHORE);clock_until("founder vacates old entrance",func():return w.cell==SHORE and w.state=="idle",30.)
	var arrival:Array=[];s.reinforcement_arrived.connect(func(p,b,j):arrival.append([p,b,j]))
	request_shore()
	clock_until("real seventh miner teleported to physical remote doorway",func():return not arrival.is_empty(),10.)
	assert(arrival==[[FIELD,door,6]] and s.active_worker_count()==7 and s.resource_priority.shore_port_crew==[6] and s.rescued==0 and s.water_rescued==0 and s.workers[6].cell==door and no_land_route(w,door) and s._route(s.workers[6].cell,s.base,false)==null and is_equal_approx(s.oxygen_rate(),.5) and w.vehicle=="" and w.rapid_berth==WATER)
	key(KEY_F5);assert(Save.read_slot().state.workers[i].rapid_berth==WATER and Save.read_slot().state.resource_priority.shore_port_crew==[6])
	print("M19_SHORE_SUPPORT_AND_ARRIVAL_OK blocked door refused then exactly one fresh miner, actual founded and locally supplied station supports seven; no rescue credit");quit()
