extends "res://tests/m12_live_fleet_mix_pcm.gd"
# Keep the existing volumes/output paths. A unity pair splits the SFX bus
# into the actual warning and everything else so the two can be compared.
const SOURCE:=Vector2i(8,12)
const LANDING:=Vector2i(7,13)
func go():
	root.size=Vector2i(1280,720)
	var args:=OS.get_cmdline_user_args();var mode:String=args[0];var outdir:String=args[-1]
	assert(mode in ["full","machines_off","mute","far","default","controls"])
	g=Game.instantiate() if mode=="default" else preload("res://tests/support/field_pcm_game.gd").new()
	root.add_child(g);await process_frame;g.set_process(false)
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;var t0:int=s.elapsed_ticks;var focus_capable:bool="_warning_work_db" in g
	assert(mode!="controls" or focus_capable)
	assert(g.current_id=="m09" and t0==3 and s.workers.size()==3 and s.queued.size()==3 and g.speed==1. and not g.paused)
	g.world.focus_cell(Vector2i(2,2) if mode=="far" else Vector2i(7,12),8.,-.7);g.world.render(s,0.)
	g._apply_graphics({"sound_volume":0 if mode=="mute" else 75,"machine_volume":0 if mode=="machines_off" else 100,"music_volume":0})
	assert(not g._ambient.playing and not g._score_started)
	var old_count:=AudioServer.bus_count
	var before:=AudioServer.get_bus_index(g.MACHINE_BUS);var original_send:=AudioServer.get_bus_send(before)
	assert(original_send==g.SFX_BUS)
	AudioServer.add_bus(before);var rest:=before;AudioServer.set_bus_name(rest,"QA other SFX");AudioServer.set_bus_send(rest,original_send)
	AudioServer.set_bus_send(AudioServer.get_bus_index(g.MACHINE_BUS),"QA other SFX")
	for v in g.find_children("*","",true,false):
		if (v is AudioStreamPlayer or v is AudioStreamPlayer2D or v is AudioStreamPlayer3D) and v!=g._rock_warning and v.bus==g.SFX_BUS:v.bus="QA other SFX"
	tap(0);tap(rest);var names:=["master","other"]
	stem("warning",[g._rock_warning],names);stem("impact",g._excavation_voices,names)
	var drills:Array=[]
	for family in g._drill_loop_slots:
		for slot in g._drill_loop_slots[family]:drills.append(slot.voice)
	stem("drill",drills,names);stem("foot",g._step_voices,names)
	var buffers:Array[PackedVector2Array]=[];for k in names.size():buffers.append(PackedVector2Array())
	var events:Array=[];var trace:Array=[];var rate:=roundi(AudioServer.get_mix_rate())
	var warn:=func(p):
		events.append(["warning",p.x,p.y,g.sim.elapsed_ticks,buffers[0].size()])
		if mode=="controls":print("RUNTIME WARNING STATE ",g.sim.elapsed_ticks," weight=",g._world_audio_weight(Vector3(p.x,.5,p.y))," muted=",g._sound_muted," paused=",g.paused," menus=",[g.pause_menu.visible,g.graphics_menu.visible,g._quit_dialog.visible,g._evacuation_dialog.visible,g._name_dialog.visible]," pos=",g.world.cam.global_position," voice=",g._rock_warning.playing," cell=",g._rock_warning_cell)
	var hit:=func(p):events.append(["impact",p.x,p.y,g.sim.elapsed_ticks,buffers[0].size()])
	s.rockfall_warning_started.connect(warn);s.visible_landslide_impact.connect(hit)
	await create_timer(.35).timeout
	AudioServer.lock()
	for effect in taps:effect.clear_buffer()
	AudioServer.unlock()
	var begin:=Time.get_ticks_msec();var last:=-100;var inspected:=false;g.set_process(true)
	while buffers[0].size()<roundi(rate*14.) and Time.get_ticks_msec()-begin<36000:
		await process_frame
		var common:=taps[0].get_frames_available()
		for effect in taps:common=mini(common,effect.get_frames_available())
		if common>0:
			for j in taps.size():buffers[j].append_array(taps[j].get_buffer(common))
		if s.elapsed_ticks-last>=2:
			var drillers:Array=[]
			for family in g._drill_loop_slots:
				for slot in g._drill_loop_slots[family]:
					if slot.worker>=0 and slot.voice.playing and slot.level>.003:drillers.append(slot.worker)
			trace.append([s.elapsed_ticks,buffers[0].size(),drillers,g.hud._rockfall_warning.is_visible_in_tree(),g._warning_work_db if focus_capable else 0.]);last=s.elapsed_ticks
		if mode=="controls" and s.elapsed_ticks>160 and not inspected and g._warning_work_db < -4.:
			var bus:=AudioServer.get_bus_index(g.MACHINE_BUS);var frozen:int=s.elapsed_ticks
			key(KEY_SPACE);g._process(0.);assert(g.paused and not g._rock_warning.playing and g._warning_work_db==0. and is_zero_approx(AudioServer.get_bus_volume_db(bus)))
			await process_frame;assert(s.elapsed_ticks==frozen);key(KEY_F10);await process_frame
			var ui=g.graphics_menu;assert(ui.visible and ui._edge_pan.button_pressed)
			# Lock the acoustic comparison camera using the real edge-pan preference.
			input_click(ui._edge_pan.get_global_rect().get_center());assert(not ui._edge_pan.button_pressed)
			var slider:HSlider=ui._machine_volume;var rect:=slider.get_global_rect()
			input_click(Vector2(rect.position.x+rect.size.x*.25,rect.get_center().y))
			var chosen:=int(slider.value);assert(chosen>=20 and chosen<=30,str(chosen))
			input_click(ui._apply.get_global_rect().get_center());await process_frame;var cfg:=ConfigFile.new();assert(cfg.load("user://graphics.cfg")==OK and cfg.get_value("graphics","machine_volume")==chosen)
			var setting:=linear_to_db(chosen/100.);assert(not g.world.edge_pan_enabled and is_equal_approx(AudioServer.get_bus_volume_db(bus),setting))
			input_click(ui._back.get_global_rect().get_center());await process_frame;assert(not ui.visible and g.paused and s.elapsed_ticks==frozen)
			var hover:=InputEventMouseMotion.new();hover.position=root.get_visible_rect().get_center();root.push_input(hover,true)
			g.world.focus_cell(Vector2i(7,12),8.,-.7);g.world.render(s,0.)
			key(KEY_SPACE);assert(not g.paused and not g._rock_warning.playing)
			print("M09_PCM_REAL_MIX_CONTROLS slider=",chosen," original_bus_db=",setting," freeze_tick=",frozen)
			inspected=true
	g.set_process(false);s.rockfall_warning_started.disconnect(warn);s.visible_landslide_impact.disconnect(hit)
	var t1:int=s.elapsed_ticks;assert(t1-t0>305 and t1-t0<385)
	assert(s.rubble_depth.get(LANDING,0)==3 and s.collapse_sources[SOURCE].bursts==0 and not s.finished and not s.failed and not g._score_started)
	var warnings:Array=events.filter(func(e):return e[0]=="warning" and Vector2i(e[1],e[2])==SOURCE)
	var hits:Array=events.filter(func(e):return e[0]=="impact" and Vector2i(e[1],e[2])==LANDING)
	assert(warnings.size()==3 and hits.size()==3 and events.size()==6 and trace.any(func(r):return r[3]),str(events))
	assert(inspected==(mode=="controls") and (not focus_capable or g._warning_work_db==0.))
	if focus_capable and mode in ["full","controls"]:assert(trace.any(func(r):return r[4]<-5.8))
	if mode in ["far","mute","default"]:assert(not trace.any(func(r):return r[4]<-.001))
	var peaks:Dictionary={}
	for j in names.size():
		var buf:=buffers[j];assert(taps[j].get_discarded_frames()==0 and buf.size()==buffers[0].size())
		var peak:=0.;for value in buf:peak=maxf(peak,maxf(absf(value.x),absf(value.y)))
		peaks[names[j]]=peak;save(buf,names[j])
	assert(peaks.master<.999 and (peaks.master==0. if mode in ["mute","default"] else peaks.master>.0002),str(peaks))
	if mode in ["full","machines_off"]:assert(peaks.warning>.001 and peaks.impact>.001,str(peaks))
	if mode=="full":assert(peaks.drill>.001 and peaks.foot>.001 and trace.any(func(r):return r[2].size()>=2),str(peaks))
	var summary:={"mode":mode,"rate":rate,"frames":buffers[0].size(),"start_tick":t0,"end_tick":t1,"warnings":warnings,"impacts":hits,"peaks":peaks,"trace":trace,"field_bus_gain":db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(g.SFX_BUS)))}
	var report:=FileAccess.open(outdir+"/mix.json",FileAccess.WRITE);assert(report!=null);report.store_string(JSON.stringify(summary));report.close()
	print("M09_PCM_WARNINGS_OK ",mode," frames=",buffers[0].size()," peaks=",peaks," warnings=",warnings," impacts=",hits)
	g._sound_muted=true;g._sync_mine_foley(0.);await create_timer(.25).timeout;g.free()
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	AudioServer.set_bus_send(AudioServer.get_bus_index(&"Mine Machines"),original_send)
	while AudioServer.bus_count>old_count+1:AudioServer.remove_bus(AudioServer.bus_count-1)
	AudioServer.remove_bus(rest);taps.clear();await process_frame;quit()
