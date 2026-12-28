extends "res://tests/m24_hold_hazard_seam_frontend_test.gd"
# Real belt capacity, existing damage alarm, hybrid panel and retained gear.
const VULNERABLE:=Vector2i(3,7)
var alarms:Array=[]
var bites:Array=[]
func press(button:Button):
	assert(button.is_visible_in_tree() and not button.disabled)
	input_click(button.get_global_rect().get_center());await process_frame;g._process(0.)
func brief(expected:bool):
	var t:int=g.sim.elapsed_ticks;key(KEY_F4)
	assert(g.pause_menu.reading_brief and g.paused and g.pause_menu._brief_text.text.contains("лавовым монстром на сухом подходе")==expected)
	key(KEY_F4);assert(not g.paused and g.sim.elapsed_ticks==t)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(23,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim;var alarm:Button=g.hud._defense_button
	assert(g.current_id=="m24" and s.resource_priority.get("field_alarm_only",false) and alarm.is_visible_in_tree() and not s.freezer_available())
	if "old" in a:
		assert(not s.lava_field_pusher() and not s.pusher_available() and not g.hud._pusher_available)
		assert(not alarm.tooltip_text.contains("толкател"));brief(false)
		print("HOT_PROTECTION_HISTORIC_ALARM_OK old M24 retains damage alarm without new tool or hint");quit();return
	assert(s.pusher_available() and s.lava_field_pusher());brief(true)
	s.creature_audio_event.connect(func(c,p):if c=="monster_crunch":bites.append([g.sim.elapsed_ticks,p,g.sim.crystals]))
	s.defense_alarm_changed.connect(func(active):alarms.append([g.sim.elapsed_ticks,active]))
	if "fresh" in a:
		assert(not s.defense_alert_active and alarm.tooltip_text.contains("толкателем") and alarm.tooltip_text.contains("повреждении"))
		await auto_haul(false);await use_mode(VULNERABLE,KEY_3);assert(s.structures[VULNERABLE].get("integrity",100)==100 and s.structures[VULNERABLE].powered);key(KEY_1)
		await hold_click(0);assert(g._selected_miner==0 and s.workers[0].tools==["drill"])
		var shovel:Button=g.hud._miner_buttons["shovel"][0];var tool:Button=g.hud._miner_buttons["pusher"][0];var key_tool:Button=g.hud._miner_buttons["spanner"][0]
		var layout_count:=0;var original_tick:int=s.elapsed_ticks
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
			root.size=size;await process_frame;await process_frame
			for scale_type in ["compact","auto","large"]:
				g.hud.set_ui_scale(scale_type);g.radar.set_ui_scale(scale_type);g._process(0.);await process_frame
				assert(not g.hud._miner_buttons["freezer"][0].is_visible_in_tree())
				var visible:Array=[tool,key_tool,shovel,alarm,g.hud._belt_action]
				for i in visible.size():
					var b:Button=visible[i];assert(b.is_visible_in_tree() and root.get_visible_rect().grow(.3).encloses(b.get_global_rect()),str(size,scale_type,b.name))
					for j in range(i):assert(not b.get_global_rect().intersects(visible[j].get_global_rect()),str(size,scale_type,i,j))
				layout_count+=1
		root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame;g._process(0.)
		assert(s.elapsed_ticks==original_tick and layout_count==18)
		await press(shovel)
		clock_until("worker physically obtains shovel and fills old two-slot belt",func():return s.workers[0].tools.has("shovel"),15.)
		g._process(0.)
		assert(s.workers[0].tools==["drill","shovel"] and g.hud._belt_action.text.begins_with("2/2") and tool.disabled)
		input_click(tool.get_global_rect().get_center());await process_frame;assert(s.workers[0].state=="idle" and not s.workers[0].tools.has("pusher"))
		await press(g.hud._belt_action)
		clock_until("extra belt space physically earned at store",func():return s.workers[0].belt_level==1,16.)
		g._process(0.);assert(not tool.disabled)
		await press(tool);assert(s.workers[0].state=="fetching_tool" and s.workers[0].tool_pending=="pusher")
		clock_until("third actual belt item delivered",func():return s.workers[0].tools.has("pusher"),15.)
		assert(not s.defense_alert_active and s.workers[0].tools==["drill","shovel","pusher"] and s.ore==29 and s.crystals==4)
		clock_until("actual structural damage automatically calls armed person on post",func():return s.defense_alert_active,40.)
		assert(alarms.size()==1 and alarms[0][1] and s.structures[VULNERABLE].integrity==65 and s._guard_on_duty(s.workers[0]) and alarm.tooltip_text.contains("повреждение"))
		key(KEY_F5);assert(Save.read_slot().state.workers[0]==s.workers[0]);print("HOT_PROTECTION_FULL_BELT_F5_OK 18 layouts, true 2/2 refused → extra slot → actual Pusher; damage 100→65 and automatic alarm t",s.elapsed_ticks)
		quit();return
	var old:=Save.read_slot();assert(s.workers[0]==old.state.workers[0] and s.defense_alert_active and s.workers[0].tools==["drill","shovel","pusher"] and s._guard_on_duty(s.workers[0]))
	await press(alarm);assert(not s.defense_alert_active and alarms.size()==1)
	clock_until("a second new real cave-in automatically rearms",func():return s.defense_alert_active,25.)
	assert(alarms.size()==2 and alarms[1][1] and s.structures[VULNERABLE].integrity==30 and not s.structures[VULNERABLE].powered)
	assert(s.workers[0].tools==["drill","shovel","pusher"] and s.monsters_repelled==0 and not s.finished and not s.failed)
	print("ALARM STOCK base=",s.base," bank=",s.crystals," real bites ",bites," ore=",s.ore," deliveries=",s.delivered_crystals)
	assert(s.crystals==4-bites.size() and s.delivered_crystals==0 and bites.all(func(b):return b[1]==s.base))
	key(KEY_F5);assert(Save.read_slot().state.structures[VULNERABLE].integrity==30)
	print("HOT_PROTECTION_REARM_COLD_OK no alarm duplicated by Continue; manual release then real second damage 65→30 t",s.elapsed_ticks," same human and tools")
	quit()
