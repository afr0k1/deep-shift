extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var game
const WALL:=Vector2i(8,12)
const TARGET:=Vector2i(7,13)
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	game=Game.instantiate();root.add_child(game)
	await process_frame
	game.completed=Campaign.PLAYABLE.keys();game.set_process(false)
	game.menu.mission_selected.emit("m09")
	assert(until(func():return game.sim.collapse_sources[WALL].warning,200))
	game.hud.select_mode("reinforce");game.world.tile_pressed.emit(WALL)
	assert(game.sim.workers.any(func(w):return w.target==WALL and w.state=="reinforcing"))
	game.world.render(game.sim,.05)
	assert(game.world._reinforcing_marks.has(WALL) and not game.world._brace_installations.has(WALL))
	assert(until(func():return game.world._brace_installations.has(WALL) and float(game.world._brace_installations[WALL].node.get_meta("installation_progress"))>.28,400))
	var work:Node3D=game.world._brace_installations[WALL].node
	assert(work.get_node("Footing").visible and work.get_node("Stem").visible and not work.get_node("ForkLeft").visible)
	assert(not game.sim.reinforced_walls.has(WALL) and not game.world._wall_armor.has(WALL))
	var stem:Node3D=work.get_node("Stem")
	var old_pos:=stem.position
	game.world.animation_paused=true
	await create_timer(.2).timeout
	game.world.render(game.sim,.05)
	assert(stem.position.is_equal_approx(old_pos))
	game.world.animation_paused=false
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.world._brace_installations.has(WALL) and not game.sim.reinforced_walls.has(WALL))
	work=game.world._brace_installations[WALL].node
	assert(until(func():return float(work.get_meta("installation_progress"))>.81,80))
	assert(work.get_node("ForkLeft").visible and work.get_node("ForkRight").visible and work.get_node("HazardPanel").visible and not game.world._wall_armor.has(WALL))
	var who:int=game.sim.workers.find_custom(func(w):return w.target==WALL and w.state=="reinforcing")
	assert(who>=0)
	var worker_node:Node3D=game.world.miners[who]
	var tool:Node3D=worker_node.get_node("Suit/ArmRight/GripRight/HammerTool")
	var hammer_tip:=tool.to_global(Vector3(.087,.139,.009))
	var direction:Vector2i=game.world._brace_installations[WALL].dir
	var face_point:=Vector3(WALL.x,hammer_tip.y,WALL.y)+Vector3(direction.x,0,direction.y)*.708
	assert(tool.visible and absf((hammer_tip-face_point).dot(Vector3(direction.x,0,direction.y)))<.10)
	assert(game.world._collapse_bursts.any(func(b):return b.node.get_meta("motion").mode=="hammer"),"actual hammer strikes scatter small contact chips")
	if DisplayServer.get_name()!="headless":
		var dir:Vector2i=game.world._brace_installations[WALL].dir
		game.world.focus_cell(WALL,3.8,atan2(float(dir.x),float(dir.y)))
		game.world.render(game.sim,.05);game.light_rig.render(game.sim,game.world.terrain_revision())
		# Side view of the actual work, not an isolated asset scene.
		var center:=Vector3(WALL.x,.85,WALL.y)
		var facing:=Vector3(dir.x,0,dir.y)
		var across:=facing.cross(Vector3.UP)
		game.world.cam.position=center+facing*3.4+across*.85+Vector3.UP*2.35
		game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	assert(until(func():return game.sim.reinforced_walls.has(WALL),40))
	assert(not game.world._brace_installations.has(WALL) and game.world._wall_armor.has(WALL))
	var final:Node3D=game.world._wall_armor[WALL].node.get_child(0)
	assert(final.name.begins_with("YWallPillar") and final.get_node("Indicator").visible and final.get_node("ForkLeft").rotation.z==0.)
	var initial_depth:int=game.sim.rubble_depth.get(TARGET,0)
	advance(160)
	assert(game.sim.rubble_depth.get(TARGET,0)==initial_depth,"actual reinforcement suppresses future slides")
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.world._wall_armor.has(WALL) and game.world._brace_installations.is_empty())
	# A cancelled real job must not leave the visible partial post or grant
	# support. The danger remains active until the actual completion.
	game.menu.mission_selected.emit("m09")
	game.hud.select_mode("reinforce");game.world.tile_pressed.emit(WALL)
	assert(until(func():return game.world._brace_installations.has(WALL) and float(game.world._brace_installations[WALL].node.get_meta("installation_progress"))>.32,500))
	var cancelled:Node3D=game.world._brace_installations[WALL].node
	game.world.tile_pressed.emit(WALL);game.world.render(game.sim,.05)
	assert(not game.sim.reinforced_walls.has(WALL) and not game.world._brace_installations.has(WALL) and not cancelled.visible)
	print("WALL_BRACE_INSTALL_OK: original style solid Y, progressive assembly, actual hammer tip ",hammer_tip," and contact debris, actual protection, pause/restore/cancel")
	quit()
func advance(n:int)->void:
	for i in n:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05);game.hud.render(game.sim)
func until(check:Callable,n:int)->bool:
	for i in n:
		if check.call():return true
		advance(1)
	return check.call()
