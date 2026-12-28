extends "res://tests/m09_ice_pusher_escort_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(2,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	var late:bool=g.current_id=="m24"
	assert(late or g.current_id=="m03")
	var source:=Vector2i(5,7) if late else Vector2i(6,3)
	var target:=Vector2i(4,7) if late else Vector2i(6,4)
	var impacts:Array=[];s.visible_landslide_impact.connect(func(p):impacts.append(p))
	assert(not g._threat_notices.has("landslide") and (not s.fog_enabled or s.revealed.has(target)) and s.collapse_sources.has(source))
	if "read" in a:
		assert(s.collapse_sources[source].bursts==0);steps(150)
		assert(impacts.is_empty() and not g._threat_notices.has("landslide"))
		print("SETTLED_ROCK_COLD_NO_REPLAY ",g.current_id," existing rubble is not an event");quit();return
	if not late and "fresh" in a:
		clock_until("natural warning before first falling rock",func():return s.collapse_sources[source].warning,8.)
		assert(impacts.is_empty() and not g._threat_notices.has("landslide") and s.cells[target]=="floor")
		var t:int=s.elapsed_ticks;key(KEY_SPACE);steps(90);assert(s.elapsed_ticks==t and impacts.is_empty());key(KEY_SPACE)
		key(KEY_F5);assert(Save.read_slot().state.collapse_sources[source].warning)
		print("VISIBLE_WARNING_F5_NO_IMPACT t=",t);quit();return
	var original:Vector3=g.world.center+g.world.pan
	for i in 2:
		clock_until("physical landing "+str(i+1),func():return impacts.size()==i+1,36.)
		assert(impacts[i]==target and g.world.center+g.world.pan==original and s.rubble_depth[target]==i+1)
		assert(g._threat_notices.landslide.count==i+1 and g._threat_notices.landslide.site==target and g._unread_landslides==0)
		if late:assert(g._threat_notices.damage.count==2*(i+1) and s.structures[Vector2i(4,6)].integrity==65-35*i)
		print("VISIBLE_ROCK_LANDING ",g.current_id," t=",s.elapsed_ticks," counts=",g._threat_notices)
	input_click(g.hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
	for i in 10:
		if g._rescue_notice_kind=="landslide":break
		input_click(g.hud._rescue_notice_next.get_global_rect().get_center());await process_frame
	assert(g._rescue_notice_kind=="landslide" and g.hud._rescue_notice_detail.text.contains("осыпь") and g.hud._rescue_notice_detail.tooltip_text.ends_with("2"))
	var snapshot:=[s.elapsed_ticks,s.cells.duplicate(),s.rubble_depth.duplicate(),s.workers.duplicate(true),s.revealed.duplicate(),s.structures.duplicate(true),s.ore,s.crystals]
	input_click(g.hud._rescue_notice_focus.get_global_rect().get_center());await process_frame
	var pos:Vector3=g.world.center+g.world.pan;assert(Vector2i(roundi(pos.x),roundi(pos.z))==target)
	input_click(g.hud._rescue_notice_close.get_global_rect().get_center());await process_frame
	assert(not g._threat_notices.has("landslide") and snapshot==[s.elapsed_ticks,s.cells,s.rubble_depth,s.workers,s.revealed,s.structures,s.ore,s.crystals])
	if late:assert(g._threat_notices.damage.count==4 and g.hud._rescue_notice_badge.visible)
	key(KEY_F5);assert(Save.read_slot().state.rubble_depth[target]==2)
	print("TWO_VISIBLE_ROCKFALLS_GO_TO_READ_OK ",g.current_id," target=",target);quit()
