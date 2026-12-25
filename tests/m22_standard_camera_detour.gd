extends "support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const Lake=preload("res://missions/lake_of_fire.gd")
var resumed:=false
func signature()->Array:
	return [g.sim.crystals,g.sim.delivered_crystals,g.sim.elapsed_ticks,g.sim.oxygen_remaining,g.sim.workers.duplicate(true),g.sim.cells.duplicate(true)]
func go():
	root.size=Vector2i(800,480) if "small" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty() and OS.get_cmdline_user_args()[-1].is_absolute_path()
	g=Game.instantiate();root.add_child(g);await process_frame
	assert(Campaign.entry("m22",g.completed).unlocked);await launch_row(21)
	assert(g.current_id=="m22" and g.world.view_mode=="top");g.set_process(false);g._process(0.)
	assert(g.sim.base==Lake.STORE and g._visible_field_goal()==g.sim.NONE)
	assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
	var early:bool="scout" in OS.get_cmdline_user_args()
	var initial_reveal:int=g.sim.revealed.size()
	var initial_workers=g.sim.workers.duplicate(true)
	await shot("m22-initial")
	for i in 6:
		var w:Dictionary=g.sim.workers[i];var ground:=Vector3(float(w.pos.x),0,float(w.pos.y));var foot:Vector2=g.world.cam.unproject_position(ground);var head:Vector2=g.world.cam.unproject_position(ground+Vector3.UP*.83)
		var aim:=foot.lerp(head,.55).round()
		input_click(aim)
		print("TORSO target=",i," actual=",g.world.selected_miner," ",aim)
		assert(g.world.selected_miner==i)
	assert(g.sim.workers==initial_workers and g.sim.revealed.size()==initial_reveal)
	await shot("m22-all-six-selectable")
	cell(Vector2i(6,7),KEY_1);assert(g.sim.queued.has(Vector2i(6,7)))
	cell(Vector2i(6,7),KEY_1);assert(not g.sim.queued.has(Vector2i(6,7)))
	if early:
		select_worker(0)
		var dest:=Vector2i(12,11);var p:=screen_cell(dest)
		assert(p.is_finite() and not g.hud.blocks_crew_pointer(p))
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=p;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
		clock_until("walked across southern bridge",func():return g.sim.workers[0].cell==dest,8.5)
		assert(g.sim.workers[0].cell==dest and g.sim.cells[Lake.NORTH[0]]=="wall")
		await shot("m22-real-south-crossing")
	clock_until("southern crossing submerged",func():return g.sim.cells[Lake.SOUTH[0]]=="lava",16.)
	assert(g._visible_field_goal()==Lake.NORTH[0] and g.hud._objective.text.contains("Юг затоплен"))
	for gate in Lake.NORTH:
		assert(g._visible_field_goal()==gate)
		assert(g.hud._objective.text.contains("ближний" if gate==Lake.NORTH[0] else "дальний"))
		var before:=signature()
		key(KEY_F9)
		assert(before==signature() and g.sim.queued.is_empty())
		g.world.render(g.sim,0.)
		await shot("m22-north-"+str(gate.x))
		point(gate)
		clock_until("gate drilled "+str(gate),func():return g.sim.cells[gate] in ["floor","rubble"],45.)
	assert(g._visible_field_goal()==g.sim.NONE)
	for wave in 155:
		if g.sim.finished or g.sim.failed:break
		var choices:Array=[]
		for c in g.sim.revealed:
			if g.sim.cells[c]=="crystal" and c not in g.sim.queued and g.sim._route(g.sim.base,c,true)!=null:choices.append(c)
		choices.sort_custom(func(a,b):return a.distance_squared_to(g.sim.base)<b.distance_squared_to(g.sim.base))
		for c in choices.slice(0,maxi(0,12-g.sim.queued.size())):point(c)
		for step in 90:
			if g.sim.finished or g.sim.failed:break
			g._process(1./30.);frame+=1
			if not resumed and g.sim.crystals==39:
				assert(not g.sim.finished and not g.hud._victory.visible)
				wheel(MOUSE_BUTTON_WHEEL_DOWN);wheel(MOUSE_BUTTON_WHEEL_DOWN)
				var manual:float=g.world.manual_top_zoom()
				assert(manual>0.)
				var snap:=signature()
				key(KEY_ESCAPE);assert(g.pause_menu.visible);await process_frame;await process_frame
				input_click(g.pause_menu._save.get_global_rect().get_center())
				assert(Save.read_slot().state.crystals==39)
				for b in g.pause_menu._buttons:
					if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
				await process_frame
				assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center())
				assert(g.current_id=="m22" and snap==signature() and is_equal_approx(manual,g.world.manual_top_zoom()));resumed=true
				await shot("m22-resumed-39")
	print("M22 OUTCOME stored=",g.sim.crystals," delivered=",g.sim.delivered_crystals," air=",g.sim.oxygen_remaining," resumed=",resumed," render=",DisplayServer.get_name())
	assert(resumed and g.sim.finished and not g.sim.failed and g.sim.crystals==40 and g.sim.delivered_crystals==37)
	await shot("m22-complete")
	print("M22_SCREEN_EVENT_ROUTE_OK");quit()
func point(c:Vector2i):
	for i in 95:
		var p=g.world.cam.unproject_position(Vector3(c.x,.5,c.y))
		var center:=Rect2(Vector2(root.size)*Vector2(.33,.22),Vector2(root.size)*Vector2(.37,.40))
		if center.has_point(p):break
		if p.x<center.position.x:key(KEY_LEFT)
		elif p.x>center.end.x:key(KEY_RIGHT)
		elif p.y<center.position.y:key(KEY_UP)
		else:key(KEY_DOWN)
		g.world.render(g.sim,0.)
	for rotation in 12:
		if screen_cell(c).is_finite():break
		key(KEY_Q);g.world.render(g.sim,0.)
	if screen_cell(c).is_finite():cell(c,KEY_1)
	else: print("OCCLUDED this pass ",c)

func select_worker(i:int):
	var w:Dictionary=g.sim.workers[i];var ground:=Vector3(float(w.pos.x),0,float(w.pos.y));var foot:Vector2=g.world.cam.unproject_position(ground);var head:Vector2=g.world.cam.unproject_position(ground+Vector3.UP*.83)
	var aim:=Vector2.INF
	for frac in [.6,.4,.8,.2,.05,.95]:
		for dx in [0,-1,1,-2,2,-3,3,-4,4,-5,5,-6,6]:
			var p:=foot.lerp(head,frac)+Vector2(dx,0)
			if not Rect2(Vector2.ZERO,root.size).has_point(p) or g.hud.blocks_crew_pointer(p):continue
			g.world._pick(p)
			if g.world._pick_miner(p,g.world._pick_distance_sq)==i:aim=p;break
		if aim.is_finite():break
	assert(aim.is_finite(),"unpickable worker %d" % i)
	if g.world.selected_miner!=i:input_click(aim)
	print("WORKER_CLICK ",i," ",aim," selected ",g.world.selected_miner)
func wheel(id:MouseButton):
	for pressed in [true,false]:
		var e:=InputEventMouseButton.new();e.position=Vector2(root.size)*.50;e.button_index=id;e.pressed=pressed;root.push_input(e,true)
