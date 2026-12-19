extends SceneTree
# Original PC manual: reinforce prevents actual wall emergence. The northern
# source in the reconstructed M25 is a new authored encounter, not retail data.
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const Save=preload("res://game/mission_save.gd")
const Sim=preload("res://game/mine_sim.gd")
const WALL:=Sim.ROCK_EMERGE_WALL
const LAND:=Sim.ROCK_EMERGE_LANDING
const APRON:=Vector2i(6,6)
var game
var cues: Array[String]=[]
func _initialize():call_deferred("go")
func go():
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
	game=Game.instantiate();root.add_child(game);await process_frame
	game.completed=Campaign.PLAYABLE.keys()
	_start()
	assert(game.sim.monsters.size()==3 and game.sim.rock_wall_emergence()=="pending")
	assert(not game.sim.revealed.has(WALL) and Save.capture("m25",game.sim).version==Save.ALL_ROCK_STAMPS_VERSION)
	assert(_open_apron())
	assert(game.sim.revealed.has(WALL) and game.sim.revealed.has(LAND) and game.sim.rock_wall_emergence()=="pending")
	game.hud.select_mode("reinforce");game.world.tile_pressed.emit(WALL)
	assert(until(func():return game.sim.reinforced_walls.has(WALL),30.))
	tick()
	assert(game.sim.rock_wall_emergence()=="blocked" and game.sim.monsters.size()==3)
	game.hud.save_requested.emit();assert(Save.read_slot().state.rock_wall_emergence=="blocked")
	_resume()
	assert(game.sim.reinforced_walls.has(WALL) and game.sim.rock_wall_emergence()=="blocked")
	_move(LAND);assert(until(func():return game.sim.workers.any(func(w):return w.cell==LAND),30.))
	assert(game.sim.monsters.size()==3)
	print("REINFORCED_WALL_BLOCKS_OK")
	_start()
	assert(_open_apron())
	game.sim.creature_audio_event.connect(_cue)
	var before:Array=[game.sim.cells[WALL],game.sim.crystals,game.sim.delivered_crystals]
	_move(LAND+Vector2i.RIGHT)
	assert(until(func():return game.sim.rock_wall_emergence()=="triggered",30.))
	assert(game.sim.workers.all(func(w):return w.cell!=LAND))
	var idx:int=game.sim.monsters.size()-1
	assert(idx==3 and game.sim.monsters[idx].emerge_wall==WALL and game.sim.monsters[idx].state=="warning")
	assert(game.sim.cells[WALL]=="crystal" and game.sim._route(game.sim.base,WALL,false)==null and not game.sim.piles.has(WALL))
	assert(cues==["rock_warning"])
	assert(until(func():return game.sim.monsters[idx].warning<=.97,2.))
	assert(cues==["rock_warning","wall_release"] and game.sim.monsters[idx].state=="warning")
	game.world.render(game.sim)
	var model:Node3D=game.world._monster_models[idx]
	var fx:Node3D=model.get_node_or_null("WallEmergenceFragments")
	assert(model.visible and fx!=null and fx.visible and model.get_meta("wall_emerge_progress")>.4)
	assert(game.world._wall_stress.has(WALL))
	assert(model.position.z<float(LAND.y) and model.position.z>float(WALL.y))
	game.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.ALL_ROCK_STAMPS_VERSION and slot.state.rock_wall_emergence=="triggered")
	var remaining:float=game.sim.monsters[idx].warning
	var bad:=slot.duplicate(true);bad.state.monsters[idx].emerge_wall=Vector2i(0,0);assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.state.rock_wall_emergence="pending";assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.state.monsters[idx].warning=4.;assert(not Save._validate(bad))
	bad=slot.duplicate(true);bad.mission_id="m23";assert(not Save._validate(bad))
	var before_pause:=model.position
	var before_pose:float=model.get_meta("wall_emerge_progress")
	game._open_pause_menu()
	for step in 4:game.world.render(game.sim,.1)
	assert(model.position==before_pause and model.get_meta("wall_emerge_progress")==before_pose and game.sim.monsters[idx].warning==remaining)
	game._close_pause_menu()
	_resume()
	assert(game.sim.monsters[idx].warning==remaining and game.sim.rock_wall_emergence()=="triggered")
	game.world.render(game.sim)
	model=game.world._monster_models[idx]
	assert(model.get_node_or_null("WallEmergenceFragments")!=null and model.get_meta("wall_emerge_progress")==before_pose)
	assert(cues==["rock_warning","wall_release"])
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		var center:=Vector3(LAND.x,.42,LAND.y-.22)
		game.world.cam.position=center+Vector3(1.7,4.1,2.7);game.world.cam.look_at(center);game.world.refresh_cutaway()
		game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim);game.hud.render(game.sim)
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	assert(until(func():return game.sim.monsters[idx].state=="roaming",2.))
	assert(cues==["rock_warning","wall_release","monster_roar"])
	assert(game.sim.cells[WALL]==before[0] and not game.sim.piles.has(WALL))
	assert(game.sim.monsters[idx].pos==Vector2(LAND) and game.sim._route(game.sim.base,WALL,false)==null)
	game.world.render(game.sim)
	assert(not game.world._wall_stress.has(WALL))
	assert(until(func():return game.sim.monsters[idx].pos.distance_to(Vector2(LAND))>.44,2.))
	game.world.render(game.sim)
	if DisplayServer.get_name()!="headless" and args.size()>0 and args[-1].ends_with(".png"):
		var center:=Vector3(LAND.x,.45,LAND.y+.18)
		game.world.cam.position=center+Vector3(1.7,4.1,2.7);game.world.cam.look_at(center);game.world.refresh_cutaway()
		game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim);game.hud.render(game.sim)
		await process_frame;await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1].replace(".png","-out.png"))==OK)
	assert(until(func():return game.sim.monsters[idx].has("wall_return_remaining"),45.))
	assert(game.sim.monsters[idx].cell==LAND and game.sim.monsters[idx].state=="retreating")
	assert(until(func():return game.sim.monsters[idx].wall_return_remaining<=.60,2.))
	game.world.render(game.sim)
	model=game.world._monster_models[idx]
	assert(model.position.z<float(LAND.y) and model.position.z>float(WALL.y))
	game.hud.save_requested.emit();slot=Save.read_slot()
	assert(slot.state.monsters[idx].has("wall_return_remaining"))
	var return_remaining:float=game.sim.monsters[idx].wall_return_remaining
	var repels:int=game.sim.monsters_repelled
	_resume()
	assert(game.sim.monsters[idx].wall_return_remaining==return_remaining)
	assert(until(func():return game.sim.monsters[idx].state=="gone",2.))
	assert(game.sim.monsters_repelled==repels and game.sim.cells[WALL]=="crystal" and game.sim.monsters.size()==4)
	tick();game.world.render(game.sim);assert(not game.world._monster_models.has(idx))
	_start()
	assert(_open_apron())
	_move(LAND+Vector2i.RIGHT)
	assert(until(func():return game.sim.rock_wall_emergence()=="triggered",30.))
	idx=game.sim.monsters.size()-1
	# The miner can finish reinforcement before the warned emergence completes.
	assert(until(func():return game.sim.workers.any(func(w):return w.cell==LAND+Vector2i.RIGHT and w.state=="idle"),1.))
	game.hud.select_mode("reinforce");game.world.tile_pressed.emit(WALL)
	assert(until(func():return game.sim.monsters[idx].state=="gone",4.))
	assert(game.sim.reinforced_walls.has(WALL) and game.sim.monsters_repelled==0)
	print("MID_WARNING_REINFORCEMENT_BLOCKS_OK")
	# A genuine pre-change v63 Continue keeps its old 3-actor behavior.
	var old_path:="res://tests/fixtures/pre_wall_emerge_m25_v63.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(old.version==Save.ROCK_MEAL_VERSION and game._restore_mission_slot(old))
		assert(game.sim.rock_wall_emergence().is_empty() and _open_apron())
		_move(LAND+Vector2i.RIGHT);assert(until(func():return game.sim.workers.any(func(w):return w.cell==LAND+Vector2i.RIGHT),30.))
		assert(game.sim.monsters.size()==3)
	print("ROCK_WALL_EMERGE_OK: real northern source, reinforcement denial, animated intact wall, real return, pause and Continue, old slot")
	quit()
func _start()->void:
	if game.world.visible:game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m25")
	game.set_process(false)
	if game.sim.auto_collect:game.hud.priority_requested.emit("toggle_auto_collect")
	cues.clear()
func _cue(cue:String,cell:Vector2i)->void:
	if ((cue in ["rock_warning","wall_release"] and cell==WALL) or (cue=="monster_roar" and cell==LAND)):cues.append(cue)
func _open_apron()->bool:
	if game.sim.auto_collect:game.hud.priority_requested.emit("toggle_auto_collect")
	game.hud.select_mode("dig");game.world.tile_pressed.emit(APRON)
	return until(func():return game.sim.cells[APRON] in ["floor","rubble"],20.)
func _move(c:Vector2i)->void:
	var i:int=game.sim.workers.find_custom(func(w):return w.state=="idle" and w.vehicle=="")
	assert(i>=0)
	game.hud.select_mode("dig");game.world.miner_pressed.emit(i);game.world.ground_command.emit(c)
	assert(game.sim.workers[i].state=="direct_move")
func until(check:Callable,seconds:float)->bool:
	for _i in ceili(seconds/.05):
		if check.call():return true
		if game.sim.failed:return false
		tick()
	return check.call()
func tick()->void:
	game.sim.advance(.05);game._update_fog()
func _resume()->void:
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	game.set_process(false)
