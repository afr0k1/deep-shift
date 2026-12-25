extends "support/screen_player.gd"
const Save=preload("res://game/mission_save.gd")
const REMOTE:=Vector2i(15,4)
const NORTH:=Vector2i(13,8)
const SOUTH:=Vector2i(13,12)
var frost:=0
func go():
	root.size=Vector2i(800,480) if "small" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	var args:=OS.get_cmdline_user_args()
	var south:bool="--south" in args
	captures=DisplayServer.get_name()!="headless" and not args.is_empty() and args[-1].is_absolute_path()
	g=Game.instantiate();root.add_child(g);await process_frame
	assert(Campaign.entry("m16",g.completed).unlocked);await launch_row(15)
	g.set_process(false);g._process(0.)
	assert(g.current_id=="m16" and g.world._frozen_geology and g.speed==1. and g.sim.oxygen_remaining<0 and g.sim.crystals==7 and g.sim.food_enabled and g.sim.battery_mode)
	assert(g.sim.workers.all(func(w):return w.belt_level==0 and w.tools==["drill"]))
	g.world.miner_footfall.connect(func(_where,kind):if kind=="frost":frost+=1)
	var gate:=SOUTH if south else NORTH
	var other:=NORTH if south else SOUTH
	point(REMOTE)
	clock_until("isolated crew actually mines",func():return g.sim.piles.has(REMOTE),40.)
	assert(g.sim.delivered_crystals==0 and g.sim._route(REMOTE,g.sim.base,false)==null)
	cell(REMOTE,KEY_G)
	assert(g.sim.message.contains("проход к складу") and g.sim.priority_order.has(REMOTE))
	g._process(0.)
	assert(g.hud._status.text.contains("проход к складу"))
	await shot("m16-east-ice")
	if "--photo" in args:
		assert(g.hud.can_focus_crystal())
		input_click(g.hud._crystal_contact.get_global_rect().get_center());g._process(0.)
		await shot("m16-east-crew-close")
		print("M16_FIELD_PHOTO_OK");quit();return
	point(gate)
	clock_until("first remote cargo received",func():return g.sim.delivered_crystals>=1,65.)
	assert(g.sim.cells[other]=="wall" and g.sim._route(REMOTE,g.sim.base,false)!=null)
	var saved:=false
	for wave in 140:
		if g.sim.finished:break
		var choices:Array=[]
		for c in g.sim.revealed:
			if g.sim.cells[c]=="crystal" and c not in g.sim.queued and g.sim._route(g.sim.base,c,true)!=null:choices.append(c)
		choices.sort_custom(func(a,b):return a.distance_squared_to(g.sim.base)<b.distance_squared_to(g.sim.base))
		for c in choices.slice(0,maxi(0,7-g.sim.queued.size())):point(c)
		for j in 120:
			if g.sim.finished:break
			g._process(1./30.);frame+=1
			if not saved and g.sim.crystals==24:
				assert(not g.hud._victory.visible)
				var snap=[g.sim.elapsed_ticks,g.sim.crystals,g.sim.delivered_crystals,g.sim.workers.duplicate(true)]
				if "--manual" in args:
					var here:=Vector2(root.size)*.50
					for b in [true,false]:
						var e:=InputEventMouseButton.new();e.position=here;e.button_index=MOUSE_BUTTON_WHEEL_DOWN;e.pressed=b;root.push_input(e,true)
				var manual:float=g.world.manual_top_zoom()
				if "--manual" in args:assert(manual>0.)
				key(KEY_F5);key(KEY_ESCAPE);await process_frame;assert(g.pause_menu.visible)
				for b in g.pause_menu._buttons:
					if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
				await process_frame;assert(g.menu.visible);input_click(g.menu._continue_button.get_global_rect().get_center())
				assert(g.current_id=="m16" and g.world._frozen_geology and snap==[g.sim.elapsed_ticks,g.sim.crystals,g.sim.delivered_crystals,g.sim.workers])
				assert(is_equal_approx(g.world.manual_top_zoom(),manual))
				print("M16_RESTORED manual=",manual);g.set_process(false);saved=true
	assert(saved and g.sim.finished and not g.sim.failed and g.sim.crystals==25 and g.sim.delivered_crystals==18 and g.sim.cells[other]=="wall" and frost>0)
	print("M16_INPUT_OK south=",south," ice_contacts=",frost," remaining=",g.sim.crystals," delivered=",g.sim.delivered_crystals," time=",frame/30.," display=",DisplayServer.get_name());quit()
func point(c:Vector2i):
	var box:=Rect2(Vector2(root.size)*Vector2(.258,.167),Vector2(root.size)*Vector2(.445,.50))
	for i in 95:
		var usable:=screen_cell(c)
		if usable.is_finite() and not g.hud.blocks_crew_pointer(usable):break
		var p=g.world.cam.unproject_position(Vector3(c.x,.5,c.y))
		if box.has_point(p):break
		if p.x<box.position.x:key(KEY_LEFT)
		elif p.x>box.end.x:key(KEY_RIGHT)
		elif p.y<box.position.y:key(KEY_UP)
		else:key(KEY_DOWN)
		g.world.render(g.sim,0.)
	for rotation in 12:
		if screen_cell(c).is_finite():break
		key(KEY_Q);g.world.render(g.sim,0.)
	if screen_cell(c).is_finite():cell(c,KEY_1)
	else: print("OCCLUDED this pass ",c)
