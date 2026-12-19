extends CanvasLayer
## Native mission pause panel. The caller owns pause state and each action.
signal continue_requested
signal save_requested
signal settings_requested
signal menu_requested
signal quit_requested

const WHITE := Color("#fff1d2")
const DIM := Color("#bca88c")
const GOLD := Color("#e9ad5b")
const STEEL := Color("#242421")

var _mission: Label
var _resume: Button
var _save: Button
var _status: Label
var _buttons: Array[Button] = []

func _ready() -> void:
	layer = 15
	var backdrop := ColorRect.new()
	backdrop.color = Color("#070a0cba")
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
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
	var title := _label("ЭКСПЕДИЦИЯ НА ПАУЗЕ", 21, GOLD)
	list.add_child(title)
	_mission = _label("", 15, DIM)
	_mission.custom_minimum_size.y = 25
	list.add_child(_mission)
	list.add_child(HSeparator.new())
	_resume = _add_button(list, "Продолжить", func(): continue_requested.emit(), true)
	_save = _add_button(list, "Сохранить миссию", func(): save_requested.emit())
	_add_button(list, "Графика и звук", func(): settings_requested.emit())
	_add_button(list, "Главное меню", func(): menu_requested.emit())
	_add_button(list, "Выйти из игры", func(): quit_requested.emit())
	_status = _label("", 13, DIM)
	_status.custom_minimum_size.y = 20
	list.add_child(_status)
	hide()


func open(title: String, allow_save: bool) -> void:
	_mission.text = title if not title.is_empty() else "Текущая миссия"
	_save.disabled = not allow_save
	_save.tooltip_text = "" if allow_save else "Сохранение в этой миссии сейчас недоступно."
	set_status("", true)
	show()
	focus_continue()


func focus_continue() -> void:
	if visible:
		_resume.grab_focus()


func set_status(text: String, success: bool) -> void:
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
