extends SceneTree
## The actual mission menu picks the frozen palette and the rescue aircraft.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const PcTempo := preload("res://game/pc_tempo.gd")
const Save := preload("res://game/mission_save.gd")
const FROST := preload("res://game/visual/frozen_geology.gdshader")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if FileAccess.file_exists(Save.SLOT):
		push_error("Run this save/continue test with an isolated user data directory.")
		quit(1)
		return
	var game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m09")
	_scan_geology(game,true)
	assert(game.world.abandoned == null, "the unrevealed aircraft is not a map hint")
	_assert_goal(game,"Найдите транспорт.")
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m08")
	_scan_geology(game,true) # Ice as of v326. Use a real earth mission for the negative.
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m01")
	_scan_geology(game,false)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m09" and game.sim.work_tempo == PcTempo.STANDARD)
	_scan_geology(game,true)
	_assert_goal(game,"Найдите транспорт.")
	var transport_cell: Vector2i = game.sim.recover_cell
	var outer_gate := Vector2i(8,13)
	var inner_gate := Vector2i(17,14)
	_dig(game,outer_gate)
	assert(game.sim.queued.has(outer_gate))
	for i in 900:
		game.sim.advance(.05)
		game._update_fog()
		if game.sim.revealed.has(inner_gate): break
	assert(game.sim.revealed.has(inner_gate) and not game.sim.revealed.has(transport_cell))
	_assert_goal(game,"Найдите транспорт.")
	var first_gate_air: float = game.sim.oxygen_remaining
	_dig(game,inner_gate)
	assert(game.sim.queued.has(inner_gate))
	for i in 1100:
		game.sim.advance(.05)
		game._update_fog()
		if game.sim.revealed.has(transport_cell): break
	assert(game.sim.revealed.has(transport_cell) and not game.sim.finished)
	_assert_goal(game,"Транспорт обнаружен. Дождитесь шахтёра.")
	assert(game.sim.message == "Транспорт обнаружен. Дождитесь шахтёра.")
	for i in 12:
		game.sim.advance(.05)
		if game.sim.workers.any(func(w):return w.state=="recovering"):break
	_assert_goal(game,"Шахтёр идёт к транспорту.")
	var discovery_air: float = game.sim.oxygen_remaining
	game.world.render(game.sim)
	var wreck: Node3D = game.world.abandoned
	var ship: Node3D = wreck.get_node("TunnelTransport")
	assert(wreck.position == Vector3(transport_cell.x,0,transport_cell.y) and not ship.has_node("Driver"))
	assert(ship.find_child("RotorLeft",true,false) != null and ship.find_child("RotorRight",true,false) != null)
	assert(wreck.get_node("RecoveryBeacon").visible)
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and not args.is_empty() and args[0].ends_with(".png"):
		game.world.focus_cell(transport_cell, 9.5)
		game._process(0.0)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[0]) == OK)
	for i in 1050:
		game.sim.advance(.05)
		if game.sim.finished: break
	assert(game.sim.finished and game.sim.recovered_vehicle and game.sim.oxygen_remaining > 35.0)
	_assert_goal(game,"Шахтёры дошли до транспорта.")
	var recovery_air: float = game.sim.oxygen_remaining
	assert(game.sim.rubble_depth.get(Vector2i(7,13),0) >= 2 and game.sim.rubble_depth.get(Vector2i(16,9),0) >= 2)
	assert(game.sim.monsters_repelled == 0 and game.sim.monsters.any(func(m):
		return m.kind == "ice" and m.state == "roaming" and m.cell != m.den))
	game.world.render(game.sim)
	assert(wreck == game.world.abandoned and ship.visible and not wreck.get_node("RecoveryBeacon").visible)
	assert(game.sim.workers.all(func(w): return w.vehicle != "tunnel_transport"))
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m06")
	_scan_geology(game,false)
	game.sim.revealed[game.sim.recover_cell] = true
	game.world.render(game.sim)
	var digger: Node3D = game.world.abandoned
	assert(digger.find_child("TunnelTransport",true,false) == null and not digger.find_child("Driver",true,false).visible)
	Save.delete_slot()
	print("FROZEN_FRENZY_FRONTEND_OK: frost through Continue, minerals, two rockfalls, live Ice Monster, discovery and distinct recovery. Air %.2f / %.2f / %.2f; pace %.2fs elapsed at 1x." % [
		first_gate_air, discovery_air, recovery_air, (100.0 - recovery_air) / PcTempo.CLOCK_RATE])
	quit(0)

func _assert_goal(game, expect: String) -> void:
	game._sync_structure_inspection()
	var goal: Label = game.hud._objective
	assert(goal.text == expect, "Visible rescue instruction: " + goal.text)
	var font := goal.get_theme_font("font")
	assert(font.get_string_size(goal.text, HORIZONTAL_ALIGNMENT_LEFT, -1, goal.get_theme_font_size("font_size")).x < goal.size.x,
		"the live objective fits the compact HUD without clipping")

func _scan_geology(game, frozen: bool) -> void:
	var checked := 0
	for c in game.world.terrain:
		var kind: String = game.world.kinds[c]
		if kind not in ["floor","base","rubble","wall","hard","hard_rock","solid","solid_rock","ore","crystal"]: continue
		var tile := game.world.terrain[c] as MeshInstance3D
		var material := tile.get_surface_override_material(0) as ShaderMaterial
		assert((material != null and material.shader == FROST) == frozen)
		if kind in ["ore","crystal"]:
			var host:=tile.get_surface_override_material(1) as ShaderMaterial
			if frozen:assert(host!=null and host.shader==FROST and host.get_shader_parameter("layer")==4)
			else:assert(host==null)
			for surface in range(2,tile.mesh.get_surface_count()):
				assert(tile.get_surface_override_material(surface) == null)
		elif frozen:
			var face := tile.get_surface_override_material(1) as ShaderMaterial
			assert(face.shader == FROST and material.get_shader_parameter("layer") == 0)
			assert(face.get_shader_parameter("layer") == (3 if kind == "wall" else (2 if kind == "rubble" else 1)))
		checked += 1
	assert(checked > 3)

func _dig(game, cell: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(cell)
