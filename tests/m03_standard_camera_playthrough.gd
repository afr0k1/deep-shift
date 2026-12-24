extends "support/screen_player.gd"
func go():
	root.size=Vector2i(1280,720);captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty()
	g=Game.instantiate();root.add_child(g);await process_frame
	# Campaign profile is provided by an independently completed M01 or campaign suite.
	assert(Campaign.entry("m03",g.completed).unlocked,"Use a real profile that has completed M01")
	await launch_row(2)
	assert(g.current_id=="m03" and g.world.view_mode=="top")
	g.set_process(false);g._process(0.);await shot("01-start")
	for c in [Vector2i(3,7),Vector2i(10,1),Vector2i(8,3),Vector2i(12,3),Vector2i(13,4)]:
		cell(c,KEY_1)
		if not g.sim.queued.has(c):print("NOT QUEUED ",c)
	clock_until("M03 true normal-screen stores 5",func():return g.sim.finished and g.sim.crystals>=5,210.)
	print("M03 RESULT ",frame/30.,"s rubble=",g.sim.rubble_depth)
	quit()
