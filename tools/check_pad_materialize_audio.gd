extends SceneTree
# Drive a stock M02 site through real orders. Inspect only the completion voice.
const Game=preload("res://game/main.tscn")
const SITE=Vector2i(1,3)
const ROAD=Vector2i(1,4)
var game
var completed:Array[Vector2i]=[]
func _initialize()->void:call_deferred("_test")
func act(mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(c)
func work_until(check:Callable,n:int)->bool:
	for i in n:
		if check.call():return true
		game.sim.advance(.05)
		if i%6==0:game._update_fog()
	return check.call()
func _test()->void:
	assert(DisplayServer.get_name()!="headless")
	root.size=Vector2i(800,480)
	game=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false);game.completed=["m01"];game.menu.mission_selected.emit("m02")
	game._apply_graphics({"music_volume":0,"sound_volume":75})
	game.world.render(game.sim,.05)
	var center:=Vector3(1,.2,3.5)
	game.world.cam.position=center+Vector3(1.7,4.2,3.1);game.world.cam.look_at(center)
	await physics_frame
	# No rasterization needed after camera and viewport initialise; real 2D
	# listener, audio driver, voices and mix thread keep running.
	RenderingServer.render_loop_enabled=false
	var pad:AudioStreamWAV=game._sound_bank.get_stream("teleport_pad_materialize")
	var ordinary:AudioStreamWAV=game._sound_bank.get_stream("construction_complete")
	assert(pad!=null and pad!=ordinary and absf(pad.get_length()-.84)<.001 and pad.loop_mode==AudioStreamWAV.LOOP_DISABLED)
	game.sim.construction_audio_event.connect(func(cue,cell):if cue=="construction_complete":completed.append(cell))
	act("upgrade",game.sim.base);act("road",ROAD)
	assert(work_until(func():return game.sim.roads.get(ROAD,false),1600))
	assert(completed==[ROAD] and game._construction_voices.any(func(v):return v.playing and v.stream==ordinary))
	assert(not game._construction_voices.any(func(v):return v.stream==pad))
	act("teleport_pad",SITE)
	assert(work_until(func():return game.sim.construction_sites.get(SITE,{}).get("delivered",-1)==7,4200))
	for v in game._construction_voices:v.stop()
	await physics_frame
	assert(work_until(func():return game.sim.structures.get(SITE,{}).get("kind","")=="teleport_pad",1100))
	assert(completed==[ROAD,SITE])
	var voices:Array=game._construction_voices.filter(func(v):return v.playing and v.stream==pad)
	assert(voices.size()==1)
	assert(not game._construction_voices.any(func(v):return v.playing and v.stream==ordinary))
	var bus:=AudioServer.bus_count
	AudioServer.add_bus();AudioServer.set_bus_name(bus,"CheckPadOnly")
	var cap:=AudioEffectCapture.new();cap.buffer_length=3.
	AudioServer.add_bus_effect(bus,cap)
	# Put only the real voice, not another playback of its sample, on the meter.
	voices[0].bus="CheckPadOnly"
	var peak:=0.;var count:=0;var nonzero:=0;var limit:=Time.get_ticks_msec()+2400
	while Time.get_ticks_msec()<limit:
		await physics_frame
		var n:=cap.get_frames_available()
		if n<=0:continue
		for f in cap.get_buffer(n):
			var amp:=maxf(absf(f.x),absf(f.y));peak=maxf(peak,amp);count+=1
			if amp>.00005:nonzero+=1
		if nonzero>100 and not voices[0].playing:break
	print("PAD_CAPTURE: peak=",peak," audible_frames=",nonzero," captured=",count)
	assert(peak>.0005 and peak<.5 and nonzero>100 and cap.get_discarded_frames()==0)
	game.hud.save_requested.emit();game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.structures.get(SITE,{}).get("kind","")=="teleport_pad" and completed==[ROAD,SITE])
	assert(not game._construction_voices.any(func(v):return v.playing))
	print("PAD_MATERIALIZATION_SOUND_OK: real M02 road retained ordinary completion; one pad voice, no generic double, no replay after Continue")
	quit()
