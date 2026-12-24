extends "res://tests/support/screen_player.gd"
func go():
	root.size=Vector2i(1280,720);captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty()
	g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(0);assert(g.current_id=="m01")
	g.set_process(false);g._process(0.)
	var seam=Vector2i(4,4);var later=Vector2i(15,4)
	assert(not g.sim.revealed.has(g.sim.base) and not g.world.terrain.has(g.sim.base))
	cell(seam,KEY_1)
	clock_until("drill working",func():return g.sim.workers.any(func(w):return w.target==seam and w.progress>.5),30.)
	await shot("01-sealed")
	clock_until("legitimate breach",func():return g.sim.revealed.has(g.sim.base),15.)
	for i in 3:g._process(1./30.)
	var wave:Dictionary=g.world._discovery_waves.back()
	var mesh=wave.node
	await shot("02-new-room")
	print("clock=",g.sim.elapsed_active_seconds()," patch=",wave.has("faces")," walls=",wave.get("faces",{}).size())
	assert(wave.has("faces"))
	if wave.has("faces"):
		assert(wave.faces.size()>0)
		for p in wave.faces:
			assert(g.sim.revealed.has(p) and g.world.terrain.has(p) and not wave.cells.has(p))
		assert(not g.world.terrain.has(later) and not g.sim.revealed.has(later))
	key(KEY_SPACE)
	var t=mesh.material_override.get_shader_parameter("elapsed")
	await create_timer(1.6).timeout
	g._process(.01)
	print("paused sweep valid=",is_instance_valid(mesh) and not mesh.is_queued_for_deletion()," was ",t)
	if wave.has("faces"):assert(is_instance_valid(mesh) and not mesh.is_queued_for_deletion() and is_equal_approx(t,mesh.material_override.get_shader_parameter("elapsed")))
	key(KEY_SPACE)
	key(KEY_F5)
	key(KEY_ESCAPE);await process_frame
	input_click(g.pause_menu._buttons[3].get_global_rect().get_center());await process_frame
	assert(g.menu.visible and g.world._discovery_waves.is_empty())
	for rec in wave.faces.values():
		if is_instance_valid(rec.node):assert(rec.node.material_overlay==null)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	assert(g.current_id=="m01" and g.world.visible and g.sim.revealed.has(g.sim.base))
	assert(g.world._discovery_waves.is_empty())
	for point in wave.faces:
		assert(g.world.terrain.has(point) and g.world.terrain[point].material_overlay==null)
	for i in 72:g._process(1./30.)
	await shot("03-settled")
	assert(g.world._discovery_waves.is_empty() and not g.sim.revealed.has(later))
	wave.clear()
	g._show_menu();g.queue_free();await process_frame;await process_frame;await process_frame
	print("M01_OPEN_DISCOVERY_OK");quit()
