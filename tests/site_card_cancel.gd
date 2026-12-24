extends "res://tests/support/screen_player.gd"
const PAD:=Vector2i(1,3)
const ROAD:=Vector2i(1,4)
func check(ok:bool,desc:String)->bool:
	if not ok:
		push_error("SITE_CARD_FAILED "+desc);quit(1)
	return ok
func go():
	root.size=Vector2i(800,480) if "small" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false)
	if "read" in OS.get_cmdline_user_args():
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
		if not check(g.current_id=="m02" and g.sim.construction_sites.has(PAD),"site not restored"):return
		var site:Dictionary=g.sim.construction_sites[PAD].duplicate(true)
		var stock:=Vector3i(g.sim.ore,g.sim.studs,g.sim.crystals)
		cell(PAD,KEY_1);await process_frame
		var expected:Vector3i=g.sim.site_remaining_materials(PAD)
		if not check(g.hud._site_cancel.visible and g.hud._site_material_label.text=="Руда %d · блоки %d · ЭК %d"%[expected.x,expected.y,expected.z],"card mismatch"):return
		var btn:Rect2=g.hud._site_cancel.get_global_rect()
		if not check(root.get_visible_rect().encloses(btn),"cancel outside viewport"):return
		input_click(btn.get_center());await process_frame
		var after:=Vector3i(g.sim.ore,g.sim.studs,g.sim.crystals)
		if not check(not g.sim.construction_sites.has(PAD) and not g.sim.structures.has(PAD) and not g.hud._site_cancel.visible and after==stock+Vector3i(site.ore,site.get("studs",0),site.crystals) and not g.sim.workers.any(func(w):return w.supply_site==PAD),"cancel refund mismatch"):return
		print("SITE_CANCEL_COLD_OK ",root.size," delivered=",site.delivered," remaining=",expected," stock before=",stock," after=",after)
	else:
		g.completed=["m01"];g._show_menu();await process_frame
		await launch_row(1);g.set_process(false)
		cell(g.sim.base,KEY_7)
		cell(ROAD,KEY_2);clock_until("first road ready",func():return g.sim.roads.get(ROAD,false),100.)
		cell(PAD,KEY_4)
		clock_until("partial delivery",func():return g.sim.construction_sites.get(PAD,{}).get("delivered",0)>0 and g.sim.workers.any(func(w):return w.supply_site==PAD and w.state=="supply_deliver"),100.)
		if not check(g.sim.construction_sites.has(PAD),"site finished before inspection"):return
		cell(PAD,KEY_1);await process_frame
		var remaining:Vector3i=g.sim.site_remaining_materials(PAD)
		if not check(g.hud._site_cancel.visible and g.hud._site_material_label.text=="Руда %d · блоки %d · ЭК %d"%[remaining.x,remaining.y,remaining.z],"active site card not visible"):return
		var point:=screen_cell(PAD)
		var motion:=InputEventMouseMotion.new();motion.position=point;root.push_input(motion,true)
		g._process(0.)
		if not check(g.world._field_tip.visible and ("осталось: Р %d"%remaining.x) in g.world._field_tip.text,"hover remaining materials: "+g.world._field_tip.text):return
		key(KEY_F5)
		print("SITE_PARTIAL_SAVED delivered=",g.sim.construction_sites[PAD].delivered," remain=",remaining)
	g.queue_free();await process_frame;await process_frame;quit()
