extends "support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const MEAL:=Vector2i(3,4)
var heard:=0
var near_end:=false

func go():
	root.size=Vector2i(1280,720)
	var args=OS.get_cmdline_user_args()
	captures=DisplayServer.get_name()!="headless" and not args.is_empty() and args[-1].is_absolute_path()
	var id="m17" if "m17" in args else "m19"
	g=Game.instantiate();root.add_child(g);await process_frame
	assert(Campaign.entry(id,g.completed).unlocked);await launch_row(16 if id=="m17" else 18,"fresh" in args)
	assert(g.current_id==id and g.world.view_mode=="top");g.set_process(false);g._process(0.)
	assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
	print("Missions launch initial stock ",g.sim.crystals)
	if id=="m17":await lava()
	else:await water("ferry" in args)
	if not g.sim.finished or g.sim.failed or not near_end or g.sim.crystals!=g.sim.goal:
		push_error("A route returned before verified victory");quit(1);return
	print("FIELD_ROUTES_OK ",id," ",args," renderer=",DisplayServer.get_name()," air=",g.sim.oxygen_remaining," delivered=",g.sim.delivered_crystals)
	quit()

func shot_if(name:String):
	if captures:await shot(name)

func lava():
	assert(g.sim.crystals==2 and g.sim.goal==30 and g.sim.classic_lava_meal())
	for p in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(10,2)]:point(p)
	clock_until("first lava creature at stock ten",func():return g.sim.stock_lava_ambushes[0].triggered,70.)
	assert(g.sim.crystals==10 and g.sim.monsters.size()==1)
	assert(g.hud._auto_button.is_visible_in_tree() and g.sim.auto_collect)
	input_click(g.hud._auto_button.get_global_rect().get_center());assert(not g.sim.auto_collect)
	point(MEAL)
	clock_until("real loose crystal",func():return g.sim.piles.has(MEAL),15.)
	g.sim.creature_audio_event.connect(func(cue,k):if cue=="monster_crunch" and k==MEAL:heard+=1)
	var before:Array=[g.sim.crystals,g.sim.delivered_crystals]
	clock_until("creature picked loose crystal",func():return g.sim.monsters.any(func(m):return m.cell==MEAL and m.has("lava_meal_remaining")),50.)
	assert(heard==0 and not g.sim.piles.has(MEAL))
	await save_and_return()
	assert(g.sim.monsters.any(func(m):return m.cell==MEAL and m.has("lava_meal_remaining")))
	await shot_if("m17-meal")
	clock_until("bite",func():return heard>0,3.)
	assert(heard==1 and before==[g.sim.crystals,g.sim.delivered_crystals])
	input_click(g.hud._auto_button.get_global_rect().get_center());assert(g.sim.auto_collect)
	var north:=Vector2i(13,10);point(north);clock_until("passage",func():return g.sim.cells[north] in ["floor","rubble"],45.)
	await collect(30)
	assert(g.sim.stock_lava_ambushes[1].triggered)
	assert(g.sim.finished and g.sim.crystals==30 and near_end)
	print("M17 observed first meal; saved at pickup, once-only bite on return; both waves, no fence; stock reached 29 then 30. First bite count at resume: 1.")
	await shot_if("m17-victory")

func water(ferry:bool):
	assert(g.sim.stranded.size()==1 and g.sim.goal==35)
	point(Vector2i(2,7),KEY_5)
	for p in [Vector2i(7,6),Vector2i(5,5),Vector2i(4,4),Vector2i(7,10)]:
		if g.sim.revealed.has(p):point(p)
	var dock:=Vector2i(9,8)
	if ferry:
		point(dock,KEY_B)
		clock_until("dock built and powered",func():return g.sim.structures.get(dock,{}).get("powered",false),40.)
		point(dock,KEY_V)
		clock_until("Rapid Rider launched",func():return g.sim.workers.any(func(w):return w.vehicle=="rapid_rider"),60.)
		clock_until("optional sailor rescue",func():return g.sim.water_rescued==1,60.)
		assert(not g.sim.finished and g.sim.stranded.is_empty())
		assert(g.sim.workers.back().belt_level==0 and g.sim.workers.back().tools==["drill"])
		await shot_if("m19-ferry-rescue")
	for c in [Vector2i(10,5),Vector2i(20,5)]:
		point(c);clock_until("northern crossing",func():return g.sim.cells[c] in ["floor","rubble"],45.)
	assert(g.sim.cells[Vector2i(20,11)]=="lava")
	await collect(35)
	assert(g.sim.crystals==35 and g.sim.water_rescued==int(ferry) and g.sim.active_worker_count()==6+int(ferry))
	assert(near_end)
	if "report" in OS.get_cmdline_user_args():await preload("res://tests/support/ferry_report_checks.gd").verify(self,g)
	print("M19 stock 34→35, rescued=",g.sim.water_rescued," crew=",g.sim.active_worker_count()," southern crossing lost, 34 restored through title menu")
	await shot_if("m19-"+("ferry" if ferry else "dry")+"-victory")

func signature()->Array:
	return [g.sim.crystals,g.sim.ore,g.sim.oxygen_remaining,g.sim.elapsed_ticks,g.sim.piles.duplicate(true),g.sim.workers.duplicate(true),g.sim.monsters.duplicate(true),g.sim.water_rescued]
func save_and_return():
	var sig:=signature()
	key(KEY_ESCAPE);assert(g.pause_menu.visible);await process_frame;await process_frame
	input_click(g.pause_menu._save.get_global_rect().get_center());assert(Save.read_slot().state.crystals==sig[0])
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame
	assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center());assert(signature()==sig)
	g.set_process(false)

func collect(goal:int):
	for wave in 140:
		if g.sim.finished or g.sim.failed:break
		var choices:Array=[]
		for c in g.sim.revealed:
			if g.sim.cells[c]=="crystal" and c not in g.sim.queued and g.sim._route(g.sim.base,c,true)!=null:choices.append(c)
		choices.sort_custom(func(a,b):return a.distance_squared_to(g.sim.base)<b.distance_squared_to(g.sim.base))
		for c in choices.slice(0,maxi(0,10-g.sim.queued.size())):point(c)
		for j in 110:
			if g.sim.finished or g.sim.failed:break
			g._process(1./30.);frame+=1
			if not near_end and g.sim.crystals==goal-1:
				assert(not g.sim.finished and not g.hud._victory.visible)
				near_end=true
				if goal==35:
					await save_and_return()
					await shot_if("m19-"+("ferry" if g.sim.water_rescued else "dry")+"-34-restored")
	assert(g.sim.finished and not g.sim.failed)

func point(c:Vector2i,k:=KEY_1):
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
	if screen_cell(c).is_finite():cell(c,k)
	else:print("Occluded ",c)
