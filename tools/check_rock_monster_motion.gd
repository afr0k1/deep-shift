extends SceneTree
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
var game
var events: Array[String] = []

func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	root.size = Vector2i(1280,720)
	game = Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("t08")
	game.sim.creature_audio_event.connect(func(cue,_cell): events.append(cue))
	# Actual game tutorial and an actual approaching monster. No actors spawned
	# by the test and no modified mission timing.
	act("road",Vector2i(4,7))
	act("power_station",Vector2i(4,6))
	act("energy_fence",Vector2i(5,7))
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(0)
	game.hud._miner_buttons["freezer"][0].pressed.emit()
	assert(until(func():return game.sim.workers[0].get("tools",[]).has("freezer"),210))
	game.world.ground_command.emit(Vector2i(10,7))
	assert(until(func():return game.sim.workers[0].cell==Vector2i(10,7),230))
	# Render the actual approaching actor and verify gait accumulates distance.
	assert(until(func():return game.world._monster_models.has(0) and game.world._monster_models[0].get_meta("rock_travel",0.)>.25,350))
	var m: Node3D = game.world._monster_models[0]
	var before: float = m.get_meta("rock_travel")
	var left_before: Vector3 = m.get_node("Body/LegL").rotation
	var body_before: Transform3D = m.get_node("Body").transform
	game.paused = true
	game._process(0.0)
	for i in 12:
		game._process(.05)
		assert(m.get_node("Body").transform == body_before)
	assert(m.get_meta("rock_travel")==before)
	game.paused=false
	step(6)
	assert(m.get_meta("rock_travel")>before and m.get_node("Body/LegL").rotation!=left_before)
	assert(events.has("monster_roar"))
	assert(until(func():return game.sim.monsters[0].pos.x<11.85,150))
	# Capture the real scene; looking toward the face on a game-camera angle.
	if DisplayServer.get_name()!="headless":
		var center: Vector3=m.position+Vector3(0,.35,0)
		var heading := m.global_transform.basis * Vector3(0,0,-1)
		var across := m.global_transform.basis * Vector3(1,0,0)
		game.world.cam.position = center+heading*2.5+across*.13+Vector3.UP*3.1
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	game.hud.defense_alert_requested.emit()
	assert(until(func():return game.sim.monsters[0].get("defense_frozen",0.)>0.,260))
	var frozen: Transform3D = m.get_node("Body").transform
	var held: Vector2 = game.sim.monsters[0].pos
	step(12)
	assert(m.get_node("Body").transform == frozen)
	assert(game.sim.monsters[0].pos==held and m.get_node("ToyFrost").visible)
	game.hud.defense_alert_requested.emit()
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.monsters[0].defense_frozen>0.)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.monsters[0].pos==held)
	assert(until(func():return game.sim.monsters[0].pos!=held,100))
	assert(until(func():return game.sim.monsters[0].pos.x<9.5,160))
	if DisplayServer.get_name()!="headless":
		m=game.world._monster_models[0]
		var center: Vector3=m.position+Vector3(0,.35,0)
		var heading := m.global_transform.basis * Vector3(0,0,-1)
		var across := m.global_transform.basis * Vector3(1,0,0)
		game.world.cam.position = center+heading*2.15-across*.62+Vector3.UP*2.35
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1].trim_suffix(".png")+"-open.png")==OK)
	assert(until(func():return game.sim.finished,350))
	assert(game.sim.monsters_repelled==1)
	print("ROCK_MONSTER_MOTION_OK true travel, pause, real freeze and saved thaw, real fence victory")
	quit(0)

func act(mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(c)
func step(n:int)->void:
	for i in n:
		game.sim.advance(.05)
		game._process(0.)
func until(predicate:Callable,n:int)->bool:
	for i in n:
		if predicate.call():return true
		step(1)
	return predicate.call()
