extends SceneTree
# Optional real-time acceptance probe: one continuous real mixer recording over
# both composed parts and the wrap. It never advances/seeks the game/music clock.
const Game=preload("res://game/main.tscn")
func _initialize():call_deferred("go")
func go():
	assert(DisplayServer.get_name()!="headless")
	root.size=Vector2i(640,360)
	Engine.max_fps=20
	var g=Game.instantiate();root.add_child(g);await process_frame
	g.menu.mission_selected.emit("m01")
	assert(g.current_id=="m01" and is_equal_approx(g.speed,1.0))
	g._apply_graphics({"music_volume":75,"sound_volume":75})
	var rec:=AudioEffectRecord.new()
	rec.format=AudioStreamWAV.FORMAT_16_BITS
	var slot:=AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,rec)
	rec.set_recording_active(true)
	var start:=Time.get_ticks_msec();var previous:=0.;var high:=0.;var loops:=0;var step:=0
	var events=[Vector2i(4,4),Vector2i(4,7),Vector2i(11,2),Vector2i(8,3)]
	var times=[1.,19.,72.,103.]
	while Time.get_ticks_msec()-start < 134000:
		await create_timer(.18,true,false,true).timeout
		var now:float=(Time.get_ticks_msec()-start)*.001
		if step<times.size() and now>=times[step]:
			assert(g.sim.revealed.has(events[step]))
			g.hud.select_mode("dig");g.world.tile_pressed.emit(events[step]);step+=1
		var position:float=g._ambient.get_playback_position()
		high=maxf(high,position)
		if previous-position>100.:loops+=1
		previous=position
	rec.set_recording_active(false)
	var wave:=rec.get_recording()
	var output:=OS.get_environment("SCORE_QA_OUTPUT")
	if not output.is_empty():assert(wave.save_to_wav(output+"/continuous-m01-master.wav")==OK)
	assert(not g.sim.finished and step==4 and g.sim.delivered_crystals>=1 and high>126. and loops==1)
	assert(wave.get_length()>124. and wave.get_length()<143.)
	print("LONG_SCORE_OK actual_seconds=",(Time.get_ticks_msec()-start)*.001," stereo_seconds=",wave.get_length()," before_wrap=",high," wraps=",loops," crystals=",g.sim.delivered_crystals," orders=",step)
	AudioServer.remove_bus_effect(0,slot);g.queue_free();await process_frame;await process_frame;quit()
