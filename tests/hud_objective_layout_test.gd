extends SceneTree
func _initialize() -> void: call_deferred("_start")
func _start() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var game := preload("res://game/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.completed = preload("res://missions/campaign.gd").PLAYABLE.keys()
	for size in [Vector2i(1024,600), Vector2i(1280,720), Vector2i(1920,1080)]:
		root.size = size
		await process_frame
		for mode in ["auto","compact","large"]:
			game.hud.set_ui_scale(mode)
			for id in ["t02","t08","m18"]:
				game.menu.mission_selected.emit(id)
				var h = game.hud
				var lines: int = h._objective.get_line_count()
				assert(lines in [1,2] and h._objective.get_visible_line_count() == lines)
				if id=="m18": assert(lines==2, "long objective must wrap and remain fully visible")
				assert(not h._objective.get_global_rect().intersects(h._progress.get_global_rect()))
				assert(h._objective.position.y >= h._operations.position.y + h._operations.size.y)
				assert(h._objective.mouse_filter == Control.MOUSE_FILTER_IGNORE)
			print(size, " ", mode, ": 3 objectives, all lines visible")
	print("OBJECTIVE_LAYOUT_OK")
	quit()
