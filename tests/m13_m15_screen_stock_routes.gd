extends "support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
var resumed:=false
var observed_rubble:=false
var monsters:Dictionary={}
var first_rock_movement:=-1.
func go():
	root.size=Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	var ice:bool=args.has("ice") or args.has("air-loss")
	var loss:bool=args.has("air-loss")
	var mission:="m15" if ice else "m13"
	captures=DisplayServer.get_name()!="headless" and not args.is_empty() and args[-1].is_absolute_path()
	g=Game.instantiate();root.add_child(g);await process_frame
	if args.has("five"):
		assert(ice and not loss and not g.menu._continue_button.disabled)
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	else:
		assert(Campaign.entry(mission,g.completed).unlocked);await launch_row(14 if ice else 12)
	assert(g.current_id==mission and g.world.view_mode=="top");g.set_process(false);g._process(0.)
	if args.has("five"):
		assert(g.sim.active_worker_count()==5 and g.sim.structures.get(Vector2i(2,6),{}).get("powered",false) and is_equal_approx(g.sim.oxygen_rate(),5./3.))
	else:assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
	print("START ",mission," crew=",g.sim.active_worker_count()," stock=",g.sim.crystals," air=",g.sim.oxygen_remaining)
	if ice and not loss and not args.has("five"):
		cell(Vector2i(2,7),KEY_3)
		cell(Vector2i(2,6),KEY_5)
		assert(g.sim.structures.get(Vector2i(2,6),{}).get("powered",false))
	if not ice:
		# Five starting crew; no fence, population growth, stations or forced enemies.
		point(Vector2i(10,7))
		clock_until("middle gate",func():return g.sim.cells[Vector2i(10,7)] in ["floor","rubble"],38.)
		cell(Vector2i(19,5),KEY_9)
		clock_until("east gate",func():return g.sim.cells[Vector2i(19,5)] in ["floor","rubble"],45.)
	else:
		point(Vector2i(17,4))
		clock_until("eastern passage",func():return g.sim.cells[Vector2i(17,4)] in ["floor","rubble"],45.)
	for wave in 160:
		if g.sim.finished or g.sim.failed:break
		var choices:Array=[]
		for c in g.sim.revealed:
			if g.sim.cells[c]=="crystal" and c not in g.sim.queued and g.sim._route(g.sim.base,c,true)!=null:
				choices.append(c)
		choices.sort_custom(func(a,b):return a.distance_squared_to(g.sim.base)<b.distance_squared_to(g.sim.base))
		for c in choices.slice(0,maxi(0,8-g.sim.queued.size())):
			point(c)
		for step in 90:
			if g.sim.finished or g.sim.failed:break
			g._process(1./30.);frame+=1
			for m in g.sim.monsters:
				monsters[str(m.kind)+":"+str(m.state)]=true
				if m.state=="roaming" and m.cell!=m.den and first_rock_movement<0:first_rock_movement=frame/30.
			if ice and not observed_rubble and g.sim.cells.get(Vector2i(9,7))=="rubble":
				observed_rubble=true
				assert(g.hud._objective.text.contains("/25") and g.hud._objective.text.contains("Завал замедляет"))
				await shot(mission+"-rubble")
				if args.has("inspect"):
					assert(g.hud.can_use_landslide_impact())
					var time_before:int=g.sim.elapsed_ticks
					input_click(g.hud._landslide_impact.get_global_rect().get_center());g._process(0.)
					assert(g.sim.elapsed_ticks==time_before and g.hud._objective.text.contains("/25"))
					await shot("m15-inspect-rubble")
					print("ICE_SPY_SURVEYED_RUBBLE_INSPECTED");quit();return
			if not resumed and g.sim.crystals==g.sim.goal-1:
				assert(not g.sim.finished and not g.hud._victory.visible)
				var snap=[g.sim.elapsed_ticks,g.sim.crystals,g.sim.delivered_crystals,g.sim.oxygen_remaining,g.sim.workers.duplicate(true),g.sim.cells.duplicate(true)]
				key(KEY_ESCAPE);assert(g.pause_menu.visible);await process_frame;await process_frame
				input_click(g.pause_menu._save.get_global_rect().get_center())
				assert(Save.read_slot().state.crystals==g.sim.goal-1)
				for b in g.pause_menu._buttons:
					if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
				await process_frame
				assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center())
				assert(g.current_id==mission and snap==[g.sim.elapsed_ticks,g.sim.crystals,g.sim.delivered_crystals,g.sim.oxygen_remaining,g.sim.workers,g.sim.cells]);resumed=true
				await shot(mission+"-last-unit")
	print("OUTCOME ",mission," lossMode=",loss," stock=",g.sim.crystals," delivered=",g.sim.delivered_crystals," air=",g.sim.oxygen_remaining," resumed=",resumed," crew=",g.sim.active_worker_count()," rubble=",observed_rubble," rock roamed=",first_rock_movement," monsters=",monsters," time=",frame/30.," finished=",g.sim.finished," failed=",g.sim.failed)
	assert((g.sim.failed and not g.sim.finished and g.sim.oxygen_remaining==0. and g.sim.crystals<g.sim.goal if loss else g.sim.finished and resumed and g.sim.crystals==g.sim.goal) and (not ice or observed_rubble))
	await shot(mission+("-loss" if loss else "-win"))
	print("ROUTE_OK ",mission);quit()
func point(c:Vector2i):
	for i in 95:
		var p=g.world.cam.unproject_position(Vector3(c.x,.5,c.y))
		if Rect2(330,120,570,360).has_point(p):break
		if p.x<330:key(KEY_LEFT)
		elif p.x>900:key(KEY_RIGHT)
		elif p.y<120:key(KEY_UP)
		else:key(KEY_DOWN)
		g.world.render(g.sim,0.)
	for rotation in 12:
		if screen_cell(c).is_finite():break
		key(KEY_Q);g.world.render(g.sim,0.)
	if screen_cell(c).is_finite():cell(c,KEY_1)
	else: print("OCCLUDED this pass ",c)
