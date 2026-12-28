extends "res://tests/m24_dual_workshop_service_frontend_test.gd"
var training_events:Array=[]
var upgrade_events:Array=[]
func recorded(kind:String,count:int)->void:
	assert(g._threat_notices.get(kind,{}).get("count",0)==count,str(g._threat_notices))
func notice_to(kind:String):
	if not g.hud._rescue_notice_panel.visible:
		input_click(g.hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
	for i in 8:
		if g._rescue_notice_kind==kind:return
		assert(g.hud._rescue_notice_next.visible)
		input_click(g.hud._rescue_notice_next.get_global_rect().get_center());await process_frame
	assert(false,kind)
func focus_notice(kind:String):
	await notice_to(kind)
	var before:Array=[g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g.sim.revealed.duplicate()]
	var site:Vector2i=g._threat_notices[kind].site
	input_click(g.hud._rescue_notice_focus.get_global_rect().get_center());await process_frame;g._process(0.)
	var position:Vector3=g.world.center+g.world.pan
	assert(Vector2i(roundi(position.x),roundi(position.z))==site and before==[g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g.sim.revealed])
func dismiss(kind:String):
	await notice_to(kind)
	input_click(g.hud._rescue_notice_close.get_global_rect().get_center());await process_frame
	assert(not g._threat_notices.has(kind))
func layouts():
	for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for mode in ["auto","compact","large"]:
			g.hud.set_ui_scale(mode);g.radar.set_ui_scale(mode);g._process(0.);await process_frame
			var h=g.hud;var r:Rect2=h._rescue_notice_panel.get_global_rect()
			assert(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(r))
			assert(not h._hint.get_global_rect().intersects(h._rescue_notice_badge.get_global_rect()))
			var buttons:Array=[h._rescue_notice_focus,h._rescue_notice_next,h._rescue_notice_close]
			for b:Button in buttons:
				assert(b.is_visible_in_tree() and r.encloses(b.get_global_rect()))
				for other:Button in buttons:
					if other!=b:assert(not b.get_global_rect().intersects(other.get_global_rect()))
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame;g._process(0.)
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	g.sim.course_completed.connect(func(i,role):training_events.append([i,role,g.sim.workers[i].cell]))
	g.sim.unit_upgrade_completed.connect(func(site,detail):upgrade_events.append([site,detail]))
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m24" and not g.hud._rescue_notice_badge.visible and training_events.is_empty() and upgrade_events.is_empty())
	var args:=OS.get_cmdline_user_args()
	if "read" in args or "done" in args:
		if "done" in args:
			assert(g.sim.workers.filter(func(w):return w.vehicle=="small_truck" and w.get("vehicle_upgraded",false)).size()==2)
			for n in 90:g._process(1./30.)
			assert(training_events.is_empty() and upgrade_events.is_empty() and not g._threat_notices.has("trained") and not g._threat_notices.has("upgraded"))
			print("COMPLETION_NO_REPLAY completed modules and courses loaded, no new report")
			quit();return
		assert(g.sim.workers.filter(func(w):return w.state=="upgrading_vehicle").size()==2)
		assert(not g.sim.structures[SHOP_A].powered and not g.sim.structures[SHOP_B].powered)
		var stock:=[g.sim.ore,g.sim.crystals]
		for n in 90:g._process(1./30.)
		assert(upgrade_events.is_empty() and training_events.is_empty() and not g.hud._rescue_notice_badge.visible)
		await toggle(SHOP_A);await toggle(SHOP_B)
		clock_until("both physical upgrades complete",func():return g.sim.workers.filter(func(w):return w.vehicle=="small_truck" and w.get("vehicle_upgraded",false)).size()==2,20.)
		recorded("upgraded",2)
		assert(upgrade_events.size()==2 and training_events.is_empty() and stock==[g.sim.ore,g.sim.crystals])
		assert(upgrade_events.map(func(e):return e[0]).has(BAY_A) and upgrade_events.map(func(e):return e[0]).has(BAY_B))
		assert(g._threat_notices.upgraded.site==upgrade_events.back()[0] and g.hud._rescue_notice_badge.text.contains("Улучшено"))
		await focus_notice("upgraded");assert(g.hud._rescue_notice_detail.text==upgrade_events.back()[1] and g.hud._rescue_notice_focus.text.contains("1/2"))
		var stamp:int=g.sim.elapsed_ticks;var sites:Array=upgrade_events.map(func(e):return e[0])
		input_click(g.hud._rescue_notice_focus.get_global_rect().get_center());await process_frame
		var focused:Vector3=g.world.center+g.world.pan
		assert(Vector2i(roundi(focused.x),roundi(focused.z))==sites.front() and g.hud._rescue_notice_detail.text==upgrade_events.front()[1] and g.hud._rescue_notice_focus.text.contains("2/2") and g.sim.elapsed_ticks==stamp and stock==[g.sim.ore,g.sim.crystals])
		print("TWO_UPGRADED_WORKSHOPS_GO_TO_BOTH_OK ",sites)
		await dismiss("upgraded");assert(not g.hud._rescue_notice_badge.visible)
		key(KEY_F5)
		print("COMPLETION_DUAL_WORKSHOP_COLD_OK real two distinct bays, exact reports=",upgrade_events," no double debit or replay")
		quit();return
	assert(g.sim.ore>=58 and g.sim.crystals>=14)
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	if g.sim.cells[SHOP_A]=="rubble":
		act("dig",SHOP_A);clock_until("clear genuine collapse site",func():return g.sim.cells[SHOP_A]=="floor",40.)
	for i in g.sim.workers.size():
		if g.sim.workers[i].cell in [SHOP_A,BAY_A,SHOP_B,BAY_B,Vector2i(3,6),Vector2i(4,9)]:move_to(i,Vector2i(2,5))
	for c in [Vector2i(3,6),BAY_A,Vector2i(4,9),BAY_B]:act("road",c);assert(g.sim.roads.get(c,false))
	build_shop(SHOP_A,Vector2i.UP);build_shop(SHOP_B,Vector2i.RIGHT)
	assert(upgrade_events.is_empty() and training_events.is_empty())
	act("upgrade",TRUCK_PAD);g._process(0.);await process_frame
	assert(g.sim.structures[TRUCK_PAD].level==2 and upgrade_events.size()==1)
	recorded("upgraded",1);assert(g._threat_notices.upgraded.site==TRUCK_PAD)
	assert(g.hud._rescue_notice_badge.text.contains("Улучшено") and g.hud._rescue_notice_badge.get_theme_color("font_color")!=Color("#ffd088"))
	var a:=await buy_truck();move_to(a,Vector2i(5,6))
	var b:=await buy_truck();move_to(b,Vector2i(4,11))
	recorded("trained",2);assert(training_events.size()==2 and training_events[0][0]!=training_events[1][0])
	assert(g._threat_notices.trained.site==training_events.back()[2] and g.hud._rescue_notice_badge.text.contains("Связь · 3"))
	await focus_notice("trained");assert(g.hud._rescue_notice_detail.text.contains("водителя"))
	await layouts();await focus_notice("upgraded");assert(g.hud._rescue_notice_detail.text.contains("уровня 2"))
	await dismiss("upgraded");recorded("trained",2)
	await dismiss("trained");assert(not g.hud._rescue_notice_badge.visible)
	print("COMPLETION_REAL_TRAINED_TWO_AND_BUILDING_OK ",training_events," building=",upgrade_events, " 12 actual layouts, independent dismiss, precise focus")
	var old_ore:int=g.sim.ore
	for i in [a,b]:
		key(KEY_1);g.world.vehicle_pressed.emit(i);g._process(0.);await process_frame
		assert(g.hud._vehicle_action.visible and not g.hud._vehicle_action.disabled)
		input_click(g.hud._vehicle_action.get_global_rect().get_center());await process_frame
	assert(g.sim.ore==old_ore-10 and upgrade_events.size()==1 and not g._threat_notices.has("upgraded"))
	clock_until("two real work bays active",func():return g.sim.workers.filter(func(w):return w.state=="upgrading_vehicle" and w.path.is_empty() and w.progress>0.).size()==2,20.)
	await toggle(SHOP_A);await toggle(SHOP_B)
	assert(not g.sim.structures[SHOP_A].powered and not g.sim.structures[SHOP_B].powered and upgrade_events.size()==1)
	key(KEY_F5)
	print("COMPLETION_DUAL_WORKSHOP_PENDING_SAVED ordered work, no unearned messages")
	quit()
