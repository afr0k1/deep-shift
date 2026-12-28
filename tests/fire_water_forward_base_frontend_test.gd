extends "res://tests/m17_m19_standard_camera_routes.gd"
const DOCK:=Vector2i(9,8)
const WATER:=Vector2i(10,10)
const SHORE:=Vector2i(11,10)
const FIELD:=Vector2i(13,10)
const SEAM:=Vector2i(14,10)
const GATE:=Vector2i(10,5)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var args:=OS.get_cmdline_user_args()
	if "fresh" in args:await launch_row(18,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	if "old" in args:
		assert(g.current_id=="m19" and not s.field_stores_enabled() and not g.hud._mode_selectable("tool_store") and s.allowed_modes.is_empty() and not Save.read_slot().state.resource_priority.has("shore_field_store"))
		var stock:=[s.crystals,s.ore,s.structures.duplicate(true)];s.action_at(FIELD,"tool_store");assert(not s.construction_sites.has(FIELD) and stock==[s.crystals,s.ore,s.structures])
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("shore_field_store"));print("M19_SECOND_BASE_HISTORIC_OK genuine previous M19 retained its own rules, stock and underlying unrestricted tool desk");quit();return
	assert(g.current_id=="m19" and s.field_stores_enabled() and s.allowed_modes.is_empty() and not s.finished and s.cells[GATE]=="wall")
	if "fresh" in args:
		point(Vector2i(2,7),KEY_5)
		for p in [Vector2i(7,6),Vector2i(5,5),Vector2i(4,4),Vector2i(7,10)]:
			if s.revealed.has(p):point(p)
		point(DOCK,KEY_B);clock_until("true powered shore-side dock",func():return s.structures.get(DOCK,{}).get("powered",false),40.)
		point(DOCK,KEY_V);clock_until("authentic paid boat opens coastal survey",func():return s.workers.any(func(k):return k.vehicle=="rapid_rider"),65.)
		var id:int=s.workers.find_custom(func(k):return k.vehicle=="rapid_rider");var w:Dictionary=s.workers[id]
		key(KEY_1);g.world.vehicle_pressed.emit(id);g._process(0.);assert(g.hud._rapid_mode_button.is_visible_in_tree() and not g.hud._rapid_mode_button.disabled)
		input_click(g.hud._rapid_mode_button.get_global_rect().get_center());assert(s.rapid_rider_manual(id) and not w.ferry_passenger and s.water_rescued==0)
		g.world.ground_command.emit(WATER);clock_until("actual water crossing",func():return w.state=="rider_manual_move" and w.pos!=Vector2(w.cell),8.)
		key(KEY_F5);assert(Save.read_slot().state.workers[id].rider_manual);print("M19_SECOND_BASE_CROSSING_OK paid boat physically underway with primary gate uncut");quit();return
	var id:int=s.workers.find_custom(func(k):return k.vehicle=="rapid_rider" or k.has("rapid_berth"));assert(id>=0)
	var w:Dictionary=s.workers[id]
	if "rescue_cold" in args:
		assert(w.ferry_passenger and s.water_rescued==0 and s.structures.has(FIELD));clock_until("genuine arrival with passenger at original dock",func():return s.water_rescued==1,50.)
		assert(s.active_worker_count()==7 and s.stranded.is_empty() and not s.finished and s.cells[GATE]=="wall" and w.ferry_home==Vector2i(10,8))
		for gate in [GATE,Vector2i(20,5)]:
			point(gate);clock_until("authentic gate after rescue",func():return s.cells[gate] in ["floor","rubble"],65.)
		await collect(35)
		assert(s.crystals==35 and not s.failed and s.water_rescued==1 and near_end);print("M19_SECOND_BASE_RESCUE_WIN_OK same sailor physically delivered one survivor at original docks, seven crew, both depots, full 35/35");quit();return
	if "land" in args:
		clock_until("arrived at middle shore",func():return w.cell==WATER and w.state=="idle",30.)
		g.world.vehicle_pressed.emit(id);g.world.ground_command.emit(SHORE);g._process(0.);g._update_fog()
		assert(w.vehicle=="" and w.cell==SHORE and w.rapid_berth==WATER and s.revealed.has(FIELD) and s._route(SHORE,s.base,false)==null and s.water_rescued==0)
		await place_field()
		clock_until("only real sailor assembles his forward store",func():return w.state=="building_field_store" and w.progress>.2,40.)
		assert(s.workers.filter(func(k):return k.state=="building_field_store").size()==1 and w.cell==FIELD+s.construction_sites[FIELD].field_store_front)
		key(KEY_F5);assert(Save.read_slot().state.workers[id].rapid_berth==WATER);print("M19_SECOND_BASE_LANDING_OK sailor behind closed gate, paid boat moored, actual field store assembly");quit();return
	if "dig" in args:
		assert(w.rapid_berth==WATER and w.state=="building_field_store")
		clock_until("working isolated base",func():return s.structures.has(FIELD),10.)
		assert(s.structures[FIELD].powered and s.structures[s.base].powered and s._route(w.cell,s.base,false)==null and s.stranded.size()==1)
		point(SEAM);clock_until("far-shore sailor carrying crystal to his own depot",func():return w.get("field_store_receipt")==FIELD and w.cargo=="crystal",70.)
		key(KEY_F5);assert(Save.read_slot().state.workers[id].field_store_receipt==FIELD)
		print("M19_SECOND_BASE_MINING_OK sailor mined and is carrying the first crystal without opening original dry crossing");quit();return
	assert(("win" in args or "rescue" in args) and w.rapid_berth==WATER and w.get("field_store_receipt")==FIELD)
	var stock:int=s.crystals;var delivered:int=s.delivered_crystals;var receipts:Array=[];s.depot_crystal_delivered.connect(func(k):receipts.append(k))
	clock_until("far-side store credits exactly once",func():return receipts.has(FIELD),30.)
	assert(s.crystals==stock+1 and s.delivered_crystals==delivered+1 and receipts==[FIELD] and s._route(w.cell,s.base,false)==null and s.water_rescued==0)
	if "rescue" in args:
		assert(w.vehicle=="" and s.rapid_rider_berth(id)==WATER and w.cell==FIELD+s.structures[FIELD].field_store_front)
		g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(id));g.world.ground_command.emit(SHORE)
		clock_until("sailor returns to his moored craft on foot",func():return w.cell==SHORE and w.state=="idle",35.)
		g.world.miner_pressed.emit(id);g._process(0.);assert(not g.hud._rapid_mode_button.disabled);input_click(g.hud._rapid_mode_button.get_global_rect().get_center());assert(w.vehicle=="rapid_rider" and s.rapid_rider_manual(id))
		input_click(g.hud._rapid_mode_button.get_global_rect().get_center());assert(not s.rapid_rider_manual(id))
		clock_until("same sailor physically picks up optional survivor",func():return w.ferry_passenger,50.)
		assert(s.water_rescued==0 and s.active_worker_count()==6 and s.cells[GATE]=="wall" and not s.finished)
		key(KEY_F5);assert(Save.read_slot().state.workers[id].ferry_passenger)
		print("M19_SECOND_BASE_FERRY_COLD_OK field miner returned to his own empty berth and resumed a real optional rescue; one passenger in flight");quit();return
	# Real late northern paths still work; the boat did not credit an optional rescue.
	for gate in [GATE,Vector2i(20,5)]:
		point(gate);clock_until("actual late dry gate",func():return s.cells[gate] in ["floor","rubble"],65.)
	await collect(35)
	assert(s.crystals==35 and not s.failed and s.water_rescued==0 and near_end);print("M19_SECOND_BASE_AUTHENTIC_WIN_OK isolated deposit then physical late gates, 34 cold Continue and 35 stored; rescue not invented");quit()
func place_field():
	if g.hud._tool_page!="build":
		if g.hud._tool_page!="mine":input_click(g.hud._page_buttons["mine"].get_global_rect().get_center());await process_frame
		input_click(g.hud._page_buttons["build"].get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["tool_store"][0];assert(b.is_visible_in_tree() and not b.disabled);input_click(b.get_global_rect().get_center());await process_frame
	assert(g.mode=="tool_store");g.world.focus_cell(FIELD,8.,-.7);g.world.render(g.sim,0.);cell(FIELD,KEY_NONE);assert(g.sim.construction_sites.has(FIELD),g.sim.message)
