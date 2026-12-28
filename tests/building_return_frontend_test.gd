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
	assert(game.sim.classic_building_return() and game.sim.building_return_value(workshop)==Vector2i(20,3))
	assert(game.sim.building_return_value(game.sim.base)==Vector2i.ZERO)
	# Stop new autopickups, let actual already assigned trips finish.
	if game.sim.auto_collect:game.hud.priority_requested.emit("toggle_auto_collect")
	for _frame in 1600:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers.all(func(w):return w.state=="idle"):break
	_clear(game,workshop)
	var blocker:int=game.sim.workers.find_custom(func(w):return w.state=="idle" and w.vehicle=="")
	assert(blocker>=0)
	game.hud.select_mode("dig");game.world.miner_pressed.emit(blocker);game.world.ground_command.emit(Vector2i(2,6))
	for _frame in 500:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[blocker].cell==Vector2i(2,6) and game.sim.workers[blocker].state=="idle":break
	assert(game.sim.workers[blocker].cell==Vector2i(2,6))
	_act(game,"dig",workshop);game._process(0.0)
	assert(game.hud._return_action.visible and game.hud._return_action.disabled and game.sim.building_return_error(workshop).contains("Освободите"))
	_clear(game,workshop)
	var block_reason:String=game.sim.building_return_error(workshop)
	assert(block_reason.is_empty(),block_reason)
	_act(game,"dig",workshop);game._process(0.0)
	assert(game.hud._return_action.visible and not game.hud._return_action.disabled and game.hud._return_label.text=="20Р · 3 ЭК")
	var ore_before:int=game.sim.ore
	var ore_history:int=game.sim.expedition_ore_delivered()
	var build_history:int=game.sim.expedition_buildings_completed()
	var crystals_before:int=game.sim.crystals
	var credit:int=game.sim.delivered_crystals
	game.hud._return_action.pressed.emit()
	assert(not game.sim.structures.has(workshop) and game.sim.piles[workshop]=={"ore":20,"crystal":3,"return_crystal":3})
	assert(game.sim.ore==ore_before and game.sim.crystals==crystals_before and game.sim.delivered_crystals==credit)
	assert(game.sim.expedition_ore_delivered()==ore_history and game.sim.expedition_buildings_completed()==build_history and game.sim.expedition_economy_history.return_piles[workshop]==20)
	assert(game.world._building_departures.has(workshop))
	var ghost:Node3D=game.world._building_departures[workshop].ghost
	assert(ghost.is_visible_in_tree() and ghost.get_child_count()>0)
	game.sim.advance(.20);game._update_fog();game._process(0.0)
	assert(game.world._building_departures.has(workshop))
	var before_pose:=ghost.transform
	game._open_pause_menu();game.world.render(game.sim,.08);assert(ghost.transform==before_pose)
	game._close_pause_menu()
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty() and args[-1].ends_with(".png"):
		var center:=Vector3(workshop.x,.5,workshop.y)
		game.world.cam.position=center+Vector3(2.6,3.8,-2.8);game.world.cam.fov=42;game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.LAVA_MEAL_VERSION and not slot.state.structures.has(workshop) and slot.state.piles[workshop].return_crystal==3)
	var invalid:=slot.duplicate(true);invalid.state.structures[Vector2i(3,7)].building_paid=Vector2i(99,99);assert(not Save._validate(invalid))
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(not game.world._building_departures.has(workshop) and game.sim.piles[workshop].ore==20)
	game._process(0.0)
	assert(not game.world.buildings.has(workshop))
	if DisplayServer.get_name()!="headless" and not args.is_empty() and args[-1].ends_with(".png"):
		var center:=Vector3(workshop.x,.3,workshop.y)
		game.world.cam.position=center+Vector3(2.6,3.8,-2.8);game.world.cam.fov=42;game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-Materials.png"))==OK)
	assert(not game.sim.request_return_building(workshop))
	_act(game,"collect",workshop)
	for _frame in 2200:
		game.sim.advance(.05);game._update_fog()
		if not game.sim.piles.has(workshop) and game.sim.workers.all(func(w):return w.state=="idle"):break
	assert(game.sim.ore==ore_before+20 and game.sim.crystals==crystals_before+3 and game.sim.delivered_crystals==credit,str([game.sim.ore,game.sim.crystals,game.sim.delivered_crystals]))
	assert(game.sim.expedition_ore_delivered()==ore_history and not game.sim.expedition_economy_history.return_piles.has(workshop) and game.sim.expedition_economy_history.return_cargo.is_empty())
	# A returned generator genuinely removes electricity; the recovered
	# materials have to be collected before the power network is restored.
	var plant:=Vector2i(3,7)
	var support:=Vector2i(2,8)
	assert(game.sim.structures[support].powered and game.sim.building_return_value(plant)==Vector2i(2,1))
	_clear(game,plant)
	_act(game,"dig",plant);game._process(0.0)
	assert(game.hud._return_action.visible and not game.hud._return_action.disabled,game.sim.building_return_error(plant))
	game.hud._return_action.pressed.emit()
	assert(not game.sim.structures.has(plant) and not game.sim.structures[support].powered)
	var oxygen:float=game.sim.oxygen_remaining
	_tick(game,40);assert(game.sim.oxygen_remaining<oxygen)
	var original_credit:int=game.sim.delivered_crystals
	_act(game,"collect",plant)
	for _frame in 600:
		game.sim.advance(.05);game._update_fog()
		if not game.sim.piles.has(plant) and game.sim.workers.all(func(w):return w.state=="idle"):break
	assert(game.sim.delivered_crystals==original_credit)
	_clear(game,plant)
	_act(game,"power_station",plant)
	assert(game.sim.structures[plant].powered and game.sim.structures[support].powered)
	assert(game.sim.expedition_ore_delivered()==ore_history and game.sim.expedition_buildings_completed()==build_history+1)
	# Legacy actual fixture has no recorded purchase, therefore no invented refund.
	var old_path:="res://tests/fixtures/pre_dozer_cargo_m24_v49.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.DOZER_ENGINE_VERSION and game._restore_mission_slot(old))
		assert(not game.sim.classic_building_return() and game.sim.building_return_value(plant)==Vector2i.ZERO)
		assert(not game.sim.request_return_building(plant))
	print("BUILDING_RETURN_OK actual 20 ore 3 EC on floor, no duplicated credit; power loss/rebuild; old save; pause and visual reset")
	quit(0)

func _clear(game,cell:Vector2i)->void:
	var b:Dictionary=game.sim.structures.get(cell,{})
	var points:Array=game.sim._building_return_footprint(cell,b) if not b.is_empty() else [cell]
	for i in game.sim.workers.size():
		if game.sim.workers[i].vehicle=="" and game.sim.workers[i].state=="idle" and game.sim.workers[i].cell in points:
			game.hud.select_mode("dig");game.world.miner_pressed.emit(i);game.world.ground_command.emit(Vector2i(1,5))
			_tick(game,100)

func _act(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
