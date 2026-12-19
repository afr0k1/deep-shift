extends SceneTree

const Game := preload("res://game/main.tscn")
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
	var pad:=Vector2i(2,6)
	assert(game.sim.classic_grinder_delivery())
	for order in [["reinforce",5,7],["power_station",3,7],["support_station",2,7],["teleport_pad",2,6],["upgrade",2,7],["energy_fence",4,8]]:
		_action(game,order[0],Vector2i(order[1],order[2]))
	_tick(game,105)
	for seam in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(10,2),
			Vector2i(12,2),Vector2i(3,4),Vector2i(5,4),Vector2i(7,4)]:
		_action(game,"dig",seam)
	_tick(game,685)
	assert(game.sim.crystals >= 8 and not game.sim.workers.any(func(w): return w.get("driver",false)))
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
	# Ordinary platform cannot commission a heavy Grinder. The upgraded
	# Support and powered Super are present but no worker has trained yet.
	game._process(0.0)
	var stock:=Vector2i(game.sim.ore,game.sim.crystals)
	_action(game,"vehicle_grinder",pad)
	assert(not game.sim.workers.any(func(w):return w.boarding_vehicle=="granite_grinder"))
	assert(Vector2i(game.sim.ore,game.sim.crystals)==stock and game.sim.message.contains("супертелепорт"))
	_action(game,"vehicle_grinder",super_pad)
	assert(Vector2i(game.sim.ore,game.sim.crystals)==stock and game.sim.message.contains("водитель"))
	assert(game.hud._tools["vehicle_grinder"][2].text=="3 кр.")
	assert(game.hud._tools["vehicle_grinder"][0].tooltip_text.contains("Супертелепорт"))
	_action(game,"dig",support);game.hud._transport_action.pressed.emit()
	_tick(game,100)
	var driver:int=game.sim.workers.find_custom(func(w):return w.get("driver",false) and w.state=="idle")
	assert(driver>=0,game.sim.message)
	# Temporarily disconnect the actual Support Station, no spend.
	game.sim.toggle_structure_power(support)
	stock=Vector2i(game.sim.ore,game.sim.crystals)
	_action(game,"vehicle_grinder",super_pad)
	assert(Vector2i(game.sim.ore,game.sim.crystals)==stock and not game.sim.workers.any(func(w):return w.boarding_vehicle=="granite_grinder"))
	game.sim.toggle_structure_power(support)
	# New commission is exactly three crystals and no ore.
	stock=Vector2i(game.sim.ore,game.sim.crystals)
	_action(game,"vehicle_grinder",super_pad)
	var index:int=game.sim.workers.find_custom(func(w):return w.boarding_vehicle=="granite_grinder")
	assert(index>=0 and game.sim.workers[index].boarding_cost==Vector2i(0,3),game.sim.message)
	assert(Vector2i(game.sim.ore,game.sim.crystals)==stock-Vector2i(0,3))
	# Duplicate order while the driver approaches cannot debit twice.
	_action(game,"vehicle_grinder",super_pad)
	assert(Vector2i(game.sim.ore,game.sim.crystals)==stock-Vector2i(0,3) and game.sim.workers.filter(func(w):return w.boarding_vehicle=="granite_grinder").size()==1)
	game.hud.save_requested.emit();var check:=Save.read_slot()
	assert(check.version==Save.LAVA_MEAL_VERSION and check.state.classic_grinder_delivery)
	var bad:=check.duplicate(true);bad.state.workers[index].boarding_cost=Vector2i(4,2)
	assert(not Save.restore(game.sim,bad))
	bad=check.duplicate(true);bad.state.workers[index].boarding_cell=pad
	assert(not Save.restore(game.sim,bad))
	bad=check.duplicate(true);bad.mission_id="m23"
	assert(not Save.restore(game.sim,bad))
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	assert(game.sim.classic_grinder_delivery() and game.sim.workers[index].boarding_vehicle=="granite_grinder" and Vector2i(game.sim.ore,game.sim.crystals)==stock-Vector2i(0,3))
	# A loss of the support prerequisite during the approach cancels
	# exactly once and returns the reserved crystals (no landed vehicle).
	game.sim.toggle_structure_power(support)
	for i in 200:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].boarding_vehicle=="":break
	assert(game.sim.workers[index].vehicle=="" and game.sim.workers[index].boarding_vehicle=="" and Vector2i(game.sim.ore,game.sim.crystals)==stock)
	_tick(game,10);assert(Vector2i(game.sim.ore,game.sim.crystals)==stock)
	game.sim.toggle_structure_power(support)
	var side:Vector2i=super_pad+game.sim.super_side(game.sim.structures[super_pad].super_facing)
	_action(game,"vehicle_grinder",side)
	index=game.sim.workers.find_custom(func(w):return w.boarding_vehicle=="granite_grinder")
	assert(index>=0 and Vector2i(game.sim.ore,game.sim.crystals)==stock-Vector2i(0,3))
	for i in 200:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].vehicle=="granite_grinder":break
	assert(game.sim.workers[index].vehicle=="granite_grinder" and game.sim.workers[index].cell==super_pad and game.sim.vehicle_return_value(index)==3)
	var receipt:=Save.capture("m24",game.sim)
	bad=receipt.duplicate(true);bad.state.workers[index].vehicle_paid_crystals=2
	assert(not Save.restore(game.sim,bad))
	# A live commissioning event creates a distinct render-only arrival.
	game._process(0.)
	assert(game.world._land_vehicle_arrivals.has(index))
	var entry:Dictionary=game.world._land_vehicle_arrivals[index]
	var rig:Node3D=game.world.fleets[index]
	var body:=rig.find_child("Bit",true,false) as Node3D
	var foot:=rig.find_child("FootLeft",true,false) as Node3D
	var body_rest:Vector3=entry.poses.filter(func(r):return r[0]==body)[0][1]
	var foot_rest:Vector3=entry.poses.filter(func(r):return r[0]==foot)[0][1]
	var face:Vector2i=game.sim.structures[super_pad].super_facing
	var expected:=Vector2(super_pad)+Vector2(game.sim.super_side(face))*.5
	var visual:Vector3=game.world.miners[index].position
	assert(Vector2(visual.x,visual.z).distance_to(expected)<.002)
	assert(absf(angle_difference(game.world.miners[index].rotation.y,atan2(float(face.x),float(face.y))))<.002)
	assert((body.position.y-body_rest.y)*rig.scale.y>.28 and (foot.position.y-foot_rest.y)*rig.scale.y>.12)
	var effect=entry.node
	assert(is_instance_valid(effect) and effect.band.position.y>.8)
	for i in 8:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05)
	entry=game.world._land_vehicle_arrivals[index]
	assert(absf(foot.position.y-foot_rest.y)<.005 and body.position.y-body_rest.y>.04,"separate feet/body arrival")
	var stable:Vector3=effect.band.position
	var lift:Vector3=body.position
	game.hud.time_requested.emit("pause")
	for i in 5:game._process(.05)
	assert(effect.band.position==stable and body.position==lift)
	game.hud.time_requested.emit("pause")
	game.hud.save_requested.emit();assert(Save.read_slot().state.workers[index].vehicle_paid_crystals==3)
	if DisplayServer.get_name()!="headless":
		game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game._process(0.)
		var center:=Vector3(expected.x,.55,expected.y)
		game.world.cam.position=center+Vector3(-2.2,4.2,-2.4)
		game.world.cam.look_at(center);game.world.refresh_cutaway()
		await process_frame;await RenderingServer.frame_post_draw
		var args:=OS.get_cmdline_user_args()
		if not args.is_empty() and args[-1].ends_with(".png"):
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	# Let the original paid vehicle reach its normal pose, then restore
	# the mid-animation checkpoint. It must not replay arrival.
	for i in 14:
		game.sim.advance(.05);game._update_fog();game.world.render(game.sim,.05)
	assert(not game.world._land_vehicle_arrivals.has(index) and body.position.distance_to(body_rest)<.001 and foot.position.distance_to(foot_rest)<.001)
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	game._process(0.)
	assert(game.world._land_vehicle_arrivals.is_empty() and game.sim.vehicle_return_value(index)==3)
	var rebuilt:Node3D=game.world.fleets[index]
	assert((rebuilt.find_child("Bit",true,false) as Node3D).position.distance_to(body_rest)<.001)
	print("GRINDER_ARRIVAL_ART_OK separate body/feet, centered deck, pause, clock and save without replay")
	# Independent actual route measurement: original Walker is .5 tile/s.
	var before_move:float=game.sim.elapsed_active_seconds()
	_move(game,index,Vector2i(4,9))
	var measured:float=(game.sim.elapsed_active_seconds()-before_move)/game.BASE_GAME_PACE
	assert(measured>=1.95 and measured<=2.15,str(measured))
	var sample:Dictionary=game.sim.workers[index].duplicate(true);sample.target=Vector2i(10,6)
	assert(is_equal_approx(game.sim._dig_duration(sample)/game.BASE_GAME_PACE,180.0))
	sample.vehicle_upgraded=true
	assert(is_equal_approx(game.sim._dig_duration(sample)/game.BASE_GAME_PACE,150.0))
	print("M24_WALKER_PACE_OK actual one cell ",measured," real seconds, hard rock durations 180/150")
	# Park, save and re-board the actual paid rig and then return it.
	var park:=Vector2i(2,5)
	_move(game,index,park)
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game.hud.vehicle_dismount_requested.emit()
	assert(game.sim.parked_vehicles[park].vehicle_paid_crystals==3)
	game.hud.save_requested.emit();assert(Save.read_slot().state.parked_vehicles[park].vehicle_paid_crystals==3)
	game.hud.menu_requested.emit();game.menu.continue_requested.emit()
	game.world.miner_pressed.emit(index);game.world.parked_vehicle_pressed.emit(park)
	game.hud._parking_action.pressed.emit()
	_tick(game,80)
	assert(game.sim.workers[index].vehicle=="granite_grinder" and game.sim.vehicle_return_value(index)==3)
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index)
	assert(game.sim.can_return_vehicle(index),str(game.sim.workers[index]))
	if game.sim.auto_collect:game.hud.priority_requested.emit("toggle_auto_collect")
	var returned_stock:int=game.sim.crystals
	var new_mined:int=game.sim.delivered_crystals
	assert(game.sim.request_return_vehicle(index))
	assert(game.sim.piles[park].return_crystal==3 and game.sim.workers[index].vehicle=="")
	assert(not game.sim.request_return_vehicle(index) and game.sim.crystals==returned_stock)
	_action(game,"collect",park)
	for i in 2000:
		game.sim.advance(.05);game._update_fog()
		if game.sim.crystals==returned_stock+3:break
	assert(game.sim.crystals==returned_stock+3 and game.sim.delivered_crystals==new_mined and not game.sim.piles.has(park))
	# Load the genuine earlier v243 save generated through the old M24 UI.
	var old:=Save.read_slot("res://tests/fixtures/pre_classic_grinder_m24_v31.rrs")
	assert(not old.is_empty() and old.version==Save.VERSION)
	assert(game._restore_mission_slot(old) and not game.sim.classic_grinder_delivery())
	var legacy_idx:int=game.sim.workers.find_custom(func(w):return w.boarding_vehicle=="granite_grinder")
	assert(legacy_idx>=0 and game.sim.workers[legacy_idx].boarding_cost==Vector2i(4,2))
	for i in 200:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[legacy_idx].vehicle=="granite_grinder":break
	assert(game.sim.workers[legacy_idx].vehicle=="granite_grinder" and game.sim.vehicle_return_value(legacy_idx)==2)
	game._process(0.)
	assert(game.world._land_vehicle_arrivals.has(legacy_idx))
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(legacy_idx);game.world.ground_command.emit(Vector2i(1,8))
	game._process(0.)
	assert(not game.world._land_vehicle_arrivals.has(legacy_idx) and game.sim.workers[legacy_idx].state=="direct_move")
	game.hud.select_mode("vehicle_grinder")
	assert(game.hud._tools["vehicle_grinder"][2].text=="4 руды + 2 кр.")
	print("CLASSIC_GRINDER_DELIVERY_OK: paid 3, actual Super landing, exact cancel refund, persisted pending and parked receipt, return 3, old genuine order/2 receipt unchanged")
	quit(0)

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
