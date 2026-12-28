extends SceneTree

const Game := preload("res://game/main.tscn")
const Sim := preload("res://game/mine_sim.gd")
const Save := preload("res://game/mission_save.gd")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name()!="headless": root.size=Vector2i(1280,720)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m24")
	var super_pad := Vector2i(3,9)
	var support := Vector2i(2,7)
	for order in [["reinforce",5,7],["power_station",3,7],["support_station",2,7],["teleport_pad",2,6],["upgrade",2,7],["energy_fence",4,8]]:
		_action(game,order[0],Vector2i(order[1],order[2]))
	_tick(game,105)
	_action(game,"dig",support)
	game.hud._transport_action.pressed.emit()
	for seam in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(10,2),
			Vector2i(12,2),Vector2i(3,4),Vector2i(5,4),Vector2i(7,4)]:
		_action(game,"dig",seam)
	_tick(game,685)
	assert(game.sim.crystals >= 8 and game.sim.workers.any(func(w): return w.get("driver",false)))
	for i in game.sim.workers.size():
		if game.sim.workers[i].cell == super_pad:
			game.world.miner_pressed.emit(i)
			game.world.ground_command.emit(Vector2i(1,8))
			_tick(game,120)
	for tile in [Vector2i(4,9),Vector2i(4,10)]:
		for i in game.sim.workers.size():
			if game.sim.workers[i].cell in [tile,Vector2i(3,10),super_pad]:
				_action(game,"dig",game.sim.workers[i].cell)
				game.world.miner_pressed.emit(i)
				game.world.ground_command.emit(Vector2i(1,8))
				_tick(game,100)
		_action(game,"road",tile)
		assert(game.sim.roads.get(tile,false),"%s %s stock %s" % [tile,game.sim.message,game.sim.ore])
	_action(game,"super_teleport",super_pad)
	assert(game.sim.structures.get(super_pad,{}).has("super_facing"),game.sim.message)
	assert(game.sim.structures.get(super_pad,{}).get("powered",false),"%s %s" % [game.sim.message,game.sim.structures])
	_action(game,"vehicle_loader_dozer",super_pad)
	_tick(game,150)
	var index:int=game.sim.workers.find_custom(func(w):return w.vehicle=="loader_dozer")
	assert(index>=0 and game.sim.workers[index].driver,game.sim.message)
	var workshop:=Vector2i(4,7)
	var bay:=Vector2i(4,6)
	for cell in [Vector2i(7,6),Vector2i(11,6),Vector2i(5,11),Vector2i(6,11),Vector2i(7,11),Vector2i(9,11),Vector2i(11,11),Vector2i(4,16),Vector2i(7,16),Vector2i(13,5),Vector2i(11,4)]:
		_action(game,"dig",cell)
	_tick(game,700)
	for cell in [Vector2i(7,6),Vector2i(11,6),Vector2i(16,5)]:
		_action(game,"collect",cell)
	_tick(game,280)
	for i in game.sim.workers.size():
		if game.sim.workers[i].cell in [Vector2i(3,6),bay] and game.sim.workers[i].vehicle=="":
			game.hud.select_mode("dig");game.world.miner_pressed.emit(i)
			game.world.ground_command.emit(Vector2i(2,5));_tick(game,80)
	for road in [Vector2i(3,6),bay]:
		_action(game,"road",road)
		assert(game.sim.roads.get(road,false),game.sim.message)
	game.hud.select_mode("upgrade_station")
	while game._dock_facing!=Vector2i.UP:game.hud.dock_orientation_requested.emit()
	_action(game,"upgrade_station",workshop)
	assert(game.sim.structures.get(workshop,{}).get("powered",false),game.sim.message)
	# Pay from real ore brought back from the hidden eastern reserve. No
	# stock injection: open the second gate, then let miners haul the pile.
	_action(game,"dig",Vector2i(22,5))
	for _frame in 2400:
		game.sim.advance(.05);game._update_fog()
		if game.sim.ore>=25:break
	print("DOZER stocks after eastern reserve ",game.sim.ore," air ",game.sim.oxygen_remaining)
	assert(game.sim.cells[Vector2i(22,5)]=="floor" and game.sim.revealed.has(Vector2i(24,5)))
	_move(game,index,Vector2i(5,5))
	var baseline:=_move(game,index,Vector2i(6,5))
	_move(game,index,Vector2i(5,5))
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	assert(game.hud._engine_action.visible and game.hud._engine_action.text=="За 20 руды" and game.hud._scanner_action.visible)
	assert(game.sim.geology_contacts().is_empty())
	var budget:int=game.sim.ore
	assert(budget>=25,"Need genuine ore for both upgrades: %s"%budget)
	game.hud._engine_action.pressed.emit()
	assert(game.sim.ore==budget-20 and game.sim.workers[index].engine_upgrade_pending)
	game._process(0.0);game.hud._engine_action.pressed.emit();assert(game.sim.ore==budget)
	game._process(0.0);game.hud._engine_action.pressed.emit()
	for _frame in 500:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].path.is_empty() and game.sim.workers[index].progress>.2:break
	game._process(0.0)
	assert(game.world.buildings[workshop].node.get_node("WorkshopHoist/PickupMagnet/SuspendedEngineKit").is_visible_in_tree())
	assert(not game.world.fleets[index].get_node("DozerEngineKit").visible)
	game.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.LAVA_MEAL_VERSION and slot.state.workers[index].engine_upgrade_pending)
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	_tick(game,200);game.world.vehicle_pressed.emit(index);game._process(0.0)
	assert(game.sim.workers[index].engine_upgraded and not game.sim.workers[index].has("vehicle_scanner"))
	var model:Node3D=game.world.fleets[index]
	assert(model.get_node("DozerSpoiler").visible and model.get_node("DozerEngineKit").visible)
	assert(game.sim.geology_contacts().is_empty())
	_move(game,index,Vector2i(5,5))
	var accelerated:=_move(game,index,Vector2i(6,5),true)
	print("DOZER speed ",baseline," → ",accelerated)
	assert(baseline>=2.0 and baseline<2.2 and accelerated>=1.2 and accelerated<=1.4)
	game._process(0.0);game.world.vehicle_pressed.emit(index)
	game.hud._scanner_action.pressed.emit()
	assert(game.sim.workers[index].scanner_upgrade_pending)
	for _frame in 800:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].state=="idle" and game.sim.workers[index].get("vehicle_scanner",false):break
	assert(game.sim.workers[index].engine_upgraded and game.sim.workers[index].vehicle_scanner)
	_move(game,index,Vector2i(12,5))
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	model=game.world.fleets[index]
	assert(model.get_node("DozerSpoiler").visible and model.get_node("DozerEngineKit").visible and model.find_child("DozerScanner",true,false).visible)

	# A fresh actual paid truck will return a two-crystal receipt pile. This
	# proves two genuine resources, not just a visual mesh or debug stock.
	assert(game.sim.ore>=5 and not game.sim.workers[index].get("vehicle_upgraded",false))
	assert(game.hud._vehicle_action.text=="За 5 руды" and game.hud._vehicle_info.text=="Кузова: 0 → 2")
	if game.sim.auto_collect:game.hud.priority_requested.emit("toggle_auto_collect")
	_action(game,"dig",Vector2i(2,7));game.hud._transport_action.pressed.emit();_tick(game,120)
	_action(game,"vehicle_truck",Vector2i(2,6));_tick(game,180)
	var truck:int=game.sim.workers.find_custom(func(w):return w.vehicle=="small_truck")
	assert(truck>=0 and game.sim.workers[truck].state=="idle",game.sim.message)
	_move(game,truck,Vector2i(11,5))
	assert(game.sim.request_return_vehicle(truck))
	assert(game.sim.piles[Vector2i(11,5)].crystal==2)
	# With no paid cargo bins, even a marked real pile must not assign the
	# loader. Other workers are free to collect it, so do not mark it yet.
	assert(not game.sim.dozer_has_cargo_kit(game.sim.workers[index]))
	if "field-bare" in OS.get_cmdline_user_args():
		game.hud.save_requested.emit();assert(Save.read_slot().state.workers[index].vehicle=="loader_dozer")
		print("DOZER_FIELD_BARE_READY real two-receipt pile; unmodified loader");quit();return
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	budget=game.sim.ore
	game.hud._vehicle_action.pressed.emit()
	assert(game.sim.ore==budget-5 and game.sim.workers[index].state=="upgrading_vehicle")
	game._process(0.0);assert(game.hud._vehicle_action.text=="Отменить")
	game.hud._vehicle_action.pressed.emit();assert(game.sim.ore==budget and game.sim.workers[index].state=="idle")
	game._process(0.0);game.hud._vehicle_action.pressed.emit()
	for _frame in 800:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].path.is_empty() and game.sim.workers[index].progress>.2:break
	game._process(0.0)
	assert(game.world.buildings[workshop].node.get_node("WorkshopHoist/PickupMagnet/SuspendedCargoKit").is_visible_in_tree())
	assert(not game.world.fleets[index].get_node("DozerCargoKit").visible)
	game.hud.save_requested.emit();slot=Save.read_slot()
	assert(slot.version==Save.LAVA_MEAL_VERSION and slot.state.workers[index].state=="upgrading_vehicle" and not slot.state.workers[index].get("vehicle_upgraded",false))
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	_tick(game,200);assert(game.sim.dozer_has_cargo_kit(game.sim.workers[index]))
	if "field-equipped" in OS.get_cmdline_user_args():
		game.hud.save_requested.emit();assert(Save.read_slot().state.workers[index].vehicle_upgraded and not game.sim.auto_collect)
		print("DOZER_FIELD_EQUIPPED_READY real 5 ore paid, workshop finished, two receipts in gallery");quit();return
	_move(game,index,Vector2i(11,5))
	# Keep other miners occupied with legal group movement while the loader
	# is already at the cargo. A normal priority click reserves actual units.
	for j in game.sim.workers.size():
		if j==index or game.sim.workers[j].vehicle!="" or game.sim.workers[j].state!="idle":continue
		game.hud.select_mode("dig");game.world.miner_pressed.emit(j);game.world.ground_command.emit(Vector2i(1,1))
	_action(game,"collect",Vector2i(11,5))
	var found:=false
	for _frame in 180:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].cargo_units.size()==2:found=true;break
	assert(found,"Actual dozer load: %s pile %s"%[game.sim.workers[index],game.sim.piles])
	assert(game.sim.workers[index].cargo_units==["crystal","crystal"] and game.sim.workers[index].refund_crystals==2)
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game._process(0.0)
	model=game.world.fleets[index]
	assert(model.get_node("DozerCargoKit/DozerFreight0").visible and model.get_node("DozerCargoKit/DozerFreight1").visible)
	assert("2/2" in game.hud._scout_status.text)
	assert(model.get_node("DozerEngineKit").visible and model.find_child("DozerScanner",true,false).visible)
	# The new paid field-recall option is independent from dismount and automatic delivery.
	assert(game.sim.can_return_vehicle(index)==game.sim.resource_priority.get("dozer_cargo_recall",false))
	game.sim.request_dismount(index);assert(game.sim.workers[index].vehicle=="loader_dozer")
	game.hud.save_requested.emit();slot=Save.read_slot()
	assert(slot.state.workers[index].cargo_units==["crystal","crystal"])
	var invalid:=slot.duplicate(true);invalid.state.workers[index].cargo_units.append("crystal");assert(not Save._validate(invalid))
	invalid=slot.duplicate(true);invalid.state.workers[index].erase("vehicle_upgraded");assert(not Save._validate(invalid))
	var before_crystals:int=game.sim.crystals
	var before_credit:int=game.sim.delivered_crystals
	game.hud.menu_requested.emit();game.menu.continue_requested.emit();game._process(0.0)
	assert(game.world.fleets[index].get_node("DozerCargoKit/DozerFreight1").visible)
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game._process(0.0)
	assert("2/2" in game.hud._scout_status.text)
	if DisplayServer.get_name()!="headless":
		var args:=OS.get_cmdline_user_args()
		if not args.is_empty() and args[-1].ends_with(".png"):
			game._view_action("radar");game.radar.render(game.sim,.15)
			var pos:Vector2=game.sim.workers[index].pos
			var center:=Vector3(pos.x,.70,pos.y)
			var camera_point:Vector3=center+game.world.miners[index].global_basis*Vector3(2.4,3.1,-2.8)
			var dish:Node3D=game.world.fleets[index].find_child("ScannerAntenna",true,false)
			for _frame in 100:
				if dish.global_basis.z.normalized().dot((camera_point-dish.global_position).normalized())>.62:break
				game.world.render(game.sim,.06)
			game.world.cam.position=camera_point;game.world.cam.fov=40;game.world.cam.look_at(center);game.world.refresh_cutaway()
			await process_frame;await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	for _frame in 800:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].state=="idle":break
	assert(game.sim.crystals==before_crystals+2 and game.sim.delivered_crystals==before_credit and game.sim.workers[index].cargo_units.is_empty())
	game._process(0.0);assert(game.world.fleets[index].get_node_or_null("DozerCargoKit/DozerFreight1")==null)
	# Also validate the original automatic pickup behavior with ordinary
	# ore mined from an actual deposit rather than only refund crystals.
	var ore_cell:=Vector2i(25,8)
	assert(game.sim.cells[ore_cell]=="ore" and game.sim.revealed.has(ore_cell))
	_action(game,"dig",ore_cell)
	for _frame in 1800:
		game.sim.advance(.05);game._update_fog()
		if game.sim.piles.get(ore_cell,{}).get("ore",0)>0:break
	assert(game.sim.piles.get(ore_cell,{}).get("ore",0)>0,game.sim.message)
	_move(game,index,ore_cell)
	assert(not game.sim.auto_collect)
	var old_ore:int=game.sim.ore
	game.hud.priority_requested.emit("toggle_auto_collect")
	var got_ore:=false
	for _frame in 180:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].cargo_units.has("ore"):got_ore=true;break
	assert(got_ore,"Upgraded dozer must participate in automatic collection")
	game.hud.priority_requested.emit("toggle_auto_collect")
	for _frame in 1800:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].state=="idle":break
	assert(game.sim.ore==old_ore+1 and game.sim.workers[index].cargo_units.is_empty())
	_move(game,index,Vector2i(12,5))
	game.sim.request_dismount(index)
	assert(game.sim.parked_vehicles[Vector2i(12,5)].upgraded and game.sim.parked_vehicles[Vector2i(12,5)].vehicle_scanner and game.sim.parked_vehicles[Vector2i(12,5)].engine_upgraded)
	game.hud.save_requested.emit();assert(Save.read_slot().version==Save.LAVA_MEAL_VERSION)
	game.hud.menu_requested.emit();game.menu.continue_requested.emit();game._process(0.0)
	assert(game.world.parked[Vector2i(12,5)].get_node("DozerCargoKit").visible)
	game.sim.request_parked_board(index,Vector2i(12,5));_tick(game,3)
	assert(game.sim.dozer_has_cargo_kit(game.sim.workers[index]))
	assert(game.sim.request_return_vehicle(index))
	var old_path:="res://tests/fixtures/pre_dozer_cargo_m24_v49.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.DOZER_ENGINE_VERSION and game._restore_mission_slot(old))
		assert(not game.sim.classic_dozer_cargo() and game.sim.classic_dozer_engine())
	print("DOZER_CARGO_OK actual paid 5, two returned crystals carried without duplicate objective credit, automatic ordinary ore, real two bins, saved loaded and parked")
	quit(0)

func _action(game, mode:String, cell:Vector2i)->void:
	game.hud.select_mode(mode);game.world.tile_pressed.emit(cell)

func _move(game,index:int,cell:Vector2i,check_motion:=false)->float:
	var start:float=game.sim.elapsed_active_seconds()
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game.world.ground_command.emit(cell)
	var moving_fan:=false
	for _frame in 1200:
		game.sim.advance(.05);game._update_fog()
		if check_motion:
			game.world.render(game.sim,.05)
			var kit:Node3D=game.world.fleets[index].get_node("DozerEngineKit")
			if float(kit.get_meta("rpm",0.))>2.0:moving_fan=true
		if game.sim.workers[index].cell==cell and game.sim.workers[index].state=="idle":break
	assert(game.sim.workers[index].cell==cell and game.sim.workers[index].state=="idle",game.sim.message)
	if check_motion:
		assert(moving_fan)
		var kit:Node3D=game.world.fleets[index].get_node("DozerEngineKit")
		var rotor:Node3D=kit.get_node("DozerFan0")
		game.world.animation_paused=true;var pose:=rotor.transform;game.world.render(game.sim,.06);assert(rotor.transform==pose)
		game.world.animation_paused=false
		for _frame in 80:game.world.render(game.sim,.06)
		assert(float(kit.get_meta("rpm",1.))==0.0)
	return (game.sim.elapsed_active_seconds()-start)/game.BASE_GAME_PACE

func _tick(game,frames:int)->void:
	for i in frames:
		game.sim.advance(.05)
		if i%6==0:game._update_fog()
	game._update_fog()
