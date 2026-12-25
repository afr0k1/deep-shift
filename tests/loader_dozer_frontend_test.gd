extends SceneTree
## Use native campaign HUD, select the rig by projection and clear with RMB.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() != "headless": root.size=Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	if "clock-read" in OS.get_cmdline_user_args():
		await process_frame
		game.menu.continue_requested.emit()
		game.set_process(false);game._process(0.)
		var snapshot:=ConfigFile.new();assert(snapshot.load("user://super-transit-test.cfg")==OK)
		assert(game.current_id=="m24" and game.sim.elapsed_ticks==snapshot.get_value("proof","tick"))
		var site:=Vector2i(3,9)
		assert(game.sim.structures[site].powered)
		var ring:Node3D=game.world.buildings[site].node.find_child("TransitRing",true,false)
		assert(ring!=null and absf(angle_difference(ring.rotation.y,snapshot.get_value("proof","angle")))<.00001)
		_act(game,"dig",site);game.hud.structure_power_requested.emit();game._process(0.)
		assert(not game.sim.structures[site].powered and game.world.buildings[site].node.find_child("TransitRing",true,false)==null and not ring.is_visible_in_tree())
		_act(game,"dig",site);game.hud.structure_power_requested.emit();game._process(0.)
		ring=game.world.buildings[site].node.find_child("TransitRing",true,false)
		assert(game.sim.structures[site].powered and ring!=null and absf(angle_difference(ring.rotation.y,snapshot.get_value("proof","angle")))<.00001)
		print("SUPER_TRANSIT_COLD: powered angle restored exactly, dark ring absent, real repower at same clock")
		quit();return
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m24")
	game.set_process(false)
	var super_pad := Vector2i(3,9)
	var rubble := Vector2i(4,7)
	for order in [["power_station",3,7],["support_station",2,7],["teleport_pad",2,6],["upgrade",2,7],["energy_fence",4,8]]:
		_act(game,order[0],Vector2i(order[1],order[2]))
	_tick(game,105)
	_act(game,"dig",Vector2i(2,7))
	game.hud._transport_action.pressed.emit()
	_tick(game,100)
	for x in [5,6,7,9,11]:
		_act(game,"dig",Vector2i(x,11))
	_tick(game,265)
	assert(game.sim.cells[rubble] == "rubble" and game.sim.crystals >= 6)
	var goal: int = game.sim.delivered_crystals
	for tile in [Vector2i(4,9),Vector2i(4,10)]:
		for i in game.sim.workers.size():
			if game.sim.workers[i].cell in [tile,Vector2i(3,10),super_pad]:
				_act(game,"dig",game.sim.workers[i].cell)
				game.world.miner_pressed.emit(i)
				game.world.ground_command.emit(Vector2i(1,8))
				_tick(game,100)
		_act(game,"road",tile)
		assert(game.sim.roads.get(tile,false),"%s %s stock %s" % [tile,game.sim.message,game.sim.ore])
	_act(game,"super_teleport",super_pad)
	assert(game.sim.structures.get(super_pad,{}).has("super_facing"),game.sim.message)
	assert(game.sim.structures[super_pad].powered)
	# Validate the actual powered portal and local pause, not an isolated prop.
	game._process(0.0)
	# Since v241 the final ring is intentionally hidden until its
	# physical Super Teleport assembly completes on the simulation clock.
	for i in 100:
		if not game.world._assembly_jobs.has(super_pad):break
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05)
	assert(not game.world._assembly_jobs.has(super_pad))
	var pad: Node3D = game.world.buildings[super_pad].node
	var band: Node3D = pad.find_child("TransitRing",true,false)
	assert(band != null)
	assert(not band.is_processing())
	if "clock-write" in OS.get_cmdline_user_args():
		var clock_samples:Array=[]
		for recipe in [[.2,5],[1./30.,30],[.1,5]]:
			if clock_samples.size()==2:
				while game.speed<2.:game.hud.time_requested.emit("faster")
			var angle:float=band.rotation.y
			var clock:float=game.sim.elapsed_active_seconds()
			var tick:int=game.sim.elapsed_ticks
			for i in int(recipe[1]):game._process(float(recipe[0]))
			var delta:float=angle_difference(angle,band.rotation.y)
			var expected:float=(game.sim.elapsed_active_seconds()-clock)*.83/.8
			assert(absf(delta-expected)<.00001)
			clock_samples.append([game.sim.elapsed_ticks-tick,delta])
		assert(clock_samples.all(func(row):return row[0]==24 and is_equal_approx(row[1],.83)),str(clock_samples))
		while game.speed>1.:game.hud.time_requested.emit("slower")
		var angle:float=band.rotation.y
		var tick:int=game.sim.elapsed_ticks
		game._open_pause_menu()
		for i in 10:game._process(.1)
		await create_timer(.15).timeout
		assert(band.rotation.y==angle and game.sim.elapsed_ticks==tick)
		game._close_pause_menu()
		print("SUPER_TRANSIT_CLOCK: ",clock_samples," equal simulation-driven normal/2x, actual pause holds")
		var snapshot:=ConfigFile.new()
		snapshot.set_value("proof","tick",tick)
		snapshot.set_value("proof","angle",angle)
		assert(snapshot.save("user://super-transit-test.cfg")==OK)
		var key:=InputEventKey.new();key.keycode=KEY_F5;key.pressed=true
		game._unhandled_key_input(key)
		print("SUPER_TRANSIT_WRITE: powered genuine checkpoint ",tick," ring ",angle)
		quit();return
	# Keep the original route's exact gameplay clock; dedicated clock-write
	# verifies real motion at multiple speeds in an independent run.
	var angle:float=band.rotation.y
	game._open_pause_menu()
	game.world.render(game.sim,0.)
	assert(band.rotation.y==angle)
	game._close_pause_menu()
	_act(game,"dig",super_pad)
	game.hud.structure_power_requested.emit()
	game._process(0.0)
	assert(not game.sim.structures[super_pad].powered)
	var dark_pad: Node3D = game.world.buildings[super_pad].node
	assert(dark_pad.find_child("TransitRing",true,false)==null)
	var dark_mesh: MeshInstance3D = dark_pad.find_child("HeavyLoadingPlatform",true,false)
	for si in dark_mesh.mesh.get_surface_count():
		var material: Material = dark_mesh.mesh.surface_get_material(si)
		if material is StandardMaterial3D:
			assert(not material.emission_enabled)
	game.hud.save_requested.emit()
	game._show_menu()
	game.menu.continue_requested.emit()
	assert(not game.sim.structures[super_pad].powered)
	_act(game,"dig",super_pad)
	game.hud.structure_power_requested.emit()
	assert(game.sim.structures[super_pad].powered)
	_act(game,"vehicle_loader_dozer",super_pad)
	_tick(game,85)
	game._process(0.0)
	var index: int = game.sim.workers.find_custom(func(w): return w.vehicle == "loader_dozer")
	assert(index >= 0 and game.sim.workers[index].driver)
	var rig: Node3D = game.world.fleets[index]
	assert(rig.find_child("Blade",true,false) != null)
	for i in 4: assert(rig.find_child("Wheel%d" % i,true,false)!=null)
	assert(rig.find_child("TrackLeft",true,false)==null and rig.find_child("TrackRight",true,false)==null)
	var launch: Node3D = game.world.buildings[super_pad].node
	assert(launch.find_child("TransitRing",true,false) != null)
	assert(launch.find_child("HeavyLoadingPlatform",true,false).mesh.get_aabb().size.x>1.8)
	var args_landing:=OS.get_cmdline_user_args()
	if args_landing.has("--capture-landing") and DisplayServer.get_name()!="headless":
		game.hud.select_mode("dig")
		game.world.tile_pressed.emit(super_pad)
		var center:=Vector3(3.35,.20,9.5)
		game.world.cam.position=center+Vector3(2.2,7.0,-.8)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args_landing[-1])==OK)

	game.hud.select_mode("dig")
	var bounds: AABB = rig.get_meta("pick_bounds")
	var origin := rig.to_global(bounds.get_center())
	_focus(game,origin)
	_click(game,MOUSE_BUTTON_LEFT,game.world.cam.unproject_position(origin),true)
	assert(game._selected_vehicle == index)
	var pos := Vector3(rubble.x,0,rubble.y)
	_focus(game,pos)
	var screen: Vector2 = game.world.cam.unproject_position(pos)
	_click(game,MOUSE_BUTTON_RIGHT,screen,true)
	_click(game,MOUSE_BUTTON_RIGHT,screen,false)
	assert(game.sim.workers[index].state == "dozer_clearing" and game.sim.workers[index].target == rubble)
	game.hud.save_requested.emit()
	game._show_menu()
	game.menu.continue_requested.emit()
	assert(game.world.visible and game.sim.workers[index].state == "dozer_clearing")
	# Native continuation creates a fresh rig; assert real wheel movement and working scoop.
	game._process(0.0)
	rig=game.world.fleets[index]
	var wheels:Array=[]
	for i in 4: wheels.append(rig.find_child("Wheel%d" % i,true,false))
	var rotations:Array=[]
	for wheel in wheels: rotations.append(wheel.rotation.x)
	var boom:Node3D=rig.find_child("LoaderBoom",true,false)
	var rolled:=false
	var scooped:=false
	var actual_heap:=false
	var paused_scoop:=false
	var captured_scoop:=false
	var blade:Node3D=rig.find_child("Blade",true,false)
	var render_args:=OS.get_cmdline_user_args()
	var layer_count:int=game.sim.rubble_depth.get(rubble,1)
	var impacts:Array[int]=[]
	game.sim.mechanism_audio_event.connect(func(cue,cell):
		if cue=="dozer_settle":
			assert(cell==rubble)
			impacts.append(int(game.sim.rubble_depth.get(cell,0))))
	var impact_heard:=false
	var scrape_heard:=false
	var native_audio:=OS.get_cmdline_user_args().has("--verify-audio") and DisplayServer.get_name()!="headless"
	var audio_capture:=AudioEffectCapture.new()
	if native_audio:
		game._apply_graphics({"music_volume":0,"sound_volume":75})
		audio_capture.buffer_length=3
		AudioServer.add_bus_effect(0,audio_capture)
	for i in 440:
		game.sim.advance(.05)
		game._update_fog()
		game.world.render(game.sim,.05)
		if native_audio:
			game._sync_mine_foley(.05)
			var scraper:AudioStreamPlayer2D=game._extra_machine_players["dozer_scoop_loop"]
			if not impact_heard and not impacts.is_empty():
				var sample:AudioStream=game._sound_bank.get_stream("dozer_settle")
				var voices:Array=game._mechanism_voices.filter(func(v):return v.playing and v.stream==sample)
				assert(voices.size()==1)
				assert(sample.get_length()>.20 and sample.get_length()<.25)
				assert(voices[0].volume_db<0.0)
				audio_capture.clear_buffer()
				await create_timer(.14).timeout
				var peak_impact:=0.0
				for f in audio_capture.get_buffer(audio_capture.get_frames_available()):peak_impact=maxf(peak_impact,maxf(absf(f.x),absf(f.y)))
				assert(peak_impact>.007 and peak_impact<.5)
				impact_heard=true
				game._open_pause_menu()
				assert(not voices[0].playing)
				game._close_pause_menu()
				print("DOZER_IMPACT_NATIVE_OK actual spatial one shot peak ",peak_impact)

			if not scrape_heard and scraper.playing:
				assert(game.sim.workers[index].state=="dozer_clearing" and game.sim.workers[index].path.is_empty() and game.sim.workers[index].progress>0)
				assert(game._extra_machine_players["engine_heavy_loop"].playing)
				game._sync_mine_foley(.16)
				audio_capture.clear_buffer()
				await create_timer(.32).timeout
				var peak:=0.0
				for f in audio_capture.get_buffer(audio_capture.get_frames_available()):peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
				assert(peak>.008 and peak<.5)
				scrape_heard=true
				game._open_pause_menu()
				assert(not scraper.playing)
				game._close_pause_menu()
				print("DOZER_AUDIO_NATIVE_OK active engine and scrape: peak ",peak)
		if wheels.all(func(w): return absf(w.rotation.x-rotations[wheels.find(w)])>.01): rolled=true
		if absf(boom.rotation.x)>.04: scooped=true
		var heap:=rig.find_child("ScoopRubble",true,false) as Node3D
		if heap!=null and heap.is_visible_in_tree():
			assert(game.sim.workers[index].state=="dozer_clearing" and game.sim.workers[index].path.is_empty())
			assert(heap.get_parent().name=="Cargo" and heap.get_child_count()==12)
			actual_heap=true

		if not paused_scoop and absf(boom.rotation.x)>.15 and absf(blade.rotation.x)>.22:
			assert(game.sim.workers[index].state=="dozer_clearing" and game.sim.workers[index].path.is_empty())
			var pose:=Vector2(boom.rotation.x,blade.rotation.x)
			game._open_pause_menu()
			game.world.render(game.sim,.05)
			assert(Vector2(boom.rotation.x,blade.rotation.x)==pose)
			game._close_pause_menu()
			paused_scoop=true
			if render_args.has("--capture-scoop") and DisplayServer.get_name()!="headless":
				var center:Vector3=game.world.miners[index].global_position+Vector3(0,.27,0)
				game.world.cam.position=center+game.world.miners[index].global_basis*Vector3(2.4,3.8,2.4)
				game.world.cam.look_at(center+Vector3(0,.12,0))
				game.world.refresh_cutaway()
				await process_frame
				await RenderingServer.frame_post_draw
				assert(root.get_texture().get_image().save_png(render_args[-1])==OK)
				captured_scoop=true
		if game.sim.workers[index].state=="idle" and scooped and paused_scoop:break
	assert(actual_heap)
	assert(rolled and scooped and paused_scoop,"actual four-wheel travel, articulated scoop and real pause")
	for frame in 12: game.world.render(game.sim,.05)
	assert(is_zero_approx(boom.rotation.x) and is_zero_approx(blade.rotation.x))
	assert(not rig.find_child("ScoopRubble",true,false).visible)
	if render_args.has("--capture-scoop") and DisplayServer.get_name()!="headless": assert(captured_scoop)
	if native_audio:
		game._sync_mine_foley(.2)
		assert(scrape_heard and not game._extra_machine_players["dozer_scoop_loop"].playing)
	assert(game.sim.cells[rubble] == "floor" and not game.sim.rubble_depth.has(rubble))
	assert(impacts.size()==layer_count and impacts.back()==0)
	for j in impacts.size():assert(impacts[j]==layer_count-j-1)
	if native_audio:assert(impact_heard)

	assert(game.sim.delivered_crystals == goal and game.sim.workers[index].state == "idle")
	var args:=OS.get_cmdline_user_args()
	if args.has("--capture-portal") and args[-1].ends_with(".png") and DisplayServer.get_name()!="headless":
		# After real loader launch and clearing, highlight the actual portal in Hot Stuff.
		game._process(0.0)
		var center := Vector3(super_pad.x+.3,.38,super_pad.y+.5)
		game.world.cam.position=center+Vector3(2.2,6.3,-1.2)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	elif not args.has("--capture-scoop") and not args.has("--capture-landing") and not args.is_empty() and args[-1].ends_with(".png") and DisplayServer.get_name()!="headless":
		# Move away from the adjacent base/wall to a revealed floor by the
		# actual right-click order; preserve the real terrain and base.
		game.hud.select_mode("dig")
		game.world.vehicle_pressed.emit(index)
		for destination in [Vector2i(6,6),Vector2i(6,5),Vector2i(8,5),Vector2i(8,3),Vector2i(10,3)]:
			assert(game.sim.revealed.has(destination))
			game.world.ground_command.emit(destination)
			for i in 300:
				game.sim.advance(.05)
				game._update_fog()
				game.world.render(game.sim)
				if game.sim.workers[index].cell==destination and game.sim.workers[index].state=="idle": break
			assert(game.sim.workers[index].cell==destination)
		game._process(0.0)
		var center:Vector3=game.world.miners[index].global_position+Vector3(0,.35,0)
		game.world.cam.position=center+Vector3(2.0,5.4,-1.2)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1])==OK)
	print("LOADER_DOZER_FRONTEND_OK: Hot Stuff native pick, Heavy Teleport, RMB clear, articulated art, portal pause/off and save/resume")
	quit(0)

func _act(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _focus(game, point: Vector3) -> void:
	game.world.cam.position = point + Vector3(0,7,0.65)
	game.world.cam.look_at(point)

func _click(game, button: MouseButton, at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.position = at
	event.pressed = down
	game.world._unhandled_input(event)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0: game._update_fog()
	game._update_fog()
