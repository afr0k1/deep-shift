extends "res://tests/m09_ice_pusher_escort_frontend_test.gd"
const PLANT:=Vector2i(3,7)
const ROAD:=Vector2i(3,6)
const SECOND:=Vector2i(4,6)
func build(p:Vector2i,code:Key):
	key(code);await click_map(p);key(KEY_1)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(23,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m24")
	if "fresh" in a:
		await no_auto()
		await build(PLANT,KEY_3);assert(s.structures.get(PLANT,{}).kind=="power_station")
		for n in s.workers.size():
			if s.workers[n].cell not in [ROAD,SECOND]:continue
			var dest:=Vector2i(2+n%3,3)
			await route_to(n,dest)
			clock_until("worker actually cleared building footprint",func():return s.workers[n].cell==dest,15.)
		await build(ROAD,KEY_2);await build(SECOND,KEY_5)
		assert(s.roads[ROAD] and s.structures.get(SECOND,{}).get("powered",false) and s.structures[SECOND].kind=="support_station" and s.structures[PLANT].get("integrity",100)==100)
		key(KEY_F5);assert(Save.read_slot().state.structures==s.structures)
		print("M24_DAMAGE_DISPATCH_BEFORE_F5 plant & air at 100, tick=",s.elapsed_ticks);quit();return
	assert(not g._threat_notices.has("damage"))
	var pre:int=s.structures[PLANT].get("integrity",100)
	assert(pre==(65 if "second" in a else 100) and s.structures[SECOND].get("integrity",100)==pre)
	var bell:Array=[];s.defense_alarm_changed.connect(func(on):bell.append(on))
	clock_until("actual next loss of integrity to both buildings",func():return s.structures[PLANT].get("integrity",100)<pre,45.)
	var restored:int=s.structures[SECOND].integrity
	assert(s.structures[PLANT].integrity==restored and pre-restored==35 and s.defense_alert_active)
	print("M24_ACTUAL_DAMAGE ",a," tick=",s.elapsed_ticks," ",pre,"→",restored," alarm=",bell," radio=",g._threat_notices)
	if "baseline" in a:
		assert(not g._threat_notices.has("damage"));quit();return
	assert(g._threat_notices.damage.count==2 and g._threat_notices.damage.site==SECOND and g.hud._rescue_notice_badge.visible)
	assert(bell==([] if "second" in a else [true]))
	input_click(g.hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
	for q in 9:
		if g._rescue_notice_kind=="damage":break
		input_click(g.hud._rescue_notice_next.get_global_rect().get_center());await process_frame
	assert(g._rescue_notice_kind=="damage" and g.hud._rescue_notice_detail.text.contains(str(restored)+"%") and g.hud._rescue_notice_detail.text.contains(s.BUILDINGS["support_station"]))
	var snapshot:=[s.elapsed_ticks,s.workers.duplicate(true),s.revealed.duplicate(),s.structures.duplicate(true),s.ore,s.crystals]
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=size;await process_frame
		for density in ["compact","auto","large"]:
			g.hud.set_ui_scale(density);g._process(0.);await process_frame
			var h=g.hud;var r:Rect2=h._rescue_notice_panel.get_global_rect();var label:Label=h._rescue_notice_detail
			assert(label.text.contains(str(restored)+"%") and label.get_line_count()==label.get_visible_line_count())
			assert(root.get_visible_rect().grow(.7).encloses(r))
			var boxes:Array=[]
			for b:Button in [h._rescue_notice_focus,h._rescue_notice_next,h._rescue_notice_close]:
				if not b.is_visible_in_tree():continue
				var box:=b.get_global_rect();assert(r.grow(.7).encloses(box) and not box.intersects(label.get_global_rect()) and boxes.all(func(x):return not x.intersects(box)));boxes.append(box)
	print("M24_DAMAGE_RADIO_LAYOUT_OK 18 real damage panes ",a)
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");await process_frame;g._process(0.)
	input_click(g.hud._rescue_notice_focus.get_global_rect().get_center());await process_frame
	var focus:Vector3=g.world.center+g.world.pan;assert(Vector2i(roundi(focus.x),roundi(focus.z))==SECOND)
	input_click(g.hud._rescue_notice_close.get_global_rect().get_center());await process_frame
	assert(not g._threat_notices.has("damage") and s.defense_alert_active and snapshot==[s.elapsed_ticks,s.workers,s.revealed,s.structures,s.ore,s.crystals])
	key(KEY_F5);assert(Save.read_slot().state.structures[SECOND].integrity==restored)
	print("M24_BUILDINGS_IN_DANGER_F5 ",a," two real structures, focus ",SECOND," integrity=",restored," alarm unchanged")
	quit()
