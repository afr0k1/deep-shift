extends SceneTree

const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")
const Save := preload("res://game/mission_save.gd")
const BAY := Vector2i(6,8)
const NEXT := Vector2i(6,9)

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	if DisplayServer.get_name() != "headless": root.size = Vector2i(1280,720)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m12")
	assert(game.current_id == "m12" and game.sim.vehicle_parking)
	_act(game,"power_station",Vector2i(2,8))
	_act(game,"support_station",Vector2i(2,7))
	_act(game,"teleport_pad",Vector2i(2,9))
	_act(game,"dig",Vector2i(2,7))
	game.hud._transport_action.pressed.emit()
	_step(game,100)
	_act(game,"vehicle_scout",Vector2i(2,9))
	_step(game,80)
	var driver: int = game.sim.workers.find_custom(func(w): return w.vehicle == "hover_scout")
	assert(driver >= 0 and game.sim.workers[driver].driver and game.sim.revealed.has(BAY))
	game._process(0.0)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(driver)
	game.world.ground_command.emit(BAY)
	assert(game.sim.workers[driver].state == "direct_move" and game.hud._parking_action.disabled)
	_step(game,130)
	game._process(0.0)
	assert(game.sim.workers[driver].cell == BAY and game.hud._parking_action.text == "Выйти" and not game.hud._parking_action.disabled)
	var args := OS.get_cmdline_user_args()
	if DisplayServer.get_name() != "headless" and not args.is_empty() and args[0].ends_with(".png"):
		var scout: Node3D = game.world.fleets[driver]
		var center := scout.global_position+Vector3(0,.35,0)
		game.world.cam.fov = 40
		game.world.cam.position = center+game.world.miners[driver].global_basis*Vector3(-1.5,2.1,1.8)
		game.world.cam.look_at(center)
		game.world.refresh_cutaway()
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[0]) == OK)
	var stock := Vector2i(game.sim.ore,game.sim.crystals)
	game.hud._parking_action.pressed.emit()
	assert(game.sim.parked_vehicles[BAY].kind == "hover_scout" and game.sim.workers[driver].vehicle.is_empty())
	assert(game._selected_miner == driver and game.sim.workers[driver].driver)
	game.hud.save_requested.emit()
	_reopen(game)
	assert(game.sim.parked_vehicles[BAY].kind == "hover_scout" and game.sim.workers[driver].vehicle.is_empty())
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(driver)
	game.world.ground_command.emit(NEXT)
	_step(game,40)
	game._process(0.0)
	assert(game.sim.workers[driver].cell == NEXT and game.world.parked.has(BAY))
	game._view_action("radar")
	var radar=game.radar
	var marker:Vector2=radar._map_point(Vector2(BAY))
	assert(radar.panel.get_tooltip(marker)=="Hover Scout · стоянка")
	var map_click:=InputEventMouseButton.new()
	map_click.button_index=MOUSE_BUTTON_LEFT
	map_click.pressed=true
	map_click.position=radar.panel.get_global_transform_with_canvas()*marker
	radar._pick(radar.panel.make_input_local(map_click))
	assert(radar._site_selected==BAY and radar._site_parked)
	radar._track_button.pressed.emit()
	assert(radar._tracking and radar._target_title()=="Hover Scout")
	game._view_action("radar")

	var rig: Node3D = game.world.parked[BAY]
	var bounds: AABB = rig.get_meta("pick_bounds")
	var eye := rig.to_global(bounds.get_center())
	game.world.cam.position = eye + Vector3(-0.15,8.0,0.93)
	game.world.cam.look_at(eye)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = game.world.cam.unproject_position(eye)
	click.pressed = true
	root.push_input(click,true)
	assert(game._selected_parked == BAY and game._selected_miner == driver)
	assert(game.hud._parking_action.text == "Сесть" and not game.hud._parking_action.disabled)
	game.hud._parking_action.pressed.emit()
	assert(game.sim.workers[driver].state == "boarding_parked")
	game.hud.save_requested.emit()
	_reopen(game)
	assert(game.sim.workers[driver].state == "boarding_parked" and game.sim.parked_vehicles.has(BAY))
	_step(game,50)
	assert(game.sim.workers[driver].vehicle == "hover_scout" and game.sim.workers[driver].driver and not game.sim.parked_vehicles.has(BAY))
	assert(Vector2i(game.sim.ore,game.sim.crystals) == stock)
	assert(not game.sim.collect_piles and game.sim.auto_collect)
	assert(game.sim.vehicle_return_value(driver) == 1)
	assert(game.sim.workers[driver].cell == BAY)
	assert(game.sim.workers[driver].erase("vehicle_paid_crystals"))
	assert(not game.sim.can_return_vehicle(driver), "old and abandoned Scouts have no paid receipt")
	game.sim.workers[driver]["vehicle_paid_crystals"] = 1
	game._process(0.0)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(driver)
	assert(game.hud._return_action.visible and not game.hud._return_action.disabled)
	var delivered: int = game.sim.delivered_crystals
	game.hud._return_action.pressed.emit()
	assert(game._selected_miner == driver and game.sim.workers[driver].driver)
	assert(game.sim.workers[driver].vehicle.is_empty() and game.sim.workers[driver].cell == BAY)
	assert(game.sim.piles[BAY] == {"ore":0,"crystal":1,"return_crystal":1})
	assert(Vector2i(game.sim.ore,game.sim.crystals) == stock)
	assert(not game.sim.request_return_vehicle(driver))
	game.hud.save_requested.emit()
	_reopen(game)
	assert(not game.sim.request_return_vehicle(driver) and game.sim.piles[BAY].return_crystal == 1)
	_step(game,500)
	assert(not game.sim.piles.has(BAY))
	assert(game.sim.crystals == stock.y + 1 and game.sim.delivered_crystals == delivered)
	assert(game.sim.workers[driver].driver and game.sim.workers[driver].vehicle.is_empty())
	assert(not game.sim.finished and not game.sim.failed)
	print("M12_SCOUT_PARKING_OK: actual HUD/map, parked and boarding Continue, same worker and craft, paid receipt, physical return, no duplicate or delivery credit")
	quit(0)

func _act(game, mode: String, cell: Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)

func _step(game, ticks: int) -> void:
	for i in ticks:
		game.sim.advance(0.05)
		if i % 6 == 0:
			game._update_fog()
	game._update_fog()

func _reopen(game) -> void:
	assert(Save.read_slot().get("mission_id","") == "m12")
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id == "m12" and game.world.visible)
