extends SceneTree
const Campaign = preload("res://missions/campaign.gd")
func _initialize() -> void: call_deferred("_run")
func _run() -> void:
	var game = load("res://game/main.tscn").instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game._show_menu()
	for size: Vector2i in [Vector2i(800,480), Vector2i(1184,740), Vector2i(1024,768)]:
		root.size = size
		game.menu._list("training")
		game.menu._detail(Campaign.entry("t07",game.completed),6)
		await process_frame
		await process_frame
		var launch: Button = game.menu._rows[6].get_node(game.menu._rows[6].focus_neighbor_right)
		_click(launch.get_global_rect().get_center())
		assert(game.world.visible and game.current_id == "t07" and not game.menu.visible)
		var hud = game.hud
		var label: Label = hud._title
		var f := label.get_theme_font("font")
		assert(hud._title.get_global_rect().end.x <= hud._menu.get_global_rect().position.x + .5)
		assert(hud._objective.get_global_rect().end.y <= hud._head.get_global_rect().end.y)
		for density in ["auto","compact"]:
			game.graphics.set_preferences({"hud_scale":density})
			game._apply_hud_scale()
			assert(label.get_theme_font_size("font_size") >= 14)
			assert(f.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x <= label.size.x)
		for id in ["t09","t10","t12"]:
			var title: String = Campaign.entry(id,game.completed).title
			var width := f.get_string_size(title.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,14).x
			assert(width <= label.size.x)
			print(id," width at min=",width)
		var long := "БОЛЬШОЙ ЗАГОЛОВОК ПРОВЕРКИ, КОТОРЫЙ ПРЕВЫШАЕТ ДАЖЕ МИНИМАЛЬНЫЙ РАЗМЕР"
		label.text = long
		hud._mission_title = long
		hud._fit_mission_title()
		assert(label.get_theme_font_size("font_size") == 14 and label.tooltip_text == long and label.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS)
		_click(hud._menu.get_global_rect().get_center())
		assert(game.pause_menu.visible)
		await process_frame
		_click(game.pause_menu._buttons[3].get_global_rect().get_center())
		assert(game.menu.visible and not game.world.visible)
		game.menu.mission_selected.emit("m02")
		assert(game.current_id == "m02" and label.get_theme_font_size("font_size") == 17)
		assert(label.tooltip_text.is_empty())
		game.hud.menu_requested.emit()
		print("MISSION_TITLE_FIT_FRONTEND_OK ",size," long and short titles, real menu and HUD clicks")
	quit()
func _click(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	root.push_input(motion)
	for down in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = pos
		e.pressed = down
		root.push_input(e)
