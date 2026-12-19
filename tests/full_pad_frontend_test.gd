extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const Save:=preload("res://game/mission_save.gd")
const PAD:=Vector2i(1,8)
const ROAD:=Vector2i(2,8)
const PLANT:=Vector2i(2,7)
const SUPPORT:=Vector2i(4,8)
func _initialize()->void:call_deferred("go")
func go()->void:
	root.size=Vector2i(800,480) if "--compact" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	var game:=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m24")
	game.set_process(false)
	act(game,"road",ROAD)
	assert(game.sim.roads.has(ROAD) and game.sim._connected.has(ROAD) and not game.sim.roads[ROAD],game.sim.message)
	game.hud.select_mode("power_station")
	for _i in 2:game.hud.dock_orientation_requested.emit()
	act(game,"power_station",PLANT)
	assert(game.sim.structures.get(PLANT,{}).get("powered",false),game.sim.message)
	act(game,"support_station",SUPPORT)
	assert(game.sim.structures.get(SUPPORT,{}).get("powered",false),game.sim.message)
	game.hud.select_mode("teleport_pad")
	assert(game.hud._dock_heading_button.text=="Полная")
	game.hud.dock_orientation_requested.emit()
	assert(game.world.full_pad_preview and game._dock_facing==Vector2i.RIGHT)
	assert(game.sim.single_cell_placement_preview(PAD,"teleport_pad",Vector2i.UP).role=="invalid")
	assert(game.sim.single_cell_placement_preview(PAD,"teleport_pad",Vector2i.RIGHT).role=="valid",str(game.sim.single_cell_placement_preview(PAD,"teleport_pad",Vector2i.RIGHT)))
	act(game,"teleport_pad",PAD)
	assert(game.sim.structures.get(PAD,{}).get("pad_facing")==Vector2i.RIGHT and game.sim.structures[PAD].powered,game.sim.message)
	assert(game.sim._route(PAD,game.sim.base,false).front()==ROAD)
	assert(game.sim._route(game.sim.base,PAD,false).slice(-2)==[ROAD,PAD])
	game.hud.select_mode("dig")
	game._process(0.0)
	var node:Node3D=game.world.buildings[PAD].node
	assert(is_equal_approx(node.rotation.y,PI*.5))
	var model:MeshInstance3D=node.get_node("teleport_pad")
	assert(model.mesh.get_aabb().size.y<.72)
	# Real power state and named emission surfaces.
	act(game,"dig",PAD)
	game.hud.structure_power_requested.emit()
	game._process(0.0)
	assert(not game.sim.structures[PAD].powered)
	game.hud.structure_power_requested.emit()
	assert(game.sim.structures[PAD].powered)
	# Train a real pilot on the same road, and launch the actual truck.
	act(game,"upgrade",PAD)
	act(game,"dig",PAD)
	game.hud.transport_training_requested.emit()
	for _i in 240:
		game.sim.advance(.05)
		if game.sim.workers.any(func(w):return w.get("pilot",false)):break
	assert(game.sim.workers.any(func(w):return w.get("pilot",false)),game.sim.message)
	var before:int=game.sim.crystals
	act(game,"vehicle_truck",PAD)
	var boarding:int=game.sim.workers.find_custom(func(w):return w.state=="boarding")
	assert(boarding>=0,game.sim.message)
	assert(game.sim.workers[boarding].path.back()==PAD and ([game.sim.workers[boarding].cell]+game.sim.workers[boarding].path)[-2]==ROAD)
	var ordered_stock:int=game.sim.crystals
	act(game,"vehicle_truck",PAD)
	assert(game.sim.crystals==ordered_stock and game.sim.message.contains("освободите"))
	game.hud.save_requested.emit()
	assert(Save.read_slot().version==Save.LAVA_MEAL_VERSION)
	var malformed:=Save.read_slot()
	malformed.state.structures[PAD].pad_facing=Vector2i.UP
	assert(not Save.restore(game.sim,malformed))
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.workers[boarding].state=="boarding" and game.sim.structures[PAD].pad_facing==Vector2i.RIGHT)
	for _i in 240:
		game.sim.advance(.05)
		if game.sim.workers[boarding].vehicle=="small_truck":break
	assert(game.sim.workers[boarding].cell==PAD and game.sim.workers[boarding].vehicle=="small_truck" and game.sim.crystals==before-2,game.sim.message)
	game.hud.select_mode("dig")
	game._process(0.0)
	assert(is_equal_approx(game.world.miners[boarding].rotation.y,PI*.5))
	if game.sim.auto_collect:game.hud.priority_requested.emit("toggle_auto_collect")
	game.world.vehicle_pressed.emit(boarding)
	game.world.ground_command.emit(ROAD)
	assert(game.sim.workers[boarding].path.front()==ROAD)
	for _i in 240:
		game.sim.advance(.05)
		if game.sim.workers[boarding].state=="idle":break
	assert(game.sim.workers[boarding].cell==ROAD)
	game._process(0.0)
	assert(game.hud._parking_action.disabled)
	game.hud.vehicle_dismount_requested.emit()
	assert(game.sim.workers[boarding].vehicle=="small_truck" and not game.sim.parked_vehicles.has(ROAD) and game._selected_vehicle==boarding)
	game.world.ground_command.emit(Vector2i(3,9))
	assert(game.sim.workers[boarding].target==Vector2i(3,9),game.sim.message)
	for _i in 240:
		game.sim.advance(.05)
		if game.sim.workers[boarding].state=="idle":break
	assert(game.sim.workers[boarding].cell==Vector2i(3,9),str([game.sim.message,game.sim.workers[boarding],game._selected_vehicle,game.mode,game.sim.revealed.has(Vector2i(3,9))]))
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(PAD)
	game._process(0.0)
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and args[-1].ends_with(".png") and DisplayServer.get_name()!="headless":
		var center:=Vector3(1.95,.3,8.0)
		game.world.cam.position=center+Vector3(3.0,6.1,-2.4)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)

	game.hud.save_requested.emit()
	assert(Save.read_slot().version==Save.LAVA_MEAL_VERSION)
	print("FULL_PAD_FRONTEND_OK: Hot Stuff actual directional preview, front road, powered pad, pilot training, truck boarding/save, launch orientation and physical exit")
	if "--bat-contact" in args:
		for cell in [Vector2i(3,10),Vector2i(3,11),Vector2i(4,11),Vector2i(4,12),Vector2i(5,12),Vector2i(6,12),Vector2i(7,12),Vector2i(8,12),Vector2i(9,12),Vector2i(10,12),Vector2i(11,12),Vector2i(11,13)]:
			game.hud.select_mode("dig");game.world.vehicle_pressed.emit(boarding);game.world.ground_command.emit(cell)
			for _i in 240:
				game.sim.advance(.05);game._update_fog()
				if game.sim.workers[boarding].state=="idle":break
			assert(game.sim.workers[boarding].cell==cell,game.sim.message)
		var collided:=false
		for _i in 1800:
			game.sim.advance(.05);game._update_fog()
			var w:Dictionary=game.sim.workers[boarding]
			assert(w.vehicle=="small_truck" and w.stun<=0. and w.state=="idle")
			if game.sim.monsters.any(func(m):return m.kind=="bat" and m.cell==w.cell and m.state!="warning"):
				collided=true
				break
		assert(collided,"actual bat must reach the occupied truck tile")
		print("BAT_VEHICLE_EXEMPT_OK true bat overlaps real paid driver, no stun or evacuation")
	quit()
func act(game,mode:String,cell:Vector2i)->void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
