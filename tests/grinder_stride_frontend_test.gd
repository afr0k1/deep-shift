extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const Save:=preload("res://game/mission_save.gd")
var game
func _initialize()->void:call_deferred("go")
func go()->void:
	root.size=Vector2i(1280,720)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=Campaign.PLAYABLE.keys()
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	var pad:=Vector2i(6,5)
	act("road",Vector2i(6,6))
	step(350)
	act("power_station",Vector2i(5,6))
	step(550)
	act("teleport_pad",pad)
	step(650)
	act("vehicle_grinder",pad)
	step(90)
	var rider:int=game.sim.workers.find_custom(func(w):return w.vehicle=="granite_grinder")
	assert(rider>=0)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(rider)
	game.world.ground_command.emit(Vector2i(10,6))
	assert(game.sim.workers[rider].state=="direct_move")
	var lifted_left:=false
	var lifted_right:=false
	var shot:=false
	var args:=OS.get_cmdline_user_args()
	for _i in 320:
		game.sim.advance(.05)
		game.world.render(game.sim,.05)
		var rig:Node3D=game.world.fleets[rider]
		var l:Node3D=rig.find_child("FootLeft",true,false)
		var r:Node3D=rig.find_child("FootRight",true,false)
		var pl:Transform3D=l.get_meta("grinder_rest")
		var pr:Transform3D=r.get_meta("grinder_rest")
		var a:float=l.position.y-pl.origin.y
		var b:float=r.position.y-pr.origin.y
		lifted_left=lifted_left or a>.032 and b<.001
		lifted_right=lifted_right or b>.032 and a<.001
		if not shot and a>.045 and game.sim.workers[rider].cell.x>=8 and not args.is_empty() and args[-1].ends_with(".png") and DisplayServer.get_name()!="headless":
			game._process(0.0)
			var center:Vector3=game.world.miners[rider].global_position+Vector3(0,.35,0)
			var forward:Vector3=game.world.miners[rider].global_basis.z.normalized()
			game.world.cam.position=center+forward*2.7+Vector3(-forward.z,0,forward.x)*3.1+Vector3.UP*3.8
			game.world.cam.look_at(center)
			game.world.refresh_cutaway()
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
			shot=true
		if game.sim.workers[rider].cell==Vector2i(10,6) and game.sim.workers[rider].state=="idle":break
	assert(lifted_left and lifted_right and game.sim.workers[rider].cell==Vector2i(10,6))
	for _i in 40:game.world.render(game.sim,.025)
	var rig_idle:Node3D=game.world.fleets[rider]
	assert(float(rig_idle.get_meta("grinder_stride_weight"))==0.0)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.workers[rider].cell==Vector2i(10,6) and game.sim.workers[rider].vehicle=="granite_grinder")
	if DisplayServer.get_name()!="headless" and not args.is_empty() and args[-1].ends_with(".png"):assert(shot)
	print("GRINDER_STRIDE_NATIVE_OK real T07 bought walker, both skis lift during normal route, settled and saved")
	quit()
func act(mode:String,cell:Vector2i)->void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func step(n:int)->void:
	for _i in n:
		game.sim.advance(.05)
		if _i%6==0:game._update_fog()
