extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Simulation := preload("res://game/mine_sim.gd")
const Save := preload("res://game/mission_save.gd")
const STAND := Vector2i(7,4)
const HOST := Vector2i(8,4)
var _game

func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	root.size = Vector2i(1280,720)
	_game = Game.instantiate()
	root.add_child(_game)
	await process_frame
	_game.set_process(false)
	_game.completed = Campaign.PLAYABLE.keys()
	assert(_mount_foot_face())
	if OS.get_cmdline_user_args().has("--baseline"):
		_key(KEY_UP)
		assert(_game.sim.workers[1].state == "idle" and not _game.sim.queued.has(HOST))
		print("FOLLOW_AUTO_DRILL_BASELINE_GAP: selected adjacent miner sees known crystal but forward arrow performs no action")
		quit(0)
		return
	assert(_assert_refusals())
	assert(await _assert_claim_and_continue())
	assert(_assert_team_claim())
	assert(_assert_tools())
	assert(_assert_slug_parity())
	assert(_assert_digger())
	print("FOLLOW_AUTO_DRILL_FRONTEND_OK: adjacent selected foot and rig, normal duration/yield, no double claim, saved existing state, modal/fog/tools/slug safe")
	quit(0)

func _mount_foot_face() -> bool:
	_start("m02")
	_game.hud.priority_requested.emit("toggle_auto_collect")
	_pick_worker(1)
	assert(_game._selected_miner == 1)
	assert(_drive(1,STAND))
	_key(KEY_F2)
	assert(_game.world.view_mode == "shoulder" and _game.world.camera_worker == 1)
	_face(Vector2i.RIGHT)
	assert(_game.sim.cells[HOST] == "crystal" and _game.sim.revealed.has(HOST))
	return true

func _assert_refusals() -> bool:
	var sim = _game.sim
	var w: Dictionary = sim.workers[1]
	var snapshot: Array = sim.queued.duplicate()
	_face(Vector2i.LEFT)
	_key(KEY_DOWN) # Reverse is not drilling.
	_face(Vector2i.RIGHT)
	_key(KEY_SPACE)
	_key(KEY_UP)
	assert(_game.paused and w.state == "idle" and sim.queued == snapshot)
	_key(KEY_SPACE)
	_key(KEY_ESCAPE)
	_key(KEY_UP)
	assert(_game.pause_menu.visible and w.state == "idle" and sim.queued == snapshot)
	_key(KEY_F10)
	_key(KEY_UP)
	assert(_game.graphics_menu.visible and w.state == "idle" and sim.queued == snapshot)
	_key(KEY_ESCAPE)
	_key(KEY_ESCAPE)
	var edit := LineEdit.new()
	root.add_child(edit)
	edit.grab_focus()
	_key(KEY_UP)
	assert(w.state == "idle" and sim.queued == snapshot)
	edit.release_focus()
	root.remove_child(edit)
	edit.queue_free()
	_game.hud.select_mode("collect")
	_key(KEY_UP)
	assert(w.state == "idle" and sim.queued == snapshot)
	_game.hud.select_mode("dig")
	sim.revealed.erase(HOST)
	_game.world.render(sim)
	_key(KEY_UP)
	assert(w.state == "idle" and not sim.revealed.has(HOST) and sim.queued == snapshot)
	sim.revealed[HOST] = true
	for blocked in ["hard_rock","solid_rock","water","lava"]:
		sim.cells[HOST] = blocked
		_game.world.render(sim)
		_key(KEY_UP)
		assert(w.state == "idle" and w.cell == STAND and sim.queued == snapshot)
	sim.cells[HOST] = "wall"
	_game.world.render(sim)
	for occupied in [sim.blast_cells,sim.reinforced_walls,sim.staged_seams,sim.assisted_drill_work]:
		occupied[HOST] = 1
		_key(KEY_UP)
		assert(w.state == "idle" and sim.queued == snapshot and occupied.has(HOST))
		occupied.erase(HOST)
	sim.cells[HOST] = "crystal"
	for unavailable in ["carrier_stowed","hauling"]:
		w.state = unavailable
		_key(KEY_UP)
		assert(w.state == unavailable and sim.queued == snapshot)
	w.state = "idle"
	w.cargo = "ore"
	_key(KEY_UP)
	assert(w.cargo == "ore" and sim.queued == snapshot)
	w.cargo = ""
	w.stun = 1.0
	_key(KEY_UP)
	assert(w.state == "idle" and w.stun == 1.0 and sim.queued == snapshot)
	w.stun = 0.0
	sim._erosion_cells.append(STAND)
	_key(KEY_UP)
	assert(w.state == "idle" and sim.queued == snapshot)
	sim._erosion_cells.erase(STAND)
	var rules: Array = sim.allowed_modes.duplicate()
	sim.allowed_modes.erase("dig")
	_key(KEY_UP)
	assert(w.state == "idle" and sim.queued == snapshot)
	sim.allowed_modes.assign(rules)
	return true

func _assert_claim_and_continue() -> bool:
	var sim = _game.sim
	_game.world.render(sim)
	sim.toggle_job(HOST) # Queue has not yet been dispatched.
	var source: Dictionary = sim.workers[1]
	var position: Vector2 = source.pos
	var stock: int = sim.crystals
	var hits := []
	sim.excavation_sound.connect(func(cue, cell):
		if cell == HOST: hits.append(cue))
	_key(KEY_UP)
	_key(KEY_UP)
	assert(source.state == "moving" and source.cell == STAND and source.pos == position and source.path.is_empty() and source.target == HOST)
	assert(sim.queued.count(HOST) == 1 and _claimants(HOST) == [1])
	var expected: float = sim._dig_duration(source)
	assert(is_equal_approx(expected, 3.2))
	assert(_tick_until(func(): return source.progress > .30))
	assert(source.state == "digging" and sim.cells[HOST] == "crystal" and _claimants(HOST) == [1])
	var saved: float = source.progress
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[-1].ends_with(".png") and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1]) == OK)
	var fresh_snapshot: Dictionary = Save.capture("m02",sim)
	assert(fresh_snapshot.state.workers[1].state == "digging")
	_key(KEY_F5)
	assert(Save.read_slot().state.workers[1].progress == saved)
	_game.hud.menu_requested.emit()
	_game.menu.continue_requested.emit()
	assert(_game.current_id == "m02" and _game.sim.workers[1].progress == saved)
	assert(sim == _game.sim) # Continue restores state in the same live simulation.
	assert(_claimants(HOST) == [1] and sim.queued.count(HOST) == 1)
	var remaining := 0.0
	while sim.cells[HOST] != "floor" and remaining < 8.0:
		_tick(.05)
		remaining += .05
	assert(sim.cells[HOST] == "floor" and absf(remaining - (1.0-saved)*expected) < .061)
	assert(sim.crystals == stock and sim.piles[HOST] == {"ore":0,"crystal":1} and not sim.queued.has(HOST) and hits == ["dig"],
		str([sim.crystals,stock,sim.piles.get(HOST),sim.queued,hits]))
	return true

func _assert_team_claim() -> bool:
	assert(_mount_foot_face())
	var sim = _game.sim
	_key(KEY_F1)
	_pick_worker(0)
	assert(_drive(0,Vector2i(8,3)))
	# Generic dispatcher ties two already-adjacent workers; index 0 wins.
	sim.toggle_job(HOST)
	_tick(.05)
	assert(_claimants(HOST) == [0])
	_game.world.miner_pressed.emit(1)
	_key(KEY_F2)
	_face(Vector2i.RIGHT)
	var progress: float = sim.workers[0].progress
	_key(KEY_UP)
	assert(_claimants(HOST) == [0] and sim.workers[0].progress == progress and sim.queued.count(HOST) == 1)
	return true

func _assert_tools() -> bool:
	_start("t02")
	var sim = _game.sim
	var wall := Vector2i(3,3)
	_pick_worker(0)
	assert(_drive(0,sim.base))
	_key(KEY_F3)
	_face(Vector2i.RIGHT)
	_key(KEY_UP)
	assert(sim.strict_tools and sim.workers[0].get("tools", []).is_empty() and sim.cells[wall] == "dirt" and sim.queued.is_empty())
	_game.hud.miner_tool_requested.emit("drill")
	assert(_tick_until(func(): return sim.workers[0].state == "idle" and sim.workers[0].get("tools", []).has("drill")))
	_key(KEY_UP)
	assert(_claimants(wall) == [0] and sim.queued.count(wall) == 1)
	assert(_tick_until(func(): return sim.cells[wall] == "rubble"))
	return true

func _assert_digger() -> bool:
	_start("m24")
	var sim = _game.sim
	if sim.auto_collect:
		_game.hud.priority_requested.emit("toggle_auto_collect")
	var pad := Vector2i(4,8)
	_act("power_station",Vector2i(3,7))
	_act("teleport_pad",pad)
	assert(_tick_until(func(): return sim.structures.get(pad,{}).get("powered",false)))
	_act("vehicle",pad)
	assert(_tick_until(func(): return sim.workers.any(func(w): return w.vehicle == "small_digger")))
	var i: int = sim.workers.find_custom(func(w): return w.vehicle == "small_digger")
	_game.hud.select_mode("dig")
	_pick_worker(i)
	assert(_game._selected_vehicle == i)
	var target := Vector2i(7,6)
	assert(_drive(i,Vector2i(7,5)))
	_key(KEY_F3)
	assert(_game.world.camera_worker == i)
	_face(Vector2i.DOWN)
	assert(sim.cells[target] == "ore" and sim.revealed.has(target))
	var hits := []
	sim.excavation_sound.connect(func(cue,cell):
		if cell==target: hits.append(cue))
	var state: Dictionary = sim.workers[i]
	_key(KEY_UP)
	assert(state.target == target and state.path.is_empty() and state.vehicle == "small_digger" and _claimants(target) == [i])
	assert(sim.classic_digger_upgrades() and is_equal_approx(sim._dig_duration(state),2.0*Simulation.PcTempo.CLOCK_RATE))
	assert(_tick_until(func(): return sim.cells[target] == "floor"))
	assert(hits == ["drill"] and sim.piles[target] == {"ore":1,"crystal":0})
	return true

func _assert_slug_parity() -> bool:
	var generic := Simulation.new()
	var direct := Simulation.new()
	var host := Vector2i(3,1)
	var plant := Vector2i(1,2)
	var den := Vector2i(3,2)
	var map := {"rows":["SSSSSS","SBWCLS","S....S","SSSSSS"],"goal":99,"ore":9,"crystals":13,
		"collect_piles":true,"stock_slug_dens":[den],"stock_slug_seed":17,"stock_slug_cadence":1.0}
	for sim in [generic,direct]:
		sim.load_mission(map)
		sim.set_auto_collect(false)
		sim.action_at(plant,"power_station")
		assert(sim.structures.has(plant) and sim.structures[plant].powered)
	generic.toggle_job(host)
	assert(direct.request_follow_drill(0,Vector2i.RIGHT))
	for i in 200:
		generic.advance(.05)
		direct.advance(.05)
		assert(generic.monsters == direct.monsters and generic.slug_drains == direct.slug_drains)
		if generic.slug_drains.has(plant): break
	assert(generic.slug_drains.has(plant) and direct.piles.get(host,{}) == generic.piles.get(host,{}) and direct.cells[host] == "floor")
	return true

func _start(id: String) -> void:
	_game.menu.mission_selected.emit(id)
	assert(_game.current_id == id)
	_game._process(0.0)

func _claimants(target: Vector2i) -> Array:
	var result := []
	for i in _game.sim.workers.size():
		if _game.sim.workers[i].target == target: result.append(i)
	return result

func _face(direction: Vector2i) -> void:
	for i in 4:
		if _game.world.follow_cursor_direction(_game.world.camera_worker) == direction: return
		_key(KEY_LEFT)
	assert(_game.world.follow_cursor_direction(_game.world.camera_worker) == direction)

func _act(action: String, tile: Vector2i) -> void:
	_game.hud.select_mode(action)
	_game.world.tile_pressed.emit(tile)

func _drive(index: int, tile: Vector2i) -> bool:
	_game.world.ground_command.emit(tile)
	return _tick_until(func(): return _game.sim.workers[index].state == "idle" and _game.sim.workers[index].cell == tile)

func _pick_worker(index: int) -> void:
	var world = _game.world
	world.render(_game.sim)
	var at: Vector3 = world.miners[index].global_position + Vector3(0,.42,0)
	if world.fleets.has(index):
		var rig: Node3D = world.fleets[index]
		var bounds: AABB = rig.get_meta("pick_bounds")
		at = rig.to_global(bounds.get_center())
	world.cam.position = at + Vector3(-.15,8.0,.93)
	world.cam.look_at(at)
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = world.cam.unproject_position(at)
		mouse.pressed = down
		root.push_input(mouse,true)

func _key(k: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = down
		root.push_input(e,true)

func _tick(delta: float) -> void:
	_game.sim.advance(delta)
	_game._update_fog()

func _tick_until(done: Callable, cap := 750) -> bool:
	for i in cap:
		if done.call(): break
		_tick(.05)
	_game._process(0.0)
	return done.call()
