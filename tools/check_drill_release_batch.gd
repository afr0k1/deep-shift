extends SceneTree
# Real M02 ore/crystal work orders. Native playback with the real gain bus.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const CUE:="drill_hard_loop"
var game
var capture:AudioEffectCapture
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	assert(DisplayServer.get_name()!="headless")
	capture=AudioEffectCapture.new()
	capture.buffer_length=30
	AudioServer.add_bus_effect(0,capture)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m02")
	game._apply_graphics({"music_volume":0,"sound_volume":75})
	var first:=Vector2i(3,1)
	var second:=Vector2i(4,1)
	var center:=Vector3(3.5,.40,2.0)
	focus(center,Vector3(0,5.5,3.8))
	if game.sim.auto_collect:game.hud.priority_requested.emit("toggle_auto_collect")
	game.hud.priority_requested.emit("prioritize_dig")
	assert(game.sim.revealed.has(first) and game.sim.revealed.has(second))
	act(first)
	act(second)
	assert(until(func():return active(first) and active(second),350),"Both real faces must be drilled concurrently: "+str(game.sim.workers.map(func(w):return [w.cell,w.state,w.target,w.progress])))
	var a:Dictionary=slot_for(first)
	var b:Dictionary=slot_for(second)
	var va:AudioStreamPlayer2D=a.voice
	var vb:AudioStreamPlayer2D=b.voice
	assert(va!=vb and va.playing and vb.playing and a.worker!=b.worker)
	assert(va.stream==vb.stream and va.stream==game._sound_bank.get_stream(CUE))
	# Full group gain is bounded; two independently located voices, not a
	# single sound played at their center. Let envelopes settle, not sim.
	for i in 12:game._sync_mine_foley(.05)
	var pa:Vector2=game.world.cam.unproject_position(Vector3(first.x,.42,first.y))
	var pb:Vector2=game.world.cam.unproject_position(Vector3(second.x,.42,second.y))
	assert(va.position.distance_to(pa)<2. and vb.position.distance_to(pb)<2.)
	assert(absf(va.position.x-vb.position.x)>55.,str([va.position,vb.position]))
	var two_gain:float=game._machine_levels[CUE]
	assert(float(a.level)>.12 and float(b.level)>.12 and two_gain<=.64)
	assert(absf(float(a.level)+float(b.level)-two_gain)<.001)
	isolate_drills()
	RenderingServer.render_loop_enabled=false
	await create_timer(.4).timeout
	AudioServer.add_bus()
	var bus:=AudioServer.bus_count-1
	AudioServer.set_bus_name(bus,"DrillReleaseProbe")
	AudioServer.set_bus_send(bus,game.MACHINE_BUS)
	var clean:=AudioEffectCapture.new()
	clean.buffer_length=2.0
	AudioServer.add_bus_effect(bus,clean)
	for v in game._drill_release_voices:v.bus="DrillReleaseProbe"
	await create_timer(.2).timeout
	clean.clear_buffer()
	act(first)
	act(second)
	step(1)
	var rel=game._drill_release_voices.filter(func(v):return v.playing)
	assert(rel.size()==2)
	var gain=rel.map(func(v):return v.volume_db)
	for slots in game._drill_loop_slots.values():
		for slot in slots:slot.voice.volume_db=-100.
	var res=await probe(.70)
	var samples=clean.get_buffer(clean.get_frames_available())
	var wav:=AudioStreamWAV.new()
	var bytes:=PackedByteArray()
	bytes.resize(samples.size()*4)
	var high:=0.0
	for k in samples.size():
		var pair:Vector2=samples[k]
		high=maxf(high,maxf(absf(pair.x),absf(pair.y)))
		bytes.encode_s16(k*4,roundi(clampf(pair.x,-1,1)*32767))
		bytes.encode_s16(k*4+2,roundi(clampf(pair.y,-1,1)*32767))
	wav.mix_rate=AudioServer.get_mix_rate()
	wav.format=AudioStreamWAV.FORMAT_16_BITS
	wav.stereo=true
	wav.data=bytes
	if not OS.get_environment("RR_TAIL_WAV").is_empty():
		assert(wav.save_to_wav(OS.get_environment("RR_TAIL_WAV"))==OK)
	assert(high>.001 and clean.get_discarded_frames()==0)
	print("ISOLATED_PEAK ",high)
	if not OS.get_cmdline_user_args().has("--baseline"):
		assert(is_equal_approx(rel[0].volume_db,-14.0206) and is_equal_approx(rel[1].volume_db,-14.0206))
	print("RELEASE_AB ",gain," ",res)
	assert(res.peak>.001 and res.dropped==0)
	game.queue_free()
	await process_frame
	quit(0)
func slot_for(target:Vector2i)->Dictionary:
	for slot in game._drill_loop_slots[CUE]:
		if slot.worker>=0 and slot.target==target and slot.voice.playing:return slot
	return {}
func active(target:Vector2i)->bool:
	return game._drill_contacts.values().any(func(v):return v.target==target and v.cue==CUE) and not slot_for(target).is_empty()
func act(c:Vector2i)->void:
	game.hud.select_mode("dig")
	game.world.tile_pressed.emit(c)
func focus(center:Vector3,offset:Vector3)->void:
	game.world.cam.position=center+offset
	game.world.cam.look_at(center)
	game.world.refresh_cutaway()
func step(n:int)->void:
	for i in n:
		game.sim.advance(.05)
		game._update_fog()
		game._sync_mine_foley(.05)
		game.world.render(game.sim,.05)
		game.hud.render(game.sim)
func until(f:Callable,n:int)->bool:
	for i in n:
		if f.call():return true
		step(1)
	return f.call()
# Test-only isolation removes the persistent bed from the attenuation
# comparison; gameplay keeps its normal bed and default mix untouched.
func isolate_drills()->void:
	game._cave_bed.volume_db=-100.
	game._ui_audio.stop()
	for voice in game._step_voices:voice.stop()
	for voice in game._resource_voices:voice.stop()

func probe(seconds:float)->Dictionary:
	capture.clear_buffer()
	var old:=capture.get_discarded_frames()
	await create_timer(seconds).timeout
	var frames:=capture.get_buffer(capture.get_frames_available())
	var peak:=0.
	var energy:=0.
	var diff:=0.
	var l:=0.
	var r:=0.
	for frame in frames:
		peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
		energy+=frame.length_squared()*.5
		diff+=pow(frame.x-frame.y,2.)
		l+=frame.x*frame.x
		r+=frame.y*frame.y
	return {"peak":peak,"rms":sqrt(energy/maxi(1,frames.size())),"stereo_difference":sqrt(diff/maxi(1,frames.size())),"l_rms":sqrt(l/maxi(1,frames.size())),"r_rms":sqrt(r/maxi(1,frames.size())),"sec":frames.size()/AudioServer.get_mix_rate(),"dropped":capture.get_discarded_frames()-old}
