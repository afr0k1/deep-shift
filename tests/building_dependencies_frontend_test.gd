extends "res://tests/support/screen_player.gd"
const PAD:=Vector2i(1,3)
const ROAD:=Vector2i(1,4)
const PLANT:=Vector2i(3,7)
const SUPPORT:=Vector2i(2,8)
const Sim=preload("res://game/mine_sim.gd")
func open_build():
	if g.hud._tool_page!="build":
		if g.hud._tool_page!="mine":input_click(g.hud._page_buttons["mine"].get_global_rect().get_center());await process_frame
		input_click(g.hud._page_buttons["build"].get_global_rect().get_center());await process_frame
	assert(g.hud._tool_page=="build")
func state_signature()->int:
	return hash([g.sim.workers,g.sim.structures,g.sim.roads,g.sim.revealed,g.sim.construction_sites,g.sim.ore,g.sim.studs,g.sim.crystals,g.sim.elapsed_ticks,g.mode])
func inspect(mode:String,expected:Array):
	await open_build()
	var button:Button=g.hud._tools[mode][0]
	assert(button.is_visible_in_tree() and not button.disabled)
	var before:=state_signature()
	# Send a genuine GUI motion. The headless backend has no persistent native cursor.
	var motion:=InputEventMouseMotion.new();motion.position=button.get_global_rect().get_center();root.push_input(motion,true)
	assert(g.hud._dependency_hover==mode,"GUI hover did not enter "+mode+" actual "+g.hud._dependency_hover)
	g._process(0.)
	var rows:Array=button.dependency_rows
	assert(rows.map(func(r):return [r.kind,r.ready,r.status])==expected,str(rows))
	assert(state_signature()==before,"hover changed simulation or selection")
	assert(button.tooltip_text.contains("Необходимые постройки:"))
	var card:Control=button._make_custom_tooltip(button.tooltip_text)
	assert(is_instance_valid(card))
	root.add_child(card);card.position=Vector2(4,4);await process_frame;await process_frame
	var col:VBoxContainer=card.get_child(0)
	assert(col.get_child_count()==rows.size()+2)
	for i in rows.size():
		var line:HBoxContainer=col.get_child(i+2)
		var icon:TextureRect=line.get_child(0);var label:Label=line.get_child(1)
		assert(icon.texture!=null and label.text.contains(rows[i].status) and label.text.contains(rows[i].name))
		assert(icon.modulate==Color.WHITE if rows[i].ready else icon.modulate==Color("#747b82"))
	assert(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(card.get_global_rect()),"dependency card larger than viewport "+str(card.get_global_rect()))
	card.free()
	print("BUILD_DEPENDENCY ",g.current_id," ",mode," ",root.size," ",expected)
func act(mode:String,c:Vector2i):
	g.hud.select_mode(mode);g.world.tile_pressed.emit(c);g._process(0.)
func size_probe(mode:String,expected:Array):
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080)]:
		root.size=size;await process_frame;await process_frame
		for density in ["compact","auto","large"]:
			g.hud.set_ui_scale(density);g.radar.set_ui_scale(density);g._process(0.);await process_frame
			await inspect(mode,expected)
	root.size=Vector2i(1280,720);g.hud.set_ui_scale("auto");g.radar.set_ui_scale("auto");await process_frame;await process_frame
	print("BUILD_DEPENDENCY_12_LAYOUTS ",g.current_id)
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	var m24:bool="m24" in args
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		if m24:
			assert(g.current_id=="m24" and not g.sim.structures[SUPPORT].powered)
			await inspect("upgrade_station",[["support_station",false,"Нет питания"]])
			act("dig",SUPPORT);g._process(0.);await process_frame
			assert(g.hud._power_action.visible and not g.hud._power_action.disabled)
			input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
			assert(g.sim.structures[SUPPORT].powered)
			await inspect("upgrade_station",[["support_station",true,"Готово"]])
		else:
			assert(g.current_id=="m02" and g.sim.structures[PAD].level==2 and not g.sim.structures[PAD].powered)
			await inspect("power_station",[["teleport_pad",true,"Готово"]])
		print("BUILD_DEPENDENCY_COLD_OK ",g.current_id);quit();return
	if m24:
		for i in range(1,24):g.completed.append("m%02d"%i)
		g._show_menu();await process_frame;await launch_row(23);g.set_process(false);g._process(0.)
		await inspect("upgrade_station",[["support_station",false,"Нет на разведанной карте"]])
		act("power_station",PLANT);assert(g.sim.structures[PLANT].powered)
		await inspect("support_station",[["power_station",true,"Готово"]])
		act("support_station",SUPPORT);assert(g.sim.structures[SUPPORT].powered)
		await inspect("upgrade_station",[["support_station",false,"Нужно улучшение"]])
		act("upgrade",SUPPORT);assert(g.sim.structures[SUPPORT].level==2)
		await size_probe("upgrade_station",[["support_station",true,"Готово"]])
		# Confirm the same real gate allows a workshop order, not just hover status.
		for c in [Vector2i(1,8),Vector2i(1,7)]:act("road",c)
		g.hud.select_mode("upgrade_station")
		while g._dock_facing!=Vector2i.LEFT:g.hud.dock_orientation_requested.emit()
		act("upgrade_station",Vector2i(2,7));assert(g.sim.structures.get(Vector2i(2,7),{}).get("powered",false))
		act("dig",SUPPORT);g._process(0.);await process_frame
		assert(g.hud._power_action.visible and not g.hud._power_action.disabled)
		input_click(g.hud._power_action.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not g.sim.structures[SUPPORT].powered)
		await inspect("upgrade_station",[["support_station",false,"Нет питания"]])
	else:
		g.completed=["m01"];g._show_menu();await process_frame;await launch_row(1);g.set_process(false);g._process(0.)
		await inspect("teleport_pad",[["tool_store",false,"Нужно улучшение"],["road",false,"Нет активного энергопути"]])
		cell(g.sim.base,KEY_7);g._process(0.)
		await inspect("teleport_pad",[["tool_store",true,"Готово"],["road",false,"Нет активного энергопути"]])
		cell(ROAD,KEY_2);clock_until("actual road delivered",func():return g.sim.roads.get(ROAD,false),100.)
		await size_probe("teleport_pad",[["tool_store",true,"Готово"],["road",true,"Готово"]])
		cell(PAD,KEY_4);assert(g.sim.construction_sites.has(PAD))
		await inspect("power_station",[["teleport_pad",false,"Строится"]])
		var power_button:Button=g.hud._tools["power_station"][0]
		var motion_over:=InputEventMouseMotion.new();motion_over.position=power_button.get_global_rect().get_center();root.push_input(motion_over,true)
		assert(g.hud._dependency_hover=="power_station")
		var displayed:Control=power_button._make_custom_tooltip(power_button.tooltip_text)
		root.add_child(displayed);displayed.position=Vector2(4,4)
		var status_label:Label=displayed.get_child(0).get_child(2).get_child(1)
		assert(status_label.text.contains("Строится"))
		clock_until("actual pad delivered",func():return g.sim.structures.has(PAD),100.)
		assert(status_label.text.contains("Нужно улучшение"),"existing hover must update while physical work completes")
		displayed.free()
		await inspect("power_station",[["teleport_pad",false,"Нужно улучшение"]])
		cell(PAD,KEY_7);g._process(0.)
		assert(g.sim.structures[PAD].level==2 and not g.sim.structures[PAD].powered)
		await inspect("power_station",[["teleport_pad",true,"Готово"]])
	# A move outside all HUD resets the native hover before the saved game.
	var motion:=InputEventMouseMotion.new();motion.position=Vector2(root.size)*.5;root.push_input(motion,true);assert(g.hud._dependency_hover.is_empty())
	key(KEY_F5);print("BUILD_DEPENDENCY_SAVED ",g.current_id);quit()
