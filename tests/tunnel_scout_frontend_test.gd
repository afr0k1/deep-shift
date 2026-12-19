extends SceneTree
## Fly the native Air Raiders route, keeping fog unchanged through a save.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() != "headless": root.size = Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m21")
	game.set_process(false)
	var plant := Vector2i(1,7)
	var support := Vector2i(1,8)
	var pad := Vector2i(1,9)
	var gap := Vector2i(2,8)
	var lava := Vector2i(7,11)
	var bank := Vector2i(7,14)
	var hidden := Vector2i(14,8)
	assert(game.current_id == "m21" and not game.sim.revealed.has(hidden))
	assert(not game.sim.structures[plant].powered and not game.sim.structures[support].powered
		and not game.sim.structures[pad].powered and game.sim.rubble_depth[gap] == 2)
	var air_at_start: float = game.sim.oxygen_remaining
	_act(game,"road",gap)
	_tick(game,25)
	assert(not game.sim.roads.has(gap) and game.sim.oxygen_remaining < air_at_start)
	_act(game,"dig",gap)
	_tick(game,210)
	assert(game.sim.cells[gap] == "floor" and not game.sim.structures[support].powered)
	_act(game,"road",gap)
	assert(game.sim.roads[gap] and game.sim.structures[support].powered and game.sim.structures[pad].powered)
	var air_connected: float = game.sim.oxygen_remaining
	_tick(game,25)
	assert(game.sim.oxygen_remaining > air_connected and game.sim.oxygen_rate() > 0.0)
	game._process(0.0)
	assert(game.hud._oxygen.text.contains("↑"))
	_act(game,"energy_fence",Vector2i(2,7))
	_act(game,"dig",pad)
	assert(game.hud._transport_action.visible and not game.hud._transport_action.disabled)
	game.hud._transport_action.pressed.emit()
	assert(game.sim.workers.any(func(w): return w.state == "training_pilot"))
	_tick(game,120)
	assert(game.sim.workers.any(func(w): return w.get("pilot",false)))
	_act(game,"vehicle_tunnel_scout",pad)
	assert(not game.sim.workers.any(func(w): return w.state == "boarding"))
	_act(game,"upgrade",pad)
	_act(game,"vehicle_tunnel_scout",pad)
	_tick(game,80)
	var index: int = game.sim.workers.find_custom(func(w): return w.vehicle == "tunnel_scout")
	assert(index >= 0 and game.sim.workers[index].pilot)
	game._process(0.0)
	var aircraft: Node3D = game.world.fleets[index]
	assert(aircraft.find_child("MainRotor",true,false) != null)
	_check_art(aircraft)
	var rotor := aircraft.find_child("MainRotor",true,false) as Node3D
	var phase := rotor.rotation.y
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	assert(game._selected_vehicle == index and game.hud._scout_status.visible)
	var resting_altitude:=aircraft.position.y
	game.world.ground_command.emit(Vector2i(7,10))
	_tick_render(game,1)
	assert(aircraft.position.y>resting_altitude and aircraft.position.y<.43)
	_tick_render(game,12)
	assert(aircraft.position.y>.42)
	_tick_render(game,87)
	var was_hidden: Dictionary = game.sim.revealed.duplicate()
	game.world.ground_command.emit(lava)
	_tick_render(game,35)
	game._process(0.0)
	assert(game.sim.workers[index].cell == lava and game.sim.cells.get(lava) == "lava")
	assert(aircraft.position.y > .45 and game.sim.revealed == was_hidden)
	var air_pose:=aircraft.transform
	var rotor_pose:=rotor.transform
	game._open_pause_menu()
	game.world.render(game.sim,.05)
	assert(aircraft.transform==air_pose and rotor.transform==rotor_pose)
	game._close_pause_menu()
	game.world.render(game.sim,.05)
	assert(not is_equal_approx(rotor.rotation.y,phase))
	await _capture(game,aircraft,"lava")
	game.hud.save_requested.emit()
	game._show_menu()
	game.menu.continue_requested.emit()
	assert(game.sim.workers[index].vehicle == "tunnel_scout" and game.sim.workers[index].cell == lava)
	game._process(0.0)
	aircraft=game.world.fleets[index]
	assert(aircraft.position.y>.45)
	game.world.vehicle_pressed.emit(index)
	game.world.ground_command.emit(hidden)
	assert(game.sim.workers[index].state == "idle" and not game.sim.revealed.has(hidden))
	game.world.ground_command.emit(bank)
	for f in 100:
		_tick_render(game,1)
		if game.sim.workers[index].cell==bank and game.sim.workers[index].state=="idle": break
	assert(aircraft.position.y>.18,"still above floor on first landing frame")
	_tick_render(game,24)
	assert(aircraft.position.y>.10 and aircraft.position.y<.15)
	assert(game.sim.workers[index].cell == bank and not game.sim.revealed.has(hidden))
	game._process(0.0)
	aircraft = game.world.fleets[index]
	_check_art(aircraft)
	await _capture(game,aircraft,"bank")
	print("SCOUT_FLIGHT_NATIVE_OK actual takeoff, high lava hover, pause, safe save restore, controlled landing")
	print("TUNNEL_SCOUT_FRONTEND_OK: Pilot button, Pad upgrade, live model flight, lava save and landing with unchanged hidden area")
	quit(0)

func _check_art(aircraft: Node3D) -> void:
	var main := aircraft.find_child("MainRotorGeometry",true,false) as MeshInstance3D
	assert(main != null)
	var tip_sectors := {}
	for i in main.mesh.get_surface_count():
		var mat := main.mesh.surface_get_material(i) as StandardMaterial3D
		if mat == null or mat.resource_name != "Copper-orange rotor blades": continue
		var points: PackedVector3Array = main.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		for p in points:
			if Vector2(p.x,p.z).length() > .40:
				var sector := roundi(atan2(p.z,p.x)/TAU*3)
				tip_sectors[sector] = true
	assert(tip_sectors.size() == 3)
	for name in ["Seat","ScannerMount","HeadlampMount","ThrusterLeft","ThrusterRight","JetLeft","JetRight"]:
		assert(aircraft.find_child(name,true,false) != null)

func _capture(game,aircraft:Node3D,label:String) -> void:
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty() or not args[0].ends_with(".png"): return
	var center := aircraft.global_position+Vector3(0,.35,0)
	game.world.cam.fov = 40
	game.world.cam.position = center+Vector3(-1.6,2.1,2.25)
	game.world.cam.look_at(center)
	game.world.refresh_cutaway()
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[0].trim_suffix(".png")+"-"+label+".png") == OK)

func _act(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()

func _tick_render(game,frames:int)->void:
	for f in frames:
		game.sim.advance(.05)
		game._update_fog()
		game.world.render(game.sim,.05)
