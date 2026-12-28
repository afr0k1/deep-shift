extends "res://tests/m24_parallel_engineer_frontend_test.gd"
const PAD:=Vector2i(4,8)
const SAFE:=Vector2i(4,10)
func move_worker(i:int,c:Vector2i,rig:=false):
	key(KEY_1)
	if rig:g.world.vehicle_pressed.emit(i)
	else:g.world.miner_pressed.emit(i)
	g.world.ground_command.emit(c)
	clock_until("worker physically reaches "+str(c),func():return g.sim.workers[i].cell==c and g.sim.workers[i].state=="idle",30.)
func switch_workshop():
	await inspect_cell(WORKSHOP);var b:Button=g.hud._power_action
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
func go():
	await setup();var args:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m24" and g.sim.structures[PLANT].get("integrity",100)==30)
	var ix:int=g.sim.workers.find_custom(func(w):return w.get("engineer",false))
	assert(ix>=0)
	var w:Dictionary=g.sim.workers[ix]
	if "mount" in args:
		assert(count_engineers()==1 and w.vehicle=="" and w.tools==["drill"] and g.sim.structures[WORKSHOP].powered)
		for c in [Vector2i(4,2),Vector2i(6,2)]:
			g.world.focus_cell(c,8.,-.7);g.world.render(g.sim,0.);cell(c,KEY_1)
		clock_until("originally unfunded purchases paid with real crystals",func():return g.sim.crystals>=2 and g.sim.workers.all(func(k):return k.state=="idle"),75.)
		var stock:Array=[g.sim.ore,g.sim.crystals]
		act("teleport_pad",PAD);assert(g.sim.structures.get(PAD,{}).get("powered",false))
		move_worker(ix,PAD)
		act("vehicle",PAD);clock_until("sole engineer boards ordinary paid Digger",func():return w.vehicle=="small_digger",10.)
		assert([g.sim.ore,g.sim.crystals]==[stock[0]-4,stock[1]-2])
		move_worker(ix,SAFE,true)
		key(KEY_F5);assert(Save.read_slot().state.workers[ix].vehicle=="small_digger")
		print("M24_SOLE_ENGINEER_AT_WHEEL ix=",ix," pos=",w.cell," stock=",stock," -> ",[g.sim.ore,g.sim.crystals]);quit();return
	assert(w.vehicle=="small_digger" and w.cell==SAFE and w.state=="idle")
	if "dark" in args:
		await switch_workshop();assert(not g.sim.structures[WORKSHOP].powered)
		await request_repair_at(PLANT)
		for i in 150:g._process(1./30.)
		assert(count_engineers()==1 and PLANT in g.sim.pending_repairs() and g.sim.workers.all(func(k):return k.state!="training_engineer") and g.sim.structures[PLANT].get("integrity",100)==30)
		key(KEY_F5);assert(Save.read_slot().state.resource_priority.get("pending_repairs",[])==[PLANT])
		print("M24_MOUNTED_PENDING_DARK actual 30% plant, no training in dark workshop");quit();return
	if "park" in args:
		assert(g.sim.structures[WORKSHOP].powered)
		key(KEY_1);g.world.vehicle_pressed.emit(ix);g._process(0.);await process_frame
		var b:Button=g.hud._parking_action;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		assert(w.vehicle=="" and g.sim.parked_vehicles[SAFE].kind=="small_digger")
		await request_repair_at(PLANT)
		clock_until("the existing free specialist fetches wrench and finishes",func():return g.sim.structures[PLANT].get("integrity",100)==100,45.)
		assert(count_engineers()==1 and w.tools.has("spanner") and g.sim.pending_repairs().is_empty())
		print("M24_PARKED_ENGINEER_REUSED no replacement course");quit();return
	if "light" in args:
		assert(not g.sim.structures[WORKSHOP].powered and PLANT in g.sim.pending_repairs() and count_engineers()==1)
		await switch_workshop();assert(g.sim.structures[WORKSHOP].powered)
		if "old" in args:
			var start:int=g.sim.elapsed_ticks
			for i in 600:g._process(1./30.)
			assert(w.vehicle=="small_digger" and g.sim.structures[PLANT].get("integrity",100)==30 and count_engineers()==1 and PLANT in g.sim.pending_repairs() and not g.sim.workers.any(func(k):return k.state=="training_engineer"))
			print("M24_MOUNTED_BLOCKED old no one trained after ",g.sim.elapsed_ticks-start," ticks despite powered workshop and spare miners");quit();return
		clock_until("one reachable replacement begins course",func():return g.sim.workers.any(func(k):return k.state=="training_engineer"),8.)
		var j:int=g.sim.workers.find_custom(func(k):return k.state=="training_engineer")
		assert(j!=ix and not g.sim.workers[j].get("engineer",false))
		clock_until("earned second qualification and genuine walk to store",func():return g.sim.workers[j].state=="fetching_tool" and g.sim.workers[j].get("tool_pending")=="spanner",35.)
		assert(count_engineers()==2 and not g.sim.workers[j].tools.has("spanner") and w.vehicle=="small_digger")
		key(KEY_F5);assert(Save.read_slot().state.workers[j].tool_pending=="spanner")
		print("M24_MOUNTED_SECOND_COURSE_SAVED ix=",ix," j=",j);quit();return
	if "finish" in args:
		var j:int=g.sim.workers.find_custom(func(k):return k.state=="fetching_tool" and k.get("tool_pending")=="spanner")
		assert(j>=0 and count_engineers()==2)
		var repairer:Dictionary=g.sim.workers[j]
		clock_until("qualified replacement takes key at depot",func():return repairer.tools.has("spanner"),25.)
		assert(repairer.cell==g.sim.base and repairer.tools.count("spanner")==1)
		clock_until("replacement reaches damaged plant and works on it",func():return repairer.state=="repairing" and repairer.path.is_empty() and repairer.progress>.3,30.)
		assert(repairer.target==PLANT and g.sim.structures[PLANT].get("integrity",100)==30)
		clock_until("plant recovers actual integrity",func():return g.sim.structures[PLANT].get("integrity",100)==100,5.)
		assert(g.sim.structures[PLANT].powered and w.vehicle=="small_digger" and w.cell==SAFE and count_engineers()==2 and g.sim.pending_repairs().is_empty())
		print("M24_MOUNTED_REPLACEMENT_REPAIRED 30->100, paid digger remained at ",SAFE," crew=",g.sim.workers.size());quit();return
	assert(false,"required stage")
