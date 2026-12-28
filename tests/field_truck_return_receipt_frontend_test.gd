extends "res://tests/crane_course_and_truck_frontend_test.gd"
# Continue a paid two-truck, two-crane M24. No refund or cargo is injected.
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m24" and not s.auto_collect)
	if "read" in OS.get_cmdline_user_args():
		var a:int=s.workers.find_custom(func(w):return w.state=="truck_field_unload" and w.get("refund_crystals",0)>0)
		assert(a>=0);var w:Dictionary=s.workers[a];var pos:Vector2i=w.target;var n:int=w.refund_crystals
		var stock:=[s.crystals,s.delivered_crystals,s.truck_delivered]
		clock_until("returned crystals physically tipped",func():return w.state=="truck_field_tipping",10.)
		assert(s.piles[pos].return_crystal==n and w.cargo_units.is_empty() and not w.has("refund_crystals") and [s.crystals,s.delivered_crystals,s.truck_delivered]==stock)
		clock_until("paid bed finishes cycle",func():return w.state=="idle",5.)
		act("collect",pos);clock_until("physical refund reaches warehouse",func():return s.crystals>=stock[0]+n,70.)
		assert(s.crystals==stock[0]+n and s.delivered_crystals==stock[1] and s.truck_delivered==stock[2])
		print("TRUCK_RETURN_GROUND_CREDIT_OK ",n," real returned crystal(s), stock only; delivered=",s.delivered_crystals," truck credits=",s.truck_delivered);quit();return
	var a:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and w.state=="upgrading_vehicle")
	var b:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and w.state=="idle")
	assert(a>=0 and b>=0)
	clock_until("cranes finish",func():return s.workers[a].get("vehicle_upgraded",false) and not s.workers.any(func(w):return w.state=="training_engineer"),45.)
	var w:Dictionary=s.workers[a];var loc:Vector2i=s.workers[b].cell
	assert(s.vehicle_return_value(b)==2 and s.can_return_vehicle(b),str(loc))
	g.world.focus_cell(loc,8.,-.7);g.world.render(s,0.);key(KEY_1);assert(pick_rig(g.world.fleets[b],b));g._process(0.);await process_frame
	var pb:Button=g.hud._return_action;assert(pb.is_visible_in_tree() and not pb.disabled)
	input_click(pb.get_global_rect().get_center());await process_frame;assert(s.piles[loc].get("return_crystal",0)==2 and s.workers[b].vehicle=="")
	move_to(b,Vector2i(2,5));move_to(a,loc)
	act("collect",loc)
	clock_until("crane-upgraded truck picks the actual paid receipt",func():return w.get("refund_crystals",0)>0,35.)
	# Another nearby miner can carry the other receipt. Wait for it before the field test.
	var n:int=w.refund_crystals
	clock_until("other returned crystal carried independently",func():return not s.piles.has(loc) and not s.workers.any(func(v):return not is_same(v,w) and v.get("refund_crystals",0)>0),35.)
	assert(w.vehicle=="small_truck" and not w.cargo_units.is_empty())
	g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);key(KEY_1);assert(pick_rig(g.world.fleets[a],a));g._process(0.);await process_frame
	clock_until("field order during funded trip",func():return w.pos.distance_to(Vector2(w.cell))>.12 and s.truck_field_unload_status(a)=="ready",12.)
	var button:Button=g.hud._vehicle_action;assert(g.hud._vehicle_info.text.ends_with("/6") and button.text=="Выгрузить" and not button.disabled)
	input_click(button.get_global_rect().get_center());await process_frame;assert(w.state=="truck_field_unload");key(KEY_F5);assert(Save.read_slot().state.workers[a].refund_crystals==n)
	print("TRUCK_RETURN_FIELD_MID_OK actual refund ",n,"/2 from second paid truck, expanded cargo bed, preserved in F5");quit()
