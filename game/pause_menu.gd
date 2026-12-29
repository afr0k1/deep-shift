extends CanvasLayer
## Native mission pause panel. The caller owns pause state and each action.
signal briefing_requested
signal continue_requested
signal restart_requested
signal save_requested
signal settings_requested
signal menu_requested
signal quit_requested
signal profile_retry_requested
var _profile_retry:Button

const WHITE := Color("#fff1d2")
const DIM := Color("#bca88c")
const GOLD := Color("#e9ad5b")
const STEEL := Color("#242421")

var confirming_restart := false
var _restart: Button
var _cancel_restart: Button
var _accept_restart: Button
var _mission: Label
var _title:Label
var _brief_button:Button
var _brief_goal:Label
var _brief_progress:Label
var _brief_text:RichTextLabel
var _brief_available := false
var reading_brief := false
var _resume: Button
var _save: Button
var _status: Label
var _buttons: Array[Button] = []
var _touch_center:CenterContainer
var _touch_brief_nav:HBoxContainer
const TouchSafeArea=preload("res://game/touch_safe_area.gd")

func _ready() -> void:
	layer = 15
	var backdrop := ColorRect.new()
	backdrop.color = Color("#070a0cba")
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_touch_center=center
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = 390
	var frame_style := _face(STEEL, Color("#987b56"), false)
	frame_style.border_width_top = 5
	frame_style.border_width_bottom = 7
	frame_style.content_margin_top = 16
	frame_style.content_margin_bottom = 16
	frame_style.content_margin_left = 22
	frame_style.content_margin_right = 22
	frame_style.shadow_size = 8
	frame.add_theme_stylebox_override("panel", frame_style)
	center.add_child(frame)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	frame.add_child(list)
	_title = _label("ЭКСПЕДИЦИЯ НА ПАУЗЕ", 21, GOLD)
	list.add_child(_title)
	_mission = _label("", 15, DIM)
	_mission.custom_minimum_size.y = 25
	list.add_child(_mission)
	list.add_child(HSeparator.new())
	_resume = _add_button(list, "Продолжить", func(): continue_requested.emit(), true)
	_save = _add_button(list, "Сохранить миссию", func(): save_requested.emit())
	_add_button(list, "Графика и звук", func(): settings_requested.emit())
	_add_button(list, "Главное меню", func(): menu_requested.emit())
	_add_button(list, "Выйти из игры", func(): quit_requested.emit())
	_restart = _add_button(list, "Начать миссию заново…", func(): _restart_prompt(true))
	_cancel_restart = _add_button(list, "Отмена", func(): _restart_prompt(false), true)
	_accept_restart = _add_button(list, "Да, начать заново", func(): restart_requested.emit())
	_brief_button = _add_button(list, "Инструктаж  ·  F4", func(): briefing_requested.emit())
	_brief_goal=_brief_line(list,15,WHITE)
	_brief_progress=_brief_line(list,14,GOLD)
	_brief_text = RichTextLabel.new()
	_brief_text.bbcode_enabled = false
	_brief_text.custom_minimum_size = Vector2(322,164)
	_brief_text.focus_mode = Control.FOCUS_ALL
	_brief_text.add_theme_font_size_override("normal_font_size",16)
	_brief_text.add_theme_color_override("default_color",WHITE)
	list.add_child(_brief_text)
	list.move_child(_brief_text,_resume.get_index())
	_brief_text.hide()
	if OS.has_feature("android") or "--touch-test" in OS.get_cmdline_user_args():
		_brief_button.text="Инструктаж"
		_touch_brief_nav=HBoxContainer.new()
		_touch_brief_nav.alignment=BoxContainer.ALIGNMENT_CENTER
		list.add_child(_touch_brief_nav)
		list.move_child(_touch_brief_nav,_resume.get_index())
		var previous:=Button.new()
		var following:=Button.new()
		previous.text="▲ Назад"
		following.text="▼ Далее"
		for button in [previous,following]:
			button.custom_minimum_size=Vector2(130,42)
			_touch_brief_nav.add_child(button)
		previous.pressed.connect(func():scroll_brief(-1))
		following.pressed.connect(func():scroll_brief(1))
		_touch_brief_nav.hide()
		_brief_text.custom_minimum_size.y=200
	_cancel_restart.hide()
	_accept_restart.hide()
	_status = _label("", 13, DIM)
	_status.custom_minimum_size.y = 20
	list.add_child(_status)
	_profile_retry=_add_button(list,"",func():profile_retry_requested.emit(),true)
	_profile_retry.custom_minimum_size.y=30
	_profile_retry.hide()
	hide()


func set_touch_safe_rect(safe:Rect2,canvas:Rect2)->void:
	TouchSafeArea.inset(_touch_center,safe,canvas)

func _brief_line(list:VBoxContainer,font_size:int,tint:Color)->Label:
	var line:=Label.new()
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x=322
	line.add_theme_font_size_override("font_size",font_size)
	line.add_theme_color_override("font_color",tint)
	list.add_child(line);list.move_child(line,_resume.get_index());line.hide()
	return line

func open(title: String, allow_save: bool, has_brief := false) -> void:
	reading_brief=false
	if is_instance_valid(_touch_brief_nav):_touch_brief_nav.hide()
	_brief_goal.hide();_brief_progress.hide()
	_brief_available=has_brief
	_brief_text.hide()
	_title.text="ЭКСПЕДИЦИЯ НА ПАУЗЕ"
	_resume.text="Продолжить"
	_status.show()
	_mission.text = title if not title.is_empty() else "Текущая миссия"
	_save.disabled = not allow_save
	_save.tooltip_text = "" if allow_save else "Сохранение в этой миссии сейчас недоступно."
	set_status("", true)
	show()
	_restart_prompt(false)
	focus_continue()


func _restart_prompt(on: bool) -> void:
	confirming_restart = on
	for button in _buttons:
		button.visible = on if button in [_cancel_restart,_accept_restart] else not on
	_profile_retry.visible=not on and not _profile_retry.text.is_empty()
	_brief_button.visible=not on and _brief_available
	set_status("Несохранённый прогресс этой попытки будет потерян." if on else "",not on)
	if on:_cancel_restart.grab_focus()
	else:_restart.grab_focus()

func show_brief(text:String,goal:String="",progress:String="")->void:
	if not visible or confirming_restart or text.is_empty():return
	reading_brief=true
	_title.text="ИНСТРУКТАЖ"
	for key in _buttons:key.hide()
	_brief_goal.text="Цель: "+goal
	_brief_goal.visible=not goal.is_empty()
	_brief_progress.text=progress
	_brief_progress.visible=not progress.is_empty()
	_brief_text.text=text
	_brief_text.show()
	if is_instance_valid(_touch_brief_nav):_touch_brief_nav.show()
	_brief_text.scroll_to_line(0)
	_resume.text="Вернуться в шахту" if is_instance_valid(_touch_brief_nav) else "Вернуться в шахту  ·  Esc"
	_resume.show()
	_status.hide()
	_resume.grab_focus()

func scroll_brief(direction:int)->void:
	var bar:=_brief_text.get_v_scroll_bar()
	bar.value+=direction*maxf(24.,bar.page-18.)

func focus_continue() -> void:
	if visible:
		_resume.grab_focus()


func set_profile_retry(caption:String)->void:
	_profile_retry.text=caption
	_profile_retry.visible=not caption.is_empty() and not confirming_restart and not reading_brief
	_status.visible=not reading_brief and (not _profile_retry.visible or not _status.text.is_empty())

func set_status(text: String, success: bool) -> void:
	_status.visible=not reading_brief and (not _profile_retry.visible or not text.is_empty())
	_status.text = text
	_status.tooltip_text = text
	_status.add_theme_color_override("font_color", Color("#a7e790") if success else Color("#ff9981"))


func _label(caption: String, size: int, color: Color) -> Label:
	var item := Label.new()
	item.text = caption
	item.clip_text = true
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item.add_theme_font_size_override("font_size", size)
	item.add_theme_color_override("font_color", color)
	return item


func _add_button(parent: VBoxContainer, title: String, action: Callable, accent := false) -> Button:
	var key := Button.new()
	key.text = title
	key.custom_minimum_size.y = 38
	key.add_theme_font_size_override("font_size", 17)
	key.add_theme_color_override("font_color", Color("#151711") if accent else WHITE)
	key.add_theme_color_override("font_hover_color", Color("#151711") if accent else WHITE)
	key.add_theme_color_override("font_focus_color", Color("#151711") if accent else WHITE)
	key.add_theme_color_override("font_pressed_color", WHITE)
	key.add_theme_color_override("font_disabled_color", DIM)
	key.add_theme_stylebox_override("normal", _face(GOLD if accent else Color("#392e25"), Color("#aa875c"), false))
	key.add_theme_stylebox_override("hover", _face(Color("#f7c37a") if accent else Color("#564237"), GOLD, false))
	key.add_theme_stylebox_override("pressed", _face(Color("#5f4931"), GOLD, false))
	key.add_theme_stylebox_override("focus", _face(Color.TRANSPARENT, GOLD, true))
	key.add_theme_stylebox_override("disabled", _face(Color("#282623"), Color("#52473b"), false))
	key.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	key.pressed.connect(action)
	parent.add_child(key)
	_buttons.append(key)
	return key


func _face(fill: Color, edge: Color, outline: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(2)
	style.border_width_bottom = 4 if not outline else 2
	style.set_corner_radius_all(3)
	style.draw_center = not outline
	return style
