extends SceneTree
const Settings=preload("res://game/graphics_settings.gd")
const Menu=preload("res://game/graphics_menu.gd")
var observed:Dictionary={}
func _initialize():call_deferred("go")
func press(button:BaseButton):
	var point:=button.get_global_rect().get_center()
	var motion:=InputEventMouseMotion.new()
	motion.position=point
	root.push_input(motion,true)
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=point
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		root.push_input(event,true)
	await process_frame
func go():
	assert(OS.get_environment("XDG_DATA_HOME").begins_with("/tmp/ds173-context-pref"))
	var settings=Settings.new()
	assert(settings.load_preferences()==OK and not settings.snapshot().context_terrain_card)
	var old:=ConfigFile.new()
	old.set_value("graphics","field_hints",false)
	old.set_value("graphics","classic_selection_hold",true)
	assert(old.save(Settings.SAVE_PATH)==OK)
	assert(settings.load_preferences()==OK and not settings.snapshot().context_terrain_card and not settings.snapshot().field_hints and settings.snapshot().classic_selection_hold)
	old.set_value("graphics","context_terrain_card","true")
	assert(old.save(Settings.SAVE_PATH)==OK)
	assert(settings.load_preferences()==OK and not settings.snapshot().context_terrain_card)
	var menu=Menu.new()
	root.add_child(menu)
	await process_frame
	menu.apply_requested.connect(func(values):observed=values.duplicate();settings.set_preferences(values))
	for size in [Vector2i(800,480),Vector2i(1024,600),Vector2i(1280,720),Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1080)]:
		root.size=size
		await process_frame
		settings.set_preferences({"context_terrain_card":false})
		menu.open(settings.snapshot())
		await process_frame
		await process_frame
		assert(root.get_visible_rect().encloses(menu._frame.get_global_rect()),str([size,menu._frame.get_global_rect()]))
		assert(root.get_visible_rect().encloses(menu._context_terrain_card.get_global_rect()) and root.get_visible_rect().encloses(menu._apply.get_global_rect()))
		var label:Label=menu._rows.get_child(menu._rows.get_children().find(menu._context_terrain_card)-1)
		assert(label.text=="Карточка стены и пола")
		assert(label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x<=label.size.x)
		assert(not label.get_global_rect().intersects(menu._context_terrain_card.get_global_rect()))
		assert(not menu._context_terrain_card.button_pressed)
		await press(menu._context_terrain_card)
		assert(menu._context_terrain_card.button_pressed)
		await press(menu._apply)
		assert(observed.context_terrain_card and settings.snapshot().context_terrain_card and observed.classic_selection_hold and not observed.field_hints)
		assert(settings.save_preferences()==OK)
		menu.show_result(true)
		await process_frame
		await process_frame
		assert(root.get_visible_rect().encloses(menu._frame.get_global_rect()),str([size,menu._frame.get_global_rect()]))
		assert(root.get_visible_rect().encloses(menu._result.get_global_rect()))
		var cold=Settings.new()
		assert(cold.load_preferences()==OK and cold.snapshot().context_terrain_card and cold.snapshot().classic_selection_hold and not cold.snapshot().field_hints)
		print("CONTEXT_PREF_SIZE ",size," frame ",menu._frame.get_global_rect())
		await press(menu._context_terrain_card)
	await press(menu._apply)
	assert(not settings.snapshot().context_terrain_card and settings.save_preferences()==OK)
	var final=Settings.new()
	assert(final.load_preferences()==OK and not final.snapshot().context_terrain_card and final.snapshot().classic_selection_hold)
	print("CONTEXT_PREF_OK 6/6")
	quit()
