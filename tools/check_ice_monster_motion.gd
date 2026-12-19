extends SceneTree
const Game:=preload("res://game/main.tscn")
const Campaign:=preload("res://missions/campaign.gd")
const Save:=preload("res://game/mission_save.gd")
var game
var events:Array[String]=[]

func _initialize()->void: call_deferred("_test")
func _test()->void:
	root.size=Vector2i(1280,720)
	game=Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed=Campaign.PLAYABLE.keys()
	# Ice Spy's actual connected corridor, an authored monster, and a real miner.
	game.menu.mission_selected.emit("m15")
	game.sim.creature_audio_event.connect(func(cue,_cell):events.append(cue))
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(0)
	game.world.ground_command.emit(Vector2i(10,7))
	assert(until(func():return game.sim.workers[0].cell==Vector2i(10,7),500))
	print("ICE_MONSTER miner joined corridor at ",game.sim.elapsed_active_seconds())
	assert(until(func():return game.world._monster_models.has(0) and game.world._monster_models[0].visible and game.world._monster_models[0].get_meta("rock_travel",0.)>.25,600))
	var m:Node3D=game.world._monster_models[0]
	var before:float=m.get_meta("rock_travel")
	var body:Transform3D=m.get_node("Body").transform
	var rotation_before:float=m.rotation.y
	assert(m.get_meta("species")=="ice")
	game.paused=true
	game._process(0.)
	for i in 12:
		game._process(.05)
		assert(m.get_node("Body").transform==body and m.rotation.y==rotation_before)
	assert(m.get_meta("rock_travel")==before)
	game.paused=false
	step(5)
	assert(m.get_meta("rock_travel")>before and m.get_node("Body").transform!=body)
	print("ICE_MONSTER motion before save ",game.sim.monsters[0].pos," ",game.sim.monsters[0].state)
	# Capture the actual actor before any scripted panic or retreat.
	if DisplayServer.get_name()!="headless":
		var center:Vector3=m.position+Vector3(0,.35,0)
		var heading:= m.global_transform.basis*Vector3(0,0,-1)
		var across:=m.global_transform.basis*Vector3(1,0,0)
		game.world.cam.position=center+heading*2.35+across*.9+Vector3.UP*2.4
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	var held:Vector2=game.sim.monsters[0].pos
	var state:String=game.sim.monsters[0].state
	game.hud.save_requested.emit()
	assert(Save.read_slot().state.monsters[0].pos==held)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.monsters[0].pos==held and game.sim.monsters[0].state==state)
	assert(until(func():return game.sim.monsters[0].pos!=held,100))
	# Existing actual panic may occur naturally at the ground order. We do not
	# manually stun the miner or change the simulated creature's location.
	assert(until(func():return game.sim.workers.any(func(w):return w.stun>0.0) and game.sim.monsters[0].state=="retreating",350))
	m=game.world._monster_models[0]
	assert(m.get_meta("ice_recoil",0.)>0.0)
	print("ICE_MONSTER real retreat ",game.sim.monsters[0].cell," stun ",game.sim.workers.map(func(w):return w.stun))
	assert(until(func():return game.sim.workers.all(func(w):return w.stun<=0.),100))
	assert(game.sim.monsters_repelled==0 and events.has("monster_roar") and events.has("ice_monster_step"))
	if DisplayServer.get_name()!="headless":
		var center:Vector3=m.position+Vector3(0,.30,0)
		var heading:=m.global_transform.basis*Vector3(0,0,-1)
		var across:=m.global_transform.basis*Vector3(1,0,0)
		game.world.cam.position=center+heading*2.8+across*.7+Vector3.UP*2.8
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1].trim_suffix(".png")+"-retreat.png")==OK)
	game.queue_free()
	await process_frame
	print("ICE_MONSTER_MOTION_OK true travel, pause, saved state, real panic and retreat, recovered crew")
	quit(0)

func step(n:int)->void:
	for i in n:
		game.sim.advance(.05)
		game._process(0.)
func until(predicate:Callable,n:int)->bool:
	for i in n:
		if predicate.call():return true
		step(1)
	return predicate.call()
