extends "res://tests/m24_damage_dispatch_frontend_test.gd"
func go_to_kind(kind:String):
	if not g.hud._rescue_notice_panel.is_visible_in_tree():
		input_click(g.hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
	for i in 12:
		if g._rescue_notice_kind==kind:return
		input_click(g.hud._rescue_notice_next.get_global_rect().get_center());await process_frame
	assert(false,kind)
func goto_site()->Vector2i:
	input_click(g.hud._rescue_notice_focus.get_global_rect().get_center());await process_frame
	var p:Vector3=g.world.center+g.world.pan;return Vector2i(roundi(p.x),roundi(p.z))
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var a:=OS.get_cmdline_user_args();var s=g.sim;var h=g.hud
	assert(g.current_id=="m24" and s.structures[PLANT].kind=="power_station" and s.structures[SECOND].kind=="support_station" and not g._threat_notices.has("damage"))
	if "read" in a:
		assert(s.structures[PLANT].integrity==30 and s.structures[SECOND].integrity==30)
		steps(70);assert(not g._threat_notices.has("damage"))
		print("M24_DAMAGE_SITES_COLD_NO_REPLAY t=",s.elapsed_ticks);quit();return
	assert(s.structures[PLANT].get("integrity",100)==100 and s.structures[SECOND].get("integrity",100)==100)
	for percent in [65,30]:
		clock_until("landslide damages both real facilities",func():return s.structures[SECOND].get("integrity",100)==percent,40.)
		assert(s.structures[PLANT].integrity==percent and s.defense_alert_active)
		var total:=2 if percent==65 else 4
		assert(g._threat_notices.damage.count==total and g._threat_notices.landslide.count==total/2)
		await go_to_kind("damage")
		var untouched:=[s.elapsed_ticks,s.cells.duplicate(),s.workers.duplicate(true),s.revealed.duplicate(),s.structures.duplicate(true),s.ore,s.crystals,s.defense_alert_active]
		var first:=await goto_site();var second:=await goto_site()
		print("TWO_DAMAGED_SITES ",a," ",percent," ",first," then ",second," label=",h._rescue_notice_focus.text," detail=",h._rescue_notice_detail.text)
		if "old" in a:
			assert(first==SECOND and second==SECOND and h._rescue_notice_detail.text.contains(s.BUILDINGS["support_station"]));quit();return
		assert(first==SECOND and second==PLANT and h._rescue_notice_focus.text.contains("2/2") and h._rescue_notice_detail.text.contains(s.BUILDINGS["power_station"]) and h._rescue_notice_detail.text.contains(str(percent)+"%"))
		assert(h._rescue_notice_detail.tooltip_text.contains("Событий этого типа: %d"%total))
		for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
			root.size=size;await process_frame
			for density in ["compact","auto","large"]:
				h.set_ui_scale(density);g._process(0.);await process_frame
				var bounds:Rect2=h._rescue_notice_panel.get_global_rect()
				assert(root.get_visible_rect().grow(.7).encloses(bounds) and bounds.grow(.7).encloses(h._rescue_notice_focus.get_global_rect()) and not h._rescue_notice_focus.get_global_rect().intersects(h._rescue_notice_next.get_global_rect()))
				assert(h._rescue_notice_focus.get_combined_minimum_size().x<=h._rescue_notice_focus.size.x and h._rescue_notice_detail.get_visible_line_count()==h._rescue_notice_detail.get_line_count())
		root.size=Vector2i(1280,720);h.set_ui_scale("auto");await process_frame;g._process(0.)
		assert(await goto_site()==SECOND and h._rescue_notice_focus.text.contains("1/2") and h._rescue_notice_detail.text.contains(s.BUILDINGS["support_station"]))
		await go_to_kind("landslide");assert(h._rescue_notice_focus.text=="К месту ↗" and await goto_site()==Vector2i(4,7))
		assert(untouched==[s.elapsed_ticks,s.cells,s.workers,s.revealed,s.structures,s.ore,s.crystals,s.defense_alert_active])
		if percent==65:
			# Leave the radio and the oldest location selected before the
			# next fall. New damage should display the latest actual report.
			await go_to_kind("damage");assert(await goto_site()==PLANT)
	await go_to_kind("damage");input_click(h._rescue_notice_close.get_global_rect().get_center());await process_frame
	assert(not g._threat_notices.has("damage") and g._threat_notices.landslide.count==2 and s.defense_alert_active)
	key(KEY_F5);assert(Save.read_slot().state.structures[PLANT].integrity==30)
	print("M24_FOUR_INCIDENTS_TWO_DISTINCT_SITES_OK");quit()
