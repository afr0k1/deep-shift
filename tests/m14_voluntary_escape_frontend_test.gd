extends "res://tests/m04_voluntary_evacuation_frontend_test.gd"

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	if "loss" in args:
		if "old-read" in args:
			input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		else:await launch_row(13)
		g.set_process(false);g._process(0.)
		assert(g.current_id=="m14" and g.sim.active_worker_count()==5 and is_equal_approx(g.sim.oxygen_rate(),-1.))
		assert(g.sim.voluntary_evacuation_enabled()==("old-read" not in args))
		var first_lava:int=-1
		var starting:int=g.sim.elapsed_ticks
		for i in 5600:
			g._process(1./30.)
			if first_lava<0 and g.sim.cells[Vector2i(2,10)]=="lava":first_lava=g.sim.elapsed_ticks
			if g.sim.failed:break
		assert(g.sim.failed and not g.sim.finished and g.sim.oxygen_remaining<=0. and not g.sim.revealed.has(g.sim.base))
		print("M14_FULL_CREW_LOSS initial=",starting," elapsed=",g.sim.elapsed_ticks," west_lava=",first_lava)
		quit();return
	if "fresh" in args or "old" in args:
		assert(Campaign.entry("m14",g.completed).unlocked);await launch_row(13)
		g.set_process(false);g._process(0.)
		assert(g.current_id=="m14" and g.sim.workers.size()==5 and not g.sim.revealed.has(g.sim.base))
		assert(is_equal_approx(g.sim.oxygen_rate(),-1.0))
		if "old" in args:
			assert(select_worker(4));g._process(0.)
			assert(not g.hud._miner_evacuation.visible and not g.sim.voluntary_evacuation_enabled())
			key(KEY_F5);assert(not Save.read_slot().state.oxygen_economy)
			print("M14_VOLUNTARY_OLD_SAVED five stranded, flat air, no return")
			quit();return
		var stock:Array=[g.sim.crystals,g.sim.ore]
		var fog:Dictionary=g.sim.revealed.duplicate()
		await open_departure(4);await dialog_decision(false)
		assert(g.sim.active_worker_count()==5 and is_equal_approx(g.sim.oxygen_rate(),-1.0))
		await open_departure(4);await dialog_decision(true)
		assert(g.sim.active_worker_count()==4 and is_equal_approx(g.sim.oxygen_rate(),-.8))
		assert(not g.sim.revealed.has(g.sim.base) and fog==g.sim.revealed and stock==[g.sim.crystals,g.sim.ore])
		assert(g.sim.workers[4].state=="evacuated" and not g.world.miners[4].visible and not g.sim.finished)
		assert(g.hud._objective.text.contains("0/4") and not g.hud._objective.text.contains("/5"))
		key(KEY_F5);var data:=Save.read_slot()
		assert(data.mission_id=="m14" and data.state.resource_priority.air_reference_crew==5 and data.state.resource_priority.voluntary_evacuation)
		for kind in ["crew","feature","no_economy"]:
			var bad:=data.duplicate(true)
			match kind:
				"crew":bad.state.resource_priority.air_reference_crew=4
				"feature":bad.state.resource_priority.erase("voluntary_evacuation")
				"no_economy":bad.state.oxygen_economy=false
			assert(Save._prepare(bad).is_empty(),kind)
		print("M14_VOLUNTARY_FOUR_SAVED actual return from sealed west cavern, 0/4, no fog, base or score credit")
		quit();return
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id=="m14" and "old-read" in args)
	assert(not g.sim.oxygen_economy and not g.sim.voluntary_evacuation_enabled() and g.sim.active_worker_count()==5)
	assert(select_worker(4));g._process(0.);assert(not g.hud._miner_evacuation.visible and is_equal_approx(g.sim.oxygen_rate(),-1.))
	print("M14_VOLUNTARY_LEGACY_CONTINUE_OK original five-person route unchanged")
	quit()
