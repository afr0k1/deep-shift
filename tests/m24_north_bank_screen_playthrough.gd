extends "support/screen_player.gd"
func go():
	root.size=Vector2i(1280,720);captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty() and OS.get_cmdline_user_args()[-1].is_absolute_path();g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(23);assert(g.current_id=="m24");g.set_process(false);g._process(0.)
	assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
	var c=Vector2i(8,13)
	clock_until("active revealed bank",func():return float(g.sim.erosion_cracks.get(c,0))>.50,20.)
	assert(g.sim.revealed.has(c) and g.sim.cells[c]!="lava")
	print("edge ",c," @",g.world.cam.unproject_position(Vector3(c.x,.02,c.y))," material ",g.world._erosion_marks.get(c))
	await shot("01-bank")
	cell(Vector2i(13,5),KEY_1)
	clock_until("real hazard",func():return g.sim.cells[c]=="lava",30.)
	await shot("02-flood")
	clock_until("north passage drilled",func():return g.sim.cells[Vector2i(13,5)] in ["floor","rubble"],90.)
	await shot("03-north")
	assert(g.sim.cells[Vector2i(13,15)]=="wall")
	cell(Vector2i(22,5),KEY_1)
	clock_until("far northern gate",func():return g.sim.cells[Vector2i(22,5)] in ["floor","rubble"],90.)
	if not g.hud._job_rows.haul[3].is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	input_click(g.hud._job_rows.haul[3].get_global_rect().get_center())
	var saved:=false
	for cycle in 180:
		if g.sim.finished or g.sim.failed:break
		if not saved and g.sim.crystals>=20:
			var snap=[g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g.sim.oxygen_remaining]
			key(KEY_F5);input_click(g.hud._menu.get_global_rect().get_center());await process_frame;assert(g.pause_menu.visible)
			input_click(g.pause_menu._buttons[3].get_global_rect().get_center());await process_frame
			assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
			g.set_process(false);assert(g.current_id=="m24" and snap==[g.sim.elapsed_ticks,g.sim.crystals,g.sim.ore,g.sim.oxygen_remaining]);saved=true
			print("CONTINUED ",snap)
		var options:Array=[]
		for p in g.sim.revealed:
			if g.sim.cells.get(p)=="crystal" and not g.sim.queued.has(p):
				options.append(p)
		options.sort_custom(func(a,b):return Vector2i(a-g.sim.base).length_squared()<Vector2i(b-g.sim.base).length_squared())
		for p in options:
			if g.sim.queued.size()>=17:break
			var at:=screen_cell(p)
			if not at.is_finite():continue
			key(KEY_1);input_click(at)
		for j in 18:
			if g.sim.finished or g.sim.failed:break
			g._process(.20)
	print("OUTCOME ",g.sim.finished," air=",g.sim.oxygen_remaining," stock=",g.sim.crystals," elapsed_active=",g.sim.elapsed_active_seconds()," reason=",g.sim.message)
	assert(saved and g.sim.finished and not g.sim.failed and g.sim.crystals==45)
	await shot("04-victory")
	g._show_menu();g.queue_free();await process_frame;await process_frame;await process_frame
	print("M24_HAZARD_NORTH_VICTORY_OK");quit()
