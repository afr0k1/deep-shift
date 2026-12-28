extends "res://tests/m23_life_support_frontend_test.gd"
const SPARE:=Vector2i(1,8)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(22,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m23" and s.oxygen_economy and s.active_worker_count()==9 and s.goal==45)
	if "fresh" in a:
		assert(s.crystals==3 and s.ore==8)
		for k in [[GEN,KEY_3],[AIR,KEY_5],[SPARE,KEY_5],[Vector2i(2,9),KEY_F]]:
			key(k[1]);await click_map(k[0]);assert(s.structures.get(k[0],{}).get("powered",false),str([k,s.message,s.workers.map(func(w):return w.cell)]))
		print("M23_LATE_INITIAL ",[s.crystals,s.ore,s.oxygen_rate(),s.structures]);assert(s.crystals==0 and s.ore==0 and s.oxygen_remaining==s.oxygen_capacity and is_zero_approx(s.oxygen_rate()))
		key(KEY_1)
		for gate in [Vector2i(10,6),Vector2i(21,12)]:
			await click_map(gate);clock_until("open a separated wing",func():return s.cells[gate] in ["floor","rubble"],75.)
		if not s.auto_collect:await auto_on()
		for cycle in 100:
			if s.crystals==44:break
			assert(not s.finished and not s.failed and s.crystals<44)
			var candidates:Array=[]
			for c in s.revealed:
				if s.cells[c]=="crystal" and not s.queued.has(c) and s._route(s.base,c,true)!=null:candidates.append(c)
			candidates.sort_custom(func(i,j):return i.distance_squared_to(s.base)<j.distance_squared_to(s.base))
			var batch:int=mini(6,mini(44-s.crystals,candidates.size()));assert(batch>0,str([s.crystals,candidates,s.oxygen_remaining]))
			for c in candidates.slice(0,batch):await click_map(c)
			clock_until("last normal ore-free order discharged",func():return s.queued.is_empty() and s.workers.all(func(w):return w.state=="idle") and s.piles.values().all(func(v):return v.get("crystal",0)==0),100.)
		assert(s.crystals==44 and not s.finished,str([s.crystals,s.finished,s.oxygen_remaining]))
		clock_until("two independently purchased stations clear any normal outage",func():return s.structures[SPARE].powered and s.structures[AIR].powered,45.)
		await no_auto();key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m23" and slot.state.crystals==44 and slot.state.workers==s.workers)
		print("M23_LAST_PAID_BASE_F5 t=",s.elapsed_ticks," crew=",s.active_worker_count()," stock=",s.crystals," produced=",s.delivered_crystals," air=",s.oxygen_remaining," spare=",s.building_return_value(SPARE));quit();return
	key(KEY_F4);assert(g.pause_menu._brief_text.text.contains("вернуть оплаченную постройку")==("old" not in a));key(KEY_F4)
	if "carry" in a:
		assert(s.crystals==44 and not s.finished and s.delivered_crystals==44 and s.piles[SPARE].return_crystal==1)
		await auto_on();clock_until("paid building crystal is physically in transit",func():return s.workers.any(func(w):return w.cargo=="crystal" and w.get("refund_crystals",0)==1),30.)
		var idx:int=s.workers.find_custom(func(w):return w.cargo=="crystal" and w.get("refund_crystals",0)==1)
		assert(s.crystals==44 and s.delivered_crystals==44 and not s.finished)
		key(KEY_F5);assert(Save.read_slot().state.workers[idx]==s.workers[idx]);print("M23_LAST_REFUND_PHYSICALLY_CARRIED F5 t=",s.elapsed_ticks," worker=",idx," bank=44 mined=44");quit();return
	if "win" in a:
		assert(s.crystals==44 and not s.finished and s.workers.any(func(w):return w.cargo=="crystal" and w.get("refund_crystals",0)==1))
		clock_until("only delivered paid crystal crosses the stock win threshold",func():return s.finished,30.)
		assert(not s.failed and s.crystals==45 and s.delivered_crystals==44 and not s.structures.has(SPARE) and s.active_worker_count()==9)
		print("M23_LAST_BUILDING_RECEIPT_WIN_OK stored=45 mined=44 nine miners; air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	assert(s.crystals==44 and not s.finished and not s.auto_collect and s.structures[SPARE].powered)
	key(KEY_1);await click_map(SPARE)
	var b:Button=g.hud._return_action
	assert(g._selected_structure==SPARE,str([g._selected_structure,s.message,g._selected_miner]))
	if "old" in a:
		assert(not s.field_building_return() and s.building_return_value(SPARE)==Vector2i.ZERO and not b.is_visible_in_tree())
		print("M23_OLD_LATE_NO_SALVAGE same player-paid two stations, stock=",s.crystals," mined=",s.delivered_crystals);quit();return
	assert(s.field_building_return() and s.building_return_value(SPARE)==Vector2i(2,1) and s.building_return_value(s.base)==Vector2i.ZERO and b.is_visible_in_tree() and not b.disabled,str([s.building_return_error(SPARE),s.workers.map(func(w):return w.cell)]))
	var snapshot:Dictionary=Save.read_slot();var ore:int=s.ore
	for bad in ["price","base","marker","mislabel"]:
		var q:Dictionary=snapshot.duplicate(true)
		match bad:
			"price":q.state.structures[SPARE].building_paid=Vector2i(2,2)
			"base":q.state.structures[s.base]["building_paid"]=Vector2i(2,1)
			"marker":q.state.resource_priority.erase("field_building_return")
			"mislabel":q.mission_id="m21"
		assert(Save._prepare(q).is_empty(),bad)
	for commit in [false,true]:
		input_click(b.get_global_rect().get_center());await process_frame;var d:ConfirmationDialog=g._evacuation_dialog
		assert(d.visible and d.dialog_text.contains("2 руды и 1") and d.get_cancel_button().has_focus())
		var btn:Button=d.get_ok_button() if commit else d.get_cancel_button()
		input_click(Vector2(d.position)+btn.get_global_transform_with_canvas()*(btn.size/2.));await process_frame;await process_frame;g._process(0.)
		if not commit:assert(s.structures[SPARE].powered and not s.piles.has(SPARE) and s.crystals==44 and s.ore==ore)
	assert(not s.structures.has(SPARE) and s.piles[SPARE]=={"ore":2,"crystal":1,"return_crystal":1} and s.structures.has(AIR) and s.crystals==44 and s.ore==ore and s.delivered_crystals==44 and not s.finished)
	key(KEY_F5);assert(Save.read_slot().state.piles==s.piles);print("M23_TRUE_LAST_BUILDING_RETURNS_NO_INSTANT_VICTORY t=",s.elapsed_ticks," air=",s.oxygen_remaining," loose=",s.piles[SPARE]);quit()
