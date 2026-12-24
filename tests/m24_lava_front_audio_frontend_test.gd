extends "support/screen_player.gd"
# Native GUI + isolated XDG with an earned campaign.cfg; optional writable WAV destination.
var batches=[]
func go():
	root.size=Vector2i(1280,720);g=Game.instantiate();root.add_child(g);await process_frame
	await launch_row(23);assert(g.current_id=="m24");g.set_process(false)
	RenderingServer.render_loop_enabled=false # Real-time audio capture; no software-GPU stalls in the mixer.
	var cap=AudioEffectRecord.new();AudioServer.add_bus_effect(0,cap);cap.set_recording_active(true)
	assert(g.sim.has_signal("erosion_front_breached"),"actual gameplay signal must exist")
	g.sim.connect("erosion_front_breached",func(cells):batches.append(cells.duplicate()))
	var p=Vector2i(8,13);var reached=false;var played=false
	var prior=Time.get_ticks_usec()
	while g.sim.elapsed_active_seconds()<7.:
		await process_frame
		var now=Time.get_ticks_usec();g._process((now-prior)*.000001);prior=now
		if not reached and g.sim.cells[p]=="lava":
			reached=true
			if g.sim.has_signal("erosion_front_breached"):
				var wav=g._sound_bank.get_stream("lava_crust_break")
				played=g._mechanism_voices.any(func(v):return v.playing and v.stream==wav)
			print("BREAK active=",g.sim.elapsed_active_seconds()," batches=",batches," played=",played)
	cap.set_recording_active(false);var out=cap.get_recording();assert(out!=null)
	if not OS.get_cmdline_user_args().is_empty():assert(out.save_to_wav(OS.get_cmdline_user_args()[-1]+"/mix.wav")==OK)
	if g.sim.has_signal("erosion_front_breached"):assert(played and batches.size()==1 and batches[0].size()>1)
	assert(reached)
	if g.sim.has_signal("erosion_front_breached"):
		var snap=g.sim.elapsed_ticks;key(KEY_SPACE)
		for j in 8:g._process(.25)
		assert(g.sim.elapsed_ticks==snap and batches.size()==1)
		key(KEY_SPACE);key(KEY_F5);input_click(g.hud._menu.get_global_rect().get_center());await process_frame
		input_click(g.pause_menu._buttons[3].get_global_rect().get_center());await process_frame;assert(g.menu.visible)
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
		assert(g.current_id=="m24" and g.sim.elapsed_ticks==snap and batches.size()==1)
		g._process(.1);assert(batches.size()==1)
		print("PAUSE_CONTINUE_OK ",snap)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	g._show_menu();g.queue_free();await process_frame;await process_frame;await process_frame;print("M24_LIVE_AUDIO_OK");quit()
