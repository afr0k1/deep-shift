extends "res://tests/campaign_field_belt_frontend_test.gd"
const WALL:=Vector2i(9,6)
const LANDING:=Vector2i(9,7)
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		for i in range(1,15):g.completed.append("m%02d"%i)
		g._show_menu();await process_frame
		await launch_row(14);g.set_process(false);g._process(0.)
		assert(g.current_id=="m15" and g.sim.collapse_sources[WALL].bursts==2 and g.sim.cells[LANDING]=="floor")
		cell(WALL,KEY_H);g._process(.05)
		assert(WALL in g.sim.pending_wall_braces() and g.sim.workers.filter(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="hammer").size()==1)
		key(KEY_F5);assert(not Save.read_slot().is_empty())
		print("M15_BRACE_TOOL_SAVED one actual hammer trip before authored early collapse")
		quit();return
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m15" and WALL in g.sim.pending_wall_braces())
		clock_until("physical preventative reinforcement",func():return g.sim.reinforced_walls.has(WALL),45.)
		assert(g.sim.workers.filter(func(w):return w.tools.has("hammer")).size()==1)
		var remaining:int=g.sim.collapse_sources[WALL].bursts
		assert(remaining==2 and g.sim.cells[LANDING]=="floor")
		for i in 650:g._process(.05)
		assert(g.sim.collapse_sources[WALL].bursts==remaining and g.sim.cells[LANDING]=="floor")
		print("M15_BRACE_TOOL_COLD_OK both original periodic falls prevented by actual hammer trip and reinforcement")
		quit();return
	assert(false,"required mode")
