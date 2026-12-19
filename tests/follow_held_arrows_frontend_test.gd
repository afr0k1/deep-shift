extends SceneTree
# Uses the actual viewport input route; no OS key-repeat events are needed.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const UNIT := 1
const START := Vector2i(4,2)
const WALL := Vector2i(11,3)
var _game
func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	root.size = Vector2i(1280,720)
	_game = Game.instantiate()
	root.add_child(_game)
	await process_frame
	_game.set_process(false)
	_game.completed = Campaign.PLAYABLE.keys()
	if OS.get_cmdline_user_args().has("--baseline"):
		assert(_mount(START,KEY_F2))
		_send(KEY_UP,true)
		_frames(5.0,30)
		assert(_worker().cell == START+Vector2i.RIGHT and _worker().state == "idle")
		_send(KEY_UP,false)
		print("HELD_ARROWS_BASELINE_GAP: one physical down and no echoes moved exactly one cell after 5 s")
		quit(0)
		return
	assert(_frame_rate_and_release())
	assert(_held_backward())
	assert(_modal_and_context())
	assert(await _focus_loss())
	assert(_blocked_inputs())
	assert(_first_wall_only())
	print("FOLLOW_HELD_ARROWS_FRONTEND_OK: stable fixed-boundary hold at 10/30/120 Hz, release/focus/view/modal/selection, backward, blockers, one wall and no chaining")
	quit(0)

func _frame_rate_and_release() -> bool:
	var controls := []
	for fps in [10,30,120]:
		assert(_mount(START,KEY_F2))
		var start_tick: int = _game.sim.elapsed_ticks
		_send(KEY_UP,true)
		# This simulates elapsed render-frame times through the actual Main loop.
		_frames(5.5,fps)
		var w := _worker()
		assert(w.cell.x >= START.x+2 and w.state == "direct_move")
		assert(w.cell.y == START.y and w.target == w.cell+Vector2i.RIGHT)
		assert(not Vector2(w.pos).is_equal_approx(Vector2(w.cell)))
		controls.append([w.cell,w.target,Vector2(w.pos).snapped(Vector2.ONE*.0001),_game.sim.elapsed_ticks-start_tick])
		var destination: Vector2i = w.target
		_send(KEY_UP,false)
		var point: Vector2 = w.pos
		assert(w.state == "direct_move" and w.pos == point and w.target == destination)
		# A stale typematic key can't restart it.
		_send(KEY_UP,true,true)
		_frames(4.0,fps)
		assert(w.state == "idle" and w.cell == destination)
	assert(controls[0] == controls[1] and controls[1] == controls[2],str(controls))
	print("HELD_ARROWS_FRAME_RATE: 10/30/120 identical [cell,target,position,sim ticks] ",controls[0])
	return true

func _held_backward() -> bool:
	assert(_mount(Vector2i(10,2),KEY_F3))
	_send(KEY_DOWN,true)
	_frames(5.5,60)
	var w := _worker()
	assert(w.cell.x <= 8 and w.target == w.cell+Vector2i.LEFT)
	assert(_game.world.follow_cursor_direction(UNIT) == Vector2i.RIGHT)
	var destination: Vector2i = w.target
	_send(KEY_DOWN,false)
	_frames(3.0,60)
	assert(w.cell == destination and w.state == "idle")
	return true

func _modal_and_context() -> bool:
	for variant in ["pause_time","pause_menu","graphics","view","tab","gui","other_selection"]:
		assert(_mount(START,KEY_F2))
		_send(KEY_UP,true)
		_frames(.5,30)
		var w := _worker()
		var destination: Vector2i = w.target
		assert(w.state=="direct_move" and not Vector2(w.pos).is_equal_approx(Vector2(w.cell)))
		match variant:
			"pause_time":
				_tap(KEY_SPACE)
				var held_pos: Vector2 = w.pos
				_frames(.6,30)
				assert(w.pos == held_pos)
				_tap(KEY_SPACE)
			"pause_menu":
				_tap(KEY_ESCAPE)
				assert(_game.pause_menu.visible)
				_tap(KEY_ESCAPE)
			"graphics":
				_tap(KEY_F10)
				assert(_game.graphics_menu.visible)
				_tap(KEY_ESCAPE)
			"view":
				_tap(KEY_F1)
				_tap(KEY_F3)
			"tab":
				_tap(KEY_TAB)
				assert(_game.world.camera_worker != UNIT)
				_tap(KEY_F2)
			"gui":
				var edit := LineEdit.new()
				root.add_child(edit)
				edit.grab_focus()
				assert(edit.has_focus())
				edit.release_focus()
				root.remove_child(edit)
				edit.queue_free()
			"other_selection":
				# Same selection signals actual viewport picking uses.
				_game.world.miner_pressed.emit(0)
				_game.world.miner_pressed.emit(UNIT)
		# Do not send key-up until the actor is already stationary again.
		_frames(3.0,30)
		assert(w.cell == destination and w.state == "idle",variant)
		_send(KEY_UP,false)
	return true

func _focus_loss() -> bool:
	assert(_mount(START,KEY_F2))
	var args := OS.get_cmdline_user_args()
	var real_x11 := DisplayServer.get_name() == "X11" and args.size() == 2 and args[0] == "--x11-focus-helper"
	if real_x11:
		root.gui_embed_subwindows = false
		assert(_give_x11_focus(args[1],root))
		for i in 30:
			if root.has_focus(): break
			await process_frame
		assert(root.has_focus())
	var focus_lost := [false]
	var mark := func(): focus_lost[0] = true
	root.focus_exited.connect(mark)
	_send(KEY_UP,true)
	_frames(.5,30)
	var destination: Vector2i = _worker().target
	if not real_x11:
		# Portable callback injection; optional X11 helper also proves the
		# real OS focus notification under the no-window-manager test server.
		root.focus_exited.emit()
	else:
		var other := Window.new()
		other.title = "Follow hold focus test"
		other.size = Vector2i(180,120)
		root.add_child(other)
		other.show()
		await process_frame
		assert(_give_x11_focus(args[1],other))
		for i in 30:
			if focus_lost[0] and other.has_focus(): break
			await process_frame
		assert(focus_lost[0] and other.has_focus(), "Native focus did not transfer to the second Window")
		print("HELD_ARROWS_NATIVE_FOCUS_EXIT: separate native Window took focus")
		assert(_give_x11_focus(args[1],root))
		other.hide()
		other.queue_free()
		await process_frame
	assert(focus_lost[0])
	root.focus_exited.disconnect(mark)
	_frames(3.0,30)
	assert(_worker().cell == destination and _worker().state == "idle")
	_send(KEY_UP,false)
	return true

func _give_x11_focus(helper: String, target: Window) -> bool:
	var id: int = DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE,target.get_window_id())
	return id > 0 and OS.execute("python3",[helper,str(id)]) == 0

func _blocked_inputs() -> bool:
	assert(_mount(Vector2i(6,6),KEY_F2))
	var w := _worker()
	var sim = _game.sim
	assert(sim.cells[Vector2i(8,6)] == "lava")
	_send(KEY_UP,true)
	_frames(5.0,30)
	assert(w.cell == Vector2i(7,6) and w.state == "idle" and sim.queued.is_empty())
	_send(KEY_UP,false)
	assert(_mount(Vector2i(6,6),KEY_F3))
	w = _worker()
	sim = _game.sim
	sim.cells[Vector2i(8,6)] = "water"
	_send(KEY_UP,true)
	_frames(5.0,30)
	assert(w.cell == Vector2i(7,6) and w.state == "idle" and sim.queued.is_empty())
	_send(KEY_UP,false)
	assert(_mount(START,KEY_F2))
	w = _worker()
	sim = _game.sim
	_send(KEY_UP,true)
	sim.revealed.erase(START+Vector2i(2,0))
	# Isolate the arrival-tick input rule from the legitimate flood survey:
	# a real connected floor would normally be revealed by the next render.
	for i in 60: sim.advance(.05,_game._tick_follow_hold)
	assert(w.cell == START+Vector2i.RIGHT and w.state == "idle" and not sim.revealed.has(START+Vector2i(2,0)),
		"Hold must disarm at a not-yet-surveyed next cell")
	_send(KEY_UP,false)
	# Cargo and existing work don't arm the hold, even if they become free
	# later while the physical key is still down.
	w.cargo = "ore"
	_send(KEY_UP,true)
	assert(w.cargo == "ore" and w.state == "idle")
	w.cargo = ""
	_frames(3.0,60)
	assert(w.cell == START+Vector2i.RIGHT and w.state == "idle")
	_send(KEY_UP,false)
	return true

func _first_wall_only() -> bool:
	assert(_mount(Vector2i(8,3),KEY_F2))
	var sim = _game.sim
	assert(sim.revealed.has(WALL) and sim.cells[WALL] == "wall")
	var hits := []
	sim.excavation_sound.connect(func(cue,cell): hits.append([cue,cell]))
	_send(KEY_UP,true)
	_frames(22.0,30)
	var w := _worker()
	assert(sim.cells[WALL] == "floor" and w.cell == WALL+Vector2i.LEFT and w.state == "idle")
	assert(hits == [["dig",WALL]] and sim.queued.is_empty())
	_send(KEY_UP,false)
	_send(KEY_UP,true)
	_frames(.4,30)
	assert(w.target == WALL, "A fresh press can continue through the opened wall")
	_send(KEY_UP,false)
	return true

func _mount(cell: Vector2i, view: Key) -> bool:
	_game.menu.mission_selected.emit("m02")
	assert(_game.current_id == "m02")
	_game.set_process(false)
	if _game.sim.auto_collect:
		_game.hud.priority_requested.emit("toggle_auto_collect")
	_game._process(0.0)
	var miner: Node3D = _game.world.miners[UNIT]
	var at := miner.global_position + Vector3(0,.42,0)
	var cam: Camera3D = _game.world.cam
	cam.position = at + Vector3(-.15,8.0,.93)
	cam.look_at(at)
	for down in [true,false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.position = cam.unproject_position(at)
		mouse.pressed = down
		root.push_input(mouse,true)
	assert(_game._selected_miner == UNIT)
	_game.world.ground_command.emit(cell)
	for i in 500:
		if _worker().cell == cell and _worker().state == "idle": break
		_game.sim.advance(.05)
		_game._update_fog()
	_game._process(0.0)
	assert(_worker().cell == cell and _worker().state == "idle",str([cell,_worker().cell,_game.sim.message]))
	_tap(view)
	assert(_game.world.camera_worker == UNIT)
	for i in 4:
		if _game.world.follow_cursor_direction(UNIT) == Vector2i.RIGHT: break
		_tap(KEY_LEFT)
	assert(_game.world.follow_cursor_direction(UNIT) == Vector2i.RIGHT)
	return true

func _worker() -> Dictionary:
	return _game.sim.workers[UNIT]

func _frames(seconds: float, fps: int) -> void:
	for i in roundi(seconds*fps):
		_game._process(1.0/float(fps))

func _tap(k: Key) -> void:
	_send(k,true)
	_send(k,false)

func _send(k: Key, down: bool, echo := false) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	e.echo = echo
	root.push_input(e,true)
