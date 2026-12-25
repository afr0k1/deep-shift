extends "res://tests/campaign_field_belt_frontend_test.gd"
const GAP:=Vector2i(2,8)
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	var id:="m21" if "m21" in args else "m18"
	var air_cell:=Vector2i(1,8) if id=="m21" else Vector2i(1,6)
	if "write" in args:
		for i in range(1,21):g.completed.append("m%02d"%i)
		g._show_menu();await process_frame
		await launch_row(20 if id=="m21" else 17);g.set_process(false);g._process(0.)
		assert(g.current_id==id and g.sim.rubble_depth[GAP]==2 and not g.sim.structures[air_cell].powered)
		assert(g.sim.workers.all(func(w):return w.tools==["drill"] and w.belt_level==0))
		cell(GAP,KEY_1)
		clock_until("actual depot shovel request",func():return g.sim.workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel"),15.)
		assert(g.sim.rubble_depth[GAP]==2 and not g.sim.structures[air_cell].powered)
		var count:int=g.sim.workers.filter(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel").size()
		assert(count==1 and g.sim.workers.all(func(w):return not w.tools.has("shovel")))
		key(KEY_F5);var slot:Dictionary=Save.read_slot()
		assert(not slot.is_empty() and slot.state.oxygen_remaining==g.sim.oxygen_remaining)
		print("AIR_FIELD_SHOVEL_SAVED ",id," oxygen=",g.sim.oxygen_remaining," original two layers remain")
		quit();return
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id==id and not g.sim.structures[air_cell].powered and g.sim.rubble_depth[GAP]==2)
		var widx:int=g.sim.workers.find_custom(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel")
		assert(widx>=0)
		clock_until("actual physical shovel",func():return g.sim.workers[widx].tools.has("shovel"),30.)
		assert(g.sim.workers[widx].cell==g.sim.base)
		clock_until("both original rubble layers removed",func():return g.sim.cells[GAP]=="floor",40.)
		assert(not g.sim.structures[air_cell].powered and not g.sim.roads.has(GAP) and g.sim.oxygen_remaining>0)
		cell(GAP,KEY_2)
		clock_until("existing life-support physically powered",func():return g.sim.roads.get(GAP,false) and g.sim.structures[air_cell].powered,25.)
		assert(g.sim.workers.filter(func(w):return w.tools.has("shovel")).size()==1)
		assert(g.sim.oxygen_rate()>0 if id=="m21" else g.sim.oxygen_rate()==0.)
		print("AIR_FIELD_SHOVEL_COLD_OK ",id," oxygen=",g.sim.oxygen_remaining," original life-support restored without duplicated tool")
		quit();return
	assert(false,"required mode")
