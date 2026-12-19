extends SceneTree
# Real Godot audio bus capture with actual mine jobs; no synthesized fixture workers.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var game
var capture:AudioEffectCapture
var rate:float
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	assert(DisplayServer.get_name()!="headless")
	var baseline:bool=OS.get_cmdline_user_args().has("--baseline")
	# The real exported bus layout, not a limiter fabricated for this test.
	if not baseline:
		assert(AudioServer.get_bus_index("Mine SFX")>=1)
		assert(AudioServer.get_bus_effect(0,0) is AudioEffectHardLimiter)
	capture=AudioEffectCapture.new()
	capture.buffer_length=12
	AudioServer.add_bus_effect(0,capture)
	rate=AudioServer.get_mix_rate()
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.completed=Campaign.PLAYABLE.keys()
	game.set_process(false)
	game.menu.mission_selected.emit("m02")
	game._apply_graphics({"music_volume":0,"sound_volume":75})
	game.hud.select_mode("dig")
	var target:=Vector2i(3,1)
	game.world.tile_pressed.emit(target)
	focus(Vector3(target.x,.42,target.y),Vector3(2.0,6.0,3.8))
	for i in 200:
		step(1)
		if game._drill_level>=.69:break
	assert(game._drill_level>.60)
	await create_timer(.2).timeout
	var near_level:float=game._drill_level
	var near:Dictionary=await collect(2.0)
	focus(Vector3(target.x,.42,target.y),Vector3(11,30,18))
	game._sync_mine_foley(.3)
	await create_timer(.55).timeout
	var far_level:float=game._drill_level
	var far:Dictionary=await collect(2.0)
	print("SPATIAL_COMPARE baseline=",baseline," near=",near," far=",far," levels ",near_level," ",far_level)
	if not baseline:
		assert(far_level<near_level*.55 and far.rms<near.rms*.68, str([near_level,far_level,near,far]))
		# Slider changes while the same loop plays; no re-trigger and no effect on music.
		game._apply_graphics({"sound_volume":25})
		assert(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Mine SFX")),linear_to_db(.25)))
		assert(game._extra_machine_players["drill_hard_loop"].playing)
		await create_timer(.45).timeout
		var lower:Dictionary=await collect(.7)
		assert(lower.rms<far.rms*.60)
		game._apply_graphics({"sound_volume":100,"music_volume":75})
	else:
		quit()
		return
	# Actual multiple concurrent work orders, at normal 1x pace for the live capture.
	focus(Vector3(5,.35,3.7),Vector3(1.2,12.5,8.0))
	for cell in [Vector2i(4,1),Vector2i(6,1),Vector2i(8,4)]:game.world.tile_pressed.emit(cell)
	game.set_process(true)
	var busy:Dictionary=await collect(12.0)
	game.set_process(false)
	assert(busy.peak>.025 and busy.peak<.95 and busy.dropped==0)
	game.hud.menu_requested.emit()
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	game._apply_graphics({"music_volume":75,"sound_volume":100})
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
	focus(Vector3(7,.35,6.0),Vector3(1.6,10.0,7.8))
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(rider)
	game.world.ground_command.emit(Vector2i(10,6))
	# Also queue a real nearby seam for a foot miner, with base/score active.
	game.world.tile_pressed.emit(Vector2i(3,4))
	for i in 180:
		step(1)
		if game._extra_machine_players["engine_heavy_loop"].playing:break
	assert(game._extra_machine_players["engine_heavy_loop"].playing)
	assert(game._extra_machine_players["base_power_loop"].playing)
	var layers:Dictionary=game._machine_levels.duplicate()
	game.world.render(game.sim,.05)
	game.hud.render(game.sim)
	game.world.refresh_cutaway()
	await process_frame
	await RenderingServer.frame_post_draw
	var args:=OS.get_cmdline_user_args()
	if not baseline and args[-1].ends_with(".png"):
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.set_process(true)
	var industry:Dictionary=await collect(12.0)
	game.set_process(false)
	assert(industry.peak>.017 and industry.peak<.95 and industry.dropped==0)
	game._apply_graphics({"sound_volume":0,"music_volume":0})
	await create_timer(.25).timeout
	var quiet:Dictionary=await collect(.45)
	assert(quiet.peak<.00005)
	print("CONCURRENT_MIX ", "baseline" if baseline else "v204", " near level=",near_level," far level=",far_level," near=",near," far=",far," mixed_m02=",busy," mixed_t07=",industry," layers=",layers," muted=",quiet)
	quit()
func act(mode:String,cell:Vector2i)->void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func focus(center:Vector3,offset:Vector3)->void:
	game.world.cam.position=center+offset
	game.world.cam.look_at(center)
	game.world.refresh_cutaway()
func step(n:int)->void:
	for i in n:
		game.sim.advance(.05)
		if i%6==0:game._update_fog()
		game._sync_mine_foley(.05)
func collect(seconds:float)->Dictionary:
	capture.clear_buffer()
	var old:=capture.get_discarded_frames()
	var peak:=0.0
	var max_jump:=0.0
	var energy:=0.0
	var prior:=Vector2.ZERO
	var count:=0
	var actual_deadline:=Time.get_ticks_msec()+int((seconds+18)*1000)
	while count<roundi(rate*seconds) and Time.get_ticks_msec()<actual_deadline:
		await create_timer(.15).timeout
		for f in capture.get_buffer(capture.get_frames_available()):
			peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
			if count>0:max_jump=maxf(max_jump,maxf(absf(f.x-prior.x),absf(f.y-prior.y)))
			prior=f
			energy+=f.length_squared()*.5
			count+=1
	assert(count>=roundi(rate*seconds))
	return {"sec":count/rate,"peak":peak,"rms":sqrt(energy/maxi(1,count)),"max_jump":max_jump,"dropped":capture.get_discarded_frames()-old}
