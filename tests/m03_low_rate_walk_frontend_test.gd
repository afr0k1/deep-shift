extends "res://tests/m24_empty_large_cutter.gd"
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame
	await launch_row(2);g.set_process(false);g._process(0.)
	if not check(g.current_id=="m03" and g.sim.workers.size()==3,"real authored M03"):return
	# Ordinary selected miner from the western workface to a surveyed
	# corridor, avoiding any modification of map or worker positions.
	var i:=0
	var end:=Vector2i(4,7)
	var from:Vector2=g.sim.workers[i].pos
	var route=g.sim._route(g.sim.workers[i].cell,end,false)
	if not check(route!=null and route.size()>=4,"real accessible route"):return
	key(KEY_1);g.world.miner_pressed.emit(i);g.world.ground_command.emit(end)
	if not check(g.sim.workers[i].state=="direct_move","real movement order"):return
	var faster:Button=g.hud._flight_buttons.back()
	for k in 3:input_click(faster.get_global_rect().get_center());await process_frame
	if not check(g.speed==2.0,"actual speed control"):return
	var feet:Array=[]
	g.world.miner_footfall.connect(func(c,kind):feet.append([c,kind]))
	var large:=0;var total:=0.;var max_delta:=0.
	for frame in 100:
		var old:Vector2=g.sim.workers[i].pos
		g._process(.50)
		var d:float=g.sim.workers[i].pos.distance_to(old)
		total+=d;max_delta=maxf(max_delta,d)
		if d>=.55:large+=1
		var n:=feet.size()
		g.world.render(g.sim,0.)
		assert(feet.size()==n)
		if large==3 and not "baseline" in args and g.sim.workers[i].state!="idle":
			var pos:Vector2=g.sim.workers[i].pos
			key(KEY_ESCAPE);await process_frame
			assert(g.pause_menu.visible)
			for k in 6:g._process(.20)
			assert(g.sim.workers[i].pos==pos and feet.size()==n)
			input_click(g.pause_menu._save.get_global_rect().get_center());await process_frame
			for b in g.pause_menu._buttons:
				if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
			await process_frame
			assert(g.menu.visible)
			input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false)
			assert(g.current_id=="m03" and g.sim.workers[i].pos==pos and feet.size()==n)
			faster=g.hud._flight_buttons.back()
			for k in 3:input_click(faster.get_global_rect().get_center());await process_frame
			assert(g.speed==2.0)
			print("M03_FOOT_LOW_RATE_PAUSE_CONTINUE_OK no stale heel event")
		if g.sim.workers[i].state=="idle":break
	if not check(g.sim.workers[i].cell==end and large>=3,"actual 2Hz 2x route and large travel "+str(large)):return
	print("M03_FOOT_LOW_RATE ",from,"->",end," total chord=",total," large=",large," max=",max_delta," heel events=",feet.size()," contacts=",feet)
	if "baseline" in args:
		assert(feet.size()<8)
		print("M03_FOOT_LOW_RATE_BASELINE")
	else:
		assert(feet.size()>=int(total*10.2/PI)-2)
		print("M03_FOOT_LOW_RATE_REAL_OK")
	quit()
