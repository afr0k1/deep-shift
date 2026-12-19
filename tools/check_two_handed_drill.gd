extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const Art:=preload("res://game/visual/miner_tool_art.gd")
var game
func _initialize()->void: call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	game=Game.instantiate();root.add_child(game)
	await process_frame
	game.set_process(false);game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m02")
	var gate:=Campaign.PATH_TO_POWER_GATE
	game.hud.select_mode("dig");game.world.tile_pressed.emit(gate)
	var worker_index:=-1
	for i in 1800:
		advance(1)
		worker_index=game.sim.workers.find_custom(func(w):return w.target==gate and w.state=="digging" and float(w.progress)>.18)
		if worker_index>=0:break
	assert(worker_index>=0)
	var miner:Node3D=game.world.miners[worker_index]
	var suit:Node3D=miner.get_node("Suit")
	var left:Node3D=suit.get_node("ArmLeft/GripLeft")
	var right:Node3D=suit.get_node("ArmRight/GripRight")
	var drill:Node3D=right.get_node("DrillTool")
	var striker:Node3D=drill.get_node("Striker")
	var min_slide:=INF;var max_slide:=-INF;var near_plane:=INF;var far_plane:=-INF
	for i in 30:
		advance(1)
		assert(drill.visible)
		assert(drill.to_global(Vector3(-Art.DRILL_GRIP_HALF,0,0)).distance_to(left.global_position)<.005)
		assert(drill.to_global(Vector3(Art.DRILL_GRIP_HALF,0,0)).distance_to(right.global_position)<.005)
		min_slide=minf(min_slide,striker.position.z);max_slide=maxf(max_slide,striker.position.z)
		var toward:=Vector3(gate.x-miner.position.x,0,gate.y-miner.position.z).normalized()
		var face:=Vector3(gate.x,0,gate.y)-toward*.515
		var tip:=striker.to_global(Art.DRILL_TIP)
		var gap:float=(face-tip).dot(toward)
		near_plane=minf(near_plane,gap);far_plane=maxf(far_plane,gap)
	assert(max_slide-min_slide>.005,"bit visibly reciprocates")
	assert(near_plane<.10 and far_plane<.16 and near_plane>-.05,"bit reaches wall face without extreme penetration")
	game.world.animation_paused=true
	var saved_pose:=drill.global_transform;var saved_bit:=striker.position
	await create_timer(.2).timeout
	game.world.render(game.sim,.05)
	assert(drill.global_transform.is_equal_approx(saved_pose) and striker.position.is_equal_approx(saved_bit))
	game.world.animation_paused=false
	if DisplayServer.get_name()!="headless":
		# True playable isometric viewpoint close to the active worker and wall.
		game.world.focus_cell(Vector2i(miner.position.x,miner.position.z),2.4,-.17)
		game.world.render(game.sim,.05)
		game.light_rig.render(game.sim,game.world.terrain_revision())
		game.loose_resources.render(game.sim)
		var center:=miner.global_position+Vector3(.22,.40,0)
		game.world.cam.position=center+Vector3(-1.38,1.42,-1.68)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.workers[worker_index].state=="digging")
	advance(5)
	var restored:Node3D=game.world.miners[worker_index].get_node("Suit/ArmRight/GripRight/DrillTool")
	assert(restored.visible and restored.get_node("Striker")!=null)
	game.hud.select_mode("dig");game.world.tile_pressed.emit(gate)
	advance(15)
	assert(not restored.visible and not game.world._miner_drill_fx._active.has(worker_index))
	print("TWO_HAND_DRILL_OK both grip centres exact; striker travel ",min_slide," .. ",max_slide," face gap ",near_plane," .. ",far_plane," pause/save/cancel")
	quit()
func advance(n:int)->void:
	for i in n:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05);game.hud.render(game.sim)
