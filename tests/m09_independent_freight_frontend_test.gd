extends "res://tests/m18_light_freight_frontend_test.gd"
const PWR:=Vector2i(2,13)
const LIFE:=Vector2i(2,12)
const BAY:=Vector2i(3,14)
var _reported_bank:int=-1
var _follow_bank:=false
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(8,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m09" and s.resource_priority.get("ice_pickup_watch")==true)
	if "fresh" in a:
		if s.resource_priority.has("frozen_grid_reserve"):await point_lake(Vector2i(8,4),KEY_1)
		await point_lake(PWR,KEY_3);clock_until("three workers physically supply M09 generation",func():return s.structures.get(PWR,{}).get("powered",false),60.)
		await point_lake(LIFE,KEY_5)
		if s.resource_priority.has("frozen_grid_reserve"):
			clock_until("north gate opens while physical life-support shipments continue",func():return s.revealed.has(Vector2i(12,3)),60.)
			await point_lake(Vector2i(12,3),KEY_1)
			clock_until("zero-stock life support physically completes but stays dark",func():return s.structures.has(LIFE),45.)
			assert(not s.structures[LIFE].powered)
		else:clock_until("cold-workshop founders actually restore air",func():return s.structures.get(LIFE,{}).get("powered",false),60.)
		assert(s.crystals==0 and s.ore==1)
		key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
		var quick:Button=g.hud._tools["vehicle_truck"][0];var empty:Button=g.hud._tools["vehicle_empty_truck"][0]
		print("M09_STARTING_FLEET_BUDGET ",[quick.is_visible_in_tree(),empty.is_visible_in_tree(),s.crystals,s.ore,s.cells.values().count("crystal"),s.cells.values().count("ore"),s.oxygen_remaining])
		if "old" in a:assert(not empty.is_visible_in_tree() and not s.vehicle_parking)
		key(KEY_F5);assert(Save.read_slot().state.ore==1);quit();return
	if "legacy" in a:
		assert(not s.vehicle_parking and s.cells[Vector2i(12,3)]=="floor" and s.cells[Vector2i(14,4)]=="floor" and not g.hud._mode_available("vehicle_empty_truck") and g.hud._mode_available("vehicle_truck"))
		print("M09_OLD_QUICK_TRUCK_PRESERVED three original EC walls; no new bay or seams");quit();return
	assert(s.vehicle_parking and is_same(s.resource_priority.get("frozen_truck_fleet"),true) and g.hud._mode_available("vehicle_empty_truck") and not g.hud._mode_available("vehicle_empty_dozer"))
	if "fund" in a:
		assert(s.crystals==0 and s.ore==1 and not s.finished)
		var grid:bool=s.resource_priority.has("frozen_grid_reserve")
		assert(s.structures[LIFE].powered!=grid)
		await auto(true)
		if grid:
			clock_until("first northern shipment reaches the headquarters and re-powers air",func():return s.crystals==1 and s.structures[LIFE].powered,100.)
		await point_lake(Vector2i(6,10),KEY_1);clock_until("early ore for paid pad",func():return s.ore>=2,75.)
		if not grid:await open_face(Vector2i(8,4))
		assert(s.revealed.has(Vector2i(12,3)) and not s.revealed.has(Vector2i(11,13)))
		for tile in ([Vector2i(14,4)] if grid else [Vector2i(12,3),Vector2i(14,4)]):
			var before:int=s.crystals;await point_lake(tile,KEY_1)
			var last:=[-1]
			clock_until("physically delivered optional northern crystal "+str(tile),func():
				if "trace" in a and int(s.elapsed_ticks/400)!=last[0]:
					last[0]=int(s.elapsed_ticks/400);print("FROZEN_FREIGHT_TRACE ",[tile,s.elapsed_ticks,s.cells[tile],s.crystals,s.oxygen_remaining,s.monsters.map(func(m):return [m.cell,m.state,m.get("ice_loose_target")]),s.workers.map(func(w):return [w.cell,w.state,w.cargo,w.target]),s.piles,s.message])
				return s.crystals>before,125.)
		await open_face(Vector2i(17,3))
		await point_lake(Vector2i(18,5),KEY_1)
		clock_until("third actual crystal from original far-east seam",func():return s.crystals==3,120.)
		assert(s.delivered_crystals==3 and s.cells[Vector2i(11,13)]=="crystal" and not s.finished and s.oxygen_remaining>99.)
		await point_lake(BAY,KEY_4)
		clock_until("funded powered compact teleporter",func():return s.structures.get(BAY,{}).get("powered",false),95.)
		assert(s.crystals==2 and s.ore>=0)
		await auto(false)
		if grid:
			await ready_driver_before_blackout()
			var first:int=s.workers.find_custom(func(w):return w.get("driver",false))
			assert(g._selected_miner==first)
			var away:=Vector2i(5,13);g.world.focus_cell(away,8.,-.7);g.world.render(s,0.)
			var pixel:=screen_cell(away);assert(pixel.is_finite())
			right_click(pixel);await process_frame
			clock_until("first graduate steps clear of the service entrance",func():return s.workers[first].cell==away and s.workers[first].state=="idle",30.)
			await ready_driver_before_blackout()
			# Once the fourth crystal is contested there may be no time
			# for a late northern mining expedition without any air.
			var remote_ore:=Vector2i(13,5)
			assert(s.revealed.has(remote_ore) and s.cells[remote_ore]=="ore")
			await point_lake(remote_ore,KEY_1)
			clock_until("pre-open northern ore without crediting its future truck load",func():return s.piles.get(remote_ore,{}).get("ore",0)>0,130.)
			assert(s.crystals==2 and s.delivered_crystals==3 and not s.auto_collect)
		key(KEY_F5);assert(Save.read_slot().state.crystals==2)
		print("M09_MINE_THREE_PAY_PAD_RESERVE_TWO stock=",s.crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	if "buy" in a or "dark" in a:
		var before:int=s.crystals;assert(before==2 and not s.auto_collect and s.parked_vehicles.is_empty())
		if "dark" in a:
			await point_lake(LIFE,KEY_1);var sw:Button=g.hud._power_action;input_click(sw.get_global_rect().get_center());await process_frame
			assert(not s.structures[LIFE].powered and s.oxygen_rate()<0.)
		await ship_ice()
		if "dark" in a:
			assert(s.crystals==before and s.parked_vehicles.is_empty() and s.message.contains("станци"));print("M09_DARK_AIR_TRUCK_REJECTED_NO_DEBIT");quit();return
		var point:=hull("small_truck")
		assert(s.crystals==0 and s.parked_vehicles[point].vehicle_paid_crystals==2 and s.workers.all(func(w):return w.vehicle==""))
		key(KEY_F5);var slot:=Save.read_slot()
		assert(slot.state.parked_vehicles==s.parked_vehicles)
		for issue in ["tag","cost","type","missing"]:
			var bad:Dictionary=slot.duplicate(true)
			match issue:
				"tag":bad.state.resource_priority.frozen_truck_fleet=1
				"missing":bad.state.resource_priority.erase("frozen_truck_fleet")
				"cost":bad.state.parked_vehicles[point].vehicle_paid_crystals=1
				"type":bad.state.parked_vehicles[point].kind="hover_scout" if s.resource_priority.has("frozen_digger_partner") else "small_digger";bad.state.parked_vehicles[point].vehicle_paid_crystals=1
			assert(Save._prepare(bad).is_empty(),issue)
		print("M09_MINE_FUNDED_EMPTY_TRUCK_F5 hull=",point," nobody aboard, stock=0 t=",s.elapsed_ticks);quit();return
	if "crew" in a:
		assert(s.parked_vehicles.size()==1 and s.workers.all(func(w):return w.vehicle==""))
		await crew("small_truck");clock_until("driver actually graduates and boards cold empty hull",func():return ix("small_truck")>=0,130.)
		assert(s.parked_vehicles.is_empty() and s.crystals==0 and s.workers[ix("small_truck")].driver and s.workers[ix("small_truck")].vehicle_paid_crystals==2)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M09_COLD_SEPARATE_PAID_HULL_REAL_DRIVER ",ix("small_truck")," t=",s.elapsed_ticks);quit();return
	if "field" in a:
		var j:=ix("small_truck");assert(j>=0 and s.crystals==0 and not s.auto_collect)
		var src:=Vector2i(11,13);await open_face(Vector2i(8,13))
		await drive(j,Vector2i(11,12))
		await point_lake(src,KEY_1);clock_until("foot miner actually exposes endangered EC",func():return s.piles.get(src,{}).get("crystal",0)==1,150.)
		print("M09_FREIGHT_REAL_FIELD_SEED ",[s.elapsed_ticks,s.monsters.map(func(m):return [m.cell,m.pos,m.state,m.next]),s.workers.map(func(w):return [w.cell,w.state]),s.ice_watches_crystal(src)])
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers);quit();return
	if "watch" in a:
		var j:=ix("small_truck");var src:=Vector2i(11,13);assert(j>=0 and s.crystals==0 and s.piles[src].crystal==1 and not s.auto_collect)
		await drive(j,src)
		assert(s.piles.get(src,{}).get("crystal",0)==1,str([s.monsters,s.piles,s.message]))
		clock_until("active ice monster actually targets the same loose mineral",func():return s.ice_watches_crystal(src) or not s.piles.has(src),160.)
		assert(s.ice_watches_crystal(src) and s.piles[src].crystal==1 and s.workers[j].cell==src,str([s.monsters,s.workers[j].cell,s.piles]))
		key(KEY_F5);assert(Save.read_slot().state.monsters==s.monsters)
		print("M09_PAID_TRUCK_ABOVE_REAL_ICE_WATCHED_CRYSTAL ",[s.elapsed_ticks,src,s.monsters[0].cell,s.monsters[0].next]);quit();return
	if "pickup" in a or "leave" in a:
		var j:=ix("small_truck");var src:=Vector2i(11,13)
		assert(s.ice_watches_crystal(src) and not s.auto_collect and s.workers[j].cell==src)
		if "leave" in a:
			clock_until("no order lets real ice monster consume watched crystal",func():return not s.piles.has(src),15.)
			assert(s.crystals==0 and s.workers[j].cargo_units.is_empty() and s.delivered_crystals==3 and not s.finished)
			print("M09_TRUCK_IDLE_ICE_TAKES_SAME_GEM stock=0 t=",s.elapsed_ticks);quit();return
		await auto(true)
		clock_until("paid truck collects where feet would not",func():return s.workers[j].cargo_units==["crystal"] or not s.piles.has(src),4.)
		assert(s.workers[j].cargo_units==["crystal"] and s.crystals==0 and s.delivered_crystals==3)
		key(KEY_F5);assert(Save.read_slot().state.workers[j].cargo_units==["crystal"])
		print("M09_TRUCK_RECOVERS_REAL_WATCHED_CRYSTAL_BEFORE_ICE F5 cargo=1 t=",s.elapsed_ticks);quit();return
	if "finish" in a:
		var j:=ix("small_truck");assert(s.workers[j].cargo_units==["crystal"] and s.crystals==0)
		_reported_bank=0;_follow_bank=true
		clock_until("paid truck actually delivers the contested crystal after cold Continue",func():return s.crystals==1,120.)
		assert(s.delivered_crystals==4 and not s.finished and not s.recovered_vehicle)
		await open_face(Vector2i(17,14))
		clock_until("actual foot expedition reaches Tunnel Transport",func():return s.finished,160.)
		var arrived:Array=s.workers.filter(func(w):return w.cell==s.recover_cell)
		print("M09_FREIGHT_TARGET_STATE ",[s.crystals,s.delivered_crystals,s.recovered_vehicle,s.failed,arrived.map(func(w):return [w.cell,w.vehicle]),s.workers[j].vehicle])
		assert(s.recovered_vehicle and not s.failed and not arrived.is_empty() and s.workers[j].vehicle=="small_truck" and s.delivered_crystals==4)
		print("M09_TRUCK_SAVES_CRYSTAL_AND_FOOT_CREW_FINDS_TRANSPORT stock=",s.crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	assert(false,"unknown phase");quit()
func observe_step(_phase:String,_step:int):
	if _follow_bank and g.sim.crystals!=_reported_bank:
		var s=g.sim;print("M09_FREIGHT_STOCK_TRANSITION ",[_reported_bank,s.crystals,s.elapsed_ticks,s.message,s.monsters.map(func(m):return [m.cell,m.state])])
		_reported_bank=s.crystals
func open_face(tile:Vector2i):
	var s=g.sim;assert(s.revealed.has(tile) and s.cells[tile]=="wall",str([tile,s.revealed.has(tile),s.cells[tile]]));await point_lake(tile,KEY_1)
	clock_until("open regular route "+str(tile),func():return s.cells[tile] in ["rubble","floor"],90.)
func ship_ice():
	key(KEY_1);input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["vehicle_empty_truck"][0];assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;assert(g.mode=="vehicle_empty_truck");await point_preserving_mode(BAY)

func ready_driver_before_blackout():
	var s=g.sim
	var expected:int=s.workers.filter(func(w):return w.get("driver",false)).size()+1
	for i in s.workers.size():
		if s.workers[i].get("driver",false) or s.personal_course_options(i,true).get("driver",{}).get("status","")!="ready":continue
		g.world.focus_cell(s.workers[i].cell,8.,-.7);g.world.render(s,0.)
		if not click_worker_pixel(i):continue
		input_click(g.hud._course_action.get_global_rect().get_center());await process_frame
		var b:Button=g.hud._course_keys.driver;assert(b.is_visible_in_tree() and not b.disabled)
		input_click(b.get_global_rect().get_center());await process_frame
		clock_until("train a real driver while the last power crystal is still in stock",func():return s.workers[i].get("driver",false) and s.workers[i].state=="idle",80.)
		assert(s.workers.filter(func(w):return w.get("driver",false)).size()==expected);return
	# Two builders can still overlap the finished station mesh. Its public
	# course button must be usable without selecting a hidden figure.
	await point_lake(LIFE,KEY_1)
	var school:Button=g.hud._transport_action
	assert(school.is_visible_in_tree() and not school.disabled,str([g._selected_structure,s.message]))
	input_click(school.get_global_rect().get_center());await process_frame
	clock_until("trainer chooses a real untrained pedestrian at the power station",func():return s.workers.filter(func(w):return w.get("driver",false)).size()==expected,65.)
	assert(s.workers.filter(func(w):return w.get("driver",false)).size()==expected)
