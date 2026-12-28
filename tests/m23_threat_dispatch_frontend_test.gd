extends "res://tests/m23_slug_animation_clock_frontend_test.gd"

var events:Array=[]
func focus_site()->Vector2i:
	var p:Vector3=g.world.center+g.world.pan
	return Vector2i(roundi(p.x),roundi(p.z))

func layout_probe():
	var hud=g.hud
	var bounds:=Rect2(Vector2.ZERO,Vector2(root.size))
	var panel:Rect2=hud._rescue_notice_panel.get_global_rect()
	assert(bounds.encloses(panel) and bounds.encloses(hud._rescue_notice_badge.get_global_rect()))
	assert(not hud._hint.get_global_rect().intersects(hud._rescue_notice_badge.get_global_rect()))
	var buttons:Array=[hud._rescue_notice_focus,hud._rescue_notice_next,hud._rescue_notice_close]
	for b:Button in buttons:
		assert(b.is_visible_in_tree() and panel.encloses(b.get_global_rect()))
		for other:Button in buttons:
			if other!=b:assert(not b.get_global_rect().intersects(other.get_global_rect()))

func notice_state()->Array:
	return [g.sim.revealed.duplicate(),g.sim.monsters.duplicate(true),g.sim.structures.duplicate(true),g.sim.slug_drains.duplicate(),g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g._selected_miner]

func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var hud=g.hud
	var args:=OS.get_cmdline_user_args()
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m23" and g.sim.slug_drains.has(PLANT23) and not g.sim.structures[PLANT23].powered and g.sim.crystals==11)
		assert(g._threat_notices.is_empty() and not hud._rescue_notice_badge.visible)
		var remaining:float=g.sim.slug_drains[PLANT23]
		var first:int=g.sim.elapsed_ticks
		clock_until("natural restoration after saved outage",func():return not g.sim.slug_drains.has(PLANT23) and g.sim.structures[PLANT23].powered,8.)
		assert(absf(float(g.sim.elapsed_ticks-first)*Sim.STEP-remaining)<.08 and g.sim.crystals==11)
		print("M23_THREAT_DISPATCH_COLD_OK no replay; physical plant restore after ",remaining," stock=11")
		quit();return
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
	await launch_row(22);g.set_process(false);g._process(0.)
	assert(g.current_id=="m23" and g.sim.crystals==3 and g._threat_notices.is_empty() and not hud._rescue_notice_badge.visible)
	g.sim.threat_dispatch.connect(func(kind,site,creature,_actor):events.append({"kind":kind,"site":site,"creature":creature,"visible":g.sim.revealed.has(site),"tick":g.sim.elapsed_ticks}))
	act("power_station",PLANT23);act("energy_fence",FENCE23);act("dig",Vector2i(2,10))
	for p in [Vector2i(4,4),Vector2i(6,4),Vector2i(8,4),Vector2i(4,2),Vector2i(6,2)]:
		act("dig",p)
		clock_until("ordinary seam "+str(p),func():return g.sim.cells[p] in ["floor","rubble"],45.)
		for j in 120:g._process(1./30.)
	clock_until("natural slug reaches powered plant",func():return g.sim.slug_drains.has(PLANT23) and slug_index()>=0,160.)
	print("Actual dispatch signals ",events," readable notices ",g._threat_notices)
	assert(g.sim.crystals==11 and not g.sim.structures[PLANT23].powered)
	assert(g._threat_notices.has("monster") and g._threat_notices.has("slug") and g._threat_notices.has("drain"))
	for kind in ["monster","slug","drain"]:
		var events_for_kind:Array=events.filter(func(e):return e.kind==kind and e.visible)
		assert(not events_for_kind.is_empty() and g._threat_notices[kind].count==events_for_kind.size() and g._threat_notices[kind].site==events_for_kind.back().site)
	assert(g._threat_notices.drain.site==PLANT23 and g._threat_notice_pending.is_empty())
	var total:int=0
	for rec in g._threat_notices.values():total+=rec.count
	assert(hud._rescue_notice_badge.text.contains("Связь · %d"%total))
	input_click(hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
	assert(hud._rescue_notice_panel.visible and hud._rescue_notice_next.visible and g._rescue_notice_kind=="monster")
	var unchanged:=notice_state()
	for kind in ["monster","slug","drain"]:
		assert(g._rescue_notice_kind==kind)
		assert(hud._rescue_notice_detail.text.contains({"monster":"монстр","slug":"Слизень","drain":"энергию"}[kind]))
		input_click(hud._rescue_notice_focus.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(focus_site()==g._threat_notices[kind].site and notice_state()==unchanged)
		if kind!="drain":
			input_click(hud._rescue_notice_next.get_global_rect().get_center());await process_frame
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for mode in ["auto","compact","large"]:
			hud.set_ui_scale(mode);g.radar.set_ui_scale(mode);g._process(0.);await process_frame;layout_probe()
	root.size=Vector2i(1280,720);hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame
	key(KEY_ESCAPE);g._process(0.);assert(g.pause_menu.visible)
	var previous:=focus_site()
	hud._rescue_notice_focus.pressed.emit();hud._rescue_notice_close.pressed.emit();hud._rescue_notice_next.pressed.emit()
	assert(focus_site()==previous and g._threat_notices.size()==3 and g._rescue_notice_kind=="drain")
	key(KEY_ESCAPE);g._process(0.);assert(not g.pause_menu.visible)
	key(KEY_F5);assert(Save.read_slot().state.slug_drains.has(PLANT23))
	input_click(hud._rescue_notice_close.get_global_rect().get_center());await process_frame
	assert(not g._threat_notices.has("drain") and g._threat_notices.size()==2 and g._rescue_notice_kind=="monster" and hud._rescue_notice_next.visible)
	input_click(hud._rescue_notice_close.get_global_rect().get_center());await process_frame
	assert(g._threat_notices.size()==1 and g._rescue_notice_kind=="slug" and hud._rescue_notice_badge.text.contains("Слизни") and not hud._rescue_notice_next.visible)
	input_click(hud._rescue_notice_close.get_global_rect().get_center());await process_frame
	assert(g._threat_notices.is_empty() and not hud._rescue_notice_badge.visible and not hud._rescue_notice_panel.visible and notice_state()==unchanged)
	print("M23_THREAT_DISPATCH_ACTUAL_OK three real threat types, exact counts, camera and independent dismiss, 12 actual multi-type layouts, no stock/fog/time mutation")
	quit()
