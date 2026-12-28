extends "res://tests/campaign_field_belt_frontend_test.gd"
const RUBBLE:=Vector2i(6,4)
const WALL:=Vector2i(6,3)
const EAST:=Vector2i(7,4)
const SOUTH:=Vector2i(4,7)

func direct(i:int,c:Vector2i):
	assert(select_worker(i))
	var pt:=screen_cell(c)
	for look in 94:
		if pt.is_finite() and not g.world._is_crew_pointer_blocked(pt):break
		var proj:Vector2=g.world.cam.unproject_position(Vector3(c.x,.05,c.y))-Vector2(root.size)*.5
		if absf(proj.x)>225:key(KEY_RIGHT if proj.x>0 else KEY_LEFT)
		elif absf(proj.y)>125:key(KEY_DOWN if proj.y>0 else KEY_UP)
		else:key(KEY_Q)
		g.world.render(g.sim,0.);pt=screen_cell(c)
	assert(pt.is_finite() and not g.world._is_crew_pointer_blocked(pt))
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_RIGHT;e.position=pt;e.pressed=pressed
		root.push_input(e,true)
	assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==c)
	clock_until("worker "+str(i)+" reaches "+str(c),func():return g.sim.workers[i].cell==c and g.sim.workers[i].state=="idle",30.)

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "prepare" in args:
		assert(Campaign.entry("m03",g.completed).unlocked)
		await launch_row(2,true);g.set_process(false);g._process(0.)
		clock_until("two natural falls on the store road",func():return g.sim.rubble_depth.get(RUBBLE)==2,30.)
		direct(2,Vector2i(11,4));direct(0,EAST);direct(1,SOUTH)
		assert(g.sim.workers.all(func(w):return w.tools==["drill"] and w.state=="idle"))
		key(KEY_F5);assert(Save.read_slot().state.workers[1].cell==SOUTH)
		print("DEPOT_PICKUP_STAGED");quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id=="m03" and g.sim.rubble_depth[RUBBLE]==2)
	var expected:=0 if "old" in args else 1
	var tool:="shovel" if "shovel" in args else "hammer"
	var original:int=g.sim.elapsed_ticks
	if "cold" not in args:
		assert(g.sim.workers[0].cell==EAST and g.sim.workers[1].cell==SOUTH)
		for index in 2:
			var w:Dictionary=g.sim.workers[index]
			var raw:Array=g.sim._route(w.cell,g.sim.base,false,false,false,g.sim.fog_enabled)
			print("DEPOT_PATH worker=",index," from=",w.cell," route=",raw," cost=",g.sim._foot_route_ticks(raw,false))
			assert(raw.size()==6 and (RUBBLE in raw)==(index==0))
		cell(RUBBLE if tool=="shovel" else WALL,KEY_1 if tool=="shovel" else KEY_H)
		clock_until("one worker physically sent to the depot",func():return g.sim.workers.any(func(w):return w.state=="fetching_tool"),2.)
		assert(g.sim.workers.filter(func(w):return w.state=="fetching_tool").size()==1)
		var picked:int=g.sim.workers.find_custom(func(w):return w.state=="fetching_tool")
		print("DEPOT_CHOSEN id=",picked," tool=",tool," tick=",g.sim.elapsed_ticks)
		assert(picked==expected)
		while g.sim.elapsed_ticks-original<6:g._process(1./30.)
		var w:Dictionary=g.sim.workers[picked];assert(w.pos!=Vector2(w.cell) and not w.tools.has(tool))
		key(KEY_F5);assert(Save.read_slot().state.workers[picked].tool_pending==tool)
		print("DEPOT_PICKUP_INFLIGHT base_tick=",original," save_tick=",g.sim.elapsed_ticks);quit();return
	var w:Dictionary=g.sim.workers[expected]
	assert(w.state=="fetching_tool" and w.tool_pending==tool and w.target==g.sim.base and not w.tools.has(tool))
	var reached:=false
	for frame in 2200:
		g._process(1./30.)
		if not reached and w.cell==g.sim.base and w.path.is_empty() and not w.tools.has(tool):
			reached=true
			assert(g.sim.elapsed_ticks-original==(268 if "old" in args else 216))
			print("DEPOT_REAL_CONTACT cold_ticks=",g.sim.elapsed_ticks-original," at=",g.sim.elapsed_ticks)
		if w.tools.has(tool):break
	assert(reached and w.tools.has(tool) and w.cell==g.sim.base and g.sim.elapsed_ticks-original==(280 if "old" in args else 228))
	print("DEPOT_REAL_PICKUP cold_ticks=",g.sim.elapsed_ticks-original," at=",g.sim.elapsed_ticks," worker=",expected)
	assert(g.sim.workers.filter(func(other):return other.tools.has(tool)).size()==1)
	if tool=="hammer":
		clock_until("worker braces actual wall",func():return g.sim.reinforced_walls.has(WALL),45.)
		assert(g.sim.rubble_depth[RUBBLE]==2)
	else:
		clock_until("worker clears both layers of rubble",func():return g.sim.cells[RUBBLE]=="floor",60.)
		assert(not g.sim.reinforced_walls.has(WALL))
	print("DEPOT_PICKUP_COLD_OK tool=",tool," six ticks before F5");quit()
