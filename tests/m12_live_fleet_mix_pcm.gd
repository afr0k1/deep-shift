extends "res://tests/m01_live_drill_capture.gd"
# Passive unity-gain taps on the game's normal sends, no recording, sound design
# or mixer-level change in the retail runtime. Each run resumes the same native F5.
const SECONDS:=17.
func go():
	root.size=Vector2i(1280,720)
	var args:=OS.get_cmdline_user_args();var mode:String=args[0];var outdir:String=args[-1]
	assert(mode in ["full","quarter","machines_off","mute","default","far"])
	g=Game.instantiate() if mode=="default" else preload("res://tests/support/field_pcm_game.gd").new()
	root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;assert(g.current_id=="m12" and s.rescued==4 and s.active_worker_count()==7 and s.crystals==2 and s.delivered_crystals==6 and g.speed==1. and not g.paused)
	assert(s.workers.filter(func(w):return w.vehicle=="small_truck" and w.state=="collecting").size()==2 and s.workers.filter(func(w):return w.vehicle.is_empty() and w.state in ["moving","digging"]).size()==2)
	g.world.focus_cell(Vector2i(3,8) if mode=="far" else Vector2i(21,9),8.,-.7);g.world.render(s,0.)
	g._apply_graphics({"sound_volume":0 if mode=="mute" else 75,"machine_volume":0 if mode=="machines_off" else (25 if mode=="quarter" else 100),"music_volume":0})
	assert(not g._ambient.playing and not g._score_started)
	var old_count:=AudioServer.bus_count
	var id:=AudioServer.get_bus_index(g.MACHINE_BUS);var original_send:=AudioServer.get_bus_send(id)
	AudioServer.add_bus(id);AudioServer.set_bus_name(id,"QA machine post");AudioServer.set_bus_send(id,original_send)
	AudioServer.set_bus_send(AudioServer.get_bus_index(g.MACHINE_BUS),"QA machine post")
	var names:=["master","machine_post"];tap(0);tap(id)
	for index in g._engine_loop_slots.engine_light_loop.size():
		var v:AudioStreamPlayer2D=g._engine_loop_slots.engine_light_loop[index].voice
		stem("engine"+str(index),[v],names)
	var drills:Array=[]
	for family in g._drill_loop_slots:
		for slot in g._drill_loop_slots[family]:drills.append(slot.voice)
	stem("drill",drills,names);stem("foot",g._step_voices,names);stem("freight",g._resource_voices,names)
	var buffers:Array[PackedVector2Array]=[];for k in names.size():buffers.append(PackedVector2Array())
	var events:Array=[];var trace:Array=[];var receipts:Array=[];var actors:Dictionary={};var rate:=roundi(AudioServer.get_mix_rate());var t0:int=s.elapsed_ticks
	var cue_log:=func(c,p):events.append([str(c),p.x,p.y,g.sim.elapsed_ticks,buffers[0].size()])
	var dump_log:=func(i,units,_when):receipts.append([i,units.duplicate(),g.sim.elapsed_ticks,buffers[0].size()])
	s.resource_handled.connect(cue_log);s.truck_unloaded.connect(dump_log)
	# All taps live on the same mixer clock. Drop setup/Continue UI audio and
	# establish one block boundary before letting the game advance at 1×.
	await create_timer(.35).timeout
	AudioServer.lock()
	for effect in taps:effect.clear_buffer()
	AudioServer.unlock()
	var last:=-100;var begin:=Time.get_ticks_msec();var light:Array=g._engine_loop_slots.engine_light_loop
	g.set_process(true)
	while buffers[0].size()<roundi(rate*SECONDS) and Time.get_ticks_msec()-begin<36000:
		await process_frame
		var common:=taps[0].get_frames_available()
		for effect in taps:common=mini(common,effect.get_frames_available())
		if common>0:
			for j in taps.size():buffers[j].append_array(taps[j].get_buffer(common))
		if s.elapsed_ticks-last>=3:
			var engines:Array=[];var tools:Array=[]
			for slot in light:
				engines.append(slot.worker if slot.voice.playing and slot.level>.003 else -1)
				if engines.back()!=-1:actors[engines.back()]=true
			for family in g._drill_loop_slots:
				for slot in g._drill_loop_slots[family]:
					if slot.worker>=0 and slot.voice.playing and slot.level>.003:tools.append(slot.worker)
			trace.append([s.elapsed_ticks,buffers[0].size(),engines,tools]);last=s.elapsed_ticks
	g.set_process(false);s.resource_handled.disconnect(cue_log);s.truck_unloaded.disconnect(dump_log)
	var end_tick:int=s.elapsed_ticks
	assert(buffers[0].size()>=rate*SECONDS and end_tick-t0>=340 and end_tick-t0<470,str([end_tick,t0,buffers[0].size(),rate,receipts]))
	assert(s.delivered_crystals==8 and s.crystals==4 and receipts.size()==2 and receipts[0][0]!=receipts[1][0] and s.active_worker_count()==7 and not s.finished and not g._score_started and not g._ambient.playing,str([s.delivered_crystals,s.crystals,receipts]))
	if mode in ["full","quarter"]:
		assert(actors.size()==3 and trace.any(func(row):return row[2].count(-1)==0) and trace.any(func(row):return row[3].size()>=2),str([actors,trace.slice(0,12)]))
	var peaks:Dictionary={};var lengths:Dictionary={}
	for j in names.size():
		assert(taps[j].get_discarded_frames()==0)
		var buf:=buffers[j];lengths[names[j]]=buf.size()
		assert(buf.size()==buffers[0].size(),str(lengths))
		var peak:=0.;for value in buf:peak=maxf(peak,maxf(absf(value.x),absf(value.y)))
		peaks[names[j]]=peak
		if mode in ["full","quarter","far"] or names[j] in ["master","foot","machine_post","freight"]:save(buf,names[j])
	assert(peaks.master<.999 and (peaks.master==0. if mode in ["mute","default"] else peaks.master>.0002),str(peaks))
	if mode in ["full","quarter"]:assert(peaks.machine_post>.001 and peaks.foot>.0002 and peaks.freight>.0002 and peaks.drill>.001,str(peaks))
	if mode=="machines_off":assert(peaks.machine_post==0. and peaks.freight>.0002 and peaks.master>.0002,str(peaks))
	var summary:={"mode":mode,"rate":rate,"start_tick":t0,"end_tick":end_tick,"frames":lengths,"peaks":peaks,"events":events,"receipts":receipts,"trace":trace,"actors":actors.keys()}
	var report:=FileAccess.open(outdir+"/mix.json",FileAccess.WRITE);assert(report!=null);report.store_string(JSON.stringify(summary));report.close()
	print("M12_LIVE_MULTI_PCM_OK ",mode," rate=",rate," frames=",lengths.master," peaks=",peaks," actors=",actors.keys()," receipts=",receipts," ticks=",t0,"->",end_tick)
	g._sound_muted=true;g._sync_mine_foley(0.);await create_timer(.25).timeout;g.free()
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	AudioServer.set_bus_send(AudioServer.get_bus_index(&"Mine Machines"),original_send)
	while AudioServer.bus_count>old_count+1:AudioServer.remove_bus(AudioServer.bus_count-1)
	AudioServer.remove_bus(id);taps.clear();await process_frame;quit()
func stem(label:String,voices:Array,names:Array):
	assert(not voices.is_empty());var dest:StringName=voices[0].bus;AudioServer.add_bus();var n:=AudioServer.bus_count-1
	var title:="QA "+label;AudioServer.set_bus_name(n,title);AudioServer.set_bus_send(n,dest)
	for v in voices:assert(v.bus==dest);v.bus=title
	tap(n);names.append(label)
