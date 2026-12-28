extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Sim := preload("res://game/mine_sim.gd")
var game: Node
var world: Node
var sim
var tile_clicks: Array[Vector2i] = []

func _initialize() -> void: call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(1280,720)
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	if "classic" in OS.get_cmdline_user_args():game.graphics.set_preferences({"classic_selection_hold":true})
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m02")
	world = game.world
	sim = game.sim
	world.tile_pressed.connect(func(cell): tile_clicks.append(cell))
	await process_frame
	assert(world.crew_box_enabled and sim.fog_enabled and sim.workers.size() == 3)
	var dry := Vector2i(5,4)
	var position := _ground(dry)
	assert(position != Vector2.INF and not world._is_crew_pointer_blocked(position))
	# A short blank-terrain LMB resolves exactly once on release.
	_btn(MOUSE_BUTTON_LEFT,position,true)
	assert(world._crew_box_pending and tile_clicks.is_empty())
	_btn(MOUSE_BUTTON_LEFT,position,false)
	assert(tile_clicks == [dry] and not world._crew_box_pending)
	# Cool-down is not a GUI hack: the case releases over decorative HUD ink.
	var box := _crew_bounds()
	var start := _empty_frame_corner(box)
	var end := box.end + Vector2(17,17)
	assert(not world._is_crew_pointer_blocked(start))
	var ink: Vector2 = game.hud._foot.get_global_rect().position + Vector2(4,4)
	assert(world._is_crew_pointer_blocked(ink))
	_drag(start,ink)
	await process_frame
	assert(world.crew_box_indices.is_empty() and not world._crew_box_pending and tile_clicks == [dry])
	_drag(ink,end)
	await process_frame
	assert(world.crew_box_indices.is_empty() and not world._crew_box_pending)
	_drag(start,end)
	assert(world.crew_box_indices.size() >= 2, "visible stock m02 crew did not select")
	assert(sim.workers.size()>1 and not range(sim.workers.size()).any(func(i):return sim.is_classic_worker_held(i)))
	var group: Array = world.crew_box_indices.duplicate()
	var hidden := Campaign.PATH_TO_POWER_RESERVE
	assert(not sim.revealed.has(hidden))
	var fog: Dictionary = sim.revealed.duplicate()
	world.ground_command.emit(hidden)
	assert(sim.workers.all(func(w): return w.state == "idle") and sim.revealed == fog)
	# Work state can change between selection and command. Seed valid live
	# action records to isolate the group commit policy from tick timing.
	var carrying = sim.workers[group[0]]
	var active = sim.workers[group[1]]
	var snapshots: Dictionary = {}
	carrying.cargo = "ore"
	carrying.state = "hauling"
	carrying.path = [Vector2i(2,4)]
	carrying.target = sim.base
	snapshots[group[0]] = carrying.duplicate(true)
	# A real individual command would redirect a busy soft-wall driller.
	var wall := Vector2i(13,2)
	assert(sim.cells[wall] == "wall")
	sim.queued.append(wall)
	active.state = "digging"
	active.target = wall
	active.progress = .42
	snapshots[group[1]] = active.duplicate(true)
	_btn(MOUSE_BUTTON_RIGHT,position,true)
	_btn(MOUSE_BUTTON_RIGHT,position,false)
	assert(carrying == snapshots[group[0]] and active == snapshots[group[1]] and sim.queued == [wall])
	for i in group.slice(2):
		assert(sim.workers[i].state == "direct_move" and sim.workers[i].target == dry)
	_key(KEY_F2)
	assert(world.crew_box_indices.is_empty() and world.view_mode == "shoulder")
	_drag(start,end)
	assert(world.crew_box_indices.is_empty())
	_key(KEY_F1)
	assert(world.view_mode == "top")
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m02")
	await process_frame
	box = _crew_bounds()
	start = _empty_frame_corner(box)
	end = box.end + Vector2(17,17)
	_drag(start,end)
	assert(world.crew_box_indices.size() >= 2)
	var ready: Array = world.crew_box_indices.duplicate()
	position = _ground(dry)
	assert(position != Vector2.INF)
	_btn(MOUSE_BUTTON_RIGHT,ink,true)
	_btn(MOUSE_BUTTON_RIGHT,position,false)
	assert(sim.workers.all(func(w): return w.state == "idle"))
	_btn(MOUSE_BUTTON_RIGHT,position,true)
	_btn(MOUSE_BUTTON_RIGHT,ink,false)
	assert(sim.workers.all(func(w): return w.state == "idle"))
	_btn(MOUSE_BUTTON_RIGHT,position,true)
	_btn(MOUSE_BUTTON_RIGHT,position,false)
	assert(ready.all(func(i): return sim.workers[i].state == "direct_move" and sim.workers[i].target == dry))
	game._set_stationary_aim(true)
	assert(world.crew_box_indices.is_empty() and not world._crew_box_pending)
	game._set_stationary_aim(false)
	_drag(start,end)
	assert(world.crew_box_indices.size() >= 2)
	_key(KEY_SPACE)
	assert(world.crew_box_indices.is_empty())
	_drag(start,end)
	assert(world.crew_box_indices.is_empty() and not world._crew_box_pending)
	# A no-fog lesson returns NONE both outside the board and for its
	# nonexistent training dock. Outside the board still starts a frame.
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("t08")
	await process_frame
	assert(not sim.fog_enabled and sim.get_training_rider_dock() == Sim.NONE)
	var off_board := Vector2.INF
	for y in range(90,420,32):
		for x in range(270,980,42):
			var p := Vector2(x,y)
			if not world._is_crew_pointer_blocked(p) and world._pick(p) == Sim.NONE:
				off_board = p
				break
		if off_board != Vector2.INF: break
	assert(off_board != Vector2.INF)
	var prior_tiles := tile_clicks.size()
	_btn(MOUSE_BUTTON_LEFT,off_board,true)
	assert(world._crew_box_pending)
	_btn(MOUSE_BUTTON_LEFT,off_board,false)
	assert(not world._crew_box_pending and tile_clicks.size() == prior_tiles)
	print("GENERAL_CREW_BOX_OK: visible crew, single click, HUD blocked, fog/active work untouched, top/aim/pause isolation, no-fog outside start")
	quit(0)

# The current M02 opening camera puts the old fixed (18,16)
# margin inside a real miner-pick radius. Find an ordinary blank
# floor pixel outside the rectangle instead of simulating a drag
# that really began on a unit.
func _empty_frame_corner(box:Rect2)->Vector2:
	for margin in [22,26,30,36,44,52,60,72,84,96]:
		var p:=box.position-Vector2(margin,margin)
		if world._is_crew_pointer_blocked(p):continue
		var cell:Vector2i=world._pick(p)
		if world._pick_miner(p,world._pick_distance_sq)>=0 or world._pick_vehicle(p,world._pick_distance_sq,cell)>=0:continue
		if world.kinds.has(cell) and sim.revealed.has(cell) and (sim.cells.get(cell)!="floor" or sim.structures.has(cell) or sim.roads.has(cell) or sim.construction_sites.has(cell)):continue
		return p
	assert(false,"No ordinary blank start for crew-frame gesture")
	return Vector2.INF

func _crew_bounds() -> Rect2:
	var bounds := Rect2(world.cam.unproject_position(world.miners[0].position+Vector3.UP*.3),Vector2.ZERO)
	for i in range(1,sim.workers.size()):
		bounds = bounds.expand(world.cam.unproject_position(world.miners[i].position+Vector3.UP*.3))
	return bounds

func _ground(cell: Vector2i) -> Vector2:
	for y in [0.0,0.12,0.24,0.42]:
		var p: Vector2 = world.cam.unproject_position(Vector3(cell.x,y,cell.y))
		if world._pick(p) == cell: return p
	return Vector2.INF

func _drag(start: Vector2,end: Vector2) -> void:
	_btn(MOUSE_BUTTON_LEFT,start,true)
	var motion := InputEventMouseMotion.new()
	motion.position = end
	motion.relative = end-start
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion,true)
	_btn(MOUSE_BUTTON_LEFT,end,false)

func _btn(button: MouseButton, point: Vector2, down: bool) -> void:
	var mouse := InputEventMouseButton.new()
	mouse.position = point
	mouse.global_position = point
	mouse.button_index = button
	mouse.pressed = down
	root.push_input(mouse,true)

func _key(code: Key) -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event,true)
