extends SceneTree
# Original Windows briefing and debrief: five crystals. Fourth and a fifth
# still being carried is not five deliveries; authored landslides remain useful.
const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")
const LEFT := Vector2i(4,8)
const MIDDLE_GATE := Vector2i(8,7)
const UPPER_GATE := Vector2i(12,5)
const EAST_GATE := Vector2i(15,12)
const FIFTH := Vector2i(20,12)
const SIXTH := Vector2i(17,13)
const SLOPE := Vector2i(6,6)
const SIDE_RUBBLE := Vector2i(5,6)
const CEILING := Vector2i(6,7)
var game

func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m01","m02"]
	game.menu.mission_selected.emit("m05")
	var export_path := OS.get_environment("RR_WRITE_PRE_M05")
	assert(game.current_id=="m05" and game.sim.goal==(5 if export_path.is_empty() else 6))
	assert(game.sim.crystals == 0 and not game.sim.stored_crystal_goal and not game.sim.require_landslide_clear)
	if "--reinforce" in OS.get_cmdline_user_args():
		game.hud.select_mode("reinforce")
		game.world.tile_pressed.emit(SLOPE)
		assert(until(func(): return game.sim.reinforced_walls.has(SLOPE),6))
		assert(not game.sim.finished)
		game.hud.select_mode("dig")
	step(34.0)
	var reinforced: bool = game.sim.reinforced_walls.has(SLOPE)
	assert(game.sim.cells[CEILING] == ("floor" if reinforced else "rubble"))
	assert(game.sim.rubble_depth.get(SIDE_RUBBLE, 0) >= 2 or reinforced)
	for cell in [LEFT, MIDDLE_GATE, UPPER_GATE, EAST_GATE, Vector2i(11,3), Vector2i(12,8), Vector2i(13,12)]:
		excavate(cell)
	assert(until(func(): return game.sim.delivered_crystals == 4,75.0))
	assert(not game.sim.finished and not game.hud._victory.visible)
	game.world.tile_pressed.emit(FIFTH)
	assert(until(func():
		return game.sim.workers.any(func(w): return w.state == "hauling" and w.cargo == "crystal")
	,90.0))
	assert(game.sim.delivered_crystals == 4 and not game.sim.finished and not game.hud._victory.visible)
	game.hud.save_requested.emit()
	var checkpoint := Save.read_checkpoint("m05")
	assert(checkpoint.state.delivered_crystals == 4 and checkpoint.state.goal == game.sim.goal)
	if not export_path.is_empty():
		assert(FileAccess.open(export_path,FileAccess.WRITE).store_buffer(FileAccess.get_file_as_bytes(ProjectSettings.globalize_path(Save.SLOT))))
		print("M05_PRE_CORRECTION_QUOTA6_FIXTURE")
		quit()
		return
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.hud._objective.text.contains("5 кристаллов") and game.sim.delivered_crystals==4 and not game.sim.finished)
	assert(until(func(): return game.sim.finished,75.0))
	assert(game.sim.delivered_crystals == 5 and game.sim.crystals == 5 and game.hud._victory.visible)
	assert(game.sim.rubble_depth.get(SIDE_RUBBLE, 0) >= 2 or reinforced)
	if "--screenshot" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[-1]) == OK)
	var old_path := OS.get_environment("RR_READ_PRE_M05")
	if old_path.is_empty():
		old_path = "res://tests/fixtures/pre_hold_up_quota_m05_v31.rrs"
	var old := Save.read_slot(old_path)
	assert(old.version == 31 and old.mission_id == "m05" and old.state.goal == 6 and old.state.delivered_crystals == 4)
	assert(game._restore_mission_slot(old))
	assert(game.hud._objective.text.contains("6 кристаллов") and game.sim.goal == 6)
	assert(until(func(): return game.sim.delivered_crystals == 5,75.0))
	assert(not game.sim.finished and not game.hud._victory.visible)
	excavate(SIXTH)
	assert(until(func(): return game.sim.finished,75.0) and game.sim.delivered_crystals == 6)
	print("M05_GENUINE_LEGACY_QUOTA6_OK")
	print("M05_QUOTA_FRONTEND_OK: 4 + fifth in transit fails, delivery 5 wins, reinforced=",reinforced)
	quit()

func excavate(cell: Vector2i) -> void:
	assert(until(func(): return game.sim.revealed.has(cell),90.0))
	game.world.tile_pressed.emit(cell)
	assert(game.sim.queued.has(cell))
	assert(until(func(): return not game.sim.queued.has(cell),90.0))

func step(seconds: float) -> void:
	game.sim.advance(seconds)
	game._update_fog()
	game._process(0.0)

func until(predicate: Callable, period: float) -> bool:
	for i in range(ceili(period * 10)):
		step(0.1)
		if predicate.call(): return true
	return predicate.call()
