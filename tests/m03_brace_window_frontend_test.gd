extends "res://tests/support/screen_player.gd"
func go():
	root.size=Vector2i(1280,720);captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty();g=Game.instantiate();root.add_child(g);await process_frame
	g.completed=["m01"];g._show_menu();await process_frame
	await launch_row(2);g.set_process(false);g._process(0.)
	assert(g.current_id=="m03")
	var wall=Vector2i(6,3);var tile=Vector2i(6,4)
	cell(Vector2i(3,7),KEY_1)
	cell(wall,KEY_H)
	clock_until("first fall",func():return g.sim.rubble_depth.get(tile,0)>0,12.)
	await shot("01-fall")
	clock_until("actual brace",func():return g.sim.reinforced_walls.has(wall),45.)
	print("LOCK ",g.sim.collapse_sources[wall]," depth ",g.sim.rubble_depth.get(tile,0))
	assert(g._threat_notices.landslide.count==1 and g._threat_notices.landslide.site==tile)
	await shot("02-lock")
	var count=int(g.sim.collapse_sources[wall].bursts);var stamp=g.sim.elapsed_ticks
	key(KEY_SPACE);g._process(.5);assert(g.sim.elapsed_ticks==stamp);key(KEY_SPACE)
	key(KEY_F5);input_click(g.hud._menu.get_global_rect().get_center());await process_frame
	input_click(g.pause_menu._buttons[3].get_global_rect().get_center());await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	assert(g.current_id=="m03" and g.sim.elapsed_ticks==stamp and g.sim.reinforced_walls.has(wall) and g.world._wall_armor.has(wall))
	assert(count>0)
	await process_frame;await process_frame
	key(KEY_1)
	var confirmed:=[false]
	var watch:=func(c):confirmed[0]=c==tile
	g.world.tile_pressed.connect(watch)
	for i in 12:
		var at:=screen_cell(tile)
		if at.is_finite():input_click(at)
		if confirmed[0]:break
		key(KEY_Q)
		for j in 6:g._process(1./30.)
	g.world.tile_pressed.disconnect(watch)
	assert(confirmed[0],"Pick accessible rubble in the normal viewport")
	clock_until("sweep",func():return g.sim.cells[tile]=="floor",60.)
	for i in 360:g._process(1./30.)
	assert(g.sim.cells[tile]=="floor" and g.sim.collapse_sources[wall].bursts==count and not g._threat_notices.has("landslide"))
	await shot("03-clear");g._show_menu();g.queue_free();await process_frame;await process_frame;await process_frame;print("BRACE_CLEAR ",count);quit()
