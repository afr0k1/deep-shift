extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const FootStand := Vector2i(9,11)
const FootWall := Vector2i(9,12)
const Bay := Vector2i(9,13)
const RigWall := Vector2i(9,14)
var game
func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	preload("res://tests/t07_legacy_fixture.gd").start(game)
	assert(game.current_id=="t07" and game.sim.height==17 and game.sim.parked_vehicles[Bay].kind=="small_digger")
	assert(game.sim.cells[FootWall]=="dirt" and game.sim.cells[RigWall]=="dirt")
	assert(game.sim.message.contains("Необязательно"))
	var stock := Vector2i(game.sim.ore,game.sim.crystals)
	var rider := 0
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(rider)
	game.world.ground_command.emit(FootStand)
	assert(wait_until(func(): return game.sim.workers[rider].cell==FootStand and game.sim.workers[rider].state=="idle"))
	game.world.parked_vehicle_pressed.emit(Bay)
	assert(game.hud._parking_action.text=="Сесть")
	game.hud._parking_action.pressed.emit()
	assert(game.sim.workers[rider].state=="idle" and game.sim.parked_vehicles.has(Bay), "still separated by unbroken dirt")
	game.world.miner_pressed.emit(rider)
	var foot := drill(rider,FootWall)
	assert(foot>0 and game.sim.workers[rider].vehicle=="")
	key(KEY_F1)
	game.world.parked_vehicle_pressed.emit(Bay)
	assert(not game.hud._parking_action.disabled)
	game.hud._parking_action.pressed.emit()
	assert(wait_until(func(): return game.sim.workers[rider].vehicle=="small_digger"))
	assert(game.sim.workers[rider].cell==Bay and not game.sim.parked_vehicles.has(Bay))
	game._process(0.0)
	game.world.vehicle_pressed.emit(rider)
	var rig := drill(rider,RigWall)
	assert(rig>0 and rig<foot)
	key(KEY_F1)
	game._process(0.0)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[-1].ends_with(".png") and DisplayServer.get_name()!="headless":
		var center := Vector3(9.0,0.0,13.4)
		game.world.cam.position = center + Vector3(-2.2,8.0,-3.3)
		game.world.cam.look_at(center)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.world.vehicle_pressed.emit(rider)
	assert(game.hud._parking_action.text=="Выйти" and not game.hud._parking_action.disabled)
	game.hud._parking_action.pressed.emit()
	assert(game.sim.workers[rider].vehicle=="" and game.sim.parked_vehicles[Bay].kind=="small_digger")
	assert(Vector2i(game.sim.ore,game.sim.crystals)==stock and game.sim.goal==1 and not game.sim.finished)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id=="t07" and game.sim.parked_vehicles[Bay].kind=="small_digger" and game.sim.cells[RigWall]=="floor" and not game.sim.finished)
	print("T07_PRACTICE_TRIAL_OK foot=",foot*0.05," simulated sec; rig=",rig*0.05," simulated sec")
	quit(0)

func drill(rider:int,wall:Vector2i) -> int:
	key(KEY_F2)
	for i in 4:
		if game.world.follow_cursor_direction(rider)==Vector2i.DOWN: break
		key(KEY_LEFT)
	assert(game.world.camera_worker==rider and game.world.follow_cursor_direction(rider)==Vector2i.DOWN)
	key(KEY_UP)
	assert(game.sim.workers[rider].target==wall and game.sim.workers[rider].path.is_empty())
	assert(wait_until(func(): return game.sim.workers[rider].state=="digging"))
	for i in range(1,151):
		game.sim.advance(.05)
		if game.sim.cells[wall]=="floor": return i
	return -1

func wait_until(done:Callable) -> bool:
	for i in 550:
		if done.call(): return true
		game.sim.advance(.05)
	return false

func key(k: Key) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=down
		root.push_input(e,true)
