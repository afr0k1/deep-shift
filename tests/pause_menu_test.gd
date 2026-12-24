extends SceneTree
## Standalone native test: godot --headless --path . --script res://tests/pause_menu_test.gd
const PauseMenu := preload("res://game/pause_menu.gd")
var events: Array[String] = []

func _initialize() -> void:
	call_deferred("_test")


func _test() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(800, 480)
	var menu := PauseMenu.new()
	root.add_child(menu)
	menu.continue_requested.connect(func(): events.append("continue"))
	menu.save_requested.connect(func(): events.append("save"))
	menu.settings_requested.connect(func(): events.append("settings"))
	menu.menu_requested.connect(func(): events.append("menu"))
	menu.quit_requested.connect(func(): events.append("quit"))
	assert(not menu.visible)
	menu.open("Air Raiders", false)
	await process_frame
	assert(menu.visible and menu._mission.text == "Air Raiders")
	assert(menu._resume.has_focus() and menu._save.disabled)
	menu.open("Air Raiders", true)
	await process_frame
	assert(not menu._save.disabled)
	menu.set_status("Сохранено", true)
	assert(menu._status.text == "Сохранено")
	menu.set_status("Не удалось сохранить", false)
	assert(menu._status.text.contains("Не удалось") and menu.visible)
	var canvas := Rect2(Vector2.ZERO, Vector2(root.size))
	for key in menu._buttons.slice(0,5):
		assert(key.is_visible_in_tree() and key.focus_mode == Control.FOCUS_ALL)
		assert(canvas.encloses(key.get_global_rect()))
		key.pressed.emit()
	assert(events == ["continue", "save", "settings", "menu", "quit"])
	assert(menu.visible, "presentation never handles these actions itself")
	menu.hide()
	assert(not menu.visible)
	print("PAUSE_MENU_OK")
	quit()
