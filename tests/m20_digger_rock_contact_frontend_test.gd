extends "res://tests/m20_gauntlet_foot_contact_frontend_test.gd"
# Valid native routes only: found Digger, ordinary movement, no stock grants.
const SAFE_WEST:=Vector2i(16,6)
const SAFE_EAST:=Vector2i(20,6)
const WEST_GATE:=Vector2i(21,14)
const FORD:=Vector2i(23,17)
func board_found():
	var s=g.sim;var w:Dictionary=s.workers[0];var p:=hull("small_digger")
	assert(p==Vector2i(9,14) and not w.vehicle and not s.parked_vehicles[p].has("vehicle_paid_crystals"))
	key(KEY_1);g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(0))
	var selected:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(s,0.)
		if select_empty(p):selected=true;break
	assert(selected);await process_frame;var b:Button=g.hud._parking_action;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	clock_until("same scout physically boards the free discovered Digger",func():return w.vehicle=="small_digger" and w.state=="idle",40.)
	assert(w.vehicle=="small_digger" and not s.parked_vehicles.has(p) and not w.has("vehicle_paid_crystals"))
func save_152():
	key(KEY_F5);var slot:=Save.read_slot();var s=g.sim
	assert(slot.mission_id=="m20" and slot.state.elapsed_ticks==s.elapsed_ticks and slot.state.workers==s.workers and slot.state.monsters==s.monsters and slot.state.piles==s.piles and slot.state.parked_vehicles==s.parked_vehicles)
func pick_152():
	key(KEY_F1);key(KEY_1);var w:Dictionary=g.sim.workers[0]
	for zoom in [8.,11.,6.]:
		for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
			g.world.focus_cell(w.cell,zoom,yaw);g.world.render(g.sim,0.)
			var rig:Node3D=g.world.fleets.get(0)
			if rig==null:continue
			var center:Vector2=g.world.cam.unproject_position(rig.global_position+Vector3.UP*.38)
			for y in range(-30,31,2):
				for x in range(-36,37,2):
					var at:=center+Vector2(x,y)
					if g.world._is_crew_pointer_blocked(at):continue
					var tile:Vector2i=g.world._pick(at)
					if g.world._pick_vehicle(at,g.world._pick_distance_sq,tile)!=0:continue
					input_click(at)
					if g._selected_vehicle==0:g._process(0.);return
	assert(false,str([w.cell,w.vehicle,g.world.allow_vehicle_pick,g.world.view_mode,g.paused,g.mode,g.world.cam.global_position]))
func command_152(p:Vector2i):
	pick_152();var w:Dictionary=g.sim.workers[0];var sent:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(p)
		if not at.is_finite() or g.world._is_crew_pointer_blocked(at):continue
		right_click(at);await process_frame
		if w.state=="direct_move" and w.target==p:sent=true;break
	assert(sent,str([p,w.state,w.target,g.sim.message]))
func drive_152(p:Vector2i):
	await command_152(p);var w:Dictionary=g.sim.workers[0]
	clock_until("actual move "+str(p),func():return w.cell==p and w.state=="idle",55.)
	assert(w.cell==p and w.state=="idle")
func pass_152():
	var s=g.sim;var w:Dictionary=s.workers[0];var m:Dictionary=s.monsters[0]
	assert(w.cell==SAFE_WEST and m.state=="roaming" and m.pos==Vector2(DEN))
	pick(0);var commanded:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(SAFE_EAST,8.,yaw);g.world.render(s,0.);var at:=screen_cell(SAFE_EAST)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):right_click(at);commanded=true;break
	assert(commanded and w.state=="direct_move")
	var near:=99.
	for step in 300:
		if w.state=="idle":break
		g._process(1./30.);frame+=1;near=minf(near,w.pos.distance_to(m.pos))
		assert(w.vehicle=="small_digger" and w.stun<=0. and w.get("chassis_integrity",100)==100)
	assert(near<.11 and w.state=="idle" and w.cell==SAFE_EAST and w.vehicle=="small_digger" and w.get("chassis_integrity",100)==100)
	print("M20_ROCK_DIGGER_MOVING_PASS clearance=",near," tick=",s.elapsed_ticks," air=",s.oxygen_remaining)
func foot_finish_152():
	var s=g.sim;var w:Dictionary=s.workers[0]
	assert(w.vehicle=="" and s.active_worker_count()==1 and s.crystals==0 and s.delivered_crystals==0 and not s.finished and not s.failed)
	await point_lake(WEST_GATE,KEY_1);clock_until("unmounted scout physically excavates western approach",func():return s.cells[WEST_GATE] in ["rubble","floor"],45.)
	assert(s.cells[WEST_GATE] in ["rubble","floor"])
	await walk_to(Vector2i(22,16));clock_until("same scout reaches southern soft ford",func():return s.revealed.has(FORD),35.)
	assert(s.revealed.has(FORD));await point_lake(FORD,KEY_1)
	clock_until("same living foot scout physically finds HQ",func():return s.finished and s.recovered_hq,70.)
	assert(s.finished and s.recovered_hq and not s.failed and w.cell==s.hq_cell and not w.vehicle and s.active_worker_count()==2 and s.oxygen_remaining>0. and s.crystals==0 and s.delivered_crystals==0)
	print("M20_ROCK_DIGGER_FOOT_HQ_OK tick=",s.elapsed_ticks," air=",s.oxygen_remaining," crew=",s.active_worker_count())
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(19,true)
	else:
		var slot:=Save.read_slot();g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
		assert(g.sim.workers==slot.state.workers and g.sim.monsters==slot.state.monsters and g.sim.elapsed_ticks==slot.state.elapsed_ticks)
	g.set_process(false);g._process(0.);var s=g.sim;var w:Dictionary=s.workers[0]
	assert(g.current_id=="m20" and s.goal==0 and s.crystals==0 and s.delivered_crystals==0 and s.active_worker_count()==1 and not s.failed and not s.finished)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("монстра: отъедьте")==("old" not in a));key(KEY_F4)
	if "fresh" in a:
		assert(s.resource_priority.get("gauntlet_rock_chassis",false))
		pick(0);var b:Button=g.hud._parking_action;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame;assert(w.vehicle=="")
		await point_lake(FIRST,KEY_1);clock_until("actual western face exposes found Digger",func():return s.cells[FIRST] in ["rubble","floor"] and s.revealed.has(Vector2i(9,14)),35.)
		assert(s.revealed.has(EAST_SOFT));await point_lake(EAST_SOFT,KEY_1)
		clock_until("actual north/east gate awakens real rock monster",func():return s.monsters.size()==1 and s.monsters[0].state=="roaming",65.)
		assert(s.monsters[0].pos==Vector2(DEN) and s.revealed.has(DEN));await board_found();await drive(0,SAFE_WEST)
		save_152();print("M20_ROCK_FRESH_FOUND_DIGGER_SAFE_WEST_F5 tick=",s.elapsed_ticks," air=",s.oxygen_remaining);quit();return
	if "old" in a:
		assert(not s.resource_priority.has("gauntlet_rock_chassis") and w.stun>0. and s.monsters[0].has("toss_recovery"))
		clock_until("ordinary foot recovery before boarding",func():return w.stun<=0. and not s.monsters[0].has("toss_recovery"),5.)
		await board_found();await drive(0,SAFE_WEST);await pass_152();await drive_152(DEN)
		var start:int=s.elapsed_ticks;var air:float=s.oxygen_remaining;var before=w.duplicate(true);var m=s.monsters[0].duplicate(true)
		assert(w.cell==DEN and w.pos==s.monsters[0].pos and w.state=="idle")
		for i in 60:g._process(1./30.);frame+=1
		assert(s.elapsed_ticks-start>=45 and s.oxygen_remaining<air and w.cell==before.cell and w.pos==before.pos and w.state=="idle" and w.stun<=0. and s.monsters[0]==m and not w.has("chassis_integrity") and w.vehicle=="small_digger",str([s.elapsed_ticks-start,s.oxygen_remaining,air,w,before,s.monsters[0],m]))
		save_152();print("M20_ROCK_OLD_STATIONARY_UNHARMED_F5 centerline=",w.pos," tick=",s.elapsed_ticks," air=",s.oxygen_remaining);quit();return
	assert(s.resource_priority.get("gauntlet_rock_chassis",false))
	if "layouts" in a:
		var ticks:int=w.get("gauntlet_strike_ticks",0);var hp:int=w.get("gauntlet_hull_integrity",100)
		var before:=[w.duplicate(true),s.monsters.duplicate(true),s.elapsed_ticks,s.oxygen_remaining,s.revealed.duplicate(true)]
		pick_152();g._process(0.);var model:Node3D=g.world._monster_models.get(0)
		assert(model!=null and model.get_meta("gauntlet_windup_ticks",0)==ticks)
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
			root.size=size
			for density in ["compact","auto","large"]:
				g.hud.set_ui_scale(density);await process_frame;g._process(0.)
				var l:Label=g.hud._parking_label;var b:Button=g.hud._parking_action
				assert(l.is_visible_in_tree() and b.is_visible_in_tree() and root.get_visible_rect().grow(.7).encloses(l.get_global_rect()) and root.get_visible_rect().grow(.7).encloses(b.get_global_rect()) and not l.get_global_rect().intersects(b.get_global_rect()),str([size,density,l.get_global_rect(),b.get_global_rect()]))
				assert(l.text.contains("%d%%"%hp) and l.text.ends_with("!")== (ticks>0) and l.tooltip_text.contains("Прочность корпуса") and l.tooltip_text.contains("замахивается")== (ticks>0))
				assert(model.get_meta("gauntlet_windup_ticks",0)==ticks)
		assert(before==[w,s.monsters,s.elapsed_ticks,s.oxygen_remaining,s.revealed]);print("M20_ROCK_DIGGER_18_LAYOUTS_AND_SAVED_POSE_OK hp=",hp," ticks=",ticks);quit();return
	if "pass" in a:
		await pass_152();save_152();quit();return
	if "windup" in a:
		assert(w.cell==SAFE_WEST and w.vehicle=="small_digger")
		await command_152(DEN)
		clock_until("actual Digger stops and the rock winds up",func():return w.get("gauntlet_strike_ticks",0)>=6,12.)
		assert(w.cell==DEN and w.pos==s.monsters[0].pos and w.state=="idle" and w.gauntlet_strike_ticks==6 and w.get("gauntlet_hull_integrity",100)==100)
		g._process(0.);assert(g.hud._parking_label.text.contains("100%") and g.hud._parking_label.text.ends_with("!") and g.hud._parking_label.tooltip_text.contains("замахивается"))
		save_152();print("M20_ROCK_DIGGER_WINDUP_F5 tick=",s.elapsed_ticks," count=",w.gauntlet_strike_ticks," air=",s.oxygen_remaining);quit();return
	if "hit" in a or "evade" in a:
		assert(w.cell==DEN and w.gauntlet_strike_ticks==6 and w.get("gauntlet_hull_integrity",100)==100)
		var hits:Array=[];var hit:=func(cell,hp):hits.append([cell,hp,s.elapsed_ticks])
		s.gauntlet_digger_hit.connect(hit)
		var start:int=s.elapsed_ticks;var original=w.duplicate(true)
		key(KEY_SPACE)
		for i in 30:g._process(1./30.)
		assert(s.elapsed_ticks==start and w==original and hits.is_empty());key(KEY_SPACE)
		if "evade" in a:
			await command_152(SAFE_EAST)
			clock_until("native departure cancels the real wind-up",func():return w.cell==SAFE_EAST and w.state=="idle",10.)
			assert(w.cell==SAFE_EAST and w.vehicle=="small_digger" and w.get("gauntlet_hull_integrity",100)==100 and not w.has("gauntlet_strike_ticks") and hits.is_empty())
			s.gauntlet_digger_hit.disconnect(hit);save_152();print("M20_ROCK_DIGGER_EVADE_COLD_OK no hit tick=",s.elapsed_ticks);quit();return
		clock_until("cold residual wind-up deals one actual hit",func():return hits.size()==1,5.)
		assert(hits==[[DEN,90,start+6]] and w.gauntlet_hull_integrity==90 and not w.has("gauntlet_strike_ticks") and w.vehicle=="small_digger" and s.active_worker_count()==1 and s.crystals==0)
		g._process(0.);pick_152();g._process(0.);assert(g.hud._parking_label.text.contains("90%") and g.hud._parking_label.tooltip_text.contains("каменного монстра"))
		s.gauntlet_digger_hit.disconnect(hit);save_152();print("M20_ROCK_DIGGER_FIRST_HIT_COLD_F5 ",hits," air=",s.oxygen_remaining);quit();return
	if "escape" in a:
		assert(w.gauntlet_hull_integrity==90 and w.cell==DEN)
		await drive_152(SAFE_EAST);assert(w.gauntlet_hull_integrity==90 and not w.has("gauntlet_strike_ticks"))
		pick_152();var b:Button=g.hud._parking_action;assert(b.is_visible_in_tree() and not b.disabled);input_click(b.get_global_rect().get_center());await process_frame
		assert(w.vehicle=="" and not w.has("gauntlet_hull_integrity") and s.parked_vehicles[SAFE_EAST].gauntlet_hull_integrity==90)
		save_152();print("M20_ROCK_DIGGER_DAMAGED_PARK_F5 hull90, scout dry at ",w.cell);quit();return
	if "loss" in a:
		assert(w.gauntlet_hull_integrity==90 and w.cell==DEN and not w.has("gauntlet_strike_ticks"))
		var hits:Array=[];var hit:=func(cell,hp):hits.append([cell,hp,s.elapsed_ticks])
		s.gauntlet_digger_hit.connect(hit)
		var departures:Array=[];var departing:=func(kind,cell):if kind=="teleport_depart":departures.append(cell)
		s.vehicle_teleported.connect(departing);var start:int=s.elapsed_ticks;var piles:Dictionary=s.piles.duplicate(true);var stock:=[s.crystals,s.ore,s.delivered_crystals];var air:float=s.oxygen_remaining
		clock_until("persistently ignoring the rock really loses the free Digger",func():return w.vehicle=="",20.)
		assert(hits.size()==9 and departures==[DEN] and w.cell==DEN and w.pos==Vector2(DEN) and w.state=="idle" and s.active_worker_count()==1 and not s.failed and s.elapsed_ticks==start+108)
		for i in hits.size():assert(hits[i]==[DEN,80-i*10,start+(i+1)*12])
		assert(s.resource_priority.gauntlet_digger_lost and not w.has("gauntlet_hull_integrity") and not w.has("gauntlet_strike_ticks") and hull("small_digger")==Vector2i(-1,-1) and s.piles==piles and [s.crystals,s.ore,s.delivered_crystals]==stock and s.oxygen_remaining<air)
		s.gauntlet_digger_hit.disconnect(hit);s.vehicle_teleported.disconnect(departing);save_152();print("M20_ROCK_DIGGER_LOSS_F5 ",hits," no refund; same dry scout; air=",s.oxygen_remaining);quit();return
	if "foot" in a:
		assert(s.resource_priority.gauntlet_digger_lost and w.cell==DEN and hull("small_digger")==Vector2i(-1,-1));await foot_finish_152();quit();return
	assert(false,"unknown phase");quit()
