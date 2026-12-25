extends "res://tests/campaign_field_belt_frontend_test.gd"
const RUBBLE:=Vector2i(6,4)
func go():
	await setup()
	if "old-field-read" in OS.get_cmdline_user_args():
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m03" and g.sim.automatic_field_tools() and not g.sim.resource_priority.has("field_belt") and g.sim.workers.all(func(w):return not w.has("belt_level")))
		assert(g.sim.workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel"))
		clock_until("old active shovel trip finished",func():return g.sim.cells[RUBBLE]=="floor",60.)
		assert(g.sim.workers.all(func(w):return not w.has("belt_level")))
		print("FIELD_BELT_PREVIOUS_SLOT_OK auto tool path preserved without retroactively imposing new belt limit")
		quit();return
	g.completed=["m01"];g._show_menu();await process_frame
	await launch_row(2);g.set_process(false);g._process(0.)
	assert(g.current_id=="m03")
	for i in 3:
		assert(select_worker(i))
		var hammer:Button=g.hud._miner_buttons["hammer"][0]
		assert(not hammer.disabled)
		input_click(hammer.get_global_rect().get_center());await process_frame
		clock_until("actual hammer "+str(i),func():return g.sim.workers[i].tools.has("hammer"),30.)
	assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools.size()==2))
	clock_until("two landslides",func():return g.sim.rubble_depth.get(RUBBLE,0)==2,40.)
	cell(RUBBLE,KEY_1)
	for i in 120:g._process(.05)
	assert(RUBBLE in g.sim.queued and g.sim.rubble_depth[RUBBLE]==2 and g.sim.workers.all(func(w):return not w.tools.has("shovel") and w.state=="idle"))
	assert(g.hud._status.text.contains("Пояса заполнены") and g.hud._status.text.contains("лопату"))
	await upgrade(0)
	clock_until("one actual extra slot",func():return g.sim.workers[0].belt_level==1,30.)
	clock_until("new automatic shovel fetch",func():return g.sim.workers[0].state=="fetching_tool" and g.sim.workers[0].get("tool_pending")=="shovel",10.)
	clock_until("cleared by newly qualified worker",func():return g.sim.cells[RUBBLE]=="floor",80.)
	assert(g.sim.workers[0].tools.has("shovel") and g.sim.workers[0].tools.size()==3 and g.sim.workers[1].tools.size()==2 and g.sim.workers[2].tools.size()==2)
	print("FIELD_BELT_CAPACITY_DISPATCH_OK all three full, no phantom shovel, real upgrade frees exactly one slot and restores work")
	quit()
