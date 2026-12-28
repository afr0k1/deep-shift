extends "res://tests/m21_perimeter_frontend_test.gd"
const NORTH_WALL:=Vector2i(3,5)
const SOUTH_WALL:=Vector2i(3,6)
const NORTH_LANE:=Vector2i(4,5)
const SOUTH_LANE:=Vector2i(4,6)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(20,true)
	else:
		assert(not g.menu._continue_button.disabled);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m21" and s.active_worker_count()==7 and s.oxygen_capacity==80. and s.resource_priority.has("fence_spans") and not s.finished and not s.failed)
	if "old" in a:
		key(KEY_F4);assert(g.pause_menu.reading_brief and not g.pause_menu._brief_text.text.contains("две грани прочной породы"));key(KEY_F4)
		print("M21_WALL_PROBE ",[s.cells[NORTH_WALL],s.cells[SOUTH_WALL],s.collapse_sources,s._landslide_cell,s.revealed.has(NORTH_WALL),s.revealed.has(SOUTH_WALL),s.cells[NORTH_LANE],s.cells[SOUTH_LANE]])
		assert(s.collapse_sources.is_empty() and s.cells[NORTH_WALL]=="solid_rock" and s.cells[SOUTH_WALL]=="solid_rock" and s._landslide_cell==Vector2i(9,6))
		assert(s.revealed.has(NORTH_WALL) and s.revealed.has(SOUTH_WALL) and s.cells[NORTH_LANE]=="floor" and s.cells[SOUTH_LANE]=="floor")
		for c in [NORTH_WALL,SOUTH_WALL]:
			await site09(c,KEY_H);assert(c not in s.pending_wall_braces() and not s.workers.any(func(w):return w.target==c and w.state=="reinforcing"))
		var at:=save21();assert(at.state.collapse_sources.is_empty())
		print("M21_OLD_TWO_SOLID_WALLS_NO_SUPPORT_OR_REPEAT ",[s.elapsed_ticks,s.oxygen_remaining,s.crystals,s.cells[NORTH_WALL],s.cells[SOUTH_WALL]])
		quit();return
	assert(s.resource_priority.get("air_ice_braces",false) and s.collapse_sources.size()==2)
	for c in [NORTH_WALL,SOUTH_WALL]:
		assert(s.cells[c]=="hard_rock" and s.revealed.has(c))
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("две грани прочной породы"));key(KEY_F4)
	if "fresh" in a:
		assert(s.cells[NETWORK21]=="rubble" and s.rubble_depth[NETWORK21]==2 and not s.structures[CLINIC21].powered)
		await site09(NETWORK21,KEY_1)
		clock_until("natural initial rubble clearance before orders",func():return s.cells[NETWORK21]=="floor",34.)
		var blocked:int=s.workers.find_custom(func(w):return w.cell==NETWORK21)
		if blocked>=0:await route_to(blocked,Vector2i(1,10));clock_until("worker physically clears roadway",func():return s.workers[blocked].state=="idle",15.)
		await site09(NETWORK21,KEY_2)
		assert(s.roads[NETWORK21] and s.structures[POWER21].powered and s.structures[CLINIC21].powered and s.structures[PAD21].powered)
		assert(s.collapse_sources[NORTH_WALL].bursts==2 and s.collapse_sources[SOUTH_WALL].bursts==2 and s.cells[NORTH_LANE]=="floor" and s.cells[SOUTH_LANE]=="floor" and s.reinforced_walls.is_empty())
		var slot:=save21()
		for issue in ["marker","target","bursts","damage"]:
			var bad:=slot.duplicate(true)
			match issue:
				"marker":bad.state.resource_priority.erase("air_ice_braces")
				"target":bad.state.collapse_sources[NORTH_WALL].target=SOUTH_LANE
				"bursts":bad.state.collapse_sources[SOUTH_WALL].bursts=3
				"damage":bad.state.collapse_sources[NORTH_WALL].damage=12
			assert(Save._prepare(bad).is_empty(),issue)
		assert(Save.read_slot().state.collapse_sources==slot.state.collapse_sources)
		print("M21_ICE_WALLS_EARLY_F5 t=",s.elapsed_ticks," air=",s.oxygen_remaining," hazards=",s.collapse_sources," four bad copies rejected")
		quit();return
	assert(s.roads[NETWORK21] and s.structures[CLINIC21].powered)
	if "north" in a or "both" in a:
		assert(s.cells[NORTH_LANE]=="floor" and s.cells[SOUTH_LANE]=="floor" and s.reinforced_walls.is_empty())
		var n:=2 if "both" in a else 1
		var issued:Array=[NORTH_WALL,SOUTH_WALL] if n==2 else [NORTH_WALL]
		for c in issued:await site09(c,KEY_H)
		assert(s.workers.filter(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="hammer").size()==n)
		clock_until("distinct workers physically get hammers at Tool Store and leave for walls",func():return s.workers.filter(func(w):return w.state=="reinforcing" and w.tools.has("hammer") and w.target in issued and not w.path.is_empty()).size()==n,20.)
		var actual:Array=s.workers.filter(func(w):return w.state=="reinforcing" and w.target in issued)
		assert(actual.map(func(w):return w.target).all(func(c):return c in issued) and actual.size()==n and s.reinforced_walls.is_empty())
		assert(s.workers.filter(func(w):return w.tools.has("hammer")).size()==n)
		var slot:=save21();assert(slot.state.workers==s.workers)
		print("M21_ICE_REAL_BRACE_TRANSIT_F5 walls=",issued," workers=",actual.map(func(w):return [w.cell,w.target,w.tools,w.path])," t=",s.elapsed_ticks)
		quit();return
	var events:Array=[]
	var hit:=func(c):if c in [NORTH_LANE,SOUTH_LANE]:events.append([s.elapsed_ticks,c,s.rubble_depth.get(c,0)])
	s.visible_landslide_impact.connect(hit)
	if "control" in a:
		assert(s.reinforced_walls.is_empty())
		clock_until("both unreinforced walls make both real falls",func():return s.collapse_sources[NORTH_WALL].bursts==0 and s.collapse_sources[SOUTH_WALL].bursts==0,65.)
		assert(events.map(func(ev):return ev[1])==[NORTH_LANE,SOUTH_LANE,NORTH_LANE,SOUTH_LANE] and events.map(func(ev):return ev[2])==[1,1,2,2])
		assert(s.rubble_depth[NORTH_LANE]==2 and s.rubble_depth[SOUTH_LANE]==2)
		assert(s.structures[POWER21].get("integrity",100)==100 and s.structures[CLINIC21].powered)
		for p in [NORTH_LANE,SOUTH_LANE]:await site09(p,KEY_1)
		clock_until("native crews clear both doubled rubble lanes",func():return s.cells[NORTH_LANE]=="floor" and s.cells[SOUTH_LANE]=="floor",65.)
		assert(not s.rubble_depth.has(NORTH_LANE) and not s.rubble_depth.has(SOUTH_LANE) and s.workers.any(func(w):return w.tools.has("shovel")))
		print("M21_ICE_UNSUPPORTED_CONTROL_OK genuine impacts=",events," cleared both, air=",s.oxygen_remaining)
	elif "late" in a:
		assert(s.reinforced_walls.is_empty() and not s.rubble_depth.has(NORTH_LANE))
		clock_until("first genuine north collapse creates one layer before late support",func():return s.rubble_depth.get(NORTH_LANE,0)==1,45.)
		assert(events==[[510,NORTH_LANE,1]] and s.collapse_sources[NORTH_WALL].bursts==1 and s.cells[NORTH_LANE]=="rubble")
		await site09(NORTH_WALL,KEY_H)
		assert(NORTH_WALL in s.pending_wall_braces() or s.workers.any(func(w):return w.target==NORTH_WALL and w.state=="reinforcing"))
		clock_until("late but real hammer contact completes support",func():return s.reinforced_walls.has(NORTH_WALL),25.)
		assert(s.rubble_depth.get(NORTH_LANE,0)==1 and s.cells[NORTH_LANE]=="rubble" and s.collapse_sources[NORTH_WALL].bursts==1 and g.world._wall_armor.has(NORTH_WALL))
		assert(s.workers.any(func(w):return w.tools.has("hammer")) and events.filter(func(e):return e[1]==NORTH_LANE)==[[510,NORTH_LANE,1]])
		save21()
		print("M21_ICE_LATE_REAL_BRACE_F5 t=",s.elapsed_ticks," old rubble persists=",s.rubble_depth[NORTH_LANE]," remaining scheduled bursts=",s.collapse_sources[NORTH_WALL].bursts)
	elif "lateclear" in a:
		assert(s.reinforced_walls.has(NORTH_WALL) and s.rubble_depth.get(NORTH_LANE,0)==1 and s.collapse_sources[NORTH_WALL].bursts==1)
		clock_until("both old deadline intervals pass, late support only prevents future falls",func():return s.elapsed_ticks>=980,65.)
		assert(s.rubble_depth.get(NORTH_LANE,0)==1 and s.collapse_sources[NORTH_WALL].bursts==1 and events.all(func(e):return e[1]!=NORTH_LANE) and s.rubble_depth.get(SOUTH_LANE,0)==2)
		await site09(NORTH_LANE,KEY_1)
		clock_until("separate native shovel order clears the remaining old north layer",func():return s.cells[NORTH_LANE]=="floor",45.)
		assert(not s.rubble_depth.has(NORTH_LANE) and s.rubble_depth.get(SOUTH_LANE,0)==2 and s.reinforced_walls.has(NORTH_WALL) and s.workers.any(func(w):return w.tools.has("shovel")) and s.structures[CLINIC21].powered)
		print("M21_ICE_LATE_SUPPORT_COLD_CLEAR_OK old layer persisted through second deadline, explicit shovel clear, south untouched, north future suppressed")
	elif "northcold" in a or "bothcold" in a:
		var n:=2 if "bothcold" in a else 1
		assert(s.workers.filter(func(w):return w.state=="reinforcing" and w.tools.has("hammer") and w.target in [NORTH_WALL,SOUTH_WALL]).size()==n)
		clock_until("actual saved hammer carriers reach and complete walls",func():return s.reinforced_walls.has(NORTH_WALL) and (n==1 or s.reinforced_walls.has(SOUTH_WALL)),20.)
		assert(s.collapse_sources[NORTH_WALL].bursts==2 and s.cells[NORTH_LANE]=="floor" and g.world._wall_armor.has(NORTH_WALL))
		var completed_tick:int=s.elapsed_ticks
		clock_until("all native unprotected deadline intervals have passed",func():return s.elapsed_ticks>=980,65.)
		assert(s.cells[NORTH_LANE]=="floor" and not s.rubble_depth.has(NORTH_LANE) and s.collapse_sources[NORTH_WALL].bursts==2)
		if n==1:
			assert(not s.reinforced_walls.has(SOUTH_WALL) and s.rubble_depth[SOUTH_LANE]==2 and s.collapse_sources[SOUTH_WALL].bursts==0)
			assert(events.map(func(ev):return ev[1])==[SOUTH_LANE,SOUTH_LANE] and events.map(func(ev):return ev[2])==[1,2])
		else:
			assert(s.reinforced_walls.has(SOUTH_WALL) and s.cells[SOUTH_LANE]=="floor" and not s.rubble_depth.has(SOUTH_LANE) and s.collapse_sources[SOUTH_WALL].bursts==2 and events.is_empty() and g.world._wall_armor.has(SOUTH_WALL))
		assert(s.structures[CLINIC21].powered and s.oxygen_remaining==80.)
		save21()
		print("M21_ICE_WALLS_COLD_REAL_OK reinforced=",n," complete t=",completed_tick," actual impacts=",events," air=",s.oxygen_remaining)
	elif "win" in a:
		assert(s.reinforced_walls.has(NORTH_WALL) and s.reinforced_walls.has(SOUTH_WALL))
		for p in [Vector2i(10,6),Vector2i(21,3)]:
			await site09(p,KEY_1);clock_until("natural gallery opening "+str(p),func():return s.cells[p] in ["floor","rubble"],90.)
		for wave in 160:
			if s.finished or s.failed:break
			var options:Array[Vector2i]=[]
			for p:Vector2i in s.revealed:
				if s.cells[p]=="crystal" and not s.queued.has(p) and s._route(s.base,p,true)!=null:options.append(p)
			options.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
			for p:Vector2i in options.slice(0,maxi(0,8-s.queued.size())):await site09(p,KEY_1)
			steps(150)
		assert(s.finished and not s.failed and s.crystals==40 and s.active_worker_count()==7 and s.oxygen_remaining==80. and s.structures[CLINIC21].powered)
		assert(events.is_empty() and s.cells[NORTH_LANE]=="floor" and s.cells[SOUTH_LANE]=="floor")
		print("M21_ICE_SUPPORTS_REAL_WIN_OK stock=",s.crystals," mined=",s.delivered_crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks)
	else:assert(false,"unknown phase")
	s.visible_landslide_impact.disconnect(hit)
	g.queue_free();await process_frame;await process_frame;quit()
