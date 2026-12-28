extends "res://tests/support/screen_player.gd"
const PAD:=Vector2i(4,10)
const DOCK:=Vector2i(3,10)
const LAND:=Vector2i(2,10)
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
func check(ok:bool,desc:String)->bool:
	if not ok:push_error("EMPTY_RIDER_FAILED "+desc);quit(1)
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
	var id:String="vehicle_rider" if quick else "vehicle_empty_rider"
	var b:Button=g.hud._tools[id][0]
	if not check(b.is_visible_in_tree() and not b.disabled,"Rider purchase tool hidden"):return
	input_click(b.get_global_rect().get_center());await process_frame
	if not check(g.mode==id,"wrong Rider purchase mode"):return
	focus(DOCK);input_click(screen_cell(DOCK));g._process(0.);await process_frame
func pick_rig(rig:Node3D,worker:int=-1)->bool:
	key(KEY_1);focus(PAD if worker<0 else g.sim.workers[worker].cell)
	for turn in 12:
		g.world.render(g.sim,0.)
		var b:AABB=rig.get_meta("pick_bounds")
		for y in [.2,.45,.6,.8]:
			for x in [-.2,0.,.2]:
				for z in [-.3,0.,.3]:
					var at:Vector2=g.world.cam.unproject_position(rig.to_global(b.get_center()+Vector3(x,y,z)))
					var tile:Vector2i=g.world._pick(at)
					if (worker<0 and g.world._pick_parked_vehicle(at,g.world._pick_distance_sq,tile)==PAD) or (worker>=0 and g.world._pick_vehicle(at,g.world._pick_distance_sq,tile)==worker):
						input_click(at)
						if (worker<0 and g._selected_parked==PAD) or (worker>=0 and g._selected_vehicle==worker):return true
		key(KEY_Q)
	return false
func move_at(c:Vector2i):
	focus(c);var at:=screen_cell(c)
	assert(at.is_finite())
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
# Isolated simulated geometry: verify the guards for a paid removable dock.
# The production M11 test below still uses real HUD, mining, construction and saves.
func berth_guard()->bool:
	var sim=Sim.new()
	var dock:=Vector2i(3,1)
	var wet:=Vector2i(4,1)
	sim.load_mission({"rows":["BW..~~","....~~","W...~~"],"goal":99,"ore":30,"crystals":12,"collect_piles":true,"auto_collect":false,"strict_sailor":true,"classic_building_return":true})
	sim.action_at(Vector2i(0,1),"power_station")
	sim.action_at(Vector2i(1,1),"teleport_pad")
	sim.action_at(Vector2i(2,1),"road")
	if not check(sim.request_oriented_dock(dock,Vector2i.RIGHT),"guard fixture dock could not build"):return false
	for j in 1600:
		sim.advance(.05)
		if sim.structures.has(dock) and sim.workers.all(func(w):return w.cell!=dock and dock not in w.path):break
	if not check(sim.structures.get(dock,{}).get("powered",false) and sim.building_return_value(dock)==Vector2i(8,1) and sim.building_return_error(dock).is_empty(),"guard fixture dock not powered/removable "+str(sim.message)):return false
	var stock:int=sim.crystals
	# Synthetic conflict only, not a claim that the M11 map has a stranded worker on water.
	sim.stranded.append(wet)
	if not check(sim.request_empty_rider(dock)==Sim.NONE and sim.crystals==stock and sim.parked_vehicles.is_empty(),"occupied rescue tile accepted launch"):return false
	sim.stranded.erase(wet)
	if not check(sim.request_empty_rider(dock)==wet and sim.crystals==stock-2,"guard fixture paid hull missing"):return false
	if not check(sim.building_return_error(dock).contains("катер") and not sim.request_return_building(dock) and sim.structures.has(dock) and sim.parked_vehicles.has(wet),"paid dock improperly removed under empty hull"):return false
	if not check(sim.request_return_empty_vehicle(wet) and sim.building_return_error(dock).is_empty() and sim.request_return_building(dock),"proper sequential vessel/dock return failed "+str(sim.message)):return false
	if not check(sim.piles[Vector2i(2,1)].return_crystal==2 and sim.piles[dock].return_crystal==1 and sim.crystals==stock-2,"duplicated/inventory return instead of two physical receipts"):return false
	print("EMPTY_RIDER_BERTH_GUARDS_OK: rescue tile blocked, paid dock held by hull, separate physical 2+1 crystal piles")
	return true
func go():
	if "guard" in OS.get_cmdline_user_args():
		if berth_guard():quit(0)
		return
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		assert(Campaign.entry("m11",g.completed).unlocked)
		await launch_row(10);g.set_process(false)
		if not check(g.current_id=="m11","wrong mission"):return
		for c in [Vector2i(2,6),Vector2i(4,6),Vector2i(6,6),Vector2i(5,7),Vector2i(6,8),Vector2i(5,9)]:act("dig",c)
		for j in 1150:
			if g.sim.crystals==6 or g.sim.failed:break
			g.sim.advance(.05);g._update_fog()
		if not check(g.sim.crystals==6 and not g.sim.failed,"the first six actual receipts missing"):return
		for c in [Vector2i(3,3),Vector2i(5,3),Vector2i(7,5),Vector2i(8,7)]:
			if not check(g.sim.revealed.has(c),"ordinary remaining crystal unseen "+str(c)):return
			act("dig",c)
		for i in 1150:
			if g.sim.crystals==10 or g.sim.failed:break
			g.sim.advance(.05);g._update_fog()
		if not check(g.sim.crystals==10 and not g.sim.failed,"real mined stock missing "+str(g.sim.crystals)):return
		for a in [["power_station",2,8],["support_station",2,7],["teleport_pad",2,9],["road",2,10]]:act(a[0],Vector2i(a[1],a[2]))
		g.hud.select_mode("docks");g.hud.dock_orientation_requested.emit()
		if not check(g.world.dock_preview_enabled and g._dock_facing==Vector2i.RIGHT,"full dock direction"):return
		act("docks",DOCK)
		if not check(g.sim.construction_sites.has(DOCK),"dock site "+str(g.sim.message)):return
		for i in 1500:
			g.sim.advance(.05);g._update_fog()
			if g.sim.structures.has(DOCK) and g.sim.workers.all(func(w):return w.cell!=DOCK) and g.sim.workers.any(func(w):return w.state=="idle"):break
		g._process(0.)
		if not check(g.sim.structures.get(DOCK,{}).get("powered",false),"actual dock not powered"):return
		var stock:int=g.sim.crystals;var ore:int=g.sim.ore;var crew:int=g.sim.workers.size()
		await toggle(DOCK);await buy()
		if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock,"dark dock spent resources"):return
		await toggle(DOCK);await buy()
		if not check(g.sim.parked_vehicles.size()==1 and g.sim.parked_vehicles.has(PAD) and g.sim.crystals==stock-2 and g.sim.ore==ore and g.sim.workers.size()==crew and g.sim.workers.all(func(w):return w.vehicle==""),"paid empty boat missing "+str(g.sim.message)):return
		var rig:Node3D=g.world.parked.get(PAD)
		if not check(rig!=null and rig.get_meta("vehicle")=="rapid_rider" and absf(rig.position.y+.009)<.0001 and absf(rig.rotation.y-PI/2.)<.01 and g.world._empty_vehicle_arrivals.has(PAD),"real empty berth model/pose absent"):return
		for seat in ["Driver","Passenger"]:
			var n:=rig.find_child(seat,true,false) as Node3D
			if not check(n==null or not n.visible,"invented crew "+seat):return
		await buy();await buy(true)
		if not check(g.sim.parked_vehicles.size()==1 and g.sim.crystals==stock-2 and g.sim.workers.all(func(w):return w.state!="launching"),"duplicate purchase"):return
		key(KEY_F5);var data:Dictionary=Save.read_slot()
		if not check(not data.is_empty() and data.state.parked_vehicles[PAD].water_paid_crystals==2,"valid real paid hull save"):return
		var bad:=data.duplicate(true);bad.state.parked_vehicles[PAD].water_paid_crystals=4
		if not check(Save._prepare(bad).is_empty(),"malformed receipt accepted"):return
		bad=data.duplicate(true);bad.state.parked_vehicles[PAD].dock_origin=Vector2i(3,8)
		if not check(Save._prepare(bad).is_empty(),"malformed dock accepted"):return
		bad=data.duplicate(true);bad.state.stranded.append(PAD)
		if not check(Save._prepare(bad).is_empty(),"conflicting rescue tile accepted as paid berth"):return
		print("EMPTY_RIDER_PAID ",stock,"->",g.sim.crystals," crew=",crew," model=",rig.position)
	else:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.current_id=="m11","cold Continue wrong mission"):return
		if "queue" in args:
			if not check(g.sim.parked_vehicles.has(PAD) and g.world._empty_vehicle_arrivals.is_empty(),"cold empty boat not present"):return
			await toggle(DOCK)
			if not check(pick_rig(g.world.parked[PAD]) and g.hud._parking_action.text=="Моряк" and not g.hud._parking_action.disabled,"actual boat Get Sailor missing"):return
			input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
			if not check(g.sim.parked_vehicles[PAD].get("driver_requested",false) and not g.sim.workers.any(func(w):return w.state=="training_sailor"),"training despite dark dock"):return
			if not check(g.hud._return_action.disabled,"return enabled at dark dock"):return
			input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
			if not check(not g.sim.parked_vehicles[PAD].has("driver_requested"),"cancel failed"):return
			input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
			if not check(g.sim.parked_vehicles[PAD].get("driver_requested",false),"requeue failed"):return
			key(KEY_F5);print("EMPTY_RIDER_SAILOR_QUEUE_COLD_READY")
		elif "transit" in args:
			if not check(g.sim.parked_vehicles[PAD].get("driver_requested",false) and not g.sim.structures[DOCK].powered,"cold power/queue lost"):return
			await toggle(DOCK)
			clock_until("sailor physically walks to quay",func():return g.sim.workers.any(func(w):return w.state=="boarding_parked"),20.)
			var i:int=g.sim.workers.find_custom(func(w):return w.state=="boarding_parked")
			if not check(i>=0 and g.sim.workers[i].get("sailor",false) and g.sim.workers[i].vehicle=="" and g.sim.workers[i].cell!=DOCK and g.sim.workers[i].path.back()==DOCK and g.sim.workers[i].target==PAD,"no physical foot route to real quay"):return
			key(KEY_F5)
			var save:Dictionary=Save.read_slot()
			if not check(save.state.workers[i].state=="boarding_parked" and save.state.parked_vehicles.has(PAD),"walking sailor not saved"):return
			print("EMPTY_RIDER_TRANSIT_SAVED ",g.sim.workers[i].cell," -> ",g.sim.workers[i].path)
		elif "outage" in args:
			if not check(g.sim.workers.any(func(w):return w.state=="boarding_parked" and w.target==PAD),"cold sailor walking state lost"):return
			await toggle(DOCK)
			clock_until("power loss prevents physical embarkation",func():return g.sim.parked_vehicles[PAD].get("driver_requested",false),20.)
			if not check(g.sim.parked_vehicles[PAD].get("driver_requested",false) and g.sim.workers.all(func(w):return w.vehicle=="") and g.sim.workers.any(func(w):return w.get("sailor",false)),"power loss wrongly embarked or lost sailor"):return
			key(KEY_F5);print("EMPTY_RIDER_DARK_TRANSIT_COLD_READY")
		elif "board" in args:
			if not check(g.sim.parked_vehicles[PAD].get("driver_requested",false) and not g.sim.structures[DOCK].powered,"cold power/queue lost"):return
			await toggle(DOCK)
			var stock:int=g.sim.crystals
			clock_until("sailor course and real boarding",func():return g.sim.workers.any(func(w):return w.vehicle=="rapid_rider"),35.)
			var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider")
			if not check(index>=0 and g.sim.workers[index].get("sailor",false) and g.sim.workers[index].get("water_paid_crystals",0)==2 and g.sim.workers[index].cell==PAD and not g.sim.parked_vehicles.has(PAD) and g.sim.crystals==stock,"boarding missing/wrong receipt"):return
			if not check(pick_rig(g.world.fleets[index],index),"mounted boat screen pick missed"):return
			var next:=Vector2i(5,10)
			if not check(g.sim.revealed.has(next),"no adjacent known water"):return
			move_at(next)
			clock_until("actual water crossing",func():return g.sim.workers[index].cell==next and g.sim.workers[index].state=="idle",20.)
			if not check(g.sim.workers[index].cell==next and g.sim.rapid_rider_manual(index),"actual crossing failed"):return
			if not check(not g.sim.can_return_vehicle(index),"return from open water accepted"):return
			await buy()
			if not check(g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock and g.sim.workers[index].vehicle=="rapid_rider" and g.sim.workers[index].ferry_home==PAD,"second independent hull purchased over active Rider home berth"):return
			key(KEY_F5);print("EMPTY_RIDER_WATER_SAVED ",next,"; home berth remains assigned")
		elif "shore" in args:
			var index:int=g.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider")
			if not check(index>=0 and g.sim.workers[index].cell==Vector2i(5,10) and g.sim.workers[index].get("water_paid_crystals")==2,"cold water save lost"):return
			if not check(pick_rig(g.world.fleets[index],index),"actual restored vessel not picked"):return
			move_at(PAD);clock_until("return to berth",func():return g.sim.workers[index].cell==PAD and g.sim.workers[index].state=="idle",20.)
			move_at(DOCK)
			if not check(g.sim.workers[index].vehicle=="" and g.sim.workers[index].cell==DOCK and g.sim.rapid_rider_berth(index)==PAD,"disembark did not reach actual quay "+str(g.sim.message)):return
			key(KEY_F5);print("EMPTY_RIDER_SHORE_SAVED ",g.sim.workers[index].cell)
		elif "return" in args or "empty_return" in args:
			var stock:int=g.sim.crystals
			if "return" in args:
				var index:int=g.sim.workers.find_custom(func(w):return w.get("rapid_berth")==PAD)
				if not check(index>=0 and g.sim.workers[index].get("water_paid_crystals")==2,"cold moored hull lost"):return
				key(KEY_1);g.world.miner_pressed.emit(index)
			else:
				if not check(pick_rig(g.world.parked[PAD]),"empty hull selection failed"):return
			if not check(g.hud._return_action.visible and not g.hud._return_action.disabled,"return action missing "+str(g.sim.message)):return
			input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
			if not check(not g.sim.parked_vehicles.has(PAD) and g.sim.crystals==stock and g.sim.piles[LAND].return_crystal==2 and not g.sim.workers.any(func(w):return w.has("water_paid_crystals")),"wrong return location, duplicate receipt or instant refund"):return
			key(KEY_F5);print("EMPTY_RIDER_RETURN_PILE_SAVED ",LAND)
		elif "collect" in args:
			var stock:int=g.sim.crystals;var delivered:int=g.sim.delivered_crystals
			if not check(g.sim.piles[LAND].return_crystal==2,"cold return pile missing"):return
			act("collect",LAND)
			clock_until("physical refund delivery",func():return g.sim.crystals==stock+2,30.)
			if not check(g.sim.crystals==stock+2 and g.sim.delivered_crystals==delivered,"refund not delivered / objective falsified"):return
			print("EMPTY_RIDER_REFUND_COLD_OK ",stock,"->",g.sim.crystals)
	g.queue_free();await process_frame;await process_frame;quit()
