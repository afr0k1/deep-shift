extends "res://tests/support/screen_player.gd"
const SUPPORT:=Vector2i(2,7)
const SUPER:=Vector2i(3,9)
const PAD:=Vector2i(2,6)
const DOCK:=Vector2i(3,10)
func signature()->int:
	return hash([g.sim.workers,g.sim.structures,g.sim.parked_vehicles,g.sim.revealed,g.sim.ore,g.sim.crystals,g.sim.elapsed_ticks,g.mode])
func open_vehicle(id:String):
	key(KEY_1);await process_frame
	assert(g.hud._page_buttons.vehicles.is_visible_in_tree())
	input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	if g.hud._tool_page_for_mode(id)=="vehicles_heavy":
		input_click(g.hud._page_buttons.vehicles_heavy.get_global_rect().get_center());await process_frame
	assert(g.hud._tools[id][0].is_visible_in_tree() and not g.hud._tools[id][0].disabled,id)
func inspect(id:String,expected:Array):
	await open_vehicle(id)
	var before:=signature()
	var b:Button=g.hud._tools[id][0]
	var motion:=InputEventMouseMotion.new();motion.position=b.get_global_rect().get_center();root.push_input(motion,true)
	assert(g.hud._dependency_hover==id,id+" native hover not entered")
	g._process(0.)
	var rows:Array=b.dependency_rows
	assert(rows.map(func(r):return [r.kind,r.ready,r.status])==expected,id+" "+str(rows))
	assert(signature()==before and b.tooltip_text.contains("Необходимые постройки:") and not b.tooltip_text.contains("Навыки:"))
	var card:Control=b._make_custom_tooltip(b.tooltip_text);assert(is_instance_valid(card));root.add_child(card);card.position=Vector2(4,4);await process_frame;await process_frame
	var col:VBoxContainer=card.get_child(0)
	assert(col.get_child_count()==rows.size()+2)
	for i in rows.size():
		var line:HBoxContainer=col.get_child(i+2);var icon:TextureRect=line.get_child(0);var label:Label=line.get_child(1)
		assert(icon.texture!=null and label.text.contains(rows[i].status) and label.text.contains(rows[i].name))
		assert(icon.modulate==Color.WHITE if rows[i].ready else icon.modulate==Color("#747b82"))
	assert(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(card.get_global_rect()),str(card.get_global_rect()))
	card.free()
	print("VEHICLE_DEPENDENCIES ",g.current_id," ",id," ",root.size," ",expected)
func toggle(c:Vector2i):
	key(KEY_1);g.world.tile_pressed.emit(c);g._process(0.);await process_frame
	assert(g.hud._power_action.visible and not g.hud._power_action.disabled,str(c))
	input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
func size_probe(id:String,expected:Array):
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			g.hud.set_ui_scale(density);g.radar.set_ui_scale(density);g._process(0.);await process_frame
			await inspect(id,expected)
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame
	print("VEHICLE_DEPENDENCIES_12_LAYOUTS ",g.current_id," ",id)
func ready(kind:String)->Array:return [kind,true,"Готово"]
func missing(kind:String,why:String)->Array:return [kind,false,why]
func find_button(node:Node,caption:String)->Button:
	if node is Button and node.text==caption:return node
	for child in node.get_children():
		var b:=find_button(child,caption)
		if b!=null:return b
	return null
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	if "cargo" in args:
		var lessons:=find_button(g.menu._content,"Обучение");assert(lessons!=null)
		input_click(lessons.get_global_rect().get_center());await process_frame
		input_click(g.menu._rows[3].get_global_rect().get_center());await process_frame
		var resume:=find_button(g.menu._brief,"Продолжить паром");assert(resume!=null and not resume.disabled)
		input_click(resume.get_global_rect().get_center());await process_frame
	else:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	if "cargo" in args:
		assert(g.current_id==Campaign.CARRIER_PRACTICE_ID and g.sim.parked_vehicles.size()==1 and g.sim.structures[Vector2i(7,4)].level==2)
		var cargo:Array=[ready("docks"),ready("tool_store"),ready("teleport_pad"),ready("power_station"),ready("support_station"),ready("super_teleport")]
		await inspect("vehicle_empty_carrier",cargo)
		await toggle(Vector2i(7,4));cargo[5]=missing("super_teleport","Нет питания");await inspect("vehicle_empty_carrier",cargo)
		await toggle(Vector2i(7,4));assert(g.sim.structures[Vector2i(7,4)].powered)
	elif "rider" in args:
		assert(g.current_id=="m11" and g.sim.structures[DOCK].powered and g.sim.parked_vehicles.size()==1)
		var water:Array=[ready("docks"),ready("power_station"),ready("teleport_pad"),ready("tool_store")]
		await inspect("vehicle_empty_rider",water)
		var cargo:Array=[ready("docks"),ready("tool_store"),ready("teleport_pad"),ready("power_station"),missing("support_station","Нужно улучшение"),missing("super_teleport","Нет на разведанной карте")]
		await size_probe("vehicle_empty_carrier",cargo)
		await toggle(DOCK);assert(not g.sim.structures[DOCK].powered)
		water[0]=missing("docks","Нет питания");await inspect("vehicle_empty_rider",water)
		await toggle(DOCK);assert(g.sim.structures[DOCK].powered)
	elif "tunnel" in args:
		assert(g.current_id=="m21" and g.sim.structures[Vector2i(1,9)].level==2 and g.sim.parked_vehicles.size()==1 and not g.sim.workers.any(func(w):return w.get("pilot",false)))
		var flight:Array=[ready("teleport_pad"),ready("support_station"),ready("power_station")]
		await size_probe("vehicle_empty_tunnel",flight)
		await toggle(Vector2i(1,9));flight[0]=missing("teleport_pad","Нет питания");await inspect("vehicle_empty_tunnel",flight)
		await toggle(Vector2i(1,9));assert(g.sim.structures[Vector2i(1,9)].powered)
	else:
		assert(g.current_id=="m24" and g.sim.structures[SUPER].level==2 and g.sim.structures[SUPER].has("super_facing") and g.sim.structures[PAD].level==1 and g.sim.parked_vehicles.size()==1)
		var pad:Array=ready("teleport_pad");var support:Array=ready("support_station");var power:Array=ready("power_station");var heavy:Array=ready("super_teleport");var store:Array=ready("tool_store")
		var low_pad:=missing("teleport_pad","Нужно улучшение")
		await inspect("vehicle_empty_scout",[pad,support])
		await inspect("vehicle_empty_truck",[pad,support])
		await inspect("vehicle_empty_digger",[pad,support,power])
		await inspect("vehicle_empty_tunnel",[low_pad,support,power])
		await inspect("vehicle_empty_small_cutter",[low_pad,support,power,store])
		await inspect("vehicle_empty_dozer",[heavy,support,power,low_pad])
		var big:Array=[heavy,store,pad,power,support]
		await inspect("vehicle_empty_grinder",big)
		await inspect("vehicle_empty_large_cutter",big)
		await size_probe("vehicle_empty_chrome",big)
		await toggle(SUPPORT);assert(not g.sim.structures[SUPPORT].powered)
		big[4]=missing("support_station","Нет питания");await inspect("vehicle_empty_chrome",big)
		await toggle(SUPPORT);big[4]=support
		await toggle(SUPER);assert(not g.sim.structures[SUPER].powered)
		big[0]=missing("super_teleport","Нет питания");await inspect("vehicle_empty_chrome",big)
		await toggle(SUPER)
		await toggle(PAD);big[0]=heavy;big[2]=missing("teleport_pad","Нет питания");await inspect("vehicle_empty_chrome",big)
		await toggle(PAD);assert(g.sim.structures[PAD].powered)
	print("VEHICLE_DEPENDENCIES_REAL_COLD_OK ",g.current_id," paid hull retained, all hover states reflect actual infrastructure")
	quit()
