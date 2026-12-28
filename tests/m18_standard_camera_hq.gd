extends "support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const GAP=Vector2i(2,8)
const AIR=Vector2i(1,6)
var stopped_air:float
var cargo_seen:=false
var resumed:=false
func signature()->Array:
	return [g.sim.crystals,g.sim.delivered_crystals,g.sim.elapsed_ticks,g.sim.oxygen_remaining,g.sim.workers.duplicate(true),g.sim.cells.duplicate(true),g.sim.roads.duplicate(true),g.sim.structures.duplicate(true),g.sim.monsters.duplicate(true)]
func go():
	root.size=Vector2i(1280,720)
	captures=DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().is_empty() and OS.get_cmdline_user_args()[-1].is_absolute_path()
	g=Game.instantiate();root.add_child(g);await process_frame
	assert(Campaign.entry("m18",g.completed).unlocked);await launch_row(17,"fresh" in OS.get_cmdline_user_args())
	assert(g.current_id=="m18" and g.world.view_mode=="top");g.set_process(false);g._process(0.)
	assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
	assert(not g.sim.structures[AIR].powered and g.sim.rubble_depth.get(GAP,0)==2 and g.sim.crystals==2)
	assert(g.hud._objective.text.contains("Расчистите") and g.hud._objective.text.contains("2/35"))
	assert(g._visible_field_goal()==GAP)
	var first:=signature()
	key(KEY_F9);g.world.render(g.sim,0.)
	assert(first==signature() and g.sim.queued.is_empty())
	await shot("m18-before-repair")
	point(GAP)
	clock_until("actual depot shovel trip before clearing",func():return g.sim.workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="shovel"),15.)
	assert(g.sim.rubble_depth[GAP]==2 and not g.sim.structures[AIR].powered)
	clock_until("two layers of rubble cleared",func():return g.sim.cells[GAP]=="floor",40.)
	assert(g.sim.workers.filter(func(w):return w.tools.has("shovel")).size()==1)
	assert(not g.sim.structures[AIR].powered and g.sim.oxygen_remaining<125.)
	assert(g.hud._objective.text.contains("энергопуть"))
	cell(GAP,KEY_2)
	clock_until("existing three-building HQ repaired",func():return g.sim.roads.get(GAP,false) and g.sim.structures[AIR].powered,25.)
	g._process(0.)
	assert(not g.hud._objective.text.contains("Расчистите") and g.hud._objective.text.contains("2/35"))
	stopped_air=g.sim.oxygen_remaining
	assert(g._visible_field_goal()==g.sim.NONE)
	await shot("m18-restored-network")
	var fence := not OS.get_cmdline_user_args().has("--no-fence")
	if fence:
		cell(Vector2i(2,9),KEY_F)
		assert(g.sim.structures.get(Vector2i(2,9),{}).get("kind","")=="energy_fence")
	point(Vector2i(5,8))
	clock_until("southern lava and northern slide",func():return g.sim.cells[Vector2i(5,10)]=="lava" and g.sim.cells[Vector2i(9,7)]=="rubble",40.)
	for gate in [Vector2i(10,7),Vector2i(21,12)]:
		point(gate)
		clock_until("visible gate "+str(gate),func():return g.sim.cells[gate]=="floor" or g.sim.cells[gate]=="rubble",55.)
	assert(is_equal_approx(g.sim.oxygen_remaining,stopped_air))
	for wave in 155:
		if wave%10==0:print("WAVE ",wave," stock=",g.sim.crystals," delivered=",g.sim.delivered_crystals," queued=",g.sim.queued.size())
		if g.sim.finished or g.sim.failed:break
		var choices:Array=[]
		for c in g.sim.revealed:
			if g.sim.cells[c]=="crystal" and c not in g.sim.queued and g.sim._route(g.sim.base,c,true)!=null:choices.append(c)
		choices.sort_custom(func(a,b):return a.distance_squared_to(g.sim.base)<b.distance_squared_to(g.sim.base))
		for c in choices.slice(0,maxi(0,12-g.sim.queued.size())):point(c)
		for step in 90:
			if g.sim.finished or g.sim.failed:break
			g._process(1./30.);frame+=1
			cargo_seen=cargo_seen or g.sim.workers.any(func(worker):return worker.state=="hauling" and worker.get("cargo","")=="crystal")
			if not resumed and g.sim.crystals==34:
				assert(not g.sim.finished and not g.hud._victory.visible)
				var snap:=signature()
				key(KEY_ESCAPE);assert(g.pause_menu.visible);await process_frame;await process_frame
				input_click(g.pause_menu._save.get_global_rect().get_center())
				assert(Save.read_slot().state.crystals==34)
				print("M18 saved 34, oxygen=",g.sim.oxygen_remaining," air-powered=",g.sim.structures[AIR].powered)
				for b in g.pause_menu._buttons:
					if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
				await process_frame
				assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center())
				assert(g.current_id=="m18" and snap==signature());resumed=true
				await shot("m18-resumed-34")
	print("M18 OUTCOME stored=",g.sim.crystals," delivered=",g.sim.delivered_crystals," air=",g.sim.oxygen_remaining," resumed=",resumed," render=",DisplayServer.get_name())
	assert(resumed and g.sim.finished and not g.sim.failed and g.sim.crystals==35 and g.sim.delivered_crystals>=33 and cargo_seen and g.sim.structures[AIR].powered)
	await shot("m18-complete")
	print("M18_HQ_SCREEN_ROUTE_OK");quit()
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
