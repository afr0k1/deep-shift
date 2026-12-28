extends "res://tests/m24_empty_large_cutter.gd"
const SHOP_A:=Vector2i(4,7)
const BAY_A:=Vector2i(4,6)
const SHOP_B:=Vector2i(3,10)
const BAY_B:=Vector2i(4,10)
const TRUCK_PAD:=Vector2i(2,6)
func move_to(i:int,c:Vector2i):
	key(KEY_1)
	if g.sim.workers[i].vehicle=="":g.world.miner_pressed.emit(i)
	else:g.world.vehicle_pressed.emit(i)
	g.world.ground_command.emit(c)
	clock_until("actual move "+str(c),func():return g.sim.workers[i].state=="idle" and g.sim.workers[i].cell==c,35.)
func build_shop(c:Vector2i,heading:Vector2i):
	g.hud.select_mode("upgrade_station")
	for turn in 4:
		if g._dock_facing==heading:break
		g.hud.dock_orientation_requested.emit()
	act("upgrade_station",c)
	assert(g.sim.structures.get(c,{}).get("powered",false) and g.sim.structures[c].get("workshop_facing")==heading,str(g.sim.message))
func buy_truck()->int:
	var before:int=g.sim.workers.filter(func(w):return w.vehicle=="small_truck").size()
	var stock:int=g.sim.crystals
	act("vehicle_empty_truck",TRUCK_PAD);g._process(0.);await process_frame
	assert(g.sim.parked_vehicles.size()==1 and g.sim.crystals==stock-2,str(g.sim.message))
	var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
	assert(pick_rig(g.world.parked[bay],-1,bay))
	assert(g.hud._parking_action.text=="Водитель" and not g.hud._parking_action.disabled)
	input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
	clock_until("actual trained driver boards new Truck",func():return g.sim.workers.filter(func(w):return w.vehicle=="small_truck").size()==before+1,45.)
	assert(g.sim.parked_vehicles.is_empty())
	var idx:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_truck" and w.cell==bay)
	assert(idx>=0 and g.sim.workers[idx].driver)
	return idx
func records()->Dictionary:
	var rec:Dictionary={}
	for i in g.sim.workers.size():
		var w:Dictionary=g.sim.workers[i]
		if w.state!="upgrading_vehicle" or not w.path.is_empty() or w.progress<=0. or not g.sim.structures.get(w.target,{}).get("powered",false):continue
		var point:=Vector3(float(w.target.x),.5,float(w.target.y))
		var actual:=Vector3(float(w.pos.x),.5,float(w.pos.y))
		var weight:float=g._world_audio_weight(point)
		rec[i]={"target":w.target,"station":g.world.cam.unproject_position(point),"actual":g.world.cam.unproject_position(actual),"weight":weight}
	return rec
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m24" and g.sim.ore>=58 and g.sim.crystals>=14)
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	if g.sim.cells[SHOP_A]=="rubble":
		act("dig",SHOP_A)
		clock_until("clear genuine collapse site",func():return g.sim.cells[SHOP_A]=="floor",40.)
	for i in g.sim.workers.size():
		if g.sim.workers[i].cell in [SHOP_A,BAY_A,SHOP_B,BAY_B,Vector2i(3,6),Vector2i(4,9)]:move_to(i,Vector2i(2,5))
	for c in [Vector2i(3,6),BAY_A,Vector2i(4,9),BAY_B]:
		act("road",c);assert(g.sim.roads.get(c,false),str(c)+" "+str(g.sim.message))
	build_shop(SHOP_A,Vector2i.UP)
	build_shop(SHOP_B,Vector2i.RIGHT)
	var a:=await buy_truck()
	await process_frame;move_to(a,Vector2i(5,6))
	var b:=await buy_truck()
	move_to(b,Vector2i(4,11))
	assert(a!=b and g.sim.workers[a].vehicle=="small_truck" and g.sim.workers[b].vehicle=="small_truck")
	if "course-setup" in OS.get_cmdline_user_args():
		key(KEY_F5);assert(not Save.read_slot().is_empty())
		print("WORKSHOP_COURSE_TWO_TRUCKS_READY two genuinely paid trucks and two crane lanes");quit();return
	var old_ore:int=g.sim.ore
	for i in [a,b]:
		key(KEY_1);g.world.vehicle_pressed.emit(i);g._process(0.);await process_frame
		assert(g.hud._vehicle_action.visible and not g.hud._vehicle_action.disabled)
		input_click(g.hud._vehicle_action.get_global_rect().get_center());await process_frame
	assert(g.sim.ore==old_ore-10 and g.sim.workers[a].target==SHOP_A and g.sim.workers[b].target==SHOP_B)
	g.world.focus_cell(Vector2i(4,8),8.0);g.world.render(g.sim,0.)
	var found:=false;var frames:=0
	for n in 200:
		g._process(1./30.);g._sync_service_loops(1./30.)
		var rec:=records()
		if rec.size()!=2:continue
		frames+=1
		var vals:Array=rec.values();var weight:float=vals[0].weight+vals[1].weight
		var center:Vector2=(vals[0].station*vals[0].weight+vals[1].station*vals[1].weight)/weight
		var player:AudioStreamPlayer2D=g._extra_machine_players["workshop_hoist_loop"]
		if frames>=8:
			if "baseline" in OS.get_cmdline_user_args():assert(player.position.distance_to(center)<25.)
			print("WORKSHOP_SPATIAL_BASELINE actual dual service records=",rec," center=",player.position," old desired=",minf(.85,.70*sqrt(weight))," actual=",g._machine_levels["workshop_hoist_loop"])
			found=true;break
	assert(found)
	key(KEY_F5);print("DUAL_WORKSHOP_ACTUAL_COLD_READY two paid upgrades and distinct real bays")
	quit()
