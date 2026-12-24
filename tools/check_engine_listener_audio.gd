extends SceneTree
const Game=preload("res://game/main.tscn")
const Campaign=preload("res://missions/campaign.gd")
const CUE="engine_light_loop"
var game:Node
var capture:AudioEffectCapture

func _initialize()->void:call_deferred("_test")
func _test()->void:
	assert(DisplayServer.get_name()!="headless")
	root.size=Vector2i(1280,720)
	capture=AudioEffectCapture.new();capture.buffer_length=30.
	game=Game.instantiate();root.add_child(game);await process_frame
	game.set_process(false);game.completed=Campaign.PLAYABLE.keys();game.menu.mission_selected.emit("m24")
	game._apply_graphics({"music_volume":0,"sound_volume":75})
	act("road",Vector2i(2,8));prep(300)
	act("power_station",Vector2i(2,7));prep(300)
	var pad:=Vector2i(2,9)
	act("teleport_pad",pad);prep(300)
	act("vehicle",pad)
	assert(until_prep(func():return rigs().size()==1,300))
	var a:int=rigs()[0]
	move(a,Vector2i(2,5));assert(until_prep(func():return arrived(a,Vector2i(2,5)),300))
	if game.sim.crystals<1:
		act("dig",Vector2i(5,11))
		assert(until_prep(func():return game.sim.crystals>=1,650),game.sim.message)
	act("vehicle",pad);assert(until_prep(func():return rigs().size()==2,350),game.sim.message)
	var b:int=rigs().filter(func(x):return x!=a)[0]
	assert(game.sim.workers[b].vehicle=="small_digger")
	game.world.focus_cell(Vector2i(2,8),8.,PI*.5)
	game.world.render(game.sim,.05);game.light_rig.render(game.sim,game.world.terrain_revision());game._sync_mine_foley(.05)
	assert(active().is_empty())
	# Observe only actual engine emitters to avoid attributing unrelated
	# cave ambience or monster sounds to the motor. The new bus is routed
	# straight into the unchanged Mine SFX bus at unity gain.
	AudioServer.add_bus()
	var monitor:=AudioServer.get_bus_count()-1
	AudioServer.set_bus_name(monitor,"Engine QA")
	AudioServer.set_bus_send(monitor,game.MACHINE_BUS)
	for slot in game._engine_loop_slots[CUE]:slot.voice.bus=&"Engine QA"
	AudioServer.add_bus_effect(monitor,capture)
	await process_frame
	var idle:float=await probe(.26)
	move(a,Vector2i(2,3));move(b,Vector2i(2,16))
	var both:=false
	for i in 200:
		tick()
		if active().size()==2 and active().all(func(s):return float(s.level)>.20):
			both=true;break
	print("DUAL_DIAG actual ",game.sim.workers[a].cell,"/",game.sim.workers[b].cell," slots ",game._engine_loop_slots[CUE]," paths ",game.sim.workers[a].path,"/",game.sim.workers[b].path)
	assert(both,"two real moving units must have two audible slots")
	var first:Dictionary=active().filter(func(s):return s.worker==a)[0]
	var second:Dictionary=active().filter(func(s):return s.worker==b)[0]
	assert(first.voice!=second.voice and absf(first.voice.position.x-second.voice.position.x)>90.)
	var both_level:float=await probe(.30)
	print("ENGINE_CAPTURE idle ",idle," dual ",both_level)
	assert(idle<.00005 and both_level>.002 and both_level<.65)
	assert(float(game._machine_levels[CUE])<=.821)
	var args:=OS.get_cmdline_user_args()
	game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
	await process_frame;await RenderingServer.frame_post_draw
	if args.size()>0 and args[-1].ends_with(".png"):
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	var survived:=false
	for i in 300:
		tick()
		if arrived(a,Vector2i(2,3)) and not first.voice.playing and second.voice.playing:
			survived=true;break
	assert(survived,"the first motor stops without cutting or restarting the second")
	assert(second.worker==b)
	var single:float=await probe(.30)
	assert(single>.002 and single<.65)
	# The remaining paid moving Digger is the actual selected vehicle.
	game.world.vehicle_pressed.emit(b);game._view_action("eye")
	assert(game.world.view_mode=="eye" and game.world.camera_worker==b)
	var center:Vector2=root.get_visible_rect().get_center()
	var before_eye:Dictionary=second
	var eye_valid:=false
	for k in 18:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05);game.hud.render(game.sim)
		var pos:Vector2=game.sim.workers[b].pos
		var point:=Vector3(pos.x,.25,pos.y)
		# Change only the listener, not any vehicle or simulation state.
		# Aim away from chassis to reproduce its near/frustum dropout.
		var saved:Transform3D=game.world.cam.global_transform
		game.world.cam.look_at_from_position(point+Vector3(0,1.3,-1),point+Vector3(0,1.3,-8))
		assert(not game.world.cam.is_position_in_frustum(point))
		game._sync_mine_foley(.05)
		game.world.cam.global_transform=saved
		eye_valid=second.voice.playing and second.worker==b and absf(second.voice.position.x-center.x)<2. and absf(second.voice.position.y-center.y)<2.
	assert(eye_valid and second.voice==before_eye.voice and active().size()==1,"own motor must survive listener/frustum switch")
	var eye_peak:float=await probe(1.0)
	assert(eye_peak>.002 and eye_peak<.65)
	print("ENGINE_EYE_OK retained same voice, center ",second.voice.position," peak ",eye_peak)
	game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
	await process_frame;await RenderingServer.frame_post_draw
	if args.size()>0 and args[-1].ends_with(".png"):
		assert(root.get_texture().get_image().save_png(args[-1].get_basename()+"-Eye.png")==OK)
	game._view_action("top");game.world.focus_cell(Vector2i(2,8),8.,PI*.5)
	game.hud.time_requested.emit("pause");game._sync_mine_foley(.05)
	assert(active().is_empty())
	await create_timer(.18).timeout
	var silent:=await probe(.24);assert(silent<.00005)
	game.hud.time_requested.emit("pause")
	for i in 300:
		tick()
		if arrived(b,Vector2i(2,16)) and active().is_empty():break
	assert(arrived(b,Vector2i(2,16)) and active().is_empty())
	game._apply_graphics({"sound_volume":0})
	assert(active().is_empty())
	print("DUAL_ENGINE_NATIVE_OK idle=",idle," dual=",both_level," survivor=",single," silent=",silent," distinct stereo positions and actual paid vehicles")
	quit()
func act(mode:String,c:Vector2i)->void:
	game.hud.select_mode(mode);game.world.tile_pressed.emit(c)
func move(i:int,c:Vector2i)->void:
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(i);game.world.ground_command.emit(c)
func arrived(i:int,c:Vector2i)->bool:return game.sim.workers[i].cell==c and game.sim.workers[i].state=="idle"
func rigs()->Array:
	var indices:Array=[]
	for i in game.sim.workers.size():
		if game.sim.workers[i].vehicle=="small_digger":indices.append(i)
	return indices
func active()->Array:return game._engine_loop_slots[CUE].filter(func(s):return s.voice.playing)
func prep(n:int)->void:
	for i in n:game.sim.advance(.05);game._update_fog()
	game.world.render(game.sim,.05);game.hud.render(game.sim)
func until_prep(check:Callable,n:int)->bool:
	for i in n:
		if check.call():
			game.world.render(game.sim,.05);game.hud.render(game.sim)
			return true
		game.sim.advance(.05);game._update_fog()
	game.world.render(game.sim,.05);game.hud.render(game.sim)
	return check.call()
func tick()->void:
	game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05);game._sync_mine_foley(.05);game.hud.render(game.sim)
func probe(window:float)->float:
	await create_timer(.30).timeout
	capture.clear_buffer();var dropped:=capture.get_discarded_frames()
	await create_timer(window).timeout
	assert(capture.get_discarded_frames()==dropped)
	var frames:=capture.get_buffer(capture.get_frames_available())
	assert(frames.size()>2000)
	var peak:=0.
	var left:=0.;var right:=0.
	for frame in frames:
		peak=maxf(peak,maxf(absf(frame.x),absf(frame.y)))
		left+=frame.x*frame.x;right+=frame.y*frame.y
	print("ENGINE_CAPTURE frames ",frames.size()," L/R ",sqrt(left/frames.size()),"/",sqrt(right/frames.size())," peak ",peak)
	return peak
