extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const TARGET:=Vector2i(6,4)
var game
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	game=Game.instantiate();root.add_child(game)
	await process_frame
	game.completed=Campaign.PLAYABLE.keys();game.set_process(false)
	game.menu.mission_selected.emit("m03")
	assert(until(func():return game.sim.rubble_depth.get(TARGET,0)>0,200))
	game.hud.select_mode("dig");game.world.tile_pressed.emit(TARGET)
	var who:=-1
	for i in 500:
		advance(1)
		who=game.sim.workers.find_custom(func(w):return w.target==TARGET and w.state=="digging" and float(w.progress)>.20)
		if who>=0:break
	assert(who>=0)
	var miner:Node3D=game.world.miners[who]
	var tool:Node3D=miner.get_node("Suit/ArmRight/GripRight/ShovelTool")
	var blade:=tool.to_global(Vector3(0,-.229,.028))
	assert(blade.x>5.5 and blade.y<.18,"the spade actually reaches the rubble")
	var hold:=tool.global_transform
	game.world.animation_paused=true
	await create_timer(.2).timeout
	game.world.render(game.sim,.05)
	assert(tool.global_transform.is_equal_approx(hold))
	game.world.animation_paused=false
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.workers[who].target==TARGET and not game.world._collapse_bursts.any(func(b):return b.node.get_meta("motion").mode=="shovel"))
	var stock:=Vector2i(game.sim.ore,game.sim.crystals)
	assert(until(func():return game.world._collapse_bursts.any(func(b):return b.node.get_meta("motion").mode=="shovel"),40))
	assert(Vector2i(game.sim.ore,game.sim.crystals)==stock,"presentation generates no stock")
	var grit:Dictionary=game.world._collapse_bursts.filter(func(b):return b.node.get_meta("motion").mode=="shovel")[0]
	advance(2)
	miner=game.world.miners[who];tool=miner.get_node("Suit/ArmRight/GripRight/ShovelTool")
	var lifted:=tool.to_global(Vector3(0,-.229,.028))
	assert(lifted.y>blade.y+.14 and grit.node.get_meta("motion").bits.size()==7)
	if DisplayServer.get_name()!="headless":
		game.world.focus_cell(TARGET,3.8,-PI/2.)
		game.world.render(game.sim,.05);game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
		var center:=miner.global_position+Vector3(.34,.34,0)
		game.world.cam.position=center+Vector3(1.95,2.1,.10);game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	assert(until(func():return game.sim.cells[TARGET]=="floor",200))
	assert(not tool.visible)
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.cells[TARGET]=="floor" and game.world._collapse_bursts.is_empty())
	print("SHOVEL_CLEAR_ANIMATION_OK actual rubble at ",TARGET," blade contact ",blade," lifted ",lifted," 7 stone toss fragments, pause/restore, no stock invention")
	quit()
func advance(n:int)->void:
	for i in n:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05);game.hud.render(game.sim)
func until(check:Callable,n:int)->bool:
	for i in n:
		if check.call():return true
		advance(1)
	return check.call()
