extends "res://tests/erode_field_store_frontend_test.gd"
const GATE:=Vector2i(8,7)
const FRESH:=Vector2i(19,5)
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m10" and s.structures.has(FIELD) and not s.recovered_hq)
	if "read" in OS.get_cmdline_user_args():
		var carriers:Array=s.workers.filter(func(w):return w.get("field_store_receipt",Sim.NONE)==FIELD and w.cargo=="crystal");assert(carriers.size()==1)
		var worker:Dictionary=carriers[0];assert(s._route(worker.cell,s.base,false,false,false,true)==null)
		var before:=[s.crystals,s.delivered_crystals];var events:Array=[]
		s.depot_crystal_delivered.connect(func(p):events.append(p))
		clock_until("isolated expedition delivers without route to original",func():return s.crystals>before[0],60.)
		assert([s.crystals,s.delivered_crystals]==[before[0]+1,before[1]+1] and events==[FIELD] and not s.recovered_hq)
		g.world.render(s,.01);assert(not g.world._depot_receipt.needs_frame() and g.world._field_store_receipts.has(FIELD))
		assert(g.world._field_store_receipts[FIELD]._model==g.world.buildings[FIELD].node.get_child(0))
		print("M10_ISLAND_DEPOT_RECEIPT_OK independent forward depot physically accepted crystal; no dry path to original Tool Store, HQ still hidden");quit();return
	clock_until("old ore before independent branch",func():return s.ore==1,30.)
	for i in s.workers.size():
		var w:Dictionary=s.workers[i];clock_until("crew free",func():return w.state=="idle",25.)
		g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(i));var dest:=Vector2i(20+i%2,7+i/2)
		g.world.ground_command.emit(dest);clock_until("walk east "+str(i),func():return w.cell==dest and w.state=="idle",90.)
	assert(s._route(FIELD+ s.structures[FIELD].field_store_front,s.base,false,false,false,true)!=null)
	if s.cells[GATE]=="rubble":
		click_tile(GATE,KEY_1);ready("clear narrow gateway",func():return s.cells[GATE]=="floor",100.)
	await press_store();view_tile(GATE);assert(s.construction_sites.has(GATE))
	clock_until("field crew builds in physical narrow passage",func():return s.structures.has(GATE),95.)
	var door:Vector2i=FIELD+s.structures[FIELD].field_store_front;assert(s._route(door,s.base,false,false,false,true)==null and s.structures[FIELD].powered and s.structures[GATE].powered)
	assert(s.workers.all(func(w):return s._route(w.cell,s.base,false,false,false,true)==null))
	var oldcash:=[s.crystals,s.ore];await press_store();var west:=Vector2i(4,7);assert(s._field_store_ground_error(west).is_empty())
	view_tile(west);assert(not s.construction_sites.has(west) and s.message.contains("проходом") and oldcash==[s.crystals,s.ore])
	click_tile(FRESH,KEY_1)
	clock_until("ore field group takes new crystal without original base path",func():return s.workers.any(func(k):return k.get("field_store_receipt",Sim.NONE)==FIELD and k.cargo=="crystal"),100.)
	key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers.any(func(k):return k.get("field_store_receipt",Sim.NONE)==FIELD) and slot.state.structures.size()>=4)
	var i:int=s.workers.find_custom(func(k):return k.get("field_store_receipt",Sim.NONE)==FIELD)
	for invalid in ["false_store","door","cargo","state"]:
		var x:=slot.duplicate(true);var q:Dictionary=x.state.workers[i]
		match invalid:
			"false_store":q.field_store_receipt=s.hq_cell
			"door":q.path=[s.base]
			"cargo":q.cargo="ore"
			"state":q.state="idle"
		assert(Save._prepare(x).is_empty())
	print("M10_ISLAND_DEPOT_HAUL_OK forward crew completely cut from home by real constructed gate, no phantom worker to build west, independent crystal in transit");quit()
