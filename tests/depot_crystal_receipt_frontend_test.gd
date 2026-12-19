extends SceneTree
## Actual m02 crystal receipt, plus committed economic cases that must not flash.
const Game := preload("res://game/main.tscn")
const Sim := preload("res://game/mine_sim.gd")
const STEP := 1.0/60.0
const SEAM := Vector2i(6,1)
var game: Node
var receipts: Array = []

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280,720)
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m01"]
	game.menu.mission_selected.emit("m02")
	game.sim.depot_crystal_delivered.connect(func(at): receipts.append([at,game.sim.delivered_crystals,game.sim.workers[0].cargo]))
	var foot_receipt_ok := await _test_foot_receipt()
	if not foot_receipt_ok or not _test_exclusions():
		quit(1)
		return
	print("DEPOT_CRYSTAL_RECEIPT_FRONTEND_OK: committed foot crystal only, exact tick, pause/fog/save/retry and no visual replay")
	quit()

func _test_foot_receipt() -> bool:
	if game.sim.auto_collect:
		game.hud.priority_requested.emit("toggle_auto_collect")
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(0)
	game.world.ground_command.emit(Vector2i(6,2))
	assert(_until(func(): return game.sim.workers[0].cell == Vector2i(6,2) and game.sim.workers[0].state == "idle"))
	game.world.tile_pressed.emit(SEAM)
	assert(_until(func(): return game.sim.piles.has(SEAM)))
	_order("collect",SEAM)
	var art = game.world._depot_receipt
	assert(_until(func(): return game.sim.workers[0].cargo == "crystal"))
	assert(receipts.is_empty() and not art.needs_frame())
	assert(_until(func(): return game.sim.delivered_crystals == 1))
	assert(game.sim.elapsed_ticks == 840 and receipts == [[game.sim.base,1,""]])
	assert(game.sim.crystals == 1 and game.sim.workers[0].cell == game.sim.base and art.needs_frame())
	var depot: MeshInstance3D = game.world.buildings[game.sim.base].node.get_child(0)
	var lens: int = art._lens
	assert(lens >= 0 and depot.get_surface_override_material(lens) == art._pulse)
	_tick(13)
	var energy: float = art._wash.light_energy
	var emission: Color = art._pulse.emission
	var age: float = art._age
	assert(energy > .6)
	assert(depot.get_aabb().size.y >= .77 and depot.get_aabb().size.y <= .84
		and depot.get_aabb().size.x*depot.scale.x <= .979
		and depot.get_aabb().size.z*depot.scale.z <= .979)
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and not args.is_empty() and args[0].ends_with(".png"):
		game.world.focus_cell(game.sim.base,3.8,PI*.24)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[0]) == OK)
	game.hud.time_requested.emit("pause")
	_tick(12)
	assert(art._pulse.emission == emission and art._wash.light_energy == energy and art._age == age)
	# A view notification while paused does not queue a fresh pulse.
	game._on_depot_crystal_delivered(game.sim.base)
	assert(not art._pending)
	game.hud.time_requested.emit("pause")
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	_tick(3)
	assert(game.current_id == "m02" and game.sim.crystals == 1 and receipts.size() == 1 and not art.needs_frame())
	# Depositing unrefined ore at the same store is not a crystal receipt.
	var ore: int = game.sim.ore
	_order("collect",Vector2i(4,3))
	assert(_until(func(): return game.sim.ore > ore))
	assert(game.sim.ore == ore+1 and receipts.size() == 1 and not art.needs_frame())
	# Neither a stock correction nor a notification for a hidden store reveals it.
	game.sim.delivered_crystals += 1
	_tick(1)
	assert(receipts.size() == 1 and not art.needs_frame())
	assert(game.sim.fog_enabled)
	var base: Vector2i = game.sim.base
	game.sim.revealed.erase(base)
	game._on_depot_crystal_delivered(base)
	assert(not art.needs_frame())
	game.sim.revealed[base] = true
	game.world.render(game.sim,STEP)
	assert(not art.needs_frame())
	game.hud.restart_requested.emit()
	assert(game.sim.delivered_crystals == 0 and not art.needs_frame())
	return true

func _test_exclusions() -> bool:
	var sim := Sim.new()
	var pad := Vector2i(1,1)
	var support := Vector2i(2,1)
	var field := Vector2i(4,1)
	var excluded: Array = []
	sim.depot_crystal_delivered.connect(func(at): excluded.append(at))
	sim.load_mission({"rows":["BW....","......"],"goal":99,"ore":6,"crystals":5,"vehicle_parking":true,
		"collect_piles":true,"auto_collect":false,"initial_piles":[{"cell":field,"crystal":1}]})
	sim.action_at(Vector2i(0,1),"power_station")
	sim.action_at(pad,"teleport_pad")
	sim.action_at(support,"support_station")
	sim.action_at(support,"train_driver")
	sim.advance(5.0)
	sim.action_at(pad,"vehicle_truck")
	sim.advance(3.0)
	assert(sim.vehicle_return_value(0) == 2 and sim.crystals == 0)
	sim.action_at(field,"collect")
	sim.advance(18.0)
	assert(sim.delivered_crystals == 1 and sim.crystals == 1 and excluded.is_empty())
	sim.request_move(0,field)
	sim.advance(3.0)
	assert(sim.request_return_vehicle(0) and sim.piles[field].crystal == 2)
	sim.action_at(field,"collect")
	sim.advance(18.0)
	assert(sim.crystals == 3 and sim.delivered_crystals == 1 and excluded.is_empty())
	return true

func _order(mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _tick(frames: int) -> void:
	for i in frames: game._process(STEP)

func _until(done: Callable) -> bool:
	for i in 1450:
		if done.call(): return true
		game._process(STEP)
	return false
