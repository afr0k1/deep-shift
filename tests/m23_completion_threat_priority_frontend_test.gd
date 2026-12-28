extends "res://tests/m23_threat_dispatch_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame;await launch_row(22);g.set_process(false);g._process(0.)
	assert(g.current_id=="m23" and not g.hud._rescue_notice_badge.visible)
	act("power_station",PLANT23);act("energy_fence",FENCE23);act("dig",Vector2i(2,10))
	key(KEY_1);g.world.miner_pressed.emit(0);g._process(0.);await process_frame
	var belt:Button=g.hud._belt_action
	assert(belt.is_visible_in_tree() and not belt.disabled)
	input_click(belt.get_global_rect().get_center());await process_frame
	assert(not g.hud._rescue_notice_badge.visible)
	clock_until("natural belt training",func():return g.sim.workers[0].belt_level==1,20.)
	assert(g._threat_notices.upgraded.count==1 and g._rescue_notice_kind=="upgraded" and g.hud._rescue_notice_badge.get_theme_color("font_color")!=Color("#ffd088"))
	for p in [Vector2i(4,4),Vector2i(6,4),Vector2i(8,4),Vector2i(4,2),Vector2i(6,2)]:
		act("dig",p);clock_until("ordinary seam "+str(p),func():return g.sim.cells[p] in ["floor","rubble"],45.)
		for j in 120:g._process(1./30.)
	clock_until("real slug drain joins prior positive message",func():return g.sim.slug_drains.has(PLANT23) and slug_index()>=0,160.)
	assert(g._threat_notices.upgraded.count==1 and g._threat_notices.has("monster") and g._threat_notices.has("slug") and g._threat_notices.has("drain"))
	assert(g._rescue_notice_kind=="monster" and not g.hud._rescue_notice_panel.visible and g.hud._rescue_notice_badge.get_theme_color("font_color")==Color("#ffd088"))
	input_click(g.hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
	assert(g._rescue_notice_kind=="monster")
	var unchanged:=notice_state()
	for kind in ["monster","slug","drain"]:
		assert(g._rescue_notice_kind==kind and g._threat_notices.has("upgraded"))
		input_click(g.hud._rescue_notice_close.get_global_rect().get_center());await process_frame
	assert(g._rescue_notice_kind=="upgraded" and g.hud._rescue_notice_detail.text.contains("пояс") and g.hud._rescue_notice_badge.get_theme_color("font_color")!=Color("#ffd088"))
	input_click(g.hud._rescue_notice_focus.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(focus_site()==g._threat_notices.upgraded.site and notice_state()==unchanged)
	input_click(g.hud._rescue_notice_close.get_global_rect().get_center());await process_frame
	assert(g._threat_notices.is_empty() and not g.hud._rescue_notice_badge.visible)
	print("COMPLETION_MIXED_ACTUAL_OK real upgraded belt, both rock monsters, slug and real drain; amber urgency and threat-first reading, positive preserved until independent dismiss")
	quit()
