extends "support/screen_player.gd"
var taps: Array[AudioEffectCapture]=[]
func tap(bus:int):
	var e=AudioEffectCapture.new();e.buffer_length=30.;AudioServer.add_bus_effect(bus,e);taps.append(e)
func finish_capture(last_bus:int):
	# Drain the real async mixer before destroying active loop players.
	g.set_process(false);g._sound_muted=true;g._sync_mine_foley(0.)
	await create_timer(.3).timeout
	g.free();release_taps(last_bus);await process_frame;quit()
func release_taps(last_bus:int):
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	AudioServer.remove_bus(last_bus);taps.clear()
func save(buf:PackedVector2Array,name:String):
	var wav=AudioStreamWAV.new();wav.stereo=true;wav.format=AudioStreamWAV.FORMAT_16_BITS;wav.mix_rate=roundi(AudioServer.get_mix_rate())
	var bytes=PackedByteArray();bytes.resize(buf.size()*4)
	for i in buf.size():
		bytes.encode_s16(i*4,roundi(clampf(buf[i].x,-1.,1.)*32767.));bytes.encode_s16(i*4+2,roundi(clampf(buf[i].y,-1.,1.)*32767.))
	wav.data=bytes;assert(wav.save_to_wav(OS.get_cmdline_user_args()[-1]+"/"+name+".wav")==OK)
func go():
	root.size=Vector2i(800,480)
	var offline:bool="--field-pcm" in OS.get_cmdline_user_args()
	g=preload("res://tests/support/field_pcm_game.gd").new() if offline else Game.instantiate()
	root.add_child(g);await process_frame
	await launch_row(0);assert(g.current_id=="m01")
	AudioServer.add_bus();var n=AudioServer.bus_count-1;AudioServer.set_bus_name(n,"drill capture");AudioServer.set_bus_send(n,g.MACHINE_BUS)
	for cue in g._drill_loop_slots:
		for s in g._drill_loop_slots[cue]:s.voice.bus="drill capture"
	tap(0);tap(n)
	var buffers=[PackedVector2Array(),PackedVector2Array()];var was=false;var started=-1;var stopped=-1
	var rate=AudioServer.get_mix_rate();var startticks=g.sim.elapsed_ticks;cell(Vector2i(4,4),KEY_1)
	var wall_start:=Time.get_ticks_msec()
	while buffers[0].size()<int(35*rate) and Time.get_ticks_msec()-wall_start<42000:
		await process_frame
		for i in taps.size():buffers[i].append_array(taps[i].get_buffer(taps[i].get_frames_available()))
		var on=false
		for cue in g._drill_loop_slots:
			for s in g._drill_loop_slots[cue]:on=on or s.voice.playing
		if on!=was:print("DRILL ",on," sample=",buffers[0].size()," tick=",g.sim.elapsed_ticks," kind=",g.sim.cells[Vector2i(4,4)])
		if on and started<0:started=buffers[0].size()
		if was and not on:stopped=buffers[0].size()
		was=on
		if stopped>0 and buffers[0].size()>stopped+int(2.5*rate):break
	if started<0 or stopped<=started or not g.sim.revealed.has(g.sim.base):
		push_error("No complete live wall contact and release in the audio capture");quit(1);return
	if offline:assert(not g._ambient.playing and not g._score_started)
	for buf:PackedVector2Array in buffers:
		var audible:=false
		for v:Vector2 in buf:
			if absf(v.x)>.0001 or absf(v.y)>.0001:audible=true;break
		if not audible:
			push_error("Silent audio capture");quit(1);return
	for i in 2:save(buffers[i],"master" if i==0 else "motor")
	print("M01_DRILL_CAPTURE_OK ",rate," ",started," ",stopped," samples=",buffers[0].size()," starttick=",startticks);await finish_capture(n)
