extends "res://tests/m03_northern_cache_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(2,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;assert(g.sim.workers==Save.read_slot().state.workers)
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m03")
	if "fresh" in a:
		await no_auto()
		for p in [Vector2i(3,7),Vector2i(8,3)]:await click_map(p)
		clock_until("two unrelated deliveries",func():return s.crystals==2 and s.delivered_crystals==2,150.)
		await click_map(CACHE);clock_until("real three-crystal cache",func():return s.piles.has(CACHE) and s.workers.all(func(w):return w.state=="idle"),80.)
		assert(s.piles[CACHE]=={"ore":0,"crystal":3} and not s.auto_collect)
		key(KEY_F5);assert(Save.read_slot().state.piles[CACHE].crystal==3)
	if "old" in a:
		assert(not s.resource_priority.has("personal_pick_menu"));assert(click_worker_pixel(1))
		for ctl in g.hud._miner_dock.get_children():
			if ctl is Button and ctl.is_visible_in_tree():assert(ctl.text not in ["Поднять руду","Поднять ЭК"])
		print("M03_PREVIOUS_MINER_CARD_NO_PICK_BUTTONS cache=",s.piles[CACHE]);quit();return
	if "fresh" in a:
		var far:int=ranked().front();await select_person(far)
		assert(key_for("crystal").is_visible_in_tree() and not key_for("crystal").disabled and key_for("ore").disabled)
		if "layouts" in a:await layouts_now();quit();return
		await aim_person("crystal");key(KEY_ESCAPE);g._process(0.);assert(not g.world.truck_load_aim and not g.pause_menu.visible and not s.workers[far].has("personal_pickup"))
		await aim_person("crystal");key(KEY_SPACE);g._process(0.);assert(g.paused and not g.world.truck_load_aim);key(KEY_SPACE);g._process(0.)
		await aim_person("crystal");field_pixel(s.base);assert(g.world.truck_load_aim and s._available_pile(CACHE).crystal==3 and not s.workers[far].has("personal_pickup"))
		field_pixel(CACHE,true);assert(not g.world.truck_load_aim and s.workers[far].pile_kind=="crystal" and key_for("crystal").text=="Отмена")
		clock_until("selected miner between centers on approach",func():return s.workers[far].state=="collecting" and s.workers[far].pos.distance_to(Vector2(s.workers[far].cell))>.18,12.)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers)
		var bad:=slot.duplicate(true);bad.state.resource_priority.personal_pick_menu=0;assert(Save._prepare(bad).is_empty())
		print("M03_CARD_APPROACH_COLD_F5 worker=",far," pos=",s.workers[far].pos," free=",s._available_pile(CACHE).crystal);quit();return
	var far:int=s.workers.find_custom(func(w):return w.get("personal_pickup",false));assert(far>=0)
	var w:Dictionary=s.workers[far]
	clock_until("worker visibly clears nearby colleague for selection",func():return w.pos.distance_to(Vector2(w.cell))>.30,3.)
	var original:Vector2=w.pos;var next:Vector2i=w.path.front()
	await select_person(far);assert(key_for("crystal").text=="Отмена" and not key_for("crystal").disabled and key_for("ore").disabled)
	if "cancel" in a:
		input_click(key_for("crystal").get_global_rect().get_center());g._process(0.)
		assert(w.pos==original and w.state=="direct_move" and w.target==next and w.path==[next] and not w.has("personal_pickup") and s._available_pile(CACHE).crystal==3 and not s.auto_collect)
		clock_until("walking miner stops at the adjoining center",func():return w.state=="idle",8.)
		assert(w.cell==next and s.piles[CACHE].crystal==3 and s.crystals==2);print("M03_PERSONAL_CANCEL_NO_JUMP ",original," -> ",w.pos," all three free");quit();return
	var receipts:Array=[];s.depot_crystal_delivered.connect(func(p):receipts.append(p))
	for i in s.workers.size():
		if i==far:continue
		await select_person(i);await aim_person("crystal");field_pixel(CACHE,true)
		assert(s.workers[i].get("personal_pickup",false))
	assert(s.priority_order.is_empty() and s._available_pile(CACHE).crystal==0 and s.piles[CACHE].crystal==3 and s.crystals==2)
	clock_until("three selected workers deliver the three-cache win",func():return s.finished,110.)
	assert(s.crystals==5 and s.delivered_crystals==5 and receipts.size()==3 and receipts.all(func(at):return at==s.base) and not s.piles.has(CACHE))
	print("M03_CARD_CACHE_THREE_RECEIPTS_WIN t=",s.elapsed_ticks," bank=",s.crystals);quit()
func ranked()->Array:
	var ids:Array=range(g.sim.workers.size());ids.sort_custom(func(i,j):return g.sim.workers[i].cell.distance_squared_to(CACHE)>g.sim.workers[j].cell.distance_squared_to(CACHE))
	return ids
func key_for(kind:String)->Button:return g.hud._personal_pick_keys[kind]
func select_person(i:int):
	key(KEY_1)
	g.world.focus_cell(g.sim.workers[i].cell,7.,-.7);g.world.render(g.sim,0.);assert(click_worker_pixel(i));g._process(0.);await process_frame
func aim_person(kind:String):
	var b:=key_for(kind);assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());g._process(0.);await process_frame
	assert(g.world.truck_load_aim and g._miner_pick_owner==g._selected_miner and b.text=="Отмена")
func field_pixel(c:Vector2i,miss_model:=false):
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(c,7.,yaw);g.world.render(g.sim,0.)
		for x in [-.46,-.31,0.,.31,.46]:
			for z in [-.46,-.31,0.,.31,.46]:
				for y in [.08,.32,.6,.95,1.35]:
					var at:Vector2=g.world.cam.unproject_position(Vector3(c.x+x,y,c.y+z))
					if not root.get_visible_rect().has_point(at) or g.world._is_crew_pointer_blocked(at) or g.world._pick(at)!=c:continue
					if miss_model and g.loose_resources.specimen_at(c,g.world.cam,at)!="":continue
					input_click(at);g._process(0.);return
	assert(false,str(c))
func layouts_now():
	var baseline:=[g.sim.elapsed_ticks,g.sim.piles.duplicate(true),g.sim.workers.duplicate(true)];var count:=0
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=size
		for density in ["compact","auto","large"]:
			g.hud.set_ui_scale(density);await process_frame;g._process(0.)
			var all:Array=[]
			for ctl:Control in g.hud._miner_dock.get_children():
				if ctl is Button and ctl.is_visible_in_tree():
					var rect:=ctl.get_global_rect();assert(g.hud._miner_dock.get_global_rect().grow(.7).encloses(rect) and root.get_visible_rect().grow(.7).encloses(rect) and all.all(func(r):return not r.intersects(rect)),str([size,density,ctl.text,rect]));all.append(rect)
			assert(key_for("crystal").is_visible_in_tree() and not key_for("crystal").disabled);count+=1
	assert(count==18 and baseline==[g.sim.elapsed_ticks,g.sim.piles,g.sim.workers]);print("PERSONAL_PICK_CARD_LAYOUT_OK 18 real selected-worker layouts")
