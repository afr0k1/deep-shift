extends "res://tests/m24_dozer_field_bins_frontend_test.gd"
func dialog_click(b:Button):
	var d:Window=g._evacuation_dialog
	input_click(Vector2(d.position)+b.get_global_transform_with_canvas()*(b.size/2.));await process_frame;await process_frame
func mark_floor(p:Vector2i):
	key(KEY_G);assert(g.mode=="collect")
	g.world.focus_cell(p,8.,-.7);g.world.render(g.sim,0.)
	var pt:=screen_cell(p)
	for k in 20:
		if pt.is_finite() and not g.world._is_crew_pointer_blocked(pt):break
		key(KEY_Q);g.world.render(g.sim,0.);pt=screen_cell(p)
	assert(pt.is_finite() and not g.world._is_crew_pointer_blocked(pt))
	input_click(pt);g._process(0.);assert(g.sim.priority_order.has(p))
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var old:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var args:=OS.get_cmdline_user_args();var twin:bool="twin" in args
	assert(g.current_id=="m24" and not s.auto_collect)
	var units:=["crystal","crystal"] if twin else ["crystal","ore"];var stock:=[s.ore,s.crystals,s.delivered_crystals];var crew:int=s.active_worker_count()
	var flashes:Array=[];s.vehicle_teleported.connect(func(kind,p):if kind=="teleport_depart":flashes.append(p))
	if "warehouse" in args:
		assert(not s.workers.any(func(k):return k.vehicle=="loader_dozer") and g.world._departure_shimmers.is_empty())
		var sites:Array=[]
		for p in s.piles:
			if int(s.piles[p].get("return_crystal",0))==5:sites.append(p)
		assert(sites.size()==1)
		var primary:Vector2i=sites[0]
		assert(s.piles[primary].ore==(0 if twin else 1))
		if twin:
			for dir:Vector2i in Sim.DIRECTIONS:
				var p:=primary+dir
				if s.piles.get(p,{}).get("return_crystal",0)==1:sites.append(p);break
			assert(sites.size()==2)
		for p:Vector2i in sites:mark_floor(p)
		clock_until("all loose receipts physically arrive at warehouse",func():return s.crystals==stock[1]+(6 if twin else 5) and s.ore==stock[0]+(0 if twin else 1),170.)
		assert(s.delivered_crystals==stock[2] and s.active_worker_count()==crew and flashes.is_empty() and sites.all(func(p):return not s.piles.has(p)))
		print("LOADED_DOZER_WAREHOUSE_OK ",units," physical sites=",sites," warehouse ",stock," → ",[s.ore,s.crystals,s.delivered_crystals]);quit();return
	var i:int=s.workers.find_custom(func(k):return k.vehicle=="loader_dozer");assert(i>=0)
	var w:Dictionary=s.workers[i];assert(w.driver and s.dozer_has_cargo_kit(w) and s.vehicle_return_value(i)==4,str(w))
	if "cold" in args:
		assert(w.state=="truck_loaded_departure" and w.pos==old.state.workers[i].pos and w.cargo_units==units and w.get("refund_crystals",0)==units.count("crystal"))
		assert(not s.request_return_vehicle(i) and flashes.is_empty())
		var end:Vector2i=w.target;key(KEY_SPACE)
		for f in 30:g._process(1./30.)
		assert(flashes.is_empty() and w.pos==old.state.workers[i].pos);key(KEY_SPACE)
		clock_until("paid Dozer departs only on final dry point",func():return w.vehicle=="",5.)
		assert(w.cell==end and w.pos==Vector2(end) and w.driver and w.cargo_units.is_empty() and not w.has("vehicle_upgraded") and not w.has("vehicle_scanner") and not w.has("engine_upgraded") and not w.has("vehicle_paid_crystals") and not w.has("refund_crystals"))
		assert(s.piles[end]=={"ore":0 if twin else 1,"crystal":5,"return_crystal":5} and flashes==[end] and s.active_worker_count()==crew and [s.ore,s.crystals,s.delivered_crystals]==stock)
		if twin:assert(Sim.DIRECTIONS.any(func(dir):return s.piles.get(end+dir,{}).get("return_crystal",0)==1))
		assert(not s.request_return_vehicle(i));key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
		print("LOADED_DOZER_COLD_OK ",end," crew=",crew," cargo/receipt=",units,"+4, no instant credit");quit();return
	await select_truck(i)
	if twin:
		clock_until("pickup first receipt then drive a fraction back",func():return w.cargo_units==["crystal"] and w.pos.distance_to(Vector2(w.cell))>.12,25.)
		await arm("crystal");target(RECEIPT);assert(w.pile_kind=="crystal")
	clock_until("both bins leave pickup serving area",func():return w.cargo_units==units and w.state=="hauling" and w.pos.distance_to(Vector2(w.cell))>.12 and s.truck_field_unload_status(i)=="ready" and (not twin or not [RECEIPT,RECEIPT+Vector2i.LEFT].has(w.path.front())),65.)
	if "legacy" in args:
		assert(not s.resource_priority.has("dozer_cargo_recall") and not s.can_return_vehicle(i) and g.hud._return_action.disabled and s.truck_field_unload_status(i)=="ready")
		print("LOADED_DOZER_074_OK previous two-bin orders and unload remain, no mounted recall");quit();return
	assert(s.is_loaded_returnable_vehicle(i));clock_until("clear legal recall landing",func():return s.can_return_vehicle(i) and w.pos.distance_to(Vector2(w.cell))>.12,20.)
	var pos:Vector2=w.pos;var next:Vector2i=w.path.front();var snapshot:=[s.elapsed_ticks,w.duplicate(true),s.piles.duplicate(true)]
	var b:Button=g.hud._return_action;assert(b.is_visible_in_tree() and not b.disabled and g.hud._return_label.text=="Груз + 4 ЭК")
	input_click(b.get_global_rect().get_center());await process_frame
	assert(g._evacuation_dialog.visible and g._evacuation_dialog.title.contains("погрузчик") and g._evacuation_dialog.dialog_text.contains("ещё 4 ЭК") and g._evacuation_dialog.dialog_text.contains("руда: %d, кристаллы: %d"%[units.count("ore"),units.count("crystal")]))
	for f in 24:g._process(1./30.)
	await dialog_click(g._evacuation_dialog.get_cancel_button());assert(not g._evacuation_dialog.visible and snapshot==[s.elapsed_ticks,w,s.piles])
	input_click(b.get_global_rect().get_center());await process_frame;await dialog_click(g._evacuation_dialog.get_ok_button())
	assert(w.pos==pos and w.path==[next] and w.state=="truck_loaded_departure" and w.cargo_units==units and flashes.is_empty() and s.piles==snapshot[2] and [s.ore,s.crystals,s.delivered_crystals]==stock)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers[i]==w)
	for bad in ["missing","paid","bare","none","driver","refund","path"]:
		var x:=slot.duplicate(true);var q:Dictionary=x.state.workers[i]
		match bad:
			"missing":x.state.resource_priority.erase("dozer_cargo_recall")
			"paid":q.vehicle_paid_crystals=2
			"bare":q.erase("vehicle_upgraded")
			"none":q.erase("vehicle_paid_crystals")
			"driver":q.driver=false
			"refund":q.refund_crystals=3
			"path":q.path.append(s.base)
		assert(Save._prepare(x).is_empty(),bad)
	print("LOADED_DOZER_MODAL_F5_OK cancel preserved cargo, confirmation pending ",pos," → ",next," cargo=",units);quit()
