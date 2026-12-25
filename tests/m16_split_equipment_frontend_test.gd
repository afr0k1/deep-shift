extends "res://tests/campaign_field_belt_frontend_test.gd"
const GATE:=Vector2i(13,8)
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "write" in args:
		for i in range(1,16):g.completed.append("m%02d"%i)
		g._show_menu();await process_frame
		await launch_row(15);g.set_process(false);g._process(0.)
		assert(g.current_id=="m16" and g.sim.workers.size()==6 and g.sim.crystals==7 and g.sim.oxygen_remaining<0)
		var ix:int=g.sim.workers.find_custom(func(w):return w.cell.x>13)
		assert(ix>=0 and g.sim._route(g.sim.workers[ix].cell,g.sim.base,false)==null and g.sim.workers[ix].tools==["drill"])
		assert(select_worker(ix))
		var shovel:Button=g.hud._miner_buttons["shovel"][0]
		input_click(shovel.get_global_rect().get_center());await process_frame
		assert(g.sim.workers[ix].state=="idle" and not g.sim.workers[ix].tools.has("shovel") and g.sim.message.contains("нет прохода"))
		# Normal surveyed dividing wall; no new cave, stock, or oxygen changes.
		cell(GATE,KEY_1)
		clock_until("actual division breached",func():return g.sim.cells[GATE] in ["floor","rubble"] and g.sim._route(g.sim.workers[ix].cell,g.sim.base,false)!=null and g.sim.workers[ix].state=="idle",65.)
		assert(select_worker(ix))
		input_click(g.hud._miner_buttons["shovel"][0].get_global_rect().get_center());await process_frame
		assert(g.sim.workers[ix].state=="fetching_tool" and not g.sim.workers[ix].path.is_empty() and not g.sim.workers[ix].tools.has("shovel"))
		key(KEY_F5);var slot:Dictionary=Save.read_slot()
		assert(not slot.is_empty() and slot.state.workers[ix].state=="fetching_tool")
		print("M16_SPLIT_EQUIPMENT_SAVED actual hidden passage blocked tool; same east worker now physically heads to store index=",ix)
		quit();return
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m16" and g.sim.oxygen_remaining<0 and g.sim.food_enabled and g.sim.battery_mode)
		var ix:int=g.sim.workers.find_custom(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel")
		assert(ix>=0 and not g.sim.workers[ix].tools.has("shovel"))
		clock_until("same isolated miner reaches depot",func():return g.sim.workers[ix].tools.has("shovel"),50.)
		assert(g.sim.workers[ix].cell==g.sim.base and g.sim.workers[ix].belt_level==0)
		assert(g.sim.workers.filter(func(w):return w.tools.has("shovel")).size()==1)
		print("M16_SPLIT_EQUIPMENT_COLD_OK no phantom supply through solid divider; one physical tool")
		quit();return
	assert(false,"required test mode")
