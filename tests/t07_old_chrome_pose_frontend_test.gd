extends SceneTree
## Fixture: unmodified v139 (7dfc46a), ordinary cut at 50% in the real practice.
## Run in a clean test profile, separate from the player's saves.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const PracticeSlot := "user://crusher_practice.rrs"
const Fixture := "res://tests/fixtures/pre_chrome_cutter_practice_v31.rrs"
const FixtureSHA := "01128a1e0edd5c50e299c21d3577dd95fcd07724564fba6250a0c7fbeaf5cb7f"
const Face := Vector2i(7,3)
const BeamPosition := Vector2i(8,3)
const BeamFace := Vector2i(10,3)
const Crystal := Vector2i(11,3)
var game

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if FileAccess.file_exists(PracticeSlot):
		push_error("Run the Chrome save fixture test in a fresh test profile.")
		quit(1)
		return
	assert(FileAccess.get_sha256(Fixture) == FixtureSHA)
	var recorded := Save.read_slot(Fixture)
	assert(recorded.version == 31 and recorded.mission_id == Campaign.CRUSHER_PRACTICE_ID)
	var out := FileAccess.open(PracticeSlot,FileAccess.WRITE)
	assert(out != null and out.store_buffer(FileAccess.get_file_as_bytes(Fixture)))
	out.close()
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	assert(game.CRUSHER_PRACTICE_SLOT == PracticeSlot)
	_continue_practice()
	assert(game.current_id == Campaign.CRUSHER_PRACTICE_ID)
	var i: int = game.sim.workers.find_custom(func(w): return w.vehicle == "chrome_crusher")
	assert(i >= 0)
	var worker: Dictionary = game.sim.workers[i]
	assert(worker.state == "digging" and worker.cell == Vector2i(6,3) and worker.target == Face)
	assert(is_equal_approx(worker.progress,.5) and worker.get("crusher_pulses",0) == 0)
	assert(game.sim.cells[Face] == "hard_rock" and game.sim.crystals == 1)
	for render_step in 14:
		game.world.render(game.sim)
	_assert_contact(i)
	assert(is_equal_approx(worker.progress,.5), "Rendering must not advance the restored cut.")
	assert(_wait(func(): return game.sim.cells[Face] == "floor"))
	assert(game.sim.crystals == 1 and worker.get("crusher_pulses",0) == 0)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(i)
	game.world.ground_command.emit(BeamPosition)
	assert(_wait(func(): return worker.cell == BeamPosition and worker.state == "idle"))
	game.world.vehicle_pressed.emit(i)
	assert(game.hud._mode_selectable("crusher_beam"))
	var time_before: int = game.sim.elapsed_ticks
	_act("crusher_beam",BeamFace)
	assert(game.sim.cells[BeamFace] == "floor" and game.sim.elapsed_ticks == time_before)
	assert(game.sim.crystals == 0 and worker.get("crusher_pulses",0) == 3)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	_continue_practice()
	assert(game.sim.workers[i].crusher_pulses == 3 and game.sim.crystals == 0)
	_act("dig",Crystal)
	assert(_wait(func(): return game.sim.finished))
	game._process(0.0)
	assert(game.sim.delivered_crystals == 1 and game.hud._victory.visible)
	assert(Save.delete_slot(PracticeSlot) == OK)
	print("T07_OLD_CHROME_POSE_FRONTEND_OK exact v139 slot, preserved .5 phase; finished to victory")
	quit(0)

func _assert_contact(i: int) -> void:
	var rig: Node3D = game.world.fleets[i]
	var head := rig.find_child("DrillHead",true,false) as MeshInstance3D
	var wall := game.world.terrain[Face] as MeshInstance3D
	assert(head != null and wall != null and absf(head.rotation.z) > 0.1)
	var heading := rig.global_basis.z.normalized()
	var origin := head.global_position - heading * (head.global_position-rig.global_position).dot(heading)
	var rock := INF
	var triangles := wall.mesh.get_faces()
	for j in range(0,triangles.size(),3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(origin,heading,wall.to_global(triangles[j]),wall.to_global(triangles[j+1]),wall.to_global(triangles[j+2]))
		if hit != null:
			rock = minf(rock,(hit-origin).dot(heading))
	var tip := -INF
	for s in head.mesh.get_surface_count():
		for point in head.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			tip = maxf(tip,(head.to_global(point)-origin).dot(heading))
	assert(absf(tip-rock) < .020 and head.get_parent().position.z > .05)

func _continue_practice() -> void:
	game.menu._list("training")
	assert(game.menu._rows.size() == 8)
	game.menu._rows[6].pressed.emit()
	var launch := _button(game.menu._brief,"Продолжить практику")
	assert(is_instance_valid(launch) and launch.visible and not launch.disabled)
	launch.pressed.emit()

func _button(node: Node, caption: String) -> Button:
	if node is Button and node.text == caption:
		return node
	for child in node.get_children():
		var found := _button(child,caption)
		if found != null:
			return found
	return null

func _act(mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _wait(condition: Callable) -> bool:
	for tick in 1000:
		if condition.call(): return true
		game.sim.advance(.05)
		game._update_fog()
	return condition.call()
