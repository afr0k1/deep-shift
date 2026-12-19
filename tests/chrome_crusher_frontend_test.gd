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
	game._process(0.0)
	var rig: Node3D = game.world.fleets[index]
	assert(rig.find_child("DrillHead",true,false) != null and rig.find_child("BeamOrigin",true,false) != null)
	if DisplayServer.get_name()!="headless":
		var args:=OS.get_cmdline_user_args()
		if args.size()>0 and args[-1].ends_with(".png"):
			var center:=Vector3(3,.45,9.5)
			game.light_rig.render(game.sim,game.world.terrain_revision());game.loose_resources.render(game.sim);game.hud.render(game.sim)
			game.world.cam.position=center+Vector3(-2.2,4.2,-2.4)
			game.world.cam.look_at(center);game.world.refresh_cutaway()
			await process_frame;await RenderingServer.frame_post_draw
			assert(root.get_texture().get_image().save_png(args[-1])==OK)
	var bounds: AABB = rig.get_meta("pick_bounds")
	var origin := rig.to_global(bounds.get_center())
	game.hud.select_mode("dig")
	game.world.cam.position = origin + Vector3(0,7,0.65)
	game.world.cam.look_at(origin)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = game.world.cam.unproject_position(origin)
	click.pressed = true
	game.world._unhandled_input(click)
	assert(game._selected_vehicle == index and game.hud._mode_selectable("crusher_beam"))
	var hard := Vector2i(10,6)
	var wall := Vector2i(13,5)
	_action(game,"dig",hard)
	for i in 1700:
		game.sim.advance(.05);game._update_fog()
		if game.sim.cells[hard]=="floor":break
	assert(game.sim.cells[hard]=="floor")
	_move(game,index,Vector2i(12,5))
	var before: int = game.sim.crystals
	_action(game,"crusher_beam",Vector2i(12,4))
	assert(game.sim.crystals == before and not game.sim.workers[index].has("crusher_pulses"))
	_action(game,"crusher_beam",wall)
	assert(game.sim.cells[wall] == "floor" and game.sim.crystals == before - 1 and game.sim.workers[index].crusher_pulses == 3)
	assert(game.hud._scout_status.text == "Импульсы: 3")
	assert(game.world.has_node("CrusherMiningPulse") and game.sim.blast_count == 0)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m24" and game.sim.workers[index].vehicle == "chrome_crusher" and game.sim.workers[index].crusher_pulses == 3)
	print("M24_HEAVY_PREREQUISITES_OK: no debit when dependencies off, once-only cancellation refund, genuine landing; CHROME_CRUSHER_FRONTEND_OK: upgrades, native picking, heavy drill, mining pulse FX and save")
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
