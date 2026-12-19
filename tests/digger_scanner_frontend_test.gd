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

	_act(game,"vehicle",pad)
	_tick(game,200)
	var index:int=game.sim.workers.find_custom(func(w):return w.vehicle=="small_digger")
	assert(index>=0 and game.sim.workers[index].state=="idle",game.sim.message)
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game._process(0.0)
	assert(game.hud._scanner_action.visible and game.hud._scanner_action.text=="За 5 руды")
	assert(game.sim.geology_contacts().is_empty())
	var budget:int=game.sim.ore
	assert(budget>=5)
	game.hud._scanner_action.pressed.emit()
	assert(game.sim.ore==budget-5 and game.sim.workers[index].scanner_upgrade_pending)
	game._process(0.0)
	game.hud._scanner_action.pressed.emit()
	assert(game.sim.ore==budget and not game.sim.workers[index].has("scanner_upgrade_pending"))
	game._process(0.0)
	game.hud._scanner_action.pressed.emit()
	for _frame in 200:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].path.is_empty() and game.sim.workers[index].progress>.2:break
	game._process(0.0)
	var job:Dictionary=game.sim.workers[index]
	assert(job.state=="upgrading_vehicle" and job.progress>.2)
	assert(game.sim.geology_contacts().is_empty())
	var prop:=game.world.buildings[workshop].node.get_node_or_null("WorkshopHoist/PickupMagnet/SuspendedScannerKit") as Node3D
	assert(prop!=null and prop.is_visible_in_tree())
	assert(not game.world.fleets[index].get_node("DiggerScanner").visible)
	game.sim.toggle_structure_power(workshop)
	var progress:float=job.progress
	_tick(game,40)
	assert(game.sim.workers[index].progress==progress)
	game.hud.save_requested.emit()
	var slot:=Save.read_slot()
	assert(slot.version==Save.LAVA_MEAL_VERSION and slot.state.workers[index].scanner_upgrade_pending)
	var invalid:=slot.duplicate(true);invalid.state.workers[index].engine_upgrade_pending=true
	assert(not Save._validate(invalid))
	invalid=slot.duplicate(true);invalid.state.workers[index].vehicle_scanner=true
	assert(not Save._validate(invalid))
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.workers[index].progress==progress and not game.sim.structures[workshop].powered)
	game.sim.toggle_structure_power(workshop)
	_tick(game,150)
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	assert(game.sim.workers[index].get("vehicle_scanner",false) and not game.sim.workers[index].has("engine_upgraded") and not game.sim.workers[index].has("vehicle_upgraded"))
	assert(game.hud._scanner_action.disabled and game.hud._scanner_action.text=="Улучшено" and not game.hud._engine_action.disabled and not game.hud._vehicle_action.disabled)
	var scanner:Node3D=game.world.fleets[index].get_node("DiggerScanner")
	var antenna:Node3D=scanner.get_node("ScannerAntenna")
	assert(scanner.visible)
	var angle:=antenna.rotation.y
	game.world.render(game.sim,.06)
	assert(antenna.rotation.y>angle+.05)
	game.world.animation_paused=true
	angle=antenna.rotation.y;game.world.render(game.sim,.05);assert(antenna.rotation.y==angle)
	game.world.animation_paused=false
	_move_clear(game,index,Vector2i(12,5))
	var hidden_before:Dictionary=game.sim.revealed.duplicate()
	var contacts:Dictionary=game.sim.geology_contacts()
	var expected:Dictionary={}
	for p in game.sim.cells:
		if (p-Vector2i(12,5)).length_squared()<=16:
			if game.sim.cells[p] in ["ore","crystal"]:expected[p]=game.sim.cells[p]
			elif game.sim.recharge_cells.has(p):expected[p]="recharge"
	assert(contacts==expected and not contacts.is_empty() and hidden_before==game.sim.revealed)
	assert(contacts.keys().any(func(p):return not hidden_before.has(p)),"must see a real hidden deposit: %s" % [contacts])
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	for dimensions in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720)]:
		root.size=dimensions;await process_frame;await process_frame
		game.hud.render(game.sim)
		assert(root.get_visible_rect().grow(.5).encloses(game.hud._scanner_action.get_global_rect()))
		assert(not game.hud._scanner_action.get_global_rect().intersects(game.hud._engine_action.get_global_rect()))
		assert(not game.hud._inspection.get_global_rect().intersects(game.hud._foot.get_global_rect()))
	if DisplayServer.get_name()!="headless":
		var args:=OS.get_cmdline_user_args()
		if not args.is_empty() and args[-1].ends_with(".png"):
			game._view_action("radar")
			game.radar.render(game.sim,.15)
			var center:=Vector3(12,.52,5)
			game.world.cam.fov=42
			game.world.cam.position=center+game.world.miners[index].global_basis*Vector3(2.30,2.65,-2.5)
			game.world.cam.look_at(center)
			game.world.refresh_cutaway()
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.sim.request_dismount(index)
	assert(game.sim.parked_vehicles[Vector2i(12,5)].vehicle_scanner and game.sim.geology_contacts().is_empty())
	game.hud.save_requested.emit();slot=Save.read_slot();assert(slot.version==Save.LAVA_MEAL_VERSION)
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	game._process(0.0)
	assert(game.world.parked[Vector2i(12,5)].get_node("DiggerScanner").visible)
	game.sim.request_parked_board(index,Vector2i(12,5))
	_tick(game,3);game._process(0.0)
	assert(game.sim.workers[index].vehicle_scanner and game.sim.geology_contacts()==contacts)
	assert(game.sim.request_return_vehicle(index))
	assert(not game.sim.workers[index].has("vehicle_scanner") and game.sim.geology_contacts().is_empty())
	print("DIGGER_SCANNER_OK actual M24 paid 5, cancel, power pause, real radius4 ",contacts,", unchanged fog, active antenna pause, parked save/board and return")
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
