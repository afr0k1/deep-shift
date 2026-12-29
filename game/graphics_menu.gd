extends CanvasLayer
## Graphics preferences UI. The parent applies validated choices to the renderer.

signal apply_requested(values: Dictionary)
signal close_requested

const LEVELS := ["low", "medium", "high"]
const Preferences := preload("res://game/graphics_settings.gd")
const HUD_SCALES := Preferences.HUD_SCALES
const NOTES := [
	"Меньше нагрузка на видеокарту. Подходит для слабых ПК.",
	"Сглаживание и тени со сбалансированной нагрузкой.",
	"Более чёткие края и тени. Дополнительные эффекты зависят от видеокарты.",
]
const GOLD := Color("#ffc867")
const TEXT := Color("#fff1d2")
var _quality := OptionButton.new()
var _hud_scale := OptionButton.new()
var _fullscreen := CheckButton.new()
var _vsync := CheckButton.new()
var _edge_pan := CheckButton.new()
var _field_hints := CheckButton.new()
var _classic_selection_hold := CheckButton.new()
var _context_terrain_card := CheckButton.new()
var _cave_light := HSlider.new()
var _cave_readout := Label.new()
var _sound_volume := HSlider.new()
var _sound_readout := Label.new()
var _machine_volume := HSlider.new()
var _machine_readout := Label.new()
var _music_volume := HSlider.new()
var _music_readout := Label.new()
var _orbit_speed := HSlider.new()
var _orbit_readout := Label.new()
var _frame: PanelContainer
var _touch_center:CenterContainer
var _touch_scroll:ScrollContainer
var _touch_safe_height:=0.0
var _touch_safe_rect:=Rect2()
var _scroll_up:Button
var _scroll_down:Button
const TouchSafeArea=preload("res://game/touch_safe_area.gd")
var _rows: GridContainer
var _stack: VBoxContainer
var _eyebrow:Label
var _title:Label
var _hint := Label.new()
var _result := Label.new()
var _apply := Button.new()
var _back := Button.new()

func _ready() -> void:
	layer = 30
	var shade := ColorRect.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("#070b11d9")
	var center := CenterContainer.new()
	_touch_center=center
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame := PanelContainer.new()
	_frame = frame
	center.add_child(frame)
	frame.custom_minimum_size.x = 520
	frame.add_theme_stylebox_override("panel", _plate(Color("#322b29"), Color("#897454"), 16))
	var stack := VBoxContainer.new()
	_stack=stack
	frame.add_child(stack)
	stack.add_theme_constant_override("separation", 7)
	_eyebrow=_label("ИНЖЕНЕРНАЯ ПАНЕЛЬ  /  ВИДЕО И ЗВУК", GOLD, 13)
	stack.add_child(_eyebrow)
	_title=_label("Графика и звук", TEXT, 32)
	stack.add_child(_title)
	var rows := GridContainer.new()
	_rows=rows
	rows.columns = 2
	rows.add_theme_constant_override("h_separation", 36)
	rows.add_theme_constant_override("v_separation", 4)
	if OS.has_feature("android") or "--touch-test" in OS.get_cmdline_user_args():
		_touch_scroll=ScrollContainer.new()
		_touch_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
		_touch_scroll.scroll_deadzone=10
		_touch_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		stack.add_child(_touch_scroll)
		rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		_touch_scroll.add_child(rows)
	else:stack.add_child(rows)
	rows.add_child(_label("Качество 3D", TEXT, 17))
	rows.add_child(_quality)
	for title in ["Низкое", "Среднее", "Высокое"]:
		_quality.add_item(title)
	_quality.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(_label("Полноэкранный режим", TEXT, 17))
	rows.add_child(_fullscreen)
	rows.add_child(_label("Вертикальная синхронизация", TEXT, 17))
	rows.add_child(_vsync)
	rows.add_child(_label("Прокрутка у края окна", TEXT, 17))
	rows.add_child(_edge_pan)
	_edge_pan.tooltip_text="Плавно перемещает вид сверху, когда указатель задерживается у края игрового поля."
	rows.add_child(_label("Подсказки на поле", TEXT, 17))
	rows.add_child(_field_hints)
	_field_hints.tooltip_text="Показывает короткие подсказки у указателя в пещере. Меню, обозначения приказов и предупреждения остаются."
	var classic_label:=_label("Классическая остановка при выборе", TEXT, 17)
	var classic_help:="При выборе мышью временно останавливает одного пешего шахтёра, сохраняя его задачу и груз. Не останавливает группу, технику или оплаченные работы. Смена выбора возобновляет прежнюю задачу."
	classic_label.tooltip_text=classic_help
	classic_label.mouse_filter=Control.MOUSE_FILTER_PASS
	rows.add_child(classic_label)
	rows.add_child(_classic_selection_hold)
	_classic_selection_hold.tooltip_text=classic_help
	var context_label:=_label("Карточка стены и пола", TEXT, 17)
	var context_help:="В обычном режиме бурения ЛКМ только выбирает разведанную стену или пол; приказ отдаётся кнопкой карточки. Выбранный инструмент и прежние горячие клавиши работают как раньше."
	context_label.tooltip_text=context_help
	context_label.mouse_filter=Control.MOUSE_FILTER_PASS
	rows.add_child(context_label)
	rows.add_child(_context_terrain_card)
	_context_terrain_card.tooltip_text=context_help
	_context_terrain_card.accessibility_name=context_label.text
	rows.add_child(_label("Освещение пещеры", TEXT, 17))
	_percent_row(rows,_cave_light,_cave_readout,"Меняет только общий свет в пещере. Кристаллы, лава, местные лампы и туман не меняются.",Preferences.CAVE_LIGHT_MIN,Preferences.CAVE_LIGHT_MAX)
	rows.add_child(_label("Масштаб интерфейса", TEXT, 17))
	rows.add_child(_hud_scale)
	for label in ["Автоматический", "Компактный", "Крупный"]:
		_hud_scale.add_item(label)
	_hud_scale.tooltip_text = "Меняет размер игровых панелей и радара, не затрагивая качество 3D."
	_hud_scale.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_child(_label("Скорость поворота камеры", TEXT, 17))
	_percent_row(rows, _orbit_speed, _orbit_readout, "Меняет вращение мышью, удержание Q/E и повороты в камере шахтёра, но не скорость игры.", Preferences.CAMERA_SPEED_MIN, Preferences.CAMERA_SPEED_MAX)
	rows.add_child(_label("Игровые эффекты", TEXT, 17))
	_percent_row(rows, _sound_volume, _sound_readout, "Звуки игры и интерфейса. Не меняет громкость музыки.")
	rows.add_child(_label("Техника и бурение", TEXT, 17))
	_percent_row(rows,_machine_volume,_machine_readout,"Двигатели машин и работа бура. Не меняет шаги, обвалы и музыку.")
	rows.add_child(_label("Музыка", TEXT, 17))
	_percent_row(rows, _music_volume, _music_readout, "Только фоновая музыка. Не меняет громкость игровых эффектов.")
	if is_instance_valid(_touch_scroll):
		# The Android window is immersive and engine-managed. These PC-only
		# controls were previously displayed but did not change touch behavior.
		for control in [_fullscreen,_vsync,_edge_pan]:
			rows.get_child(control.get_index()-1).hide()
			control.hide()
	for control in [_quality,_fullscreen,_vsync,_edge_pan,_field_hints,_classic_selection_hold,_context_terrain_card,_hud_scale,_apply,_back]:
		control.add_theme_font_size_override("font_size", 17)
		control.add_theme_color_override("font_color", TEXT)
		control.add_theme_stylebox_override("normal", _plate(Color("#4b3b2e"), Color("#977044"), 8))
		control.add_theme_stylebox_override("hover", _plate(Color("#66523a"), GOLD, 8))
		control.add_theme_stylebox_override("pressed", _plate(Color("#38281e"), GOLD, 8))
	_hint.add_theme_color_override("font_color", Color("#e0c49e"))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(_hint)
	_result.add_theme_color_override("font_color", GOLD)
	stack.add_child(_result)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 12)
	stack.add_child(actions)
	_back.text = "Назад"
	_apply.text = "Применить"
	if is_instance_valid(_touch_scroll):
		_scroll_up=Button.new()
		_scroll_down=Button.new()
		_scroll_up.text="▲"
		_scroll_down.text="▼"
		for button in [_scroll_up,_scroll_down]:
			button.custom_minimum_size=Vector2(52,44)
			actions.add_child(button)
		_scroll_up.pressed.connect(func():_scroll_settings(-1))
		_scroll_down.pressed.connect(func():_scroll_settings(1))
		var bar:=_touch_scroll.get_v_scroll_bar()
		bar.changed.connect(_sync_scroll_buttons)
		bar.value_changed.connect(func(_value:float):_sync_scroll_buttons())
		_sync_scroll_buttons.call_deferred()
	actions.add_child(_back)
	actions.add_child(_apply)
	_quality.item_selected.connect(_describe)
	_back.pressed.connect(func(): close_requested.emit())
	_apply.pressed.connect(func(): apply_requested.emit({
		"quality":LEVELS[_quality.selected], "fullscreen":_fullscreen.button_pressed,
		"vsync":_vsync.button_pressed, "edge_pan":_edge_pan.button_pressed, "field_hints":_field_hints.button_pressed, "classic_selection_hold":_classic_selection_hold.button_pressed, "context_terrain_card":_context_terrain_card.button_pressed, "cave_light":int(_cave_light.value), "hud_scale":HUD_SCALES[_hud_scale.selected],
		"sound_volume":int(_sound_volume.value), "machine_volume":int(_machine_volume.value), "music_volume":int(_music_volume.value), "orbit_speed":int(_orbit_speed.value)}))
	if is_instance_valid(_touch_scroll):
		for option in [_quality,_hud_scale]:
			var popup:PopupMenu=option.get_popup()
			popup.add_theme_font_size_override("font_size",17)
			popup.add_theme_constant_override("v_separation",12)
			popup.visibility_changed.connect(func():
				if popup.visible:TouchSafeArea.clamp_window.call_deferred(popup,_touch_safe_rect))
	get_viewport().size_changed.connect(_resize_density)
	_resize_density()
	hide()

func close_touch_popup()->bool:
	if not is_instance_valid(_touch_scroll):return false
	for option in [_quality,_hud_scale]:
		if option.get_popup().visible:
			option.get_popup().hide()
			return true
	return false

func _sync_scroll_buttons()->void:
	if not is_instance_valid(_touch_scroll) or not is_instance_valid(_scroll_up):return
	var bar:=_touch_scroll.get_v_scroll_bar()
	_scroll_up.disabled=bar.value<=bar.min_value+.5
	_scroll_down.disabled=bar.value>=maxf(bar.min_value,bar.max_value-bar.page)-.5

func _scroll_settings(direction:int)->void:
	var bar:=_touch_scroll.get_v_scroll_bar()
	bar.value+=direction*maxf(44.0,bar.page-32.0)

func set_touch_safe_rect(safe:Rect2,canvas:Rect2)->void:
	_touch_safe_height=safe.size.y
	_touch_safe_rect=safe
	TouchSafeArea.inset(_touch_center,safe,canvas)
	_resize_density()

func _resize_density()->void:
	var compact:=get_viewport().get_visible_rect().size.y<660.
	if is_instance_valid(_touch_scroll):
		var height:=_touch_safe_height if _touch_safe_height>0.0 else get_viewport().get_visible_rect().size.y
		_eyebrow.hide()
		_stack.add_theme_constant_override("separation",4)
		_rows.add_theme_constant_override("v_separation",6)
		_title.add_theme_font_size_override("font_size",26)
		_frame.add_theme_stylebox_override("panel",_plate(Color("#322b29"),Color("#897454"),12))
		_touch_scroll.custom_minimum_size=Vector2(560,maxf(120.0,height-186.0))
		for node in _rows.get_children():
			if node is Label:node.add_theme_font_size_override("font_size",17)
		for slider in [_orbit_speed,_cave_light,_machine_volume,_sound_volume,_music_volume]:slider.custom_minimum_size.y=38
		for control in [_quality,_field_hints,_classic_selection_hold,_context_terrain_card,_hud_scale,_apply,_back]:
			control.custom_minimum_size.y=42
			control.add_theme_font_size_override("font_size",17)
		return
	_eyebrow.visible=not compact
	_stack.add_theme_constant_override("separation",2 if compact else 7)
	_rows.add_theme_constant_override("v_separation",1 if compact else 4)
	_title.add_theme_font_size_override("font_size",24 if compact else 32)
	_frame.add_theme_stylebox_override("panel",_plate(Color("#322b29"),Color("#897454"),9 if compact else 16))
	for node in _rows.get_children():
		if node is Label:node.add_theme_font_size_override("font_size",15 if compact else 17)
	for slider in [_orbit_speed,_cave_light,_machine_volume,_sound_volume,_music_volume]:slider.custom_minimum_size.y=22 if compact else 26
	for control in [_quality,_fullscreen,_vsync,_edge_pan,_field_hints,_classic_selection_hold,_context_terrain_card,_hud_scale,_apply,_back]:
		control.add_theme_font_size_override("font_size",15 if compact else 17)
		control.add_theme_stylebox_override("normal",_plate(Color("#4b3b2e"),Color("#977044"),4 if compact else 8))
		control.add_theme_stylebox_override("hover",_plate(Color("#66523a"),GOLD,4 if compact else 8))
		control.add_theme_stylebox_override("pressed",_plate(Color("#38281e"),GOLD,4 if compact else 8))

func _percent_row(rows: GridContainer, slider: HSlider, readout: Label, hint: String, minimum := 0, maximum := 100) -> void:
	var row := HBoxContainer.new()
	rows.add_child(row)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.focus_mode = Control.FOCUS_ALL
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = 1
	slider.custom_minimum_size = Vector2(135,26)
	slider.tooltip_text = hint
	row.add_child(slider)
	readout.custom_minimum_size.x = 50
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(readout)
	slider.value_changed.connect(func(value): readout.text = "%d%%" % int(value))

func _input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_F10]:
		get_viewport().set_input_as_handled()
		close_requested.emit()

func open(values: Dictionary) -> void:
	_quality.select(maxi(0, LEVELS.find(str(values.get("quality","medium")))))
	_hud_scale.select(maxi(0, HUD_SCALES.find(str(values.get("hud_scale","auto")))))
	_fullscreen.button_pressed = values.get("fullscreen",false)
	_vsync.button_pressed = values.get("vsync",true)
	_edge_pan.button_pressed = values.get("edge_pan",true)
	_field_hints.button_pressed = values.get("field_hints",true)
	_classic_selection_hold.button_pressed = values.get("classic_selection_hold",false)
	_context_terrain_card.button_pressed = values.get("context_terrain_card",false)
	_cave_light.value = int(values.get("cave_light",100))
	_cave_readout.text = "%d%%"%int(_cave_light.value)
	_sound_volume.value = int(values.get("sound_volume",75))
	_sound_readout.text = "%d%%" % int(_sound_volume.value)
	_machine_volume.value = int(values.get("machine_volume",100))
	_machine_readout.text = "%d%%" % int(_machine_volume.value)
	_music_volume.value = int(values.get("music_volume",75))
	_music_readout.text = "%d%%" % int(_music_volume.value)
	_orbit_speed.value = int(values.get("orbit_speed",100))
	_orbit_readout.text = "%d%%" % int(_orbit_speed.value)
	_result.text = ""
	_describe(_quality.selected)
	show()
	_quality.grab_focus()

func show_result(saved: bool) -> void:
	_result.text = "Настройки применены и сохранены." if saved else "Применено, но сохранить настройки не удалось."

func _describe(index: int) -> void:
	_hint.text = NOTES[index]

func _label(words: String, ink: Color, pixels: int) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_color_override("font_color", ink)
	label.add_theme_font_size_override("font_size", pixels)
	return label

func _plate(tone: Color, metal: Color, inset: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = tone
	box.border_color = metal
	box.set_border_width_all(2)
	box.set_corner_radius_all(7)
	box.shadow_color = Color("#030507a0")
	box.shadow_size = 5
	for edge in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:
		box.set_content_margin(edge, inset)
	return box
