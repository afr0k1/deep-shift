extends "res://tests/campaign_field_belt_frontend_test.gd"
const GATE=Campaign.PATH_TO_POWER_GATE
const POOL=Campaign.PATH_TO_POWER_RESERVE
func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "m01" in args:
		assert(g.completed.is_empty())
		await launch_row(0);g.set_process(false);g._process(0.)
		assert(g.current_id=="m01" and g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]) and not g.sim.revealed.has(g.sim.base))
		assert(select_worker(0) and g.hud._belt_action.disabled)
		input_click(g.hud._miner_buttons["shovel"][0].get_global_rect().get_center());await process_frame
		assert(g.sim.workers[0].state=="idle" and not g.sim.workers[0].tools.has("shovel") and g.sim.message.contains("ещё не разведан"))
		cell(Vector2i(4,4),KEY_1)
		clock_until("natural depot discovery",func():return g.sim.revealed.has(g.sim.base),80.)
		for c in [Vector2i(4,7),Vector2i(3,2),Vector2i(8,3),Vector2i(11,2)]:cell(c,KEY_1)
		clock_until("eastern chamber",func():return g.sim.revealed.has(Vector2i(15,2)),190.)
		for c in [Vector2i(15,2),Vector2i(16,5),Vector2i(18,3)]:cell(c,KEY_1)
		clock_until("M01 victory",func():return g.sim.finished and g.completed.has("m01"),510.)
		assert(g.sim.crystals==5)
		print("M01_FIELD_EQUIPMENT_OK hidden store denies tool and belt action, original drill path wins 5/5")
		quit();return
	if "m02" in args:
		assert(g.completed.has("m01"))
		await launch_row(1);g.set_process(false);g._process(0.)
		assert(g.current_id=="m02" and g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
		cell(GATE,KEY_1)
		clock_until("natural reserve breach",func():return g.sim.revealed.has(POOL),120.)
		assert(g.sim.cells[GATE]=="rubble" and g.sim.rubble_depth[GATE]==1)
		cell(GATE,KEY_1)
		clock_until("automatic shovel fetch",func():return g.sim.workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel"),50.)
		assert(g.sim.workers.filter(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel").size()==1)
		key(KEY_F5);assert(not Save.read_slot().is_empty())
		print("M02_FIELD_EQUIPMENT_SAVED physical shovel trip from original natural wall deposit")
		quit();return
	if "m02-read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		assert(g.current_id=="m02" and GATE in g.sim.queued and g.sim.workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel"))
		clock_until("physical clearance",func():return g.sim.cells[GATE]=="floor",100.)
		assert(g.sim.workers.filter(func(w):return w.get("tools",[]).has("shovel")).size()==1 and not g.sim.rubble_depth.has(GATE))
		print("M02_FIELD_EQUIPMENT_COLD_OK no duplicate pickup, original deposit removed")
		quit();return
	assert(false,"required mode")
