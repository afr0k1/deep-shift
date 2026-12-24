extends SceneTree
# Ordinary M01 soft rock (not an M02 survey seam): native mixed stereo.
const Game:=preload("res://game/main.tscn")
const CUE:="drill_contact_loop"
const TARGET:=Vector2i(4,4)
const CENTER:=Vector3(4,.42,4)
var game
var capture:AudioEffectCapture
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	assert(DisplayServer.get_name()!="headless")
	game=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false);game.menu.mission_selected.emit("m01")
	game._apply_graphics({"music_volume":0,"sound_volume":75})
	AudioServer.add_bus()
	var bus:=AudioServer.get_bus_count()-1
	AudioServer.set_bus_name(bus,"Drill QA")
	AudioServer.set_bus_send(bus,game.MACHINE_BUS)
	capture=AudioEffectCapture.new();capture.buffer_length=30.
	AudioServer.add_bus_effect(bus,capture)
	for slot in game._drill_loop_slots[CUE]:slot.voice.bus=&"Drill QA"
	aim(CENTER,Vector3(1.,6.,3.8))
	act()
	var id:=-1
	for _frame in 270:
		game.sim.advance(.05);game._update_fog()
		game._sync_mine_foley(.05)
		for index in game._drill_contacts:
			if game._drill_contacts[index].target==TARGET:
				id=index
		if id>=0:break
	assert(id>=0 and game.sim.workers[id].state=="digging")
	var start: float=game.sim.workers[id].progress
	settle()
	var voice:AudioStreamPlayer2D=find_slot(id).voice
	var near_level:float=game._machine_levels[CUE]
	assert(near_level>.68 and voice.playing)
	var near:Dictionary=await probe()
	aim(CENTER,Vector3(0,32,18))
	settle()
	var far_level:float=game._machine_levels[CUE]
	assert(far_level<near_level*.45 and voice.playing and find_slot(id).voice==voice)
	var distant:Dictionary=await probe()
	assert(distant.rms<near.rms*.58,"%s -> %s" % [near,distant])
	# Switch the actual selected miner to the from-eye view. Its own drill
	# remains centered, even when the target center is outside the frustum.
	game._process(0.)
	game.world.miner_pressed.emit(id)
	game._view_action("eye")
	assert(game.world.view_mode=="eye" and game.world.camera_worker==id)
	var real_transform:Transform3D=game.world.cam.global_transform
	aim(CENTER+Vector3(0,0,50),Vector3(1.,6.,3.8))
	assert(not game.world.cam.is_position_in_frustum(CENTER))
	settle()
	var from_eye:Dictionary=await probe()
	assert(voice.playing and find_slot(id).voice==voice and absf(voice.position.x-root.get_visible_rect().get_center().x)<1.)
	assert(from_eye.rms>near.rms*.7 and from_eye.stereo_delta<.018,str(from_eye))
	assert(game.sim.workers[id].progress==start and game._drill_release_voices.all(func(v):return not v.playing))
	# Switch views without restarting physical contact; then cancel once
	# through the ordinary world click in top view and hear a separate tail.
	game.world.cam.global_transform=real_transform
	game._view_action("top");aim(CENTER,Vector3(1.,6.,3.8))
	settle()
	assert(find_slot(id).voice==voice and game._drill_release_voices.all(func(v):return not v.playing))
	act()
	game.sim.advance(.05);game._update_fog();game._sync_mine_foley(.05)
	assert(game._drill_release_voices.filter(func(v):return v.playing).size()==1)
	assert(game.sim.cells[TARGET]=="wall")
	print("DRILL_LISTENER_AUDIO_OK gain ",near_level," -> ",far_level,", rms ",near.rms," -> ",distant.rms,", eye ",from_eye,", exact on-contact release")
	quit(0)

func settle()->void:
	for _frame in 16:game._sync_mine_foley(.05)
func act()->void:
	game.hud.select_mode("dig");game.world.tile_pressed.emit(TARGET)
func aim(center:Vector3,offset:Vector3)->void:
	game.world.cam.position=center+offset;game.world.cam.look_at(center)
func find_slot(id:int)->Dictionary:
	for slot in game._drill_loop_slots[CUE]:
		if slot.worker==id:return slot
	return {}
func probe()->Dictionary:
	await create_timer(.30).timeout
	capture.clear_buffer()
	var dropped:=capture.get_discarded_frames()
	await create_timer(1.25).timeout
	assert(capture.get_discarded_frames()==dropped)
	var frames:=capture.get_buffer(capture.get_frames_available())
	assert(frames.size()>2000)
	var l:=0.;var r:=0.;var peak:=0.
	for frame in frames:
		l+=frame.x*frame.x;r+=frame.y*frame.y
		peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
	assert(peak>.001 and peak<.5)
	return {"rms":sqrt((l+r)*.5/frames.size()),"stereo_delta":absf(l-r)/maxf(l+r,.0001),"peak":peak}
