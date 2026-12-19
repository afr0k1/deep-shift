extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	var args := OS.get_cmdline_user_args()
	if "--seed-old" in args:
		preload("res://tests/t07_legacy_fixture.gd").start(game)
		assert(game.current_id=="t07" and game.sim.height==13 and game.sim.parked_vehicles.is_empty())
		game.hud.save_requested.emit()
		var slot := Save.read_checkpoint("t07")
		assert(not slot.is_empty())
		print("T07 20x13 BASELINE CHECKPOINT v",slot.version)
	else:
		var old := "--resume-old" in args
		if old: game.menu.continue_requested.emit()
		else: preload("res://tests/t07_legacy_fixture.gd").start(game)
		assert(game.current_id=="t07" and game.sim.height==(13 if old else 17))
		assert(game.sim.parked_vehicles.is_empty()==old and game.sim.goal==1 and game.sim.required_vehicle_kind=="granite_grinder")
		assert(game.sim.ore==11 and game.sim.crystals==5)
		var pad := Vector2i(6,5)
		act(game,"road",Vector2i(6,6))
		step(game,350)
		act(game,"power_station",Vector2i(5,6))
		step(game,550)
		act(game,"teleport_pad",pad)
		step(game,650)
		act(game,"vehicle_grinder",pad)
		step(game,90)
		var rider:int = game.sim.workers.find_custom(func(w): return w.vehicle=="granite_grinder")
		assert(rider>=0)
		game._process(0.0)
		var rig:Node3D = game.world.fleets[rider]
		assert(rig.find_child("FootLeft",true,false)!=null and rig.find_child("FootRight",true,false)!=null and rig.find_child("Bit",true,false)!=null)
		if not args.is_empty() and args[-1].ends_with(".png") and DisplayServer.get_name()!="headless":
			# Actual purchased walker, move into open cavern for a close standard orbit.
			game.hud.select_mode("dig")
			game.world.vehicle_pressed.emit(rider)
			game.world.ground_command.emit(Vector2i(10,6))
			for i in 250:
				game.sim.advance(.05)
				game.world.render(game.sim)
				if game.sim.workers[rider].cell==Vector2i(10,6) and game.sim.workers[rider].state=="idle": break
			assert(game.sim.workers[rider].cell==Vector2i(10,6))
			game._process(0.0)
			var center:Vector3=game.world.miners[rider].global_position+Vector3(0,.35,0)
			var forward:Vector3=game.world.miners[rider].global_transform.basis.z.normalized()
			game.world.cam.position = center+forward*2.7+Vector3(-forward.z,0,forward.x)*3.1+Vector3.UP*3.8
			game.world.cam.look_at(center)
			game.world.refresh_cutaway()
			await process_frame
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
			print("T07_GRINDER_NATIVE_CAPTURE actual vehicle at ",game.sim.workers[rider].cell)
		# Start the authentic hard-rock task and verify the rotating cutter and
		# checkpoint restore during work (not only the final crystal tally).
		act(game,"dig",Vector2i(12,6))
		if not old:
			for i in 550:
				game.sim.advance(.05)
				if game.sim.workers[rider].state=="digging" and game.sim.workers[rider].target==Vector2i(12,6) and game.sim.workers[rider].progress>.015: break
			assert(game.sim.workers[rider].state=="digging" and game.sim.cells[Vector2i(12,6)]=="hard_rock")
			game._process(0.0)
			var bit:Node3D=game.world.fleets[rider].find_child("Bit",true,false)
			var rotation_before:float=bit.rotation.z
			game.sim.advance(.15)
			game._process(0.0)
			assert(absf(bit.rotation.z-rotation_before)>.01)
			game.hud.save_requested.emit()
			var saved_progress:float=game.sim.workers[rider].progress
			game.hud.menu_requested.emit()
			game.menu.continue_requested.emit()
			assert(game.sim.workers[rider].vehicle=="granite_grinder" and game.sim.workers[rider].state=="digging")
			assert(is_equal_approx(game.sim.workers[rider].progress,saved_progress))
			print("T07_GRINDER_ROTATING_CUTTER_SAVE_OK")
		for x in [13,14]: act(game,"dig",Vector2i(x,6))
		for wave in 4:
			for tile in game.sim.cells:
				if game.sim.cells[tile] in ["crystal","ore"] and not game.sim.queued.has(tile): act(game,"dig",tile)
			step(game,260)
		step(game,600)
		game._process(0.0)
		assert(game.sim.finished and game.completed.has("t07") and game.sim.delivered_crystals==1)
		print("T07_GRINDER_COMPATIBILITY_OK old=",old," height=",game.sim.height," elapsed simulator seconds=",game.sim.elapsed_active_seconds())
	quit()

func act(game,mode:String,cell:Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func step(game,count:int) -> void:
	for i in count:
		game.sim.advance(.05)
		if game.sim.finished or game.sim.failed: return
