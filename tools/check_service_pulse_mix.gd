extends SceneTree
# Original-style mining practice: audio only on accepted transactions; no repeat.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const Laser:=Vector2i(5,3)
const Hard:=Vector2i(7,3)
const Crystal:=Vector2i(8,3)
var game
var capture:AudioEffectCapture
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	assert(DisplayServer.get_name()!="headless")
	capture=AudioEffectCapture.new()
	capture.buffer_length=8
	AudioServer.add_bus_effect(0,capture)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.menu.mission_selected.emit(Campaign.LASER_PRACTICE_ID)
	game._apply_graphics({"music_volume":0,"sound_volume":75})
	var events:Array[String]=[]
	game.sim.mechanism_audio_event.connect(func(cue,_cell):events.append(cue))
	var center:=Vector3(6,.4,3)
	game.world.cam.position=center+Vector3(1.0,5.3,3.8)
	game.world.cam.look_at(center)
	game.world.refresh_cutaway()
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(Laser)
	game.hud._stationary_mining_button.pressed.emit()
	game.world.tile_pressed.emit(Crystal)
	assert(events.is_empty() and not heard())
	game.world.tile_pressed.emit(Hard)
	assert(events==["mining_pulse_station"] and heard())
	var peak:float=await probe(.3)
	assert(peak>.01 and peak<.5)
	game._update_fog()
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit(Campaign.LASER_PRACTICE_ID)
	# Reset is explicit; nothing is sounded until the next accepted transaction.
	assert(not heard() and events.size()==1)
	game._apply_graphics({"sound_volume":0,"music_volume":0})
	await create_timer(.14).timeout
	var silent:float=await probe(.25)
	assert(silent<.00005)
	print("SERVICE_PULSE_NATIVE_OK actual accepted mining pulse %.5f, silence %.5f"%[peak,silent])
	quit()
func heard()->bool:
	return game._mechanism_voices.any(func(v):return v.playing and v.stream==game._sound_bank.get_stream("mining_pulse_station"))
func probe(seconds:float)->float:
	capture.clear_buffer()
	var old:=capture.get_discarded_frames()
	await create_timer(seconds).timeout
	assert(capture.get_discarded_frames()==old)
	var peak:=0.0
	for f in capture.get_buffer(capture.get_frames_available()):peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
	return peak
