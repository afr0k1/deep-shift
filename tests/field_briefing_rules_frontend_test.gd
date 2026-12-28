extends "res://tests/campaign_field_belt_frontend_test.gd"

func go():
	await setup()
	var args:=OS.get_cmdline_user_args()
	var id:=str(args[0])
	if "fresh" in args:
		await launch_row(int(id.substr(1))-1,true)
	else:
		assert(g.menu._continue_button.is_visible_in_tree() and not g.menu._continue_button.disabled)
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	assert(g.current_id==id and not g.sim.finished and not g.sim.failed)
	var before:Array=[g.sim.elapsed_ticks,g.sim.oxygen_remaining,g.sim.oxygen_rate(),g.sim.active_worker_count(),g.sim.crystals,g.sim.workers.duplicate(true),g.sim.revealed.duplicate(true)]
	var snapshot:=str(Campaign.mission(id).briefing)
	for size in [Vector2i(1280,720),Vector2i(800,480)]:
		root.size=size;await process_frame;await process_frame
		key(KEY_F4);await process_frame;await process_frame
		assert(g.pause_menu.visible and g.pause_menu.reading_brief and g.paused)
		var detail:RichTextLabel=g.pause_menu._brief_text
		var b:=detail.text
		print("FIELD_RULES id=",id," px=",size," economy=",g.sim.oxygen_economy," reinforcements=",g.sim.reinforcements_enabled," staged=",g.sim.staged_build," return=",g.sim.voluntary_evacuation_enabled()," workers=",g.sim.active_worker_count()," rate=",g.sim.oxygen_rate()," text=",b)
		if "before" in args:
			assert(b==snapshot)
			match id:
				"m04":assert((not g.sim.oxygen_economy and b.contains("С подкреплением")) or (not g.sim.staged_build and b.contains("доставят материалы")))
				"m13":assert(not g.sim.oxygen_economy and b.contains("Каждый новый шахтёр"))
				"m14":assert(not g.sim.voluntary_evacuation_enabled() and b.contains("вернуть на корабль"))
		else:
			if "fresh" in args:assert(b==snapshot)
			match id:
				"m04":
					assert(b.contains("С подкреплением")==(g.sim.oxygen_economy and g.sim.reinforcements_enabled))
					assert(b.contains("доставят материалы")==g.sim.staged_build)
				"m08":assert(b.contains("Найденные шахтёры расходуют воздух")==g.sim.oxygen_economy)
				"m13":
					assert(b.contains("до десяти человек")==g.sim.oxygen_economy)
					assert(b.contains("шахтёра поесть")==g.sim.food_enabled)
					assert(b.contains("останавливает расход")==not g.sim.oxygen_economy)
				"m14":assert(b.contains("вернуть на корабль")==g.sim.voluntary_evacuation_enabled())
				"m21":assert(b==snapshot)
			assert(get_root().get_visible_rect().encloses(g.pause_menu._resume.get_global_rect()))
			var bar:=detail.get_v_scroll_bar()
			if bar.max_value>bar.page:
				for i in 12:key(KEY_PAGEDOWN)
				assert(bar.value>0 and bar.value+bar.page>=bar.max_value-1.)
				key(KEY_PAGEUP);assert(bar.value<bar.max_value-bar.page)
		for i in 45:g._process(1./30.)
		assert([g.sim.elapsed_ticks,g.sim.oxygen_remaining,g.sim.oxygen_rate(),g.sim.active_worker_count(),g.sim.crystals,g.sim.workers,g.sim.revealed]==before)
		key(KEY_F4);assert(not g.paused and not g.pause_menu.visible)
	print("FIELD_BRIEFING_RULES_OK id=",id," mode=",args)
	g.queue_free();await process_frame;await process_frame;quit()
