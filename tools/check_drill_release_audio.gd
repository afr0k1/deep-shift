extends SceneTree
# Real native actions. Capture the ordinary mixed output, not microphone audio
# or a direct play of the new files.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var game
var capture:AudioEffectCapture
var feet:=0
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	assert(DisplayServer.get_name()!="headless")
	capture=AudioEffectCapture.new()
	capture.buffer_length=30
	AudioServer.add_bus_effect(0,capture)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=Campaign.PLAYABLE.keys()
	game.world.miner_footfall.connect(func(_cell,_kind):feet+=1)
	# Real soft-rock cancellation: spin-down is not a fake rock break.
	game.menu.mission_selected.emit("m01")
	game._apply_graphics({"music_volume":75,"sound_volume":75})
	var soft:=Vector2i(4,4)
	focus(Vector3(soft.x,.42,soft.y),Vector3(1.0,6,3.8))
	act("dig",soft)
	assert(until(func():return game._drill_contacts.values().any(func(v):return v.target==soft and v.cue=="drill_contact_loop"),270))
	act("dig",soft)
	step(1)
	assert(game.sim.cells[soft]=="wall" and not game.sim.queued.has(soft))
	assert(playing("drill_contact_release") and releases()==1)
	for i in 6:game._sync_mine_foley(.05)
	assert(releases()==1)
	game.hud.menu_requested.emit()
	assert(releases()==0)
	game.menu.mission_selected.emit("m02")
	game._apply_graphics({"music_volume":75,"sound_volume":75})
	var target:=Vector2i(3,1)
	var center:=Vector3(target.x,.42,target.y)
	focus(center,Vector3(2,6,3.8))
	act("dig",target)
	assert(until(func():return game._drill_contacts.values().any(func(v):return v.target==target and v.audible),270))
	assert(feet>0 and game._extra_machine_players["drill_hard_loop"].playing)
	assert(releases()==0)
	# No synthetic tails if the camera points elsewhere while contact persists.
	focus(center+Vector3(25,0,20),Vector3(2,6,3.8))
	game._sync_mine_foley(.1)
	assert(releases()==0 and game._drill_contacts.values().any(func(v):return v.target==target and not v.audible))
	focus(center,Vector3(2,6,3.8))
	game._sync_mine_foley(.1)
	assert(releases()==0)
	game.hud.time_requested.emit("pause")
	game._sync_mine_foley(.05)
	assert(releases()==0 and game._drill_contacts.is_empty())
	game.hud.time_requested.emit("pause")
	step(3)
	assert(game._drill_contacts.values().any(func(v):return v.target==target and v.audible))
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(releases()==0)
	focus(center,Vector3(2,6,3.8))
	step(2)
	assert(game._drill_contacts.values().any(func(v):return v.target==target and v.audible))
	assert(until(func():return game.sim.cells.get(target) in ["floor","rubble"],250))
	assert(playing("drill_hard_release") and releases()==1)
	for i in 6:game._sync_mine_foley(.05)
	assert(releases()==1 and game._drill_contacts.is_empty())
	var hard:Dictionary=await probe(.55)
	assert(hard.peak>.006 and hard.peak<.95 and hard.dropped==0,str(hard))
	game._apply_graphics({"sound_volume":0})
	assert(releases()==0)
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	game._apply_graphics({"music_volume":75,"sound_volume":75})
	act("road",Vector2i(6,6))
	setup(350)
	act("power_station",Vector2i(5,6))
	setup(550)
	act("teleport_pad",Vector2i(6,5))
	setup(650)
	act("vehicle_grinder",Vector2i(6,5))
	setup(90)
	var rider:int=game.sim.workers.find_custom(func(w):return w.vehicle=="granite_grinder")
	assert(rider>=0)
	focus(Vector3(9,.35,6),Vector3(2,7,5))
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(rider)
	game.world.ground_command.emit(Vector2i(10,6))
	assert(until(func():return game._extra_machine_players["engine_heavy_loop"].playing,200))
	assert(until(func():return game.sim.workers[rider].cell==Vector2i(10,6) and game.sim.workers[rider].state=="idle" and not game._extra_machine_players["engine_heavy_loop"].playing,300))
	assert(releases()==0)
	var wall:=Vector2i(12,6)
	focus(Vector3(11,.35,6),Vector3(-2,6,2.1))
	act("dig",wall)
	assert(until(func():return game._drill_contacts.has(rider) and game._drill_contacts[rider].cue=="drill_heavy_loop",550))
	assert(game._extra_machine_players["drill_heavy_loop"].playing)
	if DisplayServer.get_name()!="headless":
		await process_frame
		await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	assert(until(func():return game.sim.cells.get(wall) in ["floor","rubble"],1000))
	assert(playing("drill_walker_release") and releases()==1)
	var heavy:Dictionary=await probe(.6)
	assert(heavy.peak>.006 and heavy.peak<.95 and heavy.dropped==0,str(heavy))
	game._apply_graphics({"sound_volume":0,"music_volume":0})
	await create_timer(.15).timeout
	var quiet:Dictionary=await probe(.25)
	assert(quiet.peak<.00005 and releases()==0)
	print("DRILL_RELEASE_NATIVE_OK footfalls=",feet," hard=",hard," heavy=",heavy," muted=",quiet)
	game.queue_free()
	await process_frame
	quit(0)
func playing(cue:String)->bool:
	return game._drill_release_voices.any(func(v):return v.playing and v.stream==game._sound_bank.get_stream(cue))
func releases()->int:
	return game._drill_release_voices.filter(func(v):return v.playing).size()
func act(mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(c)
func focus(center:Vector3,offset:Vector3)->void:
	game.world.cam.position=center+offset
	game.world.cam.look_at(center)
	game.world.refresh_cutaway()
func setup(n:int)->void:
	for i in n:
		game.sim.advance(.05)
		if i%6==0:game._update_fog()
func step(n:int)->void:
	for i in n:
		game.sim.advance(.05)
		game._update_fog()
		game._sync_mine_foley(.05)
		game.world.render(game.sim,.05)
		game.hud.render(game.sim)
func until(f:Callable,n:int)->bool:
	for i in n:
		if f.call():return true
		step(1)
	return f.call()
func probe(seconds:float)->Dictionary:
	capture.clear_buffer()
	var old:=capture.get_discarded_frames()
	await create_timer(seconds).timeout
	var frames:=capture.get_buffer(capture.get_frames_available())
	var peak:=0.
	var energy:=0.
	for frame in frames:
		peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
		energy+=frame.length_squared()*.5
	return {"peak":peak,"rms":sqrt(energy/maxi(1,frames.size())),"sec":frames.size()/AudioServer.get_mix_rate(),"dropped":capture.get_discarded_frames()-old}
