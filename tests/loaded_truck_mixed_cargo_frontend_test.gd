extends "res://tests/loaded_truck_departure_frontend_test.gd"
const STONE:=Vector2i(17,15)
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="m24" and not s.auto_collect)
	if "bank" in OS.get_cmdline_user_args():
		var tiles:Array=s.piles.keys().filter(func(q):return s.piles[q]=={"ore":1,"crystal":3,"return_crystal":2});assert(tiles.size()==1)
		var before:=[s.ore,s.crystals,s.delivered_crystals];act("collect",tiles[0])
		clock_until("all loose mixed freight physically received",func():return s.ore==before[0]+1 and s.crystals==before[1]+3,100.)
		assert(s.delivered_crystals==before[2]+1 and not s.piles.has(tiles[0]))
		print("LOADED_RETURN_MIXED_CREDIT_OK +1 ore, +3 crystals in stock, only one mined");quit();return
	var i:int=s.workers.find_custom(func(k):return k.vehicle=="small_truck" and k.state=="upgrading_vehicle");assert(i>=0);var w:Dictionary=s.workers[i]
	clock_until("upgrade completes",func():return w.get("vehicle_upgraded",false),40.)
	for item in [[STONE,"ore"],[MINE,"crystal"]]:assert(s.cells[item[0]]==item[1] and s.revealed.has(item[0]));act("dig",item[0])
	clock_until("both physical seams excavated",func():return s.piles.get(STONE,{}).get("ore",0)==1 and s.piles.get(MINE,{}).get("crystal",0)==1,150.)
	await choose(i);await hud_button("ore");target(STONE)
	clock_until("ore in bed, free to redirect",func():return w.cargo_units==["ore"] and s.truck_pickup_status(i)=="ready" and w.pos.distance_to(Vector2(w.cell))>.12,75.)
	await hud_button("crystal");target(MINE)
	clock_until("two different minerals paid into bed",func():return w.cargo_units==["ore","crystal"] and s.can_return_vehicle(i) and w.pos==Vector2(w.cell),75.)
	var point:Vector2i=w.cell;var before:=[s.ore,s.crystals,s.delivered_crystals];var events:Array=[]
	s.vehicle_teleported.connect(func(kind,p):if kind=="teleport_depart":events.append(p))
	input_click(g.hud._return_action.get_global_rect().get_center());await process_frame;assert(g._evacuation_dialog.visible and g._evacuation_dialog.dialog_text.contains("руда: 1, кристаллы: 1"))
	await dialog_click(g._evacuation_dialog.get_ok_button());assert(w.vehicle=="" and w.driver and g._selected_vehicle<0 and g._selected_miner==i)
	assert(s.piles[point]=={"ore":1,"crystal":3,"return_crystal":2} and events==[point] and before==[s.ore,s.crystals,s.delivered_crystals])
	key(KEY_F5);assert(Save.read_slot().state.piles[point].return_crystal==2)
	print("LOADED_RETURN_MIXED_FLOOR_OK at exact stop ",point," deposited 1 ore, 1 cargo crystal, 2 paid crystals; same driver selected");quit()
