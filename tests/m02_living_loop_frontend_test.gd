extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Gate := Campaign.PATH_TO_POWER_GATE
const Reserve := Campaign.PATH_TO_POWER_RESERVE
const Road := Vector2i(1,4)
const Pad := Vector2i(1,3)
const Station := Vector2i(1,2)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = ["m01"]
	game.menu.mission_selected.emit("m02")
	if not _expect(game.current_id == "m02" and not game.sim.revealed.has(Reserve), "new mission through campaign, reserve hidden"): return
	game.hud.priority_requested.emit("toggle_auto_collect")
	_click(game,"collect",Reserve)
	if not _expect(game.sim.ore == 30 and game.sim.workers.all(func(w): return w.pile_cell != Reserve), "cannot queue the undiscovered reserve"): return
	game.hud.select_mode("dig")
	game.world.focus_cell(Gate)
	game.world.render(game.sim)
	var cam: Camera3D = game.world.cam
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = cam.unproject_position(Vector3(Gate.x,game.world._wall_height(Gate)*.96,Gate.y))
	root.push_input(click,true)
	if not _expect(game.sim.queued.has(Gate), "a real viewport click can mark the surveyed face"):
		return
	var working := func() -> bool:
		return game.sim.workers.any(func(w): return w.target == Gate and w.path.is_empty() and w.state == "digging" and w.progress >= .34)
	if not _expect(_until(game,working,65.0) and not game.sim.revealed.has(Reserve), "real drill reaches a third before anything is revealed"): return
	var drill: Dictionary = game.sim.workers.filter(func(w): return w.target == Gate and w.state == "digging")[0]
	var progress: float = drill.progress
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	if not _expect(game.current_id == "m02" and not game.sim.revealed.has(Reserve)
		and game.sim.workers.any(func(w): return w.target == Gate and is_equal_approx(w.progress,progress)), "continue mid-drill without discovery or timing reset"): return
	if not _expect(_until(game,func(): return game.sim.revealed.has(Reserve),12.0)
		and game._last_discovered.has(Reserve) and game.world._collapse_bursts.any(func(burst): return burst.cell == Gate),
		"the real breakthrough reveals the reserve and releases loose fragments"): return
	_click(game,"collect",Reserve)
	if not _expect(_until(game,func(): return game.sim.crystals >= 2 and game.sim.ore >= 42,520.0), "real workers take both minerals from the annex to the depot"): return
	_click(game,"upgrade",game.sim.base)
	_click(game,"road",Road)
	if not _expect(_until(game,func(): return game.sim.roads.get(Road,false),100.0), "road carries real power after construction"): return
	_click(game,"teleport_pad",Pad)
	if not _expect(_until(game,func(): return game.sim.structures.has(Pad),95.0), "build pad through UI"): return
	_click(game,"upgrade",Pad)
	_click(game,"power_station",Station)
	var trio := func() -> bool:
		return game.sim.workers.filter(func(w):
			return w.state == "supply_deliver" and w.supply_site == Station and w.cargo == "ore").size() >= 3
	if not _expect(_until(game,trio,40.0), "three workers actually carry ore for the same building at the same time"): return
	var debit: int = game.sim.ore
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	if not _expect(trio.call() and game.sim.ore == debit,"retains all three in-flight deliveries without another debit"): return
	if not _expect(_until(game,func(): return game.sim.finished,180.0) and not game.sim.failed
		and game.sim.structures[Station].powered and game.sim.ore == 10 and game.sim.crystals == 0,
		"powered exit, budget 42−32 and exactly two crystals: %s, ore=%d crystals=%d" % [game.sim.message,game.sim.ore,game.sim.crystals]): return
	print("M02_LIVING_LOOP_OK: gate hidden; resumed drill; real reveal & haul; three parallel builders resumed; powered victory")
	quit(0)

func _click(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _until(game, phase: Callable, cap_seconds: float) -> bool:
	for i in ceili(cap_seconds / .05):
		if phase.call():
			return true
		if game.sim.failed:
			return false
		game.sim.advance(.05)
		if i % 4 == 0:
			game._update_fog()
	return phase.call()

func _expect(condition: bool, label: String) -> bool:
	if not condition:
		push_error(label)
		quit(1)
	return condition
