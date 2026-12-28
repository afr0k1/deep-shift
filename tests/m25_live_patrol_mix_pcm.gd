extends "res://tests/m12_live_fleet_mix_pcm.gd"
# Capture only the bank already in the game. Existing SFX volume and all
# spatial attenuation, voice arbitration, sends and limiter remain native.
class CaptureGame:
	extends "res://tests/support/field_pcm_game.gd"
	var split:=false
	var cues:Array=[]
	func _play_mine_sound(cue:String,player:Node):
		if split and player in _creature_voices:
			player.bus=&"QA freeze" if cue=="freeze_burst" else &"QA rock"
			if not _sound_muted:cues.append([cue,sim.elapsed_ticks,player.position.x,player.position.y,player.volume_db])
		super._play_mine_sound(cue,player)

const DENS:=[Vector2i(25,4),Vector2i(27,9),Vector2i(30,2),Vector2i(31,5),Vector2i(32,10)]
const FLOOR:=[Vector2i(26,6),Vector2i(28,7),Vector2i(30,8),Vector2i(32,6)]
const DURATION:=22.
func go():
	root.size=Vector2i(1280,720)
	var args:=OS.get_cmdline_user_args();var mode:String=args[0];var outdir:String=args[-1]
	assert(mode in ["full","no_alert","mute","default","machines_off"])
	g=Game.instantiate() if mode=="default" else CaptureGame.new()
	root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var start:int=s.elapsed_ticks;var delivered_before:int=s.delivered_crystals
	assert(g.current_id=="m25" and s.resource_priority.finale_cavern_patrol and s.active_worker_count()==10 and s.crystals==0 and g.speed==1. and not g.paused,str([g.current_id,s.resource_priority,s.active_worker_count(),s.crystals,s.delivered_crystals,g.speed,g.paused]))
	assert(s.monsters.filter(func(m):return m.den in DENS and m.state=="roaming").size()==5 and s.defense_alert_active==(mode!="no_alert"))
	assert(s.workers.filter(func(w):return w.vehicle=="small_truck" and w.state=="collecting" and w.vehicle_paid_crystals==2).size()==5 and s.workers.filter(func(w):return w.state=="direct_move" and w.tools.has("freezer")).size()==4)
	g._apply_graphics({"edge_pan":false,"sound_volume":0 if mode=="mute" else 75,"machine_volume":0 if mode=="machines_off" else 100,"music_volume":0})
	g.world.focus_cell(Vector2i(27,7),13.,-.7);g.world.render(s,0.)
	var old_count:=AudioServer.bus_count;var rest:=AudioServer.get_bus_index(g.MACHINE_BUS);var dest:=AudioServer.get_bus_send(rest);assert(dest==g.SFX_BUS)
	AudioServer.add_bus(rest);AudioServer.set_bus_name(rest,"QA other");AudioServer.set_bus_send(rest,dest)
	AudioServer.set_bus_send(AudioServer.get_bus_index(g.MACHINE_BUS),"QA other")
	for v in g.find_children("*","",true,false):
		if (v is AudioStreamPlayer or v is AudioStreamPlayer2D or v is AudioStreamPlayer3D) and v.bus==g.SFX_BUS:v.bus="QA other"
	tap(0);tap(rest)
	var names:Array=["master","other"]
	for label in ["freeze","rock"]:
		AudioServer.add_bus();var n:=AudioServer.bus_count-1;AudioServer.set_bus_name(n,"QA "+label);AudioServer.set_bus_send(n,dest)
		tap(n);names.append(label)
	if mode!="default":g.split=true
	# A bus's capture effect runs before its fader/mute. Measure the live
	# machine source at that point, and its actual contribution separately
	# with a transparent downstream tap in the machine-OFF control.
	tap(AudioServer.get_bus_index(g.MACHINE_BUS));names.append("machine")
	if mode=="machines_off":
		var upstream:=AudioServer.get_bus_index(g.MACHINE_BUS)
		# Insert before the sending bus, never after it (Godot sends upstream
		# to earlier buses). Existing QA bus indices already used by capture
		# effects may shift; the AudioEffectCapture references remain valid.
		AudioServer.add_bus(upstream);AudioServer.set_bus_name(upstream,"QA machine post")
		AudioServer.set_bus_send(upstream,"QA other")
		AudioServer.set_bus_send(AudioServer.get_bus_index(g.MACHINE_BUS),"QA machine post")
		tap(upstream);names.append("machine_post")
	var engines:Array=[]
	for family in g._engine_loop_slots:
		for v in g._engine_loop_slots[family]:engines.append(v.voice)
	stem("engine",engines,names);stem("foot",g._step_voices,names);stem("freight",g._resource_voices,names)
	var buffers:Array[PackedVector2Array]=[];for k in names.size():buffers.append(PackedVector2Array())
	var events:Array=[];var trace:Array=[];var actors:Dictionary={};var rate:=roundi(AudioServer.get_mix_rate())
	var freeze:=func(i,m):events.append(["freeze",s.elapsed_ticks,buffers[0].size(),i,str(s.monsters[m].den),str(s.monsters[m].cell)])
	var loss:=func(p,bank,_c):
		if not bank and p in FLOOR:events.append(["loss",s.elapsed_ticks,buffers[0].size(),str(p)])
	var handled:=func(c,p):events.append([str(c),s.elapsed_ticks,buffers[0].size(),str(p)])
	var unloaded:=func(i,u,_w):events.append(["receipt",s.elapsed_ticks,buffers[0].size(),i,u.duplicate()])
	s.defense_freeze_contact.connect(freeze);s.crystal_lost.connect(loss);s.resource_handled.connect(handled);s.truck_unloaded.connect(unloaded)
	await create_timer(.35).timeout
	AudioServer.lock()
	for effect in taps:effect.clear_buffer()
	AudioServer.unlock()
	var last:=-100;var begin:=Time.get_ticks_msec();var light:Array=g._engine_loop_slots.engine_light_loop
	g.set_process(true)
	while buffers[0].size()<roundi(rate*DURATION) and Time.get_ticks_msec()-begin<36000:
		await process_frame
		var common:=taps[0].get_frames_available()
		for effect in taps:common=mini(common,effect.get_frames_available())
		if common>0:
			for j in taps.size():buffers[j].append_array(taps[j].get_buffer(common))
		if s.elapsed_ticks!=last:
			var audible:Array=[]
			for slot in light:
				if slot.worker>=0 and slot.voice.playing and slot.level>.003:audible.append(slot.worker);actors[slot.worker]=true
			var moving:Array=[]
			for i in 5:
				if s.workers[i].state in ["collecting","hauling","direct_move"]:moving.append(i)
			trace.append([s.elapsed_ticks,buffers[0].size(),audible,moving,s.workers.filter(func(w):return w.state=="direct_move" and w.tools.has("freezer")).size()]);last=s.elapsed_ticks
	g.set_process(false)
	s.defense_freeze_contact.disconnect(freeze);s.crystal_lost.disconnect(loss);s.resource_handled.disconnect(handled);s.truck_unloaded.disconnect(unloaded)
	var end_tick:int=s.elapsed_ticks
	assert(end_tick-start>505 and end_tick-start<570 and buffers[0].size()>=rate*DURATION and not g._score_started and not g._ambient.playing,str([start,end_tick,buffers[0].size()]))
	var receipts:Array=events.filter(func(e):return e[0]=="receipt")
	var freezes:Array=events.filter(func(e):return e[0]=="freeze")
	var pickups:Array=events.filter(func(e):return e[0]=="truck_load_crystal")
	assert(receipts.size()==(4 if mode=="no_alert" else 5) and pickups.size()==receipts.size() and s.crystals==receipts.size() and s.delivered_crystals==delivered_before+receipts.size(),str(events))
	assert(freezes.is_empty() if mode=="no_alert" else freezes.size()>=4)
	var peaks:Dictionary={}
	for j in names.size():
		var buf:=buffers[j];assert(buf.size()==buffers[0].size() and taps[j].get_discarded_frames()==0)
		var peak:=0.;for value in buf:peak=maxf(peak,maxf(absf(value.x),absf(value.y)))
		peaks[names[j]]=peak
		save(buf,names[j])
	var cues:Array=[] if mode=="default" else g.cues
	var summary:={"mode":mode,"rate":rate,"frames":buffers[0].size(),"start_tick":start,"end_tick":end_tick,"events":events,"peaks":peaks,"trace":trace,"field_bus_gain":db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(g.SFX_BUS))),"cues":cues,"actors":actors.keys(),"stock":s.crystals}
	var report:=FileAccess.open(outdir+"/mix.json",FileAccess.WRITE);assert(report!=null);report.store_string(JSON.stringify(summary));report.close()
	print("M25_LIVE_PATROL_PCM ",mode," ticks ",[start,end_tick]," frames ",buffers[0].size()," peaks ",peaks," events ",events," actors ",actors.keys())
	assert(peaks.master<.999 and (peaks.master==0. if mode in ["default","mute"] else peaks.master>.0002))
	if mode in ["full","no_alert"]:assert(peaks.machine>.001 and peaks.engine>.001 and peaks.freight>.0001 and peaks.foot>.0001 and peaks.rock>.0001)
	if mode in ["full","machines_off"]:assert(peaks.freeze>.0001)
	if mode in ["no_alert","default","mute"]:assert(peaks.freeze==0.)
	if mode=="machines_off":assert(peaks.machine_post==0.)
	g._sound_muted=true;g._sync_mine_foley(0.);await create_timer(.25).timeout;g.free()
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	AudioServer.set_bus_send(AudioServer.get_bus_index(&"Mine Machines"),dest)
	if mode=="machines_off":AudioServer.remove_bus(AudioServer.get_bus_index(&"QA machine post"))
	while AudioServer.bus_count>old_count+1:AudioServer.remove_bus(AudioServer.bus_count-1)
	AudioServer.remove_bus(rest);taps.clear();await process_frame;quit()
