extends SceneTree
# Run with Godot Movie Maker --fixed-fps 12 --write-movie <path>.avi.
# The setup builds the real T07 workshop before the timed window, then
# the recording uses normal live Game._process at 1x and default 75/75 mix.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var game
var footfalls:=0
var drill_contacts:=0
var releases:=0
var active_engine:=false
var engine_stopped:=false
var heavy_ordered:=false
var saw_overlap:=false
var last_signature:=""
var prev_count:=0
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(800,480)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=Campaign.PLAYABLE.keys()
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	game._apply_graphics({"music_volume":75,"sound_volume":75,"quality":"low"})
	act("road",Vector2i(6,6))
	prep(350)
	act("power_station",Vector2i(5,6))
	prep(550)
	act("teleport_pad",Vector2i(6,5))
	prep(650)
	act("vehicle_grinder",Vector2i(6,5))
	prep(90)
	var rider:int=game.sim.workers.find_custom(func(w):return w.vehicle=="granite_grinder")
	assert(rider>=0)
	game._update_fog()
	game._process(0.)
	game.world.miner_footfall.connect(func(_cell,_kind):footfalls+=1)
	# Keep both workers and moving machine in view.
	focus(Vector3(7,.35,5.7),Vector3(1.0,12.0,7.0))
	# Do not mine a crystal in this mission: the first short test won
	# T07 after the vehicle's first hard wall and a delivered crystal.
	# Normal wall/ore orders keep it active without changing simulation.
	var started:float=game.sim.elapsed_active_seconds()
	game.set_process(true)
	for frame in 12*28:
		if frame==12:
			act("dig",Vector2i(3,3))
			game.world.vehicle_pressed.emit(rider)
			game.world.ground_command.emit(Vector2i(10,6))
		if frame>12*5 and not heavy_ordered and game.sim.workers[rider].cell==Vector2i(10,6) and game.sim.workers[rider].state=="idle" and not game._extra_machine_players["engine_heavy_loop"].playing:
			engine_stopped=true
			heavy_ordered=true
			act("dig",Vector2i(12,6))
		if frame==12*9: act("dig",Vector2i(4,2))
		if frame==12*10: act("dig",Vector2i(13,6))
		if frame==12*14: act("dig",Vector2i(14,6))
		if frame==12*18: act("dig",Vector2i(7,2))
		if frame==12*22 and game.sim.workers[rider].state=="idle":
			game.world.vehicle_pressed.emit(rider)
			game.world.ground_command.emit(Vector2i(9,6))
		await process_frame
		var engine:bool=game._extra_machine_players["engine_heavy_loop"].playing
		var count:int=game._drill_contacts.size()
		drill_contacts=maxi(drill_contacts,count)
		var playing_tail:int=game._drill_release_voices.filter(func(v):return v.playing).size()
		if playing_tail>prev_count:releases+=playing_tail-prev_count
		prev_count=playing_tail
		active_engine=active_engine or engine
		saw_overlap=saw_overlap or (engine and count>0)
		var signature:=str([engine,count,playing_tail])
		if signature!=last_signature:
			print("LIVE_QA frame=",frame," t=",float(frame)/12.0," engine/contact/tail=",signature," feet=",footfalls)
			last_signature=signature
		if frame==12*14:
			var args:=OS.get_cmdline_user_args()
			if args.size()>0 and args[-1].ends_with(".png"):
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(args[-1])
	assert(not game.sim.finished and game.sim.elapsed_active_seconds()-started>20.0)
	assert(game.speed==1.0 and footfalls>0 and drill_contacts>0 and releases>0 and active_engine and engine_stopped)
	print("LIVE_AUDIO_QA_OK frames=336 sim_elapsed=",game.sim.elapsed_active_seconds()-started," feet=",footfalls," max_contact=",drill_contacts," tails=",releases," engine_stopped=",engine_stopped," overlap=",saw_overlap)
	quit(0)
func act(mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(c)
func prep(n:int)->void:
	for i in n:
		game.sim.advance(.05)
		if i%6==0:game._update_fog()
func focus(center:Vector3,offset:Vector3)->void:
	game.world.cam.position=center+offset
	game.world.cam.look_at(center)
	game.world.refresh_cutaway()
