extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var plant:=Vector2i(8,7)
var game
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	game=Game.instantiate();root.add_child(game)
	await process_frame
	game.completed=Campaign.PLAYABLE.keys();game.set_process(false)
	var strict:bool="--strict" in OS.get_cmdline_user_args()
	if strict:
		plant=Vector2i(3,7)
		game.menu.mission_selected.emit("m24")
		var support:=Vector2i(2,8)
		var workshop:=Vector2i(2,7)
		act("power_station",plant);act("support_station",support)
		act("upgrade",support)
		for tile in [Vector2i(1,8),Vector2i(1,7)]:act("road",tile)
		game.hud.select_mode("upgrade_station")
		while game._dock_facing!=Vector2i.LEFT:game.hud.dock_orientation_requested.emit()
		act("upgrade_station",workshop)
		assert(game.sim.structures.get(workshop,{}).get("powered",false))
		act("dig",workshop);game.hud._training.pressed.emit()
		for i in 90:game.sim.advance(.05);game._update_fog()
		assert(game.sim.workers.any(func(w):return w.get("engineer",false)))
		for i in 620:game.sim.advance(.05);game._update_fog()
	else:
		game.menu.mission_selected.emit("m15")
		game.hud.select_mode("road")
		for x in range(4,8):game.world.tile_pressed.emit(Vector2i(x,7))
		act("power_station",plant)
		assert(game.sim.structures[plant].powered)
		for i in 445:game.sim.advance(.05);game._update_fog()
	game.world.render(game.sim)
	assert(game.sim.structures[plant].integrity==30 and not game.sim.structures[plant].powered)
	game.hud.select_mode("dig");game.world.tile_pressed.emit(plant)
	game.hud._repair.pressed.emit()
	assert(not game.world._repair_jobs.has(plant))
	assert(until(func():return game.world._repair_jobs.has(plant) and float(game.world._repair_jobs[plant].node.get_meta("repair_progress"))>.22,200))
	var who:int=game.sim.workers.find_custom(func(w):return w.target==plant and w.state=="repairing")
	assert(who>=0 and (not strict or game.sim.workers[who].get("engineer",false)))
	var miner:Node3D=game.world.miners[who]
	var tool:Node3D=miner.get_node("Suit/ArmRight/GripRight/RepairTool")
	var grip:Node3D=tool.get_parent()
	var socket:Node3D=game.world._repair_jobs[plant].node
	var bolt:Node3D=socket.get_node("ServiceBolt")
	var last:=bolt.rotation.z
	var max_gap:=0.
	var min_x:=INF;var max_x:=-INF
	for i in 9:
		advance(1)
		var gap:=tool.to_global(Vector3(0,.114,0)).distance_to(bolt.global_position)
		max_gap=maxf(max_gap,gap)
		assert(tool.global_position.distance_to(grip.global_position)<.004)
		assert(bolt.rotation.z+.001>=last)
		last=bolt.rotation.z
		min_x=minf(min_x,tool.global_position.x);max_x=maxf(max_x,tool.global_position.x)
		assert(not game.sim.structures[plant].powered and game.sim.structures[plant].integrity==30)
	assert(max_gap<.065 and max_x-min_x>.055,"jaw remains seated while the hand turns the wrench")
	var held:=tool.global_transform;var bolt_before:=bolt.rotation.z
	game.world.animation_paused=true
	await create_timer(.2).timeout
	game.world.render(game.sim,.05)
	assert(tool.global_transform.is_equal_approx(held) and is_equal_approx(bolt_before,bolt.rotation.z))
	game.world.animation_paused=false
	if DisplayServer.get_name()!="headless":
		game.world.focus_cell(plant,4.2,0.)
		game.world.render(game.sim,.05);game.light_rig.render(game.sim,game.world.terrain_revision())
		var center:=miner.global_position+Vector3(-.12,.50,-.27)
		game.world.cam.position=center+Vector3(-1.7,1.9,1.6);game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	var progress:float=game.sim.workers[who].progress
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.world._repair_jobs.has(plant) and is_equal_approx(game.sim.workers[who].progress,progress) and not game.sim.structures[plant].powered)
	assert(until(func():return game.sim.structures[plant].powered,100))
	assert(not game.world._repair_jobs.has(plant) and not game.world._damage_markers.has(plant))
	# For M15, replay a genuine damaged station and cancel an active job.
	# This exercises the simulation's normal repair toggle, rather than a
	# fake damaged-building fixture or direct edit of integrity.
	if not strict:
		game.menu.mission_selected.emit("m15")
		game.hud.select_mode("road")
		for x in range(4,8):game.world.tile_pressed.emit(Vector2i(x,7))
		act("power_station",plant)
		for i in 445:game.sim.advance(.05);game._update_fog()
		game.world.render(game.sim);act("dig",plant);game.hud._repair.pressed.emit()
		assert(until(func():return game.world._repair_jobs.has(plant) and float(game.world._repair_jobs[plant].node.get_meta("repair_progress"))>.25,200))
		var cancelling:Node3D=game.world._repair_jobs[plant].node
		game.sim.request_repair(plant);game.world.render(game.sim,.05)
		assert(not game.world._repair_jobs.has(plant) and not cancelling.visible and game.sim.structures[plant].integrity==30 and not game.sim.structures[plant].powered)
	print("REPAIR_RATCHET_OK strict=",strict," jaw gap=",max_gap," hand turn=",max_x-min_x," actual bolt work, pause/save, real restored power")
	quit()
func advance(n:int)->void:
	for i in n:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05);game.hud.render(game.sim)
func until(check:Callable,n:int)->bool:
	for i in n:
		if check.call():return true
		advance(1)
	return check.call()

func act(mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode);game.world.tile_pressed.emit(c)
