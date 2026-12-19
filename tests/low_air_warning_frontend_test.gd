extends SceneTree
## Native low-air notice: behavior through both oxygen models and Continue.
const Game := preload("res://game/main.tscn")
const Campaign := preload("res://missions/campaign.gd")

func _initialize() -> void:
	call_deferred("_test")


func _test() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(800, 480)
	var game := Game.instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	game.completed = Campaign.PLAYABLE.keys()
	game.menu.mission_selected.emit("m04")
	assert(not game.hud._oxygen.text.begins_with("Мало"))
	game.sim.advance(55.2)
	game.hud.render(game.sim)
	assert(game.hud._oxygen.text == "Мало воздуха 00:30")
	assert(game.hud._oxygen.get_theme_color("font_color") == game.hud.AMBER)
	_assert_fits(game.hud)
	game.sim.advance(15.0)
	game.hud.render(game.sim)
	assert(game.hud._oxygen.text == "Мало воздуха 00:15")
	assert(game.hud._oxygen.get_theme_color("font_color") == game.hud.ALERT)
	game.sim.advance(16.0)
	game.hud.render(game.sim)
	assert(game.sim.failed and not game.hud._oxygen.text.begins_with("Мало"))

	root.size = Vector2i(1440, 900)
	await process_frame
	game.menu.mission_selected.emit("m21")
	var gap := Vector2i(2, 8)
	var support := Vector2i(1, 8)
	assert(game.sim.oxygen_rate() < 0 and not game.sim.structures[support].powered)
	game.world.tile_pressed.emit(gap)
	game.sim.advance(55.0)
	game._update_fog()
	game.hud.render(game.sim)
	var remaining: float = game.sim.oxygen_remaining
	assert(remaining > 0.0 and remaining < 30.0 and game.hud._oxygen.text.begins_with("Мало"))
	_assert_fits(game.hud)
	game.hud.save_requested.emit()
	game.hud.menu_requested.emit()
	game.menu.continue_requested.emit()
	assert(is_equal_approx(game.sim.oxygen_remaining, remaining))
	assert(game.hud._oxygen.text.begins_with("Мало"))
	# Inject only the HUD's synthetic visible danger metadata after the save.
	game.sim.collapse_sources[gap] = {"warning": true}
	game.hud.render(game.sim)
	assert(game.hud._rockfall_warning.visible and game.hud._oxygen.text.begins_with("Мало"))
	game.sim.collapse_sources.erase(gap)
	game.sim.erosion_cracks[gap] = 0.4
	game.hud.render(game.sim)
	assert(game.hud._erosion_warning.visible and game.hud._oxygen.text.begins_with("Мало"))
	game.sim.erosion_cracks.erase(gap)
	game.hud.select_mode("road")
	game.world.tile_pressed.emit(gap)
	assert(game.sim.structures[support].powered and game.sim.oxygen_rate() > 0)
	game.hud.render(game.sim)
	assert(game.hud._oxygen.text.ends_with("↑") and not game.hud._oxygen.text.begins_with("Мало"))
	game.sim.advance(140.0)
	game.hud.render(game.sim)
	assert(game.sim.oxygen_rate() == 0.0 and game.hud._oxygen.text.ends_with("•"))
	game.menu.mission_selected.emit("m01")
	assert(not game.hud._oxygen.visible)
	print("LOW_AIR_WARNING_FRONTEND_OK")
	quit()


func _assert_fits(hud) -> void:
	var label: Label = hud._oxygen
	var font := label.get_theme_font("font")
	var size := label.get_theme_font_size("font_size")
	assert(font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= label.size.x)
	assert(hud._delivery_readout.position.x + hud._delivery_readout.size.x <= label.position.x)
	assert(not label.get_global_rect().intersects(hud._rockfall_warning.get_global_rect()))
