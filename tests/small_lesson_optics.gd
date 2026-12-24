extends "support/screen_player.gd"
# Ordinary launch and geometric observations; no simulation writes.
func go():
	var args=OS.get_cmdline_user_args()
	var id:String=args[0];var dims=args[1].split("x")
	root.size=Vector2i(int(dims[0]),int(dims[1]))
	captures=DisplayServer.get_name()!="headless";g=Game.instantiate();root.add_child(g);await process_frame
	var training: Button
	for n in g.menu._content.get_children():
		if n is Button and n.text=="Обучение":training=n
	assert(training!=null)
	input_click(training.get_global_rect().get_center());await process_frame
	var ix:=0 if id=="t01" else 1
	var row:Button=g.menu._rows[ix];input_click(row.get_global_rect().get_center());await process_frame
	var start:Button=row.get_node(row.focus_neighbor_right);input_click(start.get_global_rect().get_center());await process_frame
	assert(g.current_id==id);g.set_process(false);g._process(0.)
	var w=g.world;var cam:Camera3D=w.cam;var miner:Node3D=w.miners[0];var aim:Vector3=miner.global_position+Vector3.UP*.4
	var mid:Vector2=cam.unproject_position(aim);var toph:=99999;var bot:=-1;var area:=0
	for yi in range(roundi(mid.y)-55,roundi(mid.y)+55):
		for xi in range(roundi(mid.x)-55,roundi(mid.x)+55):
			var p:=Vector2(xi,yi)
			if not Rect2(Vector2.ZERO,Vector2(root.size)).has_point(p) or g.hud.blocks_crew_pointer(p):continue
			w._pick(p)
			if w._pick_miner(p,w._pick_distance_sq)==0:
				toph=mini(toph,yi);bot=maxi(bot,yi);area+=1
	assert(area>0)
	var pairs=[g.sim.move_goal_cell,Vector2i(4,1)] if ix==0 else [g.sim.base,Vector2i(4,2)]
	for cell0 in pairs:
		var c:Vector2i=cell0;var pos:Vector2=screen_cell(c)
		assert(pos.is_finite() and not g.hud.blocks_crew_pointer(pos),"Target hidden by HUD or geometry: "+str(c))
	var player_pos:Vector2=w.cam.unproject_position(aim)
	await shot("lesson-field")
	print("LESSON_OPTICS ",id," size=",root.size," miner_clickable_height=",bot-toph+1," area=",area," center=",player_pos," surveyed=",g.sim.revealed.size())
	g.queue_free();await process_frame;await process_frame;quit()
