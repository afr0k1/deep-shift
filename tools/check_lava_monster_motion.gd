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
	game.menu.mission_selected.emit("m17")
	game.sim.creature_audio_event.connect(func(cue,_cell):events.append(cue))
	# Published mission route: power and fence first, then real stock threshold.
	act("power_station",Vector2i(3,7))
	act("energy_fence",Vector2i(4,8))
	assert(game.sim.structures[Vector2i(4,8)].powered)
	for p in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2)]:act("dig",p)
	assert(until(func():return game.sim.crystals==9,2500))
	assert(game.sim.monsters.is_empty())
	act("dig",Vector2i(10,2))
	assert(until(func():return game.sim.stock_lava_ambushes[0].triggered,1100))
	assert(game.sim.crystals==10 and game.sim.monsters[0].state=="warning")
	# Show the true lava-den emergence from a verified revealed tile.
	assert(until(func():
		if not game.world._monster_models.has(0):return false
		var m:Node3D=game.world._monster_models[0]
		var sim_m:Dictionary=game.sim.monsters[0]
		return m.visible and sim_m.state=="roaming" and m.get_meta("rock_travel",0.)>.06 and game.sim.cells.get(Vector2i(roundi(sim_m.pos.x),roundi(sim_m.pos.y)))=="lava",250))
	var m:Node3D=game.world._monster_models[0]
	var before:float=m.get_meta("rock_travel")
	var body:Transform3D=m.get_node("Body").transform
	var rotation_before:float=m.rotation.y
	var heat:OmniLight3D=m.get_node("LavaHeat")
	var light_before:float=heat.light_energy
	var mat:ShaderMaterial=m.get_meta("lava_surface")
	var heat_time:float=mat.get_shader_parameter("heat_clock")
	assert(heat_time>0. and m.get_meta("species")=="lava")
	game.paused=true
	game._process(0.)
	for i in 12:
		game._process(.05)
		assert(m.get_node("Body").transform==body and m.rotation.y==rotation_before)
		assert(heat.light_energy==light_before and mat.get_shader_parameter("heat_clock")==heat_time)
	assert(m.get_meta("rock_travel")==before)
	game.paused=false
	step(2)
	assert(m.get_meta("rock_travel")>before and mat.get_shader_parameter("heat_clock")>heat_time)
	print("LAVA_MONSTER true lava movement ",game.sim.monsters[0].pos," stock ",game.sim.crystals)
	if DisplayServer.get_name()!="headless":
		var center:Vector3=m.position+Vector3(0,.52,0)
		game.world.cam.position=center+Vector3(-2.2,3.0,.07)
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
	assert(until(func():return game.sim.monsters[0].state=="retreating" and game.sim.monsters[0].repelled,200))
	m=game.world._monster_models[0]
	assert(m.get_meta("lava_recoil",0.)>0.0 and events.has("fence_shock"))
	assert(game.sim.crystals==10)
	step(5)
	if DisplayServer.get_name()!="headless":
		var center:Vector3=m.position+Vector3(0,.44,0)
		game.world.cam.position=center+Vector3(1.7,3.2,.1)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1].trim_suffix(".png")+"-fence.png")==OK)
	assert(until(func():return game.sim.monsters[0].state=="gone",240))
	assert(game.sim.monsters_repelled==1 and events.has("monster_roar") and events.has("lava_monster_step"))
	game.queue_free()
	await process_frame
	print("LAVA_MONSTER_MOTION_OK true lava travel, pause freezes heat/light, saved location, actual fence recoil and return")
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
