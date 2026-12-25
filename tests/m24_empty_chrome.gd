extends "res://tests/support/screen_player.gd"
const PAD:=Vector2i(3,9)
const SMALL_PAD:=Vector2i(2,6)
const SUPPORT:=Vector2i(2,7)
const WALL:=Vector2i(13,5)
const SHORE:=Vector2i(12,5)
const HARD:=Vector2i(10,6)
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
func check(ok:bool,desc:String)->bool:
	if not ok:push_error("EMPTY_CHROME_FAILED "+desc);quit(1)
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
	input_click(g.hud._page_buttons["vehicles_quick" if quick else "vehicles_heavy"].get_global_rect().get_center());await process_frame
	var id:String="vehicle_chrome_crusher" if quick else "vehicle_empty_chrome"
	var b:Button=g.hud._tools[id][0]
	if not check(b.is_visible_in_tree() and not b.disabled,"Chrome Crusher purchase tool hidden"):return
	input_click(b.get_global_rect().get_center());await process_frame
	if not check(g.mode==id,"wrong Chrome Crusher purchase mode"):return
	focus(PAD);input_click(screen_cell(PAD));g._process(0.);await process_frame
func pick_rig(rig:Node3D,worker:int=-1,parked_cell:Vector2i=PAD)->bool:
	key(KEY_1);focus(parked_cell if worker<0 else g.sim.workers[worker].cell)
	for turn in 12:
		g.world.render(g.sim,0.)
		var b:AABB=rig.get_meta("pick_bounds")
		for y in [.2,.45,.6,.8]:
			for x in [-.2,0.,.2]:
				for z in [-.3,0.,.3]:
					var at:Vector2=g.world.cam.unproject_position(rig.to_global(b.get_center()+Vector3(x,y,z)))
					var tile:Vector2i=g.world._pick(at)
					if (worker<0 and g.world._pick_parked_vehicle(at,g.world._pick_distance_sq,tile)==parked_cell) or (worker>=0 and g.world._pick_vehicle(at,g.world._pick_distance_sq,tile)==worker):
						input_click(at)
						if (worker<0 and g._selected_parked==parked_cell) or (worker>=0 and g._selected_vehicle==worker):return true
		key(KEY_Q)
	return false
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
		await launch_row(23);g.set_process(false)
		for a in [["reinforce",5,7],["power_station",3,7],["support_station",2,7],["teleport_pad",2,6],["upgrade",2,7],["energy_fence",4,8]]:act(a[0],Vector2i(a[1],a[2]))
		tick(105)
		for seam in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(10,2),Vector2i(12,2),Vector2i(3,4),Vector2i(5,4),Vector2i(7,4)]:act("dig",seam)
		tick(685)
		if not check(g.sim.crystals>=8 and g.sim.structures[Vector2i(3,7)].powered,"real stock/full generator missing "+str(g.sim.crystals)):return
		for tile in [Vector2i(4,9),Vector2i(4,10)]:
			for i in g.sim.workers.size():
				if g.sim.workers[i].cell in [tile,Vector2i(3,10),PAD]:
					act("dig",g.sim.workers[i].cell);g.world.miner_pressed.emit(i);g.world.ground_command.emit(Vector2i(1,8));tick(100)
			act("road",tile)
			if not check(g.sim.roads.get(tile,false),"deck route absent "+str(tile)+" "+str(g.sim.message)):return
		act("super_teleport",PAD)
		if not check(g.sim.structures.get(PAD,{}).get("super_facing")==Vector2i.RIGHT and g.sim.structures[PAD].powered,"actual full pad missing "+str(g.sim.message)+" stocks="+str(g.sim.ore)):return
		var stock:int=g.sim.crystals
		await buy()
		if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"Super I must reject upgrade-required rig"):return
		act("upgrade",PAD)
		if not check(g.sim.structures[PAD].level==2,"full Super must be genuinely upgraded, stock "+str(g.sim.ore)):return
		if not check(g.sim.structures[SMALL_PAD].level==1 and g.sim.structures[SUPPORT].level==2,"original regular pad I / Support II not present"):return
		await toggle(SUPPORT);await buy()
		if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"dark support accepted heavy purchase"):return
		await toggle(SUPPORT)
		await toggle(SMALL_PAD);await buy()
		if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"dark ordinary pad accepted heavy purchase"):return
		await toggle(SMALL_PAD)
		if g.sim.auto_collect:
			if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
			input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		tick(45)
		for i in g.sim.workers.size():
			if g.sim.workers[i].cell in [PAD,Vector2i(3,10),Vector2i(4,9),Vector2i(4,10)]:
				act("dig",g.sim.workers[i].cell);g.world.miner_pressed.emit(i);g.world.ground_command.emit(Vector2i(1,8));tick(100)
		stock=g.sim.crystals
		if not check(stock>=6 and g.sim.structures[PAD].powered,"insufficient real Chrome Crusher purchase budget "+str(stock)):return
		await toggle(PAD);await buy()
		if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"dark deck spent stock"):return
		await toggle(PAD)
		var ore:int=g.sim.ore;var crew:int=g.sim.workers.size()
		await buy()
		if not check(g.sim.parked_vehicles.size()==1 and g.sim.parked_vehicles.has(PAD) and g.sim.crystals==stock-5 and g.sim.ore==ore and g.sim.workers.size()==crew and not g.sim.workers.any(func(w):return w.vehicle!=""),"paid arrival failed "+str(g.sim.message)):return
		var rig:Node3D=g.world.parked.get(PAD)
		if not check(rig!=null and rig.get_meta("vehicle")=="chrome_crusher" and rig.get_meta("pick_bounds",AABB()).has_volume() and g.world._empty_vehicle_arrivals.has(PAD),"actual model/pad arrival missing"):return
		if not check(Vector2(rig.position.x,rig.position.z).distance_to(Vector2(3,9.5))<.015 and absf(rig.rotation.y-PI/2.)<.015,"deck pose incorrect"):return
		var driver:Node3D=rig.find_child("Driver",true,false)
		if not check(driver==null or not driver.visible,"invented driver"):return
		var after:int=g.sim.crystals
		await buy();await buy(true)
		if not check(g.sim.parked_vehicles.size()==1 and g.sim.crystals==after and g.sim.message.to_lower().contains("освободите"),"duplicate deck accepted"):return
		key(KEY_F5);var data:Dictionary=Save.read_slot()
		if not check(data.state.parked_vehicles[PAD].get("on_super_pad",false) and data.state.parked_vehicles[PAD].vehicle_paid_crystals==5,"paid deck save not valid"):return
		var bad:=data.duplicate(true);bad.state.parked_vehicles[PAD].erase("on_super_pad")
		if not check(Save._prepare(bad).is_empty(),"malformed parked vehicle on structure accepted"):return
		bad=data.duplicate(true);bad.state.parked_vehicles[PAD].vehicle_paid_crystals=4
		if not check(Save._prepare(bad).is_empty(),"malformed Chrome receipt accepted"):return
		print("EMPTY_CHROME_DECK_PAID ",stock,"->",after," crew=",crew," center=",rig.position)
	elif "queue" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.sim.parked_vehicles.has(PAD) and g.world._empty_vehicle_arrivals.is_empty(),"cold empty deck not retained"):return
		await toggle(SUPPORT)
		if not check(not g.sim.structures[SUPPORT].powered,"support must be unpowered"):return
		if not check(pick_rig(g.world.parked[PAD]),"actual deck model click missed"):return
		if not check(g.hud._parking_action.text=="Водитель" and not g.hud._parking_action.disabled and g.hud._power_action.visible,"Get Driver or deck power inspection absent"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.parked_vehicles[PAD].get("driver_requested",false) and not g.sim.workers.any(func(w):return w.state=="training_driver"),"dark training occurred"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(not g.sim.parked_vehicles[PAD].has("driver_requested"),"waiting cancellation failed"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.parked_vehicles[PAD].get("driver_requested",false),"driver requeue failed"):return
		key(KEY_F5);print("EMPTY_CHROME_DRIVER_QUEUE_COLD_READY")
	elif "clear" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var stock:int=g.sim.crystals
		if not check(g.sim.parked_vehicles[PAD].get("driver_requested",false) and not g.sim.structures[SUPPORT].powered,"cold queue/power lost"):return
		await toggle(SUPPORT)
		clock_until("trained driver boards actual heavy deck",func():return g.sim.workers.any(func(w):return w.vehicle=="chrome_crusher"),50.)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="chrome_crusher")
		if not check(index>=0 and g.sim.workers[index].get("driver",false) and g.sim.workers[index].get("independent_driver",false) and g.sim.workers[index].get("vehicle_paid_crystals",0)==5 and g.sim.crystals==stock and not g.sim.parked_vehicles.has(PAD),"driver skills or receipt incorrect"):return
		print("EMPTY_CHROME_MOUNTED_COLD_OK")
		for c in [Vector2i(3,6),Vector2i(5,5),Vector2i(8,5)]:
			if not check(pick_rig(g.world.fleets[index],index),"mounted Chrome Crusher screen pick missed"):return
			focus(c)
			var at:=screen_cell(c)
			for down in [true,false]:
				var e:=InputEventMouseButton.new();e.position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
			clock_until("Chrome Crusher physically drives to "+str(c),func():return g.sim.workers[index].cell==c and g.sim.workers[index].state=="idle",35.)
			if not check(g.sim.workers[index].cell==c and g.sim.workers[index].state=="idle","Chrome Crusher did not arrive"):return
		if not check(g.sim.revealed.has(HARD) and g.sim.cells[HARD]=="hard_rock","real hard seam not visible"):return
		focus(HARD);cell(HARD,KEY_1)
		clock_until("only qualified Chrome Crusher reaches the hard rock",func():return g.sim.workers[index].state=="digging" and g.sim.workers[index].target==HARD,30.)
		if not check(g.sim.workers[index].state=="digging" and g.sim.workers[index].target==HARD,"wrong drilling assignment"):return
		clock_until("real Chrome Crusher drill progress",func():return g.sim.workers[index].progress>=.15,60.)
		if not check(g.sim.workers[index].state=="digging" and g.sim.workers[index].progress>=.15 and g.sim.cells[HARD]=="hard_rock","active drill not reached"):return
		key(KEY_F5);var data:Dictionary=Save.read_slot()
		if not check(data.state.workers[index].state=="digging" and data.state.workers[index].get("independent_driver",false),"working receipt not saved"):return
		print("EMPTY_CHROME_HARD_ROCK_IN_PROGRESS_SAVED ",g.sim.workers[index].progress)
	elif "finish" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="chrome_crusher")
		if not check(index>=0 and g.sim.workers[index].state=="digging" and g.sim.workers[index].progress>=.15 and g.sim.workers[index].target==HARD,"cold active work not restored"):return
		clock_until("actual hard rock opened after cold continue",func():return g.sim.cells[HARD] in ["floor","rubble"] and g.sim.workers[index].state=="idle",210.)
		if not check(g.sim.cells[HARD] in ["floor","rubble"] and g.sim.workers[index].state=="idle","real cut not completed"):return
		print("EMPTY_CHROME_HARD_ROCK_COLD_OK t=",g.sim.elapsed_active_seconds())
		if not check(pick_rig(g.world.fleets[index],index),"mounted Crusher actual pick"):return
		# The three prior screen-click drives demonstrate native pointer routing.
		# The mining crew's survey boundary varies with collection timing, so
		# issue this next ordinary ground command through its Game input signal.
		# Never assign positions or reveal cells directly.
		print("CHROME_SURVEY before=",g.sim.workers[index].cell," target known=",g.sim.revealed.has(SHORE))
		if not g.sim.revealed.has(SHORE):
			for approach in [Vector2i(10,5),Vector2i(11,5)]:
				if not g.sim.revealed.has(approach):continue
				g.world.ground_command.emit(approach)
				clock_until("survey firing approach "+str(approach),func():return g.sim.workers[index].cell==approach and g.sim.workers[index].state=="idle",20.)
				if not check(g.sim.workers[index].cell==approach,"actual survey step missing"):return
		if not check(g.sim.revealed.has(SHORE),"firing line not surveyed"):return
		g.world.ground_command.emit(SHORE)
		clock_until("drive to surveyed firing line",func():return g.sim.workers[index].cell==SHORE and g.sim.workers[index].state=="idle",35.)
		if not check(g.sim.workers[index].cell==SHORE and g.sim.workers[index].state=="idle","physical firing line not reached"):return
		if not check(pick_rig(g.world.fleets[index],index),"select actual beam carrier"):return
		var stock:int=g.sim.crystals
		act("crusher_beam",Vector2i(12,4))
		if not check(g.sim.crystals==stock and not g.sim.workers[index].has("crusher_pulses"),"invalid beam must not debit"):return
		act("crusher_beam",WALL);g._process(0.)
		if not check(g.sim.cells[WALL]=="floor" and g.sim.crystals==stock-1 and g.sim.workers[index].crusher_pulses==3 and g.sim.blast_count==0 and g.world.has_node("CrusherMiningPulse"),"actual paid mining beam"):return
		key(KEY_F5)
		var data:=Save.read_slot()
		if not check(data.state.workers[index].crusher_pulses==3 and data.state.workers[index].vehicle_paid_crystals==5,"saved real charge and receipt"):return
		print("EMPTY_CHROME_HARD_BEAM_SAVED ",stock,"->",g.sim.crystals," 3 pulses")
	elif "park" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="chrome_crusher")
		if not check(index>=0 and g.sim.workers[index].crusher_pulses==3 and pick_rig(g.world.fleets[index],index),"cold beam charge and selected rig"):return
		var stock:int=g.sim.crystals
		if not check(g.hud._parking_action.visible and not g.hud._parking_action.disabled and g.hud._parking_action.text=="Выйти","actual exit UI missing"):return
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.workers[index].vehicle=="" and not g.sim.workers[index].has("crusher_pulses") and g.sim.parked_vehicles[SHORE].crusher_pulses==3 and g.sim.parked_vehicles[SHORE].vehicle_paid_crystals==5 and g.sim.crystals==stock,"charge belongs to parked chassis, not miner"):return
		key(KEY_F5);var data:=Save.read_slot()
		if not check(data.state.parked_vehicles[SHORE].crusher_pulses==3,"parked charge save"):return
		var bad:=data.duplicate(true);bad.state.parked_vehicles[SHORE].crusher_pulses=4
		if not check(Save._prepare(bad).is_empty(),"bad parked charge accepted"):return
		# Focused save-schema fixture, not a claim that the actual mission
		# purchased the workshop upgrades. The live slot above remains untouched.
		var equipped:=data.duplicate(true)
		equipped.state.parked_vehicles[SHORE].upgraded=true
		equipped.state.parked_vehicles[SHORE]["engine_upgraded"]=true
		var copy=Sim.new()
		if not check(Save.restore(copy,equipped),"upgraded parked chassis schema regression"):return
		copy.request_parked_board(index,SHORE)
		copy.advance(.05)
		if not check(copy.workers[index].vehicle=="chrome_crusher" and copy.workers[index].get("engine_upgraded",false) and copy.workers[index].get("vehicle_upgraded",false) and copy.workers[index].get("crusher_pulses",0)==3 and copy.workers[index].vehicle_paid_crystals==5,"fixture mounted kits/receipt/charge must persist"):return
		print("EMPTY_CHROME_PARKED_KITS_SCHEMA_FIXTURE_OK")
		print("EMPTY_CHROME_CHARGED_PARKED")
	elif "reboard" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.sim.parked_vehicles[SHORE].crusher_pulses==3 and pick_rig(g.world.parked[SHORE],-1,SHORE),"cold charged parked model"):return
		var stock:int=g.sim.crystals
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
		clock_until("actual reboard after parking",func():return g.sim.workers.any(func(w):return w.vehicle=="chrome_crusher"),30.)
		var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="chrome_crusher")
		if not check(index>=0 and g.sim.workers[index].driver and g.sim.workers[index].crusher_pulses==3 and g.sim.workers[index].vehicle_paid_crystals==5 and g.sim.crystals==stock and not g.sim.parked_vehicles.has(SHORE),"paid rig and charge restored without debit"):return
		print("EMPTY_CHROME_REBOARD_CHARGE_OK")
		if not check(pick_rig(g.world.fleets[index],index) and not g.hud._return_action.disabled,"paid mounted return available"):return
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		if not check(g.sim.workers[index].vehicle=="" and g.sim.piles[SHORE].return_crystal==5 and g.sim.crystals==stock,"physical mounted return"):return
		key(KEY_F5);print("EMPTY_CHROME_MOUNTED_REFUND_SAVED")
	elif "return" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var stock:int=g.sim.crystals
		if not check(pick_rig(g.world.parked[PAD]) and g.hud._return_action.visible and not g.hud._return_action.disabled,"heavy empty return missing"):return
		var tile:Vector2i=g.sim.empty_vehicle_return_site(PAD)
		if not check(tile in [Vector2i(4,9),Vector2i(4,10)],"refund not directed to real ground road"):return
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
		if not check(not g.sim.parked_vehicles.has(PAD) and g.sim.crystals==stock and g.sim.piles[tile].return_crystal==5 and not g.sim.piles.has(PAD),"deck refund corrupt or instant"):return
		key(KEY_F5)
		if not check(Save.read_slot().state.piles[tile].return_crystal==5,"ground pile not saveable"):return
		print("EMPTY_CHROME_RETURN_PILE_SAVED ",tile)
	elif "collect" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		var stock:int=g.sim.crystals
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		if not g.sim.auto_collect:input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		clock_until("five actual return crystals reach store",func():return g.sim.crystals==stock+5,50.)
		if not check(g.sim.crystals==stock+5,"refund not physically delivered"):return
		print("EMPTY_CHROME_RETURN_COLD_OK ",stock,"->",g.sim.crystals)
	g.queue_free();await process_frame;await process_frame;quit()
