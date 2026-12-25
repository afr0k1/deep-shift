extends "res://tests/campaign_field_belt_frontend_test.gd"
const PAD:=Vector2i(1,3)
const PLANT:=Vector2i(3,7)
func motion(p:Vector2):
	var e:=InputEventMouseMotion.new();e.position=p;root.push_input(e,true);g._process(0.)
func building_point(c:Vector2i)->Vector2:
	g.world.focus_cell(c,7.,-.7);g.world.render(g.sim,0.)
	for rotation in 12:
		for lift in [.24,.46,.74,.1]:
			var q:Vector2=g.world.cam.unproject_position(Vector3(c.x,lift,c.y))
			for radius in [0,5,10,15,20,25,30,35,40,45,50]:
				for i in 12:
					var p:Vector2=q+Vector2.RIGHT.rotated(TAU*i/12.)*radius
					if not Rect2(Vector2(10,12),Vector2(root.size)-Vector2(20,24)).has_point(p) or g.hud.blocks_crew_pointer(p):continue
					if g.world._pick(p)!=c or g.world._pick_vehicle(p,g.world._pick_distance_sq,c)>=0 or g.world.parked.has(g.world._pick_parked_vehicle(p,g.world._pick_distance_sq,c)) or g.world._pick_miner(p,g.world._pick_distance_sq)>=0:continue
					return p
		key(KEY_Q);g.world.render(g.sim,0.)
	return Vector2.INF
func signature()->int:
	return hash([g.sim.workers,g.sim.structures,g.sim.revealed,g.sim.queued,g.sim.roads,g.sim.ore,g.sim.crystals,g.sim.elapsed_ticks,g._selected_structure])
func dwell(c:Vector2i,name:String,status:String,health:String=""):
	var p:=building_point(c);assert(p.is_finite(),"building not exposed "+str(c))
	motion(g.hud._menu.get_global_rect().get_center());assert(not g.world._field_tip.visible)
	var state:=signature()
	motion(p)
	var tip:Label=g.world._field_tip
	assert(tip.visible and tip.text.begins_with("ЛКМ · Осмотреть") and not tip.text.contains("ур."),"immediate action cue "+tip.text)
	if not status.is_empty():assert(tip.text.contains(status))
	OS.delay_msec(420);g.world._process(0.);g._process(0.)
	assert(tip.visible and tip.text.begins_with(name) and tip.text.contains("ЛКМ · Осмотреть") and tip.mouse_filter==Control.MOUSE_FILTER_IGNORE,tip.text)
	if not health.is_empty():assert(tip.text.contains(health),tip.text)
	if not status.is_empty():assert(tip.text.contains(status),tip.text)
	assert(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(tip.get_global_rect()) and signature()==state,"hover must not select, reveal or modify the building")
	print("BUILDING_OVERVIEW ",g.current_id," ",root.size," ",tip.text.replace("\n"," | "))
func go():
	await setup()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var damaged:bool="damaged" in OS.get_cmdline_user_args()
	var c:=PLANT if damaged else PAD
	var name:="Электростанция · ур. 1" if damaged else "Телеплощадка · ур. 2"
	var status:="Повреждено: нужен ремонт" if damaged else "В сети, нет питания"
	var health:="Прочность: 30%" if damaged else ""
	if damaged:assert(g.current_id=="m24" and g.sim.structures[PLANT].integrity==30)
	else:assert(g.current_id=="m02" and g.sim.structures[PAD].level==2 and not g.sim.structures[PAD].powered)
	for size in [Vector2i(800,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			g.hud.set_ui_scale(density);g.radar.set_ui_scale(density);g._process(0.);await process_frame
			await dwell(c,name,status,health)
	# Switching to a second real visible building must not retain first details.
	await dwell(g.sim.base,"Склад инструментов · ур. %d"%g.sim.structures[g.sim.base].level,"")
	assert(not g.world._field_tip.text.contains(health) if not health.is_empty() else not g.world._field_tip.text.contains("Телеплощадка"))
	key(KEY_ESCAPE);g._process(0.);assert(g.pause_menu.visible and not g.world._field_tip.visible)
	print("BUILDING_OVERVIEW_12_LAYOUTS_AND_RESET_OK ",g.current_id)
	quit()
