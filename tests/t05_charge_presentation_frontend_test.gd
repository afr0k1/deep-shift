extends SceneTree
## Exercise real orders, cancellation, pause, Save/Continue and wall release.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const WALL := Vector2i(4,2)
var game
var releases := 0

func _initialize(): call_deferred("_test")

func _test():
	if DisplayServer.get_name() != "headless": root.size = Vector2i(1280,720)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("t05")
	game.set_process(false)
	game.sim.excavation_sound.connect(func(cue,cell):
		if cue=="excavation_charge_release" and cell==WALL: releases+=1)
	_order("upgrade",game.sim.base)
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(game.sim.base)
	game.hud.explosives_training_requested.emit()
	assert(_until(func(): return game.sim.workers.any(func(w): return w.get("explosives_expert",false)),12.0))
	_order("dynamite",WALL)
	_render()
	assert(game.world.blast_marks.has(WALL) and not _meter().visible and releases==0)
	assert(game.world.blast_marks[WALL].get_node("RedOrder").visible)
	_order("dynamite",WALL)
	_render()
	assert(not game.world.blast_marks.has(WALL) and game.sim.cells[WALL]=="hard_rock" and releases==0)
	_order("dynamite",WALL)
	assert(_until(func(): return _worker()>=0 and game.sim.workers[_worker()].progress>=.43,18.0))
	_render()
	assert(_meter().visible and game.sim.cells[WALL]=="hard_rock")
	var i := _worker()
	var progress:float=game.sim.workers[i].progress
	var color:Color=_meter().get_node("Stage1").material_override.albedo_color
	assert(color==Color("ffc174"))
	assert(game.world.miners[i].get_meta("handle_reach")>.75)
	game._open_pause_menu()
	for step in 4: _render()
	assert(game.sim.workers[i].progress==progress and _meter().get_node("Stage1").material_override.albedo_color==color)
	game._close_pause_menu()
	await _capture("arming")
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	_render()
	assert(game.sim.workers[i].progress==progress and _meter().visible and releases==0)
	assert(_until(func(): return game.sim.blast_count==1,3.0))
	_render()
	assert(releases==1 and not game.world.blast_marks.has(WALL) and game.sim.cells[WALL]=="rubble")
	assert(game.world._collapse_bursts.any(func(event):return event.cell==WALL))
	for step in 4: game.sim.advance(.05)
	_render()
	await _capture("release")
	_order("dig",Vector2i(5,2))
	assert(_until(func():return game.sim.finished,32.0) and game.sim.crystals==1 and releases==1)
	print("T05_CHARGE_PRESENTATION_OK: actual red order, cancellation, pose, pause, mid-placement Continue, one wall release, crystal victory")
	quit()

func _worker()->int:
	return game.sim.workers.find_custom(func(w):return w.state=="blasting" and w.target==WALL)

func _meter()->Node3D:
	return game.world.blast_marks[WALL].get_node("PlacementMeter")

func _order(mode:String,cell:Vector2i):
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _render():
	game.world.render(game.sim,.05)
	game.hud.render(game.sim)

func _until(check:Callable,seconds:float)->bool:
	for step in ceili(seconds/.05):
		if check.call(): return true
		if game.sim.failed: return false
		game.sim.advance(.05)
		game._update_fog()
	return check.call()

func _capture(suffix:String):
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()=="headless" or args.is_empty() or not args[-1].ends_with(".png"): return
	var target:=Vector3(3.75,1.05,2.1)
	game.world.cam.position=target+Vector3(-3.75,4.0,2.35)
	game.world.cam.look_at(target)
	game.world.refresh_cutaway()
	game.light_rig.render(game.sim,game.world.terrain_revision())
	game.loose_resources.render(game.sim)
	game.hud.render(game.sim)
	await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(args[-1].get_basename()+"-"+suffix+".png")==OK)
