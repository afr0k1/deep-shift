extends SceneTree
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	game.completed = load("res://missions/campaign.gd").PLAYABLE.keys()
	var h = game.hud
	for size in [Vector2i(800,480),Vector2i(1024,768),Vector2i(2560,1080)]:
		root.size = size
		game.menu.mission_selected.emit("t08")
		game.set_process(false)
		game.world.miner_pressed.emit(0)
		await process_frame
		await process_frame
		for id in ["shovel", "hammer"]:
			var tool: Button = h._miner_buttons[id][0]
			_verify_bounds(h)
			assert(not tool.disabled and tool.tooltip_text.begins_with("Забрать со склада"))
			var r := tool.get_global_rect()
			var x := r.end.x - 1 if id == "shovel" else r.position.x + 1
			_click(Vector2(x,r.get_center().y))
			assert(game.sim.workers[0].get("tool_pending","") == id, "click must route to exact requested tool")
			assert(tool.text == "В очереди")
			_verify_bounds(h)
			for i in 300:
				if game.sim.workers[0].get("tools",[]).has(id): break
				game.sim.advance(0.05)
				if i % 5 == 0: game._update_fog()
			game._process(0.0)
			assert(game.sim.workers[0].get("tools",[]).has(id) and tool.disabled and tool.text.ends_with("✓"))
			_verify_bounds(h)
		assert(h._miner_buttons["freezer"][0].text == "Взять заморозку")
		print("OK ",size," both adjacent edges dispatched; queued and equipped states fit")
		game.hud.menu_requested.emit()
	root.size = Vector2i(1280,720)
	game.menu.mission_selected.emit("m20")
	game.set_process(false)
	var rig: int = game.sim.workers.find_custom(func(w): return w.vehicle == "hover_scout")
	assert(rig >= 0)
	game.world.vehicle_pressed.emit(rig)
	await process_frame
	await process_frame
	assert(h._menu.visible and game.world.visible)
	_click(h._menu.get_global_rect().get_center())
	assert(game.pause_menu.visible)
	await process_frame
	_click(game.pause_menu._buttons[3].get_global_rect().get_center())
	assert(game.menu.visible and not game.world.visible)
	print("MINER_DOCK_HITBOX_FRONTEND_OK actual m20 selected-scout click on Миссии at 1280×720")
	quit()
func _verify_bounds(h) -> void:
	var dock: Rect2 = h._miner_dock.get_global_rect()
	var previous := Rect2()
	for id in ["drill","shovel","hammer"]:
		var rect: Rect2 = h._miner_buttons[id][0].get_global_rect()
		assert(dock.encloses(rect) and not previous.intersects(rect),str(id)+" leaves or overlaps row")
		previous = rect
func _click(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	root.push_input(motion)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pos
		event.pressed = down
		root.push_input(event)
