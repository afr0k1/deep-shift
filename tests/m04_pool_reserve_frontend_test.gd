extends "res://tests/emergency_field_supply_frontend_test.gd"

const GATE:=Vector2i(7,4)
const POOL:=[Vector2i(10,4),Vector2i(11,4),Vector2i(10,5),Vector2i(11,5)]
const EAST:=[Vector2i(8,3),Vector2i(9,3),Vector2i(8,5)]
func checked_brief(old:bool):
	key(KEY_F4);var note:String=g.pause_menu._brief_text.text
	assert(note.contains("Стартовых материалов хватает") and note.contains("водоём")==not old);key(KEY_F4)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(3,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m04" and not s.finished and s.oxygen_capacity==85. and s.active_worker_count()==2)
	var old:bool="old" in a;checked_brief(old)
	if "fastbank" in a:
		var receipts:Array=[];var listen:=func(c,p):
			if c in ["deposit_crystal","store_crystal_seat"]:receipts.append([p,s.crystals,s.delivered_crystals])
		s.resource_handled.connect(listen)
		aim(GATE,KEY_1)
		aim(Station,KEY_3)
		clock_until("first opening while normal collection remains enabled",func():return s.cells[GATE] in ["rubble","floor"],35.)
		for p in EAST:aim(p,KEY_1)
		var wait_for:int=3 if "late" in a else 2
		clock_until("start air construction after the chosen number of real deliveries",func():return s.delivered_crystals==wait_for and (wait_for==3 or s.workers.any(func(w):return w.state=="hauling" and w.cargo=="crystal" and w.pos.distance_to(Vector2(s.base))<=2.2)),112.)
		assert(receipts.size()==wait_for and receipts.all(func(r):return r[0]==s.base) and s.structures.get(Station,{}).get("powered",false))
		assert(s.crystals==wait_for+1 and not s.finished and s.ore==3);aim(Support if "late" in a else Vector2i(2,2),KEY_5);clock_until("finish build or exhaust genuine finite air",func():return s.finished or s.failed,65.)
		s.resource_handled.disconnect(listen)
		if "late" in a:
			assert(s.failed and not s.finished and s.delivered_crystals==3 and site().delivered==2 and s.oxygen_remaining==0.)
			print("M04_WAITING_FOR_THIRD_RECEIPT_LOSS two parts placed before air ran out at ",s.elapsed_ticks);quit();return
		assert(s.finished and not s.failed and receipts.size()==3 and s.delivered_crystals==3 and s.crystals==3 and s.oxygen_remaining>0.,str([s.oxygen_remaining,s.construction_sites,s.delivered_crystals]))
		print("M04_EFFICIENT_THREE_REAL_BANK_WIN air=",s.oxygen_remaining," t=",s.elapsed_ticks," receipts=",receipts);quit();return
	if "efficient" in a:
		await stop_automatic_collection()
		aim(Station,KEY_3);aim(GATE,KEY_1);aim(Ore,KEY_1)
		clock_until("work toward real western generator, independent ore and eastern opening",func():return s.structures.get(Station,{}).get("powered",false) and s.cells[GATE] in ["floor","rubble"] and loose(Ore).x==1,65.)
		assert(s.crystals==1 and s.ore==3 and s.revealed.has(EAST[0]) and not s.finished)
		aim(Pad,KEY_4);assert(s.construction_sites.has(Pad) and s.ore==1 and s.crystals==0)
		aim(EAST[0],KEY_1)
		clock_until("eastern crew gets one actual shore crystal, pad construction is independently funded",func():return loose(EAST[0]).y==1,35.)
		assert(s.oxygen_remaining>0. and s.crystals==0 and s.delivered_crystals==0)
		aim(Support,KEY_5);var bill:Dictionary=site().field_bill;assert(bill.bank==Vector2i(1,0) and bill.ground=={Ore:Vector2i(1,0),EAST[0]:Vector2i(0,1)})
		clock_until("shore crystal physically en route straight to emergency air site",func():return s.workers.any(func(w):return w.supply_site==Support and w.state=="supply_deliver" and w.cargo=="crystal"),55.)
		assert(s.crystals==0 and s.delivered_crystals==0 and not s.finished and not s.failed);key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M04_SHORE_CRYSTAL_DIRECT_IN_HAND from=",EAST[0]," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	if "fresh" in a:
		assert(s.crystals==2 and s.ore==5 and s.delivered_crystals==0 and s.cells.values().count("crystal")==4 and s.fog_enabled==not old)
		if old:assert(s.cells.values().count("water")==0 and s.cells[Vector2i(8,1)]=="crystal")
		else:assert(s.revealed.has(GATE) and EAST.all(func(p):return s.cells[p]=="crystal" and not s.revealed.has(p)) and POOL.all(func(p):return s.cells[p]=="water" and not s.revealed.has(p)))
		await stop_automatic_collection();aim(GATE,KEY_1)
		clock_until("worker physically drills the eastern dividing wall",func():return s.workers.any(func(w):return w.state=="digging" and w.target==GATE and w.progress>.2),35.)
		assert(s.cells[GATE]=="wall" and not s.finished);key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.workers==s.workers)
		if not old:
			for mistake in ["pond","vein","fog"]:
				var edit:=slot.duplicate(true)
				match mistake:
					"pond":edit.state.cells[POOL[0]]="floor"
					"vein":edit.state.cells[EAST[0]]="ore"
					"fog":edit.state.fog_enabled=false
				assert(Save._prepare(edit).is_empty(),mistake)
		print("M04_EAST_GATE_PARTIAL old=",old," fog=",s.fog_enabled," progress=",s.workers.filter(func(w):return w.target==GATE)[0].progress," t=",s.elapsed_ticks);quit();return
	if old:
		assert(not s.fog_enabled and s.cells.values().count("water")==0 and s.cells[Vector2i(8,1)]=="crystal")
		clock_until("old dry eastern map continues",func():return s.cells[GATE] in ["floor","rubble"],25.)
		await build(Station,KEY_3);await build(Support,KEY_5);assert(s.finished and not s.failed and s.delivered_crystals==0)
		print("M04_AUTHENTIC_OLD_DRY_WIN air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	if "open" in a:
		assert(s.cells[GATE]=="wall" and EAST.all(func(p):return not s.revealed.has(p)))
		aim(GATE,KEY_1);assert(not s.queued.has(GATE));var t:int=s.elapsed_ticks
		clock_until("cancelled drill does not reveal the pool",func():return s.elapsed_ticks>=t+30,3.)
		assert(EAST.all(func(p):return not s.revealed.has(p)) and POOL.all(func(p):return not s.revealed.has(p)));aim(GATE,KEY_1)
		clock_until("genuine breach reveals water and three separate veins",func():return s.cells[GATE] in ["floor","rubble"] and EAST.all(func(p):return s.revealed.has(p)),35.)
		assert(s.revealed.has(Vector2i(10,4)) and s.revealed.has(Vector2i(10,5)) and not s.revealed.has(Vector2i(11,4)) and not s.revealed.has(Vector2i(11,5)) and s.piles.is_empty() and s.crystals==2 and not s.finished)
		aim(Station,KEY_3)
		for p in [Ore]+EAST:aim(p,KEY_1)
		clock_until("each separate crystal wall releases one physical item and generator is built",func():return EAST.all(func(p):return loose(p).y==1) and loose(Ore).x==1 and s.structures.get(Station,{}).get("powered",false),85.)
		assert(s.crystals==1 and s.ore==3 and s.delivered_crystals==0 and not s.finished and POOL.all(func(p):return s.cells[p]=="water" and s.revealed.has(p)))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.piles==s.piles and slot.state.revealed==s.revealed)
		print("M04_REAL_POOL_RESERVE_ON_GROUND 3 distinct, stock=3/1, air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	if "late-pad" in a:
		assert(EAST.all(func(p):return loose(p).y==1));aim(Pad,KEY_4)
		clock_until("optional pad physically finished first",func():return s.structures.get(Pad,{}).get("powered",false),60.)
		aim(Support,KEY_5);assert(site().has("field_bill"));clock_until("too much optional work consumed the finite air",func():return s.failed,45.)
		assert(not s.finished and not s.structures.has(Support) and s.oxygen_remaining==0. and s.delivered_crystals==0)
		print("M04_LATE_FULL_PAD_AND_THREE_EXTRACTIONS_LOSS t=",s.elapsed_ticks);quit();return
	assert("win" in a and s.crystals==0)
	clock_until("real direct crystal finishes life support, not a mineral goal",func():return s.finished and s.structures.get(Support,{}).get("powered",false),40.)
	assert(not s.failed and s.delivered_crystals==0 and s.crystals==0 and s.cells[EAST[1]]=="crystal" and s.cells[EAST[2]]=="crystal" and s.oxygen_remaining>0.)
	print("M04_DIRECT_POOL_AIR_WIN two optional veins remain, air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit()
