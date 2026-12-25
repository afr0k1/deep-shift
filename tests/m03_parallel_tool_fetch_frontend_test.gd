extends "res://tests/campaign_field_belt_frontend_test.gd"
const A:=Vector2i(3,7)
const B:=Vector2i(8,3)
const WALL1:=Vector2i(6,3)
const WALL2:=Vector2i(10,1)
func fetchers(tool:String)->Array:
	return g.sim.workers.filter(func(w):return w.state=="fetching_tool" and w.get("tool_pending")==tool)
func go():
	var args:=OS.get_cmdline_user_args()
	if "fixture" in args:
		var sim=preload("res://game/mine_sim.gd").new()
		var accessible:=Vector2i(4,1)
		var isolated:=Vector2i(7,2)
		sim.load_mission({"rows":["SSSSSSSSSS","SBW..S...S","S.W..S...S","S.W..S...S","SSSSSSSSSS"],"goal":99,"strict_tools":true,"auto_field_tools":true,"field_belt":true,"initial_rubble":[{"cell":accessible,"depth":1},{"cell":isolated,"depth":1}]})
		assert(sim._route(sim.base,isolated,true)==null and sim._route(sim.base,accessible,true)!=null)
		sim.action_at(isolated,"dig");sim.advance(.10)
		assert(sim.workers.all(func(w):return w.state=="idle"))
		sim.action_at(accessible,"dig");sim.advance(.10)
		assert(sim.workers.filter(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel").size()==1)
		sim.advance(20.)
		assert(sim.cells[accessible]=="floor" and sim.cells[isolated]=="rubble" and sim.workers.filter(func(w):return w.tools.has("shovel")).size()==1)
		print("PARALLEL_TOOL_UNREACHABLE_FIXTURE_OK disconnected visible order never generated an extra pickup")
		quit();return
	await setup()
	var hammer:bool="hammer" in args
	var cancelling:bool="cancel-read" in args
	var read:bool="read" in args or cancelling
	var targets:Array=[WALL1,WALL2] if hammer else [A,B]
	var tool:="hammer" if hammer else "shovel"
	if read:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m03" and fetchers(tool).size()==2)
		assert(g.sim.workers.filter(func(w):return w.get("tools",[]).has(tool)).is_empty())
		for c in targets:assert(c in (g.sim.pending_wall_braces() if hammer else g.sim.queued))
		if cancelling:
			key(KEY_F6);await process_frame
			if hammer:
				input_click(g.hud._service_jobs_button.get_global_rect().get_center());await process_frame
				assert(g.sim.service_jobs_enabled())
			var category:="brace" if hammer else "clear"
			var button:Button=g.hud._job_rows[category][0]
			input_click(button.get_global_rect().get_center());await process_frame
			assert(not g.sim.job_enabled(category))
			clock_until("both committed pickups finish while category paused",func():return g.sim.workers.filter(func(w):return w.get("tools",[]).has(tool)).size()==2,60.)
			for c in targets:
				assert(c in (g.sim.pending_wall_braces() if hammer else g.sim.queued))
				assert(not g.sim.workers.any(func(w):return w.target==c))
			cell(targets[1],KEY_H if hammer else KEY_1)
			assert(not targets[1] in (g.sim.pending_wall_braces() if hammer else g.sim.queued))
			input_click(button.get_global_rect().get_center());await process_frame
			assert(g.sim.job_enabled(category))
			clock_until("only remaining independent task completes",func():return g.sim.reinforced_walls.has(targets[0]) if hammer else g.sim.cells[targets[0]]=="floor",80.)
			assert(not g.sim.reinforced_walls.has(targets[1]) if hammer else g.sim.cells[targets[1]]=="rubble")
			assert(fetchers(tool).is_empty() and g.sim.workers.filter(func(w):return w.get("tools",[]).has(tool)).size()==2)
			print("M03_PARALLEL_TOOL_CANCEL_OK ",tool," category held both jobs, cancellation kept exactly one task")
			quit();return
		var saw_parallel:=false
		for i in 2500:
			g._process(.05)
			var active:=0
			for c in targets:
				var count:int=g.sim.workers.filter(func(w):return w.target==c and w.state in ["moving","digging","reinforcing"]).size()
				assert(count<=1)
				active+=count
			saw_parallel = saw_parallel or active==2
			assert(g.sim.workers.filter(func(w):return w.get("tools",[]).has(tool) or (w.state=="fetching_tool" and w.get("tool_pending")==tool)).size()<=2)
			if targets.all(func(c):return g.sim.reinforced_walls.has(c) if hammer else g.sim.cells[c]=="floor"):break
		assert(targets.all(func(c):return g.sim.reinforced_walls.has(c) if hammer else g.sim.cells[c]=="floor"))
		assert(g.sim.workers.filter(func(w):return w.get("tools",[]).has(tool)).size()==2 and saw_parallel)
		print("M03_PARALLEL_TOOL_COLD_OK ",tool," two independent actual assignments, no third, simultaneous target work")
		quit();return
	g.completed=["m01"];g._show_menu();await process_frame;await launch_row(2);g.set_process(false);g._process(0.)
	assert(g.current_id=="m03" and g.sim.workers.all(func(w):return w.tools==["drill"]))
	if not hammer:
		for c in targets:cell(c,KEY_1)
		clock_until("two excavated loose deposits",func():return targets.all(func(c):return g.sim.cells.get(c)=="rubble") and g.sim.workers.all(func(w):return w.state=="idle"),100.)
	for c in targets:
		cell(c,KEY_H if hammer else KEY_1)
		g._process(.05)
	var count:=fetchers(tool).size()
	print("M03_PARALLEL_TOOL ",tool," pending=",targets," concurrent fetchers=",count)
	assert(targets.all(func(c):return c in (g.sim.pending_wall_braces() if hammer else g.sim.queued)))
	if "baseline" in args:
		assert(count==1);quit();return
	assert(count==2)
	assert(g.sim.workers.filter(func(w):return w.get("tools",[]).has(tool)).is_empty())
	key(KEY_F5);assert(not Save.read_slot().is_empty())
	print("M03_PARALLEL_TOOL_SAVED ",tool," two depot journeys in progress, distinct work still queued")
	quit()
