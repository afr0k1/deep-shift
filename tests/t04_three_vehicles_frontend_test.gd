extends SceneTree
const Game:=preload("res://game/main.tscn")
const Sim:=preload("res://game/mine_sim.gd")
const Save:=preload("res://game/mission_save.gd")
const Campaign:=preload("res://missions/campaign.gd")
const PAD:=Vector2i(1,1)
const AIR:=Vector2i(2,1)
const DOCK:=Vector2i(1,7)
const PARK:=Vector2i(13,3)

func _initialize()->void:call_deferred("_test")
func _test()->void:
	root.size=Vector2i(800,480)
	var game=Game.instantiate();root.add_child(game)
	await process_frame
	game.completed=Campaign.PLAYABLE.keys();game.completed.erase("t04")
	game.menu.mission_selected.emit("t04");game.set_process(false)
	assert(game.sim.vehicle_lesson()=={"water":false,"lava":false,"flight":false,"flight_pace":true})
	for entry in [["road",Vector2i(1,3)],["power_station",Vector2i(1,2)],["teleport_pad",PAD],["support_station",AIR]]:act(game,entry[0],entry[1])
	act(game,"dig",AIR);game.hud._transport_action.pressed.emit()
	assert(until(game,func():return game.sim.workers.any(func(w):return w.get("driver",false)),260))
	act(game,"vehicle_truck",PAD)
	assert(until(game,func():return game.sim.workers.any(func(w):return w.vehicle=="small_truck"),260))
	for c in [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]:act(game,"dig",c)
	assert(until(game,func():return game.sim.piles.size()>=3,500))
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(until(game,func():return game.sim.truck_delivered>=2,2200))
	game._process(0.0)
	assert(not game.sim.finished and not game.completed.has("t04") and game.hud._objective.text.contains("доки"))
	assert(game.world.lesson_display_cell==Sim.LESSON_WATER_TARGET)
	game.hud.save_requested.emit();var slot:=Save.read_slot()
	assert(slot.version==Save.VEHICLE_LESSON_PACE_VERSION and not slot.state.classic_vehicle_lesson.water)
	var invalid:=slot.duplicate(true);invalid.state.classic_vehicle_lesson.flight=true;assert(not Save._validate(invalid))
	invalid=slot.duplicate(true);invalid.mission_id="m01";assert(not Save._validate(invalid))
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.truck_delivered>=2 and not game.sim.finished)
	assert(until(game,func():return game.sim.workers.any(func(w):return w.state=="idle" and w.vehicle==""),900))
	act(game,"dig",DOCK);game.hud._transport_action.pressed.emit()
	assert(until(game,func():return game.sim.workers.any(func(w):return w.get("sailor",false)),500))
	act(game,"vehicle_rider",DOCK)
	assert(until(game,func():return game.sim.workers.any(func(w):return w.vehicle=="rapid_rider"),500))
	var rider:int=game.sim.workers.find_custom(func(w):return w.vehicle=="rapid_rider")
	assert(rider>=0 and game.sim.workers[rider].sailor and not game.sim.vehicle_lesson().water)
	game._process(0.0);game.hud.select_mode("dig");game.world.vehicle_pressed.emit(rider)
	game.world.ground_command.emit(Sim.LESSON_WATER_TARGET)
	assert(game.sim.workers[rider].state=="rider_manual_move")
	if DisplayServer.get_name()!="headless":
		var boat_args:=OS.get_cmdline_user_args()
		if not boat_args.is_empty() and boat_args[-1].ends_with(".png"):
			var origin:Vector2i=game.sim.workers[rider].cell
			assert(until(game,func():return game.sim.workers[rider].cell!=origin,200))
			game._process(0.0)
			var boat_center:Vector3=game.world.fleets[rider].global_position+Vector3(.4,.1,.4)
			game.world.cam.position=boat_center+Vector3(-1.7,5.1,-2.8)
			game.world.cam.fov=45;game.world.cam.look_at(boat_center);game.world.refresh_cutaway()
			await process_frame;await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(boat_args[-1].replace(".png","-Boat.png"))==OK)
	assert(until(game,func():return game.sim.vehicle_lesson().water,600))
	assert(game.sim.workers[rider].cell==Sim.LESSON_WATER_TARGET and not game.sim.finished)
	game._process(0.0);assert(game.world.lesson_display_cell==Sim.LESSON_FLIGHT_TARGET)
	game.hud.save_requested.emit();slot=Save.read_slot();assert(slot.state.classic_vehicle_lesson.water and not slot.state.classic_vehicle_lesson.flight)
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.vehicle_lesson().water)
	assert(until(game,func():return game.sim.workers.any(func(w):return w.state=="idle" and w.vehicle==""),900))
	act(game,"dig",PAD);game.hud._transport_action.pressed.emit()
	assert(until(game,func():return game.sim.workers.any(func(w):return w.get("pilot",false)),500))
	var pilot:int=game.sim.workers.find_custom(func(w):return w.get("pilot",false) and w.vehicle=="")
	assert(pilot>=0)
	game._process(0.0);game.hud.select_mode("dig");game.world.miner_pressed.emit(pilot)
	game.world.parked_vehicle_pressed.emit(PARK)
	assert(game.hud._parking_action.text=="Сесть" and not game.hud._parking_action.disabled)
	game.hud._parking_action.pressed.emit()
	assert(until(game,func():return game.sim.workers[pilot].vehicle=="tunnel_scout",800))
	game._process(0.0);game.hud.select_mode("dig");game.world.vehicle_pressed.emit(pilot)
	key(game,KEY_F2)
	assert(game.world.view_mode=="shoulder" and game.world.camera_worker==pilot)
	for _turn in 4:
		if game.world.follow_cursor_direction(pilot)==Vector2i.UP:break
		key(game,KEY_LEFT)
	assert(game.world.follow_cursor_direction(pilot)==Vector2i.UP)
	# Original Z/X lateral control: move west and back while still facing north.
	key(game,KEY_Z)
	assert(until(game,func():return game.sim.workers[pilot].cell==Vector2i(12,3) and game.sim.workers[pilot].state=="idle",600))
	game._process(0.0);assert(game.world.follow_cursor_direction(pilot)==Vector2i.UP)
	key(game,KEY_X)
	assert(until(game,func():return game.sim.workers[pilot].cell==PARK and game.sim.workers[pilot].state=="idle",600))
	game._process(0.0);assert(game.world.follow_cursor_direction(pilot)==Vector2i.UP)
	var crossing_start:float=game.sim.elapsed_active_seconds()
	key(game,KEY_X)
	assert(game.sim.workers[pilot].target==Sim.LESSON_LAVA_TARGET and game.sim.workers[pilot].state=="direct_move")
	assert(until(game,func():return game.sim.workers[pilot].cell==Sim.LESSON_LAVA_TARGET and game.sim.workers[pilot].state=="idle",600))
	var fresh_crossing:float=(game.sim.elapsed_active_seconds()-crossing_start)/game.BASE_GAME_PACE
	assert(fresh_crossing>=.63 and fresh_crossing<.8,str(fresh_crossing))
	game._process(0.0);assert(game.world.follow_cursor_direction(pilot)==Vector2i.UP)
	if DisplayServer.get_name()!="headless":
		var cockpit_args:=OS.get_cmdline_user_args()
		if not cockpit_args.is_empty() and cockpit_args[-1].ends_with(".png"):
			await process_frame;await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(cockpit_args[-1].replace(".png","-Cockpit.png"))==OK)
	key(game,KEY_F1)
	assert(game.sim.vehicle_lesson().lava and not game.sim.vehicle_lesson().flight and not game.sim.finished)
	game.hud.save_requested.emit();slot=Save.read_slot()
	assert(slot.state.classic_vehicle_lesson.lava and not slot.state.classic_vehicle_lesson.flight)
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	game._process(0.0);game.hud.select_mode("dig");game.world.vehicle_pressed.emit(pilot)
	assert(game.sim.workers[pilot].cell==Sim.LESSON_LAVA_TARGET and game.hud._parking_action.disabled)
	assert(game.world.lesson_display_cell==Sim.LESSON_FLIGHT_TARGET)
	for dims in [Vector2i(800,480),Vector2i(1280,720)]:
		root.size=dims;await process_frame;await process_frame
		game.hud.render(game.sim)
		assert(root.get_visible_rect().grow(.5).encloses(game.hud._objective.get_global_rect()))
		assert(not game.hud._inspection.get_global_rect().intersects(game.hud._foot.get_global_rect()))
	if DisplayServer.get_name()!="headless":
		var args:=OS.get_cmdline_user_args()
		if not args.is_empty() and args[-1].ends_with(".png"):
			var center:=Vector3(14.5,.4,3)
			game.world.cam.position=center+Vector3(-3.3,4.4,4.2);game.world.cam.fov=43;game.world.cam.look_at(center)
			game.world.refresh_cutaway()
			await process_frame;await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	key(game,KEY_F3)
	assert(game.world.view_mode=="eye" and game.sim.can_follow_drive(pilot))
	for _turn in 4:
		if game.world.follow_cursor_direction(pilot)==Vector2i.RIGHT:break
		key(game,KEY_LEFT)
	assert(game.world.follow_cursor_direction(pilot)==Vector2i.RIGHT)
	key(game,KEY_UP)
	assert(until(game,func():return game.sim.finished,500))
	key(game,KEY_F1)
	game._process(0.0)
	assert(game.completed.has("t04") and game.sim.vehicle_lesson().flight)
	# Exact real v259 fixture (training underway) retains the prior objective.
	var old_path:="res://tests/fixtures/pre-three-vehicle-t04-v259.rrs"
	if FileAccess.file_exists(old_path):
		var old:=Save.read_slot(old_path)
		assert(not old.is_empty() and game._restore_mission_slot(old))
		assert(game.sim.vehicle_lesson().is_empty() and game.sim.truck_delivery_goal==2 and not game.sim.finished)
		assert(until(game,func():return game.sim.workers.any(func(w):return w.get("driver",false)),1000))
		act(game,"vehicle_truck",Vector2i(2,4))
		assert(until(game,func():return game.sim.workers.any(func(w):return w.vehicle=="small_truck"),600))
		for c in [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]:act(game,"dig",c)
		assert(until(game,func():return game.sim.piles.size()>=2,700))
		if not game.sim.auto_collect:game.hud.priority_requested.emit("toggle_auto_collect")
		assert(until(game,func():return game.sim.finished,2600))
		assert(game.sim.truck_delivered>=2 and game.sim.vehicle_lesson().is_empty())
	var prior_path:="res://tests/fixtures/pre-t04-flight-pace-v51.rrs"
	if FileAccess.file_exists(prior_path):
		var prior:=Save.read_slot(prior_path)
		assert(prior.version==Save.VEHICLE_LESSON_VERSION and game._restore_mission_slot(prior))
		assert(not game.sim.vehicle_lesson().has("flight_pace") and game.sim.vehicle_lesson().lava)
		var old_pilot:int=game.sim.workers.find_custom(func(w):return w.vehicle=="tunnel_scout")
		game._process(0.0);game.hud.select_mode("dig");game.world.vehicle_pressed.emit(old_pilot)
		var old_start:float=game.sim.elapsed_active_seconds()
		game.world.ground_command.emit(Sim.LESSON_FLIGHT_TARGET)
		assert(until(game,func():return game.sim.finished,200))
		var old_crossing:float=(game.sim.elapsed_active_seconds()-old_start)/game.BASE_GAME_PACE
		assert(old_crossing<.4 and fresh_crossing>old_crossing*2.0)
		print("T04_FLIGHT_PACE_OK old ",old_crossing," -> new ",fresh_crossing," seconds; original lateral keys and actual lava")
	print("T04_THREE_VEHICLES_OK real truck cargo, boat far water, flight lava and dry bank, save after both, prior fixture")
	quit(0)

func act(game,mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode);game.world.tile_pressed.emit(c)
func until(game,predicate:Callable,frames:int)->bool:
	for i in frames:
		if predicate.call():return true
		game.sim.advance(.05);game._update_fog()
	return predicate.call()

func key(game,k:Key)->void:
	var press:=InputEventKey.new();press.keycode=k;press.pressed=true
	game._unhandled_key_input(press)
	var release:=InputEventKey.new();release.keycode=k;release.pressed=false
	game._input(release)
