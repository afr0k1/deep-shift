extends "res://tests/loaded_truck_departure_frontend_test.gd"
func send_empty(i:int):
	await choose(i);var b:Button=g.hud._return_action;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(not g._evacuation_dialog.visible and g.sim.workers[i].vehicle=="")
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	var old:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m24" and not s.auto_collect);var args:=OS.get_cmdline_user_args()
	if "collect" in args:
		var drops:Array=s.piles.keys().filter(func(c):return s.piles[c].get("return_crystal",0)>0);assert(drops.size()==2)
		var total:=0;var bank:=[s.crystals,s.delivered_crystals,s.truck_delivered]
		for point:Vector2i in drops:total+=s.piles[point].return_crystal;assert(s.piles[point].return_crystal==s.piles[point].crystal);act("collect",point)
		assert(total==8);clock_until("all paid chassis crystals back in stock",func():return s.crystals==bank[0]+8,90.)
		assert(s.delivered_crystals==bank[1] and s.truck_delivered==bank[2])
		print("LOADED_RETURN_ALL_RECEIPTS_OK +8 stock; no mined or truck credit for any of the eight returned crystals");quit();return
	var a:int=s.workers.find_custom(func(k):return k.vehicle=="small_truck" and (k.state=="upgrading_vehicle" or k.get("vehicle_upgraded",false)));assert(a>=0)
	var w:Dictionary=s.workers[a]
	if "keep" in args:
		assert(w.cargo_units.count("crystal")==6 and w.refund_crystals==6 and w.pos==old.state.workers[a].pos)
		await choose(a);clock_until("free ground for six field receipts",func():return w.pos.distance_to(Vector2(w.cell))>.12 and s.truck_field_unload_status(a)=="ready",15.)
		var point:Vector2i=w.path.front();var stock:=[s.crystals,s.delivered_crystals,s.truck_delivered]
		var b:Button=g.hud._vehicle_action;assert(b.text=="Выгрузить" and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		clock_until("field deposit without returning chassis",func():return w.state=="truck_field_tipping",7.)
		var sites:Array=s.piles.keys().filter(func(c):return s.piles[c].get("return_crystal",0)>0)
		assert(sites.size()==2 and s.piles[point].return_crystal==5 and sites.all(func(c):return s._paused_piles.has(c)) and sites.any(func(c):return Sim.DIRECTIONS.has(c-point) and s.piles[c].return_crystal==1))
		assert(w.vehicle=="small_truck" and w.get("vehicle_upgraded",false) and s.vehicle_return_value(a)==2 and stock==[s.crystals,s.delivered_crystals,s.truck_delivered])
		key(KEY_F5);assert(Save.read_slot().state.workers[a].state=="truck_field_tipping");print("LOADED_RETURN_KEEP_CHASSIS_OK six historical receipts deposited in two paused cells, no chassis refund");quit();return
	if "tip" in args:
		assert(w.cargo_units.count("crystal")==6 and w.refund_crystals==6 and w.pos==old.state.workers[a].pos)
		await choose(a);clock_until("free ground for eight refund receipts",func():return w.pos.distance_to(Vector2(w.cell))>.12 and s.can_return_vehicle(a),8.)
		var point:Vector2i=w.path.front();var stock:=[s.crystals,s.delivered_crystals,s.truck_delivered]
		input_click(g.hud._return_action.get_global_rect().get_center());await process_frame;assert(g._evacuation_dialog.visible);await dialog_click(g._evacuation_dialog.get_ok_button())
		clock_until("real full-refund cargo and paid hull released",func():return w.vehicle=="",8.)
		assert(w.cell==point and s.piles[point]=={"ore":0,"crystal":5,"return_crystal":5} and [s.crystals,s.delivered_crystals,s.truck_delivered]==stock)
		var overflow:Array=s.piles.keys().filter(func(p):return s.piles[p].get("return_crystal",0)==3)
		assert(overflow.size()==1 and Sim.DIRECTIONS.has(overflow[0]-point) and s.piles[overflow[0]].crystal==3)
		key(KEY_F5);assert(Save.read_slot().state.piles[overflow[0]].return_crystal==3)
		print("LOADED_RETURN_SPLIT_EIGHT_OK ",point," five + ",overflow[0]," three physically adjacent; former driver left");quit();return
	var b:int=s.workers.find_custom(func(k):return k.vehicle=="small_truck" and k.state=="idle" and not k.get("vehicle_upgraded",false));assert(b>=0)
	clock_until("cranes finish first",func():return w.get("vehicle_upgraded",false) and not s.workers.any(func(k):return k.state=="training_engineer"),45.)
	var floors:Array=[];var original:int=s.crystals
	for repeat in 3:
		if repeat>0:
			b=await buy_truck()
			var options:Array=s.cells.keys().filter(func(p):return p.x>=4 and p.x<=8 and p.y>=6 and p.y<=12 and p.distance_to(s.base)>3. and s.cells[p]=="floor" and not s.piles.has(p) and s._truck_floor_available(w,p) and not s.workers.any(func(v):return v.cell==p) and s._route(s.workers[b].cell,p,false,false,false,true)!=null)
			assert(not options.is_empty());options.sort_custom(func(c,d):return c.distance_to(Vector2i(6,9))<d.distance_to(Vector2i(6,9)))
			move_to(b,options[0])
		var pos:Vector2i=s.workers[b].cell;assert(s.can_return_vehicle(b) and not s.piles.has(pos))
		await send_empty(b);assert(s.piles[pos].return_crystal==2);floors.append(pos)
		move_to(b,Vector2i(2,5))
	assert(s.crystals==original-4 and floors.size()==3);await choose(a)
	var stock:=[s.crystals,s.delivered_crystals,s.truck_delivered]
	var k:=0
	for p:Vector2i in floors:
		for piece in 2:
			if k>0:clock_until("truck can take next recovered crystal",func():return s.truck_pickup_status(a)=="ready" and w.pos.distance_to(Vector2(w.cell))>.12,10.)
			await hud_button("crystal");target(p);assert(w.get("truck_pickup_order",false))
			k+=1;clock_until("receipt physically on bed "+str(k),func():return w.get("refund_crystals",0)==k,40.)
			assert(w.cargo_units.count("crystal")==k and [s.crystals,s.delivered_crystals,s.truck_delivered]==stock)
	assert(floors.all(func(p):return not s.piles.has(p)));key(KEY_F5);assert(Save.read_slot().state.workers[a].refund_crystals==6)
	print("LOADED_RETURN_SIX_GENUINE_RECEIPTS_OK three actually paid hulls left two each; each manually carried by upgraded Truck");quit()
