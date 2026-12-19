extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name()!="headless":root.size=Vector2i(1280,720)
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
	var commissioned_stock:=Vector2i(game.sim.ore,game.sim.crystals)
	var ordinary_pad:=Vector2i(2,6)
	var service:=Vector2i(2,7)
	for dependency in [ordinary_pad,service]:
		game.sim.toggle_structure_power(dependency)
		_action(game,"vehicle_chrome_crusher",super_pad)
		assert(Vector2i(game.sim.ore,game.sim.crystals)==commissioned_stock and not game.sim.workers.any(func(w):return w.boarding_vehicle=="chrome_crusher"))
		game.sim.toggle_structure_power(dependency)
	_action(game,"vehicle_chrome_crusher",super_pad)
	var pending:int=game.sim.workers.find_custom(func(w):return w.boarding_vehicle=="chrome_crusher")
	assert(pending>=0 and game.sim.workers[pending].boarding_cost==Vector2i(0,5))
	assert(Vector2i(game.sim.ore,game.sim.crystals)==commissioned_stock-Vector2i(0,5))
	game.sim.toggle_structure_power(service)
	for _i in 200:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[pending].boarding_vehicle=="":break
	assert(game.sim.workers[pending].vehicle=="" and Vector2i(game.sim.ore,game.sim.crystals)==commissioned_stock)
	_tick(game,5);assert(Vector2i(game.sim.ore,game.sim.crystals)==commissioned_stock)
	game.sim.toggle_structure_power(service)
	_action(game,"vehicle_chrome_crusher",super_pad)
	_tick(game,125)
	var index: int = game.sim.workers.find_custom(func(w): return w.vehicle == "chrome_crusher")
	assert(index >= 0 and game.sim.structures[super_pad].level == 2 and game.sim.workers[index].driver,
		"crusher unavailable: %s (%d crystals; structure %s)" % [game.sim.message,game.sim.crystals,game.sim.structures.get(super_pad,{})])
	# Freeze one real paid M24 rig at its authentic landing anchor.
	# Fresh M24 runs the scoped PC-inspired profile, not a QA override.
	assert(game.sim.work_tempo==game.sim.PcTempo.HOT_STUFF_HEAVY)
	var receipt=preload("res://game/mission_save.gd").capture("m24",game.sim)
	assert(receipt.state.work_tempo==game.sim.PcTempo.HOT_STUFF_HEAVY)
	var target:=Vector2i(4,9)
	var slow:=measure(game,index,target)
	assert(slow>3.2 and slow<3.6,str(slow))
	# Compare the real hard-wall contact rule, not the approach time.
	var hard:=Vector2i(10,6)
	assert(game.sim.cells[hard]=="hard_rock")
	var sample:Dictionary=game.sim.workers[index].duplicate(true);sample.target=hard
	assert(is_equal_approx(game.sim._dig_duration(sample)/game.BASE_GAME_PACE,1.0))
	sample.vehicle_upgraded=true
	assert(is_equal_approx(game.sim._dig_duration(sample)/game.BASE_GAME_PACE,.5))
	# Genuine previously saved v247 fresh M24 has the earlier tempo even
	# though it already has the newer commission rules.
	var old=preload("res://game/mission_save.gd").read_slot("res://tests/fixtures/pre_heavy_pace_m24_v41.rrs")
	assert(not old.is_empty() and old.state.classic_grinder_delivery and old.state.work_tempo==game.sim.PcTempo.LOOSE_WALL_ONLY)
	assert(game._restore_mission_slot(old))
	index=game.sim.workers.find_custom(func(w):return w.vehicle=="chrome_crusher")
	var legacy:=measure(game,index,target)
	assert(legacy<1.0 and game.sim.work_tempo==game.sim.PcTempo.LOOSE_WALL_ONLY)
	print("M24_HEAVY_PACE_OK actual one cell: scoped fresh ",slow," real seconds, genuine saved v247 ",legacy," real seconds; hard contact 1.0/.5")
	quit(0)

func measure(game,index:int,target:Vector2i)->float:
	var initial:float=game.sim.elapsed_active_seconds()
	game.hud.select_mode("dig");game.world.vehicle_pressed.emit(index);game.world.ground_command.emit(target)
	assert(game.sim.workers[index].state=="direct_move")
	for i in 200:
		game.sim.advance(.05);game._update_fog()
		if game.sim.workers[index].cell==target and game.sim.workers[index].state=="idle":break
	assert(game.sim.workers[index].cell==target and game.sim.workers[index].state=="idle")
	return (game.sim.elapsed_active_seconds()-initial)/game.BASE_GAME_PACE

func _action(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _move(game, index: int, cell: Vector2i) -> void:
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(index)
	game.world.ground_command.emit(cell)
	_tick(game,220)
	assert(game.sim.workers[index].cell == cell)

func _tick(game, frames: int) -> void:
	for i in frames:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()
