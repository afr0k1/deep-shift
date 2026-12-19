extends SceneTree
const Game := preload("res://game/main.tscn")
const Save := preload("res://game/mission_save.gd")
const Campaign := preload("res://missions/campaign.gd")
const Dock := Vector2i(1,7)
const Far := Vector2i(4,9)
const Bank := Vector2i(3,9)
func _initialize() -> void: call_deferred("_test")
func _test() -> void:
	root.size = Vector2i(1024,768)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.completed.erase("t04")
	game.menu.mission_selected.emit("t04")
	assert(game.current_id=="t04" and not game.sim.structures[Dock].powered and game.sim.get_training_rider_dock()==Dock)
	assert(not Save.capture("t04",game.sim).state.has("training_rider_dock"))
	for entry in [["road",Vector2i(1,3)],["power_station",Vector2i(1,2)],["teleport_pad",Vector2i(1,1)],["support_station",Vector2i(2,1)]]:
		act(game,entry[0],entry[1])
	assert(game.sim.structures[Dock].powered)
	var stock := Vector2i(game.sim.ore,game.sim.crystals)
	act(game,"vehicle_rider",Dock)
	assert(not game.sim.workers.any(func(w): return w.state=="launching") and game.sim.message.contains("моряк"))
	act(game,"dig",Dock)
	assert(game.hud._transport_action.visible and not game.hud._transport_action.disabled)
	game.hud._transport_action.pressed.emit()
	assert(step(game,func(): return game.sim.workers.any(func(w): return w.get("sailor",false)),260))
	# Train a second sailor to genuinely exercise duplicate protection.
	game.hud._transport_action.pressed.emit()
	assert(step(game,func(): return game.sim.workers.filter(func(w): return w.get("sailor",false)).size()==2,260))
	act(game,"vehicle_rider",Dock)
	assert(game.sim.workers.filter(func(w): return w.state=="launching").size()==1)
	assert(Vector2i(game.sim.ore,game.sim.crystals)==stock)
	act(game,"dig",Dock)
	game.hud.structure_power_requested.emit()
	assert(not game.sim.structures[Dock].powered)
	assert(step(game,func(): return not game.sim.workers.any(func(w): return w.state=="launching"),260))
	assert(Vector2i(game.sim.ore,game.sim.crystals)==stock, "cancelling an unpaid exercise boat refunds nothing")
	game.hud.structure_power_requested.emit()
	assert(game.sim.structures[Dock].powered)
	act(game,"vehicle_rider",Dock)
	assert(game.sim.workers.filter(func(w): return w.state=="launching").size()==1)
	reopen(game)
	assert(game.sim.get_training_rider_dock()==Dock and game.sim.workers.filter(func(w): return w.state=="launching").size()==1)
	act(game,"vehicle_rider",Dock)
	assert(game.sim.workers.filter(func(w): return w.state=="launching").size()==1 and game.sim.message.contains("уже"))
	assert(step(game,func(): return game.sim.workers.any(func(w): return w.vehicle=="rapid_rider"),260))
	var id: int = game.sim.workers.find_custom(func(w): return w.vehicle=="rapid_rider")
	assert(game.sim.rapid_rider_manual(id) and game.sim.workers[id].sailor)
	assert(game.sim.vehicle_return_value(id)==0 and not game.sim.can_return_vehicle(id) and not game.sim.workers[id].has("water_paid_crystals"))
	game._process(0.0)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(id)
	game._view_action("radar")
	await process_frame
	var radar = game.radar
	var radar_unit: float = radar.layout.size.x / game.sim.width
	var radar_pos: Vector2 = radar.panel.position + radar.panel.scale * (radar.layout.position + (Vector2(Far) + Vector2.ONE*0.5)*radar_unit)
	for down in [true,false]:
		var radar_click := InputEventMouseButton.new()
		radar_click.position = radar_pos
		radar_click.button_index = MOUSE_BUTTON_LEFT
		radar_click.pressed = down
		root.push_input(radar_click)
	assert(Vector2(game.world.center.x+game.world.pan.x,game.world.center.z+game.world.pan.z).is_equal_approx(Vector2(Far)),"RMB target must also be selectable by real radar click")
	var point := Vector3(Far.x,0.0,Far.y)
	var click_at: Vector2 = game.world.cam.unproject_position(point)
	for i in 12:
		if game.world._pick(click_at) == Far: break
		game.world._rotate_orbit(TAU/12)
		click_at = game.world.cam.unproject_position(point)
	assert(game.world._pick(click_at) == Far,"authored water cannot be picked")
	for down in [true,false]:
		var click := InputEventMouseButton.new()
		click.position = click_at
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = down
		root.push_input(click)
	assert(game.sim.workers[id].state == "rider_manual_move","the real water click must dispatch the boat")

	assert(step(game,func(): return game.sim.workers[id].cell==Far and game.sim.workers[id].state=="idle",260))
	for key in [KEY_F2, KEY_F3, KEY_F1]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = true
		root.push_input(event)
		assert(game.world.view_mode == ["top","shoulder","eye"][key - KEY_F1])
		assert(game.sim.workers[id].cell == Far)
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[-1].ends_with(".png") and DisplayServer.get_name() != "headless":
		game._process(0.0)
		var center := Vector3(3.8,0.0,7.9)
		game.world.cam.position = center + Vector3(-0.2,10.8,-5.0)
		game.world.cam.look_at(center)
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(args[-1]) == OK)
	reopen(game)
	assert(game.sim.workers[id].cell==Far and game.sim.rapid_rider_manual(id) and game.sim.truck_delivered==0 and not game.sim.finished)
	game._process(0.0)
	game.hud.select_mode("dig")
	game.world.vehicle_pressed.emit(id)
	game.world.ground_command.emit(Bank)
	assert(game.sim.rapid_rider_berth(id)==Far and game.sim.workers[id].cell==Bank)
	reopen(game)
	act(game,"vehicle_rider",Dock)
	assert(not game.sim.workers.any(func(w): return w.state=="launching") and game.sim.message.contains("уже"))
	game.hud.select_mode("dig")
	game.world.miner_pressed.emit(id)
	game.hud._rapid_mode_button.pressed.emit()
	assert(game.sim.rapid_rider_manual(id) and game.sim.rapid_rider_berth(id)==Vector2i(-1,-1))
	assert(Vector2i(game.sim.ore,game.sim.crystals)==stock and not game.sim.finished)
	act(game,"dig",Vector2i(2,1))
	game.hud._transport_action.pressed.emit()
	assert(step(game,func(): return game.sim.workers.any(func(w): return w.get("driver",false)),260))
	act(game,"vehicle_truck",Vector2i(1,1))
	assert(step(game,func(): return game.sim.workers.any(func(w): return w.vehicle=="small_truck"),260))
	for c in [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]: act(game,"dig",c)
	for i in 210: game.sim.advance(.05)
	game.hud.priority_requested.emit("toggle_auto_collect")
	assert(step(game,func(): return game.sim.truck_delivered>=2,1600))
	game._process(0.0)
	assert(game.sim.vehicle_lesson().water and not game.sim.vehicle_lesson().flight and not game.sim.finished and not game.completed.has("t04"))
	game.hud.menu_requested.emit()
	game.menu.mission_selected.emit("m01")
	assert(game.sim.get_training_rider_dock()==game.sim.NONE)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	# Exercise direct restoration starting with stale runtime metadata as well as native Continue.
	game.sim.set_meta(&"training_rider_dock",Dock)
	game.menu.continue_requested.emit()
	assert(game.current_id=="m01" and game.sim.get_training_rider_dock()==game.sim.NONE)
	print("T04_PRACTICE_BOAT_OK")
	quit(0)
func act(game,mode:String,cell:Vector2i) -> void:
	game.hud.select_mode(mode)
	game.world.tile_pressed.emit(cell)
func step(game,ready:Callable,count:int) -> bool:
	for i in count:
		if ready.call(): return true
		game.sim.advance(.05)
	return ready.call()
func reopen(game) -> void:
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(game.current_id=="t04" and game.world.visible)
