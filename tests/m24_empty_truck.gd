extends "res://tests/support/screen_player.gd"
const PAD:=Vector2i(1,8)
const SUPPORT:=Vector2i(2,8)
const Save=preload("res://game/mission_save.gd")
func check(ok:bool,desc:String)->bool:
	if not ok:
		push_error("EMPTY_TRUCK_FAILED "+desc);quit(1)
	return ok
func select_empty(c:Vector2i)->bool:
	key(KEY_1)
	g.world.render(g.sim,0.)
	var rig:Node3D=g.world.parked.get(c)
	if rig==null:return false
	for y in [.34,.52,.7,1.,.1]:
		for x in [0.,.20,-.20]:
			var p:Vector2=g.world.cam.unproject_position(rig.global_position+Vector3(x,y,0.))
			var tile:Vector2i=g.world._pick(p)
			if g.world._pick_parked_vehicle(p,g.world._pick_distance_sq,tile)==c:
				input_click(p)
				if g._selected_parked==c:return true
	return false
func select_truck(i:int)->bool:
	key(KEY_1)
	for turn in 12:
		g.world.render(g.sim,0.)
		var rig:Node3D=g.world.fleets.get(i)
		if rig==null:return false
		for y in [.34,.52,.7,1.,.1,1.3]:
			for x in [0.,.20,-.20,.38,-.38,.55,-.55]:
				for z in [0.,.22,-.22,.44,-.44]:
					var p:Vector2=g.world.cam.unproject_position(rig.global_position+Vector3(x,y,z))
					var tile:Vector2i=g.world._pick(p)
					if g.world._pick_vehicle(p,g.world._pick_distance_sq,tile)==i:
						input_click(p)
						if g._selected_vehicle==i:return true
		key(KEY_Q)
	return false
func right_click(p:Vector2):
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		# QA unlock only; all resources, routes, construction and actions are normal.
		g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
		await launch_row(23);g.set_process(false)
		cell(Vector2i(3,7),KEY_3);cell(SUPPORT,KEY_5);cell(PAD,KEY_4)
		var stock:int=g.sim.crystals;var crew:int=g.sim.workers.size()
		# Save the real starting ore for the logistics branch, not artificial inventory.
		if g.sim.auto_collect:
			if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
			input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		if not check(not g.sim.auto_collect,"auto collection must be temporarily off"):return
		# The purchase itself must reject an unpowered support station.
		cell(SUPPORT,KEY_1);await process_frame
		input_click(g.hud._power_action.get_global_rect().get_center());await process_frame
		if not check(not g.sim.structures[SUPPORT].powered,"power switch did not disable station"):return
		input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
		input_click(g.hud._tools["vehicle_empty_truck"][0].get_global_rect().get_center());await process_frame
		input_click(screen_cell(PAD));g._process(0.);await process_frame
		if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"dark purchase charged funds"):return
		cell(SUPPORT,KEY_1);await process_frame
		input_click(g.hud._power_action.get_global_rect().get_center());await process_frame
		if not check(stock>=2 and not g.sim.workers.any(func(w):return w.get("driver",false)),"start needs ordinary unqualified crew and stock"):return
		key(KEY_1)
		input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
		var b:Button=g.hud._tools["vehicle_empty_truck"][0]
		if not check(b.is_visible_in_tree() and not b.disabled,"empty purchase button hidden"):return
		input_click(b.get_global_rect().get_center());await process_frame
		if not check(g.mode=="vehicle_empty_truck","wrong mode"):return
		input_click(screen_cell(PAD));g._process(0.);await process_frame
		if not check(g.sim.parked_vehicles.size()==1 and g.sim.crystals==stock-2 and g.sim.workers.size()==crew and not g.sim.workers.any(func(w):return w.vehicle!=""),"vehicle did not arrive independently: "+str(g.sim.message)):return
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
		if not check(g.world.parked.has(bay) and g.world._empty_vehicle_arrivals.has(bay) and is_instance_valid(g.world._empty_vehicle_arrivals[bay].node),"real empty scene arrival"):return
		var rig:Node3D=g.world.parked[bay];var d:=rig.find_child("Driver",true,false) as Node3D
		if not check(d==null or not d.visible,"fake driver model"):return
		print("EMPTY_TRUCK_PAID bay=",bay," ore=",g.sim.ore," crystal ",stock,"->",g.sim.crystals," crew=",crew)
		if g.sim.crystals<2:
			input_click(screen_cell(PAD));g._process(0.)
			if not check(g.sim.parked_vehicles.size()==1 and g.sim.crystals==stock-2 and g.sim.workers.size()==crew,"unpaid duplicate order"):return
		key(KEY_F5)
		var data:Dictionary=Save.read_slot()
		if not check(data.state.parked_vehicles[bay].get("independent_driver",false),"new paid truck receipt absent from disk"):return
		var corrupt:=data.duplicate(true);corrupt.state.parked_vehicles[bay].vehicle_paid_crystals=1
		if not check(Save._prepare(corrupt).is_empty(),"malformed one-crystal independent truck accepted"):return
		print("EMPTY_TRUCK_SAVED")
	elif "board" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.current_id=="m24" and g.sim.parked_vehicles.size()==1 and g.world._empty_vehicle_arrivals.is_empty(),"cold empty arrival replay/restore"):return
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
		if "dark" in args:
			cell(SUPPORT,KEY_1);await process_frame
			input_click(g.hud._power_action.get_global_rect().get_center());await process_frame
			if not check(not g.sim.structures[SUPPORT].powered,"support must be unpowered"):return
		if not check(select_empty(bay),"parking click missed"):return
		if not check(g.hud._parking_action.text=="Водитель" and not g.hud._parking_action.disabled,"Get Driver unavailable"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		var expected_training:=0 if "dark" in args else 1
		if not check(g.sim.parked_vehicles[bay].get("driver_requested",false) and g.sim.workers.filter(func(w):return w.state=="training_driver").size()==expected_training,"training state does not match power"):return
		if not check(g.hud._parking_action.text=="Отменить","waiting cancellation absent"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(not g.sim.parked_vehicles[bay].has("driver_requested"),"waiting driver not cancelled"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.parked_vehicles[bay].get("driver_requested",false),"waiting driver not requeued"):return
		key(KEY_F5);print("EMPTY_TRUCK_DRIVER_REQUEST_SAVED")
	elif "finish" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0];var stock:int=g.sim.crystals
		if not check(g.sim.parked_vehicles[bay].get("driver_requested",false),"waiting request lost"):return
		if "dark" in args:
			if not check(not g.sim.structures[SUPPORT].powered and not g.sim.workers.any(func(w):return w.state=="training_driver"),"training began while unpowered"):return
			cell(SUPPORT,KEY_1);await process_frame
			input_click(g.hud._power_action.get_global_rect().get_center());await process_frame
			if not check(g.sim.structures[SUPPORT].powered,"support failed to re-energize"):return
		clock_until("trained driver mounts the ordered Truck",func():return g.sim.workers.any(func(w):return w.vehicle=="small_truck"),45.)
		if not check(g.sim.workers.filter(func(w):return w.vehicle=="small_truck" and w.get("driver",false) and w.get("vehicle_paid_crystals",0)==2 and w.get("independent_driver",false)).size()==1 and not g.sim.parked_vehicles.has(bay) and g.sim.crystals>=stock,"duplicate or second charge"):return
		print("EMPTY_TRUCK_GET_DRIVER_COLD_OK")
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_truck")
		var loads:=[];var drops:=[]
		g.sim.resource_handled.connect(func(c,p):if c=="truck_load_ore":loads.append(p))
		g.sim.truck_unloaded.connect(func(i,units,_when):if i==index:drops.append(units.duplicate()))
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		if not g.sim.auto_collect:input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		clock_until("new Truck unloads actual ore",func():return not drops.is_empty(),30.)
		if not check(not loads.is_empty() and drops[0].count("ore")>=1,"no physically loaded and dumped ore"):return
		if g.sim.auto_collect:input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		clock_until("truck completes current load",func():return g.sim.workers[index].state=="idle",20.)
		print("EMPTY_TRUCK_FREIGHT_OK loads=",loads.size()," first unload=",drops[0])
		# Persist the typed receipt and license through the driver occupying a vehicle.
		key(KEY_F5)
		var data:Dictionary=Save.read_slot()
		if not check(data.state.workers[index].get("independent_driver",false),"mounted truck receipt not saved"):return
		var corrupt:=data.duplicate(true);corrupt.state.workers[index].erase("driver")
		if not check(Save._prepare(corrupt).is_empty(),"malformed unlicensed mounted independent truck accepted"):return
	elif "mounted" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_truck")
		if not check(index>=0 and g.sim.workers[index].get("independent_driver",false) and g.sim.workers[index].get("driver",false),"cold mounted license lost"):return
		var stock:int=g.sim.crystals
		var parking:=Vector2i(1,6)
		if not check(select_truck(index),"cannot pick real visible truck"):return
		right_click(screen_cell(parking));await process_frame
		clock_until("truck moved to dry parking",func():return g.sim.workers[index].state=="idle" and g.sim.workers[index].cell==parking,30.)
		if not check(select_truck(index) and g.hud._parking_action.text=="Выйти" and not g.hud._parking_action.disabled,"cannot dismount truck"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.parked_vehicles.get(parking,{}).get("independent_driver",false) and not g.sim.workers[index].has("independent_driver"),"receipt flag did not move onto parked truck"):return
		if not check(select_empty(parking),"cannot reselect real parked truck"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		clock_until("original driver reboards",func():return g.sim.workers[index].vehicle=="small_truck",15.)
		if not check(g.sim.workers[index].get("independent_driver",false) and g.sim.crystals==stock and not g.sim.parked_vehicles.has(parking),"reboard charged again or duplicated"):return
		print("EMPTY_TRUCK_COLD_REPARK_OK")
	elif "return" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0];var stock:int=g.sim.crystals
		if not check(select_empty(bay),"return parking click missed"):return
		if not check(g.hud._return_action.visible and not g.hud._return_action.disabled,"no empty truck return"):return
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		if not check(not g.sim.parked_vehicles.has(bay) and g.sim.crystals==stock and g.sim.piles[bay].return_crystal==2,"refund not a real pile"):return
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		if not g.sim.auto_collect:input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		clock_until("refund physically delivered",func():return g.sim.crystals==stock+2,60.)
		print("EMPTY_TRUCK_RETURN_OK")
	g.queue_free();await process_frame;await process_frame;quit()
