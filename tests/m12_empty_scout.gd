extends "res://tests/support/screen_player.gd"
const PAD:=Vector2i(2,9)
const SUPPORT:=Vector2i(2,7)
const Save=preload("res://game/mission_save.gd")
func check(ok:bool,desc:String)->bool:
	if not ok:
		push_error("EMPTY_SCOUT_FAILED "+desc);quit(1)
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
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		# QA unlock only; all resources, routes, construction and actions are normal.
		g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
		await launch_row(11);g.set_process(false)
		cell(Vector2i(2,8),KEY_3);cell(SUPPORT,KEY_5);cell(PAD,KEY_4)
		var stock:int=g.sim.crystals;var crew:int=g.sim.workers.size()
		if not check(stock>=1 and not g.sim.workers.any(func(w):return w.get("driver",false)),"start needs ordinary unqualified crew and stock"):return
		key(KEY_1)
		input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
		var b:Button=g.hud._tools["vehicle_empty_scout"][0]
		if not check(b.is_visible_in_tree() and not b.disabled,"empty purchase button hidden"):return
		input_click(b.get_global_rect().get_center());await process_frame
		if not check(g.mode=="vehicle_empty_scout","wrong mode"):return
		input_click(screen_cell(PAD));g._process(0.);await process_frame
		if not check(g.sim.parked_vehicles.size()==1 and g.sim.crystals==stock-1 and g.sim.workers.size()==crew and not g.sim.workers.any(func(w):return w.vehicle!=""),"vehicle did not arrive independently: "+str(g.sim.message)):return
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
		if not check(g.world.parked.has(bay) and g.world._empty_vehicle_arrivals.has(bay) and is_instance_valid(g.world._empty_vehicle_arrivals[bay].node),"real empty scene arrival"):return
		var rig:Node3D=g.world.parked[bay];var d:=rig.find_child("Driver",true,false) as Node3D
		if not check(d==null or not d.visible,"fake driver model"):return
		print("EMPTY_SCOUT_PAID bay=",bay," ore=",g.sim.ore," crystal ",stock,"->",g.sim.crystals," crew=",crew)
		if g.sim.crystals==0:
			input_click(screen_cell(PAD));g._process(0.)
			if not check(g.sim.parked_vehicles.size()==1 and g.sim.crystals==0 and g.sim.workers.size()==crew,"unpaid duplicate order"):return
		key(KEY_F5);print("EMPTY_SCOUT_SAVED")
	elif "board" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.current_id=="m12" and g.sim.parked_vehicles.size()==1 and g.world._empty_vehicle_arrivals.is_empty(),"cold empty arrival replay/restore"):return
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
		key(KEY_F5);print("EMPTY_SCOUT_DRIVER_REQUEST_SAVED")
	elif "finish" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0];var stock:int=g.sim.crystals
		if not check(g.sim.parked_vehicles[bay].get("driver_requested",false),"waiting request lost"):return
		if "dark" in args:
			if not check(not g.sim.structures[SUPPORT].powered and not g.sim.workers.any(func(w):return w.state=="training_driver"),"training began while unpowered"):return
			cell(SUPPORT,KEY_1);await process_frame
			input_click(g.hud._power_action.get_global_rect().get_center());await process_frame
			if not check(g.sim.structures[SUPPORT].powered,"support failed to re-energize"):return
		clock_until("trained driver mounts the ordered Scout",func():return g.sim.workers.any(func(w):return w.vehicle=="hover_scout"),45.)
		if not check(g.sim.workers.filter(func(w):return w.vehicle=="hover_scout" and w.get("driver",false) and w.get("vehicle_paid_crystals",0)==1).size()==1 and not g.sim.parked_vehicles.has(bay) and g.sim.crystals>=stock,"duplicate or second charge"):return
		print("EMPTY_SCOUT_GET_DRIVER_COLD_OK")
	elif "return" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0];var stock:int=g.sim.crystals
		if not check(select_empty(bay),"return parking click missed"):return
		if not check(g.hud._return_action.visible and not g.hud._return_action.disabled,"no empty scout return"):return
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		if not check(not g.sim.parked_vehicles.has(bay) and g.sim.crystals==stock and g.sim.piles[bay].return_crystal==1,"refund not a real pile"):return
		clock_until("refund physically delivered",func():return g.sim.crystals==stock+1,60.)
		print("EMPTY_SCOUT_RETURN_OK")
	g.queue_free();await process_frame;await process_frame;quit()
