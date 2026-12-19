extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const Rules := Campaign.DrillRelay
const FILE := "user://drill_relay.rrs"
var game: Node

func _initialize() -> void: call_deferred("_test")

func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	assert(is_equal_approx(game.world.top_camera_elevation, game.world.CAMERA_ELEVATION))
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit(Campaign.CRUSHER_PRACTICE_ID)
	game.hud.save_requested.emit()
	var standard := FileAccess.get_file_as_bytes(Save.SLOT)
	var crusher := FileAccess.get_file_as_bytes(game.CRUSHER_PRACTICE_SLOT)
	assert(not standard.is_empty() and not crusher.is_empty())
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit(Rules.ID)
	var sim = game.sim
	assert(game.current_id == Rules.ID and sim.workers.size() == 1 and sim.workers[0].driver)
	assert(game.world.top_camera_elevation > game.world.CAMERA_ELEVATION and game.world.lesson_display_cell == sim.NONE)
	assert(sim.workers[0].vehicle == "small_digger" and sim.revealed.has(Rules.FACES[0]))
	assert(not sim.revealed.has(Rules.GRINDER) and not game._known_parked(Rules.CRUSHER))
	# A hidden later gate and the wrong pilot cannot be tasked prematurely.
	sim.request_parked_board(0,Rules.CRUSHER)
	_mark(Rules.FACES[1])
	assert(sim.workers[0].state == "idle" and sim.queued.is_empty())
	assert(Save.capture(Rules.ID,sim).version == 31)
	assert(not Save.restore(sim,Save.capture("t07",sim)), "Chrome may not leak into regular parked records")
	game.hud.save_requested.emit()
	assert(Save.read_slot(FILE).state.parked_vehicles[Rules.CRUSHER].kind == "chrome_crusher")
	_mark(Rules.FACES[0])
	_wait(func(): return sim.cells[Rules.FACES[0]] == "floor")
	assert(game._known_parked(Rules.GRINDER) and not game._known_parked(Rules.CRUSHER))
	_mark(Rules.FACES[1])
	assert(sim.queued.is_empty(), "Small Digger cannot bypass its handoff by drilling the next gate")
	_dismount()
	_board(Rules.GRINDER)
	assert(sim.workers[0].state == "boarding_parked")
	game.hud.save_requested.emit()
	assert(Save.read_slot(FILE).state.workers[0].state == "boarding_parked")
	game.hud.menu_requested.emit()
	game.menu.mission_checkpoint_requested.emit(Rules.ID)
	assert(game.current_id == Rules.ID and sim.workers[0].state == "boarding_parked")
	game.hud.time_requested.emit("pause")
	var elapsed: int = sim.elapsed_ticks
	for i in 30: game._process(.05)
	assert(sim.elapsed_ticks == elapsed)
	game.hud.time_requested.emit("pause")
	_wait(func(): return sim.workers[0].vehicle == "granite_grinder")
	_mark(Rules.FACES[1])
	_wait(func(): return sim.cells[Rules.FACES[1]] == "floor")
	assert(game._known_parked(Rules.CRUSHER) and not sim.revealed.has(Rules.CRYSTAL))
	_dismount()
	_board(Rules.CRUSHER)
	_wait(func(): return sim.workers[0].vehicle == "chrome_crusher")
	assert(not sim.can_inspect_dismount(sim.workers[0]) and not sim.request_crusher_beam(0,Rules.FACES[2]))
	_mark(Rules.FACES[2])
	_wait(func(): return sim.cells[Rules.FACES[2]] == "floor")
	assert(sim.revealed.has(Rules.CRYSTAL) and sim.piles[Rules.CRYSTAL].crystal == 1 and not sim.finished)
	assert(game.world.lesson_display_cell == Rules.EXIT)
	game.world.vehicle_pressed.emit(0)
	game.world.ground_command.emit(Rules.EXIT)
	_wait(func(): return sim.workers[0].cell == Rules.EXIT and sim.workers[0].state == "idle")
	_dismount()
	assert(sim.parked_vehicles[Rules.EXIT].kind == "chrome_crusher")
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.mission_checkpoint_requested.emit(Rules.ID)
	assert(sim.parked_vehicles[Rules.EXIT].kind == "chrome_crusher" and sim.workers[0].vehicle.is_empty())
	game.hud.select_mode("collect")
	game.world.tile_pressed.emit(Rules.CRYSTAL)
	_wait(func(): return sim.finished)
	assert(sim.delivered_crystals == 1 and not game.completed.has(Rules.ID))
	assert(FileAccess.get_file_as_bytes(Save.SLOT) == standard and FileAccess.get_file_as_bytes(game.CRUSHER_PRACTICE_SLOT) == crusher)
	game.hud.menu_requested.emit()
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	assert(is_equal_approx(game.world.top_camera_elevation, game.world.CAMERA_ELEVATION) and game.world.lesson_display_cell == game.sim.NONE)
	print("DRILL_RELAY_FRONTEND_OK: three actual contact digs, same pilot, blocked cheats/fog/beam, pause, independent v31 boarding and exit Continue, delivered crystal, ordinary slots exact")
	quit(0)

func _mark(cell: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(cell)

func _dismount() -> void:
	game.world.vehicle_pressed.emit(0)
	game.hud.vehicle_dismount_requested.emit()
	assert(game.sim.workers[0].vehicle.is_empty())

func _board(cell: Vector2i) -> void:
	game.world.miner_pressed.emit(0)
	game.world.parked_vehicle_pressed.emit(cell)
	game.hud.parked_board_requested.emit()

func _wait(done: Callable) -> void:
	for i in 400:
		if done.call(): return
		game._process(.05)
	assert(done.call(), game.sim.message)
