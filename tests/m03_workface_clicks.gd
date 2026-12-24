extends "res://tests/support/screen_player.gd"
const T:=Vector2i(6,4)
func fail(msg:String):
	push_error("M03_WORKFACE_FAILED "+msg);quit(1)
func go():
	root.size=Vector2i(800,480) if "small" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);g.completed=["m01"];g._show_menu()
	await process_frame;await launch_row(2);g.set_process(false)
	for i in 200:
		g._process(.05)
		if g.sim.rubble_depth.get(T,0)>0:break
	if g.current_id!="m03" or g.sim.rubble_depth.get(T,0)==0:fail("no slide");return
	if not is_equal_approx(g.world.orbit,.45):fail("wrong camera heading");return
	var all:Array=[]
	for i in g.world.miners.size():
		var m:Node3D=g.world.miners[i]
		var cam:Camera3D=g.world.cam
		var c:=cam.unproject_position(m.global_position+Vector3.UP*.38)
		var hits:Array[Vector2]=[]
		for x in range(-22,23,2):
			for y in range(-29,30,2):
				var p:=c+Vector2(x,y)
				if not Rect2(Vector2.ZERO,Vector2(root.size)).has_point(p):continue
				g.world._pick(p)
				if g.world._pick_miner(p,g.world._pick_distance_sq)==i:hits.append(p)
		if hits.is_empty():fail("occluded worker "+str(i));return
		hits.sort_custom(func(a,b):return a.distance_squared_to(c)<b.distance_squared_to(c))
		input_click(hits[0]);await process_frame
		if g._selected_miner!=i:fail("actual click did not select worker "+str(i));return
		all.append(hits.size())
	# The expected hand tool must not be hidden beneath a HUD element either.
	cell(T,KEY_1)
	if not T in g.sim.queued and not g.sim.workers.any(func(w):return w.target==T):fail("no clearance order");return
	clock_until("natural slide cleared",func():return g.sim.cells[T]=="floor",60.)
	print("M03_WORKFACE_OK ",root.size," candidate grid=",all," each actual click selected its miner and fourth click cleared rubble")
	g.queue_free();await process_frame;await process_frame;quit()
