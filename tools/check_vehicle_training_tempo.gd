extends SceneTree
const Game=preload("res://game/main.tscn")
const Rules=preload("res://missions/drill_relay.gd")
const Tempo=preload("res://game/pc_tempo.gd")
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const ExpectedDrill=[2.,.8,.4]
const ExpectedSpeed=[1.25,.5,.3]
var game:Node

func _initialize()->void:call_deferred("_test")
func _test()->void:
	game=Game.instantiate();root.add_child(game);await process_frame
	root.size=Vector2i(1280,720)
	game.set_process(false)
	game.menu.mission_selected.emit(Rules.ID)
	assert(game.sim.work_tempo==Tempo.VEHICLE_TRAINING)
	var current:=Save.capture(Rules.ID,game.sim)
	var prior:Dictionary=current.duplicate(true)
	prior.state.work_tempo=Tempo.LEGACY
	var test_sim:=Sim.new()
	assert(Save.restore(test_sim,prior) and test_sim.work_tempo==Tempo.LEGACY)
	assert(Save.restore(test_sim,current) and test_sim.work_tempo==Tempo.VEHICLE_TRAINING)
	var invalid:Dictionary=current.duplicate(true)
	invalid.mission_id="m02"
	assert(not Save.restore(test_sim,invalid))
	assert(is_equal_approx(Tempo.heavy_drill_real_seconds(Tempo.VEHICLE_TRAINING,"granite_grinder","hard_rock",false,false),180.))
	assert(is_equal_approx(Tempo.heavy_drill_real_seconds(Tempo.VEHICLE_TRAINING,"chrome_crusher","hard_rock",false,false),1.))
	assert(Tempo.heavy_drill_real_seconds(Tempo.LEGACY,"granite_grinder","hard_rock",false,false)<0.)
	for leg in 3:
		var face:Vector2i=Rules.FACES[leg]
		assert(game.sim.workers[0].vehicle==Rules.VEHICLES[leg])
		game.hud.select_mode("dig");game.world.tile_pressed.emit(face)
		var max_speed:=0.
		var first_contact:=-1
		var first_progress:=0.
		var saved:=false
		for i in 650:
			var before:Vector2=game.sim.workers[0].pos
			tick()
			var w:Dictionary=game.sim.workers[0]
			max_speed=maxf(max_speed,Vector2(w.pos).distance_to(before)*30.*Tempo.CLOCK_RATE)
			if first_contact<0 and w.state=="digging" and w.path.is_empty():
				first_contact=game.sim.elapsed_ticks
				first_progress=w.progress
			if game.sim.cells[face]=="floor":break
			if not saved and first_contact>=0 and w.progress>=.35:
				saved=true
				if leg==0:
					# Save at true cutter contact, continue exact normalized progress.
					var p:float=w.progress
					game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.mission_checkpoint_requested.emit(Rules.ID)
					assert(game.sim.work_tempo==Tempo.VEHICLE_TRAINING and is_equal_approx(game.sim.workers[0].progress,p))
					if DisplayServer.get_name()!="headless":
						game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
						var center:Vector3=game.world.miners[0].global_position+Vector3(.32,.33,0)
						game.world.cam.position=center+Vector3(-1.65,2.15,1.9);game.world.cam.look_at(center);game.world.refresh_cutaway()
						await process_frame;await RenderingServer.frame_post_draw
						var args:=OS.get_cmdline_user_args()
						if args.size()>0 and args[-1].ends_with(".png"):
							assert(root.get_texture().get_image().save_png(args[-1])==OK)
		assert(game.sim.cells[face]=="floor" and first_contact>=0 and saved)
		var duration:float=(float(game.sim.elapsed_ticks-first_contact)/30./Tempo.CLOCK_RATE)+first_progress*ExpectedDrill[leg]
		assert(absf(duration-ExpectedDrill[leg])<=.085)
		assert(absf(max_speed-ExpectedSpeed[leg])<=.015)
		print("RETAIL_TRAINING ",Rules.VEHICLES[leg]," contact ",duration,"s, peak travel ",max_speed," tiles/s at 1x")
		if leg<2:
			game.world.vehicle_pressed.emit(0);game.hud.vehicle_dismount_requested.emit()
			var next:Vector2i=Rules.GRINDER if leg==0 else Rules.CRUSHER
			game.world.miner_pressed.emit(0);game.world.parked_vehicle_pressed.emit(next);game.hud.parked_board_requested.emit()
			for i in 1000:
				if game.sim.workers[0].vehicle==Rules.VEHICLES[leg+1]:break
				tick()
			assert(game.sim.workers[0].vehicle==Rules.VEHICLES[leg+1])
	# Finish the same actual relay using its normal collection goal.
	game.world.vehicle_pressed.emit(0);game.world.ground_command.emit(Rules.EXIT)
	for i in 1000:
		if game.sim.workers[0].cell==Rules.EXIT and game.sim.workers[0].state=="idle":break
		tick()
	assert(game.sim.workers[0].cell==Rules.EXIT)
	game.hud.vehicle_dismount_requested.emit()
	game.hud.select_mode("collect");game.world.tile_pressed.emit(Rules.CRYSTAL)
	for i in 1500:
		if game.sim.finished:break
		tick()
	assert(game.sim.finished and game.sim.delivered_crystals==1)
	print("VEHICLE_TRAINING_TEMPO_OK genuine relay speed and drill ratio, mid-contact save, delivered crystal")
	quit()
func tick()->void:
	game.sim.advance(1./30.);game._update_fog();game.world.render(game.sim,1./30.);game.hud.render(game.sim)
