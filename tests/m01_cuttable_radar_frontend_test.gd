extends "res://tests/support/screen_player.gd"
func go():
	root.size=Vector2i(1280,720);captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty();g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(0);g.set_process(false);g._process(0.)
	var r=g.radar;var first=Vector2i(4,4);var next=Vector2i(11,2);var secret=Vector2i(15,4)
	for sz in [Vector2i(1280,720),Vector2i(800,480)]:
		root.size=sz;await process_frame;await process_frame
		key(KEY_M);g._process(0.);assert(r.visible and r._cuttable_seam(first) and not r._cuttable_seam(next) and not r._cuttable_seam(secret))
		assert(r.panel.get_tooltip(r._map_point(first)).contains("можно бурить") and r.panel.get_tooltip(r._map_point(next)).is_empty())
		assert(not r.panel.get_global_rect().intersects(g.hud._radar_key.get_global_rect()))
		await shot("radar-"+str(sz.x))
		input_click(g.hud._radar_key.get_global_rect().get_center());assert(not r.visible)
	cell(first,KEY_1);clock_until("discover second wall",func():return g.sim.revealed.has(next),40.)
	key(KEY_M);g._process(0.);assert(r._cuttable_seam(next) and not r._cuttable_seam(first) and not r._cuttable_seam(secret))
	print("RADAR_SEAM_OK revealed after real drilling; no hidden contacts")
	g._show_menu();g.queue_free();await process_frame;await process_frame;await process_frame;quit()
