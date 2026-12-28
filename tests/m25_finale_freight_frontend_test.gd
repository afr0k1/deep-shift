extends "res://tests/m18_light_freight_frontend_test.gd"
const Electric:=Vector2i(3,9)
const Apron:=Vector2i(4,8)
const School:=Vector2i(3,10)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(24,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m25" and s.goal==50 and s.active_worker_count()==6)
	if "fresh" in a:
		await point_lake(Electric,KEY_3);assert(s.structures.get(Electric,{}).get("powered",false),s.message)
		await point_lake(Apron,KEY_4);assert(s.structures.get(Apron,{}).get("powered",false),s.message)
		await point_lake(School,KEY_5);assert(s.structures.get(School,{}).get("powered",false),s.message)
		for p in [Vector2i(2,7),Vector2i(5,5),Vector2i(6,7),Vector2i(8,8),Vector2i(6,10),Vector2i(2,10),Vector2i(3,13),Vector2i(5,13),Vector2i(9,12),Vector2i(5,15),Vector2i(8,13),Vector2i(8,5)]:
			if s.revealed.has(p) and s.cells.get(p)=="crystal":await point_lake(p,KEY_1)
		clock_until("obtain at least ten real crystals before building the late fleet",func():return s.crystals>=10,175.)
		await auto(false)
		key(KEY_F5);assert(Save.read_slot().state.crystals==s.crystals)
		print("M25_FLEET_FUNDED stock=",s.crystals," receipts=",s.delivered_crystals," ore=",s.ore," t=",s.elapsed_ticks," old=","old" in a)
	if "old" in a:
		assert(not s.vehicle_parking and not g.hud._mode_available("vehicle_empty_truck") and g.hud._mode_available("vehicle_truck"))
		print("M25_LEGACY_FLEET_UNAVAILABLE paid crewed order remains");quit();return
	assert(s.vehicle_parking and s.resource_priority.get("finale_truck_fleet")==true and g.hud._mode_available("vehicle_empty_truck") and not g.hud._mode_available("vehicle_empty_digger") and not g.hud._mode_available("vehicle_empty_dozer"))
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Дальние залежи"));key(KEY_F4)
	if "fresh" in a:quit();return
	if "power" in a:
		var before:int=s.crystals
		await point_lake(School,KEY_1);var sw:Button=g.hud._power_action
		assert(sw.is_visible_in_tree() and not sw.disabled);input_click(sw.get_global_rect().get_center());await process_frame
		assert(not s.structures[School].powered);await buy()
		assert(s.crystals==before and s.parked_vehicles.is_empty() and s.message.contains("станци"),s.message)
		print("M25_UNPOWERED_SCHOOL_REJECTS_EMPTY_TRUCK no debit");quit();return
	if "second-cold" in a:
		var slot:=Save.read_slot()
		assert(s.parked_vehicles.size()==1 and s.workers.filter(func(w):return w.vehicle=="small_truck").size()==1 and slot.state.parked_vehicles==s.parked_vehicles)
		await crew("small_truck");clock_until("cold arrival at separately paid second hull",func():return s.workers.filter(func(w):return w.vehicle=="small_truck").size()==2,60.)
		assert(s.parked_vehicles.is_empty());print("M25_COLD_SECOND_PAID_HULL_BOARDED");quit();return
	if "crew" in a:
		var drivers:Array=[]
		for n in 5:
			var before:int=s.crystals
			await buy();assert(s.parked_vehicles.size()==1 and s.crystals==before-2,str([n,s.message,s.parked_vehicles,s.workers.map(func(w):return [w.cell,w.state,w.target])]))
			var bay:=hull("small_truck")
			if n==1:
				key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.parked_vehicles==s.parked_vehicles and slot.state.workers==s.workers)
				for fault in ["missing","heavy","price"]:
					var bad:Dictionary=slot.duplicate(true)
					match fault:
						"missing":bad.state.resource_priority.erase("finale_truck_fleet")
						"heavy":bad.state.parked_vehicles[bay].kind="small_digger";bad.state.parked_vehicles[bay].vehicle_paid_crystals=1
						"price":bad.state.parked_vehicles[bay].vehicle_paid_crystals=1
					assert(Save._prepare(bad).is_empty(),fault)
				if "split" in a:print("M25_SPLIT_PAID_SECOND_HULL");quit();return
			await crew("small_truck")
			clock_until("different driver for haulage truck "+str(n+1),func():return s.workers.filter(func(w):return w.vehicle=="small_truck").size()==n+1,100.)
			var i:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and not drivers.has(s.workers.find(w)))
			assert(i>=0 and s.workers[i].driver and s.workers[i].independent_driver and s.workers[i].vehicle_paid_crystals==2)
			drivers.append(i);await drive(i,[Vector2i(5,11),Vector2i(6,11),Vector2i(7,11),Vector2i(8,11),Vector2i(9,11)][n])
		assert(s.crystals==0 and s.parked_vehicles.is_empty());await buy();assert(s.crystals==0 and s.parked_vehicles.is_empty() and s.message.contains("Не хватает"),s.message)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M25_FIVE_PAID_CREWED_TRUCKS t=",s.elapsed_ticks," drivers=",drivers," bank=",s.crystals," before opening distant cavern")
		quit();return
	var drivers:Array=[]
	for i in s.workers.size():
		if s.workers[i].vehicle=="small_truck":drivers.append(i)
	assert(drivers.size()==5 and (s.auto_collect==("finish-stock" in a)))
	if "loads" in a:
		await load_eastern_convoy(drivers);quit();return
	if "finish-stock" in a:
		assert(s.crystals==49 and s.delivered_crystals==60 and not s.finished and s.piles.is_empty())
		await return_spare_and_finish(drivers);quit();return
	assert("win" in a and s.crystals==0 and drivers.all(func(i):return s.workers[i].cargo_units==["crystal"]))
	var credited:int=s.delivered_crystals
	clock_until("five independently loaded trucks deliver to the base",func():return drivers.all(func(i):return s.workers[i].cargo_units.is_empty()) and s.delivered_crystals==credited+5,150.)
	print("M25_FIVE_COLD_RECEIPTS stock=",s.crystals," mined=",s.delivered_crystals," t=",s.elapsed_ticks)
	if "unprotected" not in a:
		for post in [Vector2i(4,6),Vector2i(6,8)]:
			await point_lake(post,KEY_F);assert(s.construction_sites.has(post),str([post,s.message,s.ore]))
			clock_until("sole miner physically delivers defensive kit "+str(post),func():return s.structures.get(post,{}).get("powered",false),95.)
		assert(s.ore==0 and s.active_worker_count()==6)
	await auto(true)
	for wave in 160:
		if wave%30==0:print("M25_FREIGHT_EXTRACTION ",[wave,s.crystals,s.delivered_crystals,s.monsters_repelled])
		if "unprotected" in a and s.delivered_crystals>=50:
			assert(not s.finished and s.crystals<50 and s.monsters_repelled==0,str([s.crystals,s.delivered_crystals,s.monsters_repelled]))
			print("M25_UNPROTECTED_MINING_IS_NOT_FIFTY_IN_STORE stock=",s.crystals," mined=",s.delivered_crystals);quit();return
		if s.finished or s.failed:break
		if s.crystals==49 and (s.cells.values().count("crystal")==0 and s.piles.is_empty()):
			print("M25_LAST_VISIBLE ",s.cells.keys().filter(func(k):return s.cells[k]=="crystal").map(func(k):return [k,s.revealed.has(k),s._route(s.base,k,true)!=null])," piles=",s.piles," workers=",s.workers.map(func(w):return [w.cell,w.state,w.cargo_units])," contacts=",s.monsters_repelled)
			key(KEY_F5);assert(Save.read_slot().state.crystals==49);print("M25_TRUE_49_COLD_SEED")
			if "last-seed" not in a:await return_spare_and_finish(drivers)
			quit();return
		var choices:Array=[]
		for p in s.revealed:
			if s.cells[p]=="crystal" and not s.queued.has(p) and s._route(s.base,p,true)!=null:choices.append(p)
		choices.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
		for p in choices.slice(0,maxi(0,8-s.queued.size())):await point_lake(p,KEY_1)
		for j in 160:g._process(1./30.);frame+=1
	assert(s.finished and s.crystals==50 and g.hud._victory.visible and g.hud._finale_epilogue.visible and drivers.all(func(i):return s.workers[i].vehicle=="small_truck"),str([s.crystals,s.delivered_crystals,s.monsters.size(),s.piles,s.message]))
	input_click(g.hud._report_scene.get_global_rect().get_center());await process_frame
	assert(is_instance_valid(g.hud._homecoming));print("M25_FIVE_TRUCK_FINALE stock=",s.crystals," real receipts=",s.delivered_crystals," crew=",s.active_worker_count()," t=",s.elapsed_ticks);quit()
func return_spare_and_finish(drivers:Array):
	var s=g.sim;var mined:int=s.delivered_crystals
	var far:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and s.can_return_vehicle(s.workers.find(w)) and w.cell.distance_squared_to(s.base)>36)
	assert(far in drivers and s.workers[far].vehicle_paid_crystals==2)
	var site:Vector2i=s.workers[far].cell
	pick(far);var button:Button=g.hud._return_action
	assert(button.is_visible_in_tree() and not button.disabled)
	input_click(button.get_global_rect().get_center());await process_frame
	assert(s.crystals==49 and not s.finished and s.workers[far].vehicle=="" and s.piles.get(site,{}).get("return_crystal",0)==2)
	clock_until("return crystal actually reaches the depot, not a new mining receipt",func():return s.finished,110.)
	assert(s.crystals>=50 and s.delivered_crystals==mined and s.active_worker_count()==6 and s.workers.filter(func(w):return w.vehicle=="small_truck").size()==4 and g.hud._finale_epilogue.is_visible_in_tree())
	input_click(g.hud._report_scene.get_global_rect().get_center());await process_frame
	assert(is_instance_valid(g.hud._homecoming));print("M25_FIVE_HAULERS_ONE_RETURN_FINALE stock=",s.crystals," real mining=",s.delivered_crystals," refund at ",site," crew=",s.active_worker_count()," t=",s.elapsed_ticks)
func buy():
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["vehicle_empty_truck"][0];assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;assert(g.mode=="vehicle_empty_truck");await point_preserving_mode(Apron)
func load_eastern_convoy(drivers:Array,prepare:Callable=Callable(),expect_theft:=false):
	var s=g.sim
	assert(not s.revealed.has(Vector2i(25,14)) and not s.finished and s.crystals==0)
	for tile in [Vector2i(11,14),Vector2i(23,14)]:
		await point_lake(tile,KEY_1);clock_until("sole pedestrian opens "+str(tile),func():return s.cells[tile] in ["rubble","floor"],90.)
	if prepare.is_valid():await prepare.call(drivers)
	var east:=[Vector2i(25,14),Vector2i(29,14),Vector2i(31,16),Vector2i(27,16),Vector2i(30,17)]
	for p in east:
		assert(s.revealed.has(p) and s.cells[p]=="crystal",str([p,s.cells[p],east.map(func(c):return [c,s.revealed.has(c),s.cells[c]])]));await point_lake(p,KEY_1)
		clock_until("sole miner opens eastern seam "+str(p),func():return s.piles.get(p,{}).get("crystal",0)==1,60.)
	clock_until("five separate eastern deposits are on the ground, not credited",func():return east.all(func(p):return s.piles.get(p,{}).get("crystal",0)==1),230.)
	var before:int=s.delivered_crystals;var seen:Dictionary={};var theft:Array=[]
	var on_resource:=func(cue,k):
		if cue=="pickup_crystal" and k==east[0] and s.monsters.any(func(m):return m.cell==k and m.has("rock_meal_remaining")):theft.append([k,s.elapsed_ticks])
	s.resource_handled.connect(on_resource)
	for i in 5:
		await load_one(drivers[i],east[i])
		var w:Dictionary=s.workers[drivers[i]]
		print("M25_PERSONAL_FREIGHT_ORDER ",[i,w.cell,w.state,w.pile_cell,s.message,g._selected_vehicle,g.world.truck_load_aim])
		assert(w.state=="collecting" and w.pile_cell==east[i] and w.get("truck_pickup_order",false),str([i,w.cell,w.state,w.pile_cell,east[i],s.message]))
	clock_until("five selected rigs reach five marked heaps",func():
		for i in 5:
			var w:Dictionary=s.workers[drivers[i]]
			if w.cargo_units==["crystal"] and not seen.has(i):seen[i]=w.cell
		return (seen.size()==4 and not theft.is_empty() and s.delivered_crystals==before+4) if expect_theft else seen.size()==5,135.)
	s.resource_handled.disconnect(on_resource)
	if expect_theft:
		assert(seen.size()==4 and not seen.has(0) and theft.size()==1 and s.workers[drivers[0]].cargo_units.is_empty() and s.crystals==4 and not s.finished and east.slice(1).all(func(k):return k in seen.values()),str([seen,theft,s.crystals]))
		print("M25_DISTANT_UNSTAGED_CONVOY_FOUR_RECEIPTS_FIRST_STOLEN ",theft," stock=",s.crystals," mining=",s.delivered_crystals);return
	assert(seen.size()==5,str([seen,s.piles,s.workers.filter(func(w):return w.vehicle=="small_truck").map(func(w):return [w.cell,w.state,w.cargo_units,w.pile_cell]),s.monsters.map(func(m):return [m.cell,m.state,m.den]),s.crystals,s.delivered_crystals]))
	assert(east==[seen[0],seen[1],seen[2],seen[3],seen[4]] and s.delivered_crystals==before and s.crystals==0,str([seen,s.crystals,s.delivered_crystals,before]))
	key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
	print("M25_FIVE_LOADED_IN_EAST_F5 t=",s.elapsed_ticks," pickups=",seen," carried=",s.workers.filter(func(w):return w.cargo_units==["crystal"]).size()," mined=",s.delivered_crystals)
