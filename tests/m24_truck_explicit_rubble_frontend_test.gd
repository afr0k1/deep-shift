extends "res://tests/m24_empty_truck.gd"
# Earned M24, actual paid Truck and original two natural rockfalls. Capture
# an ordinary raw waypoint on the baseline, then Continue it unchanged in
# the new route implementation, clearing it with a real equipped miner.
const Sim=preload("res://game/mine_sim.gd")
const Tempo=preload("res://game/pc_tempo.gd")
const START:=Vector2i(4,6)
const HAZARD:=Vector2i(4,7)
var segments:Array=[]
func focus(p:Vector2i):
	g.world.focus_cell(p,8.,-.7);g.world.render(g.sim,0.)
func order(i:int,p:Vector2i):
	key(KEY_F1);key(KEY_1);focus(g.sim.workers[i].cell)
	assert(select_truck(i) and g._selected_vehicle==i)
	focus(p);var at:=screen_cell(p)
	for turn in 12:
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):break
		key(KEY_Q);g.world.render(g.sim,0.);at=screen_cell(p)
	assert(at.is_finite() and not g.world._is_crew_pointer_blocked(at))
	var events:Array=[];var see:=func(c):events.append(c)
	g.world.ground_command.connect(see);right_click(at);g.world.ground_command.disconnect(see)
	assert(events==[p] and g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==p,str([events,g.sim.message]))
func paid(i:int)->bool:
	var w:Dictionary=g.sim.workers[i]
	return w.vehicle=="small_truck" and w.get("driver",false) and w.get("vehicle_paid_crystals",0)==2 and w.get("independent_driver",false) and w.cargo.is_empty() and w.cargo_units.is_empty() and not w.get("engine_upgraded",false)
func straight_ticks(i:int,dest:Vector2i,depth:int)->int:
	var w:Dictionary=g.sim.workers[i];var speed:float=Sim.TRUCK_SPEED
	var calibrated:=Tempo.vehicle_sim_tiles_per_second(g.sim.work_tempo,"small_truck")
	if calibrated>0.:speed=calibrated
	if g.sim.classic_truck_upgrades():speed=Tempo.vehicle_sim_tiles_per_second(Tempo.STANDARD,"small_truck")
	if depth>0:speed*=.45/(1.+.2*(depth-1))
	return ceili(Vector2(w.pos).distance_to(Vector2(dest))/(speed*Sim.STEP))
func drive_remaining(i:int,dest:Vector2i,depth:int)->int:
	var s=g.sim;var w:Dictionary=s.workers[i];var p:Vector2=w.pos
	var expected:=straight_ticks(i,dest,depth);var first:int=s.elapsed_ticks;segments.clear()
	clock_until("actual explicit one-cell terrain route",func():return w.state=="idle" and w.cell==dest,15.)
	var actual:int=s.elapsed_ticks-first
	assert(actual==expected+1 and segments.size()==expected,str([p,dest,expected,actual,segments.size()]))
	var traced:=0.
	for leg:Array in segments:
		assert(p.is_equal_approx(leg[0]) and is_equal_approx(leg[0].x,leg[1].x))
		traced+=Vector2(leg[0]).distance_to(leg[1]);p=leg[1]
	assert(p==Vector2(dest) and w.pos==p and paid(i))
	print("TRUCK70_EDGE_DEPTH_ACTUAL ",depth," to ",dest," motion_ticks=",expected," idle_after=",actual," traced=",traced)
	return expected
func mark_rubble():
	key(KEY_1)
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(HAZARD,8.,angle);g.world.render(g.sim,0.)
		var center:Vector2=g.world.cam.unproject_position(Vector3(HAZARD.x,.15,HAZARD.y))
		for y in range(-65,66,2):
			for x in range(-55,56,2):
				var at:=center+Vector2(x,y)
				if not Rect2(170,75,960,465).has_point(at) or g.world._is_crew_pointer_blocked(at):continue
				if g.world._pick(at)!=HAZARD or g.world._pick_miner(at,g.world._pick_distance_sq)>=0 or g.world._pick_vehicle(at,g.world._pick_distance_sq,HAZARD)>=0:continue
				input_click(at);g._process(0.)
				if g.sim.queued.has(HAZARD):return
	assert(false,"no naked rubble picking point")
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var slot:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;var a:=OS.get_cmdline_user_args()
	var i:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck")
	assert(g.current_id=="m24" and i>=0 and paid(i) and s.workers[i]==slot.state.workers[i] and s.elapsed_ticks==slot.state.elapsed_ticks and s.cells[HAZARD]=="rubble" and s.rubble_depth[HAZARD]==2)
	var w:Dictionary=s.workers[i];var stock:Array=[s.ore,s.crystals,s.delivered_crystals];var fog:Dictionary=s.revealed.duplicate(true)
	s.vehicle_route_segment.connect(func(j,k,p,q):if j==i and k=="small_truck":segments.append([p,q]))
	if "old_different" in a:
		# An early fractional old BFS re-order really differs from the
		# new weighted click: a fresh command here would reverse to START.
		var goal:=Vector2i(3,8);var old_route:=[HAZARD,Vector2i(4,8),goal]
		assert(w.cell==START and w.path==old_route and w.target==goal and w.pos.y>6.2 and w.pos.y<6.4)
		var previous:Vector2=w.pos;var start_pos:Vector2=w.pos;var start_tick:int=s.elapsed_ticks
		var visited:Array=[]
		for f in 500:
			if w.state=="idle":break
			g._process(1./30.)
			if w.cell!=START and not visited.has(w.cell):visited.append(w.cell)
		assert(w.state=="idle" and w.cell==goal and visited==old_route and segments.size()==79 and s.elapsed_ticks-start_tick==80)
		for leg:Array in segments:
			var delta:Vector2=leg[1]-leg[0]
			assert(previous.is_equal_approx(leg[0]) and (absf(delta.x)<.00001 or absf(delta.y)<.00001) and delta.length()<=.0521)
			previous=leg[1]
		assert(previous==Vector2(goal) and paid(i) and s.rubble_depth[HAZARD]==2 and stock==[s.ore,s.crystals,s.delivered_crystals])
		key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
		print("TRUCK70_OLD_DIFFERENT_ROUTE_COLD_OK original pos=",start_pos," waypoints retained=",visited," actual motion=",segments.size()," ticks inclusive idle=",s.elapsed_ticks-start_tick," no command or reroute")
		quit();return
	if "capture" in a:
		assert(w.cell==START and w.state=="idle")
		order(i,HAZARD)
		assert(w.path==[HAZARD] and w.pos==Vector2(START))
		var total:=straight_ticks(i,HAZARD,2);var begin:int=s.elapsed_ticks
		clock_until("actual explicit depth-two rubble entered partway",func():return w.pos.y>6.35 and w.pos.y<7.,15.)
		assert(w.state=="direct_move" and w.path==[HAZARD] and w.cell==START and s.rubble_depth[HAZARD]==2)
		assert(s.elapsed_ticks-begin+straight_ticks(i,HAZARD,2)==total and s.revealed==fog and [s.ore,s.crystals,s.delivered_crystals]==stock)
		key(KEY_F5);var now:=Save.read_slot();assert(now.state.workers[i]==w and now.state.elapsed_ticks==s.elapsed_ticks)
		print("TRUCK70_EXPLICIT_RUBBLE_F5_OK pos=",w.pos," exact old/new route=",w.path," total slow ticks=",total," used=",s.elapsed_ticks-begin," tick=",s.elapsed_ticks);quit();return
	assert(w.state=="direct_move" and w.path==[HAZARD] and w.cell==START and w.pos.y>6.35)
	var old_path:Array=w.path.duplicate();var old_pos:Vector2=w.pos
	assert(w.path==slot.state.workers[i].path and w.pos==slot.state.workers[i].pos and s.elapsed_ticks==slot.state.elapsed_ticks)
	var slow_remaining:=drive_remaining(i,HAZARD,2)
	assert(s.cells[HAZARD]=="rubble" and s.rubble_depth[HAZARD]==2)
	order(i,START);var dry_before:=drive_remaining(i,START,0)
	# One real idle pedestrian takes an actual shovel at the Tool Store.
	var j:int=s.workers.find_custom(func(v):return v.vehicle=="" and v.state=="idle" and v.cargo.is_empty() and not v.tools.has("shovel"))
	assert(j>=0)
	focus(s.workers[j].cell);assert(click_worker_pixel(j));g._process(0.);await process_frame
	var shovel:Button=g.hud._miner_buttons["shovel"][0]
	assert(shovel.is_visible_in_tree() and not shovel.disabled)
	input_click(shovel.get_global_rect().get_center());await process_frame
	assert(s.workers[j].state=="fetching_tool" and s.workers[j].get("tool_pending")=="shovel" and not s.workers[j].tools.has("shovel"))
	clock_until("physical Tool Store shovel pickup",func():return s.workers[j].tools.has("shovel"),25.)
	assert(s.workers[j].state=="idle")
	# Ordinary clear order; capture proof of the real shovel's contact.
	mark_rubble()
	clock_until("actual miner with shovel starts depth-two rubble",func():return s.workers.any(func(v):return v.vehicle=="" and v.state=="digging" and v.target==HAZARD and v.tools.has("shovel")),25.)
	clock_until("physical rubble cleared to ordinary dry floor",func():return s.cells[HAZARD]=="floor",35.)
	assert(not s.rubble_depth.has(HAZARD) and w.cell==START and w.state=="idle" and paid(i))
	order(i,HAZARD);assert(w.path==old_path and w.pos==Vector2(START))
	var dry_after:=drive_remaining(i,HAZARD,0)
	assert(dry_before==dry_after and dry_after<straight_ticks(i,START,2) and paid(i) and [s.ore,s.crystals,s.delivered_crystals]==stock)
	key(KEY_F5);assert(Save.read_slot().state.workers[i]==w)
	print("TRUCK70_EXPLICIT_RUBBLE_COLD_CLEAR_OK old physical ",old_pos," path=",old_path," slow remaining=",slow_remaining," clear dry both directions=",dry_before,"/",dry_after," no additional receipt; tick=",s.elapsed_ticks);quit()
