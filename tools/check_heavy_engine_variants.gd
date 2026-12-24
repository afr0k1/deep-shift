extends SceneTree

const Game := preload("res://game/main.tscn")
const Sim := preload("res://game/mine_sim.gd")
const Save := preload("res://game/mission_save.gd")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name()!="headless": root.size=Vector2i(1280,720)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m24")
	var super_pad := Vector2i(3,9)
	var support := Vector2i(2,7)
	for order in [["reinforce",5,7],["power_station",3,7],["support_station",2,7],["teleport_pad",2,6],["upgrade",2,7],["energy_fence",4,8]]:
		_action(game,order[0],Vector2i(order[1],order[2]))
	_tick(game,105)
	_action(game,"dig",support)
	game.hud._transport_action.pressed.emit()
	for seam in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(10,2),
			Vector2i(12,2),Vector2i(3,4),Vector2i(5,4),Vector2i(7,4)]:
		_action(game,"dig",seam)
	_tick(game,685)
	assert(game.sim.crystals >= 8 and game.sim.workers.any(func(w): return w.get("driver",false)))
	for i in game.sim.workers.size():
		if game.sim.workers[i].cell == super_pad:
			game.world.miner_pressed.emit(i)
			game.world.ground_command.emit(Vector2i(1,8))
			_tick(game,120)
	for tile in [Vector2i(4,9),Vector2i(4,10)]:
		for i in game.sim.workers.size():
			if game.sim.workers[i].cell in [tile,Vector2i(3,10),super_pad]:
				_action(game,"dig",game.sim.workers[i].cell)
				game.world.miner_pressed.emit(i)
				game.world.ground_command.emit(Vector2i(1,8))
				_tick(game,100)
		_action(game,"road",tile)
		assert(game.sim.roads.get(tile,false),"%s %s stock %s" % [tile,game.sim.message,game.sim.ore])
	_action(game,"super_teleport",super_pad)
	assert(game.sim.structures.get(super_pad,{}).has("super_facing"),game.sim.message)
	assert(game.sim.structures.get(super_pad,{}).get("powered",false),"%s %s" % [game.sim.message,game.sim.structures])
	_action(game,"vehicle_chrome_crusher",super_pad)
	assert(not game.sim.workers.any(func(w): return w.boarding_vehicle == "chrome_crusher"))
	_action(game,"upgrade",super_pad)
	_action(game,"vehicle_chrome_crusher",super_pad)
	_tick(game,125)
	var index: int = game.sim.workers.find_custom(func(w): return w.vehicle == "chrome_crusher")
	assert(index >= 0 and game.sim.structures[super_pad].level == 2 and game.sim.workers[index].driver,
		"crusher unavailable: %s (%d crystals; structure %s)" % [game.sim.message,game.sim.crystals,game.sim.structures.get(super_pad,{})])
	var workshop := Vector2i(4,7)
	var bay := Vector2i(4,6)
	# Open the actual ore deposits and route one powered workshop beside the plant.
	for cell in [Vector2i(7,6),Vector2i(11,6),Vector2i(5,11),Vector2i(6,11),Vector2i(7,11),
			Vector2i(9,11),Vector2i(11,11),Vector2i(4,16),Vector2i(7,16),Vector2i(13,5),Vector2i(11,4)]:
		_action(game,"dig",cell)
	_tick(game,700)
	for cell in [Vector2i(7,6), Vector2i(11,6),Vector2i(16,5)]:
		_action(game,"collect",cell)
	_tick(game,280)
	# Move crew away from the roads while building the service route.
	for i in game.sim.workers.size():
		if game.sim.workers[i].cell in [Vector2i(3,6),bay] and game.sim.workers[i].vehicle=="":
			game.hud.select_mode("dig");game.world.miner_pressed.emit(i)
			game.world.ground_command.emit(Vector2i(2,5));_tick(game,80)
	for road in [Vector2i(3,6),bay]:
		_action(game,"road",road)
		assert(game.sim.roads.get(road,false),"road %s: %s %s" % [road,game.sim.message,game.sim.roads])
	game.hud.select_mode("upgrade_station")
	while game._dock_facing!=Vector2i.UP: game.hud.dock_orientation_requested.emit()
	_action(game,"upgrade_station",workshop)
	assert(game.sim.structures.get(workshop,{}).get("powered",false),game.sim.message)
	_action(game,"dig",support)
	game.hud._transport_action.pressed.emit()
	_tick(game,100)
	_move(game,index,Vector2i(3,5))
	_action(game,"vehicle_grinder",super_pad)
	_tick(game,150)
	var grinder: int = game.sim.workers.find_custom(func(w): return w.vehicle=="granite_grinder")
	assert(grinder>=0,game.sim.message)
	# Both machines are genuinely paid campaign units, not spawned sound props.
	assert(DisplayServer.get_name()!="headless")
	game._apply_graphics({"music_volume":0,"sound_volume":75,"quality":"low"})
	game.world.focus_cell(Vector2i(4,7),7.8,PI*.5)
	game._process(0.)
	var calls:Array[Vector2i]=[]
	game.world.grinder_footfall.connect(func(_index,cell):calls.append(cell))
	var slots:Array=game._engine_loop_slots["engine_heavy_loop"]
	var probes:Array[AudioEffectCapture]=[]
	for j in slots.size():
		var bus:=AudioServer.get_bus_count();AudioServer.add_bus()
		AudioServer.set_bus_name(bus,"HeavyQA"+str(j));AudioServer.set_bus_send(bus,game.MACHINE_BUS)
		var cap:=AudioEffectCapture.new();cap.buffer_length=30.
		AudioServer.add_bus_effect(bus,cap);probes.append(cap)
		slots[j].voice.bus=AudioServer.get_bus_name(bus)
	var foot_bus:=AudioServer.get_bus_count();AudioServer.add_bus()
	AudioServer.set_bus_name(foot_bus,"FootQA");AudioServer.set_bus_send(foot_bus,game.SFX_BUS)
	var foot_capture:=AudioEffectCapture.new();foot_capture.buffer_length=30.
	AudioServer.add_bus_effect(foot_bus,foot_capture)
	for voice in game._mechanism_voices:voice.bus=&"FootQA"
	var id_a:=-1;var id_b:=-1
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game.world.ground_command.emit(Vector2i(10,5))
	game.world.vehicle_pressed.emit(grinder);game.world.ground_command.emit(Vector2i(8,5))
	for i in 200:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05);game._sync_mine_foley(.05);game.hud.render(game.sim)
		id_a=slots.find_custom(func(slot):return slot.worker==index and slot.voice.playing and slot.level>.08)
		id_b=slots.find_custom(func(slot):return slot.worker==grinder and slot.voice.playing and slot.level>.08)
		if id_a>=0 and id_b>=0 and calls.size()>=2 and game._mechanism_voices.any(func(v):return v.playing and v.stream==game._sound_bank.get_stream("walker_foot")):break
	assert(id_a>=0 and id_b>=0 and id_a!=id_b and calls.size()>=2,str([id_a,id_b,calls]))
	var crusher_voice:AudioStreamPlayer2D=slots[id_a].voice
	var walker_voice:AudioStreamPlayer2D=slots[id_b].voice
	assert(crusher_voice.stream==game._sound_bank.get_stream("engine_crusher_loop") and walker_voice.stream==game._sound_bank.get_stream("engine_walker_loop"))
	assert(crusher_voice.stream!=walker_voice.stream and absf(crusher_voice.position.x-walker_voice.position.x)>10.)
	var walker_stream:=walker_voice.stream as AudioStreamWAV
	var crusher_stream:=crusher_voice.stream as AudioStreamWAV
	for stream in [walker_stream,crusher_stream]:
		assert(stream.format==AudioStreamWAV.FORMAT_16_BITS and stream.loop_mode==AudioStreamWAV.LOOP_FORWARD and stream.loop_end==110250)
		assert(stream.data.slice(0,4)==stream.data.slice(stream.data.size()-4))
	await process_frame
	await create_timer(.30).timeout
	for probe in probes:probe.clear_buffer()
	await create_timer(.8).timeout
	var w_peak:=_peak(probes[id_b]);var c_peak:=_peak(probes[id_a])
	assert(w_peak>.003 and c_peak>.003 and w_peak<.25 and c_peak<.25)
	var foot_peak:=_peak(foot_capture)
	assert(foot_peak>.0005 and foot_peak<.35,str(foot_peak))
	game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim)
	await process_frame;await RenderingServer.frame_post_draw
	var args:=OS.get_cmdline_user_args()
	if args.size()>0 and args[-1].ends_with(".png"):assert(root.get_texture().get_image().save_png(args[-1])==OK)
	# The actual driver's feet and motor should remain local and centered
	# even when the camera is inside the vehicle and its point is off-screen.
	game.world.vehicle_pressed.emit(grinder);game._view_action("eye")
	assert(game.world.view_mode=="eye" and game.world.camera_worker==grinder)
	var center:Vector2=root.get_visible_rect().get_center()
	var local_count:=calls.size()
	var centered:=false
	for i in 100:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05);game._sync_mine_foley(.05)
		if calls.size()>local_count and game._mechanism_voices.any(func(v):return v.playing and v.stream==game._sound_bank.get_stream("walker_foot") and v.position.distance_to(center)<1.):
			centered=true
		if centered and walker_voice.playing and walker_voice.position.distance_to(center)<14.:break
	assert(centered and walker_voice.playing and walker_voice.position.distance_to(center)<14.,str([centered,walker_voice.playing,walker_voice.position,center,calls.size(),local_count]))
	game._view_action("top");game.world.focus_cell(Vector2i(4,7),7.8,PI*.5)
	var prior:=calls.size()
	game.hud.time_requested.emit("pause");game._sync_mine_foley(.05)
	for i in 3:game._process(.05)
	assert(not crusher_voice.playing and not walker_voice.playing and prior==calls.size())
	game.hud.time_requested.emit("pause")
	for i in 1500:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05);game._sync_mine_foley(.05)
		if game.sim.workers[index].state=="idle" and game.sim.workers[grinder].state=="idle" and slots.all(func(slot):return not slot.voice.playing):break
	assert(game.sim.workers[index].state=="idle" and game.sim.workers[grinder].state=="idle")
	prior=calls.size()
	for i in 15:
		game.sim.advance(.05);game.world.render(game.sim,.05);game._sync_mine_foley(.05)
	assert(prior==calls.size() and slots.all(func(slot):return not slot.voice.playing))
	print("HEAVY_ENGINE_VARIANTS_NATIVE_OK distinct actual paid motors peak=",w_peak,"/",c_peak," foot=",foot_peak," real step contacts=",prior)
	quit(0)

func _peak(probe:AudioEffectCapture)->float:
	assert(probe.get_discarded_frames()==0)
	var frames:=probe.get_buffer(probe.get_frames_available())
	assert(frames.size()>2000)
	var peak:=0.
	for sample in frames:peak=maxf(peak,maxf(absf(sample.x),absf(sample.y)))
	return peak

func _action(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _move(game, index: int, cell: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	game.world.ground_command.emit(cell)
	for i in 1500:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].cell==cell and game.sim.workers[index].state=="idle":break
	assert(game.sim.workers[index].cell==cell and game.sim.workers[index].state=="idle")

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
