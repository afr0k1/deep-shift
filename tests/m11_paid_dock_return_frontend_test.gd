extends "res://tests/m11_two_docks_frontend_test.gd"
func inspect11(p:Vector2i):
	key(KEY_1);focus(p)
	for rot in 12:
		var at:=screen_cell(p)
		if at.is_finite():
			input_click(at);await process_frame;g._process(0.)
			if g._selected_structure==p:return
		key(KEY_Q);g.world.render(g.sim,0.)
	assert(false,"dock not selected "+str(p))
func auto11(on:bool):
	if g.sim.auto_collect==on:return
	if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree());input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
	assert(g.sim.auto_collect==on)
func answer11(b:Button):
	var d:Window=g._evacuation_dialog
	input_click(Vector2(d.position)+b.get_global_transform_with_canvas()*(b.size/2.));await process_frame;await process_frame;g._process(0.)
func ledger11()->Array:
	var s=g.sim
	return [s.ore,s.crystals,s.delivered_crystals,s.expedition_ore_delivered(),s.expedition_buildings_completed()]
func collect11(p:Vector2i):
	key(KEY_G);focus(p);cell(p,KEY_NONE)
func go():
	var a:=OS.get_cmdline_user_args()
	if "prepare" in a:
		await super.go()
		return
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m11" and s.structures[FAR].powered and s.building_return_value(FAR)==Vector2i.ZERO)
	await inspect11(FAR);assert(not g.hud._return_action.visible)
	assert(s.oxygen_rate()==0. and not s.failed and not s.finished)
	if "return" in a:
		assert(s.structures[NEAR].powered and s.building_return_value(NEAR)==Vector2i(8,1) and not s.parked_vehicles.has(NEAR_WATER))
		assert(s.structures[NEAR].get("dock_facing")==Vector2i.DOWN and s._building_return_footprint(NEAR,s.structures[NEAR])==[NEAR,NEAR_WATER])
		await auto11(false);var stock:int=s.crystals
		await choose_empty(NEAR)
		assert(s.parked_vehicles.has(NEAR_WATER) and s.parked_vehicles[NEAR_WATER].dock_origin==NEAR and s.crystals==stock-2)
		await inspect11(NEAR);var b:Button=g.hud._return_action
		assert(b.is_visible_in_tree() and b.disabled and s.building_return_error(NEAR).contains("катер"))
		input_click(b.get_global_rect().get_center());await process_frame
		assert(not g._evacuation_dialog.visible and s.structures.has(NEAR) and s.parked_vehicles.has(NEAR_WATER))
		var land:Vector2i=s.empty_vehicle_return_site(NEAR_WATER);assert(land!=s.NONE and land!=NEAR)
		var before:=ledger11()
		select_hull(NEAR_WATER);assert(b.visible and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(not s.parked_vehicles.has(NEAR_WATER) and s.piles[land]=={"ore":0,"crystal":2,"return_crystal":2} and ledger11()==before)
		await inspect11(NEAR);assert(b.is_visible_in_tree() and not b.disabled,s.building_return_error(NEAR))
		var t:int=s.elapsed_ticks
		input_click(b.get_global_rect().get_center());await process_frame;assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("8 руды"))
		await answer11(g._evacuation_dialog.get_cancel_button());assert(s.structures[NEAR].powered and not s.piles.has(NEAR) and ledger11()==before and s.elapsed_ticks==t)
		input_click(b.get_global_rect().get_center());await process_frame;await answer11(g._evacuation_dialog.get_ok_button())
		assert(not s.structures.has(NEAR) and s.structures[FAR].powered and s.piles[NEAR]=={"ore":8,"crystal":1,"return_crystal":1} and s.piles[land].return_crystal==2 and ledger11()==before)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.piles[NEAR].ore==8 and slot.state.expedition_economy_history.return_piles[NEAR]==8 and slot.state.piles[land].return_crystal==2)
		print("M11_DOCK_HULL_SEPARATE_RETURN_F5_OK stock/ledgers=",before," separate vessel=",land," dock=",NEAR," t=",s.elapsed_ticks);quit();return
	assert("finish" in a and not s.structures.has(NEAR) and not s.auto_collect)
	var land:Vector2i=s.piles.keys().filter(func(p):return s.piles[p].get("return_crystal",0)==2)[0]
	var before:=ledger11()
	collect11(land);clock_until("actual boat refund deposited separately",func():return s.crystals==before[1]+2 and not s.piles.has(land),95.)
	assert(s.ore==before[0] and s.delivered_crystals==before[2] and s.expedition_ore_delivered()==before[3])
	collect11(NEAR);clock_until("all 8 dock ore and one crystal physically arrive",func():return s.ore==before[0]+8 and s.crystals==before[1]+3 and not s.piles.has(NEAR),95.)
	assert(s.delivered_crystals==before[2] and s.expedition_ore_delivered()==before[3] and s.expedition_buildings_completed()==before[4])
	print("M11_RECYCLED_DOCK_AND_VESSEL_RECEIPTS_OK bank/ledgers ",before," -> ",ledger11())
	await auto11(true)
	for wave in 140:
		if s.finished or s.failed:break
		var jobs:Array=s.revealed.keys().filter(func(v):return s.cells.get(v) in ["crystal","wall","dirt"] and not s.queued.has(v) and s._route(s.base,v,true)!=null)
		jobs.sort_custom(func(x,y):return (0 if s.cells[x]=="crystal" else 1)<(0 if s.cells[y]=="crystal" else 1) if s.cells[x]!=s.cells[y] else x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
		for p in jobs.slice(0,maxi(0,8-s.queued.size())):
			focus(p)
			if screen_cell(p).is_finite():cell(p,KEY_1)
		for step in 110:
			if s.finished or s.failed:break
			g._process(1./30.);frame+=1
	assert(s.finished and not s.failed and s.crystals==15 and g.hud._victory.visible and s.structures[FAR].powered and not s.structures.has(NEAR))
	print("M11_DOCK_RETURN_WIN_OK stock=",s.crystals," mined=",s.delivered_crystals," ore_receipts=",s.expedition_ore_delivered()," far remains, near absent");quit()
