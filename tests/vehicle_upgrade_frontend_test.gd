extends SceneTree
## The actual Hot Stuff scenario, including click selection and workshop routing.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Sim := preload("res://game/mine_sim.gd")
const Save := preload("res://game/mission_save.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() != "headless":
		root.size = Vector2i(1280,720)
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m24")
	game.set_process(false)
	var audio_check:=(OS.get_cmdline_user_args().has("--verify-audio") or OS.get_cmdline_user_args().has("--workshop")) and DisplayServer.get_name()!="headless"
	var events:Array[String]=[]
	game.sim.mechanism_audio_event.connect(func(cue,_cell):events.append(cue))
	var capture:=AudioEffectCapture.new()
	if audio_check:
		capture.buffer_length=8
		AudioServer.add_bus_effect(0,capture)
		game._apply_graphics({"music_volume":0,"sound_volume":75})
	# Previously saved m24 snapshots retained the false mission flag.
	var old_data:Dictionary=Save.read_slot("res://tests/fixtures/pre_classic_grinder_m24_v31.rrs")
	assert(not old_data.is_empty())
	# A genuine legacy slot may already have the parking flag. Keep the
	# historical test of a parking-disabled snapshot using its old profile.
	old_data.state.vehicle_parking=false
	old_data.state.parked_vehicles.clear()
	assert(Save._write_data(old_data,Save.SLOT)==OK)
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m24" and not game.sim.vehicle_parking and game.sim.parked_vehicles.is_empty())
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m24")
	assert(game.sim.vehicle_parking and game.sim.oxygen_remaining == 235.0)
	assert("chrome_crusher" not in Sim.PARKABLE and "chrome_crusher" in Sim.RETURNABLE)
	var pad := Vector2i(1,8)
	var workshop := Vector2i(2,7)
	_act(game,"power_station",Vector2i(3,7))
	_act(game,"support_station",Vector2i(2,8))
	_act(game,"upgrade",Vector2i(2,8))
	_act(game,"reinforce",Vector2i(5,7))
	_tick(game,120)
	# Service faces north. Clear the initial miner off the connector, then
	# use the ordinary native road and rotation commands.
	game.hud.select_mode("dig")
	var connector:=Vector2i(3,6)
	for i in game.sim.workers.size():
		if game.sim.workers[i].cell==connector:
			game.world.miner_pressed.emit(i)
			game.world.ground_command.emit(Vector2i(1,5))
			_tick(game,45)
	for tile in [connector,Vector2i(2,6)]:
		_act(game,"road",tile)
		assert(game.sim.roads.get(tile,false),game.sim.message)
	game.hud.select_mode("upgrade_station")
	while game._dock_facing!=Vector2i.UP: game.hud.dock_orientation_requested.emit()
	_act(game,"upgrade_station",workshop)
	assert(game.sim.structures.get(workshop,{}).get("workshop_facing")==Vector2i.UP,game.sim.message)
	for cell in [Vector2i(3,4),Vector2i(5,4),Vector2i(7,4),Vector2i(9,4),Vector2i(11,4),Vector2i(5,11),Vector2i(6,11),Vector2i(7,11),Vector2i(9,11),Vector2i(11,11),Vector2i(7,6)]:
		_act(game,"dig",cell)
	_tick(game, 1020)
	assert(game.sim.structures[workshop].powered and game.sim.ore >= 19 and game.sim.crystals >= 4,"stock %s %s power %s roads %s plant %s" % [game.sim.ore,game.sim.crystals,game.sim.structures[workshop],game.sim.roads,game.sim.structures[Vector2i(3,7)]])
	_act(game,"teleport_pad",pad)
	_act(game,"vehicle_truck",pad)
	_act(game,"dig",Vector2i(1,4))
	_tick(game,220)
	var truck: int = game.sim.workers.find_custom(func(w): return w.vehicle == "small_truck")
	assert(truck >= 0)
	game._process(0.0)
	var rig: Node3D = game.world.fleets[truck]
	game.world.cam.position = rig.global_position + Vector3(2,3,2)
	game.world.cam.look_at(rig.global_position + Vector3(0,0.42,0))
	var bounds: AABB = rig.get_meta("pick_bounds")
	var screen: Vector2 = game.world.cam.unproject_position(rig.to_global(bounds.get_center()))
	var click := InputEventMouseButton.new()
	click.position = screen
	click.pressed = true
	click.button_index = MOUSE_BUTTON_LEFT
	game.world._unhandled_input(click)
	assert(game._selected_vehicle == truck and game.hud._vehicle_action.visible)
	var before: int = game.sim.ore
	game.hud._vehicle_action.pressed.emit()
	assert(game.hud._vehicle_action.disabled and game.sim.ore == before - 5)
	if audio_check:assert(not game._extra_machine_players["workshop_hoist_loop"].playing)
	# Observe a real workshop job, not a stand-alone model preview.
	for i in 200:
		game.sim.advance(.05)
		game._update_fog()
		if game.sim.workers[truck].state=="upgrading_vehicle" and game.sim.workers[truck].path.is_empty() and game.sim.workers[truck].progress>.35: break
	assert(game.sim.workers[truck].state=="upgrading_vehicle" and game.sim.workers[truck].target==workshop and game.sim.workers[truck].cell==Vector2i(2,6))
	game._process(0.0)
	var hoist:Node3D=game.world.buildings[workshop].node.get_node("WorkshopHoist")
	var magnet:Node3D=hoist.get_node("PickupMagnet")
	assert(absf(magnet.global_position.x-2)<.01 and absf(magnet.global_position.z-6)<.01 and magnet.position.y<.70)
	if audio_check:
		var center:=Vector3(workshop.x,.52,workshop.y-.5)
		game.world.cam.position=center+Vector3(-2.5,4.2,-2.1)
		game.world.cam.look_at(center)
		game._sync_mine_foley(.2)
		var hoist_audio:AudioStreamPlayer2D=game._extra_machine_players["workshop_hoist_loop"]
		assert(hoist_audio.playing)
		capture.clear_buffer()
		await create_timer(.36).timeout
		var peak:=0.0
		for f in capture.get_buffer(capture.get_frames_available()):peak=maxf(peak,maxf(absf(f.x),absf(f.y)))
		assert(peak>.004 and peak<.5)
		# Switch actual station off via its inspection; no simulated work sound.
		_act(game,"dig",workshop)
		game.hud.structure_power_requested.emit()
		assert(not game.sim.structures[workshop].powered)
		game._sync_mine_foley(.2)
		assert(not hoist_audio.playing)
		game.hud.structure_power_requested.emit()
		assert(game.sim.structures[workshop].powered)
		game._sync_mine_foley(.2)
		assert(hoist_audio.playing)
		game._open_pause_menu()
		assert(not hoist_audio.playing)
		game._close_pause_menu()
		game._sync_mine_foley(.2)
		assert(hoist_audio.playing)
		game.world.vehicle_pressed.emit(truck)
		print("WORKSHOP_AUDIO_NATIVE_OK active hoist and power/pause gating, peak ",peak)
	var capture_args:=OS.get_cmdline_user_args()
	if "--workshop" in capture_args and DisplayServer.get_name()!="headless":
		game._process(0.0)
		var center:=Vector3(workshop.x,.52,workshop.y-.5)
		game.world.cam.position=center+Vector3(-2.5,4.2,-2.1)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(capture_args[-1])==OK)
	# Reset camera-independent checkpoint while the truck is still upgrading.
	game.hud.save_requested.emit()
	assert(Save.read_slot().version==Save.LAVA_MEAL_VERSION)
	var saved_progress:float=game.sim.workers[truck].progress
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.sim.workers[truck].state=="upgrading_vehicle" and is_equal_approx(game.sim.workers[truck].progress,saved_progress))
	assert(events.count("workshop_lock")==0)
	if audio_check:
		assert(not game._mechanism_voices.any(func(v):return v.playing))
		game._sync_mine_foley(.2)
		assert(game._extra_machine_players["workshop_hoist_loop"].playing)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(truck)
	_tick(game,160)
	game._process(0.0)
	rig=game.world.fleets[truck]
	assert(game.hud._vehicle_upgraded and game.sim.workers[truck].vehicle_upgraded)
	assert(events.count("workshop_lock")==1)
	if audio_check:
		game._sync_mine_foley(.2)
		assert(not game._extra_machine_players["workshop_hoist_loop"].playing)
	var tip := rig.find_child("TipBed",true,false) as Node3D
	assert(tip.has_node("FieldUpgrade") and not tip.get_node("TipBedGeometry").visible)
	var kit := tip.get_node("FieldUpgrade") as MeshInstance3D
	assert(kit.mesh.get_aabb().size.x < .67 and kit.mesh.get_aabb().end.y < .26)
	var kit_bounds := kit.mesh.get_aabb()
	assert(kit_bounds.position.x < -.28 and kit_bounds.end.x > .28)
	assert(game.world._vehicle_selector.visible)
	_act(game,"vehicle",pad)
	_tick(game,160)
	var digger: int = game.sim.workers.find_custom(func(w): return w.vehicle == "small_digger")
	assert(digger >= 0)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(digger)
	game._process(0.0)
	var digger_rig: Node3D = game.world.fleets[digger]
	assert(digger_rig.find_child("Wheel4",true,false) == null)
	assert(digger_rig.find_child("BitCenter",true,false) == null)
	assert(not game.hud._vehicle_action.disabled)
	assert(game.hud._engine_action.visible and game.hud._engine_action.text=="За 10 руды")
	var budget:int=game.sim.ore
	# Explicit controlled QA budget for two independent paid installations.
	game.sim.ore=maxi(25,budget)
	budget=game.sim.ore
	game.hud._vehicle_action.pressed.emit()
	assert(game.sim.ore==budget-10)
	_tick(game,200)
	game._process(0.0)
	assert(game.hud._vehicle_upgraded and game.sim.workers[digger].vehicle_upgraded)
	assert(game.world.fleets[digger].find_child("Bit",true,false).has_node("FieldUpgrade"))
	assert(game.world.fleets[digger].find_child("BitRight",true,false).has_node("FieldUpgrade"))
	assert(digger_rig.find_child("BitCenter",true,false).is_visible_in_tree() and digger_rig.find_child("Wheel4",true,false)==null)
	assert(not game.sim.workers[digger].has("engine_upgraded"))
	var before_engine:float=game.sim._dig_duration({"vehicle":"small_digger","target":Vector2i(10,6),"vehicle_upgraded":true})
	_move_clear(game,digger,Vector2i(3,5))
	var base_time:=_move_clear(game,digger,Vector2i(4,5))
	var digger_args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not digger_args.is_empty() and digger_args[-1].ends_with(".png"):
		_move_clear(game,digger,Vector2i(7,3))
		_move_clear(game,digger,Vector2i(8,3))
		game.world.vehicle_pressed.emit(digger)
		game._process(0.0)
		var center:Vector3=game.world.fleets[digger].global_position
		game.world.cam.fov=40
		game.world.cam.position=center+game.world.miners[digger].global_basis*Vector3(-1.85,1.85,2.45)
		game.world.cam.look_at(center+Vector3(0,.35,0))
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(digger_args[-1].get_basename()+"-DrillOnly.png")==OK)
	_move_clear(game,digger,Vector2i(3,5))
	game.world.vehicle_pressed.emit(digger);game._process(0.0)
	# Order separately, cancel, then continue actual pending fit.
	budget=game.sim.ore
	game.hud._engine_action.pressed.emit()
	assert(game.sim.ore==budget-10 and game.sim.workers[digger].engine_upgrade_pending)
	game._process(0.0);game.hud._engine_action.pressed.emit()
	assert(game.sim.ore==budget and not game.sim.workers[digger].has("engine_upgrade_pending"))
	game._process(0.0);game.hud._engine_action.pressed.emit()
	assert(game.sim.ore==budget-10)
	for _frame in 200:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[digger].path.is_empty() and game.sim.workers[digger].progress>.2:break
	game._process(0.0)
	var wheel_prop:=game.world.buildings[workshop].node.get_node_or_null("WorkshopHoist/PickupMagnet/SuspendedEngineKit") as Node3D
	assert(wheel_prop!=null and wheel_prop.is_visible_in_tree())
	game.hud.save_requested.emit();assert(Save.read_slot().state.workers[digger].engine_upgrade_pending)
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	_tick(game,200);game.world.vehicle_pressed.emit(digger);game._process(0.0)
	digger_rig=game.world.fleets[digger]
	assert(game.sim.workers[digger].engine_upgraded and game.sim.workers[digger].vehicle_upgraded)
	assert(is_equal_approx(before_engine,game.sim._dig_duration({"vehicle":"small_digger","target":Vector2i(10,6),"vehicle_upgraded":true,"engine_upgraded":true})))
	_check_digger_kit(digger_rig)
	_move_clear(game,digger,Vector2i(3,5))
	var upgraded_time:=_move_clear(game,digger,Vector2i(4,5))
	assert(base_time>.78 and base_time<.9 and upgraded_time>.38 and upgraded_time<.48,"%s -> %s" % [base_time,upgraded_time])
	print("DIGGER_ENGINE_TIMING_OK ",base_time," -> ",upgraded_time)
	if DisplayServer.get_name()!="headless" and not digger_args.is_empty() and digger_args[-1].ends_with(".png"):
		_move_clear(game,digger,Vector2i(7,3))
		_move_clear(game,digger,Vector2i(8,3))
		game.world.vehicle_pressed.emit(digger)
		game._process(0.0)
		var center:Vector3=game.world.fleets[digger].global_position
		game.world.cam.fov=40
		game.world.cam.position=center+game.world.miners[digger].global_basis*Vector3(-1.85,1.85,2.45)
		game.world.cam.look_at(center+Vector3(0,.35,0))
		game.world.refresh_cutaway()
		await process_frame
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(digger_args[-1])==OK)
	# Third independent kit must coexist with both paid mechanical upgrades.
	game.sim.ore=maxi(5,game.sim.ore)
	game.world.vehicle_pressed.emit(digger)
	game._process(0.0)
	budget=game.sim.ore
	assert(game.hud._scanner_action.text=="За 5 руды")
	game.hud._scanner_action.pressed.emit()
	assert(game.sim.ore==budget-5 and game.sim.workers[digger].scanner_upgrade_pending)
	_tick(game,250);game.world.vehicle_pressed.emit(digger);game._process(0.0)
	assert(game.sim.workers[digger].vehicle_scanner and game.sim.workers[digger].engine_upgraded and game.sim.workers[digger].vehicle_upgraded)
	assert(Save.capture("m24",game.sim).version==Save.LAVA_MEAL_VERSION and Save._validate(Save.capture("m24",game.sim)))
	rig=game.world.fleets[truck]
	tip=rig.find_child("TipBed",true,false)
	digger_rig=game.world.fleets[digger]
	var middle := digger_rig.find_child("Wheel4",true,false) as Node3D
	var rotation_before := middle.rotation.x
	game.world._roll_road_wheels(digger_rig,.10,.1575)
	assert(not is_equal_approx(middle.rotation.x,rotation_before))
	assert(game.sim.vehicle_parking and game.sim.goal == 45 and game.sim.stored_crystal_goal)
	assert(game.sim.vehicle_return_value(truck) == 2 and game.sim.vehicle_return_value(digger) == 1)
	# Load the actual truck from a newly dug native crystal wall, without artificial cargo.
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(not game.sim.auto_collect)
	var seam := Vector2i(4,2)
	assert(game.sim.revealed.has(seam))
	game.world.vehicle_pressed.emit(truck)
	game.world.ground_command.emit(Vector2i(4,3))
	for _frame in 240:
		game.sim.advance(0.05)
		if game.sim.workers[truck].cell == Vector2i(4,3) and game.sim.workers[truck].state == "idle":
			break
	assert(game.sim.workers[truck].cell == Vector2i(4,3))
	_act(game,"dig",seam)
	for _frame in 240:
		game.sim.advance(0.05)
		if game.sim.piles.has(seam):
			break
	assert(game.sim.piles.has(seam))
	_act(game,"collect",seam)
	game.sim.advance(0.05)
	for _frame in 240:
		game.sim.advance(0.05)
		if not game.sim.workers[truck].cargo_units.is_empty():
			break
	assert(game.sim.workers[truck].cargo_units == ["crystal"])
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(truck)
	game._process(0.0)
	assert(game.hud._parking_action.visible and game.hud._parking_action.disabled and not game.sim.can_return_vehicle(truck))
	var group := tip.get_node("ExtendedLoad") as Node3D
	assert(group != null and group.get_child(0).visible and group.get_child(0).get_child(1).visible)
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and not args.is_empty() and args[0].ends_with(".png") and not "--digger" in args:
		var center := rig.global_position
		game.world.cam.fov = 40
		game.world.cam.position = center+game.world.miners[truck].global_basis*Vector3(-2.10,2.25,2.55)
		game.world.cam.look_at(center+Vector3(0,.30,0))
		game.world.refresh_cutaway()
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[0]) == OK)

	var loaded: Vector2i = game.sim.workers[truck].cell
	game.sim.request_dismount(truck)
	assert(not game.sim.parked_vehicles.has(loaded) and game.sim.workers[truck].vehicle == "small_truck" and game.sim.workers[truck].cargo_units == ["crystal"])
	# Drive the actual delivery through rendered frames, so the tipper
	# cannot be validated by a synthetic cargo flag or a wall-clock sleep.
	var dump_seen:=false
	var released:=false
	var lowered:=false
	var dumped_stock:=-1
	var before_dump:=events.count("truck_dump")
	for frame in 480:
		game.sim.advance(.05)
		game._update_fog()
		game.world.render(game.sim,.05)
		if events.count("truck_dump")>before_dump and not dump_seen and tip.rotation.x<-.55:
			assert(game.sim.workers[truck].cargo_units.is_empty())
			assert(rig.has_meta("dump_units") and group.get_child(0).visible)
			dump_seen=true
			dumped_stock=game.sim.delivered_crystals
			var pose:=tip.rotation.x
			game._open_pause_menu()
			game.world.render(game.sim,.05)
			assert(tip.rotation.x==pose and rig.has_meta("dump_units"))
			game._close_pause_menu()
			game.hud.save_requested.emit()
			if args.has("--dump") and DisplayServer.get_name()!="headless":
				var center:=rig.global_position
				game.world.cam.fov=40
				game.world.cam.position=center+game.world.miners[truck].global_basis*Vector3(-2.2,3.0,-2.5)
				game.world.cam.look_at(center+Vector3(0,.35,0))
				game.world.refresh_cutaway()
				await process_frame
				await RenderingServer.frame_post_draw
				assert(root.get_texture().get_image().save_png(args[-1])==OK)
		if dump_seen and not rig.has_meta("dump_units") and not group.get_child(0).visible and tip.rotation.x<-.4: released=true
		if released and not rig.has_meta("dump_start") and absf(tip.rotation.x)<.001:
			lowered=true
			break
	assert(dump_seen and released and lowered,"actual lift, discharge and controlled return")
	assert(game.sim.workers[truck].cargo_units.is_empty() and game.sim.workers[truck].state=="idle")
	assert(events.count("truck_dump")==before_dump+1 and game.sim.delivered_crystals==dumped_stock)
	# Restore the snapshot taken while the hopper was raised. Inventory is
	# already deposited, and the fresh rig must not replay transient cargo.
	game._show_menu()
	game.menu.continue_requested.emit()
	game._process(0.0)
	rig=game.world.fleets[truck]
	tip=rig.find_child("TipBed",true,false)
	assert(game.sim.workers[truck].cargo_units.is_empty() and is_zero_approx(tip.rotation.x))
	assert(not rig.has_meta("dump_units") and not rig.has_meta("dump_start"))
	assert(events.count("truck_dump")==before_dump+1 and game.sim.delivered_crystals==dumped_stock)
	print("TRUCK_DUMP_NATIVE_OK actual crystal, raised dwell, pause, release, lowering, mid-dump save without replay")

	var truck_bay := Vector2i(5,8)
	var digger_bay := Vector2i(3,10)
	for pair in [[truck,truck_bay],[digger,digger_bay]]:
		var ix: int = pair[0]
		var bay: Vector2i = pair[1]
		game.hud.select_mode("dig")
		game.world.vehicle_pressed.emit(ix)
		game.world.ground_command.emit(bay)
		_tick(game,80)
		game._process(0.0)
		assert(game.sim.workers[ix].cell == bay and game.sim.workers[ix].state == "idle")
		assert(game.hud._parking_action.visible and not game.hud._parking_action.disabled)
		if game.sim.workers[ix].vehicle == "small_digger" and "--digger" in args and DisplayServer.get_name() != "headless" and args[0].ends_with(".png"):
			var mounted: Node3D = game.world.fleets[ix]
			var center := mounted.global_position
			game.world.cam.fov = 40
			game.world.cam.position = center+game.world.miners[ix].global_basis*Vector3(-1.9,1.8,2.3)
			game.world.cam.look_at(center+Vector3(0,.35,0))
			game.world.refresh_cutaway()
			await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[0]) == OK)
		var tick: int = game.sim.elapsed_ticks
		var air: float = game.sim.oxygen_remaining
		var paid: int = game.sim.vehicle_return_value(ix)
		var kind: String = game.sim.workers[ix].vehicle
		game.hud._parking_action.pressed.emit()
		var expected:Dictionary={"kind":kind,"upgraded":true,"vehicle_paid_crystals":paid}
		if kind=="small_digger":
			expected["engine_upgraded"]=true
			expected["vehicle_scanner"]=true
		assert(game.sim.parked_vehicles[bay]==expected)
		game._process(0.0)
		if kind == "small_digger": _check_digger_kit(game.world.parked[bay])
		assert(game.sim.workers[ix].vehicle.is_empty() and game.sim.vehicle_return_value(ix) == 0)
		assert(game.sim.elapsed_ticks == tick and game.sim.oxygen_remaining == air)
		assert(not game.sim.request_return_vehicle(ix))
		game.hud.save_requested.emit()
		assert(Save.read_slot().state.parked_vehicles.has(bay))
		game.hud.menu_requested.emit()
		game.menu.continue_requested.emit()
		assert(game.sim.vehicle_parking and game.sim.parked_vehicles.has(bay) and game.sim.elapsed_ticks == tick and game.sim.oxygen_remaining == air)
		game.hud.select_mode("dig")
		game.world.miner_pressed.emit(ix)
		game.world.tile_pressed.emit(bay)
		assert(game.hud._parking_action.text == "Сесть" and not game.hud._parking_action.disabled)
		game.hud._parking_action.pressed.emit()
		assert(game.sim.workers[ix].state == "boarding_parked")
		_tick(game,2)
		assert(game.sim.workers[ix].vehicle == kind and game.sim.workers[ix].vehicle_upgraded and game.sim.vehicle_return_value(ix) == paid)
		assert(not game.sim.parked_vehicles.has(bay))
		game._process(0.0)
		if kind == "small_digger":
			assert(game.sim.workers[ix].engine_upgraded and game.sim.workers[ix].vehicle_scanner)
			_check_digger_kit(game.world.fleets[ix])
		game.hud.save_requested.emit()
		assert(Save.read_slot().state.workers[ix].vehicle_paid_crystals == paid)
		game.hud.menu_requested.emit()
		game.menu.continue_requested.emit()
		assert(game.sim.workers[ix].vehicle == kind and game.sim.workers[ix].vehicle_upgraded and game.sim.vehicle_return_value(ix) == paid)
		game.hud.select_mode("dig")
		game.world.vehicle_pressed.emit(ix)
		assert(game.hud._return_action.visible and not game.hud._return_action.disabled)
		var stock: int = game.sim.crystals
		var mined: int = game.sim.delivered_crystals
		game.hud._return_action.pressed.emit()
		assert(game.sim.piles[bay] == {"ore":0,"crystal":paid,"return_crystal":paid})
		assert(game.sim.crystals == stock and game.sim.delivered_crystals == mined and not game.sim.request_return_vehicle(ix))
	print("M24_LAND_AUDIT_OK: legacy off; fresh upgraded truck and digger, real cargo lock, same clock on park, save and single refund")
	print("VEHICLE_UPGRADE_FRONTEND_OK: clicked chassis and installed both visible kits in Hot Stuff")
	quit(0)

func _move_clear(game,index:int,target:Vector2i)->float:
	var initial:float=game.sim.elapsed_active_seconds()
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game.world.ground_command.emit(target)
	for _frame in 500:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].cell==target and game.sim.workers[index].state=="idle":break
	assert(game.sim.workers[index].cell==target and game.sim.workers[index].state=="idle")
	return (game.sim.elapsed_active_seconds()-initial)/game.BASE_GAME_PACE

func _check_digger_kit(rig: Node3D) -> void:
	var center := rig.find_child("BitCenter",true,false) as Node3D
	assert(center != null and center.is_visible_in_tree() and center.has_node("FieldUpgrade"))
	for side in 2:
		var front := rig.find_child("Wheel%d" % side,true,false) as Node3D
		var rear := rig.find_child("Wheel%d" % (side+2),true,false) as Node3D
		var middle := rig.find_child("Wheel%d" % (side+4),true,false) as Node3D
		assert(middle != null and middle.is_visible_in_tree())
		assert(middle.position.is_equal_approx((front.position+rear.position)*.5))
	assert(rig.find_child("UpgradeMiddleAxle",true,false).visible)

func _act(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
