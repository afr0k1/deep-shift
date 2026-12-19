extends SceneTree
## Actual Water Lot Of Fun: far-shore crystal comes home only after crossing and walking.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() != "headless": root.size = Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m11")
	game.set_process(false)
	var sounds:Array[String]=[]
	game.sim.mechanism_audio_event.connect(func(cue,_cell):sounds.append(cue))
	var dock := Vector2i(3,10)
	for seam in [Vector2i(2,6), Vector2i(4,6), Vector2i(6,6), Vector2i(5,7), Vector2i(6,8),
			Vector2i(5,9), Vector2i(2,2), Vector2i(4,2), Vector2i(6,2), Vector2i(8,2)]:
		_order(game,"dig",seam)
	_for(game,650)
	var full_dock:bool="--full-dock" in OS.get_cmdline_user_args()
	for build in [["power_station",2,8],["support_station",2,7],["teleport_pad",2,9],["road",2,10]]:
		_order(game,build[0],Vector2i(build[1],build[2]))
	if full_dock:
		game.hud.select_mode("docks")
		assert(game.hud._dock_heading_button.text=="Полная")
		game.hud.dock_orientation_requested.emit()
		assert(game.world.dock_preview_enabled and game._dock_facing==Vector2i.RIGHT)
		assert(game.sim.preview_dock_footprint(dock,Vector2i.RIGHT).valid,str([game.sim.workers.map(func(w):return [w.cell,w.state,w.path]),game.sim.revealed.has(Vector2i(4,10)),game.sim.roads]))
		_order(game,"docks",dock)
		assert(game.sim.construction_sites[dock].dock_facing==Vector2i.RIGHT)
		game.hud.save_requested.emit()
		assert(Save.read_slot().version==Save.OPTIONAL_DOCK_VERSION)
		game.hud.menu_requested.emit()
		game.menu.continue_requested.emit()
		assert(game.sim.construction_sites[dock].dock_facing==Vector2i.RIGHT)
		assert(_to(game,func(): return game.sim.structures.has(dock),1200),game.sim.message)
		assert(game.sim.structures[dock].powered and game.sim._route(game.sim.base,dock,false)[-2]==Vector2i(2,10))
		assert(_to(game,func(): return game.sim.workers.all(func(w):return w.cell!=dock) and game.sim.workers.any(func(w):return w.state=="idle"),150))
	else:
		_order(game,"docks",dock)
	_order(game,"dig",dock)
	game.hud._transport_action.pressed.emit()
	_for(game,165)
	_order(game,"vehicle_rider",dock)
	assert(_to(game,func(): return game.sim.workers.any(func(w): return w.vehicle == "rapid_rider"),250),game.sim.message)
	var index: int = game.sim.workers.find_custom(func(w): return w.vehicle == "rapid_rider")
	var east_water := Vector2i(11,10)
	var east_shore := Vector2i(12,10)
	var west_water := Vector2i(7,10)
	var west_shore := Vector2i(7,9)
	var ore_cell := Vector2i(14,10)
	var stock: int = game.sim.crystals
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(not game.sim.auto_collect)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	game.hud.rapid_rider_mode_requested.emit()
	if full_dock:
		var wet:=Vector2i(4,10)
		assert(game.sim.workers[index].cell==wet and game.sim.rapid_rider_manual(index))
		var capture_args:=OS.get_cmdline_user_args()
		if not capture_args.is_empty() and capture_args[-1].ends_with(".png") and DisplayServer.get_name()!="headless":
			game._process(0.0)
			var center:=Vector3(3.55,.37,10)
			game.world.cam.position=center+Vector3(3.0,4.6,3.8)
			game.world.cam.look_at(center)
			game.world.refresh_cutaway()
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(capture_args[-1])==OK)
		game.world.ground_command.emit(dock)
		assert(game._selected_miner==index and game.sim.workers[index].cell==dock and game.sim.rapid_rider_berth(index)==wet,str([game.sim.message,game._selected_miner,game.sim.workers.map(func(w): return [w.cell,w.state,w.vehicle])]))
		game.world.render(game.sim)
		assert(game.world.moored_rapid_riders.has(index))
		assert(is_equal_approx(game.world.moored_rapid_riders[index].rotation.y,PI*.5))
		game.hud.save_requested.emit()
		assert(Save.read_slot().version==Save.WATER_RETURN_VERSION)
		game.hud.menu_requested.emit()
		game.menu.continue_requested.emit()
		assert(game.sim.rapid_rider_berth(index)==wet)
		game.world.miner_pressed.emit(index)
		var land:=Vector2i(2,10)
		game.world.ground_command.emit(land)
		assert(_to(game,func():return game.sim.workers[index].cell==land and game.sim.workers[index].state=="idle",120))
		assert(not game.sim.can_reboard_rapid_rider(index))
		game.world.ground_command.emit(dock)
		assert(_to(game,func():return game.sim.workers[index].cell==dock and game.sim.can_reboard_rapid_rider(index),120))
		game.hud.rapid_rider_mode_requested.emit()
		assert(game.sim.workers[index].vehicle=="rapid_rider" and game.sim.workers[index].cell==wet)
	game.world.ground_command.emit(west_water)
	assert(_to(game,func(): return game.sim.workers[index].cell == west_water,185))
	game.world.ground_command.emit(east_water)
	assert(_to(game,func(): return game.sim.workers[index].cell == east_water and game.sim.workers[index].state == "idle",185))
	game.world.ground_command.emit(east_shore)
	assert(game.sim.rapid_rider_berth(index) == east_water and sounds.has("dock_unload"))
	var near_seam := Vector2i(13,10)
	game.world.ground_command.emit(near_seam)
	assert(_to(game,func(): return game.sim.workers[index].cell == near_seam and game.sim.workers[index].state == "idle",160),game.sim.message)
	_for(game,2)
	assert(game.sim.revealed.has(ore_cell) and game.sim.cells.get(ore_cell) == "crystal")
	_order(game,"dig",ore_cell)
	assert(_to(game,func(): return game.sim.piles.get(ore_cell,{}).get("crystal",0) == 1,310),game.sim.message)
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(index)
	game.world.ground_command.emit(ore_cell)
	assert(_to(game,func(): return game.sim.workers[index].cell == ore_cell and game.sim.can_take_rapid_cargo(index),160))
	game.world.miner_pressed.emit(index)
	assert(take_through_inspector(game,index))
	game.world.ground_command.emit(east_shore)
	assert(_to(game,func(): return game.sim.workers[index].cell == east_shore and game.sim.can_reboard_rapid_rider(index),180))
	game.hud.rapid_rider_mode_requested.emit()
	assert(game.sim.workers[index].vehicle == "rapid_rider" and game.sim.rapid_cargo_kind(index) == "crystal" and sounds.has("dock_load"))
	game.world.render(game.sim)
	var load := game.world.fleets[index].get_node_or_null("RapidFreight") as Node3D
	assert(load != null and load.visible and load.get_meta("resource_kind") == "crystal"
			and not game.world.fleets[index].find_child("CrystalLoad",true,false).visible and game.sim.crystals == stock)
	var craft: Node3D = game.world.fleets[index]
	_check_art(craft)
	var left := craft.find_child("Propeller",true,false) as Node3D
	var right := craft.find_child("PropellerRight",true,false) as Node3D
	var phase := left.rotation.z
	var other := right.rotation.z
	game.world.ground_command.emit(west_water)
	game.world.render(game.sim,.05)
	assert(is_equal_approx(left.rotation.z,phase) and is_equal_approx(right.rotation.z,other),"no spin before actual movement")
	for frame in 12:
		_for(game,1)
		game.world.render(game.sim,.05)
	assert(not is_equal_approx(left.rotation.z,phase) and not is_equal_approx(right.rotation.z,other))
	assert(game.world._wake_strength>.08)
	var paused_pose:=craft.transform
	var prop_pose:=left.transform
	var paused_wake:float=game.world._wake_strength
	game._open_pause_menu()
	game.world.render(game.sim,.05)
	assert(craft.transform==paused_pose and left.transform==prop_pose and game.world._wake_strength==paused_wake)
	game._close_pause_menu()
	var motion_args:=OS.get_cmdline_user_args()
	if motion_args.has("--capture-wake") and DisplayServer.get_name()!="headless":
		for f in 7:
			_for(game,1)
			game.world.render(game.sim,.05)
		var center:=craft.global_position+Vector3(0,.15,0)
		game.world.cam.fov=39
		game.world.cam.position=center+game.world.miners[index].global_basis*Vector3(-1.7,3.3,1.2)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(motion_args[-1])==OK)
	game.hud.save_requested.emit()
	assert(Save.read_slot().get("mission_id") == "m11")
	if full_dock:assert(Save.read_slot().version==Save.WATER_RETURN_VERSION)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.rapid_cargo_kind(index) == "crystal" and game.sim.crystals == stock)
	for f in 185:
		_for(game,1)
		game.world.render(game.sim,.05)
		if game.sim.workers[index].cell==west_water and game.sim.workers[index].state in ["idle","rapid_cargo_wait"]:break
	assert(game.sim.workers[index].cell==west_water and game.sim.workers[index].state in ["idle","rapid_cargo_wait"])
	for frame in 42:game.world.render(game.sim,.05)
	assert(is_zero_approx(game.world._wake_strength))
	assert(absf(float(game.world.fleets[index].find_child("Propeller",true,false).get_meta("water_rpm")))<.02)
	print("RAPID_RIDER_WAKE_OK real movement, actual cargo, pause, restore and stop")
	game.world.vehicle_pressed.emit(index)
	game._process(0.0)
	craft = game.world.fleets[index]
	_check_art(craft)
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and not args.is_empty() and args[0].ends_with(".png"):
		var center := craft.global_position+Vector3(0,.24,0)
		game.world.cam.fov = 40
		game.world.cam.position = center+game.world.miners[index].global_basis*Vector3(-1.6,2.1,2.3)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[0]) == OK)
	game.world.ground_command.emit(west_shore)
	assert(game.sim.workers[index].cell == west_shore and game.sim.rapid_cargo_kind(index) == "crystal" and game.sim.crystals == stock)
	game.hud.rapid_cargo_requested.emit("deliver")
	assert(_to(game,func(): return game.sim.crystals == stock + 1,240))
	assert(game.sim.rapid_cargo_kind(index).is_empty() and game.sim.water_rescued == 0 and not game.sim.finished)
	print("RAPID_RIDER_CARGO_FRONTEND_OK: one real far-shore crystal, visible load, saved crossing and one actual home deposit")
	quit(0)

func _check_art(craft: Node3D) -> void:
	var model := craft.find_child("HullGeometry",true,false) as MeshInstance3D
	assert(model != null)
	var lamp := false
	for i in model.mesh.get_surface_count():
		var mat := model.mesh.surface_get_material(i) as StandardMaterial3D
		if mat == null or mat.resource_name != "Lime navigation spotlights": continue
		var points: PackedVector3Array = model.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
		var l := false
		var r := false
		for p in points:
			assert(p.z > .30 and p.y > .27)
			l = l or p.x < -.25
			r = r or p.x > .25
		lamp = l and r and mat.emission_enabled
	assert(lamp)
	var a := craft.find_child("Propeller",true,false) as Node3D
	var b := craft.find_child("PropellerRight",true,false) as Node3D
	assert(a != null and b != null and a.position.x < -.3 and b.position.x > .3)
	assert(craft.find_child("Passenger",true,false).position.y > .17)
	assert(craft.get_node("RapidFreight").position.y > .27)

func take_through_inspector(game, index: int) -> bool:
	game.hud.rapid_cargo_requested.emit("take")
	return game.sim.rapid_cargo_kind(index) == "crystal" and not game.sim.can_take_rapid_cargo(index)

func _order(game, command: String, cell: Vector2i) -> void:
	game.hud.select_mode(command)
	game.world.tile_pressed.emit(cell)

func _for(game, steps: int) -> void:
	for i in steps:
		game.sim.advance(.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()

func _to(game, predicate: Callable, frames: int) -> bool:
	for i in frames:
		if predicate.call(): return true
		_for(game,1)
	return predicate.call()
