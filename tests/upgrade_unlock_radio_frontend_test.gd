extends "res://tests/building_dependencies_frontend_test.gd"
var upgrades:Array=[]
const PAD24:=Vector2i(2,6)
const PLANT24:=Vector2i(3,7)
const SUP24:=Vector2i(2,7)
const Save=preload("res://game/mission_save.gd")
func notice_open():
	if not g.hud._rescue_notice_panel.visible:
		input_click(g.hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
	assert(g._rescue_notice_kind=="upgraded" and g.hud._rescue_notice_panel.visible)
func close_notice():
	if g.hud._rescue_notice_panel.visible:input_click(g.hud._rescue_notice_close.get_global_rect().get_center());await process_frame
func check_notice(site:Vector2i,names:Array):
	assert(g._threat_notices.upgraded.site==site)
	await notice_open()
	var detail:String=g.hud._rescue_notice_detail.text
	assert(detail==upgrades[-1][1])
	for name in names:assert(detail.contains(name),detail)
	assert(g.hud._rescue_notice_detail.tooltip_text.contains("ресурсы") and detail.contains("Новые схемы"))
	var hash_before:=state_signature()
	for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			g.hud.set_ui_scale(density);g.radar.set_ui_scale(density);g._process(0.);await process_frame
			var h=g.hud;var r:Rect2=h._rescue_notice_panel.get_global_rect();var label:Rect2=h._rescue_notice_detail.get_global_rect()
			assert(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(r) and r.encloses(label))
			assert(h._rescue_notice_detail.size.y>=h._rescue_notice_detail.get_line_count()*h._rescue_notice_detail.get_line_height())
			var buttons:Array=[h._rescue_notice_focus,h._rescue_notice_close]
			if h._rescue_notice_next.visible:buttons.append(h._rescue_notice_next)
			for b:Button in buttons:
				assert(r.encloses(b.get_global_rect()) and not label.intersects(b.get_global_rect()),str([label,b.get_global_rect()]))
				for other:Button in buttons:
					if b!=other:assert(not b.get_global_rect().intersects(other.get_global_rect()))
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame
	assert(state_signature()==hash_before)
	var before:Array=[g.sim.elapsed_ticks,g.sim.revealed.duplicate(),g.sim.ore,g.sim.crystals]
	input_click(g.hud._rescue_notice_focus.get_global_rect().get_center());await process_frame;g._process(0.)
	var p:Vector3=g.world.center+g.world.pan
	assert(Vector2i(roundi(p.x),roundi(p.z))==site and before==[g.sim.elapsed_ticks,g.sim.revealed,g.sim.ore,g.sim.crystals])
	print("UPGRADE_UNLOCK_RADIO detail=",detail," logical height=",g.hud._rescue_notice_panel.size.y," 12 live layouts and actual camera focus")
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	g.sim.unit_upgrade_completed.connect(func(site,detail):upgrades.append([site,detail]))
	var args:=OS.get_cmdline_user_args()
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m24" and g.sim.structures[SUP24].level==2 and g.sim.structures[PAD24].level==2 and upgrades.is_empty() and not g._threat_notices.has("upgraded"))
		# An already-eligible known schema is not reannounced through an unrelated upgrade.
		act("upgrade",PAD24);assert(upgrades.is_empty())
		var ores:int=g.sim.ore;var stock:int=g.sim.crystals
		act("vehicle_empty_small_cutter",PAD24);assert(g.sim.crystals==stock-3 and g.sim.ore==ores and g.sim.parked_vehicles.values().any(func(v):return v.kind=="small_laser_cutter"),str(g.sim.message))
		print("UPGRADE_UNLOCK_COLD_OK no replay, repeat level request harmless, actual unlocked hull purchased")
		quit();return
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
	if "m02" in args:
		await launch_row(1);g.set_process(false);g._process(0.)
		cell(g.sim.base,KEY_7);cell(ROAD,KEY_2);clock_until("actual road delivered",func():return g.sim.roads.get(ROAD,false),100.)
		cell(PAD,KEY_4);clock_until("actual pad built",func():return g.sim.structures.has(PAD),100.)
		cell(PAD,KEY_7);g._process(0.)
		assert(g.sim.structures[PAD].level==2 and not g.sim.structures[PAD].powered and upgrades.size()==2)
		await check_notice(PAD,["Электростанция"]);assert(not g.hud._rescue_notice_detail.text.contains("Супертелепорт"))
		print("UPGRADE_UNLOCK_M02_OK connected but still dark pad enables legitimate generator; tutorial hides other designs")
		quit();return
	if "m06" in args:
		await launch_row(5);g.set_process(false);g._process(0.)
		clock_until("actual tutorial ore for upgrade",func():return g.sim.ore>=5,30.)
		act("upgrade",g.sim.base);assert(g.sim.structures[g.sim.base].level==2 and upgrades.size()==1)
		await check_notice(g.sim.base,["Обучение взрывника"])
		assert(not g.hud._rescue_notice_detail.text.contains("Супертелепорт"))
		print("UPGRADE_UNLOCK_M06_OK surveyed paid store upgrades real training eligibility, other tutorial controls not invented")
		quit();return
	await launch_row(23);g.set_process(false);g._process(0.)
	for a in [["power_station",PLANT24],["support_station",SUP24],["teleport_pad",PAD24]]:act(a[0],a[1]);assert(g.sim.structures[a[1]].powered)
	if "baseline" in args:
		act("upgrade",SUP24);assert(upgrades.size()==1 and not upgrades[0][1].contains("Новые схемы"))
		print("UPGRADE_UNLOCK_BASELINE generic notice ",upgrades);quit();return
	assert(upgrades.is_empty())
	var before:=g.sim.call("_known_upgrade_options") as Dictionary
	assert(not before.has("upgrade_station") and not before.has("geological_center") and not before.has("super_teleport") and not before.has("vehicle_empty_small_cutter"))
	# Actual dark structure cannot be upgraded, and does not issue notice.
	act("dig",SUP24);await process_frame
	input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(not g.sim.structures[SUP24].powered)
	act("upgrade",SUP24);assert(upgrades.is_empty() and g.sim.structures[SUP24].level==1)
	act("dig",SUP24);await process_frame
	input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.sim.structures[SUP24].powered and upgrades.is_empty())
	var old_ore:int=g.sim.ore;var fog:Dictionary=g.sim.revealed.duplicate()
	act("upgrade",SUP24);g._process(0.);assert(g.sim.ore==old_ore-5 and upgrades.size()==1 and g.sim.structures[SUP24].level==2 and fog==g.sim.revealed)
	var options:=g.sim.call("_known_upgrade_options") as Dictionary
	var diff:Array=options.keys().filter(func(k):return not before.has(k))
	assert(diff.size()==5 and diff.has("upgrade_station") and diff.has("ore_refinery") and diff.has("geological_center") and diff.has("super_teleport") and diff.has("mining_laser"),str(diff))
	await check_notice(SUP24,diff.map(func(k):return options[k]));assert(not g.hud._rescue_notice_detail.text.contains("Tunnel Scout"))
	# Train a real driver while the long radio report is open; it may not steal focus.
	act("dig",SUP24);await process_frame;assert(g.hud._transport_action.visible and not g.hud._transport_action.disabled);input_click(g.hud._transport_action.get_global_rect().get_center());clock_until("real trained driver arrives",func():return g.sim.workers.any(func(w):return w.get("driver",false)),15.)
	assert(g._threat_notices.has("trained") and g._rescue_notice_kind=="upgraded" and g.hud._rescue_notice_next.visible)
	await check_notice(SUP24,diff.map(func(k):return options[k]));input_click(g.hud._rescue_notice_next.get_global_rect().get_center());await process_frame
	assert(g._rescue_notice_kind=="trained" and g.hud._rescue_notice_panel.size.y==108.)
	await close_notice();assert(g._threat_notices.has("upgraded") and not g._threat_notices.has("trained"))
	await notice_open();await close_notice();assert(not g._threat_notices.has("upgraded"))
	before=options;act("upgrade",PAD24);g._process(0.)
	assert(g.sim.structures[PAD24].level==2 and upgrades.size()==2)
	options=g.sim.call("_known_upgrade_options") as Dictionary;diff=options.keys().filter(func(k):return not before.has(k))
	assert(diff==["vehicle_empty_tunnel","vehicle_empty_small_cutter"],str(diff))
	await check_notice(PAD24,diff.map(func(k):return options[k]));await close_notice()
	# Mine real surplus through the shipped route; no stock injection.
	for seam in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(10,2)]:act("dig",seam)
	clock_until("actual crystal pile collection for unlocked vehicle",func():return g.sim.crystals>=4,45.)
	key(KEY_F5);assert(Save.read_slot().state.structures[PAD24].level==2)
	print("UPGRADE_UNLOCK_M24_WRITE_OK actual five buildings then two vehicle designs, one report per paid upgrade; dark refused, actual stock for cold purchase")
	quit()
