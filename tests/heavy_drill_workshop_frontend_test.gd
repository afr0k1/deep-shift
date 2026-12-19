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
	_action(game,"vehicle_grinder",super_pad)
	_tick(game,150)
	var grinder: int = game.sim.workers.find_custom(func(w): return w.vehicle=="granite_grinder")
	assert(grinder>=0,game.sim.message)
	# Seed only this focused QA budget; both orders and payments then use live campaign rules.
	game.sim.ore=maxi(45,game.sim.ore)
	for i in [index,grinder]:
		game.hud.select_mode("dig")
		game.world.vehicle_pressed.emit(i)
		game._process(0.0)
		var rig:Node3D=game.world.fleets[i]
		var chrome:bool=i==index
		var second: String="DrillHeadRight" if chrome else "BitRight"
		assert(rig.find_child(second,true,false)==null and game.hud._vehicle_action.text=="За 20 руды")
		var before:int=game.sim.ore
		assert(before>=20,"ore shortage after actual mining: %d" % before)
		game.hud._vehicle_action.pressed.emit()
		assert(game.sim.ore==before-20 and game.sim.workers[i].state=="upgrading_vehicle",game.sim.message)
		for _frame in 230:
			game.sim.advance(.05);game._update_fog()
			var w:Dictionary=game.sim.workers[i]
			if w.path.is_empty() and w.progress>.2:break
		assert(game.sim.workers[i].cell==bay and game.sim.workers[i].state=="upgrading_vehicle")
		game._process(0.0)
		var hoist:Node3D=game.world.buildings[workshop].node.get_node("WorkshopHoist")
		var held:=hoist.get_node_or_null("PickupMagnet/SuspendedDrillKit") as Node3D
		assert(held!=null and held.is_visible_in_tree() and not game.sim.workers[i].get("vehicle_upgraded",false))
		assert(held.global_position.y<hoist.magnet.global_position.y)
		if chrome and DisplayServer.get_name()!="headless":
			var args:=OS.get_cmdline_user_args()
			if not args.is_empty() and args[-1].ends_with(".png"):
				var center:Vector3=hoist.magnet.global_position-Vector3(0,.15,0)
				game.world.cam.position=center+Vector3(-1.55,2.7,-2.1)
				game.world.cam.look_at(center)
				game.world.refresh_cutaway()
				await process_frame
				await RenderingServer.frame_post_draw
				assert(root.get_texture().get_image().save_png(args[-1].get_basename()+"-Bay.png")==OK)
		var progress:float=game.sim.workers[i].progress
		game.hud.save_requested.emit();assert(not Save.read_slot().is_empty())
		game.hud.menu_requested.emit();game.menu.continue_requested.emit()
		assert(game.current_id=="m24" and is_equal_approx(game.sim.workers[i].progress,progress))
		game._process(0.0)
		var resumed:Node3D=game.world.buildings[workshop].node.get_node("WorkshopHoist/PickupMagnet/SuspendedDrillKit")
		assert(resumed.is_visible_in_tree() and not game.sim.workers[i].get("vehicle_upgraded",false))
		_tick(game,180);game._process(0.0)
		var finished_hoist:Node3D=game.world.buildings[workshop].node.get_node("WorkshopHoist")
		assert(finished_hoist.held==null or not finished_hoist.held.is_visible_in_tree())
		var after:Dictionary=game.sim.workers[i]
		var twin:=game.world.fleets[i].find_child(second,true,false) as Node3D
		assert(after.vehicle_upgraded and twin!=null and twin.is_visible_in_tree())
		var hard:=Vector2i(10,6)
		var bare:=after.duplicate(true);bare.erase("vehicle_upgraded")
		bare.target=hard
		var installed:=after.duplicate(true);installed.target=hard
		var ratio:float=game.sim._dig_duration(installed)/game.sim._dig_duration(bare)
		assert(is_equal_approx(ratio,.5 if chrome else 150./180.))
		_move(game,i,Vector2i(10,5) if chrome else Vector2i(8,5))

	var i:=index
	var hard:=Vector2i(10,6)
	# Direct a real drill job at the intact hard wall and observe both live augers.
	assert(game.sim.cells[hard]=="hard_rock")
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(i)
	_action(game,"dig",hard)
	for _frame in 450:
		if game.sim.workers[i].state=="digging" and game.sim.workers[i].path.is_empty():break
		game.sim.advance(Sim.STEP);game._update_fog()
	assert(game.sim.workers[i].state=="digging" and game.sim.workers[i].path.is_empty())
	game._process(0.0)
	var truck:Node3D=game.world.fleets[i]
	var left:=truck.find_child("DrillHead",true,false) as Node3D
	var right:=truck.find_child("DrillHeadRight",true,false) as Node3D
	var a:float=left.rotation.z
	var b:float=right.rotation.z
	game.world.render(game.sim,Sim.STEP)
	assert(left.rotation.z>a+.1 and right.rotation.z<b-.1)
	assert(left.get_parent().has_meta("contact_wall") and right.get_parent().has_meta("contact_wall"))
	_tick(game,25)
	assert(game.sim.cells[hard]=="floor")
	game.world.vehicle_pressed.emit(i)
	game._process(0.0)
	var park:=Vector2i(8,5)
	if DisplayServer.get_name()!="headless":
		# Drive the actual upgraded machines out of the cramped test face for a readable shot.
		_move(game,grinder,Vector2i(6,5))
		_move(game,grinder,Vector2i(6,4))
		_move(game,index,Vector2i(8,5))
		_move(game,index,Vector2i(8,4))
		park=Vector2i(6,4)
		var center:=Vector3(7,.42,4)
		game._process(0.0)
		game.world.cam.position=center+Vector3(.32,3.8,-3.6)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if not args.is_empty() and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(grinder)
	game.hud.vehicle_dismount_requested.emit()
	assert(game.sim.parked_vehicles[park].upgraded)
	game.hud.save_requested.emit();assert(Save.read_slot().state.parked_vehicles[park].upgraded)
	print("HEAVY_DRILL_WORKSHOP_OK actual campaign upgrade of both rigs, exact cost, two augers, mid-job save, ratios, active twin contact and parking")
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
