extends "res://tests/m01_live_drill_capture.gd"
# Requires an actual field-bin save from m24_dozer_field_bins_frontend_test
# "collect" (pending dump) or "drop" (just completed). Records game audio
# samples from the normal intact SFX buses at 1x. No music, renderer or mic.
func go():
	root.size=Vector2i(1280,720)
	var args:=OS.get_cmdline_user_args()
	var replay:bool="after" in args;var muted:bool="mute" in args;var ordinary:bool="default" in args
	g=Game.instantiate() if ordinary else preload("res://tests/support/field_pcm_game.gd").new()
	root.add_child(g);await process_frame
	assert(not ordinary or DisplayServer.get_name()=="headless" and not g._field_audio_output_enabled())
	g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;var i:int=s.workers.find_custom(func(k):return k.vehicle=="loader_dozer")
	assert(g.current_id=="m24" and i>=0 and g.speed==1.0 and not g.paused);var w:Dictionary=s.workers[i]
	var p:Vector2i=w.cell if replay else w.target
	assert(w.state==("idle" if replay else "truck_field_unload"))
	assert(w.cargo_units==([] if replay else ["crystal","ore"]) and (not replay or s.piles[p].return_crystal==1))
	g.world.focus_cell(p,8.,-.7);g.world.render(s,0.)
	g._apply_graphics({"sound_volume":0 if muted else 75,"machine_volume":100,"music_volume":0})
	AudioServer.add_bus();var n:=AudioServer.bus_count-1;AudioServer.set_bus_name(n,"Field freight capture");AudioServer.set_bus_send(n,g.SFX_BUS)
	for v in g._resource_voices:v.bus="Field freight capture"
	tap(0);tap(n)
	var buffers:=[PackedVector2Array(),PackedVector2Array()];var triggers:Array=[]
	var t0:int=s.elapsed_ticks;var bank:=[s.ore,s.crystals,s.delivered_crystals]
	var log_event:=func(c,cell):if cell==p:triggers.append([c,cell,buffers[0].size(),s.elapsed_ticks])
	s.resource_handled.connect(log_event)
	var rate:=int(AudioServer.get_mix_rate());g.set_process(true)
	var wall_start:=Time.get_ticks_msec()
	while buffers[0].size()<int(4.0*rate) and Time.get_ticks_msec()-wall_start<9000:
		await process_frame
		for j in taps.size():
			var got:=taps[j].get_frames_available()
			if got>0:buffers[j].append_array(taps[j].get_buffer(got))
	g.set_process(false);assert(buffers[0].size()>=4*rate and buffers[1].size()==buffers[0].size())
	assert(not g._ambient.playing and not g._score_started and g.speed==1. and s.elapsed_ticks>t0)
	assert(w.cargo_units.is_empty() and w.cell==p and s.piles[p]=={"ore":1,"crystal":1,"return_crystal":1} and [s.ore,s.crystals,s.delivered_crystals]==bank)
	assert(triggers.is_empty() if replay else triggers.size()==1 and triggers[0][0]=="deposit_crystal")
	var peaks:Array=[];var intervals:Array=[]
	for buf:PackedVector2Array in buffers:
		var peak:=0.;var first:=-1;var last:=-1
		for k in buf.size():
			var amp:=maxf(absf(buf[k].x),absf(buf[k].y));peak=maxf(peak,amp)
			if amp>.0002:
				if first<0:first=k
				last=k
		peaks.append(peak);intervals.append([first,last]);assert(peak<.9999)
	assert((peaks[0]==0. and peaks[1]==0.) if muted or ordinary else peaks[0]>.0002)
	assert((peaks[1]==0.) if replay or muted or ordinary else peaks[1]>.0002)
	if not replay and not muted and not ordinary:
		assert(intervals[1][0]>0 and absf(float(intervals[1][0]-triggers[0][2])/rate)<.2 and intervals[1][1]<buffers[1].size()-int(.5*rate))
		save(buffers[0],"master");save(buffers[1],"freight")
	print("M24_FREIGHT_PCM_OK replay=",replay," muted=",muted," default=",ordinary," rate=",rate," frames=",buffers[0].size()," peaks=",peaks," intervals=",intervals," triggers=",triggers," ticks=",t0,"→",s.elapsed_ticks)
	s.resource_handled.disconnect(log_event);await finish_capture(n)
