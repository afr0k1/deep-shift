extends SceneTree

const Game := preload("res://game/main.tscn")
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
	game._process(0.0)
	assert(game.world._assembly_jobs.has(super_pad),str(game.sim.workers.map(func(w):return [w.cell,w.pos])))
	var job:Dictionary=game.world._assembly_jobs[super_pad]
	var final_model:Node3D=job.model
	var construction:Node3D=job.node
	assert(construction.name=="SuperAssembly" and not final_model.visible)
	assert(final_model.has_node("TransitRing") and construction.get_meta("assembly_kind")=="super_teleport")
	for _frame in 23:
		game.sim.advance(1./30.);game._update_fog();game.world.render(game.sim,1./30.)
	var first:=construction.find_child("PortalPylonA",true,false) as Node3D
	var second:=construction.find_child("PortalPylonB",true,false) as Node3D
	assert(first.visible and second.visible and first.position.y>0.0 and second.position.y>first.position.y)
	var origin:Vector3=second.position
	game.hud.time_requested.emit("pause")
	for _frame in 5:game.world.render(game.sim,.11)
	assert(second.position==origin)
	game.hud.time_requested.emit("pause")
	if DisplayServer.get_name()!="headless":
		var center:=Vector3(3,.45,9.5)
		game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim);game.hud.render(game.sim)
		game.world.cam.position=center+Vector3(2.3,2.7,-1.55)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if not args.is_empty() and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	var art=load("res://game/visual/pad_assembly.gd")
	art.pose(construction,art.duration("super_teleport"))
	var measured:AABB=game.world._local_mesh_bounds(construction,construction.transform)
	var finished:AABB=game.world._local_mesh_bounds(final_model,final_model.transform)
	assert(measured.position.distance_to(finished.position)<.001 and measured.end.distance_to(finished.end)<.001,str([measured,finished]))
	game.hud.save_requested.emit();assert(not Save.read_slot().is_empty())
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.world._assembly_jobs.is_empty() and game.world.buildings[super_pad].node.get_child(0).visible)
	_action(game,"upgrade",super_pad)
	_action(game,"vehicle_chrome_crusher",super_pad)
	_tick(game,125)
	assert(game.sim.workers.any(func(w):return w.vehicle=="chrome_crusher"))
	print("SUPER_TELEPORT_ASSEMBLY_OK real two-cell M24 platform, exact model bounds, save and heavy vehicle landing")
	quit(0)

func _action(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _move(game, index: int, cell: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	game.world.ground_command.emit(cell)
	_tick(game,220)
	assert(game.sim.workers[index].cell == cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
