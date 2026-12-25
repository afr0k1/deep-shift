extends "res://tests/m16_laser_recharge_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
	var depot:Node3D=g.world.buildings[g.sim.base].node
	var args:=OS.get_cmdline_user_args()
	if "before" in args:
		var shelf:Node3D=depot.get_node_or_null("DepletedCrystalStock")
		if not check(g.current_id=="m16" and g.sim.discharged_crystals==1 and shelf!=null and shelf.get_node("Spent_0").visible and not shelf.get_node("Spent_1").visible,"one actual exhausted crystal displayed"):return
		await select_structure(SEAM)
		input_click(g.hud._energy_action.get_global_rect().get_center());g._process(0.);await process_frame
		if not check(g.sim.discharged_crystals==0 and depot.get_node_or_null("DepletedCrystalStock")==null,"reservation removes physical sample, no duplication"):return
		clock_until("worker physically carries depleted crystal",func():return g.sim.workers.any(func(w):return w.state=="recharge_deliver" and w.cargo=="discharged"),10.)
		var i:int=g.sim.workers.find_custom(func(w):return w.state=="recharge_deliver" and w.cargo=="discharged")
		if not check(i>=0,"actual cargo"):return
		var carried:Node3D=g.world.miners[i].find_child("DischargedEnergyCrystal",true,false)
		if not check(carried!=null and carried.is_visible_in_tree(),"physical purple carried crystal uses existing mesh"):return
		key(KEY_F5);print("DEPOT_STOCK_ART_M16_COLD_READY one stock mesh removed, existing hand cargo physical")
	elif "finish" in args:
		if not check(g.current_id=="m16" and g.sim.discharged_crystals==0 and depot.get_node_or_null("DepletedCrystalStock")==null,"cold in-transit has no stale display"):return
		clock_until("physical crystal recharged and returned",func():return g.sim.crystals==2,20.)
		if not check(g.sim.crystals==2 and g.sim.discharged_crystals==0 and depot.get_node_or_null("DepletedCrystalStock")==null,"charged delivery removes exhausted stock consistently"):return
		print("DEPOT_STOCK_ART_M16_REAL_OK no stale visual and exact physical receipt")
	quit()
