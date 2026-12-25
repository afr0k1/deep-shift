extends "res://tests/m16_recharge_spatial_audio_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m16" and not g.world.crew_vitals_enabled and g.world._crew_vitals.is_empty())
	var i:int=g.sim.workers.find_custom(func(w):return w.state=="recharging" and w.cargo=="discharged" and w.target==SEAM)
	assert(i>=0)
	g.world.focus_cell(SEAM,7.0);g.world.render(g.sim,0.);key(KEY_U);g._process(0.)
	var plate:Node3D=g.world._crew_vitals[i]
	assert(plate.visible and plate.get_node("Food").visible and plate.get_node("Action").visible and plate.get_node("Action").get_meta("task")=="power_station")
	assert(plate.get_node("Action/Glyph").texture==g.world._crew_action_icons["power_station"])
	clock_until("actual energized crystal is carried back",func():return g.sim.workers[i].cargo=="crystal",20.)
	g.world.focus_cell(g.sim.workers[i].cell,7.0);g.world.render(g.sim,0.)
	assert(plate.get_node("Action").get_meta("task")=="crew_crystal" and plate.get_node("Food").visible)
	clock_until("actual recharge delivery",func():return g.sim.crystals==2 and g.sim.workers[i].cargo.is_empty(),30.)
	key(KEY_U);g._process(0.);assert(g.world._crew_vitals.is_empty())
	print("M16_RECHARGE_TASK_OVERLAY_ACTUAL_OK charger -> carried crystal, existing food overlay retained, default off and toggle clears")
	quit()
