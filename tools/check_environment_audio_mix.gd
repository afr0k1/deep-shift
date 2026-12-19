extends SceneTree
## Actual native Oresome network and refinery process, visible liquids.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
var game
var capture: AudioEffectCapture
const SUPPORT:=Vector2i(1,6)
const PLANT:=Vector2i(1,7)
const GAP:=Vector2i(2,8)
const REFINERY:=Vector2i(2,9)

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
	game.menu.mission_selected.emit("m18")
	game._apply_graphics({"music_volume":0,"sound_volume":75})
	assert(not game.sim.structures[SUPPORT].powered and not game.sim.structures[PLANT].powered)
	focus(Vector3(1.7,.3,7.3),Vector3(2.2,6.0,4.0))
	settle()
	assert(not playing("base_air_loop") and not playing("base_power_loop"))
	var idle:float=await probe(.5)
	act("dig",GAP)
	step(200)
	act("road",GAP)
	assert(game.sim.structures[SUPPORT].powered and game.sim.structures[PLANT].powered)
	game.world.render(game.sim,.05)
	focus(Vector3(1.7,.3,7.3),Vector3(2.2,6.0,4.0))
	settle()
	assert(playing("base_air_loop") and playing("base_power_loop"))
	var powered:float=await probe(1.55)
	assert(powered>idle*1.35 and powered<.45)
	act("dig",SUPPORT)
	game.hud.structure_power_requested.emit()
	assert(not game.sim.structures[SUPPORT].powered and game.sim.structures[PLANT].powered)
	settle()
	assert(not playing("base_air_loop") and playing("base_power_loop"))
	game.hud.structure_power_requested.emit()
	settle()
	assert(playing("base_air_loop"))
	act("dig",Vector2i(5,8))
	for c in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(3,4),Vector2i(5,4)]:act("dig",c)
	step(450)
	assert(game.sim.ore>=30 and game.sim.crystals>=3)
	act("upgrade",SUPPORT)
	game.hud.select_mode("ore_refinery")
	for i in 3:game.hud._dock_heading_button.pressed.emit()
	act("ore_refinery",REFINERY)
	act("dig",REFINERY)
	assert(game.sim.structures[REFINERY].powered)
	game._process(0.0)
	focus(Vector3(REFINERY.x,.38,REFINERY.y+.45),Vector3(.32,5.5,-2.15))
	settle()
	assert(not playing("base_refinery_loop"),"idle refinery has no casting motor")
	game.hud._refinery_action.pressed.emit()
	for i in 740:
		step(1)
		if game.sim.workers.any(func(w):return w.state=="refinery_processing" and w.progress>.05):break
	assert(game.sim.workers.any(func(w):return w.state=="refinery_processing" and w.progress>.05))
	game._process(0.0)
	focus(Vector3(REFINERY.x,.38,REFINERY.y+.45),Vector3(.32,5.5,-2.15))
	settle()
	assert(playing("base_refinery_loop"))
	var casting:float=await probe(.55)
	assert(casting>.015 and casting<.6)
	game.world.cam.fov=40
	focus(Vector3(REFINERY.x,.38,REFINERY.y+.45),Vector3(.32,5.5,-2.15))
	await process_frame
	await RenderingServer.frame_post_draw
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and args[-1].ends_with(".png"):
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.hud.time_requested.emit("pause")
	game._sync_mine_foley(.05)
	assert(not playing("base_refinery_loop") and not playing("base_power_loop"))
	await create_timer(.18).timeout
	var pause_peak:float=await probe(.25)
	assert(pause_peak<.00005)
	game.hud.time_requested.emit("pause")
	step(150)
	settle()
	assert(not playing("base_refinery_loop"),"stops once actual casting completes")
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m11")
	var water_cells:Array=game.sim.revealed.keys().filter(func(c):return game.sim.cells.get(c)=="water")
	assert(not water_cells.is_empty())
	var water:Vector2i=water_cells[0]
	focus(Vector3(water.x,0,water.y),Vector3(.2,4.5,2.1))
	settle()
	assert(playing("cavern_water_loop") and not playing("cavern_lava_loop"))
	# Actual mix across at least two water-loop endpoints.
	var water_peak:float=await probe(10.3)
	assert(water_peak>.01 and water_peak<.35)
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m17")
	var lava_cells:Array=game.sim.revealed.keys().filter(func(c):return game.sim.cells.get(c)=="lava")
	assert(not lava_cells.is_empty())
	var lava:Vector2i=lava_cells[0]
	focus(Vector3(lava.x,0,lava.y),Vector3(.2,4.5,2.1))
	settle()
	assert(playing("cavern_lava_loop") and not playing("cavern_water_loop"))
	var lava_peak:float=await probe(10.3)
	assert(lava_peak>.01 and lava_peak<.35)
	# Focusing the unvisited east lava field must not leak its presence.
	var hidden:=Vector2i(20,8)
	assert(game.sim.cells[hidden]=="lava" and not game.sim.revealed.has(hidden))
	game.world.cam.fov=30
	focus(Vector3(hidden.x,0,hidden.y),Vector3(.1,2.0,.4))
	settle()
	assert(not playing("cavern_lava_loop"))
	game._apply_graphics({"sound_volume":0})
	assert(not playing("cavern_lava_loop") and not playing("cavern_water_loop"))
	print("ENVIRONMENT_AUDIO_NATIVE_OK: idle %.5f, power %.5f, refinery %.5f, water %.5f, lava %.5f, paused %.5f; no hidden sources" % [idle,powered,casting,water_peak,lava_peak,pause_peak])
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
func settle()->void:
	for i in 20:game._sync_mine_foley(.05)
func playing(cue:String)->bool:return game._extra_machine_players[cue].playing
func probe(seconds:float)->float:
	capture.clear_buffer()
	var old:=capture.get_discarded_frames()
	var peak:=0.0
	var max_jump:=0.0
	var previous:=Vector2.ZERO
	var sampled:=0
	var energy:=0.0
	for i in ceili(seconds/.2):
		await create_timer(.2).timeout
		for f in capture.get_buffer(capture.get_frames_available()):
			peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
			if sampled>0:max_jump=maxf(max_jump,maxf(absf(f.x-previous.x),absf(f.y-previous.y)))
			sampled+=1
			energy+=f.length_squared()*.5
			previous=f
	assert(capture.get_discarded_frames()==old and sampled>0)
	if seconds>=10.0:
		assert(float(sampled)/AudioServer.get_mix_rate()>10.0 and max_jump<.08)
		print("LIQUID_LOOP_WRAP seconds %.3f peak %.5f max_jump %.5f rms %.5f" % [float(sampled)/AudioServer.get_mix_rate(),peak,max_jump,sqrt(energy/sampled)])
	return peak
