extends SceneTree
## Three true 1x gameplay excerpts, recorded with identical default mixer levels.
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const FPS:=15
var game
func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(960,540)
	game=Game.instantiate();root.add_child(game)
	await process_frame
	game.set_process(false);game.completed=Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m02")
	game._apply_graphics({"music_volume":75,"sound_volume":75,"quality":"low"})
	var gate:=Campaign.PATH_TO_POWER_GATE
	act("dig",gate)
	assert(prep_until_contact(gate,"",.12))
	game.world.focus_cell(gate,3.8,-PI/2.)
	game.world.render(game.sim,.05);game.hud.render(game.sim)
	await record_segment("drill_contact_loop",6)
	game.set_process(false)
	game.menu.mission_selected.emit("m02")
	var ore:=Vector2i(3,1)
	act("dig",ore)
	assert(prep_until_contact(ore,"",.055))
	game.world.focus_cell(ore,4.0,0.)
	game.world.render(game.sim,.05);game.hud.render(game.sim)
	await record_segment("drill_hard_loop",5)
	game.set_process(false)
	game.menu.mission_selected.emit("m07")
	act("power_station",Vector2i(3,11))
	act("teleport_pad",Vector2i(4,11))
	act("vehicle",Vector2i(4,11))
	assert(prep_wait(func():return game.sim.workers.any(func(w):return w.vehicle=="small_digger"),1300),game.sim.message)
	var rider:int=game.sim.workers.find_custom(func(w):return w.vehicle=="small_digger")
	game.world.render(game.sim,.05);game.hud.render(game.sim)
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(rider);game.world.ground_command.emit(Vector2i(2,12))
	assert(prep_wait(func():return game.sim.workers[rider].cell==Vector2i(2,12) and game.sim.workers[rider].state=="idle",1300))
	var hard:=Vector2i(1,11)
	act("dig",hard)
	assert(prep_until_contact(hard,"small_digger",.015))
	game.world.focus_cell(hard,4.7,PI/2.)
	game.world.render(game.sim,.05);game.hud.render(game.sim)
	await record_segment("drill_heavy_loop",6)
	print("DRILL_CONTACT_VIDEO_OK; soft, dense and heavy real contacts; 1x and default 75/75")
	game.queue_free();await process_frame;quit()
func record_segment(cue:String,length:int)->void:
	var frames:=0
	game.set_process(true)
	for frame in FPS*length:
		await process_frame
		if game._drill_loop_slots[cue].any(func(slot):return slot.voice.playing):frames+=1
		if frame==FPS*2:print("DRILL_SEGMENT ",cue," active ",frames,"/",frame+1)
	assert(frames>=FPS*2 and game.speed==1.0,"missing real drill contact: "+cue)
	print("DRILL_SEGMENT_OK ",cue," active_frames ",frames,"/",FPS*length)
func act(mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode);game.world.tile_pressed.emit(c)
func prep(n:int)->void:
	for i in n:
		game.sim.advance(.05)
		if i%6==0:game._update_fog()
func prep_until_contact(cell:Vector2i,vehicle:String,progress:float)->bool:
	for i in 1500:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers.any(func(w):return w.target==cell and w.vehicle==vehicle and w.state=="digging" and w.path.is_empty() and float(w.progress)>progress):return true
	return false

func prep_wait(check:Callable,n:int)->bool:
	for i in n:
		if check.call():return true
		game.sim.advance(.05);game._update_fog()
	return check.call()
