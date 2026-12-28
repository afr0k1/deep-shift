extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var movement_signals:Dictionary={}
	game.sim.vehicle_route_motion.connect(func(index:int,kind:String):movement_signals[index]=kind)
	if "earned" in OS.get_cmdline_user_args():assert(Campaign.entry("m11",game.completed).unlocked)
	else:game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m11")
	var dock := Vector2i(3,10)
	var support := Vector2i(2,7)
	var pad := Vector2i(2,9)
	for seam in [Vector2i(2,6), Vector2i(4,6), Vector2i(6,6), Vector2i(5,7), Vector2i(6,8),
			Vector2i(5,9), Vector2i(2,2), Vector2i(4,2), Vector2i(6,2), Vector2i(8,2)]:
		_action(game,"dig",seam)
	_tick(game,650)
	for build in [["power_station",2,8],["support_station",2,7],["teleport_pad",2,9],["road",2,10],["docks",3,10]]:
		_action(game,build[0],Vector2i(build[1],build[2]))
	_action(game,"dig",dock)
	game.hud._transport_action.pressed.emit()
	_tick(game,160)
	_action(game,"vehicle_cargo_carrier",dock)
	_tick(game,130)
	_action(game,"dig",support)
	game.hud._transport_action.pressed.emit()
	_tick(game,160)
	_action(game,"vehicle_truck",pad)
	_tick(game,125)
	var sailor: int = game.sim.workers.find_custom(func(w): return w.vehicle == "cargo_carrier")
	var rig: int = game.sim.workers.find_custom(func(w): return w.vehicle == "small_truck")
	var foot: int = game.sim.workers.find_custom(func(w): return w.vehicle.is_empty() and w.state == "idle" and w.cargo.is_empty())
	assert(sailor >= 0 and rig >= 0 and foot >= 0,game.sim.message)
	var west_shore := Vector2i(7,9)
	var west_mooring := Vector2i(7,10)
	var east_mooring := Vector2i(11,10)
	var east_shore := Vector2i(12,10)
	_move(game,sailor,west_mooring,125)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(rig)
	game.world.render(game.sim)
	var point := Vector3(west_shore.x,0,west_shore.y)
	game.world.cam.position = point + Vector3(0,7,0.65)
	game.world.cam.look_at(point)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.position = game.world.cam.unproject_position(point)
	click.pressed = true
	game.world._unhandled_input(click)
	click.pressed = false
	game.world._unhandled_input(click)
	_tick(game,180)
	assert(game.sim.workers[rig].cell == west_shore,"native secondary click commands an ordinary commissioned truck")
	game.world.vehicle_pressed.emit(sailor)
	assert(not game.hud._carrier_load.disabled)
	game.hud._carrier_load.pressed.emit()
	game.world.miner_pressed.emit(foot)
	game.world.ground_command.emit(west_shore)
	_tick(game,180)
	game.world.miner_pressed.emit(foot)
	game.world.vehicle_pressed.emit(sailor)
	assert(not game.hud._carrier_load.disabled)
	game.hud._carrier_load.pressed.emit()
	game.world.render(game.sim)
	var ferry: Node3D = game.world.fleets[sailor]
	assert(game.sim.workers[sailor].carrier_passenger == rig and game.sim.workers[sailor].carrier_foot_passenger == foot)
	assert(game.world.miners[foot].get_parent() == ferry.find_child("PassengerRight",true,false))
	assert(game.world.miners[rig].get_parent() == ferry.find_child("DeckCargo",true,false))
	var deck:=ferry.find_child("DeckCargo",true,false) as Node3D
	var helm:=ferry.find_child("Seat",true,false) as Node3D
	var guest:=ferry.find_child("PassengerRight",true,false) as Node3D
	var first_prop:=ferry.find_child("PropellerLeft",true,false) as Node3D
	var second_prop:=ferry.find_child("PropellerRight",true,false) as Node3D
	assert(helm.position.y>.76 and absf(helm.position.x)>.70)
	assert(guest.position.x>.70 and guest.position.y>.39)
	assert(first_prop.position.y>1.20 and second_prop.position.y>1.20 and absf(first_prop.position.x-second_prop.position.x)>1.30)
	assert(deck.position.y>.39 and deck.position.y<.43)
	var truck:Node3D=game.world.fleets[rig]
	var truck_bounds:AABB=truck.get_meta("pick_bounds")
	var attached:AABB=(deck.global_transform.affine_inverse()*truck.global_transform)*truck_bounds
	assert(attached.size.z>1.73 and attached.size.z<=1.821 and attached.size.x<=1.021,str(attached))
	assert(absf(attached.position.y)<.003 and absf(attached.get_center().x)<.003 and absf(attached.get_center().z)<.003)
	# The actual driver's view anchor is outside the cargo envelope.
	var eye_local:=deck.to_local(helm.global_position)
	assert(eye_local.x<attached.position.x-.12)

	var ramp:=ferry.find_child("BowRamp",true,false) as Node3D
	for f in 9:game.world.render(game.sim,.05)
	assert(ramp.rotation.x>.35,"real transfer opens bow ramp")
	var bow:=ferry.global_basis.z.normalized()
	assert(bow.dot(Vector3(0,0,-1))>.85,"bow faces the actual loading shore")
	var args:=OS.get_cmdline_user_args()
	if args.has("--capture-carrier") and DisplayServer.get_name()!="headless":
		var center:=ferry.global_position+Vector3(0,.40,0)
		game.world.cam.position=center+ferry.global_basis*Vector3(3.5,4.6,3.3)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-Boarding.png"))==OK)

	movement_signals.clear()
	game._stop_work_audio()
	_move(game,sailor,east_mooring,0)
	for f in 18:
		_tick(game,1)
		game.world.render(game.sim,.05)
	assert(ramp.rotation.x<-.75 and game.world._wake_strength>.08)
	assert(movement_signals.get(sailor)=="cargo_carrier" and not movement_signals.has(rig) and not movement_signals.has(foot),"stowed vehicle and carried miner cannot emit self-propelled motor movement")
	print("CARRIER_STOWED_AUDIO_MOTION_OK carrier only, no false truck/foot motor")
	var prop:=ferry.find_child("PropellerLeft",true,false) as Node3D
	assert(float(prop.get_meta("water_rpm"))>5)
	assert(absf(game.world._wake_geometry.x-1.245)<.008 and absf(game.world._wake_geometry.y-.704)<.008,str(game.world._wake_geometry))
	assert(game.world.miners[rig].get_parent()==ferry.find_child("DeckCargo",true,false) and game.world.miners[foot].get_parent()==ferry.find_child("PassengerRight",true,false))
	if args.has("--capture-carrier") and DisplayServer.get_name()!="headless":
		for f in 8:
			_tick(game,1)
			game.world.render(game.sim,.05)
		var center:=ferry.global_position+Vector3(0,.35,0)
		game.world.cam.position=center+ferry.global_basis*Vector3(-3.3,4.1,-3.1)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	print("CARRIER_MOTION_OK real load ramp faces bank, underway closed, attached passengers, near-full-size truck, raised motor gantry, exact twin wake origins")
	var position: Vector2 = game.sim.workers[sailor].pos
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.workers[sailor].pos == position and game.sim.workers[sailor].carrier_foot_passenger == foot
			and game.sim.workers[sailor].carrier_passenger == rig)
	_tick(game,120)
	_move(game,sailor,east_shore,0)
	assert(game.sim.workers[rig].cell == east_shore and game.sim.workers[sailor].carrier_foot_passenger == foot)
	_move(game,sailor,east_shore,0)
	assert(game.sim.workers[foot].state == "carrier_stowed", "cannot unload both onto an occupied cell")
	_move(game,rig,Vector2i(13,10),45)
	_move(game,sailor,east_shore,0)
	assert(game.sim.workers[foot].vehicle.is_empty() and game.sim.workers[foot].cell == east_shore
			and not game.sim.workers[sailor].has("carrier_foot_passenger") and not game.sim.finished)
	print("CARRIER_PASSENGERS_FRONTEND_OK: one rig and one foot miner, separate deck anchors and saved crossing")
	quit(0)

func _action(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _move(game, index: int, cell: Vector2i, frames: int) -> void:
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	game.world.ground_command.emit(cell)
	_tick(game,frames)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
