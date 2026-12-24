extends SceneTree

const Preferences := preload("res://game/graphics_settings.gd")
const Menu := preload("res://game/graphics_menu.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	# As with other config tests, run against an isolated user data folder.
	var legacy := ConfigFile.new()
	legacy.set_value("graphics","sound_volume",31)
	assert(legacy.save(Preferences.SAVE_PATH) == OK)
	var prefs := Preferences.new()
	assert(prefs.load_preferences() == OK)
	assert(prefs.snapshot().music_volume == 75 and prefs.snapshot().sound_volume == 31)
	assert(prefs.snapshot().machine_volume == 100, "legacy profiles keep the old machine balance")
	prefs.set_preferences({"machine_volume":-12});assert(prefs.snapshot().machine_volume==0)
	prefs.set_preferences({"machine_volume":125});assert(prefs.snapshot().machine_volume==100)
	assert(prefs.snapshot().orbit_speed == 100, "old settings keep the unchanged default rotation speed")
	prefs.set_preferences({"orbit_speed":0})
	assert(prefs.snapshot().orbit_speed == Preferences.CAMERA_SPEED_MIN)
	prefs.set_preferences({"orbit_speed":200})
	assert(prefs.snapshot().orbit_speed == Preferences.CAMERA_SPEED_MAX)
	prefs.set_preferences({"orbit_speed":"32"})
	assert(prefs.snapshot().orbit_speed == Preferences.CAMERA_SPEED_MAX)
	prefs.set_preferences({"music_volume":-8})
	assert(prefs.snapshot().music_volume == 0)
	prefs.set_preferences({"music_volume":120})
	assert(prefs.snapshot().music_volume == 100)
	prefs.set_preferences({"music_volume":"30"})
	assert(prefs.snapshot().music_volume == 100)
	var values := {"payload":{}}
	var menu := Menu.new()
	root.content_scale_size = Vector2i.ZERO
	root.size = Vector2i(800,480)
	root.add_child(menu)
	menu.apply_requested.connect(func(p): values.payload = p)
	menu.open(prefs.snapshot())
	await process_frame
	await process_frame
	menu._music_volume.grab_focus()
	assert(menu._music_volume.has_focus())
	assert(menu._sound_volume.value == 31 and menu._music_volume.value == 100)
	menu._machine_volume.value = 37
	menu._music_volume.value = 42
	menu._orbit_speed.value = 45
	menu._apply.pressed.emit()
	assert(values.payload.music_volume == 42 and values.payload.sound_volume == 31)
	assert(values.payload.orbit_speed == 45)
	prefs.set_preferences(values.payload)
	assert(prefs.save_preferences() == OK)
	assert(prefs.load_preferences() == OK and prefs.snapshot().music_volume == 42 and prefs.snapshot().machine_volume == 37)
	assert(prefs.snapshot().orbit_speed == 45)
	menu.show_result(false)
	await process_frame
	await process_frame
	var bounds: Rect2 = menu._frame.get_global_rect()
	assert(Rect2(Vector2.ZERO,Vector2(root.size)).encloses(bounds),str(bounds))
	print("MUSIC_PREFERENCES_OK; 800×480 frame bounds: ",bounds)
	quit()
