extends "res://tests/m09_standard_camera_recovery_playthrough.gd"
var hidden_events:Array=[]
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=Campaign.PLAYABLE.keys();g._show_menu()
	var campaign_button:Button
	for node in g.menu._content.get_children():
		if node is Button and node.text=="Кампания":campaign_button=node
	input_click(campaign_button.get_global_rect().get_center());await process_frame
	for i in 12:
		if root.gui_get_focus_owner()==g.menu._rows[8]:break
		key(KEY_DOWN);await process_frame
	input_click(g.menu._rows[8].get_global_rect().get_center());await process_frame
	input_click(g.menu._rows[8].get_node(g.menu._rows[8].focus_neighbor_right).get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id=="m09" and not g.sim.revealed.has(Vector2i(10,10)))
	g.sim.threat_dispatch.connect(func(kind,site,creature,_actor):hidden_events.append([kind,site,creature,g.sim.revealed.has(site)]))
	clock_until("natural hidden ice monster emerges",func():return g.sim.monsters.any(func(m):return m.kind=="ice" and m.state=="roaming"),15.)
	assert(hidden_events==[["monster",Vector2i(10,10),"ice",false]] and not g._threat_notices.has("monster") and g._threat_notices.landslide.count==1 and not g.sim.revealed.has(Vector2i(10,10)))
	# Only ordinary player input opens the middle cavern. No fog or state writes.
	cell(Vector2i(8,13),KEY_1)
	clock_until("middle cavern surveyed",func():return g.sim.revealed.has(Vector2i(17,14)),70.)
	assert(g._threat_notices.has("monster") and g._threat_notices.monster.count==1 and g._threat_notices.monster.creature=="ice")
	var site:Vector2i=g._threat_notices.monster.site
	assert(g.sim.revealed.has(site) and g._threat_notice_pending.is_empty() and g.hud._rescue_notice_badge.visible)
	var before:Array=[g.sim.revealed.duplicate(),g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g.sim.workers.duplicate(true)]
	input_click(g.hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
	assert(g.hud._rescue_notice_detail.text.contains("Ледяной монстр"))
	input_click(g.hud._rescue_notice_focus.get_global_rect().get_center());await process_frame;g._process(0.)
	var center:Vector3=g.world.center+g.world.pan
	assert(Vector2i(roundi(center.x),roundi(center.z))==site and before==[g.sim.revealed,g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g.sim.workers])
	input_click(g.hud._rescue_notice_close.get_global_rect().get_center());await process_frame
	assert(not g._threat_notices.has("monster") and g._threat_notices.landslide.count>0 and g.hud._rescue_notice_detail.text.contains("осыпь"))
	# Go To intentionally repositions and zooms the camera. Use the radar
	# as a player would to return to the next surveyed wall.
	if not g.radar.visible:key(KEY_M)
	g._process(0.)
	var radar_point:Vector2=g.radar.panel.get_global_rect().position+g.radar._map_point(Vector2(17,14))*g.radar.panel.scale
	assert(g.radar.panel.get_global_rect().has_point(radar_point))
	input_click(radar_point)
	if g.radar.visible:key(KEY_M)
	g.world.render(g.sim,0.)
	cell(Vector2i(17,14),KEY_1)
	clock_until("actual transport arrival",func():return g.sim.finished,70.)
	assert(g.sim.recovered_vehicle and not g.sim.failed)
	# The original actor can retreat into its den and legitimately emerge
	# again during the remaining expedition. Distinguish that real event
	# from a duplicate replay of the first observation.
	var later:int=g._threat_notices.get("monster",{}).get("count",0)
	assert(later<=hidden_events.size()-1)
	print("M09_HIDDEN_THREAT_DISPATCH_ACTUAL_OK hidden spawn not reported, first visible live contact ",site," exactly once, later valid appearances=",later," signals=",hidden_events," no fog mutation, normal transport recovery")
	quit()
