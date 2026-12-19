extends SceneTree
## Verify real camera-projected picking, drive order, save/continue and shore barrier.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Tempo := preload("res://game/pc_tempo.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() != "headless": root.size = Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m12")
	game.set_process(false)
	var plant := Vector2i(2,8)
	var support := Vector2i(2,7)
	var pad := Vector2i(2,9)
	var shore := Vector2i(9,8)
	var river := Vector2i(10,8)
	var pocket := Vector2i(3,2)
	var gate := Vector2i(4,4)
	assert(game.sim.work_tempo == Tempo.AUTHORED_DRILLING_ONLY and game.sim.oxygen_remaining == 150.0)
	assert(game.sim.cells[gate] == "wall" and game.sim.staged_seam_remaining(gate) == 0)
	assert(not game.sim.revealed.has(pocket))
	_act(game,"power_station",plant)
	_act(game,"support_station",support)
	_act(game,"teleport_pad",pad)
	_act(game,"dig",support)
	game.hud._transport_action.pressed.emit()
	_tick(game,100)
	assert(game.sim.workers.any(func(w): return w.get("driver",false)))
	_act(game,"vehicle_scout",pad)
	_tick(game,80)
	var index: int = game.sim.workers.find_custom(func(w): return w.vehicle == "hover_scout")
	assert(index >= 0)
	game._process(0.0)
	var scout: Node3D = game.world.fleets[index]
	assert(scout.find_child("HoverRotorLeft",true,false) != null)
	assert(scout.find_child("Driver",true,false) != null)
	_check_art(scout)
	var cast: AABB = scout.get_meta("pick_bounds")
	game.hud.select_mode("dig")
	var origin := scout.to_global(cast.get_center())
	_focus(game,origin)
	_click(game,MOUSE_BUTTON_LEFT,game.world.cam.unproject_position(origin),true)
	assert(game._selected_vehicle == index and game.world.selected_miner == -1)
	assert(game.hud._inspection.visible and game.hud._scout_status.visible)
	var rotor := scout.find_child("HoverRotorLeft",true,false) as Node3D
	var angle := rotor.rotation.y
	_drive(game,shore)
	assert(game.sim.workers[index].state == "direct_move" and game.sim.workers[index].target == shore)
	game.world.render(game.sim,.05)
	assert(not is_equal_approx(rotor.rotation.y,angle))
	assert(scout.position.y<.10)
	var scout_pose:=scout.transform
	var rotor_pose:=rotor.transform
	game._open_pause_menu()
	game.world.render(game.sim,.05)
	assert(scout.transform==scout_pose and rotor.transform==rotor_pose)
	game._close_pause_menu()
	assert(game.world._movement_target.visible and game.world._vehicle_selector.visible)
	assert("в пути" in game.hud._scout_status.text)
	_tick(game,12)
	game.hud.save_requested.emit()
	game._show_menu()
	game.menu.continue_requested.emit()
	assert(game.sim.workers[index].state == "direct_move" and game.sim.workers[index].target == shore)
	_tick(game,125)
	assert(game.sim.workers[index].cell == shore and game.sim.workers[index].state == "idle")
	game._process(0.0)
	game.world.vehicle_pressed.emit(index)
	scout = game.world.fleets[index]
	assert(scout.position.y<.10)
	_check_art(scout)
	_drive(game,river)
	assert(game.sim.workers[index].state == "idle" and game.sim.workers[index].cell == shore)
	assert(game.sim.message == "Hover Scout ездит только по суше.")
	_drive(game,pocket)
	assert(not game.sim.revealed.has(pocket) and game.sim.workers[index].state == "idle")
	_act(game,"dig",gate)
	var drill_seconds := -1.0
	for i in 800:
		_tick(game,1)
		for w in game.sim.workers:
			if w.state == "digging" and w.target == gate:
				drill_seconds = game.sim._dig_duration(w) / Tempo.CLOCK_RATE
		if game.sim.revealed.has(pocket) or game.sim.failed:
			break
	assert(game.sim.revealed.has(pocket) and not game.sim.failed)
	assert(is_equal_approx(drill_seconds,8.0))
	game._process(0.0)
	game.world.vehicle_pressed.emit(index)
	_drive(game,pocket)
	_tick(game,145)
	assert(game.sim.workers[index].cell == pocket)
	game.hud.save_requested.emit()
	game._show_menu()
	game.menu.continue_requested.emit()
	assert(game.sim.workers[index].cell == pocket and game.sim.revealed.has(pocket)
		and game.sim.water_rescued == 0 and game.sim.rescued == 0 and not game.sim.finished
		and not game.sim.revealed.has(Vector2i(23,14)) and game.sim.work_tempo == Tempo.AUTHORED_DRILLING_ONLY)
	assert(Tempo.vehicle_sim_tiles_per_second(Tempo.AUTHORED_DRILLING_ONLY,"small_truck") < 0.0)
	assert(Tempo.hand_drill_real_seconds(Tempo.AUTHORED_DRILLING_ONLY,"crystal",false) == 4.0)
	assert(Tempo.hand_drill_real_seconds(Tempo.AUTHORED_DRILLING_ONLY,"wall",true) < 0.0)
	assert(not Save.restore(game.sim,Save.capture("m11",game.sim)))
	_check_continued_gate(game,Save.VERSION,Tempo.AUTHORED_DRILLING_ONLY,gate)
	_check_continued_gate(game,27,Tempo.SOFT_ROCK_ONLY,gate)
	for legacy_version in [26,27]:
		_check_continued_gate(game,legacy_version,Tempo.LEGACY,gate)
	game.menu.mission_selected.emit("m12")
	assert(game.sim.work_tempo == Tempo.AUTHORED_DRILLING_ONLY)

	print("HOVER_SCOUT_FRONTEND_OK: camera pick, RMB path, mid-drive save, water and fog blocked, mined gallery reached")
	quit(0)

func _check_art(scout: Node3D) -> void:
	var model := scout.find_child("ChassisGeometry",true,false) as MeshInstance3D
	assert(model != null)
	var lamp_materials := 0
	var paneled := false
	for i in model.mesh.get_surface_count():
		var mat := model.mesh.surface_get_material(i) as StandardMaterial3D
		if mat == null: continue
		if mat.resource_name in ["Yellow scout headlamp","Scarlet rear scout light"]:
			assert(mat.emission_enabled)
			var points: PackedVector3Array = model.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			var left := false
			var right := false
			for p in points:
				left = left or p.x < -.10
				right = right or p.x > .10
				assert(p.z > .39 if mat.resource_name == "Yellow scout headlamp" else p.z < -.34)
			assert(left and right)
			lamp_materials += 1
		if mat.resource_name == "Light gray molded hover panels": paneled = true
	assert(paneled and lamp_materials == 2)
	for name in ["Seat","HoverJetLeft","HoverJetRight","HoverRotorLeft","HoverRotorRight","ScannerMount","HeadlampMount"]:
		assert(scout.find_child(name,true,false) != null)

func _act(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _focus(game, point: Vector3) -> void:
	game.world.cam.position = point + Vector3(0,7,0.65)
	game.world.cam.look_at(point)

func _drive(game, cell: Vector2i) -> void:
	var goal := Vector3(cell.x,0,cell.y)
	_focus(game,goal)
	var screen: Vector2 = game.world.cam.unproject_position(goal)
	_click(game,MOUSE_BUTTON_RIGHT,screen,true)
	_click(game,MOUSE_BUTTON_RIGHT,screen,false)

func _click(game, button: MouseButton, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = at
	event.pressed = down
	game.world._unhandled_input(event)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()


func _check_continued_gate(game, version: int, profile: int, gate: Vector2i) -> void:
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m12")
	# A pre-update m12 expedition has this geometry and the LEGACY tempo.
	game.sim.work_tempo = profile
	_act(game,"dig",gate)
	var miner := -1
	for i in 600:
		_tick(game,1)
		miner = game.sim.workers.find_custom(func(w): return w.target == gate and w.state == "digging" and w.progress > .20 and w.progress < .70)
		if miner >= 0:
			break
	assert(miner >= 0)
	var progress: float = game.sim.workers[miner].progress
	var slot := Save.capture("m12",game.sim)
	slot.version = version
	var file := FileAccess.open(Save.SLOT,FileAccess.WRITE)
	var bytes := var_to_bytes(slot)
	file.store_buffer(Save.MAGIC.to_ascii_buffer())
	file.store_buffer(Save._digest(bytes))
	file.store_buffer(bytes)
	file.close()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m12" and game.sim.work_tempo == profile)
	assert(game.sim.workers[miner].target == gate and game.sim.workers[miner].progress == progress)
	var calibrated := Tempo.uses_selective_hand_drilling(profile)
	var duration: float = game.sim._dig_duration(game.sim.workers[miner])
	assert(is_equal_approx(duration/Tempo.CLOCK_RATE,8.0 if calibrated else 1.5625))
	assert(game._miner_task_hint(game.sim.workers[miner]).contains("%") == calibrated)
	assert(not game.sim.can_assign_drill_helper(gate))
	game.sim.advance(duration * (1.0-progress) + 0.1)
	assert(game.sim.cells[gate] == "floor")
	game.hud.menu_requested.emit()
