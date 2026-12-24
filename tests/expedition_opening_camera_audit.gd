extends "support/screen_player.gd"
# One prior, legitimately completed profile; no per-mission coordinates or simulated wins.
# The opening camera is the game's, not the test's. These are sample-size/clickability
# diagnostics, not a comparison to a made-up universal retail zoom.
func go():
	var args=OS.get_cmdline_user_args()
	root.size=Vector2i(800,480) if args.has("small") else Vector2i(1280,720)
	var dir:String=args[-1];assert(dir.is_absolute_path() and DirAccess.dir_exists_absolute(dir))
	g=Game.instantiate();root.add_child(g);await process_frame
	var earned:Array=g.completed.duplicate();assert(earned.size()==33)
	# Optional batches avoid running dozens of resource-heavy opened fields in
	# parallel with a live movie capture on small machines. Each batch still
	# uses the standard title and mission buttons on a legitimately earned profile.
	var first:=1;var last:=25
	for arg in args:
		if arg.begins_with("first="):first=arg.get_slice("=",1).to_int()
		if arg.begins_with("last="):last=arg.get_slice("=",1).to_int()
	assert(first>=1 and last>=first and last<=25)
	var data:=[]
	for i in range(first-1,last):
		await launch_row(i)
		g.set_process(false);g._process(0.);await process_frame
		assert(g.current_id=="m%02d"%(i+1) and not g.sim.finished and not g.sim.failed)
		await RenderingServer.frame_post_draw
		var pic:Image=root.get_texture().get_image();assert(pic.save_png(dir+"/%s.png"%g.current_id)==OK)
		var bounds:Rect2;var count:=0;var reachable_pixels:=0;var size_samples:Array[float]=[]
		for w in g.sim.workers:
			var at:=Vector3(float(w.pos.x),0,float(w.pos.y));var foot:Vector2=g.world.cam.unproject_position(at);var head:Vector2=g.world.cam.unproject_position(at+Vector3.UP*.83)
			size_samples.append(head.distance_to(foot))
			var hit:=false
			for dx in [-4,0,4]:
				for dy in [.25,.5,.75]:
					var pixel:Vector2=foot.lerp(head,dy)+Vector2(dx,0)
					if not Rect2(Vector2.ZERO,root.size).has_point(pixel) or g.hud.blocks_crew_pointer(pixel):continue
					g.world._pick(pixel);var who:int=g.world._pick_miner(pixel,g.world._pick_distance_sq)
					if who>=0 and who==g.sim.workers.find(w):hit=true
			if hit:reachable_pixels+=1
		for c in g.sim.cells:
			if g.sim.fog_enabled and not g.sim.revealed.has(c):continue
			if g.sim.cells[c] not in ["base","floor","rubble","water","lava"]:continue
			var p:Vector2=g.world.cam.unproject_position(Vector3(c.x,0,c.y))
			bounds=Rect2(p,Vector2.ZERO) if count==0 else bounds.expand(p);count+=1
		size_samples.sort()
		var entry={"mission":g.current_id,"window":[root.size.x,root.size.y],"known_floor_centres":count,"span_x":snappedf(bounds.size.x/root.size.x,.001),"span_y":snappedf(bounds.size.y/root.size.y,.001),"crew":g.sim.workers.size(),"crew_hit_by_sparse_sample":reachable_pixels,"worker_0_83_marker_px":snappedf(size_samples[size_samples.size()/2],.1)}
		data.append(entry);print("OPENING ",entry)
		var f:=FileAccess.open(dir+"/actual-openings.json",FileAccess.WRITE);f.store_string(JSON.stringify(data,"  "));f.close()
		key(KEY_ESCAPE);await process_frame
		var home:Button
		for b in g.pause_menu._buttons:
			if b.text=="Главное меню":home=b
		assert(home and home.is_visible_in_tree());input_click(home.get_global_rect().get_center());await process_frame
		assert(g.menu.visible and g.completed==earned);g.set_process(true)
	print("EXPEDITION_OPENINGS_OK ",data.size()," ",root.size," first=",first," last=",last)
	g.queue_free();await process_frame;await process_frame;quit()
