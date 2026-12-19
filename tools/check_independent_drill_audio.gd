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
	await process_frame
	await RenderingServer.frame_post_draw
	var args:=OS.get_cmdline_user_args()
	if args.size()>0 and args[-1].ends_with(".png"):
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	isolate_drills()
	var dual:Dictionary=await probe(.75)
	assert(dual.peak>.008 and dual.peak<.95 and dual.dropped==0,str(dual))
	# Diagnostic solo: actual two independent playback voices, not a stereo
	# post-process or a synthetic test signal. Restore both before continuing.
	var gain_a:float=va.volume_db
	var gain_b:float=vb.volume_db
	vb.volume_db=-100.
	await create_timer(.14).timeout
	var left:Dictionary=await probe(.5)
	vb.volume_db=gain_b
	va.volume_db=-100.
	await create_timer(.14).timeout
	var right:Dictionary=await probe(.5)
	va.volume_db=gain_a
	assert(left.l_rms>left.r_rms*1.04 and right.r_rms>right.l_rms*1.04,str([left,right]))
	assert(va.playing and vb.playing)
	# The original physical contact must remain while moving the camera.
	focus(center,Vector3(0,31,16))
	game._sync_mine_foley(.30)
	var far_gain:float=game._machine_levels[CUE]
	assert(far_gain<two_gain*.76 and va.playing and vb.playing,str([far_gain,two_gain]))
	isolate_drills()
	var distant:Dictionary=await probe(.75)
	assert(distant.rms<dual.rms*.85 and distant.dropped==0,str([dual,distant]))
	focus(center,Vector3(0,5.5,3.8))
	for i in 12:game._sync_mine_foley(.05)
	assert(va.playing and vb.playing and slot_for(second).voice==vb)
	assert(game._drill_release_voices.all(func(v):return not v.playing))
	# Real cancellation of one wall, not modification of a synthetic worker.
	act(first)
	step(1)
	assert(not game.sim.queued.has(first) and game.sim.cells.get(first)=="ore")
	assert(game._drill_release_voices.any(func(v):return v.playing and v.stream==game._sound_bank.get_stream("drill_hard_release")))
	for i in 12:
		game._sync_mine_foley(.05)
		assert(vb.playing and slot_for(second).voice==vb)
	assert(not va.playing and slot_for(first).is_empty())
	var single_gain:float=game._machine_levels[CUE]
	assert(single_gain>.60 and single_gain<=.73)
	var remaining:Dictionary=await probe(.45)
	assert(remaining.peak>.012 and remaining.peak<.95 and remaining.dropped==0)
	game.hud.time_requested.emit("pause")
	game._sync_mine_foley(.05)
	assert(game._drill_loop_slots[CUE].all(func(slot):return not slot.voice.playing and slot.worker==-1))
	assert(game._drill_release_voices.all(func(v):return not v.playing))
	game.hud.time_requested.emit("pause")
	step(3)
	assert(active(second))
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game._drill_release_voices.all(func(v):return not v.playing))
	focus(center,Vector3(0,5.5,3.8))
	step(3)
	assert(active(second))
	game._apply_graphics({"music_volume":0,"sound_volume":0})
	assert(game._drill_loop_slots[CUE].all(func(slot):return not slot.voice.playing and slot.worker==-1))
	await create_timer(.12).timeout
	var quiet:Dictionary=await probe(.24)
	assert(quiet.peak<.00005 and quiet.dropped==0)
	print("INDEPENDENT_DRILL_AUDIO_OK positions=",pa," ",pb," two=",two_gain," far=",far_gain," single=",single_gain," dual=",dual," L=",left," R=",right," distant=",distant," survivor=",remaining," mute=",quiet)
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
