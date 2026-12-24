extends SceneTree
## Actual native T07 construction, purchased vehicle, movement, drilling and pause.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var game
var capture: AudioEffectCapture

func _initialize()->void: call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	assert(DisplayServer.get_name()!="headless")
	capture=AudioEffectCapture.new()
	capture.buffer_length=30.0
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=Campaign.PLAYABLE.keys()
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	game._apply_graphics({"music_volume":0,"sound_volume":75})
	act("road",Vector2i(6,6))
	step(350)
	act("power_station",Vector2i(5,6))
	step(550)
	act("teleport_pad",Vector2i(6,5))
	step(650)
	act("vehicle_grinder",Vector2i(6,5))
	step(90)
	var rider:int=game.sim.workers.find_custom(func(w):return w.vehicle=="granite_grinder")
	assert(rider>=0)
	game.world.focus_cell(Vector2i(8,6))
	game.world.render(game.sim,.05)
	await process_frame
	game._sync_mine_foley(.05)
	var engine: AudioStreamPlayer2D = game._extra_machine_players["engine_heavy_loop"]
	var other: AudioStreamPlayer2D = game._extra_machine_players["engine_light_loop"]
	assert(not engine.playing and not other.playing)
	# Isolate the actual heavy motor. Base ambience and newly physical
	# individual leg impacts need not exceed a whole-master idle peak.
	var monitor:=AudioServer.get_bus_count();AudioServer.add_bus()
	AudioServer.set_bus_name(monitor,"SingleEngineQA")
	AudioServer.set_bus_send(monitor,game.MACHINE_BUS)
	engine.bus=&"SingleEngineQA"
	AudioServer.add_bus_effect(monitor,capture)
	await process_frame
	var idle:float=await probe(.35)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(rider)
	game.world.ground_command.emit(Vector2i(10,6))
	var moving:=false
	var shot:=false
	var args:=OS.get_cmdline_user_args()
	for _i in 320:
		game.sim.advance(.05)
		game.world.render(game.sim,.05)
		game._sync_mine_foley(.05)
		# The current camera may be at the established 0.35 far gain.
		# Verify the existing single-source gain formula, not a fixed
		# threshold that a distant yet properly audible engine cannot reach.
		var pos:Vector2=game.sim.workers[rider].pos
		var expected:=.60*sqrt(game._world_audio_weight(Vector3(pos.x,.25,pos.y)))
		if engine.playing and expected>.1 and float(game._machine_levels.get("engine_heavy_loop",0.0))>=expected*.95:
			moving=true
			break
	assert(moving and not other.playing and engine.stream == game._sound_bank.get_stream("engine_walker_loop"))
	var moving_level:float=await probe(.6)
	assert(idle<.00005 and moving_level>.002 and moving_level<.25,str([idle,moving_level]))
	assert(engine.position.distance_to(game.world.cam.unproject_position(game.world.miners[rider].global_position+Vector3.UP*.25))<260)
	var center:Vector3=game.world.miners[rider].global_position+Vector3(0,.35,0)
	var forward:Vector3=game.world.miners[rider].global_basis.z.normalized()
	game.world.cam.position=center+forward*2.7+Vector3(-forward.z,0,forward.x)*3.1+Vector3.UP*3.8
	game.world.cam.look_at(center)
	game.world.refresh_cutaway()
	await process_frame
	await RenderingServer.frame_post_draw
	if not args.is_empty() and args[-1].ends_with(".png"):
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.hud.time_requested.emit("pause")
	game._sync_mine_foley(.05)
	assert(not engine.playing)
	await create_timer(.18).timeout
	var paused_peak:float=await probe(.25)
	assert(paused_peak<.00005, "paused peak %.5f" % paused_peak)
	game.hud.time_requested.emit("pause")
	for _i in 320:
		game.sim.advance(.05)
		game.world.render(game.sim,.05)
		game._sync_mine_foley(.05)
		if game.sim.workers[rider].state=="idle" and not engine.playing:break
	for _i in 20:game._sync_mine_foley(.05)
	assert(game.sim.workers[rider].state=="idle" and not engine.playing)
	game._apply_graphics({"sound_volume":0})
	assert(not engine.playing and not game._drill_contact.playing)
	print("VEHICLE_AUDIO_NATIVE_OK: idle %.5f, heavy engine %.5f, paused %.5f, exact stop, stereo position and master mute" % [idle,moving_level,paused_peak])
	quit()
func act(mode:String,cell:Vector2i)->void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func step(n:int)->void:
	for _i in n:
		game.sim.advance(.05)
		if _i%6==0:game._update_fog()
func probe(window:float)->float:
	await create_timer(.30).timeout
	capture.clear_buffer()
	var old:=capture.get_discarded_frames()
	await create_timer(window).timeout
	assert(capture.get_discarded_frames()==old)
	var peak:=0.0
	for frame in capture.get_buffer(capture.get_frames_available()):
		peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
	return peak
