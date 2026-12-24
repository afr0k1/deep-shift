extends "support/screen_player.gd"
func go():
	var args=OS.get_cmdline_user_args()
	root.size=Vector2i(800,480) if "small" in args else Vector2i(1280,720)
	captures=true; g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(15);g.set_process(false);g._process(0.)
	print("CENTER ",g.world.center," orbit ",g.world.orbit," extent ",g.world.focus_cells)
	var survey:Dictionary=g.sim.revealed.duplicate()
	var camera:Transform3D=g.world.cam.global_transform
	probe();await shot("opening")
	for unit in [0,1,2,3,4,5,0]:
		var wp:Vector2=g.sim.workers[unit].pos
		var pv:Vector2=g.world.cam.unproject_position(Vector3(wp.x,.55,wp.y))
		var chosen:=false
		for dy in range(-18,20,2):
			for dx in range(-12,14,2):
				var pix:Vector2=pv+Vector2(dx,dy)
				if g.hud.blocks_crew_pointer(pix):continue
				g.world._pick(pix)
				if g.world._pick_miner(pix,g.world._pick_distance_sq)==unit:
					input_click(pix);g._process(0.);await process_frame
					chosen=g._selected_miner==unit
					if chosen:break
			if chosen:break
		print("FOCUS_FROM_OTHER_CARD index=",unit," selected=",chosen)
		if not chosen:quit(1);return
	await shot("west-selected");probe()
	assert(g.sim.revealed==survey and camera.is_equal_approx(g.world.cam.global_transform))
	print("M16_SPLIT_SELECT_OK same view and survey; six miners, both passages")
	g.queue_free();await process_frame;await process_frame;quit()
func probe():
	var positions:Array=[];var hit:=0;var sample_sizes:Array=[];var picks:Array=[]
	for i in g.sim.workers.size():
		var w:Dictionary=g.sim.workers[i];var ground:=Vector3(float(w.pos.x),0,float(w.pos.y));var foot:Vector2=g.world.cam.unproject_position(ground);var head:Vector2=g.world.cam.unproject_position(ground+Vector3.UP*.83)
		var clickable:=false
		for x in [-4,0,4]:
			for y in [.2,.45,.65,.85]:
				var p:Vector2=foot.lerp(head,y)+Vector2(x,0.)
				if not Rect2(Vector2.ZERO,root.size).has_point(p) or g.hud.blocks_crew_pointer(p):continue
				g.world._pick(p)
				if g.world._pick_miner(p,g.world._pick_distance_sq)==i:clickable=true
		hit+=int(clickable);sample_sizes.append(snappedf(foot.distance_to(head),.1));positions.append(foot.round());picks.append(clickable)
	assert(hit==6)
	var tiles:Array=[]
	for c in [g.sim.base,Vector2i(13,8),Vector2i(13,12),Vector2i(15,4)]:
		var p:=screen_cell(c);tiles.append(str(c,":",p.round()) if p.is_finite() and not g.hud.blocks_crew_pointer(p) else str(c,":occluded"))
	assert(tiles.all(func(t):return not str(t).contains("occluded")))
	print("CREW_SURVEY ",root.size," ",hit,"/6 ",picks," px ",sample_sizes," coords ",positions," work cells ",tiles)
