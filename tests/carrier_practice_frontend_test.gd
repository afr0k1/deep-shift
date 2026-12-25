extends "res://tests/support/screen_player.gd"
# Authored logistics practice. Enter/Continue through the real menu; all
# resources, trainees, routes, shipments and transport are normal UI orders.
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const ID:=Campaign.CARRIER_PRACTICE_ID
const DOCK:=Vector2i(9,5)
const BERTH:=Vector2i(10,5)
const SUPPORT:=Vector2i(5,4)
const SUPER:=Vector2i(7,4)
const PAD:=Vector2i(4,4)
const PICKUP:=Vector2i(9,6)
const NEAR:=Vector2i(10,6)
const FAR:=Vector2i(12,6)
const LAND:=Vector2i(13,6)

func check(ok:bool, detail:String)->bool:
	if not ok:
		push_error("CARRIER_PRACTICE_FAILED "+detail)
		quit(1)
	return ok

func button(node:Node,caption:String)->Button:
	if node is Button and node.text==caption:return node
	for child in node.get_children():
		var result:=button(child,caption)
		if result!=null:return result
	return null

func practice(caption:String):
	var lessons:=button(g.menu._content,"Обучение")
	assert(lessons!=null)
	input_click(lessons.get_global_rect().get_center());await process_frame
	assert(g.menu._rows.size()==8)
	input_click(g.menu._rows[3].get_global_rect().get_center());await process_frame
	var launch:=button(g.menu._brief,caption)
	assert(launch!=null and not launch.disabled)
	assert(launch.position.y+launch.size.y<392)
	input_click(launch.get_global_rect().get_center());await process_frame
	g.set_process(false)

func act(mode:String,c:Vector2i):
	g.hud.select_mode(mode)
	g.world.tile_pressed.emit(c)
	g._process(0.)

func tick(n:int):
	for i in n:
		g.sim.advance(.05);g._update_fog()
	g._process(0.)

func until(done:Callable,detail:String,n:=2000)->bool:
	for i in n:
		if done.call():break
		g.sim.advance(.05);g._update_fog()
	g._process(0.)
	return check(done.call(),detail+" / "+str(g.sim.message))

func move(i:int,t:Vector2i)->bool:
	g.hud.select_mode("dig")
	if g.sim.workers[i].vehicle.is_empty():g.world.miner_pressed.emit(i)
	else:g.world.vehicle_pressed.emit(i)
	g.world.ground_command.emit(t)
	return until(func():return g.sim.workers[i].cell==t and g.sim.workers[i].state=="idle","move to "+str(t),700)

func toggle(c:Vector2i):
	act("dig",c)
	assert(g.hud._power_action.visible and not g.hud._power_action.disabled)
	input_click(g.hud._power_action.get_global_rect().get_center());await process_frame

func focus(c:Vector2i):
	if not g.radar.visible:key(KEY_M)
	g._process(0.)
	var at:Vector2=g.radar.panel.get_global_rect().position+g.radar._map_point(Vector2(c))*g.radar.panel.scale
	if g.radar.panel.get_global_rect().has_point(at):input_click(at)
	if g.radar.visible:key(KEY_M)
	g.world.render(g.sim,0.)

func buy():
	key(KEY_1)
	input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	input_click(g.hud._page_buttons.vehicles_heavy.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["vehicle_empty_carrier"][0]
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(g.mode=="vehicle_empty_carrier")
	focus(DOCK)
	var at:=screen_cell(DOCK)
	assert(at.is_finite())
	input_click(at);g._process(0.)

func pick_rig(rig:Node3D,c:Vector2i,i:int)->bool:
	key(KEY_1);focus(c)
	for turn in 12:
		g.world.render(g.sim,0.)
		var b:AABB=rig.get_meta("pick_bounds")
		for height in [.2,.45,.6,.8]:
			for x in [-.2,0.,.2]:
				for z in [-.3,0.,.3]:
					var at:Vector2=g.world.cam.unproject_position(rig.to_global(b.get_center()+Vector3(x,height,z)))
					if not root.get_visible_rect().has_point(at):continue
					var tile:Vector2i=g.world._pick(at)
					if (i<0 and g.world._pick_parked_vehicle(at,g.world._pick_distance_sq,tile)==c) or (i>=0 and g.world._pick_vehicle(at,g.world._pick_distance_sq,tile)==i):
						input_click(at);g._process(0.)
						if (i<0 and g._selected_parked==c) or (i>=0 and g._selected_vehicle==i):return true
		key(KEY_Q)
	return false

func pick_parked(c:Vector2i):
	assert(pick_rig(g.world.parked[c],c,-1),"physical parked carrier selection")

func pick_vehicle(i:int):
	assert(pick_rig(g.world.fleets[i],g.sim.workers[i].cell,i),"physical carrier selection")

func load_passenger(i:int,sailor:int):
	if g.sim.workers[i].vehicle.is_empty():g.world.miner_pressed.emit(i)
	else:g.world.vehicle_pressed.emit(i)
	g.world.vehicle_pressed.emit(sailor);g._process(0.)
	assert(g.hud._carrier_load.visible and not g.hud._carrier_load.disabled)
	input_click(g.hud._carrier_load.get_global_rect().get_center());await process_frame

func save():
	key(KEY_F5)
	assert(not Save.read_slot(g.PRACTICE_SLOTS[ID]).is_empty())

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "menu" in args:
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
			root.size=size
			g._show_menu();await process_frame
			await practice("Практика: грузовой паром")
			if not check(g.current_id==ID and g.sim.ore==12 and not g.sim.revealed.has(Campaign.CARRIER_PRACTICE_EXIT),"actual practice entry at "+str(size)):return
			print("CARRIER_PRACTICE_MENU_OK ",size)
		quit(0);return
	if "write" in args:
		assert(Campaign.catalog([]).size()==33 and Campaign.TRAINING.size()==8 and not Campaign.PLAYABLE.has(ID))
		await practice("Практика: грузовой паром")
		if not check(g.current_id==ID and g.sim.ore==12 and g.sim.crystals==10 and g.sim.workers.size()==4,"fresh author practice"):return
		if not check(g.hud._objective.text.contains("28 руды") and not g.sim.revealed.has(Campaign.CARRIER_PRACTICE_EXIT) and g.world.lesson_display_cell!=Campaign.CARRIER_PRACTICE_EXIT,"initial budget guidance must not expose far bank"):return
		print("CARRIER_INITIAL ",g.sim.structures," roads=",g.sim.roads," piles=",g.sim.piles," workers=",g.sim.workers.map(func(w):return w.cell))
		for p in [Vector2i(2,3),Vector2i(5,3),Vector2i(6,2)]:
			if not g.sim.revealed.has(p):
				if not move(0,Vector2i(5,3)):return
			act("collect",p)
		if not until(func():return g.sim.ore==57 and g.sim.crystals==14 and g.sim.workers.all(func(w):return w.state=="idle"),"physical 45 ore and 4 crystal collection",10000):return
		if not check(g.hud._objective.text.contains("Постройте станцию воздуха"),"collection changes guidance"):return
		print("CARRIER_COLLECTED ",g.sim.ore,"/",g.sim.crystals)
		act("support_station",SUPPORT)
		if not check(g.sim.structures.get(SUPPORT,{}).get("powered",false),"build support "+str(g.sim.message)):return
		if not move(0,Vector2i(7,5)):return
		if not move(0,Vector2i(8,5)):return
		if not move(0,Vector2i(8,6)):return
		act("docks",DOCK)
		if not until(func():return g.sim.structures.get(DOCK,{}).get("powered",false) and g.sim.workers.all(func(w):return w.cell!=DOCK and w.state=="idle"),"build oriented powered dock",4000):return
		var stock:int=g.sim.crystals
		await buy()
		if not check(g.sim.crystals==stock and g.sim.parked_vehicles.is_empty(),"Support I and no Super must reject"):return
		act("upgrade",SUPPORT)
		if not check(g.sim.structures[SUPPORT].level==2,"support upgraded"):return
		g.hud.select_mode("super_teleport")
		while g._dock_facing!=Vector2i.DOWN:g.hud.dock_orientation_requested.emit()
		act("super_teleport",SUPER)
		if not check(g.sim.structures.get(SUPER,{}).get("powered",false),"super II footprint built "+str(g.sim.message)):return
		stock=g.sim.crystals
		await buy()
		if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"Super I must reject"):return
		act("upgrade",SUPER)
		if not check(g.sim.structures[SUPER].level==2,"super upgraded"):return
		await toggle(SUPER);await buy()
		if not check(g.sim.crystals==stock and g.sim.parked_vehicles.is_empty(),"dark Super gate"):return
		await toggle(SUPER);await toggle(DOCK);await buy()
		if not check(g.sim.crystals==stock and g.sim.parked_vehicles.is_empty(),"dark dock gate"):return
		await toggle(DOCK);await toggle(SUPPORT);await buy()
		if not check(g.sim.crystals==stock and g.sim.parked_vehicles.is_empty(),"dark Support gate"):return
		await toggle(SUPPORT);await buy()
		if not check(g.sim.parked_vehicles.size()==1 and g.sim.parked_vehicles[BERTH].water_paid_crystals==4 and g.sim.crystals==stock-4 and g.sim.workers.all(func(w):return w.vehicle=="") and g.sim.ore==17,"paid boat and no invented crew; ore "+str(g.sim.ore)+" / "+str(g.sim.message)):return
		await buy()
		if not check(g.sim.crystals==stock-4 and g.sim.parked_vehicles.size()==1,"duplicate paid order"):return
		var rig:Node3D=g.world.parked.get(BERTH)
		if not check(rig!=null and rig.get_meta("vehicle")=="cargo_carrier" and rig.find_child("Driver",true,false)!=null and not rig.find_child("Driver",true,false).visible,"grounded model and hidden invented crew"):return
		save()
		var data:=Save.read_slot(g.PRACTICE_SLOTS[ID])
		var bad:=data.duplicate(true);bad.state.parked_vehicles[BERTH].water_paid_crystals=2
		if not check(Save._prepare(bad).is_empty(),"malformed receipt accepted"):return
		print("CARRIER_PAID_EMPTY ",stock,"->",g.sim.crystals," crew=",g.sim.workers.size())
	else:
		await practice("Продолжить паром")
		if not check(g.current_id==ID,"cold practice Continue"):return
		if "empty_return" in args:
			var stock:int=g.sim.crystals
			await toggle(DOCK);pick_parked(BERTH)
			if not check(g.hud._return_action.disabled,"dark empty hull return denied"):return
			await toggle(DOCK);pick_parked(BERTH)
			if not check(not g.hud._return_action.disabled,"empty hull return available"):return
			input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
			if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock and g.sim.piles[Vector2i(8,5)].return_crystal==4 and g.sim.workers.all(func(w):return w.vehicle==""),"empty hull returned without invented sailor or instant refund"):return
			act("collect",Vector2i(8,5))
			if not until(func():return g.sim.crystals==stock+4 and not g.sim.piles.has(Vector2i(8,5)),"actual empty hull recovery"):return
			save();print("CARRIER_EMPTY_RETURN_COLLECTED ",stock,"->",g.sim.crystals)
		elif "queue" in args:
			await toggle(DOCK)
			pick_parked(BERTH)
			if not check(g.hud._parking_action.visible and g.hud._parking_action.text=="Моряк","actual Get Sailor inspector"):return
			input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
			if not check(g.sim.parked_vehicles[BERTH].driver_requested and g.sim.workers.all(func(w):return w.state!="training_sailor"),"queued while dark"):return
			input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
			if not check(not g.sim.parked_vehicles[BERTH].has("driver_requested"),"cancel dark queue"):return
			input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
			save();print("CARRIER_COLD_DARK_QUEUE")
		elif "transit" in args:
			if not check(not g.sim.structures[DOCK].powered and g.sim.parked_vehicles[BERTH].driver_requested,"cold queue and dark dock"):return
			await toggle(DOCK)
			if not until(func():return g.sim.workers.any(func(w):return w.state=="boarding_parked"),"physical training and boarding transit",2000):return
			var i:int=g.sim.workers.find_custom(func(w):return w.state=="boarding_parked")
			if not check(g.sim.workers[i].sailor and g.sim.workers[i].vehicle=="" and g.sim.workers[i].cell!=DOCK and g.sim.workers[i].path.back()==DOCK,"trained actual foot route"):return
			await toggle(DOCK);tick(8)
			if not check(g.sim.workers[i].vehicle=="" and g.sim.parked_vehicles[BERTH].driver_requested and g.sim.workers[i].state!="boarding_parked","power cut in transit must requeue"):return
			save();print("CARRIER_DOCK_OUTAGE_REQUEUED")
		elif "board" in args:
			await toggle(DOCK)
			if not until(func():return g.sim.workers.any(func(w):return w.vehicle=="cargo_carrier"),"physical sailor aboard"):return
			var sailor:int=g.sim.workers.find_custom(func(w):return w.vehicle=="cargo_carrier")
			if not check(g.sim.parked_vehicles.is_empty() and g.sim.workers[sailor].water_paid_crystals==4 and g.sim.workers[sailor].ferry_home==BERTH and g.sim.workers.size()==4,"receipt and exact crew transferred"):return
			if not move(sailor,NEAR):return
			var stock:int=g.sim.crystals
			await buy()
			if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"away hull still reserves home"):return
			# Separate driver trained through normal air-station interaction.
			act("dig",SUPPORT);g.hud._transport_action.pressed.emit()
			if not until(func():return g.sim.workers.any(func(w):return w.vehicle=="" and w.get("driver",false) and w.state=="idle"),"physical driver training"):return
			act("vehicle_truck",PAD)
			if not until(func():return g.sim.workers.any(func(w):return w.vehicle=="small_truck" and w.state=="idle"),"commission ordinary small truck"):return
			var truck:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_truck")
			if not move(truck,PICKUP):return
			await load_passenger(truck,sailor)
			if not check(g.sim.workers[sailor].carrier_passenger==truck and g.sim.workers[truck].state=="carrier_stowed","truck loaded"):return
			var foot:int=g.sim.workers.find_custom(func(w):return w.vehicle=="" and w.state=="idle")
			if not move(foot,PICKUP):return
			await load_passenger(foot,sailor)
			if not check(g.sim.workers[sailor].carrier_foot_passenger==foot and g.sim.workers[foot].state=="carrier_stowed","independent foot seat"):return
			pick_vehicle(sailor)
			if not check(g.hud._return_action.disabled,"loaded boat cannot return"):return
			# Enter next revealed water; save while physically in transit.
			g.world.ground_command.emit(Vector2i(11,6));tick(2)
			if not check(g.sim.workers[sailor].state=="direct_move" and g.sim.workers[truck].pos==g.sim.workers[sailor].pos and g.sim.workers[foot].pos==g.sim.workers[sailor].pos,"both passengers move with ship"):return
			save();print("CARRIER_DOUBLE_CARGO_COLD_READY")
		elif "shore" in args:
			var sailor:int=g.sim.workers.find_custom(func(w):return w.vehicle=="cargo_carrier")
			var truck:int=g.sim.workers[sailor].carrier_passenger
			var foot:int=g.sim.workers[sailor].carrier_foot_passenger
			if not check(g.sim.workers[truck].state=="carrier_stowed" and g.sim.workers[foot].state=="carrier_stowed","cold preserved both slots"):return
			if not until(func():return g.sim.workers[sailor].cell==Vector2i(11,6) and g.sim.workers[sailor].state=="idle","saved voyage resumes"):return
			if not move(sailor,FAR):return
			pick_vehicle(sailor);g.world.ground_command.emit(LAND)
			if not check(g.sim.workers[truck].cell==LAND and g.sim.workers[foot].state=="carrier_stowed","truck unloaded first"):return
			g.world.ground_command.emit(LAND)
			if not check(g.sim.workers[foot].state=="carrier_stowed","occupied same shore rejects foot"):return
			if not move(truck,Vector2i(13,7)):return
			pick_vehicle(sailor);g.world.ground_command.emit(LAND)
			if not check(g.sim.workers[foot].cell==LAND and g.sim.workers[foot].state=="idle" and not g.sim.workers[sailor].has("carrier_passenger") and not g.sim.workers[sailor].has("carrier_foot_passenger") and not g.sim.finished,"two real unloads"):return
			save();print("CARRIER_TWO_UNLOADS")
		elif "finish" in args:
			var foot:int=g.sim.workers.find_custom(func(w):return w.vehicle=="" and w.cell==LAND)
			if not check(foot>=0,"cold unloaded miner"):return
			if not move(foot,Campaign.CARRIER_PRACTICE_EXIT):return
			if not check(g.sim.finished and g.hud._victory.visible and g.completed.is_empty(),"optional practice win, unchanged original campaign count"):return
			print("CARRIER_PRACTICE_WON")
		elif "return" in args:
			var sailor:int=g.sim.workers.find_custom(func(w):return w.vehicle=="cargo_carrier")
			pick_vehicle(sailor)
			if not check(g.hud._return_action.disabled,"open water return refused"):return
			if not move(sailor,BERTH):return
			await toggle(DOCK);pick_vehicle(sailor)
			if not check(g.hud._return_action.disabled,"dark return refused"):return
			await toggle(DOCK);pick_vehicle(sailor)
			if not check(g.hud._return_action.visible and not g.hud._return_action.disabled,"return button absent"):return
			var stock:int=g.sim.crystals
			input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
			if not check(g.sim.workers[sailor].vehicle=="" and g.sim.piles[Vector2i(8,5)].return_crystal==4 and g.sim.crystals==stock and g.sim.workers.size()==4,"four actual crystals as physical return pile"):return
			act("collect",Vector2i(8,5))
			if not until(func():return g.sim.crystals==stock+4 and not g.sim.piles.has(Vector2i(8,5)),"return stock physically collected"):return
			save();print("CARRIER_RETURN_COLLECTED ",stock,"->",g.sim.crystals)
			var foot:int=g.sim.workers.find_custom(func(w):return w.vehicle=="" and w.cell==LAND)
			if not check(foot>=0,"returned after ferry, foot still ashore"):return
			if not move(foot,Campaign.CARRIER_PRACTICE_EXIT):return
			if not check(g.sim.finished and g.hud._victory.visible and g.completed.is_empty(),"return must not invalidate physical crossing objective"):return
			print("CARRIER_RETURN_THEN_WIN")
	quit(0)
