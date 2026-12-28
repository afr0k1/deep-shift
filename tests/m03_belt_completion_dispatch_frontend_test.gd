extends "res://tests/campaign_field_belt_frontend_test.gd"
var events:Array=[]
func go():
	await setup()
	g.sim.unit_upgrade_completed.connect(func(site,detail):events.append([site,detail]))
	var args:=OS.get_cmdline_user_args()
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m03" and g.sim.workers[0].state=="upgrading_belt" and g.sim.workers[0].belt_level==0 and not g.hud._rescue_notice_badge.visible)
		clock_until("natural belt upgrade after cold Continue",func():return g.sim.workers[0].belt_level==1,20.)
		assert(events.size()==1 and g._threat_notices.upgraded.count==1 and g._threat_notices.upgraded.site==g.sim.base)
		input_click(g.hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
		assert(g.hud._rescue_notice_detail.text.contains("Шахтёр 1") and g.hud._rescue_notice_detail.text.contains("пояс"))
		input_click(g.hud._rescue_notice_close.get_global_rect().get_center());await process_frame
		assert(not g._threat_notices.has("upgraded") and g._threat_notices.landslide.count==1)
		assert(select_worker(0));var b:Button=g.hud._belt_action
		assert(not b.disabled);input_click(b.get_global_rect().get_center());await process_frame
		assert(not g._threat_notices.has("upgraded") and g._threat_notices.landslide.count==1)
		clock_until("second physically earned belt",func():return g.sim.workers[0].belt_level==2,30.)
		assert(events.size()==2 and g._threat_notices.upgraded.count==1)
		print("COMPLETION_BELT_COLD_OK ",events," each actual upgrade reported once, dismiss independent")
		quit();return
	g.completed=["m01"];g._show_menu();await process_frame;await launch_row(2);g.set_process(false);g._process(0.)
	assert(g.current_id=="m03" and not g.hud._rescue_notice_badge.visible)
	await upgrade(0)
	clock_until("real exercise part way complete",func():return g.sim.workers[0].progress>.25,20.)
	assert(g.sim.workers[0].belt_level==0 and events.is_empty() and not g.hud._rescue_notice_badge.visible)
	key(KEY_F5);assert(Save.read_slot().state.workers[0].state=="upgrading_belt")
	print("COMPLETION_BELT_PENDING_SAVED no completion while exercising")
	quit()
