extends "support/screen_player.gd"
# Start an already earned mission normally. A window resize and real player controls only.
func go():
	var sizes=[Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1440)]
	captures=true;root.size=sizes[0];g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(15);assert(g.current_id=="m16")
	key(KEY_1)
	var gate:=Vector2i(13,8);var p:=screen_cell(gate)
	assert(p.is_finite() and not g.hud.blocks_crew_pointer(p))
	input_click(p)
	assert(g.sim.queued.has(gate) or g.sim.workers.any(func(w):return w.target==gate))
	for size in sizes:
		root.size=size
		await settle()
		assert(root.size==size and Vector2i(root.get_visible_rect().size)==size)
		var bounds:=Rect2(Vector2.ZERO,Vector2(size))
		assert(bounds.encloses(g.hud._menu.get_global_rect()))
		await shot("ice-work-%d"%size.x)
		key(KEY_F6);await settle();assert(g.hud._jobs_open)
		var boxes:Array[Rect2]=[]
		for id in g.sim.job_order:
			var row:Array=g.hud._job_rows[id]
			for b in row:
				if not b.is_visible_in_tree() or b.disabled: continue
				var r:Rect2=b.get_global_rect()
				assert(bounds.encloses(r))
				for other in boxes:assert(not other.intersects(r))
				boxes.append(r)
		var target=g.hud._job_rows.dig[0];var was:bool=g.sim.job_enabled("dig")
		input_click(target.get_global_rect().get_center());assert(g.sim.job_enabled("dig")!=was)
		input_click(target.get_global_rect().get_center());assert(g.sim.job_enabled("dig")==was)
		await shot("priority-desk-%d"%size.x)
		key(KEY_F6);await settle();assert(not g.hud._jobs_open)
		input_click(g.hud._menu.get_global_rect().get_center());await settle()
		assert(g.paused and g.pause_menu.visible)
		input_click(g.pause_menu._buttons[2].get_global_rect().get_center());await settle()
		assert(g.graphics_menu.visible)
		var panel:Rect2=g.graphics_menu._frame.get_global_rect()
		assert(bounds.encloses(panel))
		key(KEY_ESCAPE);await settle();assert(g.pause_menu.visible)
		key(KEY_ESCAPE);await settle();assert(not g.paused)
		print("NATIVE_FRAME_UI ",size," physical=",DisplayServer.window_get_size()," jobs=",g.sim.job_order," nonoverlapping active desk buttons=",boxes.size()," settings panel=",panel)
	g.queue_free();await process_frame;await process_frame;quit()
func settle():
	for _n in 3:await process_frame
