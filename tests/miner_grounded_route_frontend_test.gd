extends SceneTree
## Real m02 route and ore turn/return at 1×, using rendered imported boot pivots.
const Game := preload("res://game/main.tscn")
const Walk := preload("res://game/visual/miner_walk_art.gd")
var game: Node
var sample_step := 1.0/60.0
var last := {}
var motion := Vector2.ZERO

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		sample_step = 1.0/clampf(float(args[0]),30.0,120.0)
	game.completed = ["m01"]
	game.menu.mission_selected.emit("m02")
	assert(game.current_id == "m02" and game.speed == 1.0)
	if game.sim.auto_collect:
		game.hud.priority_requested.emit("toggle_auto_collect")
	_move(0,Vector2i(4,3))
	for i in ceili(9.0/sample_step):
		game._process(sample_step)
		if game.sim.workers[0].state == "idle": break
	assert(game.sim.workers[0].cell == Vector2i(4,3))
	_move(0,Vector2i(1,3))
	for i in ceili(7.0/sample_step):
		game._process(sample_step)
		_measure(0,3.0,Vector2(1.15,3.52))
		if game.sim.workers[0].state == "idle": break
	assert(game.sim.workers[0].cell == Vector2i(1,3) and game.sim.workers[0].state == "idle")
	for i in ceili(.65/sample_step):
		game._process(sample_step)
	var empty := motion
	var idle := game.world.miners[0].get_node("Suit") as Node3D
	assert(float(idle.get_meta("walk_weight",1.0)) == 0.0)
	assert(idle.position.is_equal_approx(Vector3.ZERO))
	last.clear()
	motion = Vector2.ZERO
	game.hud.select_mode("collect")
	game.world.tile_pressed.emit(Vector2i(4,3))
	var carrier := -1
	var turned := false
	for i in ceili(30.0/sample_step):
		game._process(sample_step)
		if carrier < 0:
			carrier = game.sim.workers.find_custom(func(w): return w.cargo == "ore")
			if carrier < 0: continue
		var w: Dictionary = game.sim.workers[carrier]
		if w.cargo.is_empty(): break
		turned = turned or (w.pos.y > 3.97 and w.pos.x < 3.95)
		# Measure both straight portions of this real return. The final curve
		# into the raised store landing is not steady lane travel.
		if w.pos.y<3.96:
			_measure(carrier,4.0,Vector2(3.20,3.88),true)
		else:_measure(carrier,4.0,Vector2(3.15,3.80))
	assert(carrier >= 0 and turned and game.sim.ore == 31)
	assert(not game.world.miners[carrier].get_node("HandCargo").visible)
	var loaded := motion
	assert(empty.y > 1.30 and loaded.y > .62)
	assert(empty.x/empty.y < .42 and loaded.x/loaded.y < .42,
		"grounded boot not planted (slip / travel): %s / %s" % [empty,loaded])
	print("MINER_GROUNDED_ROUTE_FRONTEND_OK: slip/travel empty %.3f, loaded %.3f" % [empty.x/empty.y,loaded.x/loaded.y])
	quit()

func _move(index: int, cell: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(index)
	game.world.ground_command.emit(cell)

func _measure(index: int, lane: float, interval: Vector2, z_leg:=false) -> void:
	var w: Dictionary = game.sim.workers[index]
	var miner: Node3D = game.world.miners[index]
	var suit := miner.get_node("Suit") as Node3D
	var along:float=w.pos.y if z_leg else w.pos.x
	var cross_track:float=w.pos.x if z_leg else w.pos.y
	if absf(angle_difference(miner.rotation.y,0. if z_leg else -PI*.5)) > .08 or absf(cross_track-lane) > .01 \
			or along < interval.x or along > interval.y or float(miner.get_meta("handle_reach",0.0)) >= .01 \
			or float(suit.get_meta("walk_weight",0.0)) < .82:
		last.clear()
		return
	var phase := float(suit.get_meta("walk_phase",0.0))
	var side := "Left" if cos(phase) > 0.0 else "Right"
	var boot := suit.get_node("Leg"+side) as Node3D
	var heel := boot.to_global(Vector3(0,Walk.SOLE_Y,Walk.HEEL_Z))
	var toe := boot.to_global(Vector3(0,Walk.SOLE_Y,Walk.TOE_Z))
	var planted := heel if heel.y < toe.y else toe
	var edge := ("z" if z_leg else "x") + side + ("heel" if heel.y < toe.y else "toe")
	assert(planted.y >= -.001 and planted.y < .025)
	var boot_axis:=planted.z if z_leg else planted.x
	if last.get("edge","") == edge:
		motion.x += absf(boot_axis-float(last["boot"]))
		motion.y += absf(along-float(last["actor"]))
	last = {"edge":edge,"boot":boot_axis,"actor":along}
