extends "res://tests/selected_driller_hold_frontend_test.gd"
# Exercise a real personal order after both naturally timed slides. The
# preexisting rubble is neither swept nor teleported through to satisfy it.
const UNSTABLE:=Vector2i(6,3)
const CROSSING:=Vector2i(6,4)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);var a:=OS.get_cmdline_user_args()
	if "fresh" in a or "legacy_capture" in a:await launch_row(2,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g._process(0.);var s=g.sim;assert(g.current_id=="m03" and s.cells[UNSTABLE]=="wall")
	var i:=2;var w:Dictionary=s.workers[i]
	if "fresh" in a or "legacy_capture" in a:
		clock_until("both unmodified ceiling layers settle",func():return s.rubble_depth.get(CROSSING,0)==2,18.)
		assert(w.state=="idle" and w.cell==Vector2i(2,6) and s.workers[1].cell==Vector2i(2,4))
		if "legacy_capture" in a:
			assert(s.resource_priority.get("selection_hold",false) and not s.resource_priority.has("personal_wall_order"))
			key(KEY_F5);print("M03_BEFORE_PERSONAL_WALL_CAPTURE_OK tick=",s.elapsed_ticks," depth=",s.rubble_depth[CROSSING]);quit();return
		assert(s.resource_priority.get("personal_wall_order",false))
		await hold_click(i);assert(g._selected_miner==i)
		var t:int=s.elapsed_ticks;key(KEY_SPACE);await click_right(UNSTABLE)
		assert(g.paused and s.elapsed_ticks==t and w.state=="idle" and not s.queued.has(UNSTABLE));key(KEY_SPACE)
		await click_right(UNSTABLE)
		assert(w.target==UNSTABLE and w.state=="moving" and w.path.size()>3 and s.queued.count(UNSTABLE)==1)
		var path:Array=w.path.duplicate()
		assert(path.has(CROSSING) and (Vector2i(path.back())-UNSTABLE).length_squared()==1)
		clock_until("selected far miner partly walks the route",func():return w.cell!=Vector2i(2,6) and not Vector2(w.pos).is_equal_approx(Vector2(w.cell)) and w.path.size()>1,8.)
		assert(s.workers[1].state=="idle" and not s.workers.any(func(k):return not is_same(k,w) and k.target==UNSTABLE))
		key(KEY_F5);assert(g.sim.message.contains("Сохран") or FileAccess.file_exists("user://mission_save.rrs"))
		print("M03_PERSONAL_ROUTE_F5_OK worker=",i," path=",path," now=",w.pos," dest=",w.target," tick=",s.elapsed_ticks," layers=",s.rubble_depth[CROSSING]);quit();return
	if "legacy" in a:
		assert(s.resource_priority.selection_hold and not s.resource_priority.has("personal_wall_order"))
		await hold_click(i);await click_right(UNSTABLE)
		assert(w.state=="idle" and s.queued.is_empty() and s.rubble_depth[CROSSING]==2)
		await click_map(UNSTABLE)
		clock_until("historic LMB assigns nearest, not chosen far worker",func():return s.workers.any(func(k):return k.target==UNSTABLE and k.state=="moving"),4.)
		var nearest:int=s.workers.find_custom(func(k):return k.target==UNSTABLE)
		assert(nearest!=i and w.state=="idle")
		print("M03_BEFORE_PERSONAL_WALL_CONTINUE_OK ordinary legacy RMB left wall alone, LMB assigned nearest=",nearest," instead of ",i);quit();return
	assert(w.target==UNSTABLE and w.state=="moving" and g._selected_miner==-1)
	var old:=Save.read_slot();assert(w.path==old.state.workers[i].path and w.pos==old.state.workers[i].pos and s.elapsed_ticks==old.state.elapsed_ticks)
	clock_until("same man reaches a physical wall after walking through rubble",func():return w.target==UNSTABLE and w.state=="digging" and w.progress>0.,35.)
	assert((w.cell-UNSTABLE).length_squared()==1 and s.workers[1].state=="idle")
	var face:Vector2i=w.cell;var contact:int=s.elapsed_ticks
	clock_until("same man clears unstable source",func():return s.cells[UNSTABLE]!="wall",20.)
	assert(not s.collapse_sources.has(UNSTABLE) and s.rubble_depth[CROSSING]==2 and not s.queued.has(UNSTABLE))
	print("M03_PERSONAL_ROUTE_COLD_OK worker=",i," cut from=",face," contact @",contact," wall cleared @",s.elapsed_ticks," rubble still two");quit()
