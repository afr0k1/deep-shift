extends "support/screen_player.gd"
var cap:=AudioEffectCapture.new()
func go():
	var args:=OS.get_cmdline_user_args()
	root.size=Vector2i(640,400);g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(0)
	await process_frame
	var fast:Button
	for b in g.hud._flight_buttons:
		if b.text=="+":fast=b
	assert(fast and fast.is_visible_in_tree())
	for n in 3:input_click(fast.get_global_rect().get_center());await process_frame
	assert(g.speed==2.);print("SCORE speed=",g.speed," one stream=",g._ambient.stream," play=",position())
	# Observation only: one transparent, unity-gain branch still sent to the same master.
	var original_bus:StringName=g._ambient.bus
	AudioServer.add_bus();var monitor:=AudioServer.bus_count-1;AudioServer.set_bus_name(monitor,"Score capture")
	AudioServer.set_bus_send(monitor,original_bus);g._ambient.bus=&"Score capture"
	cap.buffer_length=3.;AudioServer.add_bus_effect(monitor,cap)
	await real_seconds(4.);cap.clear_buffer();await real_seconds(1.3)
	var before:=position();write_wav("before")
	key(KEY_SPACE);await process_frame;await process_frame
	var stopped:=position();await real_seconds(.65)
	print("PAUSE original=",before," pause=",stopped," later=",position()," paused=",g._ambient.stream_paused)
	key(KEY_F5);await process_frame
	var slot:Dictionary=g.MissionSave.read_slot()
	var saved:float=slot.get("score_sec",-1.)
	print("SAVED score=",saved," sim/basepace=",g.sim.elapsed_active_seconds()/g.BASE_GAME_PACE)
	key(KEY_ESCAPE);await process_frame;await process_frame
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame;assert(g.menu.visible)
	var resume_at:=Time.get_ticks_msec()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;await process_frame
	var restored:=position();var runtime_after_click:float=(Time.get_ticks_msec()-resume_at)*.001
	if "fixed" in args:assert(is_equal_approx(g._music_resume_sec,saved))
	cap.clear_buffer()
	print("RESTORE target=",stopped," actual=",restored," jump=",restored-stopped," speed=",g.speed)
	await real_seconds(1.0);write_wav("after")
	g._ambient.bus=original_bus;AudioServer.remove_bus(monitor)
	if "fixed" in args:
		assert(saved>=0.0 and absf(saved-before)<2. and restored>=saved-.12 and restored<=saved+runtime_after_click+.25)
		assert(g._ambient.stream.get_length()==g.MissionSave.SCORE_CYCLE_SEC)
		await check_mute_and_new()
	g.queue_free();await process_frame;await process_frame;print("SCORE_CAPTURE_FINISHED");quit()
func real_seconds(sec:float):
	var deadline:=Time.get_ticks_msec()+int(sec*1000)
	while Time.get_ticks_msec()<deadline:await process_frame
func position()->float:return g._ambient.get_playback_position()
func write_wav(name:String):
	var frames:=mini(cap.get_frames_available(),AudioServer.get_mix_rate())
	if frames<1:print("NO_CAPTURE");return
	var pcm:=cap.get_buffer(frames);var d:=PackedByteArray();d.resize(frames*4)
	var energy:=0.
	for i in frames:
		energy+=pcm[i].length_squared()
		d.encode_s16(i*4,roundi(clampf(pcm[i].x,-1.,1.)*32767));d.encode_s16(i*4+2,roundi(clampf(pcm[i].y,-1.,1.)*32767))
	var a:=AudioStreamWAV.new();a.format=AudioStreamWAV.FORMAT_16_BITS;a.stereo=true;a.mix_rate=AudioServer.get_mix_rate();a.data=d;a.save_to_wav(OS.get_cmdline_user_args()[-1]+"/"+name+".wav");cap.clear_buffer();print("PCM ",name," frames=",frames," rms=",sqrt(energy/(2.*frames)))

func music_change(mute:bool):
	key(KEY_F10);await process_frame;await process_frame;assert(g.graphics_menu.visible)
	var sl:HSlider=g.graphics_menu._music_volume
	var rc:=sl.get_global_rect();input_click(Vector2(rc.position.x+1. if mute else rc.end.x-1.,rc.get_center().y))
	input_click(g.graphics_menu._apply.get_global_rect().get_center());await process_frame
	assert((g.graphics.snapshot().music_volume==0)==mute)
	input_click(g.graphics_menu._back.get_global_rect().get_center());await process_frame;await process_frame
	assert(not g.graphics_menu.visible)

func check_mute_and_new():
	await music_change(true)
	var frozen:float=g._score_position();await real_seconds(.8);key(KEY_F5);await process_frame
	assert(not g._ambient.playing and g.MissionSave.read_slot().score_sec==frozen)
	var unmute_at:=Time.get_ticks_msec()
	await music_change(false);var revived:=position();assert(revived>=frozen-.12 and revived<=frozen+(Time.get_ticks_msec()-unmute_at)*.001+.25)
	print("MUTE preserved=",frozen," unmute=",revived)
	key(KEY_ESCAPE);await process_frame
	for b in g.pause_menu._buttons:
		if b.text=="Главное меню":input_click(b.get_global_rect().get_center());break
	await process_frame;var new_at:=Time.get_ticks_msec();await launch_row(1);await process_frame
	print("NEW_SCORE mission=",g.current_id," cursor=",position());assert(g.current_id=="m02" and is_zero_approx(g._music_resume_sec) and position()<=(Time.get_ticks_msec()-new_at)*.001+.25)
