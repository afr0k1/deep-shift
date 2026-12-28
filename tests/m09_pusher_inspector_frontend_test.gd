extends "res://tests/campaign_field_belt_frontend_test.gd"

func go():
	await setup()
	var args=OS.get_cmdline_user_args()
	if "old" in args or "resume_fetch" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	else:
		assert(g.completed.has("m09"));await launch_row(8,true)
	g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m09" and s.recover_cell==Vector2i(24,14))
	var marker:bool=s.ice_field_pusher()
	if "resume_fetch" in args:
		var old:=Save.read_slot()
		assert(marker and s.workers[0].state=="fetching_tool" and s.workers[0]==old.state.workers[0] and s.workers[0].tool_pending=="pusher" and not s.workers[0].tools.has("pusher") and not s.defense_alert_active)
		var start:int=s.elapsed_ticks;var bank:int=s.crystals
		clock_until("worker physically reaches tool store and completes pickup",func():return s.workers[0].tools.has("pusher"),10.)
		assert(s.workers[0].cell==s.base and s.workers[0].state=="idle" and not s.workers[0].has("tool_pending") and s.workers[0].tools.count("pusher")==1 and s.workers[0].tools.has("drill") and s.crystals==bank and s.delivered_crystals==0 and not s.finished and not s.recovered_vehicle)
		assert(select_worker(0));var action:Button=g.hud._miner_buttons["pusher"][0]
		assert(action.disabled)
		input_click(action.get_global_rect().get_center());await process_frame
		assert(s.workers[0].state=="idle" and s.workers[0].tools.count("pusher")==1)
		key(KEY_F5);assert(Save.read_slot().state.workers[0]==s.workers[0])
		print("FROZEN_PUSHER_COLD_TOOL_OK picked once tick ",s.elapsed_ticks," after ",s.elapsed_ticks-start," remaining, stored at ",s.base)
		quit();return
	var snapshot:Array=[s.elapsed_ticks,s.ore,s.crystals,s.delivered_crystals,s.recovered_vehicle,s.workers.duplicate(true),s.revealed.duplicate(true),s.monsters.duplicate(true)]
	key(KEY_F4);assert(g.paused and g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Взять толкатель")==marker)
	key(KEY_F4);assert(not g.paused)
	assert(select_worker(0))
	var alarm:Button=g.hud._defense_button;var tool:Button=g.hud._miner_buttons["pusher"][0]
	var ice:Button=g.hud._miner_buttons["freezer"][0]
	if not marker:
		assert("old" in args and not alarm.is_visible_in_tree() and not tool.is_visible_in_tree() and not ice.is_visible_in_tree() and not s.defense_alert_active)
		print("FROZEN_PUSHER_OLD_HUD_OK no new hint/buttons in real historic cold");quit();return
	assert(not s.defense_alert_active and alarm.tooltip_text.contains("на посту") and not alarm.tooltip_text.contains("повреждении здания") and tool.text=="Взять толкатель")
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
		root.size=size;await process_frame;await process_frame
		for mode in ["compact","auto","large"]:
			g.hud.set_ui_scale(mode);g.radar.set_ui_scale(mode);g._process(0.);await process_frame
			assert(not ice.is_visible_in_tree() and alarm.is_visible_in_tree() and tool.is_visible_in_tree() and not tool.disabled)
			for button in [alarm,tool]:
				assert(root.get_visible_rect().grow(.3).encloses(button.get_global_rect()),str(size,mode,button.name,button.get_global_rect()))
			for other in [alarm,g.hud._miner_buttons["drill"][0],g.hud._miner_buttons["hammer"][0],g.hud._miner_buttons["shovel"][0],g.hud._belt_action]:
				if other.is_visible_in_tree():assert(not tool.get_global_rect().intersects(other.get_global_rect()),str(size,mode,other.name))
			assert(not g.hud._rail.get_global_rect().intersects(alarm.get_global_rect()),str(size,mode))
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame;g._process(0.)
	assert(snapshot==[s.elapsed_ticks,s.ore,s.crystals,s.delivered_crystals,s.recovered_vehicle,s.workers,s.revealed,s.monsters])
	input_click(alarm.get_global_rect().get_center());await process_frame
	assert(s.defense_alert_active and alarm.text=="Отбой" and not s._guard_on_duty(s.workers[0]))
	input_click(alarm.get_global_rect().get_center());await process_frame
	assert(not s.defense_alert_active and alarm.text=="Тревога")
	input_click(tool.get_global_rect().get_center());await process_frame
	assert(s.workers[0].state=="fetching_tool" and s.workers[0].get("tool_pending")=="pusher" and not s.workers[0].tools.has("pusher"))
	if "save_fetch" in args:
		clock_until("worker visibly moving to the store",func():return s.workers[0].state=="fetching_tool" and not s.workers[0].path.is_empty() and not Vector2(s.workers[0].pos).is_equal_approx(Vector2(s.workers[0].cell)),3.)
		key(KEY_F5);assert(Save.read_slot().state.workers[0]==s.workers[0] and s.workers[0].tool_pending=="pusher" and not s.workers[0].tools.has("pusher"))
		print("FROZEN_PUSHER_TOOL_IN_TRANSIT_F5_OK tick ",s.elapsed_ticks," pos ",s.workers[0].pos," remaining physical path ",s.workers[0].path)
	print("FROZEN_PUSHER_HUD_OK 18 layouts, starter guard tool visible no freezer, alarm and native tool fetch, no state side effects")
	quit()
