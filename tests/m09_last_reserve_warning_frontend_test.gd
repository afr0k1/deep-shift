extends "res://tests/m09_independent_freight_frontend_test.gd"

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;var a:=OS.get_cmdline_user_args()
	assert(g.current_id=="m09" and s.resource_priority.get("frozen_grid_reserve",false))
	if "isolated" in a:
		assert(s.crystals==0 and s.ice_empty_reserve_stops_air() and not s.structures[LIFE].powered and s.workers.any(func(w):return w.cargo=="crystal"))
		await point_lake(LIFE,KEY_1);var sw:Button=g.hud._power_action
		assert(sw.is_visible_in_tree() and not sw.disabled)
		input_click(sw.get_global_rect().get_center());await process_frame
		assert(s.structures[LIFE].manual_off and not s.ice_empty_reserve_stops_air() and not g._recovery_objective_hint().contains("Склад пуст"))
		clock_until("reserved station manually isolated during first real receipt",func():return s.crystals==1,100.)
		assert(s.structures[PWR].powered and not s.structures[LIFE].powered and s.oxygen_rate()==-1.)
		input_click(sw.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(s.structures[LIFE].powered and s.oxygen_rate()>0. and not s.failed)
		print("M09_ONE_RECEIPT_DID_NOT_OVERRIDE_MANUAL_SWITCH ",[s.crystals,s.oxygen_remaining]);quit();return
	assert(s.crystals==1 and s.delivered_crystals==1 and s.structures[LIFE].powered and s.oxygen_remaining==100.)
	await point_lake(Vector2i(6,10),KEY_1);clock_until("collect original ore for pad",func():return s.ore>=2,90.)
	assert(s.crystals==1 and s.ice_reserve_order_warning("teleport_pad").contains("отключит подачу воздуха"))
	var at:=[s.crystals,s.ore,s.elapsed_ticks,s.oxygen_remaining,s.revealed.duplicate()]
	var button:Button=g.hud._tools["teleport_pad"][0]
	if not button.is_visible_in_tree():input_click(g.hud._page_buttons.build.get_global_rect().get_center());await process_frame
	assert(button.is_visible_in_tree() and not button.disabled)
	for dims in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=dims;await process_frame
		for density in ["auto","compact","large"]:
			g.hud.set_ui_scale(density);g._process(0.);await process_frame
			var motion:=InputEventMouseMotion.new();motion.position=button.get_global_rect().get_center();root.push_input(motion,true);await process_frame
			assert(button.tooltip_text.contains("Последний ЭК: заказ отключит подачу воздуха."),str([dims,density,button.tooltip_text]))
			assert(root.get_visible_rect().grow(.3).encloses(button.get_global_rect()))
	assert(at==[s.crystals,s.ore,s.elapsed_ticks,s.oxygen_remaining,s.revealed])
	root.size=Vector2i(1280,720);await process_frame;g.hud.set_ui_scale("auto");await process_frame
	input_click(button.get_global_rect().get_center());await process_frame
	assert(g.mode=="teleport_pad" and s.message.contains("отключит подачу воздуха") and s.crystals==1)
	await point_preserving_mode(BAY)
	print("M09_PAID_PAD_GRID_SNAPSHOT ",[s.crystals,s.ore,s.message,s.construction_sites.get(BAY),s.structures.get(BAY),s.structures[s.base],s.structures[LIFE],s.oxygen_rate(),s.workers.map(func(w):return [w.cell,w.state])])
	assert(s.crystals==0 and (s.construction_sites.has(BAY) or s.structures.has(BAY)) and s.structures[s.base].powered and not s.structures[LIFE].powered and s.oxygen_rate()==-1.)
	assert(s.ice_empty_reserve_stops_air())
	key(KEY_F5);var slot:=Save.read_slot()
	assert(slot.state.crystals==0 and not slot.state.structures[LIFE].powered)
	for issue in ["tag","stale_station","stale_road"]:
		var corrupt:=slot.duplicate(true)
		if issue=="tag":corrupt.state.resource_priority["frozen_grid_reserve"]=0
		elif issue=="stale_station":corrupt.state.structures[LIFE].powered=true
		else:corrupt.state.roads[Vector2i(4,12)]=true
		assert(Save._prepare(corrupt).is_empty(),issue)
	assert(Save.read_slot()==slot)
	print("M09_LAST_RESERVE_WARNING_18_LAYOUTS_AND_PAID_DARK_CONSTRUCTION ",[s.elapsed_ticks,s.ore,s.oxygen_remaining]);quit()
