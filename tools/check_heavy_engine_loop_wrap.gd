extends SceneTree
# Mix both new guarded PCM engine loops over repeated boundaries.
const Bank=preload("res://game/audio/mine_sound_bank.gd")
const CUES=["engine_walker_loop","engine_crusher_loop"]
func _initialize()->void:call_deferred("_test")
func _test()->void:
	assert(DisplayServer.get_name()!="headless")
	var bank:=Bank.new()
	var captures:Array[AudioEffectCapture]=[]
	var players:Array[AudioStreamPlayer]=[]
	for i in 2:
		var bus:=AudioServer.get_bus_count();AudioServer.add_bus()
		AudioServer.set_bus_name(bus,"EngineWrap"+str(i))
		var capture:=AudioEffectCapture.new();capture.buffer_length=30.
		AudioServer.add_bus_effect(bus,capture);captures.append(capture)
		var player:=AudioStreamPlayer.new();root.add_child(player)
		player.bus=AudioServer.get_bus_name(bus);player.stream=bank.get_stream(CUES[i])
		player.volume_db=-3.0
		players.append(player)
		await process_frame
		capture.clear_buffer();player.play()
	var samples:=[0,0]
	var peak:=[0.,0.]
	var difference:=[0.,0.]
	var previous:=[0.,0.]
	var target:=roundi(AudioServer.get_mix_rate()*15.4)
	var timeout:=Time.get_ticks_msec()+22000
	while min(samples[0],samples[1])<target and Time.get_ticks_msec()<timeout:
		await create_timer(.25).timeout
		for i in 2:
			assert(captures[i].get_discarded_frames()==0)
			var frames:=captures[i].get_buffer(captures[i].get_frames_available())
			for sample in frames:
				peak[i]=maxf(peak[i],maxf(absf(sample.x),absf(sample.y)))
				difference[i]=maxf(difference[i],absf(sample.x-previous[i]))
				previous[i]=sample.x
			samples[i]+=frames.size()
	for i in 2:
		assert(samples[i]>=target and peak[i]>.01 and peak[i]<.24 and difference[i]<.20,str([samples,peak,difference]))
	print("HEAVY_ENGINE_WRAP_OK frames ",samples," peak ",peak," maximum sample delta ",difference)
	for player in players:
		player.stop();player.queue_free()
	await process_frame
	for i in 2:AudioServer.remove_bus(AudioServer.bus_count-1)
	captures.clear();players.clear()
	quit(0)
