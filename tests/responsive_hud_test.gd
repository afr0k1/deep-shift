extends SceneTree
## Exercise real root-window resize, gameplay tool pages and radar input.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var game = Game.instantiate()
	root.add_child(game)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m11")
	game.set_process(false)
	game._view_action("radar")
	var last_height_match := -1.0
	for dimensions in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(2560,1080),Vector2i(3840,2160)]:
		root.size = dimensions
		await process_frame
		await process_frame
		assert(get_root().get_visible_rect().size == Vector2(dimensions), "3D and HUD consume the full render canvas")
		var anchored: Rect2 = game.hud._head.get_global_rect()
		assert(anchored.end.y <= dimensions.y and anchored.end.y > dimensions.y - 28, "footer tracks a live resize without reopening")
		var by_preference: Array[float] = []
		for value in ["compact","auto","large"]:
			game.graphics.set_preferences({"hud_scale": value})
			game._apply_hud_scale()
			game.hud.render(game.sim)
			for page in ["mine","build","vehicles"]:
				game.hud._open_tool_page(page)
				var bounds: Rect2 = root.get_visible_rect()
				var radar: Rect2 = game.radar.panel.get_global_rect()
				var flight: Rect2 = game.hud._flight.get_global_rect()
				var tools: Rect2 = game.hud._rail.get_global_rect()
				var steering: Rect2 = game.hud._steering.get_global_rect()
				var resources: Rect2 = game.hud._head.get_global_rect()
				for rect in [radar, flight, tools, steering, resources, game.hud._foot.get_global_rect()]:
					assert(bounds.grow(0.25).encloses(rect), "panel must remain in bounds, got %s inside %s" % [rect, bounds])
				assert(not radar.intersects(flight) and not tools.intersects(steering) and not resources.intersects(steering), "HUD panels must not compete for the same space")
				assert(resources.size.x / bounds.size.x < 0.58, "leave the bottom center clear")
				if page == "mine" and value == "auto" and dimensions == Vector2i(1920,1080):
					last_height_match = radar.size.x
				if page == "mine" and value == "auto" and dimensions == Vector2i(2560,1080):
					assert(is_equal_approx(last_height_match,radar.size.x),"ultrawide width must not inflate controls")
			by_preference.append(game.hud._root.scale.x)
			_test_radar_click(game)
		assert(by_preference[0] < by_preference[1] and by_preference[1] < by_preference[2], "manual sizes should be visibly distinct")
	print("RESPONSIVE_HUD_OK: 6 window sizes, 3 saved densities, no panel collisions and correct radar picking")
	quit(0)

func _test_radar_click(game) -> void:
	var target: Vector2i = game.sim.workers[0].cell
	var relevant: Rect2 = game.radar.layout
	var u := relevant.size / Vector2(game.sim.width,game.sim.height)
	var local := relevant.position + (Vector2(target) + Vector2(0.5,0.5))*u
	var callback := func(cell: Vector2i, captured: Array): captured.append(cell)
	var focused: Array = []
	var signal_cb := callback.bind(focused)
	game.radar.focus_requested.connect(signal_cb)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = game.radar.panel.get_global_transform_with_canvas() * local
	var mapped: InputEvent = game.radar.panel.make_input_local(click)
	game.radar._pick(mapped)
	game.radar.focus_requested.disconnect(signal_cb)
	assert(focused == [target], "radar click must still resolve the right tile after a resize")
