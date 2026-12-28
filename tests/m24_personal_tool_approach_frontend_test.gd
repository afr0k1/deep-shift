extends "res://tests/m03_depot_pickup_approach_frontend_test.gd"
const CROSS:=Vector2i(4,7)
const START:=Vector2i(4,5)
const IX:=2
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id=="m24" and g.sim.rubble_depth[CROSS]==2)
	var w:Dictionary=g.sim.workers[IX]
	if "prepare" in args:
		assert(w.state=="idle" and w.tools==["drill"])
		direct(IX,START)
		key(KEY_F5);assert(Save.read_slot().state.workers[IX].cell==START)
		print("PERSONAL_DEPOT_READY");quit();return
	assert(w.state=="idle" and w.cell==START and w.tools==["drill"] and select_worker(IX))
	var button:Button=g.hud._miner_buttons["hammer"][0]
	assert(button.is_visible_in_tree() and not button.disabled)
	input_click(button.get_global_rect().get_center());await process_frame
	assert(w.state=="fetching_tool" and w.tool_pending=="hammer" and w.path.size()==4)
	var path:Array=w.path.duplicate()
	assert((CROSS in path)==("old" in args))
	var start:int=g.sim.elapsed_ticks
	key(KEY_SPACE);for i in 45:g._process(1./30.)
	assert(w.path==path and g.sim.elapsed_ticks==start and not w.tools.has("hammer"));key(KEY_SPACE)
	clock_until("chosen miner reaches actual store",func():return w.cell==g.sim.base and w.path.is_empty(),10.)
	var a:int=g.sim.elapsed_ticks-start
	assert(not w.tools.has("hammer") and a==(56 if "old" in args else 40))
	clock_until("chosen miner finishes pickup at store",func():return w.tools.has("hammer"),3.)
	assert(g.sim.rubble_depth[CROSS]==2 and g.sim.workers.filter(func(other):return other.tools.has("hammer")).size()==1)
	assert(g.sim.elapsed_ticks-start==a+12)
	print("PERSONAL_DEPOT_DONE actor=",IX," path=",path," travel_ticks=",a," pickup_ticks=",g.sim.elapsed_ticks-start)
	quit()
