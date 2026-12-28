extends "res://tests/m12_live_fleet_mix_pcm.gd"
# Transparent sends, production playback and game-owned SFX, never a new sound.
class CaptureGame:
	extends "res://tests/support/field_pcm_game.gd"
	var split:=false
	var cues:Array=[]
	func _play_mine_sound(cue:String,player:Node):
		if split and player in _creature_voices:
			player.bus=&"QA sonic pulse" if cue=="sonic_pulse" else &"QA other SFX"
			cues.append([cue,sim.elapsed_ticks,player.position.x,player.volume_db])
		super._play_mine_sound(cue,player)
func go():
	root.size=Vector2i(1280,720)
	var args:=OS.get_cmdline_user_args();var mode:String=args[0];var outdir:String=args[-1]
	assert(mode in ["full","far","mute","default","no_order","machines_off"])
	g=Game.instantiate() if mode=="default" else CaptureGame.new()
	root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var start:int=s.elapsed_ticks;assert(g.current_id=="m23" and s.workers.size()==9 and g.speed==1. and not g.paused and s.slug_drains.is_empty())
	assert((s.workers[0].state=="sonic_place")==(mode!="no_order") and s.workers.filter(func(w):return w.state=="digging").size()>=2)
	g._apply_graphics({"edge_pan":false,"sound_volume":0 if mode=="mute" else 75,"machine_volume":0 if mode=="machines_off" else 100,"music_volume":0})
	g.world.focus_cell(Vector2i(29,17) if mode=="far" else Vector2i(3,6),8.,-.7);g.world.render(s,0.)
	var old_count:=AudioServer.bus_count;var rest:=AudioServer.get_bus_index(g.MACHINE_BUS);var dest:=AudioServer.get_bus_send(rest);assert(dest==g.SFX_BUS)
	AudioServer.add_bus(rest);AudioServer.set_bus_name(rest,"QA other SFX");AudioServer.set_bus_send(rest,dest)
	AudioServer.set_bus_send(AudioServer.get_bus_index(g.MACHINE_BUS),"QA other SFX")
	for v in g.find_children("*","",true,false):
		if (v is AudioStreamPlayer or v is AudioStreamPlayer2D or v is AudioStreamPlayer3D) and v.bus==g.SFX_BUS:v.bus="QA other SFX"
	AudioServer.add_bus();var pulse:=AudioServer.bus_count-1;AudioServer.set_bus_name(pulse,"QA sonic pulse");AudioServer.set_bus_send(pulse,dest)
	if mode!="default":g.split=true
	tap(0);tap(rest);tap(pulse);var names:=["master","other","pulse"]
	var drills:Array=[]
	for family in g._drill_loop_slots:
		for slot in g._drill_loop_slots[family]:drills.append(slot.voice)
	stem("drill",drills,names);stem("foot",g._step_voices,names)
	var buffers:Array[PackedVector2Array]=[];for k in names.size():buffers.append(PackedVector2Array())
	var events:Array=[];var trace:Array=[];var rate:=roundi(AudioServer.get_mix_rate())
	var pop:=func(p):events.append(["pulse",g.sim.elapsed_ticks,buffers[0].size(),p.x,p.y])
	var recoil:=func(p):events.append(["retreat",g.sim.elapsed_ticks,buffers[0].size(),p.x,p.y])
	s.sonic_repellent_activated.connect(pop);s.sonic_slug_retreated.connect(recoil)
	await create_timer(.35).timeout
	AudioServer.lock()
	for effect in taps:effect.clear_buffer()
	AudioServer.unlock()
	var begin:=Time.get_ticks_msec();var last:=-100;g.set_process(true)
	while buffers[0].size()<roundi(rate*4.) and Time.get_ticks_msec()-begin<13500:
		await process_frame
		var common:=taps[0].get_frames_available()
		for effect in taps:common=mini(common,effect.get_frames_available())
		if common>0:
			for j in taps.size():buffers[j].append_array(taps[j].get_buffer(common))
		if s.elapsed_ticks!=last:
			var drilling:Array=[]
			for fam in g._drill_loop_slots:
				for slot in g._drill_loop_slots[fam]:
					if slot.worker>=0 and slot.voice.playing and slot.level>.003:drilling.append(slot.worker)
			trace.append([s.elapsed_ticks,buffers[0].size(),drilling,s.workers.filter(func(w):return w.state=="hauling").size()]);last=s.elapsed_ticks
	g.set_process(false);s.sonic_repellent_activated.disconnect(pop);s.sonic_slug_retreated.disconnect(recoil)
	var peaks:Dictionary={};var t1:int=s.elapsed_ticks;assert(t1-start>72 and t1-start<125 and buffers[0].size()>=rate*4. and not g._score_started and not g._ambient.playing)
	for j in names.size():
		var buf:=buffers[j];assert(buf.size()==buffers[0].size() and taps[j].get_discarded_frames()==0)
		var peak:=0.;for value in buf:peak=maxf(peak,maxf(absf(value.x),absf(value.y)))
		peaks[names[j]]=peak;save(buf,names[j])
	var cues:Array=[] if mode=="default" else g.cues
	var summary:={"mode":mode,"rate":rate,"frames":buffers[0].size(),"start_tick":start,"end_tick":t1,"events":events,"peaks":peaks,"trace":trace,"field_bus_gain":db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(g.SFX_BUS))),"cues":cues,"disruptions":s.slug_drains.size()}
	var report:=FileAccess.open(outdir+"/mix.json",FileAccess.WRITE);assert(report!=null);report.store_string(JSON.stringify(summary));report.close()
	print("M23_FIELD_PULSE_PCM ",mode," ticks ",[start,t1]," frames ",buffers[0].size()," peaks ",peaks," events ",events," drains ",s.slug_drains.keys()," cues ",cues)
	if mode=="no_order":assert(events.is_empty() and not s.slug_drains.is_empty())
	else:assert(events.filter(func(e):return e[0]=="pulse").size()==1 and events.any(func(e):return e[0]=="retreat") and s.slug_drains.is_empty())
	assert(peaks.master<.999 and (peaks.master==0. if mode in ["default","mute"] else true))
	if mode in ["full","machines_off"]:assert(peaks.pulse>.001)
	if mode in ["no_order","default","mute","far"]:assert(peaks.pulse==0.)
	if mode=="full":assert(trace.any(func(r):return r[2].size()>=2) and peaks.drill>.0001 and peaks.foot>.0001)
	g._sound_muted=true;g._sync_mine_foley(0.);await create_timer(.25).timeout;g.free()
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	AudioServer.set_bus_send(AudioServer.get_bus_index(&"Mine Machines"),dest)
	while AudioServer.bus_count>old_count+1:AudioServer.remove_bus(AudioServer.bus_count-1)
	AudioServer.remove_bus(rest);taps.clear();await process_frame;quit()
