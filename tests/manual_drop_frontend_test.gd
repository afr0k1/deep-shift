extends SceneTree
const Game=preload("res://game/main.tscn")
const Save=preload("res://game/mission_save.gd")
const ORE=Vector2i(4,3)
var game
func _initialize()->void:call_deferred("go")
func go()->void:
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	game=Game.instantiate();root.add_child(game);await process_frame
	game.completed=["m01"];game.menu.mission_selected.emit("m02");game.set_process(false)
	game.hud.priority_requested.emit("toggle_auto_collect")
	game.hud.select_mode("dig");game.world.miner_pressed.emit(2)
	game.world.pile_command.emit(ORE)
	assert(until(func():return game.sim.workers[2].state=="hauling",45.))
	assert(game.sim.workers[2].cargo=="ore" and game.sim.piles[ORE].ore==7 and game.sim.ore==30)
	game._process(0.)
	assert(game.hud._miner_drop.visible and game.hud._miner_drop.text=="Оставить руду")
	if DisplayServer.get_name()!="headless":
		for size in [Vector2i(800,480),Vector2i(1280,720)]:
			root.size=size;await process_frame
			var box:Rect2=game.hud._miner_drop.get_global_rect()
			assert(box.position.x>=0 and box.position.y>=0 and box.end.x<=root.size.x and box.end.y<=root.size.y,str(box))
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		var center:=Vector3(ORE.x,.30,ORE.y)
		game.world.cam.position=center+Vector3(2.4,3.8,2.4);game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.hud._miner_drop.pressed.emit()
	assert(game.sim.workers[2].state=="idle" and game.sim.workers[2].cargo_units.is_empty() and not game.hud._miner_drop.visible)
	assert(game.sim.piles[ORE].ore==8 and game.sim.ore==30 and game.sim._paused_piles.has(ORE))
	assert(game.world._manual_drop_poses.has(2))
	game.sim.advance(.16);game._update_fog();game.world.render(game.sim,.06)
	var actor:Node3D=game.world.miners[2]
	assert(float(actor.get_meta("handle_reach",0.0))>.7)
	var pose:float=actor.get_meta("handle_reach")
	game._open_pause_menu();game.world.render(game.sim,.05);assert(is_equal_approx(actor.get_meta("handle_reach"),pose));game._close_pause_menu()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim);game.hud.render(game.sim)
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-Setdown.png"))==OK)
	assert(not game.sim.request_drop_miner_cargo(2))
	game.hud.priority_requested.emit("toggle_auto_collect")
	game.sim.advance(.5);game.world.render(game.sim,.05)
	assert(not game.world._manual_drop_poses.has(2))
	assert(game.sim.workers.all(func(w):return w.state=="idle") and game.sim.piles[ORE].ore==8)
	game.world.ground_command.emit(Vector2i(4,4))
	assert(until(func():return game.sim.workers[2].cell==Vector2i(4,4) and game.sim.workers[2].state=="idle",45.))
	game.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.state.piles[ORE].ore==8 and slot.state._paused_piles.has(ORE))
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.piles[ORE].ore==8 and game.sim._paused_piles.has(ORE))
	game.hud.select_mode("collect");game.world.tile_pressed.emit(ORE)
	assert(until(func():return game.sim.ore==38,180.))
	assert(not game.sim.piles.has(ORE) and game.sim.delivered_crystals==0)
	print("MANUAL_MINER_DROP_OK physical ore, no duplicate, move, auto pause, save/restore, eight delivered")
	quit()
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if game.sim.failed:return false
		game.sim.advance(.05);game._update_fog()
	return check.call()
