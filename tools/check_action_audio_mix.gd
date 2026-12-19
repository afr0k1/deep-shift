extends SceneTree
## Actual native UI press, construction material transactions, teleport arrival and music/SFX.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const Save:=preload("res://game/mission_save.gd")
var game
var capture:AudioEffectCapture
const SITE:=Vector2i(1,3)
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	assert(DisplayServer.get_name()!="headless")
	capture=AudioEffectCapture.new()
	capture.buffer_length=8.0
	AudioServer.add_bus_effect(0,capture)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m02")
	game._apply_graphics({"music_volume":0,"sound_volume":75})
	game.world.render(game.sim,.05)
	focus(Vector3(2,.3,3.8),Vector3(2.2,5.5,4.0))
	await process_frame
	var button:BaseButton=game.hud._tools["dig"][0]
	assert(button.is_visible_in_tree() and not button.disabled)
	game._ui_audio.stop()
	await click(button)
	assert(game._ui_audio.stream==game._sound_bank.get_stream("ui_button"))
	# Unit selection and accepted orders are distinct.
	game.world.miner_pressed.emit(0)
	assert(game._ui_audio.stream==game._sound_bank.get_stream("ui_select"))
	var actual:Array[String]=[]
	game.sim.construction_audio_event.connect(func(cue,cell):
		if cell==SITE:actual.append(cue))
	act("upgrade",game.sim.base)
	act("road",Vector2i(1,4))
	step(560)
	assert(game.sim.roads.get(Vector2i(1,4),false))
	act("teleport_pad",SITE)
	assert(game.sim.construction_sites.has(SITE))
	assert(actual.is_empty() and game._ui_audio.stream==game._sound_bank.get_stream("ui_order"))
	for i in 1800:
		step(1)
		if int(game.sim.construction_sites.get(SITE,{}).get("delivered",0))>=1:break
	assert(actual==["construction_ore"])
	assert(game._construction_voices.any(func(v):return v.playing and v.stream==game._sound_bank.get_stream("construction_ore")))
	var placement_peak:float=await probe(.26)
	assert(placement_peak>.01 and placement_peak<.55)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(actual==["construction_ore"] and not game._construction_voices.any(func(v):return v.playing))
	for i in 2200:
		step(1)
		if game.sim.structures.has(SITE):break
	assert(game.sim.structures.has(SITE) and actual.count("construction_complete")==1 and actual.count("construction_ore")==8)
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m13")
	focus(Vector3(game.sim.base.x,.3,game.sim.base.y),Vector3(2.2,5.0,3.5))
	act("dig",game.sim.base)
	assert(game.hud._reinforcement_button.visible and not game.hud._reinforcement_button.disabled)
	game.hud._reinforcement_button.pressed.emit()
	game.sim.advance(.6)
	assert(not game._teleport_voices.any(func(v):return v.playing))
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	focus(Vector3(game.sim.base.x,.3,game.sim.base.y),Vector3(2.2,5.0,3.5))
	assert(not game._teleport_voices.any(func(v):return v.playing))
	game.sim.advance(.75)
	assert(game.world._arrival_effects.size()==1)
	assert(game._teleport_voices.any(func(v):return v.playing and v.stream==game._sound_bank.get_stream("reinforcement_arrive")))
	var arrival_peak:float=await probe(.26)
	assert(arrival_peak>.008 and arrival_peak<.55)
	# Capture actual arrival, not a posed model.
	game._process(0.0)
	var pos:Vector3=game.world._arrival_effects[0].position+Vector3.UP*.3
	focus(pos,Vector3(2.3,3.6,2.2))
	await process_frame
	await RenderingServer.frame_post_draw
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and args[-1].ends_with(".png"):
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.hud.menu_requested.emit()
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	focus(Vector3(6,.3,5.8),Vector3(3.0,6.0,4.5))
	act("road",Vector2i(6,6))
	step(350)
	act("power_station",Vector2i(5,6))
	step(550)
	act("teleport_pad",Vector2i(6,5))
	step(650)
	var calls:Array[String]=[]
	game.sim.vehicle_teleported.connect(func(cue,_cell):calls.append(cue))
	act("vehicle_grinder",Vector2i(6,5))
	assert(calls.is_empty())
	step(90)
	assert(calls==["teleport_vehicle"])
	var rider:int=game.sim.workers.find_custom(func(w):return w.vehicle=="granite_grinder")
	assert(rider>=0)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(rider)
	game.world.ground_command.emit(Vector2i(10,6))
	step(320)
	assert(game.sim.can_return_vehicle(rider))
	focus(Vector3(10,.25,6),Vector3(2.7,4.5,3.0))
	game.world.vehicle_pressed.emit(rider)
	game.hud.vehicle_return_requested.emit()
	assert(calls==["teleport_vehicle","teleport_depart"])
	assert(game._teleport_voices.any(func(v):return v.playing and v.stream==game._sound_bank.get_stream("teleport_depart")))
	game._apply_graphics({"music_volume":60,"sound_volume":0})
	assert(game._ambient.playing and not game._music_muted and game._sound_muted)
	assert(not game._teleport_voices.any(func(v):return v.playing))
	var music_db:float=game._ambient.volume_db
	var music_only:float=await probe(.55)
	game._apply_graphics({"sound_volume":50})
	assert(is_equal_approx(game._ambient.volume_db,music_db))
	game._apply_graphics({"music_volume":0,"sound_volume":0})
	await create_timer(.18).timeout
	var silent:float=await probe(.3)
	assert(music_only>.00005 and silent<.00005)
	print("ACTION_AUDIO_NATIVE_OK: UI press, real 8+1 deliveries, no save replay, reinforcement, vehicle arrival/return, independent music: placement %.5f arrival %.5f music %.5f silent %.5f" % [placement_peak,arrival_peak,music_only,silent])
	Save.delete_slot()
	quit()
func act(mode:String,cell:Vector2i)->void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func step(n:int)->void:
	for i in n:
		game.sim.advance(.05)
		if i%6==0:game._update_fog()
	game._update_fog()
func focus(center:Vector3,offset:Vector3)->void:
	game.world.cam.position=center+offset
	game.world.cam.look_at(center)
	game.world.refresh_cutaway()
func click(button:BaseButton)->void:
	var point:Vector2=button.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=point
	root.push_input(motion,true)
	await process_frame
	assert(not game._ui_audio.playing,"hover alone must be silent")
	var down:=InputEventMouseButton.new()
	down.button_index=MOUSE_BUTTON_LEFT
	down.position=point
	down.pressed=true
	root.push_input(down,true)
	await process_frame
	var up:=down.duplicate() as InputEventMouseButton
	up.pressed=false
	root.push_input(up,true)
	await process_frame
func probe(seconds:float)->float:
	capture.clear_buffer()
	var old:=capture.get_discarded_frames()
	await create_timer(seconds).timeout
	assert(capture.get_discarded_frames()==old)
	var peak:=0.0
	for f in capture.get_buffer(capture.get_frames_available()):peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
	return peak
