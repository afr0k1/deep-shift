extends SceneTree
# Native Master readback. A real fresh mission and a real saved mission at a
# later clock select the two sections. No direct seek on the player.
const Game=preload("res://game/main.tscn")
var take:=AudioEffectCapture.new()
var g
func _initialize():call_deferred("test")
func test():
	assert(DisplayServer.get_name()!="headless")
	g=Game.instantiate();root.add_child(g);await process_frame
	RenderingServer.render_loop_enabled=false
	g.menu.mission_selected.emit("m01")
	g.set_process(false);g._apply_graphics({"music_volume":75,"sound_volume":0})
	AudioServer.add_bus_effect(0,take);take.buffer_length=2.
	await create_timer(.17).timeout
	var a:float=await probe("A",4.)
	assert(a>.001)
	g._apply_graphics({"music_volume":0})
	assert(not g._ambient.playing)
	await create_timer(.15).timeout
	assert(await probe("muted",.25)<.00001)
	var bookmark:float=g._music_resume_sec
	g._apply_graphics({"music_volume":75})
	assert(bookmark>3.0 and absf(g._ambient.get_playback_position()-bookmark)<.25)
	for i in 2350:g.sim.advance(1./30.*g.BASE_GAME_PACE)
	g.hud.save_requested.emit();g.hud.menu_requested.emit();g.menu.continue_requested.emit()
	g._process(0.)
	var clock:float=fposmod(g.sim.elapsed_active_seconds()/g.BASE_GAME_PACE,128.)
	assert(clock>70. and absf(g._ambient.get_playback_position()-clock)<.28,str([clock,g._ambient.get_playback_position()]))
	g._time_action("pause");g._sync_mine_ambience()
	var stopped:=float(g._ambient.get_playback_position());await create_timer(.4).timeout
	assert(g._ambient.stream_paused and absf(g._ambient.get_playback_position()-stopped)<.15)
	g._time_action("pause");g._sync_mine_ambience()
	await create_timer(.14).timeout
	var b:float=await probe("B",4.)
	assert(b>.001 and b<.015)
	print("CAVERN_SUITE_OK rms A=",a," B=",b," Continue=",clock," muted bookmark=",bookmark)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	g.queue_free();await process_frame;await process_frame;await process_frame;quit()
func probe(label:String,duration:float)->float:
	var sum:=0.;var pcm:=PackedByteArray();var n:=0
	take.clear_buffer()
	var deadline:=Time.get_ticks_usec()+int(duration*1000000)
	while Time.get_ticks_usec()<deadline:
		await physics_frame
		for v in take.get_buffer(take.get_frames_available()):
			sum+=v.length_squared()*.5;n+=1
			var i:=pcm.size();pcm.resize(i+4)
			pcm.encode_s16(i,roundi(v.x*32767));pcm.encode_s16(i+2,roundi(v.y*32767))
	assert(n>1000)
	var dir:=OS.get_environment("SCORE_QA_OUTPUT")
	if not dir.is_empty():
		var wav:=AudioStreamWAV.new();wav.stereo=true;wav.format=AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate=int(AudioServer.get_mix_rate());wav.data=pcm;wav.save_to_wav(dir+"/"+label+".wav")
	return sqrt(sum/n)
