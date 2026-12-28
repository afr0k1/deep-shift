extends "res://tests/m09_blackout_escort_frontend_test.gd"
const NORTH_PASS:=Vector2i(8,4)
const SAFE_EC:=Vector2i(12,3)

func pad_dark()->void:
	var s=g.sim
	assert(s.crystals==0 and s.structures[s.base].powered and not s.structures[PWR].powered and not s.structures[LIFE].powered and s.oxygen_rate()==-1. and not s.failed)
func inspect_at(c:Vector2i):
	await point_lake(c,KEY_1);g._process(0.);assert(g._selected_structure==c)
func confirm_return(b:Button):
	var d:Window=g._evacuation_dialog
	input_click(Vector2(d.position)+b.get_global_transform_with_canvas()*(b.size/2.));await process_frame;await process_frame;g._process(0.)

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(8,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m09" and s.resource_priority.get("frozen_grid_reserve",false) and s.field_building_return())
	if "fresh" in a:
		assert(s.crystals==2 and s.ore==5 and s.oxygen_remaining==100.)
		await inspect_at(s.base);assert(s.building_return_value(s.base)==Vector2i.ZERO and not g.hud._return_action.visible)
		await auto(true);await point_lake(NORTH_PASS,KEY_1);await point_lake(PWR,KEY_3)
		clock_until("parallel north dig or generator constructed",func():return s.revealed.has(SAFE_EC) or s.structures.get(PWR,{}).get("powered",false),40.)
		if s.revealed.has(SAFE_EC):await point_lake(SAFE_EC,KEY_1)
		if not s.structures.get(PWR,{}).get("powered",false):clock_until("first generator funded from opening budget",func():return s.structures.get(PWR,{}).get("powered",false),50.)
		assert(s.crystals==1);await point_lake(LIFE,KEY_5)
		if not s.revealed.has(SAFE_EC):
			clock_until("actual north gallery opens",func():return s.revealed.has(SAFE_EC),35.);await point_lake(SAFE_EC,KEY_1)
		clock_until("station complete, initial crystal carried but no grid stock",func():return s.structures.has(LIFE) and s.workers.any(func(w):return w.cargo=="crystal"),75.)
		pad_dark();save_escort()
		print("M09_RETURN_PARALLEL_DARK_OPEN_F5 t=",s.elapsed_ticks," air=",s.oxygen_remaining);quit();return
	if "fund" in a:
		pad_dark();assert(s.workers.any(func(w):return w.cargo=="crystal"))
		clock_until("cold first physical receipt powers actual station",func():return s.crystals==1 and s.structures[LIFE].powered,100.)
		clock_until("air restores to full",func():return s.oxygen_remaining==100.,90.)
		await point_lake(Vector2i(6,10),KEY_1);clock_until("physical ore for pad",func():return s.ore>=2,75.)
		await point_lake(Vector2i(14,4),KEY_1);clock_until("second original crystal",func():return s.crystals==2,120.)
		await open_face(Vector2i(17,3));await point_lake(Vector2i(18,5),KEY_1);clock_until("third original crystal",func():return s.crystals==3,120.)
		await point_lake(BAY,KEY_4);clock_until("paid pad commissioned",func():return s.structures.get(BAY,{}).get("powered",false),95.)
		assert(s.crystals==2 and s.delivered_crystals==3 and s.building_return_value(PWR)==Vector2i(2,1) and s.building_return_value(LIFE)==Vector2i(2,1) and s.building_return_value(BAY)==Vector2i(2,1))
		await auto(false);await train_one();save_escort()
		print("M09_RETURN_PAID_PAD_F5 bank=",s.crystals," mined=",s.delivered_crystals," t=",s.elapsed_ticks);quit();return
	if "remove" in a:
		assert(s.crystals==2 and s.parked_vehicles.is_empty())
		await ship_ice();dark_check();await crew("small_truck")
		clock_until("qualified driver boards during blackout",func():return ix("small_truck")>=0,35.)
		var t:=ix("small_truck");assert(s.workers[t].driver and s.workers[t].vehicle_paid_crystals==2)
		await drive(t,Vector2i(5,14));dark_check()
		await inspect_at(BAY)
		if not s.building_return_error(BAY).is_empty():
			print("M09_PAD_OCCUPIED ",s.building_return_error(BAY)," workers=",s.workers.map(func(w):return [w.cell,w.target,w.state]))
		assert(g.hud._return_action.visible and not g.hud._return_action.disabled,s.building_return_error(BAY))
		var b:Button=g.hud._return_action;var before:=[s.crystals,s.ore,s.delivered_crystals,s.expedition_ore_delivered(),s.oxygen_remaining,s.elapsed_ticks]
		input_click(b.get_global_rect().get_center());await process_frame;assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("2 руды и 1"))
		await confirm_return(g._evacuation_dialog.get_cancel_button());assert(s.structures.has(BAY) and not s.piles.has(BAY));dark_check()
		input_click(b.get_global_rect().get_center());await process_frame;await confirm_return(g._evacuation_dialog.get_ok_button())
		assert(not s.structures.has(BAY) and s.piles[BAY]=={"ore":2,"crystal":1,"return_crystal":1} and before==[s.crystals,s.ore,s.delivered_crystals,s.expedition_ore_delivered(),s.oxygen_remaining,s.elapsed_ticks])
		pad_dark();save_escort();assert(Save.read_slot().state.piles[BAY].return_crystal==1)
		print("M09_PAD_GROUND_REFUND_DARK_F5 t=",s.elapsed_ticks," air=",s.oxygen_remaining," truck=",t," mined=",s.delivered_crystals);quit();return
	if "receipt" in a:
		pad_dark();assert(not s.auto_collect and not s.structures.has(BAY) and s.piles[BAY].return_crystal==1 and ix("small_truck")>=0)
		var mining:int=s.delivered_crystals;var ore_mined:int=s.expedition_ore_delivered();var heard:Array=[]
		var resource_watch:=func(c,p):
			if c in ["pickup_crystal","truck_load_crystal","store_crystal_seat","deposit_crystal"]:heard.append([c,p])
		var truck_watch:=func(i,units,_seconds):
			if "crystal" in units:heard.append(["truck_unloaded",s.workers[i].cell])
		s.resource_handled.connect(resource_watch);s.truck_unloaded.connect(truck_watch)
		await auto(true)
		clock_until("returned original paid crystal physically picked up but not yet credited",func():return s.workers.any(func(w):return w.get("refund_crystals",0)==1),40.)
		var carrier:int=s.workers.find_custom(func(w):return w.get("refund_crystals",0)==1)
		assert(carrier>=0 and "crystal" in s.workers[carrier].cargo_units and s.workers[carrier].cell==BAY and s.piles.get(BAY,{}).get("crystal",0)==0)
		pad_dark();assert(s.delivered_crystals==mining and not heard.is_empty() and heard[0][0] in ["pickup_crystal","truck_load_crystal"] and heard[0][1]==BAY)
		clock_until("actual receipt reconnects generator and life support",func():return s.crystals==1 and s.structures[LIFE].powered,40.)
		assert(s.structures[PWR].powered and s.delivered_crystals==mining and s.expedition_ore_delivered()==ore_mined and heard.back()[1]==s.base)
		assert(s.workers[carrier].cell==s.base and not "crystal" in s.workers[carrier].cargo_units and not s.workers[carrier].has("refund_crystals"))
		s.resource_handled.disconnect(resource_watch);s.truck_unloaded.disconnect(truck_watch)
		var air:float=s.oxygen_remaining
		clock_until("real positive air replenishment",func():return s.oxygen_remaining>air+.25,5.)
		await auto(false);save_escort()
		print("M09_PAD_RETURN_ACTUAL_GRID_RECONNECTED stock=",s.crystals," mined=",mining," air=",air," -> ",s.oxygen_remaining," events=",heard," t=",s.elapsed_ticks);quit();return
	assert("win" in a and s.crystals==1 and s.delivered_crystals==3 and s.structures[LIFE].powered and not s.structures.has(BAY))
	if s.cells[SOUTH_GATE]=="wall":await open_face(SOUTH_GATE)
	if s.cells[PASS]=="wall":await open_face(PASS)
	clock_until("physical crew reaches actual Tunnel Transport",func():return s.finished,160.)
	assert(s.recovered_vehicle and not s.failed and s.workers.any(func(w):return w.cell==s.recover_cell) and ix("small_truck")>=0 and s.crystals==1 and s.delivered_crystals==3)
	print("M09_PAD_RETURN_ACTUAL_TRANSPORT_WIN t=",s.elapsed_ticks," air=",s.oxygen_remaining," stock=",s.crystals," mined=",s.delivered_crystals," destination=",s.recover_cell);quit()
