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
	_action(game,"vehicle_chrome_crusher",super_pad)
	assert(not game.sim.workers.any(func(w): return w.boarding_vehicle == "chrome_crusher"))
	_action(game,"upgrade",super_pad)
	_action(game,"vehicle_chrome_crusher",super_pad)
	_tick(game,125)
	var index: int = game.sim.workers.find_custom(func(w): return w.vehicle == "chrome_crusher")
	assert(index >= 0 and game.sim.structures[super_pad].level == 2 and game.sim.workers[index].driver,
		"crusher unavailable: %s (%d crystals; structure %s)" % [game.sim.message,game.sim.crystals,game.sim.structures.get(super_pad,{})])
	var workshop := Vector2i(4,7)
	var bay := Vector2i(4,6)
	# Open the actual ore deposits and route one powered workshop beside the plant.
	for cell in [Vector2i(7,6),Vector2i(11,6),Vector2i(5,11),Vector2i(6,11),Vector2i(7,11),
			Vector2i(9,11),Vector2i(11,11),Vector2i(4,16),Vector2i(7,16),Vector2i(13,5),Vector2i(11,4)]:
		_action(game,"dig",cell)
	_tick(game,700)
	for cell in [Vector2i(7,6), Vector2i(11,6),Vector2i(16,5)]:
		_action(game,"collect",cell)
	_tick(game,280)
	# Move crew away from the roads while building the service route.
	for i in game.sim.workers.size():
		if game.sim.workers[i].cell in [Vector2i(3,6),bay] and game.sim.workers[i].vehicle=="":
			game.hud.select_mode("dig");game.world.miner_pressed.emit(i)
			game.world.ground_command.emit(Vector2i(2,5));_tick(game,80)
	for road in [Vector2i(3,6),bay]:
		_action(game,"road",road)
		assert(game.sim.roads.get(road,false),"road %s: %s %s" % [road,game.sim.message,game.sim.roads])
	game.hud.select_mode("upgrade_station")
	while game._dock_facing!=Vector2i.UP: game.hud.dock_orientation_requested.emit()
	_action(game,"upgrade_station",workshop)
	assert(game.sim.structures.get(workshop,{}).get("powered",false),game.sim.message)
	_action(game,"dig",support)
	game.hud._transport_action.pressed.emit()
	_tick(game,100)
	_move(game,index,Vector2i(3,5))
	_action(game,"vehicle_loader_dozer",super_pad)
	_tick(game,150)
	var grinder: int = game.sim.workers.find_custom(func(w): return w.vehicle=="loader_dozer")
	assert(grinder>=0,game.sim.message)

	var i:=grinder
	assert(game.sim.geology_contacts().is_empty())
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(i);game._process(0.0)
	assert(game.hud._scanner_action.visible and game.hud._scanner_action.text=="За 5 руды" and game.hud._scanner_info.text=="Сканер: 5 кл.")
	var budget:int=game.sim.ore
	assert(budget>=5)
	game.hud._scanner_action.pressed.emit()
	assert(game.sim.ore==budget-5 and game.sim.workers[i].scanner_upgrade_pending)
	game._process(0.0);game.hud._scanner_action.pressed.emit()
	assert(game.sim.ore==budget)
	game._process(0.0);game.hud._scanner_action.pressed.emit()
	for _frame in 500:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[i].path.is_empty() and game.sim.workers[i].progress>.2:break
	game._process(0.0)
	assert(game.world.buildings[workshop].node.get_node("WorkshopHoist/PickupMagnet/SuspendedScannerKit").is_visible_in_tree())
	game.hud.save_requested.emit();assert(Save.read_slot().version==Save.LAVA_MEAL_VERSION)
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	_tick(game,200);game.world.vehicle_pressed.emit(i);game._process(0.0)
	assert(game.sim.workers[i].vehicle_scanner and not game.sim.workers[i].get("vehicle_upgraded",false))
	assert(game.hud._scanner_action.disabled and game.hud._vehicle_action.text=="За 5 руды")
	var scan:=game.world.fleets[i].find_child("DozerScanner",true,false) as Node3D
	assert(scan!=null and scan.visible and scan.get_parent()==game.world.fleets[i])
	_move(game,i,Vector2i(21,5))
	var contacts:Dictionary=game.sim.geology_contacts()
	var expected:Dictionary={}
	for p in game.sim.cells:
		if (p-Vector2i(21,5)).length_squared()<=25:
			if game.sim.cells[p] in ["ore","crystal"]:expected[p]=game.sim.cells[p]
			elif game.sim.recharge_cells.has(p):expected[p]="recharge"
	var fog:Dictionary=game.sim.revealed.duplicate()
	assert(contacts==expected and not contacts.is_empty() and contacts.keys().any(func(p):return not fog.has(p)),"contacts %s expected %s hidden %s cell %s" % [contacts,expected,contacts.keys().filter(func(p):return not fog.has(p)),game.sim.workers[i].cell])
	assert(game.sim.revealed==fog)
	game.world.vehicle_pressed.emit(i);game._process(0.0)
	if DisplayServer.get_name()!="headless":
		var args:=OS.get_cmdline_user_args()
		if not args.is_empty() and args[-1].ends_with(".png"):
			game._view_action("radar");game.radar.render(game.sim,.15)
			var center:=Vector3(21,.68,5)
			var camera_point:Vector3=center+game.world.miners[i].global_basis*Vector3(2.6,3.0,-3.3)
			# Advance only presentation of the real installed scanner. Show its
			# actual rotating face in the camera without moving hidden deposits.
			var dish:Node3D=scan.get_node("ScannerAntenna")
			for _frame in 90:
				var to_cam:Vector3=(camera_point-dish.global_position).normalized()
				if dish.global_basis.z.normalized().dot(to_cam)>.62:break
				game.world.render(game.sim,.06)
			game.world.cam.position=camera_point
			game.world.cam.fov=43
			game.world.cam.look_at(center)
			game.world.refresh_cutaway()
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.sim.request_dismount(i)
	assert(game.sim.parked_vehicles[Vector2i(21,5)].vehicle_scanner and game.sim.geology_contacts().is_empty())
	game.hud.save_requested.emit();assert(Save.read_slot().version==Save.LAVA_MEAL_VERSION)
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	game._process(0.0)
	assert(game.world.parked[Vector2i(21,5)].find_child("DozerScanner",true,false).visible)
	game.sim.request_parked_board(i,Vector2i(21,5));_tick(game,3)
	assert(game.sim.workers[i].vehicle_scanner and game.sim.geology_contacts()==contacts)
	assert(game.sim.request_return_vehicle(i) and game.sim.geology_contacts().is_empty())
	var old_path:="res://tests/fixtures/pre_dozer_upgrades_m24_v47.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.HOVER_UPGRADES_VERSION and game._restore_mission_slot(old))
		assert(not game.sim.classic_dozer_upgrades() and game.sim.classic_hover_upgrades())
	print("DOZER_SCANNER_OK actual M24 paid 5, no cargo kit, five-tile real hidden deposits, pending save, park/board and return")
	quit(0)

func _action(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _move(game, index: int, cell: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	game.world.ground_command.emit(cell)
	for i in 1500:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].cell==cell and game.sim.workers[index].state=="idle":break
	assert(game.sim.workers[index].cell==cell and game.sim.workers[index].state=="idle")

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
