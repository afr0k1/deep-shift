extends "res://tests/m08_standard_camera_rescue.gd"
func focus_cell()->Vector2i:
	var p:Vector3=g.world.center+g.world.pan
	return Vector2i(roundi(p.x),roundi(p.z))
func notice_layout(both:=false):
	var hud=g.hud
	var panel:Rect2=hud._rescue_notice_panel.get_global_rect()
	var bounds:=Rect2(Vector2.ZERO,Vector2(root.size))
	assert(bounds.encloses(panel) and bounds.encloses(hud._rescue_notice_badge.get_global_rect()))
	assert(not hud._hint.get_global_rect().intersects(hud._rescue_notice_badge.get_global_rect()))
	var a:Rect2=hud._rescue_notice_focus.get_global_rect();var b:Rect2=hud._rescue_notice_close.get_global_rect()
	assert(panel.encloses(a) and panel.encloses(b) and not a.intersects(b))
	assert(hud._rescue_notice_next.visible==both)
	if both:
		var c:Rect2=hud._rescue_notice_next.get_global_rect();assert(panel.encloses(c) and not a.intersects(c) and not b.intersects(c))
func go():
	root.size=Vector2i(1280,720);captures=false
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	if "read" in OS.get_cmdline_user_args():
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m08" and g.sim.rescued==2 and g._unread_found==0 and g._found_notice_pending.is_empty() and not g.hud._rescue_notice_badge.visible)
		point(Last);clock_until("actual third shelter",func():return g.sim.finished,80.)
		assert(g.sim.rescued==3 and g._unread_found==1 and not g.sim.failed and g.hud._victory.visible and g.hud._result.text=="Найдено шахтёров: 3 из 3.")
		print("M08_FOUND_COLD_OK no prior notice replay, final real rescue and 3/3 victory")
		quit();return
	for i in range(1,8):g.completed.append("m%02d"%i)
	g._show_menu();await process_frame;await launch_row(7);g.set_process(false);g._process(0.)
	assert(g.current_id=="m08" and g.sim.rescued==0 and g._unread_found==0 and not g.hud._rescue_notice_badge.visible)
	var crew:int=g.sim.workers.size()
	cell(North,KEY_1);cell(South,KEY_1)
	clock_until("actual first two miners join",func():return g.sim.rescued==2 and g.sim.revealed.has(Last),65.)
	assert(g.sim.workers.size()==crew+2 and not g.sim.finished and g._unread_found==2 and g._unread_evacuations==0 and g._found_notice_pending.is_empty())
	assert(g._last_found_site in [Vector2i(12,3),Vector2i(12,14)] and g._last_found_worker==crew+1 and not g._last_found_water)
	var hud=g.hud
	assert(hud._rescue_notice_badge.visible and hud._rescue_notice_badge.text.contains("Найдено · 2") and not hud._rescue_notice_panel.visible)
	input_click(hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
	assert(hud._rescue_notice_panel.visible and hud._rescue_notice_detail.text.contains("Найден шахтёр"))
	var state=[g.sim.revealed.duplicate(),g.sim.workers.duplicate(true),g.sim.ore,g.sim.crystals,g.sim.rescued,g.sim.elapsed_ticks,g._selected_miner]
	key(KEY_ESCAPE);g._process(0.);assert(g.pause_menu.visible);var previous:=focus_cell()
	hud._rescue_notice_focus.pressed.emit();assert(focus_cell()==previous)
	key(KEY_ESCAPE);g._process(0.);assert(not g.pause_menu.visible)
	input_click(hud._rescue_notice_focus.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(focus_cell()==g._last_found_site and state==[g.sim.revealed,g.sim.workers,g.sim.ore,g.sim.crystals,g.sim.rescued,g.sim.elapsed_ticks,g._selected_miner])
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			hud.set_ui_scale(density);g.radar.set_ui_scale(density);g._process(0.);await process_frame;notice_layout()
	root.size=Vector2i(1280,720);hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame
	key(KEY_F5);assert(Save.read_slot().state.rescued==2)
	input_click(hud._rescue_notice_close.get_global_rect().get_center());await process_frame
	assert(g._unread_found==0 and g._unread_evacuations==0 and not hud._rescue_notice_badge.visible and not hud._rescue_notice_panel.visible)
	# Isolated layout-only exercise of future simultaneous dispatch categories;
	# this calls only a HUD setter, never creates a simulated rescue/evacuation.
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			hud.set_ui_scale(density);hud.set_rescue_notice(1,0,true,2,crew+1,"found",false);await process_frame;notice_layout(true)
	hud.set_rescue_notice(0,-1,false)
	assert(g._unread_found==0 and g._unread_evacuations==0 and g.sim.rescued==2)
	print("M08_FOUND_NOTICE_ACTUAL_OK two real joins, 12 actual layouts, 12 UI-only dual-kind layouts, focus/dismiss and no change of fog/crew/time, saved")
	quit()
