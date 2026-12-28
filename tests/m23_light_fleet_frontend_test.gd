extends "res://tests/m22_light_freight_frontend_test.gd"
const SLUG_PAD:=Vector2i(2,9)
func purchase(short_name:String):
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var btn:Button=g.hud._tools["vehicle_empty_"+short_name][0]
	assert(btn.is_visible_in_tree() and not btn.disabled)
	input_click(btn.get_global_rect().get_center());await process_frame;await point_preserving_mode(SLUG_PAD)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame;await launch_row(22,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m23" and s.goal==45)
	if "old" in a:
		assert(not s.vehicle_parking and not s.resource_priority.has("basics_light_fleet"))
		assert(not g.hud._mode_available("vehicle_empty_truck") and not g.hud._mode_available("vehicle_empty_digger"))
		key(KEY_F5);assert(not Save.read_slot().state.vehicle_parking)
		print("M23_OLD_NO_EMPTY_SHIPMENT t=",s.elapsed_ticks);quit();return
	if "fresh" in a:
		await point_lake(Vector2i(2,8),KEY_3);await point_lake(Vector2i(2,7),KEY_5);await point_lake(SLUG_PAD,KEY_4)
		assert(s.structures[SLUG_PAD].powered and s.crystals==0)
		for p in [Vector2i(4,4),Vector2i(6,4),Vector2i(8,4),Vector2i(4,2)]:await point_lake(p,KEY_1)
		clock_until("three deliveries",func():return s.crystals>=3,70.)
		var stock:int=s.crystals
		await purchase("digger");await purchase("truck")
		assert(s.parked_vehicles.size()==2 and s.crystals==stock-3 and s.workers.all(func(w):return w.vehicle==""))
		key(KEY_F5);assert(Save.read_slot().state.parked_vehicles==s.parked_vehicles)
		for fault in ["capability","price","kind"]:
			var bad:Dictionary=Save.read_slot().duplicate(true);var rig:Dictionary=bad.state.parked_vehicles[hull("small_digger")]
			if fault=="capability":bad.state.resource_priority.erase("basics_light_fleet")
			elif fault=="price":rig.vehicle_paid_crystals=2
			else:rig.kind="tunnel_scout";rig.vehicle_paid_crystals=3
			assert(Save._prepare(bad).is_empty(),fault)
		print("M23_EMPTY_PAIR ",s.parked_vehicles," stock=",stock," -> ",s.crystals);quit();return
	if "crew" in a:
		for kind in ["small_digger","small_truck"]:
			var p:=hull(kind);g.world.focus_cell(p,8.,-.7);g.world.render(s,0.)
			var picked:=false
			for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
				g.world.focus_cell(p,8.,yaw);g.world.render(s,0.)
				if select_empty(p):picked=true;break
			assert(picked,str([kind,p,g.world.parked.keys(),g._selected_parked]))
			await process_frame;var b:Button=g.hud._parking_action
			assert(b.is_visible_in_tree() and b.text=="Водитель" and not b.disabled,str([kind,b.text,b.visible,b.disabled,g._selected_miner]))
			input_click(b.get_global_rect().get_center());await process_frame
		clock_until("two separately trained drivers in two distinct paid hulls",func():return ix("small_digger")>=0 and ix("small_truck")>=0,45.)
		assert(ix("small_truck")!=ix("small_digger") and s.workers[ix("small_truck")].driver and s.workers[ix("small_digger")].driver and s.parked_vehicles.is_empty() and s.active_worker_count()==9)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M23_TWO_DRIVERS ",ix("small_digger")," ",ix("small_truck"));quit();return
	assert(ix("small_digger")>=0 and ix("small_truck")>=0)
	if "swap" in a:
		var d:=ix("small_digger");var t:=ix("small_truck")
		var first:=Vector2i(7,7);var second:=Vector2i(7,9)
		await drive(t,second);await drive(d,first)
		for actor in [d,t]:
			pick(actor);var b:Button=g.hud._parking_action
			assert(b.text=="Выйти" and not b.disabled);input_click(b.get_global_rect().get_center());await process_frame
			assert(g._selected_miner==actor)
			var walk:=Vector2i(8,7) if actor==d else Vector2i(8,9)
			g.world.focus_cell(walk,8.,-.7);g.world.render(s,0.)
			right_click(screen_cell(walk));await process_frame;clock_until("driver steps away from old chassis",func():return s.workers[actor].cell==walk and s.workers[actor].state=="idle",15.)
		assert(s.parked_vehicles.size()==2)
		await board_selected(d,second,"small_truck");await board_selected(t,first,"small_digger")
		assert(ix("small_digger")==t and ix("small_truck")==d)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M23_CHANGED_CREWS ",ix("small_digger")," ",ix("small_truck"));quit();return
	if "drain" in a:
		for p in [Vector2i(6,2),Vector2i(8,2),Vector2i(5,6),Vector2i(7,6),Vector2i(5,8),Vector2i(7,8)]:await point_lake(p,KEY_1)
		clock_until("slug drains a building and actual school is dark",func():return not s.slug_drains.is_empty() and not s.structures[Vector2i(2,7)].powered,150.)
		assert(s.oxygen_rate()<0.);key(KEY_F5);assert(Save.read_slot().state.slug_drains==s.slug_drains)
		print("M23_DARK_SCHOOL ",s.slug_drains," air=",s.oxygen_remaining);quit();return
	if "move" in a:
		assert(not s.structures[Vector2i(2,7)].powered and not s.slug_drains.is_empty())
		var t:=ix("small_truck");var prev:Vector2=g.sim.workers[t].pos
		pick(t);var goal:=Vector2i(6,7);g.world.focus_cell(goal,8.,-.7);g.world.render(s,0.)
		right_click(screen_cell(goal));await process_frame;clock_until("truck moves under actual outage",func():return prev.distance_to(s.workers[t].pos)>.5,2.)
		assert(not s.structures[Vector2i(2,7)].powered and not s.slug_drains.is_empty())
		print("M23_OUTAGE_DRIVE ",prev," -> ",s.workers[t].pos," air=",s.oxygen_remaining)
	if "move" in a:
		await point_lake(Vector2i(1,8),KEY_5)
		assert(s.structures.get(Vector2i(1,8),{}).get("kind")=="support_station")
	for gate in [Vector2i(10,6),Vector2i(21,12)]:
		await point_lake(gate,KEY_1);clock_until("open gallery",func():return s.cells[gate] in ["floor","rubble"],65.)
	for wave in 100:
		if s.finished or s.failed:break
		var choices:Array=[]
		for p in s.revealed:
			if s.cells[p]=="crystal" and not s.queued.has(p) and s._route(s.base,p,true)!=null:choices.append(p)
		choices.sort_custom(func(i,j):return i.distance_squared_to(s.base)<j.distance_squared_to(s.base))
		for p in choices.slice(0,maxi(0,8-s.queued.size())):await point_lake(p,KEY_1)
		for tick in 120:g._process(1./30.);frame+=1
	print("M23_FINAL_STATUS ",[s.crystals,s.ore,s.oxygen_remaining,s.finished,s.failed,s.message])
	assert(s.finished and s.crystals>=45 and s.active_worker_count()==9)
	print("M23_TWO_DRIVERS_45 air=",s.oxygen_remaining," mined=",s.delivered_crystals);quit()

func board_selected(i:int,p:Vector2i,kind:String):
	pick(i);var hit:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.)
		if select_empty(p):hit=true;break
	assert(hit and g._selected_miner==i);await process_frame
	var b:Button=g.hud._parking_action;assert(b.text=="Сесть" and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	clock_until("selected qualified Driver walks to other hull",func():return g.sim.workers[i].vehicle==kind,25.)

func pick(i:int):
	key(KEY_F1);key(KEY_1)
	var w:Dictionary=g.sim.workers[i]
	if w.vehicle=="":
		g.world.focus_cell(w.cell,8.,-.7);g.world.render(g.sim,0.)
		assert(click_worker_pixel(i) and g._selected_miner==i);return
	for yaw in [0.,-.7,.7,-1.4,1.4,-2.1,2.1,2.8]:
		g.world.focus_cell(w.cell,8.,yaw);g.world.render(g.sim,0.)
		var rig:Node3D=g.world.fleets[i];var box:AABB=rig.get_meta("pick_bounds")
		var pixel:Vector2=g.world.cam.unproject_position(rig.to_global(box.get_center()))
		for y in range(-30,31,2):
			for x in range(-30,31,2):
				var at:=pixel+Vector2(x,y);var tile:Vector2i=g.world._pick(at)
				if g.world._pick_vehicle(at,g.world._pick_distance_sq,tile)!=i or g.world._is_crew_pointer_blocked(at):continue
				input_click(at)
				if g._selected_vehicle==i:return
	assert(false,str([i,w.cell,w.vehicle]))
