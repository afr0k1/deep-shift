extends SceneTree
## The actual Hot Stuff scenario, including click selection and workshop routing.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Sim := preload("res://game/mine_sim.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m24")
	game.set_process(false)
	assert(game.sim.vehicle_parking and game.sim.oxygen_remaining == 235.0)
	assert("chrome_crusher" not in Sim.PARKABLE and "chrome_crusher" in Sim.RETURNABLE)
	var pad := Vector2i(1,8)
	var workshop := Vector2i(2,7)
	_act(game,"power_station",Vector2i(3,7))
	_act(game,"support_station",Vector2i(2,8))
	_act(game,"upgrade",Vector2i(2,8))
	_act(game,"reinforce",Vector2i(5,7))
	_tick(game,120)
	# Service faces north. Clear the initial miner off the connector, then
	# use the ordinary native road and rotation commands.
	game.hud.select_mode("dig")
	var connector:=Vector2i(3,6)
	for i in game.sim.workers.size():
		if game.sim.workers[i].cell==connector:
			game.world.miner_pressed.emit(i)
			game.world.ground_command.emit(Vector2i(1,5))
			_tick(game,45)
	for tile in [connector,Vector2i(2,6)]:
		_act(game,"road",tile)
		assert(game.sim.roads.get(tile,false),game.sim.message)
	game.hud.select_mode("upgrade_station")
	while game._dock_facing!=Vector2i.UP: game.hud.dock_orientation_requested.emit()
	_act(game,"upgrade_station",workshop)
	assert(game.sim.structures.get(workshop,{}).get("workshop_facing")==Vector2i.UP,game.sim.message)
	for cell in [Vector2i(3,4),Vector2i(5,4),Vector2i(7,4),Vector2i(9,4),Vector2i(11,4),Vector2i(5,11),Vector2i(6,11),Vector2i(7,11),Vector2i(9,11),Vector2i(11,11),Vector2i(7,6)]:
		_act(game,"dig",cell)
	_tick(game, 1020)
	assert(game.sim.structures[workshop].powered and game.sim.ore >= 19 and game.sim.crystals >= 4,"stock %s %s power %s roads %s plant %s" % [game.sim.ore,game.sim.crystals,game.sim.structures[workshop],game.sim.roads,game.sim.structures[Vector2i(3,7)]])
	_act(game,"teleport_pad",pad)

	# Mine the remaining required ore from the actual M24 host.
	_act(game,"dig",Vector2i(11,6))
	_tick(game,350)
	if game.sim.piles.has(Vector2i(11,6)):
		_act(game,"collect",Vector2i(11,6))
		_tick(game,320)
	# The eastern reserve is a real 20-ore pile behind the next wall.
	_act(game,"dig",Vector2i(13,5))
	for _frame in 950:
		game.sim.advance(.05);game._update_fog()
		if game.sim.ore>=20:break
	game.hud.priority_requested.emit("toggle_auto_collect")
	_tick(game,180)
	_act(game,"vehicle_truck",pad)
	_tick(game,200)
	var index:int=game.sim.workers.find_custom(func(w):return w.vehicle=="small_truck")
	assert(index>=0 and game.sim.workers[index].state=="idle",game.sim.message)
	_move_clear(game,index,Vector2i(3,5))
	var base:=_move_clear(game,index,Vector2i(4,5))
	_move_clear(game,index,Vector2i(3,5))
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	assert(game.hud._engine_action.text=="За 10 руды" and game.hud._engine_info.text=="Двигатель ×1,5")
	var budget:int=game.sim.ore
	assert(budget>=20, str(budget))
	game.hud._engine_action.pressed.emit()
	assert(game.sim.ore==budget-10 and game.sim.workers[index].engine_upgrade_pending)
	game._process(0.0);game.hud._engine_action.pressed.emit()
	assert(game.sim.ore==budget and not game.sim.workers[index].has("engine_upgrade_pending"))
	game._process(0.0);game.hud._engine_action.pressed.emit()
	for _frame in 200:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].path.is_empty() and game.sim.workers[index].progress>.2:break
	game._process(0.0)
	assert(game.world.buildings[workshop].node.get_node("WorkshopHoist/PickupMagnet/SuspendedEngineKit").is_visible_in_tree())
	game.hud.save_requested.emit();assert(Save.read_slot().state.workers[index].engine_upgrade_pending)
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	_tick(game,150)
	_move_clear(game,index,Vector2i(3,5))
	var faster:=_move_clear(game,index,Vector2i(4,5))
	assert(base>.78 and base<.9 and faster>.5 and faster<.65,"%s -> %s" % [base,faster])
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	var rig:Node3D=game.world.fleets[index]
	assert(rig.get_node("TruckEngineKit").visible and not game.sim.workers[index].get("vehicle_upgraded",false) and not game.sim.workers[index].get("vehicle_scanner",false))
	assert(game.hud._vehicle_action.text=="За 5 руды" and game.hud._scanner_action.text=="За 5 руды")
	# Actual corner through the native frontend. The front axle should
	# visibly turn, the chassis lag briefly and the powered nacelles spool.
	_move_clear(game,index,Vector2i(3,5))
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	game.world.ground_command.emit(Vector2i(4,6))
	var peak_steer:=0.
	var peak_lag:=0.
	var peak_fan:=0.
	var photographed:=false
	for _frame in 200:
		game.sim.advance(.033333);game._update_fog();game.world.render(game.sim,.033333)
		var steer:float=rig.get_meta("truck_steer",0.)
		peak_steer=maxf(peak_steer,absf(steer))
		peak_lag=maxf(peak_lag,absf(rig.rotation.y))
		peak_fan=maxf(peak_fan,float(rig.get_meta("truck_fan_speed",0.)))
		if absf(steer)>.15 and not photographed:
			photographed=true
			var front:Node3D=rig.find_child("RoundTire0",true,false)
			var rear:Node3D=rig.find_child("RoundTire2",true,false)
			assert(absf(front.rotation.y)>.12 and is_zero_approx(rear.rotation.y))
			var fan:Node3D=rig.get_node("TruckEngineKit/EngineFan0")
			var frozen:=fan.rotation.z
			var yaw:=rig.rotation.y
			game.world.animation_paused=true
			game.world.render(game.sim,.05)
			assert(fan.rotation.z==frozen and rig.rotation.y==yaw)
			game.world.animation_paused=false
			if DisplayServer.get_name()!="headless":
				var args:=OS.get_cmdline_user_args()
				if not args.is_empty() and args[-1].ends_with(".png"):
					var center:Vector3=rig.global_position
					game.world.cam.fov=39
					game.world.cam.position=center+game.world.miners[index].global_basis*Vector3(1.95,1.8,2.4)
					game.world.cam.look_at(center+Vector3(0,.35,0))
					game.world.refresh_cutaway()
					await process_frame
					await RenderingServer.frame_post_draw
					assert(root.get_texture().get_image().save_png(args[-1].get_basename()+"-Turn.png")==OK)
		if game.sim.workers[index].state=="idle" and game.sim.workers[index].cell==Vector2i(4,6):break
	assert(peak_steer>.15 and peak_lag>.2 and peak_fan>12.,"turn %s/%s fan %s" % [peak_steer,peak_lag,peak_fan])
	for _frame in 40:game.world.render(game.sim,.033333)
	assert(absf(rig.rotation.y)<.001 and absf(float(rig.get_meta("truck_steer",0.)))<.001 and float(rig.get_meta("truck_fan_speed",-1.))==0.)
	print("TRUCK_TURN_OK actual corner steering ",peak_steer," yaw lag ",peak_lag," fan ",peak_fan,", pause and rest")
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	# Buy the cargo rack and scanner independently after the engine.
	budget=game.sim.ore
	assert(budget>=10,str(budget))
	game.hud._vehicle_action.pressed.emit()
	assert(game.sim.ore==budget-5)
	_tick(game,200);game.world.vehicle_pressed.emit(index);game._process(0.0)
	assert(game.sim.workers[index].vehicle_upgraded and game.sim.workers[index].engine_upgraded)
	game.hud._scanner_action.pressed.emit()
	assert(game.sim.ore==budget-10)
	_tick(game,200)
	_move_clear(game,index,Vector2i(20,5));_move_clear(game,index,Vector2i(21,5))
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	rig=game.world.fleets[index]
	assert(rig.get_node("TruckEngineKit").visible and rig.get_node("TruckScanner").visible and rig.find_child("TipBed",true,false).has_node("FieldUpgrade"))
	var contacts:Dictionary=game.sim.geology_contacts()
	var fog:Dictionary=game.sim.revealed.duplicate()
	assert(contacts.keys().any(func(p):return not fog.has(p)))
	assert(game.sim.revealed==fog)
	assert(game.hud._engine_action.disabled and game.hud._scanner_action.disabled and game.hud._vehicle_action.disabled)
	if DisplayServer.get_name()!="headless":
		var args:=OS.get_cmdline_user_args()
		if not args.is_empty() and args[-1].ends_with(".png"):
			game._view_action("radar");game.radar.render(game.sim,.15)
			var center:=Vector3(21,.5,5)
			game.world.cam.fov=42
			game.world.cam.position=center+game.world.miners[index].global_basis*Vector3(2.4,2.4,-2.5)
			game.world.cam.look_at(center)
			game.world.refresh_cutaway()
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	# Verify the upgraded truck remains a real six-item carrier, not only
	# a cosmetic second hopper. The actual reserve has unused ore.
	var pile:=Vector2i(16,5)
	assert(game.sim.piles.get(pile,{}).get("ore",0)>=6, str(game.sim.piles.get(pile,{})))
	_move_clear(game,index,pile)
	# Real movement orders give the truck first access to the pile;
	# avoid assigning the same six units to walking miners concurrently.
	for i in game.sim.workers.size():
		var w:Dictionary=game.sim.workers[i]
		if w.vehicle=="" and w.state=="idle":
			game.hud.select_mode("dig");game.world.miner_pressed.emit(i)
			game.world.ground_command.emit(Vector2i(1,5) if w.cell.x>10 else Vector2i(20,5))
	var delivered_before:int=game.sim.truck_delivered
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index)
	_act(game,"collect",pile)
	var six:=false
	var max_units:=0
	for _frame in 900:
		game.sim.advance(.05);game._update_fog()
		max_units=maxi(max_units,game.sim.workers[index].cargo_units.size())
		if game.sim.workers[index].cargo_units.size()==6 and not six:
			six=true
			if DisplayServer.get_name()!="headless":
				var args:=OS.get_cmdline_user_args()
				if not args.is_empty() and args[-1].ends_with(".png"):
					game.world.vehicle_pressed.emit(index);game._process(0.0)
					var center:Vector3=game.world.fleets[index].global_position
					game.world.cam.fov=42
					game.world.cam.position=center+game.world.miners[index].global_basis*Vector3(2.4,2.4,-2.5)
					game.world.cam.look_at(center+Vector3(0,.35,0))
					game.world.refresh_cutaway()
					await process_frame
					await RenderingServer.frame_post_draw
					assert(root.get_texture().get_image().save_png(args[-1].get_basename()+"-Load.png")==OK)
		if six and game.sim.truck_delivered>=delivered_before+6 and game.sim.workers[index].state=="idle":break
	assert(six and game.sim.truck_delivered>=delivered_before+6,"max %d delivered %d pile %s state %s" % [max_units,game.sim.truck_delivered-delivered_before,game.sim.piles.get(pile,{}),game.sim.workers[index]])
	_move_clear(game,index,Vector2i(21,5))
	contacts=game.sim.geology_contacts()
	game.sim.request_dismount(index)
	var parked:Dictionary=game.sim.parked_vehicles[Vector2i(21,5)]
	# Modern M24 keeps a powered scanner live on the parked Truck. The
	# historical fixture below still checks that old equipment stays old.
	assert(not contacts.is_empty() and parked.upgraded and parked.engine_upgraded and parked.vehicle_scanner)
	assert(game.sim.parked_survey_radius(Vector2i(21,5))==4 and game.sim.geology_contacts()==contacts)
	game.hud.save_requested.emit();assert(Save.read_slot().version==Save.LAVA_MEAL_VERSION)
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	game._process(0.0)
	assert(game.world.parked[Vector2i(21,5)].get_node("TruckEngineKit").visible and game.world.parked[Vector2i(21,5)].get_node("TruckScanner").visible)
	game.sim.request_parked_board(index,Vector2i(21,5));_tick(game,3)
	assert(game.sim.workers[index].engine_upgraded and game.sim.workers[index].vehicle_upgraded and game.sim.workers[index].vehicle_scanner)
	assert(game.sim.geology_contacts()==contacts)
	assert(game.sim.request_return_vehicle(index))
	assert(not game.sim.workers[index].has("engine_upgraded") and not game.sim.workers[index].has("vehicle_scanner") and game.sim.geology_contacts().is_empty())
	# Genuine v251 pre-truck-change save: scanner remains, but old truck
	# movement and upgrade scope are not silently migrated.
	var old:=Save.read_slot("res://tests/fixtures/pre_truck_upgrades_m24_v44.rrs")
	assert(old.version==Save.DIGGER_SCANNER_VERSION and old.state.parked_vehicles[Vector2i(12,5)].vehicle_scanner)
	assert(game._restore_mission_slot(old) and not game.sim.classic_truck_upgrades() and game.sim.classic_digger_upgrades())
	assert(game.sim.vehicle_engine_cost({"vehicle":"small_truck"})==0 and game.sim.vehicle_scanner_cost({"vehicle":"small_truck"})==0)
	assert(game.world.parked[Vector2i(12,5)].get_node("DiggerScanner").visible)
	print("TRUCK_UPGRADES_OK paid 10+5+5, clear cell ",base," -> ",faster," actual seconds, independent scanner/cargo, real six-unit delivery, parked save/return, genuine v44")
	quit(0)

func _move_clear(game,index:int,target:Vector2i)->float:
	var initial:float=game.sim.elapsed_active_seconds()
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game.world.ground_command.emit(target)
	for _frame in 500:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].cell==target and game.sim.workers[index].state=="idle":break
	assert(game.sim.workers[index].cell==target and game.sim.workers[index].state=="idle")
	return (game.sim.elapsed_active_seconds()-initial)/game.BASE_GAME_PACE

func _act(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
