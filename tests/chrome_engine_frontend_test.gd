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
	# Quiet the actual mining tasks, then seed only the focused test's budget.
	_tick(game,250)
	game.sim.ore=maxi(40,game.sim.ore)
	_move(game,index,Vector2i(3,5))
	var target:=Vector2i(4,5)
	assert(game.sim.cells[target]=="floor")
	var before_time:=_measure(game,index,target)
	_move(game,index,Vector2i(3,5))
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	assert(game.hud._engine_action.visible and game.hud._engine_action.text=="За 15 руды")
	var budget:int=game.sim.ore
	# Buy drill first; engine remains a separate purchase.
	game.hud._vehicle_action.pressed.emit()
	assert(game.sim.ore==budget-20 and not game.sim.workers[index].has("engine_upgrade_pending"))
	_tick(game,250);game._process(0.0)
	assert(game.sim.workers[index].get("vehicle_upgraded",false) and not game.sim.workers[index].get("engine_upgraded",false))
	_move(game,index,Vector2i(3,5))
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	budget=game.sim.ore
	game.hud._engine_action.pressed.emit()
	assert(game.sim.ore==budget-15 and game.sim.workers[index].get("engine_upgrade_pending",false))
	game._process(0.0)
	assert(game.hud._engine_action.text=="Отменить")
	game.hud._engine_action.pressed.emit()
	assert(game.sim.ore==budget and not game.sim.workers[index].has("engine_upgrade_pending") and game.sim.workers[index].get("vehicle_upgraded",false))
	game._process(0.0)
	assert(game.hud._engine_action.text=="За 15 руды")
	# Resume mid-fitting, including an independently installed drill.
	game.hud._engine_action.pressed.emit()
	for _frame in 250:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].path.is_empty() and game.sim.workers[index].progress>.2:break
	var w:Dictionary=game.sim.workers[index]
	assert(w.cell==bay and w.state=="upgrading_vehicle" and w.progress>.2)
	game._process(0.0)
	var hoist:Node3D=game.world.buildings[workshop].node.get_node("WorkshopHoist")
	var held:=hoist.get_node_or_null("PickupMagnet/SuspendedEngineKit") as Node3D
	assert(held!=null and held.is_visible_in_tree() and not game.world.fleets[index].find_child("EngineKit",true,false).visible)
	var progress:float=w.progress
	game.hud.save_requested.emit()
	var slot:=Save.read_slot()
	assert(slot.version==Save.LAVA_MEAL_VERSION and slot.state.workers[index].engine_upgrade_pending)
	# Bad combinations can't masquerade as an installed or pending upgrade.
	var invalid:=slot.duplicate(true)
	invalid.state.workers[index].engine_upgraded=true
	assert(not Save._validate(invalid))
	invalid=slot.duplicate(true);invalid.version=Save.CLASSIC_GRINDER_VERSION
	assert(not Save._validate(invalid))
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.current_id=="m24" and is_equal_approx(game.sim.workers[index].progress,progress))
	game._process(0.0)
	assert(game.world.buildings[workshop].node.get_node("WorkshopHoist/PickupMagnet/SuspendedEngineKit").is_visible_in_tree())
	_tick(game,180);game._process(0.0)
	w=game.sim.workers[index]
	assert(w.engine_upgraded and w.vehicle_upgraded and not w.has("engine_upgrade_pending"))
	_move(game,index,Vector2i(3,5))
	var after_time:=_measure(game,index,target)
	assert(before_time>3.2 and before_time<3.6 and after_time>1.5 and after_time<1.85, "%s -> %s" % [before_time,after_time])
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	assert(game.hud._engine_action.text=="Улучшено" and game.hud._engine_action.disabled)
	var rig:Node3D=game.world.fleets[index]
	assert(rig.find_child("EngineKit",true,false).is_visible_in_tree() and rig.find_child("DrillHeadRight",true,false).is_visible_in_tree())
	var after_slot:=Save.capture("m24",game.sim)
	assert(Save._validate(after_slot))
	assert(game._restore_mission_slot(after_slot))
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	assert(game.world.fleets[index].find_child("EngineKit",true,false).is_visible_in_tree())
	for dimensions in [Vector2i(800,480), Vector2i(1024,600), Vector2i(1280,720)]:
		root.size=dimensions
		await process_frame
		await process_frame
		game.hud.render(game.sim)
		var engine_row:Rect2=game.hud._engine_action.get_global_rect()
		assert(root.get_visible_rect().grow(.5).encloses(engine_row))
		assert(not engine_row.intersects(game.hud._vehicle_action.get_global_rect()))
		assert(not game.hud._inspection.get_global_rect().intersects(game.hud._foot.get_global_rect()))
	if DisplayServer.get_name()!="headless":
		var args:=OS.get_cmdline_user_args()
		if not args.is_empty() and args[-1].ends_with(".png"):
			var center:=Vector3(float(target.x),.65,float(target.y))
			game.world.cam.position=center+Vector3(1.7,2.4,-2.8)
			game.world.cam.look_at(center)
			game.world.refresh_cutaway()
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	var old:=Save.read_slot("res://tests/fixtures/pre_heavy_pace_m24_v41.rrs")
	assert(game._restore_mission_slot(old))
	index=game.sim.workers.find_custom(func(worker):return worker.vehicle=="chrome_crusher")
	game.world.vehicle_pressed.emit(index);game._process(0.0)
	assert(not game.hud._engine_action.visible and not game.sim.can_upgrade_chrome_engine(game.sim.workers[index]))
	print("CHROME_ENGINE_OK actual clear cell ",before_time," -> ",after_time," seconds, 15 ore, independent second drill, cancellation, current schema continue, old v41")
	quit(0)

func _measure(game,index:int,target:Vector2i)->float:
	var initial:float=game.sim.elapsed_active_seconds()
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game.world.ground_command.emit(target)
	assert(game.sim.workers[index].state=="direct_move")
	for _i in 200:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].cell==target and game.sim.workers[index].state=="idle":break
	assert(game.sim.workers[index].cell==target and game.sim.workers[index].state=="idle")
	return (game.sim.elapsed_active_seconds()-initial)/game.BASE_GAME_PACE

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
