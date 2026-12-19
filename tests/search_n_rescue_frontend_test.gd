extends SceneTree
## The 1999 PC-style m07 water route, through the actual mission menu and controls.
const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")
const HOVER_CLUE := "Это его Hover Scout. Ищите шахтёра рядом."
const FROST := preload("res://game/visual/frozen_geology.gdshader")

func _initialize() -> void:
	call_deferred("_test_game")

func _test_game() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m04"]
	game.menu.mission_selected.emit("m07")
	var pad := Vector2i(4,11)
	var first_bank := Vector2i(15,5)
	var abandoned_airframe := Vector2i(20,6)
	var abandoned_hover := Vector2i(19,10)
	var target := Vector2i(22,11)
	assert(game.current_id == "m07" and game.sim.stranded == [target])
	_expect_ice(game, game.sim.base)
	_expect_water(game, Vector2i(6,12))
	assert(game.world.kinds[first_bank] == "fog" and not game.world.terrain.has(first_bank))
	assert(game.sim.goal == 0 and game.sim.rescue_goal == 1 and game.sim.oxygen_remaining < 0)
	assert(game.sim.message != HOVER_CLUE)
	assert(not game.sim.revealed.has(first_bank) and not game.sim.revealed.has(abandoned_hover))
	assert(game.world._unknown_material.get_shader_parameter("frozen_transition"))
	var cap: MeshInstance3D = game.world._unknown_cap
	var vertices := hash(cap.mesh.surface_get_arrays(0))
	var original_kinds := {}
	for c in game.sim.cells:
		if game.sim.revealed.has(c):
			continue
		original_kinds[c] = game.sim.cells[c]
		game.sim.cells[c] = "floor" if game.sim.cells[c] != "floor" else "crystal"
	game.world.render(game.sim)
	assert(original_kinds.size() > 0 and hash(cap.mesh.surface_get_arrays(0)) == vertices)
	for c in original_kinds:
		game.sim.cells[c] = original_kinds[c]
	game.world.render(game.sim)

	for p in [Vector2i(2,10),Vector2i(2,14),Vector2i(4,14),
			Vector2i(3,10),Vector2i(1,13),Vector2i(5,11)]:
		_act(game,"dig",p)
	assert(_wait(game,1200,func(): return game.sim.queued.is_empty() and game.sim.piles.is_empty() \
		and game.sim.workers.all(func(w): return w.state == "idle")))
	_act(game,"dig",Vector2i(1,10))
	assert(_wait(game,1000,func(): return game.sim.crystals == 6 and game.sim.ore == 12 and game.sim.delivered_crystals == 3))
	_act(game,"power_station",Vector2i(3,11))
	_act(game,"support_station",Vector2i(2,11))
	_act(game,"teleport_pad",pad)
	_act(game,"dig",pad)
	assert(game.hud._transport_action.visible and not game.hud._transport_action.disabled)
	game.hud._transport_action.pressed.emit()
	assert(_wait(game,460,func(): return game.sim.workers.any(func(w): return w.get("pilot",false))))
	_act(game,"upgrade",pad)
	_act(game,"vehicle_tunnel_scout",pad)
	assert(_wait(game,500,func(): return game.sim.workers.any(func(w): return w.vehicle == "tunnel_scout")))
	var pilot: int = game.sim.workers.find_custom(func(w): return w.vehicle == "tunnel_scout")
	assert(pilot >= 0 and game.sim.workers[pilot].pilot and game.sim.crystals == 0)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(pilot)
	game.world.ground_command.emit(first_bank)
	assert(game.sim.workers[pilot].state == "idle" and not game.sim.revealed.has(first_bank))
	for waypoint in [Vector2i(6,12),Vector2i(6,11),Vector2i(6,10),Vector2i(6,9),Vector2i(6,8),Vector2i(6,7),
			Vector2i(7,7),Vector2i(8,7),Vector2i(9,7),Vector2i(9,8),Vector2i(9,9),Vector2i(9,10)]:
		_fly(game, pilot, waypoint)
	assert(not game.sim.revealed.has(first_bank) and not game.sim.revealed.has(target) and not game.sim.finished)
	game.world.vehicle_pressed.emit(pilot)
	assert(not game.hud._parking_action.visible or game.hud._parking_action.disabled)
	game.hud._parking_action.pressed.emit()
	assert(game.sim.workers[pilot].vehicle == "tunnel_scout" and not game.sim.parked_vehicles.has(Vector2i(9,10)))
	var surveyed_at_dead_end: Dictionary = game.sim.revealed.duplicate()
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m07" and game.sim.workers[pilot].cell == Vector2i(9,10)
		and game.sim.workers[pilot].pilot and game.sim.revealed == surveyed_at_dead_end)
	_expect_ice(game, game.sim.base)
	_expect_water(game, Vector2i(9,10))
	for waypoint in [Vector2i(9,7),Vector2i(10,7),Vector2i(11,7),Vector2i(11,6),Vector2i(11,5),
			Vector2i(12,5),Vector2i(13,5),Vector2i(14,5)]:
		_fly(game, pilot, waypoint)
	assert(game.sim.revealed.has(first_bank) and not game.sim.revealed.has(target))
	_fly(game, pilot, first_bank)
	game.world.vehicle_pressed.emit(pilot)
	assert(game.hud._parking_action.visible and not game.hud._parking_action.disabled)
	game.hud._parking_action.pressed.emit()
	assert(game.sim.workers[pilot].vehicle.is_empty() and game.sim.parked_vehicles[first_bank].kind == "tunnel_scout")
	_act(game,"dig",Vector2i(17,5))
	assert(_wait(game,760,func(): return game.sim.revealed.has(abandoned_airframe) and game.sim.revealed.has(abandoned_hover)))
	assert(game.sim.parked_vehicles[abandoned_airframe].kind == "tunnel_scout"
		and game.sim.parked_vehicles[abandoned_hover].kind == "hover_scout")
	assert(not game.sim.finished and game.sim.rescued == 0)
	assert(game.sim.message == HOVER_CLUE)
	if not OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name() != "headless":
		game.world.set_view_mode("top")
		game.world.render(game.sim)
		game.world.focus_cell(abandoned_hover, 9.0)
		game.radar.render(game.sim, 0.1)
		game.hud.render(game.sim)
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1]) == OK)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.revealed.has(abandoned_hover) and game.sim.message != HOVER_CLUE)
	game.world.miner_pressed.emit(pilot)
	game.world.tile_pressed.emit(abandoned_airframe)
	assert(game.hud._parking_action.visible and not game.hud._parking_action.disabled)
	game.hud._parking_action.pressed.emit()
	assert(_wait(game,760,func(): return game.sim.workers[pilot].vehicle == "tunnel_scout" and not game.sim.parked_vehicles.has(abandoned_airframe)))
	_fly(game, pilot, Vector2i(18,10))
	assert(game.sim.message != HOVER_CLUE)
	game.world.vehicle_pressed.emit(pilot)
	game.hud._parking_action.pressed.emit()
	assert(game.sim.workers[pilot].vehicle.is_empty())
	_act(game,"dig",Vector2i(20,10))
	assert(_wait(game,900,func(): return game.sim.finished))
	game._process(0.0)
	assert(game.sim.message != HOVER_CLUE)
	assert(game.sim.finished and game.sim.rescued == 1 and game.sim.water_rescued == 0 and game.hud._victory.visible)
	assert(game.sim.cells[Vector2i(5,14)] == "wall" and game.sim.cells[Vector2i(19,13)] == "wall")
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m07")
	_tick(game, 1700)
	assert(not game.sim.failed and not game.sim.finished and game.sim.oxygen_remaining < 0)
	_act(game,"dig",Vector2i(5,14))
	assert(_wait(game,1400,func(): return game.sim.cells.get(Vector2i(5,14)) == "floor"))
	game._update_fog()
	assert(game.sim.revealed.has(Vector2i(19,13)) and not game.sim.revealed.has(target) and not game.sim.finished)
	_act(game,"dig",Vector2i(19,13))
	assert(_wait(game,1800,func(): return game.sim.cells.get(Vector2i(19,13)) == "floor"))
	game._update_fog()
	assert(game.sim.revealed.has(abandoned_hover) and not game.sim.finished and game.sim.message == HOVER_CLUE)
	_act(game,"dig",Vector2i(20,10))
	assert(_wait(game,2200,func(): return game.sim.finished))
	assert(game.sim.rescued == 1 and game.sim.delivered_crystals == 0 and game.sim.parked_vehicles.has(abandoned_hover))
	_expect_ice(game, game.sim.base)
	var legacy := OS.get_environment("RR_READ_PRE_HOVER_M07")
	if legacy.is_empty():
		legacy = "res://tests/fixtures/pre_hover_clue_m07_v31.rrs"
	var old := Save.read_slot(legacy)
	assert(old.version == 31 and old.mission_id == "m07" and old.state.revealed.has(abandoned_hover))
	assert(old.state.parked_vehicles[abandoned_hover].kind == "hover_scout")
	var file := FileAccess.open(Save.SLOT,FileAccess.WRITE)
	assert(file != null and file.store_buffer(FileAccess.get_file_as_bytes(legacy)))
	file.close()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m07" and not game.sim.finished and game.sim.revealed.has(abandoned_hover))
	game._update_fog()
	assert(game.sim.message != HOVER_CLUE and game.sim.rescued == 0)
	print("M07_OLD_DISCOVERY_CONTINUE_OK already found, no duplicate radio clue")
	game.hud.menu_requested.emit()
	game.completed.append("m01")
	game.menu.mission_selected.emit("m02")
	assert(game.current_id == "m02" and not game.world._unknown_material.get_shader_parameter("frozen_transition"))
	print("M07_COLD_ROCK_SCOPE_AND_HIDDEN_CAP_OK")
	print("SEARCH_N_RESCUE_FRONTEND_OK: frozen m07 keeps water and fog, river/save-and-resume and independent dry route win")
	quit(0)

func _expect_ice(game, cell: Vector2i) -> void:
	var tile := game.world.terrain[cell] as MeshInstance3D
	var frost := tile.get_surface_override_material(0) as ShaderMaterial
	assert(frost != null and frost.shader == FROST)

func _expect_water(game, cell: Vector2i) -> void:
	assert(game.world.kinds[cell] == "water")
	var tile := game.world.terrain[cell] as MeshInstance3D
	var material := tile.get_surface_override_material(0) as ShaderMaterial
	assert(material == null or material.shader != FROST)

func _fly(game, pilot: int, cell: Vector2i) -> void:
	assert(game.sim.revealed.has(cell), "unsurveyed waypoint: " + str(cell))
	game.world.vehicle_pressed.emit(pilot)
	game.world.ground_command.emit(cell)
	_tick(game,60)
	assert(game.sim.workers[pilot].cell == cell, "flight failed: " + str(cell))

func _act(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()

func _wait(game, frames: int, condition: Callable) -> bool:
	for i in frames:
		if condition.call():
			return true
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
	return condition.call()
