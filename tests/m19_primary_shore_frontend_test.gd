extends "res://tests/m19_shore_dock_return_frontend_test.gd"
const ORIGINAL:=Vector2i(3,8)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;var a:=OS.get_cmdline_user_args();var door:Vector2i=FIELD+s.structures[FIELD].field_store_front
	assert(g.current_id=="m19" and s.structures[SOUTH].powered and s.structures[FIELD].powered and s.cells[GATE]=="wall" and s._route(door,ORIGINAL,false)==null and s.water_rescued==0)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("назначьте его главным")==("old" not in a));key(KEY_F4)
	if "old" in a:
		assert(s.active_worker_count()==2 and s.crystals==11 and s.primary_relocation_candidate(FIELD)==s.NONE and s.base==ORIGINAL)
		await look(FIELD);assert(not g.hud._return_action.is_visible_in_tree() and s.structures[ORIGINAL].powered)
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("primary_relocation"));print("M19_HISTORIC_MAIN_STORE_SEPARATE_FROM_REMOTE");quit();return
	if "tied" in a:
		assert(s.workers[founder_id()].rapid_berth==WATER and s.active_worker_count()==7 and s.primary_relocation_enabled())
		for p in [FIELD,ORIGINAL]:
			await look(p);var b:Button=g.hud._return_action;assert(b.is_visible_in_tree() and b.disabled and b.tooltip_text.contains("катер"),str([p,b.visible,b.disabled,b.tooltip_text,s.primary_relocation_error(FIELD)]))
			input_click(b.get_global_rect().get_center());await process_frame;assert(not g._evacuation_dialog.visible and s.base==ORIGINAL)
		print("M19_PRIMARY_TIED_BOAT_UNTOUCHED");quit();return
	if "move" in a:
		assert(s.crystals==0 and s.active_worker_count()==7 and not s.structures.has(DOCK) and s.piles[DOCK].return_crystal==1 and s.piles[LAND].return_crystal==2)
		await auto(true);clock_until("north refund carried but not yet deposited",func():return s.workers.any(func(w):return w.get("refund_crystals",0)>0),35.)
		await look(FIELD);var b:Button=g.hud._return_action;assert(b.disabled and b.tooltip_text.contains("Дождитесь"))
		clock_until("all loose boat and dock returns reach old northern store",func():return s.crystals==3 and s.ore==13 and s.piles.is_empty(),95.)
		for wave in 18:
			var choices:Array=[]
			for p in s.revealed:
				if p.x<10 and s.cells[p]=="crystal" and not s.queued.has(p) and s._route(s.base,p,true,false,false,true)!=null:choices.append(p)
			for p in choices:tile(p)
			clock_until("finish northern mining before decommissioning its main store",func():return s.queued.is_empty() and s.workers.all(func(w):return w.state=="idle" and w.cargo=="") and s.piles.keys().all(func(p):return p.x>=10 or s.piles[p].get("crystal",0)==0),170.)
			if choices.is_empty():break
		assert(s.crystals==14 and s.cells.keys().all(func(p):return p.x>=10 or s.cells[p]!="crystal") and s.workers[6].cell==door)
		await walk(6,Vector2i(12,9));await look(FIELD);await click_action(g.hud._reinforcement_button)
		assert(s.pending_reinforcement.cell==FIELD);await look(ORIGINAL);assert(b.disabled and b.tooltip_text.contains("прибытия"))
		clock_until("finish pre-existing ship order at the established shore entrance",func():return s.active_worker_count()==8 and s.workers[7].cell==door,10.)
		await look(FIELD);assert(b.is_visible_in_tree() and not b.disabled,str(b.tooltip_text))
		var money:=[s.crystals,s.ore,s.delivered_crystals,s.elapsed_ticks,s.oxygen_remaining];var positions:Array=s.workers.map(func(w):return [w.cell,w.pos,w.state])
		await click_action(b);assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("без возврата"));await answer(g._evacuation_dialog.get_cancel_button())
		assert(s.base==ORIGINAL and s.structures[ORIGINAL].powered and not s.piles.has(ORIGINAL))
		await click_action(b);await answer(g._evacuation_dialog.get_ok_button())
		assert(s.base==FIELD and s.primary_depot_door()==door and s.cells[ORIGINAL]=="floor" and s.cells[FIELD]=="base" and not s.structures.has(ORIGINAL) and not s.piles.has(ORIGINAL) and s.structures[SOUTH].powered)
		assert(money==[s.crystals,s.ore,s.delivered_crystals,s.elapsed_ticks,s.oxygen_remaining] and positions==s.workers.map(func(w):return [w.cell,w.pos,w.state]))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.get("state",{}).get("base")==FIELD,str([s.message,slot.get("state",{}).get("base")]))
		for fault in ["missing","two","from","to","body","door"]:
			var edit:=slot.duplicate(true);var q:Dictionary=edit.state
			match fault:
				"missing":q.resource_priority.erase("primary_relocation")
				"two":q.cells[ORIGINAL]="base"
				"from":q.resource_priority.primary_relocation.from=door
				"to":q.resource_priority.primary_relocation.to=ORIGINAL
				"body":q.structures[FIELD].erase("field_store_front")
				"door":q.structures[FIELD].field_store_front=Vector2i.ZERO
			assert(Save._prepare(edit).is_empty(),fault)
		print("M19_MOVED_PRIMARY_F5 former=",ORIGINAL," live=",s.base," door=",door," reserve=",s.crystals," crew=",s.active_worker_count()," t=",s.elapsed_ticks);quit();return
	assert(s.base==FIELD and s.primary_depot_door()==door and s.reinforcements_enabled and s.structures[SOUTH].powered and not s.structures.has(ORIGINAL) and not s.primary_relocation_enabled())
	if "build" in a:
		assert(s.active_worker_count()==8 and s.crystals==14 and s.ore==13)
		for p in [FIELD,ORIGINAL]:
			tile(p);await process_frame;assert(not g.hud._return_action.is_visible_in_tree())
		tile(SECOND_SOUTH,KEY_5);assert(not s.construction_sites.has(SECOND_SOUTH) and not s.structures.has(SECOND_SOUTH) and s.message.contains("электростанцию") and s.ore==13 and s.crystals==14)
		var plant:=Vector2i(12,11);tile(plant,KEY_3);assert(s.structures.get(plant,{}).get("powered",false) and s.crystals==13 and s.ore==11,str([s.message,s.structures.get(plant)]))
		tile(SECOND_SOUTH,KEY_5);var site2:Dictionary=s.construction_sites.get(SECOND_SOUTH,{})
		assert(site2.has("field_bill") and site2.field_bill_depot==FIELD and s.crystals==12 and s.ore==9,str([site2,s.message]))
		clock_until("first local shipment from newly primary front door",func():return s.workers.any(func(w):return w.state=="supply_deliver" and w.target==SECOND_SOUTH and w.cargo!=""),70.)
		var i:int=s.workers.find_custom(func(w):return w.state=="supply_deliver" and w.target==SECOND_SOUTH)
		assert(i in [6,7] and s.workers[i].field_bill_source==door);key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.base==FIELD and slot.state.workers[i].state=="supply_deliver" and slot.state.construction_sites.has(SECOND_SOUTH))
		print("M19_PRIMARY_FRONT_PHYSICAL_BILL_F5 worker=",i," cargo=",s.workers[i].cargo," t=",s.elapsed_ticks);quit();return
	if "local" in a:
		clock_until("finish actual local air supply without restoring former warehouse",func():return s.structures.get(SECOND_SOUTH,{}).get("powered",false),95.)
		assert(s.structures[SOUTH].powered and s.building_return_value(SECOND_SOUTH)==Vector2i(2,1) and s.crystals==12)
		var present:Array=[]
		for i in s.workers.size():
			if s.workers[i].cell.x<10:present.append(i)
		assert(present.size()==6);while not present.is_empty():
			var pick:int=present.find_custom(func(i):return select_who(i));assert(pick>=0)
			await send_away(present.pop_at(pick))
		assert(s.active_worker_count()==2 and s.resource_priority.shore_port_crew==[6,7] and s.resource_priority.primary_relocation.to==FIELD)
		await walk(7,Vector2i(14,9));await look(FIELD);assert(g.hud._reinforcement_button.is_visible_in_tree() and not g.hud._reinforcement_button.disabled)
		await click_action(g.hud._reinforcement_button);clock_until("new primary still lands a real person at its oriented entrance",func():return s.active_worker_count()==3,9.)
		assert(s.workers[8].cell==door and s.resource_priority.shore_port_crew==[6,7,8] and s.workers.filter(func(w):return w.state=="evacuated").size()==6)
		tile(EAST_GATE);clock_until("mine the eastern gallery from relocated HQ",func():return s.cells[EAST_GATE] in ["rubble","floor"],120.)
		tile(SEAM);clock_until("a real crystal headed to new warehouse door, not abandoned anchor",func():return s.workers.any(func(w):return w.get("field_store_receipt")==FIELD and w.cargo=="crystal"),100.)
		var j:int=s.workers.find_custom(func(w):return w.get("field_store_receipt")==FIELD and w.cargo=="crystal");var w:Dictionary=s.workers[j]
		assert(w.path.back()==door if not w.path.is_empty() else w.cell==door);key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.base==FIELD and slot.state.workers[j].cargo=="crystal" and slot.state.workers[j].field_store_receipt==FIELD)
		print("M19_PROMOTED_DEPOT_CRYSTAL_IN_TRANSIT_F5 three locals, six ship, t=",s.elapsed_ticks);quit();return
	if "truck" in a:
		assert(s.active_worker_count()==3 and s.crystals==12)
		clock_until("previous handheld load arrives at the new door",func():return s.crystals==13,75.)
		await auto(false)
		var options:Array=[]
		for p in s.revealed:
			if p!=door and p.x>10 and not s._construction_terms(p,"teleport_pad").has("error"):options.append(p)
		options.sort_custom(func(x,y):return x.distance_squared_to(door)<y.distance_squared_to(door))
		assert(not options.is_empty());var pad:Vector2i=options[0];tile(pad,KEY_4);assert(s.structures.get(pad,{}).get("powered",false) and s.crystals==12,str([pad,s.message]))
		tile(pad,KEY_T);clock_until("new paid freight truck at relocated shore base",func():return s.workers.any(func(w):return w.vehicle=="small_truck"),80.)
		var t:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck");var truck:Dictionary=s.workers[t]
		assert(s.crystals==10 and s.active_worker_count()==3)
		var faces:Array=[]
		for p in s.revealed:
			if p.x>10 and s.cells[p]=="crystal" and s._route(door,p,true,false,false,true)!=null:faces.append(p)
		faces.sort_custom(func(x,y):return x.distance_squared_to(door)<y.distance_squared_to(door))
		var seam:Vector2i=faces[0];tile(seam);clock_until("fresh crystal sits loose, no implicit credit",func():return s.piles.get(seam,{}).get("crystal",0)==1,100.)
		pick_boat(t);var b:Button=g.hud._truck_load_crystal;assert(b.is_visible_in_tree() and not b.disabled)
		await click_action(b);assert(g.world.truck_load_aim)
		var hit:=false
		for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
			g.world.focus_cell(seam,8.,yaw);g.world.render(s,0.);var at:=screen_cell(seam)
			if at.is_finite() and not g.world._is_crew_pointer_blocked(at):input_click(at);hit=true;break
		assert(hit);clock_until("designated truck picks real crystal and sets return to new door",func():return truck.cargo_units==["crystal"] and truck.state=="hauling",100.)
		assert(truck.path.back()==door and not truck.path.has(FIELD) and not truck.path.has(ORIGINAL) and s.crystals==10)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[t]==truck and slot.state.base==FIELD)
		print("M19_RELOCATED_FREIGHT_F5 site=",seam," new pad=",pad," freight target=",truck.path.back()," t=",s.elapsed_ticks);quit();return
	if "truck-cold" in a:
		var t:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck");var truck:Dictionary=s.workers[t]
		assert(s.crystals==10 and truck.cargo_units==["crystal"] and truck.path.back()==door)
		var unloaded:Array=[];var on_dump:=func(i,units,_when):unloaded.append([i,units.duplicate(),s.workers[i].cell])
		s.truck_unloaded.connect(on_dump)
		clock_until("actual wheels unload once at the relocated entrance",func():return unloaded.size()==1,70.)
		assert(unloaded[0]==[t,["crystal"],door] and s.crystals==11 and s.truck_delivered==1 and not s.structures.has(ORIGINAL) and s.cells[GATE]=="wall" and not s.finished,str([unloaded,s.crystals,s.truck_delivered]))
		s.truck_unloaded.disconnect(on_dump)
		print("M19_RELOCATED_TRUCK_COLD_RECEIPT ",unloaded," bank=",s.crystals);quit();return
	assert("win" in a)
	var initial:int=s.crystals;var seen:Array=[]
	s.resource_handled.connect(func(c,p):if c in ["deposit_crystal","store_crystal_seat"]:seen.append(p))
	for wave in 145:
		if s.finished or s.failed:break
		var choices:Array=[]
		for p in s.revealed:
			if p.x>10 and s.cells[p]=="crystal" and not s.queued.has(p) and s._route(door,p,true,false,false,true)!=null:choices.append(p)
		choices.sort_custom(func(x,y):return x.distance_squared_to(door)<y.distance_squared_to(door))
		for p in choices.slice(0,maxi(0,7-s.queued.size())):tile(p)
		for step in 90:g._process(1./30.);frame+=1
	assert(s.finished and not s.failed and s.crystals==35 and s.active_worker_count()==3 and s.base==FIELD and not s.structures.has(ORIGINAL) and s.cells[GATE]=="wall" and s.water_rescued==0 and g.hud._victory.visible,str([s.crystals,s.queued,s.workers.map(func(w):return [w.state,w.cargo,w.target])]))
	assert(seen.size()==35-initial and seen.all(func(p):return p==FIELD or p==door),str(seen))
	print("M19_RELOCATED_PRIMARY_ISOLATED_35 receipts=",seen.size()," air=",s.oxygen_remaining," mining=",s.delivered_crystals," t=",s.elapsed_ticks);quit()
