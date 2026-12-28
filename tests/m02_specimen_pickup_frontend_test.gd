extends "res://tests/m24_specimen_pickup_frontend_test.gd"
const POOL:=Campaign.PATH_TO_POWER_RESERVE
const GATE:=Campaign.PATH_TO_POWER_GATE
const PAD:=Vector2i(1,3)
const ROAD:=Vector2i(1,4)
func choose(i:int,kind:String):
	g.world.focus_cell(g.sim.workers[i].cell,7.,-.7);g.world.render(g.sim,0.);assert(select_worker(i));g._process(0.)
	var p:=point_piece(kind,POOL);assert(g.loose_resources.specimen_at(POOL,g.world.cam,p)==kind)
	input_click(p);g._process(0.);assert(g.sim.workers[i].get("personal_pickup",false) and g.sim.workers[i].pile_kind==kind)
func nearby(mode:String,prefer:Vector2i)->Vector2i:
	var sites:Array=g.sim.cells.keys();sites.sort_custom(func(a,b):return a.distance_squared_to(prefer)<b.distance_squared_to(prefer))
	for c:Vector2i in sites:
		if g.sim.single_cell_placement_preview(c,mode).get("role","")=="valid":return c
	return Vector2i(-1,-1)
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(1,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m02")
	if "fresh" in a:
		assert(s.auto_collect and s.resource_priority.has("specimen_pickup") and not s.revealed.has(POOL))
		assert(not g.loose_resources._nodes.has(POOL) and g.loose_resources.specimen_at(POOL,g.world.cam,Vector2.ZERO)=="")
		input_click(g.hud._auto_button.get_global_rect().get_center());await site(GATE,KEY_1)
		clock_until("normal breach reveals the mixed reserve",func():return s.revealed.has(POOL) and s.workers.all(func(w):return w.state=="idle"),135.)
		assert(s.piles[POOL].ore==12 and s.piles[POOL].crystal==2 and s.ore==30 and s.crystals==0)
		await choose(0,"ore");await choose(1,"crystal");await choose(2,"crystal")
		assert(s._available_pile(POOL).ore==11 and s._available_pile(POOL).crystal==0 and s.priority_order.is_empty() and not s.auto_collect)
		for j in 10:g._process(1./30.)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M02_MIXED_RESERVE_ORDERS_F5 ",s.piles[POOL]," stock=",[s.ore,s.crystals]);quit();return
	assert(s.workers[0].pile_kind=="ore" and s.workers[1].pile_kind=="crystal" and s.workers[2].pile_kind=="crystal" and s.crystals==0)
	clock_until("cold exact one ore and two crystals at depot",func():return s.ore==31 and s.crystals==2 and s.workers.all(func(w):return w.state=="idle"),160.)
	assert(s.piles[POOL].ore==11 and s.piles[POOL].crystal==0 and s.delivered_crystals==2 and not s.auto_collect)
	await site(Vector2i(4,3),KEY_G)
	clock_until("spare home ore physically collected",func():return s.ore==39 and s.workers.all(func(w):return w.state=="idle"),165.)
	await site(s.base,KEY_7);assert(s.structures[s.base].level==2)
	await site(ROAD,KEY_2);clock_until("first connected energy path",func():return s.roads.get(ROAD,false),130.)
	await site(PAD,KEY_4);clock_until("teleport pad completed",func():return s.structures.has(PAD),165.)
	await site(PAD,KEY_7);assert(s.structures[PAD].level==2)
	var second:=nearby("road",Vector2i(2,5));assert(second!=Vector2i(-1,-1))
	await site(second,KEY_2);clock_until("second connected path",func():return s.roads.get(second,false),130.)
	var plant:=nearby("power_station",Vector2i(2,6));assert(plant!=Vector2i(-1,-1))
	await site(plant,KEY_3);assert(s.construction_sites.has(plant) and s.crystals==0 and not s.finished)
	clock_until("both personally selected crystals enter paid generator; actual victory",func():return s.finished and s.structures.get(plant,{}).get("powered",false),240.)
	assert(s.delivered_crystals==2 and s.piles[POOL].ore==11 and s.crystals==0)
	print("M02_TWO_SELECTED_CRYSTALS_POWER_REAL_WIN plant=",plant," stock=",s.crystals," delivered=",s.delivered_crystals," reserve=",s.piles[POOL]," tick=",s.elapsed_ticks);quit()
