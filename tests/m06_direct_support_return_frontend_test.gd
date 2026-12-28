extends "res://tests/field_site_supply_frontend_test.gd"
func auto06(on:bool):
	if g.sim.auto_collect==on:return
	if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
	assert(g.hud._auto_button.is_visible_in_tree());input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
	assert(g.sim.auto_collect==on)
func answer06(b:Button):
	var d:Window=g._evacuation_dialog
	input_click(Vector2(d.position)+b.get_global_transform_with_canvas()*(b.size/2.));await process_frame;await process_frame;g._process(0.)
func clear_training_foot():
	var s=g.sim
	for i in s.workers.size():
		var w:Dictionary=s.workers[i]
		if w.cell!=SITE:continue
		g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);assert(click_worker_pixel(i))
		var dest:=DEPOT
		for dir in [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT]:
			var c:Vector2i=SITE+dir
			if s.cells.get(c)=="floor" and not s.structures.has(c) and s.revealed.has(c) and not s.workers.any(func(v):return v.cell==c):
				dest=c;break
		g.world.focus_cell(dest,8.,-.7);g.world.render(s,0.);var at:=screen_cell(dest);assert(at.is_finite())
		for down in [true,false]:
			var e:=InputEventMouseButton.new();e.position=at;e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;root.push_input(e,true)
		clock_until("trained worker physically clears station footprint",func():return w.cell==dest and w.state=="idle",35.)
func ledger06()->Array:
	var s=g.sim
	return [s.ore,s.crystals,s.delivered_crystals,s.expedition_ore_delivered(),s.expedition_buildings_completed()]
func go():
	var a:=OS.get_cmdline_user_args()
	if "start" in a or "outbound" in a:
		await super.go()
		return
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	await cold();var s=g.sim;assert(g.current_id=="m06" and not s.finished)
	if "mid" in a:
		check_site();assert(mineral_total()==Vector2i(20,2))
		clock_until("actual partial placement and in-flight reserved cargo",func():return site().get("delivered",0)>0 and site().get("delivered",0)<3 and not carriers().is_empty(),60.)
		assert(s.expedition_buildings_completed()==0 and not s.structures.has(SITE));save_marker("M06_DIRECT_SUPPORT_PARTIAL_F5_OK");quit();return
	if "station" in a:
		check_site();assert(mineral_total()==Vector2i(20,2) and not carriers().is_empty())
		var loads:Array=[]
		s.construction_audio_event.connect(func(c,p):if p==SITE:loads.append(c))
		clock_until("all reserved material placed into the actual support station",func():return s.structures.get(SITE,{}).get("powered",false),90.)
		assert(s.building_return_value(SITE)==Vector2i(2,1) and s.structures[SITE].powered)
		clock_until("remaining independent loot delivered once",func():return s.ore==18 and s.crystals==1 and s.workers.all(func(w):return w.state=="idle"),150.)
		assert(ledger06()==[18,1,1,18,1] and s.construction_sites.is_empty())
		print("M06_DIRECT_SUPPORT_PAID_OK bank/ledgers=",ledger06()," loads=",loads)
		await auto06(false)
		focus_tile(SITE,KEY_1);await process_frame;await click_action(g.hud._transport_action)
		clock_until("actual driver qualification at direct-paid station",func():return s.workers.any(func(w):return w.get("driver",false) and w.state=="idle"),70.)
		await clear_training_foot()
		focus_tile(SITE,KEY_1);await process_frame;g._process(0.)
		var b:Button=g.hud._return_action;assert(b.is_visible_in_tree() and not b.disabled,s.building_return_error(SITE))
		var before:=ledger06();var t:int=s.elapsed_ticks
		await click_action(b);assert(g._evacuation_dialog.visible)
		await answer06(g._evacuation_dialog.get_cancel_button())
		assert(s.structures.has(SITE) and not s.piles.has(SITE) and ledger06()==before and s.elapsed_ticks==t)
		await click_action(b);await answer06(g._evacuation_dialog.get_ok_button())
		assert(not s.structures.has(SITE) and s.piles[SITE]=={"ore":2,"crystal":1,"return_crystal":1} and ledger06()==before and s.elapsed_ticks==t)
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.piles[SITE].return_crystal==1 and slot.state.expedition_economy_history.return_piles[SITE]==2)
		print("M06_DIRECT_SUPPORT_RETURN_F5_OK bank/ledgers=",before," floor=",s.piles[SITE]," t=",s.elapsed_ticks);quit();return
	assert("finish" in a and not s.structures.has(SITE) and s.piles[SITE]=={"ore":2,"crystal":1,"return_crystal":1} and not s.auto_collect and ledger06()==[18,1,1,18,1])
	focus_tile(SITE,KEY_G)
	clock_until("physically receive returned 2 ore and 1 crystal",func():return s.ore==20 and s.crystals==2 and not s.piles.has(SITE),95.)
	assert(ledger06()==[20,2,1,18,1])
	print("M06_RECYCLED_DIRECT_SUPPORT_OK bank rose to 20+2, mining remains ",[s.delivered_crystals,s.expedition_ore_delivered()]," constructions=",s.expedition_buildings_completed())
	focus_tile(DEPOT,KEY_7);assert(s.structures[DEPOT].level==2 and s.ore==15)
	focus_tile(DEPOT,KEY_1);await process_frame;await click_action(g.hud._explosives_action)
	clock_until("real trained specialist after return",func():return s.workers.any(func(w):return w.get("explosives_expert",false) and w.state=="idle"),90.)
	focus_tile(Vector2i(4,3),KEY_1);clock_until("actual approach opens and rig remains concealed",func():return s.revealed.has(BARRIER),90.)
	assert(not s.revealed.has(s.recover_cell))
	focus_tile(BARRIER,KEY_9)
	clock_until("qualified driver boards genuine Small Digger",func():return s.workers.any(func(w):return w.state=="recovery_return" and w.get("driver",false) and w.vehicle=="small_digger"),180.)
	clock_until("driver brings recovered rig to real depot",func():return s.finished and s.recovered_vehicle,110.)
	assert(s.workers.any(func(w):return w.cell==DEPOT and w.get("driver",false) and w.get("recovery_rig",false)))
	print("M06_DIRECT_PAID_RETURN_AUTHENTIC_WIN_OK bank/ledgers=",ledger06()," t=",s.elapsed_ticks);quit()
