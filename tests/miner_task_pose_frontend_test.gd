extends SceneTree
## Native tutorial entry and real priority/cargo transfer on the calibrated tempo.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const ORE := Vector2i(3,3)
const Poses := preload("res://game/visual/miner_task_pose_art.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	root.size = Vector2i(1280,720)
	_test_rate_independent_shoulders()
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("t01")
	game.hud.priority_requested.emit("toggle_auto_collect")
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(ORE)
	var miner: Node3D = game.world.miners[0]
	var suit: Node3D = miner.get_node("Suit")
	var arm: Node3D = suit.get_node("ArmRight")
	var s0: float = game.sim.workers[0].progress
	for i in 800:
		if game.sim.workers[0].state == "digging" and game.sim.workers[0].path.is_empty() and arm.get_node_or_null("GripRight/DrillTool") != null:
			break
		game._process(.0334)
	assert(game.sim.workers[0].state == "digging" and arm.get_node("GripRight/DrillTool").visible)
	var first_raise := absf(arm.rotation.x)
	assert(first_raise < .42)
	for i in 30: game._process(.0334)
	assert(absf(arm.rotation.x) > .57 and game.sim.workers[0].progress > s0)
	for i in 500:
		if game.sim.piles.has(ORE): break
		game._process(.0334)
	assert(game.sim.piles.has(ORE))
	game.hud.select_mode("collect")
	game.world.tile_pressed.emit(ORE)
	var reached_pre_pickup := false
	for i in 600:
		if game.sim.workers[0].cargo == "ore": break
		if game.sim.workers[0].state == "collecting" and float(miner.get_meta("handle_reach",0.0)) > .30:
			reached_pre_pickup = true
			assert(miner.get_node_or_null("HandCargo") == null or not miner.get_node("HandCargo").visible)
		game._process(.0334)
	assert(reached_pre_pickup and game.sim.workers[0].cargo == "ore")
	var held: Node3D = miner.get_node("HandCargo")
	assert(held.visible and float(miner.get_meta("handle_reach")) > .90)
	var low := held.position.y
	var old_ore: int = game.sim.ore
	var right := suit.get_node("ArmRight") as Node3D
	var left := suit.get_node("ArmLeft") as Node3D
	var last := right.rotation
	for i in 38:
		game._process(.0167)
		assert(last.distance_to(right.rotation) < .24)
		last = right.rotation
		var hands: Vector3 = (left.get_node("GripLeft").global_position+right.get_node("GripRight").global_position)*.5
		assert(held.position.distance_to(miner.to_local(hands)+Vector3(0,-.016,.031)) < .0001)
	var before_pause := right.rotation
	game.hud.time_requested.emit("pause")
	for i in 20: game._process(.0334)
	assert(right.rotation.is_equal_approx(before_pause))
	game.hud.time_requested.emit("pause")
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[-1].ends_with(".png") and DisplayServer.get_name()!="headless":
		var center:Vector3=miner.global_position+Vector3(0,.35,0)
		var forward:Vector3=miner.global_basis.z.normalized()
		game.world.cam.position=center+forward*1.65+Vector3(-forward.z,0,forward.x)*2.1+Vector3.UP*2.65
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	assert(held.visible and held.position.y > low + .07 and game.sim.ore == old_ore)
	# A durable checkpoint preserves actual cargo but doesn't replay the cosmetic pickup.
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.workers[0].cargo == "ore")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	miner = game.world.miners[0]
	held = miner.get_node("HandCargo")
	assert(held.visible and str(miner.get_meta("task_reach_action","")) != "lift")
	var lowered := false
	for i in 1600:
		if game.sim.workers[0].cargo.is_empty(): break
		if float(miner.get_meta("handle_reach",0.0)) > .55 and held.position.y < low+.10:
			lowered = true
		game._process(.0334)
	assert(lowered and game.sim.workers[0].cargo.is_empty() and game.sim.ore == old_ore+1)
	assert(not held.visible and miner.get_meta("task_reach_action") == "let_go")
	var before: int = game.sim.elapsed_ticks
	for i in 54: game._process(.0334)
	assert(game.sim.elapsed_ticks > before and float(miner.get_meta("handle_reach",0.0)) < .01)
	print("MINER_TASK_POSE_FRONTEND_OK: time-based shoulder blend, native drill readiness, attached cargo, pause, two-hand pickup/lift, save and exact release")
	Save.delete_slot()
	quit()


func _test_rate_independent_shoulders() -> void:
	var pose := Poses.new()
	var results: Array[Vector3] = []
	for fps in [30,60,120]:
		var suit := Node3D.new()
		var arm := Node3D.new()
		arm.name = "ArmRight"
		suit.add_child(arm)
		pose.blend_shoulders(suit,0.0)
		for i in int(fps*.2):
			arm.rotation = Vector3(-1.1,0,.4)
			pose.blend_shoulders(suit,1.0/fps)
		results.append(arm.rotation)
		suit.free()
	assert(results[0].distance_to(results[1]) < .0001)
	assert(results[0].distance_to(results[2]) < .0001)
