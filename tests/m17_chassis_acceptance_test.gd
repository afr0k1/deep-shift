extends "res://tests/m17_dormant_chamber_frontend_test.gd"

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m17" and s.resource_priority.get("lava_truck_contact",false))
	if "derive" in OS.get_cmdline_user_args():
		var own:int=s.workers.find_custom(func(a):return a.vehicle=="small_truck" and a.cell==Vector2i(18,11) and a.state=="idle")
		assert(own>=0 and not s.defense_alert_active and s.monsters.any(func(m):return m.den==FIRST_SLEEPER and m.state=="warning"))
		clock_until("natural moving monster contacts stationary paid convoy truck",func():return s.workers[own].has("chassis_integrity"),15.)
		assert(s.workers[own].chassis_integrity==75 and s.defense_alert_active and not s.failed)
		key(KEY_F5);assert(Save.read_slot().state.workers[own].chassis_integrity==75)
		print("M17_GENUINE_WOUNDED_F5 driver=",own," hp=75 t=",s.elapsed_ticks," bank=",s.crystals);quit();return
	if "receipt" in OS.get_cmdline_user_args():
		var loose:=Vector2i(22,11);var before:=[s.crystals,s.delivered_crystals]
		assert(s.piles[loose].get("return_crystal",0)==2 and not s.auto_collect and s.active_worker_count()==7)
		point(loose,KEY_G)
		clock_until("actual retriever takes one of the returned chassis crystals",func():return s.workers.any(func(worker):return worker.get("refund_crystals",0)>0),35.)
		clock_until("two returned crystals physically reach the warehouse",func():return s.crystals==before[0]+2 and s.workers.all(func(worker):return worker.get("refund_crystals",0)==0),95.)
		assert(s.delivered_crystals==before[1] and s.active_worker_count()==7)
		print("M17_REAL_EMERGENCY_RECEIPTS_COLD_TWO_EC_ZERO_MINED ",[before,s.crystals,s.delivered_crystals]);quit();return
	var original:=Save.read_slot()
	var driver:int=s.workers.find_custom(func(w):return w.get("chassis_integrity",100)==75 and w.vehicle=="small_truck")
	assert(driver>=0 and s.active_worker_count()==7 and s.workers.filter(func(w):return w.vehicle=="small_truck").size()==3)
	var w:Dictionary=s.workers[driver];var c:Vector2i=w.cell
	if "two" in OS.get_cmdline_user_args():
		var second:Dictionary=s.monsters.filter(func(m):return m.den==SECOND_SLEEPER)[0]
		var first:Dictionary=s.monsters.filter(func(m):return m.den==FIRST_SLEEPER)[0]
		var ledger:=[s.crystals,s.delivered_crystals];var roster:int=s.active_worker_count()
		clock_until("first naturally goes on to a loose crystal",func():return first.has("lava_meal_remaining") or first.state=="retreating",18.)
		assert(second.state=="sleeping" and w.vehicle=="small_truck" and w.chassis_integrity<=50,str([first,second,w]))
		print("M17_FIRST_PASSES_WOUNDED ",[s.elapsed_ticks,w.chassis_integrity,first.pos,second.pos])
		await visit(driver,Vector2i(22,11));assert(second.state=="warning" and w.vehicle_paid_crystals==2)
		var hp:int=w.chassis_integrity
		clock_until("second sleeper rises and physically reaches damaged truck",func():return w.vehicle.is_empty() or int(w.get("chassis_integrity",100))<hp,12.)
		print("M17_SECOND_REACHES_TRUCK ",[s.elapsed_ticks,second.pos,second.state,w.vehicle,w.get("chassis_integrity",100)])
		clock_until("second natural contact returns critically damaged hull",func():return w.vehicle=="",7.)
		assert(w.vehicle=="" and w.get("driver",false) and s.active_worker_count()==roster and s.workers.filter(func(a):return a.vehicle=="small_truck").size()==2)
		assert([s.crystals,s.delivered_crystals]==ledger and s.piles.get(Vector2i(22,11),{}).get("return_crystal",0)==2)
		key(KEY_F5);assert(Save.read_slot().state.piles==s.piles)
		print("M17_TWO_REAL_MONSTERS_EMERGENCY_F5 no chassis; driver safe; bank unchanged; two refund crystals at ",w.cell);quit();return
	if "boundary" in OS.get_cmdline_user_args():
		# Controlled boundary, NOT a claim that the campaign runner drove a
		# four-hit battle with cargo. Start from an authentic wounded F5.
		var m:Dictionary=s.monsters.filter(func(a):return a.den==FIRST_SLEEPER)[0]
		m.state="roaming";m.repelled=false;m.pos=Vector2(c);m.erase("lava_meal_remaining")
		w.chassis_integrity=25;w["lava_contact"]={"den":m.den,"ticks":11}
		w["cargo_units"]=["ore","crystal","crystal"];w.cargo="ore";w["refund_crystals"]=1
		var ledger:=[s.crystals,s.ore,s.delivered_crystals];var loose:=Vector3i.ZERO
		for pile in s.piles.values():loose+=Vector3i(pile.ore,pile.crystal,pile.get("return_crystal",0))
		if s.defense_alert_active:s.toggle_defense_alert()
		var alarms:=[0];s.defense_alarm_changed.connect(func(on):if on:alarms[0]+=1)
		var events:=[0];s.vehicle_teleported.connect(func(kind,at):if kind=="teleport_depart" and at==c:events[0]+=1)
		s.LavaTruckContact.tick(s,w,Vector2(c),false,false)
		var total:=Vector3i.ZERO
		for pile in s.piles.values():total+=Vector3i(pile.ore,pile.crystal,pile.get("return_crystal",0))
		assert(w.vehicle=="" and w.get("driver",false) and w.state=="idle" and w.cell==c and w.cargo_units.is_empty() and not w.has("chassis_integrity") and not w.has("lava_contact"))
		assert(total-loose==Vector3i(1,4,3) and [s.crystals,s.ore,s.delivered_crystals]==ledger and events==[1] and alarms==[1] and s.active_worker_count()==7)
		assert(Save.read_slot()==original);print("M17_CHASSIS_CONTROLLED_FINAL_CONTACT conserved +1 ore, +4 EC incl 3 refund; driver safe; real F5 untouched");quit();return
	var owned:Array=s.workers.filter(func(a):return a.vehicle=="small_truck" and a.get("chassis_integrity",100)==100)
	assert(owned.size()==2);key(KEY_F4);assert(g.pause_menu._brief_text.text.contains("удар повреждает корпус"));key(KEY_F4)
	pick_actor(driver);g._process(0.)
	var baseline:=[s.elapsed_ticks,s.ore,s.crystals,s.delivered_crystals,s.active_worker_count()]
	for dims in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=dims;await process_frame
		for density in ["auto","compact","large"]:
			g.hud.set_ui_scale(density);g._process(0.);await process_frame
			var label:Label=g.hud._parking_label;var rect:=label.get_global_rect();var font:=label.get_theme_font("font")
			assert(label.text=="Самосвал 75%" and label.is_visible_in_tree() and root.get_visible_rect().grow(.3).encloses(rect) and label.tooltip_text.contains("75%"),str([dims,density,rect,label.text]))
			assert(font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x<=label.size.x+1.)
	assert(baseline==[s.elapsed_ticks,s.ore,s.crystals,s.delivered_crystals,s.active_worker_count()])
	for bad_case in ["orphan","too_large","not_paid","zero_timer","alien_den"]:
		var corrupt:=original.duplicate(true);var hull:Dictionary=corrupt.state.workers[driver]
		match bad_case:
			"orphan":corrupt.state.resource_priority.erase("lava_truck_contact")
			"too_large":hull["chassis_integrity"]=101
			"not_paid":hull.erase("vehicle_paid_crystals")
			"zero_timer":hull["lava_contact"]={"den":FIRST_SLEEPER,"ticks":0}
			"alien_den":hull["lava_contact"]={"den":Vector2i(2,1),"ticks":5}
		assert(Save._prepare(corrupt).is_empty(),bad_case)
	assert(Save.read_slot()==original);print("M17_CHASSIS_DAMAGED_CARD_18_LAYOUTS_AND_FIVE_INVALID_RECORDS_OK bank=",s.crystals," crew=",s.active_worker_count());quit()
