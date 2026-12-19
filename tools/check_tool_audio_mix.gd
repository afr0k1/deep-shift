extends SceneTree
## Native missions, actual commands and actual audio mixer, not synthetic workers.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
var game
var capture:AudioEffectCapture
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	assert(DisplayServer.get_name()!="headless")
	capture=AudioEffectCapture.new()
	capture.buffer_length=8
	AudioServer.add_bus_effect(0,capture)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m05")
	game._apply_graphics({"music_volume":0,"sound_volume":75})
	var support:=Vector2i(6,6)
	var rubble:=Vector2i(6,7)
	focus(rubble)
	var warnings:Array[Vector2i]=[]
	game.sim.rockfall_warning_started.connect(func(cell):warnings.append(cell))
	for i in 105:
		game.sim.advance(.05)
		game._update_fog()
	assert(warnings.count(rubble)==1 and game.sim.ceiling_hazards[rubble].warning)
	assert(game._rock_warning.playing and game._rock_warning.stream==game._sound_bank.get_stream("rock_warning"))
	var warning_peak:float=await probe(.3)
	assert(warning_peak>.004 and warning_peak<.45)
	game.hud.save_requested.emit()
	game._show_menu()
	game.menu.continue_requested.emit()
	assert(not game._rock_warning.playing and game.sim.ceiling_hazards[rubble].warning)
	step(44)
	assert(game.sim.rubble_depth[rubble]==2 and warnings.count(rubble)==1)
	focus(rubble)
	act("dig",rubble)
	assert(not player("shovel_work_loop").playing)
	assert(await wait_for_work("shovel_work_loop",rubble,240))
	var shovel_peak:float=await probe(.36)
	assert(shovel_peak>.008 and shovel_peak<.5)
	assert(not player("wall_hammer_loop").playing and not game._drill_contact.playing)
	game._open_pause_menu()
	assert(not player("shovel_work_loop").playing)
	game._close_pause_menu()
	game._sync_mine_foley(.15)
	assert(player("shovel_work_loop").playing)
	# Capture the actual shovel contact, with visible rubble and HUD.
	game.world.render(game.sim,.05)
	game.hud.render(game.sim)
	game.world.refresh_cutaway()
	await process_frame
	await RenderingServer.frame_post_draw
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and args[-1].ends_with(".png"):
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.hud.save_requested.emit()
	game._show_menu()
	game.menu.continue_requested.emit()
	focus(rubble)
	game._sync_mine_foley(.1)
	assert(player("shovel_work_loop").playing)
	for i in 550:
		step(1)
		if game.sim.cells[rubble]=="floor":break
	assert(game.sim.cells[rubble]=="floor")
	game._sync_mine_foley(.2)
	assert(not player("shovel_work_loop").playing)
	game.menu.mission_selected.emit("m05")
	focus(support)
	act("reinforce",support)
	assert(not player("wall_hammer_loop").playing)
	assert(await wait_for_work("wall_hammer_loop",support,240))
	var hammer_peak:float=await probe(.35)
	assert(hammer_peak>.007 and hammer_peak<.5)
	step(400)
	assert(game.sim.reinforced_walls.has(support) and game.sim.cells[rubble]=="floor")
	assert(not player("wall_hammer_loop").playing)
	game.menu.mission_selected.emit("m15")
	var plant:=Vector2i(8,7)
	for x in range(4,8):act("road",Vector2i(x,7))
	act("power_station",plant)
	assert(game.sim.structures[plant].powered)
	step(445)
	assert(game.sim.structures[plant].integrity==30)
	focus(plant)
	act("dig",plant)
	assert(game.hud._repair.visible)
	game.hud._repair.pressed.emit()
	assert(not player("repair_ratchet_loop").playing)
	assert(await wait_for_work("repair_ratchet_loop",plant,240))
	var repair_peak:float=await probe(.35)
	assert(repair_peak>.006 and repair_peak<.5)
	step(120)
	assert(game.sim.structures[plant].powered and not player("repair_ratchet_loop").playing)
	game.menu.mission_selected.emit("t08")
	var alerts:Array[bool]=[]
	game.sim.defense_alarm_changed.connect(func(active):alerts.append(active))
	game.hud.defense_alert_requested.emit()
	assert(alerts==[true] and game._defense_warning.playing)
	var horn_peak:float=await probe(.4)
	assert(horn_peak>.008 and horn_peak<.4)
	await create_timer(.6).timeout
	assert(not game._defense_warning.playing and game.sim.defense_alert_active)
	for i in 15:game._sync_mine_foley(.1)
	assert(not game._defense_warning.playing)
	game.hud.defense_alert_requested.emit()
	assert(alerts==[true,false])
	game.hud.defense_alert_requested.emit()
	assert(game._defense_warning.playing)
	game._apply_graphics({"sound_volume":0,"music_volume":0})
	assert(not game._defense_warning.playing and not game._rock_warning.playing)
	await create_timer(.16).timeout
	var silent:float=await probe(.25)
	assert(silent<.00005)
	print("TOOLS_AUDIO_NATIVE_OK warning %.5f shovel %.5f hammer %.5f repair %.5f horn %.5f silent %.5f" %[warning_peak,shovel_peak,hammer_peak,repair_peak,horn_peak,silent])
	Save.delete_slot()
	quit()
func act(mode:String,cell:Vector2i)->void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func player(cue:String)->AudioStreamPlayer2D:return game._extra_machine_players[cue]
func focus(cell:Vector2i)->void:
	var center:=Vector3(cell.x,.4,cell.y)
	game.world.cam.position=center+Vector3(2.1,5.1,3.8)
	game.world.cam.look_at(center)
	game.world.refresh_cutaway()
func step(n:int)->void:
	for i in n:
		game.sim.advance(.05)
		if i%6==0:game._update_fog()
		game._sync_mine_foley(.05)
	game._update_fog()
func wait_for_work(cue:String,cell:Vector2i,frames:int)->bool:
	for i in frames:
		step(1)
		if player(cue).playing:
			assert(game.sim.workers.any(func(w):return w.target==cell and w.path.is_empty() and w.progress>0))
			game._sync_mine_foley(.2)
			return true
	return false
func probe(seconds:float)->float:
	capture.clear_buffer()
	var old:=capture.get_discarded_frames()
	await create_timer(seconds).timeout
	assert(capture.get_discarded_frames()==old)
	var peak:=0.0
	for f in capture.get_buffer(capture.get_frames_available()):peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
	return peak
