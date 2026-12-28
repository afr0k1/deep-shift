extends "res://tests/m22_air_roster_frontend_test.gd"

func inspect_at(c:Vector2i):
	await point_lake(c,KEY_1);g._process(0.);assert(g._selected_structure==c)
func confirm_return(b:Button):
	var d:Window=g._evacuation_dialog
	input_click(Vector2(d.position)+b.get_global_transform_with_canvas()*(b.size/2.));await process_frame;await process_frame;g._process(0.)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(21,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m22" and s.goal==40)
	if "old" in a:
		assert(not s.resource_priority.has("paid_air_salvage") and not s.field_building_return())
		if not s.structures.has(GEN):await point_lake(GEN,KEY_3)
		if not s.structures.has(CLINIC):await point_lake(CLINIC,KEY_5)
		await inspect_at(CLINIC);assert(s.structures[CLINIC].powered and s.building_return_value(CLINIC)==Vector2i.ZERO and not g.hud._return_action.visible)
		key(KEY_F5);assert(not Save.read_slot().state.resource_priority.has("paid_air_salvage") and not Save.read_slot().state.resource_priority.has("field_building_return"))
		print("M22_OLD_PAID_AIR_NO_RETURN_OK");quit();return
	assert(s.field_building_return())
	if "fresh" in a:
		assert(s.active_worker_count()==6 and s.crystals==3 and s.ore==10)
		await inspect_at(LAKE.STORE);assert(s.building_return_value(LAKE.STORE)==Vector2i.ZERO and not g.hud._return_action.visible)
		await point_lake(GEN,KEY_3);await point_lake(CLINIC,KEY_5)
		assert(s.structures[CLINIC].powered and s.building_return_value(CLINIC)==Vector2i(2,1) and s.reinforcement_capacity()==10 and s.crystals==1)
		# The bridge is not a resource debit; keep six workers and recover the
		# original northern route while the paid clinic holds the air steady.
		for c in LAKE.NORTH:
			await point_lake(c,KEY_1)
			clock_until("opened actual north bridge "+str(c),func():return s.cells[c] in ["floor","rubble"],70.)
		var budget:int=39-s.crystals;var selected:int=0
		for wave in 35:
			if s.crystals==39:break
			for p in s.revealed.keys():
				if selected>=budget or s.queued.size()>=8:break
				if s.cells.get(p)=="crystal" and not s.queued.has(p) and s._route(s.base,p,true,false,false,true)!=null:
					await point_lake(p,KEY_1);assert(s.queued.has(p),"native crystal order not queued "+str(p));selected+=1
			until_ticks(210)
		clock_until("exactly 39 stock and all hauling finished",func():return s.crystals==39 and s.queued.is_empty() and s.workers.all(func(w):return w.state=="idle"),100.)
		assert(s.delivered_crystals==38 and s.crystals==39 and not s.finished and s.active_worker_count()==6)
		await auto(false)
		for i in range(s.workers.size()):
			if s.workers[i].cell==CLINIC:await drive(i,Vector2i(5,8+i%3))
		await inspect_at(CLINIC);assert(g.hud._return_action.visible and not g.hud._return_action.disabled,s.building_return_error(CLINIC))
		key(KEY_F5);var q:=Save.read_slot();assert(q.state.structures[CLINIC].building_paid==Vector2i(2,1))
		print("M22_REAL_39_AIR_BUILDING_PAID_F5 bank=",s.crystals," delivered=",s.delivered_crystals," rate=",s.oxygen_rate()," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	if "remove" in a:
		assert(not s.auto_collect and s.crystals==39 and s.delivered_crystals==38 and s.reinforcement_capacity()==10 and s.structures[CLINIC].powered)
		await inspect_at(CLINIC);var b:Button=g.hud._return_action;assert(b.visible and not b.disabled)
		var before:=[s.ore,s.crystals,s.delivered_crystals,s.oxygen_remaining,s.elapsed_ticks]
		input_click(b.get_global_rect().get_center());await process_frame;assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("2 руды и 1"))
		await confirm_return(g._evacuation_dialog.get_cancel_button());assert(s.structures[CLINIC].powered and s.reinforcement_capacity()==10 and not s.piles.has(CLINIC))
		input_click(b.get_global_rect().get_center());await process_frame;await confirm_return(g._evacuation_dialog.get_ok_button())
		assert(not s.structures.has(CLINIC) and s.piles[CLINIC]=={"ore":2,"crystal":1,"return_crystal":1} and s.reinforcement_capacity()==9 and is_equal_approx(s.oxygen_rate(),-1.))
		assert(before==[s.ore,s.crystals,s.delivered_crystals,s.oxygen_remaining,s.elapsed_ticks] and not s.finished)
		until_ticks(30);assert(is_equal_approx(before[3]-s.oxygen_remaining,1.) and s.crystals==39)
		key(KEY_F5);assert(Save.read_slot().state.piles[CLINIC].return_crystal==1)
		print("M22_RETURN_TO_GROUND_CAP_10_9_F5 bank=",s.crystals," rate=",s.oxygen_rate()," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	assert("win" in a and not s.auto_collect and s.crystals==39 and s.piles[CLINIC].return_crystal==1 and not s.structures.has(CLINIC) and s.reinforcement_capacity()==9)
	var mining:int=s.delivered_crystals;var evidence:Array=[]
	s.resource_handled.connect(func(c,p):if c in ["pickup_crystal","store_crystal_seat","deposit_crystal"]:evidence.append([c,p]))
	await auto(true)
	clock_until("returned physical crystal in cargo before credit",func():return s.workers.any(func(w):return w.get("refund_crystals",0)==1),35.)
	assert(s.crystals==39 and not s.finished and s.delivered_crystals==mining and evidence[0]==["pickup_crystal",CLINIC])
	clock_until("actual physical receipt wins 40/40 without more mining",func():return s.finished,45.)
	assert(not s.failed and s.crystals==40 and s.delivered_crystals==mining and evidence.back()[1]==s.base)
	print("M22_RETURN_PHYSICAL_40_WIN bank=",s.crystals," mined=",mining," crew=",s.active_worker_count()," air=",s.oxygen_remaining," events=",evidence," t=",s.elapsed_ticks);quit()
