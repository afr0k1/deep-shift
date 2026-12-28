extends "res://tests/m24_digger_lava_front_frontend_test.gd"
const MINE:=Vector2i(5,4)
const FALL:=Vector2i(4,7)
const OLD_HOME:=[Vector2i(5,5),Vector2i(5,6),Vector2i(4,6),Vector2i(4,7),Vector2i(4,8),Vector2i(3,8)]
const DRY_HOME:=[Vector2i(5,5),Vector2i(5,6),Vector2i(4,6),Vector2i(3,6),Vector2i(3,7),Vector2i(3,8)]
var motion:Array=[]
var loads:Array=[]
var deposits:Array=[]
func truck_setup()->int:
	var s=g.sim
	if s.auto_collect:
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
	assert(not s.auto_collect)
	for q in [[PLANT,KEY_3],[SUPPORT,KEY_5],[PAD,KEY_4]]:tile(q[0],q[1])
	var stock:int=s.crystals
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["vehicle_empty_truck"][0];assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	g.world.focus_cell(PAD,8.,-.7);g.world.render(s,0.);cell(PAD,KEY_NONE);g._process(0.);await process_frame
	assert(s.parked_vehicles.size()==1 and s.crystals==stock-2)
	var bay:Vector2i=s.parked_vehicles.keys()[0]
	clock_until("actual empty Truck arrival",func():return not g.world._empty_vehicle_arrivals.has(bay),5.)
	key(KEY_1);g.world.focus_cell(bay,8.,-.7);g.world.render(s,0.)
	var selected:=false
	for a in 12:
		if select_empty(bay):selected=true;break
		key(KEY_Q);g.world.render(s,0.)
	assert(selected,str([bay,g._selected_parked,g.world.parked.has(bay)]));var driver:Button=g.hud._parking_action;assert(driver.text=="Водитель" and not driver.disabled)
	input_click(driver.get_global_rect().get_center());await process_frame
	clock_until("real trained driver boards paid Truck",func():return s.workers.any(func(w):return w.vehicle=="small_truck"),40.)
	var i:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck")
	assert(i>=0 and s.workers[i].driver and s.workers[i].vehicle_paid_crystals==2)
	return i
func choose_truck(i:int):
	key(KEY_1)
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(g.sim.workers[i].cell,8.,angle);g.world.render(g.sim,0.)
		var rig:Node3D=g.world.fleets[i]
		var box:AABB=rig.get_meta("pick_bounds")
		var center:Vector2=g.world.cam.unproject_position(rig.to_global(box.get_center()))
		for y in range(-65,66,3):
			for x in range(-55,56,3):
				var at:=center+Vector2(x,y)
				if not Rect2(170,75,960,465).has_point(at) or g.world._is_crew_pointer_blocked(at):continue
				var p:Vector2i=g.world._pick(at)
				if g.world._pick_vehicle(at,g.world._pick_distance_sq,p)==i:
					input_click(at);g._process(0.);await process_frame
					if g._selected_vehicle==i:return
	assert(false,"real paid Truck selection unavailable")
func take(i:int,c:Vector2i):
	await choose_truck(i)
	var b:Button=g.hud._truck_load_crystal;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	assert(g.world.truck_load_aim)
	var clicked:Array=[]
	var cb:=func(v):clicked.append(v)
	g.world.truck_target_pressed.connect(cb)
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.)
	var pt:=screen_cell(c)
	for a in 24:
		if pt.is_finite() and not g.world._is_crew_pointer_blocked(pt):break
		key(KEY_Q);g.world.render(g.sim,0.);pt=screen_cell(c)
	assert(pt.is_finite());input_click(pt);g.world.truck_target_pressed.disconnect(cb)
	assert(clicked==[c],str(clicked))
	assert(g.sim.workers[i].get("truck_pickup_order",false),g.sim.message)
func park_near(i:int):
	await choose_truck(i)
	var c:=Vector2i(5,5)
	g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.)
	var pt:=screen_cell(c);assert(pt.is_finite())
	var hits:Array=[];var cb:=func(v):hits.append(v)
	g.world.ground_command.connect(cb);right_click(pt);g.world.ground_command.disconnect(cb)
	assert(hits==[c],str(hits))
	var w:Dictionary=g.sim.workers[i];assert(w.state=="direct_move" and w.target==c)
	clock_until("real paid Truck stationed next to freshly mined northern ore",func():return w.cell==c and w.state=="idle",45.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		await launch_row(23,true);g.set_process(false);g._process(0.)
		var i:=await truck_setup();var s=g.sim
		assert(s.revealed.has(MINE) and s.cells[MINE]=="crystal")
		tile(MINE,KEY_1);clock_until("real northern crystal dug out",func():return s.piles.get(MINE,{}).get("crystal",0)==1,20.)
		await park_near(i)
		clock_until("actual first collapse",func():return s.elapsed_ticks>=691,40.)
		assert(s.cells[FALL]=="rubble" and s.piles[MINE].crystal==1)
		print("ROUTE70_COMMON t=",s.elapsed_ticks," base=",s.base," actual truck=",s.workers[i]," north mine=",MINE," depth=",s.rubble_depth)
		for p in s.piles:
			var r=s._route(p,s.base,false,false,false,true,false,s.workers[i])
			if r!=null and r.has(FALL):print("ROUTE70_RUBBLE_PILE ",p," ",s.piles[p]," route=",r)
		print("ROUTE70_MINE_ROUTE ",s._route(MINE,s.base,false,false,false,true,false,s.workers[i]))
		key(KEY_F5);assert(Save.read_slot().state.workers[i]==s.workers[i]);print("ROUTE70_REAL_F5_OK");quit();return
	var old:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var i:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck");var w:Dictionary=s.workers[i]
	assert(i==5 and old.state.workers[i]==w and s.elapsed_ticks==old.state.elapsed_ticks and s.cells[FALL]=="rubble" and s.rubble_depth[FALL]==1 and s.piles==old.state.piles)
	assert(w.driver and w.vehicle_paid_crystals==2 and w.independent_driver and not s.auto_collect)
	var expected:Array=OLD_HOME if "baseline" in a else DRY_HOME
	if "legacy" in a:expected=OLD_HOME
	s.resource_handled.connect(func(c,p):if c=="truck_load_crystal":loads.append([g.sim.elapsed_ticks,p]))
	s.truck_unloaded.connect(func(n,units,t):deposits.append([n,units.duplicate(),g.sim.elapsed_ticks]))
	var stock:=[s.crystals,s.delivered_crystals,s.truck_delivered]
	if "finish" in a:
		assert(w.cargo_units==["crystal"] and w.state=="hauling" and w.path==expected and w.cell==MINE and w.pos==Vector2(MINE) and not s.piles.has(MINE) and stock[1]==0 and stock[2]==0 and stock[0]==old.state.crystals)
		var start:int=s.elapsed_ticks;assert(start==712)
		s.vehicle_route_segment.connect(func(n,k,fr,to):if n==i:motion.append([fr,to]))
		var visited:Array=[];var previous_cell:Vector2i=w.cell
		for f in 1800:
			if not deposits.is_empty():break
			g._process(1./30.);frame+=1
			if w.cell!=previous_cell:visited.append(w.cell);previous_cell=w.cell
		assert(deposits.size()==1 and deposits[0][0]==i and deposits[0][1]==["crystal"] and [s.crystals,s.delivered_crystals,s.truck_delivered]==[stock[0]+1,stock[1]+1,stock[2]+1] and visited==expected and loads.is_empty())
		var previous:=Vector2(MINE);var distance:=0.
		for event:Array in motion:
			var begin:Vector2=event[0];var end:Vector2=event[1];assert(begin.is_equal_approx(previous) and (is_equal_approx(begin.x,end.x) or is_equal_approx(begin.y,end.y)))
			distance+=begin.distance_to(end);previous=end
		assert(previous==Vector2(s.base) and is_equal_approx(distance,6.))
		assert(w.state=="idle" and w.cargo_units.is_empty() and s.rubble_depth[FALL]==1 and s.active_worker_count()==9)
		print("M24_TRUCK_TERRAIN_COLD_DELIVERY_OK route=",visited," physical distance=",distance," tick=",deposits[0][2]," elapsed=",deposits[0][2]-start," exact one receipt");quit();return
	assert(w.cargo_units.is_empty() and w.cell==Vector2i(5,5) and s.piles[MINE].crystal==1 and s.elapsed_ticks==691 and stock[1]==0 and stock[2]==0 and stock[0]==old.state.crystals)
	await take(i,MINE)
	clock_until("personally ordered actual crystal entered paid Truck",func():return w.cargo_units==["crystal"],20.)
	assert(loads.size()==1 and loads[0][1]==MINE and deposits.is_empty() and not s.piles.has(MINE) and [s.crystals,s.delivered_crystals,s.truck_delivered]==stock)
	assert(s.elapsed_ticks==712 and w.path==expected,str(w.path))
	print("ROUTE70_LOAD_HOME t=",s.elapsed_ticks," route=",w.path," depth=",s.rubble_depth)
	key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
	print("M24_TRUCK_TERRAIN_LOADED_F5_OK t=",s.elapsed_ticks," actual manual C ",MINE," loaded once, no premature bank or receipt; path=",w.path);quit()
