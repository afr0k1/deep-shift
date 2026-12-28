extends "res://tests/field_site_competition_frontend_test.gd"
func go():
	await setup();var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(5,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;assert(g.current_id=="m06")
	if "fresh" in a:
		if s.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
		var i:int=s.workers.find_custom(func(w):return s.can_order_pickup(w))
		assert(i>=0 and s.request_pickup(i,GEMS));clock_until("one ordinary crystal really counted at depot",func():return s.crystals==1,40.)
		assert(s.delivered_crystals==1 and s.ore==0 and s.piles[GEMS].crystal==1)
		build(B);assert(s.construction_sites[B].field_bill.bank==Vector2i(0,1) and s.construction_sites[B].field_bill.stored_crystal and s.crystals==0)
		# Cancel before anyone picks up: only the real bank escrow returns.
		await inspect(B);input_click(g.hud._site_cancel.get_global_rect().get_center());await process_frame
		assert(s.crystals==1 and s.delivered_crystals==1 and s.piles[ROCKS].ore==20 and s.piles[GEMS].crystal==1 and not s.construction_sites.has(B))
		build(B);clock_until("credited crystal in physical hands at depot, two loose ores reserved separately",func():return s.workers.any(func(k):return k.supply_site==B and k.field_bill_source==s.base and k.cargo=="crystal"),30.)
		assert(s.crystals==0 and s.delivered_crystals==1 and s.construction_sites[B].field_bill.bank==Vector2i.ZERO and s.piles[GEMS].crystal==1)
		key(KEY_F5);assert(Save.read_slot().state.construction_sites[B].field_bill.stored_crystal)
		print("M06_MIXED_RECEIPT_CARRIED_OK one previously credited warehouse crystal, two loose ores, early cancel refunded only escrow; bank crystal now physically outbound tick ",s.elapsed_ticks);quit();return
	assert(s.construction_sites[B].field_bill.stored_crystal and s.crystals==0 and s.delivered_crystals==1)
	if "placed" in a:
		clock_until("credited crystal physically deposited before last loose ore",func():return s.construction_sites.has(B) and s.construction_sites[B].field_bill.placed.y==1,18.)
		assert(s.site_remaining_materials(B).z==0 and not s.structures.has(B))
		key(KEY_F5);assert(Save.read_slot().state.construction_sites[B].field_bill.placed.y==1)
		print("M06_MIXED_RECEIPT_PLACED_OK warehouse crystal deposited, late ore still required; saved separate material count tick ",s.elapsed_ticks);quit();return
	assert("cancel" in a)
	var on_ground:bool=s.construction_sites[B].field_bill.placed.y==1
	await inspect(B);input_click(g.hud._site_cancel.get_global_rect().get_center());await process_frame
	assert(not s.construction_sites.has(B) and not s.structures.has(B) and s.crystals==0 and s.delivered_crystals==1)
	var marked:Array=s.piles.keys().filter(func(p):return s.piles[p].get("return_crystal",0)==1)
	assert(marked.size()==1 and (not on_ground or marked[0]==B) and not s.piles[GEMS].has("return_crystal"),str([on_ground,s.piles]))
	var idx:int=s.workers.find_custom(func(k):return s.can_order_pickup(k))
	if idx<0:
		clock_until("physical walkers clear after cancellation",func():return s.workers.any(func(k):return s.can_order_pickup(k)),10.)
		idx=s.workers.find_custom(func(k):return s.can_order_pickup(k))
	assert(s.request_pickup(idx,marked[0]));clock_until("originally banked crystal returned physically",func():return s.crystals==1,30.)
	assert(s.delivered_crystals==1 and s.piles[GEMS].crystal==1 and s.ore==0)
	key(KEY_F5);assert(Save.read_slot().state.delivered_crystals==1)
	print("M06_MIXED_RECEIPT_RETURN_OK ground=",on_ground," refunded crystal physically collected exactly once without second objective credit; unseen loose crystal and 20 ore not credited");quit()
