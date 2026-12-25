extends "res://tests/support/screen_player.gd"
const PAD:=Vector2i(2,6)
const SUPPORT:=Vector2i(2,7)
const SHORE:=Vector2i(9,6)
const HARD:=Vector2i(10,6)
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
func check(ok:bool,desc:String)->bool:
	if not ok:push_error("EMPTY_SMALL_CUTTER_FAILED "+desc);quit(1)
	return ok
func act(mode:String,c:Vector2i):
	g.hud.select_mode(mode)
	g.world.tile_pressed.emit(c)
func tick(n:int):
	for i in n:g.sim.advance(.05);g._update_fog()
	g._process(0.)
func focus(c:Vector2i):
	if not g.radar.visible:key(KEY_M)
	g._process(0.)
	var p:Vector2=g.radar.panel.get_global_rect().position+g.radar._map_point(Vector2(c))*g.radar.panel.scale
	if g.radar.panel.get_global_rect().has_point(p):input_click(p)
	if g.radar.visible:key(KEY_M)
	g.world.render(g.sim,0.)
func toggle(c:Vector2i):
	act("dig",c);await process_frame
	if not check(g.hud._power_action.visible and not g.hud._power_action.disabled,"power inspection absent"):return
	input_click(g.hud._power_action.get_global_rect().get_center());await process_frame
func buy(quick:=false):
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	if quick:input_click(g.hud._page_buttons.vehicles_quick.get_global_rect().get_center());await process_frame
	var id:String="vehicle_small_laser_cutter" if quick else "vehicle_empty_small_cutter"
	var b:Button=g.hud._tools[id][0]
	if not check(b.is_visible_in_tree() and not b.disabled,"Small Laser Cutter purchase tool hidden"):return
	input_click(b.get_global_rect().get_center());await process_frame
	if not check(g.mode==id,"wrong Small Laser Cutter purchase mode"):return
	focus(PAD);input_click(screen_cell(PAD));g._process(0.);await process_frame
func pick_rig(rig:Node3D,worker:int=-1,parked_cell:Vector2i=PAD)->bool:
	key(KEY_1);focus(parked_cell if worker<0 else g.sim.workers[worker].cell)
	for turn in 48:
		if turn in [4,8,12]:
			var wheel:=InputEventMouseButton.new();wheel.position=root.get_visible_rect().get_center();wheel.button_index=MOUSE_BUTTON_WHEEL_UP;wheel.pressed=true;root.push_input(wheel,true)
		g.world.render(g.sim,0.)
		var b:AABB=rig.get_meta("pick_bounds")
		for y in [-.3,-.15,0.,.15,.3,.45,.6,.8]:
			for x in [-.2,0.,.2]:
				for z in [-.3,0.,.3]:
					var at:Vector2=g.world.cam.unproject_position(rig.to_global(b.get_center()+Vector3(x,y,z)))
					var tile:Vector2i=g.world._pick(at)
					if (worker<0 and g.world._pick_parked_vehicle(at,g.world._pick_distance_sq,tile)==parked_cell) or (worker>=0 and g.world._pick_vehicle(at,g.world._pick_distance_sq,tile)==worker):
						input_click(at)
						if (worker<0 and g._selected_parked==parked_cell) or (worker>=0 and g._selected_vehicle==worker):return true
		key(KEY_E)
	return false
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
		await launch_row(23);g.set_process(false)
		for a in [["reinforce",5,7],["power_station",3,7],["support_station",2,7],["teleport_pad",2,6],["energy_fence",4,8]]:act(a[0],Vector2i(a[1],a[2]))
		tick(105)
		for seam in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(10,2),Vector2i(12,2),Vector2i(3,4),Vector2i(5,4),Vector2i(7,4)]:act("dig",seam)
		tick(685)
		if not check(g.sim.crystals>=5 and g.sim.structures[PAD].powered and g.sim.structures[SUPPORT].powered and g.sim.structures[SUPPORT].level==1,"actual basic store, stock, power and Support I required"):return
		var stock:int=g.sim.crystals
		await buy()
		if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"regular Pad I must reject"):return
		act("upgrade",PAD)
		if not check(g.sim.structures[PAD].level==2,"regular Pad II upgraded"):return
		await toggle(SUPPORT);await buy()
		if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"dark Support denied"):return
		await toggle(SUPPORT);await toggle(PAD);await buy()
		if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"dark Pad denied"):return
		await toggle(PAD)
		if g.sim.auto_collect:
			if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
			input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		tick(45)
		stock=g.sim.crystals
		var ore:int=g.sim.ore;var crew:int=g.sim.workers.size()
		await buy()
		if not check(g.sim.parked_vehicles.size()==1 and g.sim.crystals==stock-3 and g.sim.ore==ore and g.sim.workers.size()==crew and g.sim.workers.all(func(w):return w.vehicle==""),"paid small cutter actual arrival "+str(g.sim.message)):return
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
		var rig:Node3D=g.world.parked.get(bay)
		if not check((bay-PAD).length_squared()==1 and rig!=null and rig.get_meta("vehicle")=="small_laser_cutter" and rig.get_meta("pick_bounds",AABB()).has_volume() and g.world._empty_vehicle_arrivals.has(bay),"actual free regular pad bay/model"):return
		var driver:Node3D=rig.find_child("Driver",true,false)
		if not check(driver!=null and not driver.visible and rig.find_child("BeamOrigin",true,false)!=null and rig.find_child("DrillHead",true,false)==null,"no invented crew or drill"):return
		key(KEY_F5);var data:Dictionary=Save.read_slot()
		if not check(data.state.parked_vehicles[bay].vehicle_paid_crystals==3 and not data.state.parked_vehicles[bay].has("on_super_pad"),"small pad receipt save"):return
		var bad:=data.duplicate(true);bad.state.parked_vehicles[bay].vehicle_paid_crystals=4
		if not check(Save._prepare(bad).is_empty(),"malformed small receipt accepted"):return
		print("EMPTY_SMALL_CUTTER_PAID ",stock,"->",g.sim.crystals," crew=",crew," bay=",bay)
	elif "queue" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
		if not check(g.sim.parked_vehicles.has(bay) and g.world._empty_vehicle_arrivals.is_empty(),"cold empty deck not retained"):return
		await toggle(SUPPORT)
		if not check(not g.sim.structures[SUPPORT].powered,"support must be unpowered"):return
		if not check(pick_rig(g.world.parked[bay],-1,bay),"actual deck model click missed"):return
		if not check(g.hud._parking_action.text=="Водитель" and not g.hud._parking_action.disabled,"Get Driver or deck power inspection absent"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.parked_vehicles[bay].get("driver_requested",false) and not g.sim.workers.any(func(w):return w.state=="training_driver"),"dark training occurred"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(not g.sim.parked_vehicles[bay].has("driver_requested"),"waiting cancellation failed"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.parked_vehicles[bay].get("driver_requested",false),"driver requeue failed"):return
		key(KEY_F5);print("EMPTY_SMALL_CUTTER_DRIVER_QUEUE_COLD_READY")
	elif "clear" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var stock:int=g.sim.crystals
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
		if not check(g.sim.parked_vehicles[bay].get("driver_requested",false) and not g.sim.structures[SUPPORT].powered,"cold queue/power lost"):return
		await toggle(SUPPORT)
		clock_until("trained driver boards actual small pad bay",func():return g.sim.workers.any(func(w):return w.vehicle=="small_laser_cutter"),50.)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_laser_cutter")
		if not check(index>=0 and g.sim.workers[index].get("driver",false) and g.sim.workers[index].get("independent_driver",false) and g.sim.workers[index].get("vehicle_paid_crystals",0)==3 and g.sim.crystals==stock and not g.sim.parked_vehicles.has(bay),"driver skills or receipt incorrect"):return
		print("EMPTY_SMALL_CUTTER_MOUNTED_COLD_OK")
		for c in [Vector2i(3,6),Vector2i(5,5),Vector2i(8,5)]:
			if not check(pick_rig(g.world.fleets[index],index),"mounted Small Laser Cutter screen pick missed"):return
			focus(c)
			var at:=screen_cell(c)
			for down in [true,false]:
				var e:=InputEventMouseButton.new();e.position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
			clock_until("Small Laser Cutter physically drives to "+str(c),func():return g.sim.workers[index].cell==c and g.sim.workers[index].state=="idle",35.)
			if not check(g.sim.workers[index].cell==c and g.sim.workers[index].state=="idle","Small Laser Cutter did not arrive"):return
		if not check(pick_rig(g.world.fleets[index],index),"actual cutter model pick"):return
		if not check(g.sim.revealed.has(SHORE),"firing post not surveyed"):return
		g.world.ground_command.emit(SHORE)
		clock_until("drive to surveyed firing post",func():return g.sim.workers[index].cell==SHORE and g.sim.workers[index].state=="idle",35.)
		if not check(g.sim.workers[index].cell==SHORE and g.sim.workers[index].state=="idle" and g.sim.cells[HARD]=="hard_rock","physical firing position missing"):return
		# This is a laser-only vehicle, not a reskinned mechanical drill.
		act("dig",HARD);tick(55)
		if not check(g.sim.cells[HARD]=="hard_rock" and g.sim.workers[index].state=="idle","laser vehicle must not perform ordinary drilling"):return
		if HARD in g.sim.queued:act("dig",HARD)
		key(KEY_F5);var data:=Save.read_slot()
		if not check(data.state.workers[index].cell==SHORE and data.state.cells[HARD]=="hard_rock","actual laser post save"):return
		print("EMPTY_SMALL_CUTTER_NO_DRILL_SAVED")
	elif "finish" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_laser_cutter")
		if not check(index>=0 and g.sim.workers[index].cell==SHORE and g.sim.cells[HARD]=="hard_rock","cold actual firing line"):return
		if not check(pick_rig(g.world.fleets[index],index),"cold small cutter pointer selection"):return
		var stock:int=g.sim.crystals
		act("crusher_beam",Vector2i(9,5))
		if not check(g.sim.crystals==stock and not g.sim.workers[index].has("crusher_pulses"),"invalid pulse must not debit"):return
		act("crusher_beam",HARD);g._process(0.)
		var first_face_ok:bool=(g.sim.cells[HARD]=="hard_rock" and is_equal_approx(g.sim.mobile_mining_work.get(HARD,0.0),7.0/200.0)) if g.sim.workers[index].get("progressive_mining",false) else g.sim.cells[HARD]=="floor"
		if not check(first_face_ok and g.sim.crystals==stock-1 and g.sim.workers[index].crusher_pulses==1 and g.sim.blast_count==0 and g.world.has_node("CrusherMiningPulse"),"actual small mining beam"):return
		key(KEY_F5)
		var data:=Save.read_slot()
		if not check(data.state.workers[index].crusher_pulses==1 and data.state.workers[index].vehicle_paid_crystals==3,"actual saved charge and receipt"):return
		print("EMPTY_SMALL_CUTTER_HARD_BEAM_SAVED ",stock,"->",g.sim.crystals," 1 pulse")
	elif "park" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_laser_cutter")
		if not check(index>=0 and g.sim.workers[index].crusher_pulses==1 and pick_rig(g.world.fleets[index],index),"cold beam charge and selected rig"):return
		var stock:int=g.sim.crystals
		if not check(g.hud._parking_action.visible and not g.hud._parking_action.disabled and g.hud._parking_action.text=="Выйти","actual exit UI missing"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.workers[index].vehicle=="" and not g.sim.workers[index].has("crusher_pulses") and g.sim.parked_vehicles[SHORE].crusher_pulses==1 and g.sim.parked_vehicles[SHORE].vehicle_paid_crystals==3 and g.sim.crystals==stock,"charge belongs to parked chassis, not miner"):return
		key(KEY_F5);var data:=Save.read_slot()
		if not check(data.state.parked_vehicles[SHORE].crusher_pulses==1,"parked charge save"):return
		var bad:=data.duplicate(true);bad.state.parked_vehicles[SHORE].crusher_pulses=2
		if not check(Save._prepare(bad).is_empty(),"bad parked charge accepted"):return
		var invalid:=data.duplicate(true)
		invalid.state.parked_vehicles[SHORE]["cutter_scanner"]=true
		if not check(Save._prepare(invalid).is_empty(),"small cutter must not acquire large scanner"):return
		print("EMPTY_SMALL_CUTTER_CHARGED_PARKED")
	elif "reboard" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.sim.parked_vehicles[SHORE].crusher_pulses==1 and pick_rig(g.world.parked[SHORE],-1,SHORE),"cold charged parked model"):return
		var stock:int=g.sim.crystals
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		clock_until("actual reboard after parking",func():return g.sim.workers.any(func(w):return w.vehicle=="small_laser_cutter"),30.)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_laser_cutter")
		if not check(index>=0 and g.sim.workers[index].driver and g.sim.workers[index].crusher_pulses==1 and g.sim.workers[index].vehicle_paid_crystals==3 and g.sim.crystals==stock and not g.sim.parked_vehicles.has(SHORE),"paid rig and charge restored without debit"):return
		print("EMPTY_SMALL_CUTTER_REBOARD_CHARGE_OK")
		# Spend the remaining purchased pulse on a genuinely surveyed second
		# wall after cold boarding, with no second crystal payment.
		if not check(pick_rig(g.world.fleets[index],index),"actual reboarded cutter pick"):return
		for approach in [Vector2i(10,5),Vector2i(11,5),Vector2i(12,5)]:
			if not check(g.sim.revealed.has(approach),"firing approach surveyed"):return
			g.world.ground_command.emit(approach)
			clock_until("drive to second firing line "+str(approach),func():return g.sim.workers[index].cell==approach and g.sim.workers[index].state=="idle",20.)
			if not check(g.sim.workers[index].cell==approach and g.sim.workers[index].state=="idle","physical second firing line"):return
		var second_wall:=Vector2i(13,5)
		if not check(g.sim.revealed.has(second_wall) and g.sim.cells[second_wall]=="wall" and pick_rig(g.world.fleets[index],index),"real second wall and visible cutter"):return
		act("crusher_beam",second_wall);g._process(0.)
		var second_face_ok:bool=(g.sim.cells[second_wall]=="wall" and is_equal_approx(g.sim.mobile_mining_work.get(second_wall,0.0),0.5)) if g.sim.workers[index].get("progressive_mining",false) else g.sim.cells[second_wall]=="floor"
		if not check(second_face_ok and g.sim.workers[index].crusher_pulses==0 and g.sim.crystals==stock,"paid second pulse after cold park must spend no extra crystal"):return
		print("EMPTY_SMALL_CUTTER_SECOND_PULSE_RETAINED")
		if not check(pick_rig(g.world.fleets[index],index) and not g.hud._return_action.disabled,"paid mounted return available"):return
		var refund_cell:Vector2i=g.sim.workers[index].cell
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.workers[index].vehicle=="" and g.sim.piles[refund_cell].return_crystal==3 and g.sim.crystals==stock,"physical mounted return"):return
		key(KEY_F5);print("EMPTY_SMALL_CUTTER_MOUNTED_REFUND_SAVED")
	elif "return" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var stock:int=g.sim.crystals
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
		if not check(pick_rig(g.world.parked[bay],-1,bay) and g.hud._return_action.visible and not g.hud._return_action.disabled,"paid empty return missing"):return
		var tile:Vector2i=g.sim.empty_vehicle_return_site(bay)
		if not check(tile==bay,"refund must be on actual dry bay"):return
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		if not check(not g.sim.parked_vehicles.has(bay) and g.sim.crystals==stock and g.sim.piles[tile].return_crystal==3,"small bay refund corrupt or instant"):return
		key(KEY_F5)
		if not check(Save.read_slot().state.piles[tile].return_crystal==3,"ground pile not saveable"):return
		print("EMPTY_SMALL_CUTTER_RETURN_PILE_SAVED ",tile)
	elif "collect" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var stock:int=g.sim.crystals
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		if not g.sim.auto_collect:input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		clock_until("three actual return crystals reach store",func():return g.sim.crystals==stock+3,50.)
		if not check(g.sim.crystals==stock+3,"refund not physically delivered"):return
		print("EMPTY_SMALL_CUTTER_RETURN_COLD_OK ",stock,"->",g.sim.crystals)
	g.queue_free();await process_frame;await process_frame;quit()
