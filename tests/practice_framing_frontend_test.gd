extends SceneTree
## These authored lessons should open with their actual training targets in view.

func _initialize() -> void: call_deferred("_start")
func _start() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var game := preload("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	for size in [Vector2i(1024,600),Vector2i(1184,740),Vector2i(1440,900)]:
		root.size = size
		await process_frame
		for id in ["t10", "t11"]:
			game.menu.mission_selected.emit(id)
			var w = game.world
			var target := Vector2i(7,3) if id == "t10" else Vector2i(5,2)
			var store := Vector2i(5,3) if id == "t10" else Vector2i(2,2)
			assert(w._auto_frame and w.zoom > 1.0 and game.sim.revealed.has(target))
			assert(_pickable(w, target) and _pickable(w, store), "focus targets must be visible and clickable")
			if id == "t11":
				var point: Vector3 = w.miners[0].position + Vector3(0,0.45,0)
				var screen: Vector2 = w.cam.unproject_position(point)
				assert(root.get_visible_rect().has_point(screen))
				w._pick(screen)
				assert(w._pick_miner(screen, w._pick_distance_sq) == 0)
			else:
				var hidden := Vector2i(8,3)
				assert(not game.sim.revealed.has(hidden) and w.kinds[hidden] == "fog")
				game.world.tile_pressed.emit(store)
				game.hud._stationary_mining_button.pressed.emit()
				game.world.tile_pressed.emit(target)
				game._update_fog()
				w.render(game.sim)
				assert(game.sim.revealed.has(hidden) and w._auto_frame)
				for i in 320:
					w._update_reveal_framing(game.sim)
				assert(w.zoom == 1.0 and w._auto_frame and not w._practice_zoom_out)
		game.menu.mission_selected.emit("m01")
		assert(game.world.zoom == 1.0 and is_equal_approx(game.world.orbit, game.world.CAMERA_ORBIT))
		print(size, ": practice targets selectable, hidden seam sealed, default campaign unchanged")
	print("PRACTICE_FRAMING_OK")
	quit()

func _pickable(w, cell: Vector2i) -> bool:
	for dx in [-0.25, 0.0, 0.25]:
		for y in [0.35,0.65,0.9,1.3,1.7,2.1]:
			var screen: Vector2 = w.cam.unproject_position(Vector3(cell.x+dx,y,cell.y))
			if root.get_visible_rect().has_point(screen) and w._pick(screen) == cell:
				return true
	return false
