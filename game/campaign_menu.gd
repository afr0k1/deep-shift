extends CanvasLayer
## Expedition terminal: mission selection, checkpoint resume and graphics settings.
signal mission_selected(id: String)
signal continue_requested
signal mission_checkpoint_requested(id: String)
signal settings_requested
signal quit_requested
signal profile_retry_requested
signal campaign_slot_requested(slot: int)
var _profile_retry:Button

const TouchHelp=preload("res://game/touch_help.gd")
const WHITE := Color("#fff1d2")
const DIM := Color("#c1b19b")
const GOLD := Color("#f0ad48")
const AMBER := Color("#ffcf72")
const DARK := Color("#1b1715")
const SIZE := Vector2(1080, 680)

var _catalog: Array
var _best_ticks:Dictionary={}
var _last_results:Dictionary={}
var _last_result_button:Button
var _last_result_body:Label
var _last_result_scroll:ScrollContainer
var _result_mission:Dictionary={}
var _result_index:=-1
var _showing_result:=false
const CampaignResult = preload("res://game/campaign_result.gd")
var _done: Array
var _earned_practices: Array = []
var _training_next: Button
var _training_hint: Label
var _new_paths:Array=[]
var _checkpoints: Array = []
var _page := "home"
var _active_campaign_slot := 1
var _campaign_summaries: Array = []
var _campaign_slot_error := ""
var _can_switch_campaign := true
var _campaign_profile_blocked := false
var _campaign_slot_button: Button
var _campaign_slot_rows: Array[Button] = []
var _surface := Control.new()
var _stage := Control.new()
var _art := Control.new()
var _content := Control.new()
var _brief: Control
var _brief_body: Label
var _brief_indicator: Label
var _brief_previous: Button
var _brief_next: Button
var _brief_page := 0
var _brief_pages := 1
var _brief_per_page := 0
const SHIFT_COVER = preload("res://game/visual/shift_cover.webp")
var _rows: Array[Button] = []
var _continue_available := false
var _continue_caption := ""
var _continue_button: Button
var _checkpoint_label: Label
var _carrier_practice_resume := false
var _advanced_practice_resume := false
var _laser_practice_resume := false
var _belt_practice_resume := false
var _crusher_practice_resume := false
var _power_practice_resume := false
var _power_reserve_practice_resume := false
var _relay_practice_resume := false
var _slug_practice_resume := false
const MissionCatalog := preload("res://missions/campaign.gd")
const ADVANCED_PRACTICE_ID := MissionCatalog.ADVANCED_PRACTICE_ID
const LASER_PRACTICE_ID := MissionCatalog.LASER_PRACTICE_ID
const BELT_PRACTICE_ID := MissionCatalog.BELT_PRACTICE_ID
const CRUSHER_PRACTICE_ID := MissionCatalog.CRUSHER_PRACTICE_ID

func _ready() -> void:
	layer = 12
	add_child(_surface)
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_surface.draw.connect(func(): _surface.draw_rect(Rect2(Vector2.ZERO, _surface.size), DARK))
	_surface.resized.connect(_fit)
	_surface.add_child(_stage)
	_stage.size = SIZE
	_stage.add_child(_art)
	_art.size = SIZE
	_art.draw.connect(_paint)
	_stage.add_child(_content)
	_content.size = SIZE
	_profile_retry=_button(_stage,"",Rect2(484,22,342,42),func():profile_retry_requested.emit(),true)
	_profile_retry.hide()
	_fit()
	hide()

func set_profile_retry(caption:String)->void:
	_profile_retry.text=caption
	_profile_retry.visible=not caption.is_empty()
	_can_switch_campaign=caption.is_empty()
	if _page == "slots" and visible:
		_campaign_slots()

## A slot is an independent campaign, not a target to overwrite with the active campaign.
## The data owner supplies summaries and reports errors without changing the active slot.
func set_campaign_slots(active: int, summaries: Array, error: String = "", can_switch: bool = true) -> void:
	_active_campaign_slot = clampi(active, 0, 5)
	_campaign_summaries = summaries.duplicate(true)
	_campaign_slot_error = error
	_can_switch_campaign = can_switch
	if _page == "slots" and visible:
		_campaign_slots()
	elif _page == "home" and is_instance_valid(_campaign_slot_button):
		_campaign_slot_button.text = _campaign_slot_caption()

## An unreadable profile is not an empty campaign. Only browsing other slots,
## settings and help is allowed until the player selects a readable profile.
func set_campaign_profile_blocked(blocked: bool) -> void:
	if _campaign_profile_blocked == blocked:
		return
	_campaign_profile_blocked = blocked
	if visible:
		if _page == "slots":
			_campaign_slots()
		elif _page == "home" and is_instance_valid(_campaign_slot_button):
			_home()
		elif blocked and _page in ["mission", "training", "map"]:
			_home()

func _campaign_slot_caption() -> String:
	return "Выбрать профиль" if _active_campaign_slot == 0 else "Профиль %d / 5" % _active_campaign_slot

func _campaign_slots() -> void:
	_screen("slots")
	_campaign_slot_rows.clear()
	_label(_content, "ПРОФИЛИ КАМПАНИИ", Rect2(52, 93, 970, 38), 25, GOLD)
	_label(_content, "Каждый профиль хранит свой прогресс, отряд и сохранения. Выбор другого профиля ничего не копирует и не стирает.", Rect2(52, 134, 970, 52), 19, WHITE)
	var first_available: Button
	for slot in range(1, 6):
		var record: Dictionary = {}
		for entry in _campaign_summaries:
			if entry is Dictionary and entry.get("slot") == slot:
				record = entry
				break
		var current := slot == _active_campaign_slot
		var blocked := bool(record.get("inaccessible", false)) or (current and _campaign_profile_blocked)
		var completed := int(record.get("completed", 0))
		var training := int(record.get("training", 0))
		var practices:=clampi(int(record.get("practices",0)),0,9)
		var continuation := str(record.get("continuation", ""))
		var y := 197 + (slot - 1) * 73
		var caption := "%d   /   %s" % [slot, "Активный профиль" if current else "Выбрать профиль"]
		var row := _button(_content, caption, Rect2(52, y, 493, 61), func():
			if visible and _page == "slots" and _can_switch_campaign:
				campaign_slot_requested.emit(slot), current)
		row.disabled = current or blocked or not _can_switch_campaign
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.tooltip_text = "Текущий профиль" if current else ("Профиль недоступен" if blocked else "Переключить кампанию; её сохранения не будут изменены")
		_campaign_slot_rows.append(row)
		if not row.disabled and first_available == null:
			first_available = row
		var detail := "Недоступен — данные не будут изменены" if blocked else ("Вылазки: %d/25   ·   Уроки: %d/8" % [completed, training])
		if not blocked and practices>0:detail+="   ·   Практики: %d/9"%practices
		if not blocked and completed == 0 and training == 0 and practices==0 and continuation.is_empty():
			detail = "Пройденных заданий пока нет"
		_label(_content, detail, Rect2(576, y + 4, 450, 25), 15 if practices>0 and not blocked else 17, GOLD if current else WHITE)
		if not blocked:
			var state := _label(_content, "Продолжить: " + continuation if not continuation.is_empty() else "Нет ручного сохранения", Rect2(576, y + 31, 450, 30), 16, DIM)
			state.autowrap_mode = TextServer.AUTOWRAP_OFF
			state.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			state.tooltip_text = state.text
	if not _can_switch_campaign:
		_label(_content, "Сначала повторите запись текущего профиля.", Rect2(52, 574, 970, 27), 17, AMBER)
	elif _campaign_profile_blocked:
		_label(_content, "Текущий профиль недоступен. Выберите другой; прежние данные не будут изменены.", Rect2(52, 574, 970, 27), 17, AMBER)
	if not _campaign_slot_error.is_empty():
		_label(_content, _campaign_slot_error, Rect2(52, 603, 970, 42), 16, AMBER)
	if first_available != null:
		first_available.grab_focus()
	else:
		for child in _content.get_children():
			if child is Button and not child.disabled:
				child.grab_focus()
				break

var _touch_safe_rect:=Rect2()
func set_touch_safe_rect(safe:Rect2)->void:
	_touch_safe_rect=safe
	_fit()

func _fit() -> void:
	var safe:=_touch_safe_rect if _touch_safe_rect.has_area() else Rect2(Vector2.ZERO,_surface.size)
	var ratio := minf(safe.size.x / SIZE.x, safe.size.y / SIZE.y)
	_stage.scale = Vector2.ONE * ratio
	_stage.position = safe.position+(safe.size - SIZE * ratio) / 2
	_surface.queue_redraw()

func show_campaign(missions: Array, completed: Array, checkpoints: Array = [], report_page: String = "", opened:Array=[], best:Dictionary={}, last_results:Dictionary={}, earned_practices:Array=[], focus_lesson:String="") -> void:
	_earned_practices=earned_practices.duplicate()
	_best_ticks=best.duplicate()
	_last_results=last_results.duplicate(true)
	_catalog = missions
	_done = completed
	_new_paths=[]
	if report_page=="mission" and not opened.is_empty():
		for m in _catalog:
			if m.kind=="mission" and _eligible(m) and not _done.has(m.id) and opened.has(m.id):_new_paths.append(m.id)
	_checkpoints = checkpoints.duplicate()
	show()
	if not _campaign_profile_blocked and report_page in ["mission", "training"]:
		_list(report_page, true, focus_lesson)
	else:
		_home()

func set_advanced_practice_resume(available: bool, laser_available := false, belt_available := false, crusher_available := false, power_available := false, reserve_available := false, relay_available := false, slug_available := false, carrier_available := false) -> void:
	_advanced_practice_resume = available
	_laser_practice_resume = laser_available
	_belt_practice_resume = belt_available
	_crusher_practice_resume = crusher_available
	_power_practice_resume = power_available
	_power_reserve_practice_resume = reserve_available
	_relay_practice_resume = relay_available
	_slug_practice_resume = slug_available
	_carrier_practice_resume = carrier_available

func set_continue_available(enabled: bool, caption: String = "") -> void:
	_continue_available = enabled
	_continue_caption = caption
	_sync_continue()

func _sync_continue() -> void:
	if _page != "home" or not is_instance_valid(_continue_button):
		return
	if _campaign_profile_blocked:
		_continue_button.disabled = true
		_continue_button.text = "Продолжить"
		_continue_button.tooltip_text = "Данные профиля не удалось прочитать."
		_checkpoint_label.tooltip_text = "Выберите другой профиль. Недоступные данные не будут изменены."
		_checkpoint_label.text = "Профиль недоступен. Выберите другой."
		return
	_continue_button.disabled = not _continue_available
	_continue_button.text = "Продолжить ручное сохранение" if _continue_available else "Продолжить"
	_continue_button.tooltip_text = _continue_caption if _continue_available else "Нет сохранённой вылазки."
	_checkpoint_label.tooltip_text = _continue_caption
	_checkpoint_label.text = _continue_caption if _continue_available and not _continue_caption.is_empty() else (
		"Сохранённая вылазка" if _continue_available else "Нет сохранённой вылазки")

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and _page in ["mission","training","map"] and _brief_pages>1 and event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
		_set_brief_page(_brief_page + (1 if event.keycode==KEY_PAGEDOWN else -1))
		get_viewport().set_input_as_handled()
		return
	if visible and event.is_action_pressed("ui_cancel") and _page != "home":
		_back_from_page()
		get_viewport().set_input_as_handled()

func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _screen(page: String) -> void:
	_showing_result=false
	_result_mission={}
	_result_index=-1
	_last_result_button=null
	_last_result_body=null
	_last_result_scroll=null
	_training_next=null
	_training_hint=null
	_brief_pages = 1
	_page = page
	_art.queue_redraw()
	_rows.clear()
	_clear(_content)
	_label(_content, "DS-01   /   ПОДЗЕМНЫЕ ЭКСПЕДИЦИИ", Rect2(52, 26, 520, 32), 15, GOLD)
	if page != "home":
		_button(_content, ("Назад" if TouchHelp.enabled() else "Назад   ·   Esc"), Rect2(841, 22, 185, 42), _back_from_page)

func _back_from_page() -> void:
	if _showing_result:
		_toggle_last_result()
		return
	_home()

func _style(bg: Color, edge: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(2)
	s.border_width_top = 3
	s.border_width_bottom = 4
	s.set_corner_radius_all(2)
	s.shadow_color = Color("#0a0808d0")
	s.shadow_size = 3
	s.shadow_offset = Vector2(0, 3)
	s.content_margin_left = 14
	s.content_margin_right = 14
	return s

func _place(parent: Control, child: Control, rect: Rect2) -> void:
	parent.add_child(child)
	child.position = rect.position
	child.size = rect.size

func _label(parent: Control, caption: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = caption
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	_place(parent, l, rect)
	return l

func _button(parent: Control, caption: String, rect: Rect2, action: Callable, accent := false) -> Button:
	var b := Button.new()
	b.text = caption
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_stylebox_override("normal", _style(GOLD if accent else Color("#352a23"), GOLD if accent else Color("#836b51")))
	b.add_theme_stylebox_override("hover", _style(Color("#ffd588") if accent else Color("#554031"), GOLD))
	b.add_theme_stylebox_override("pressed", _style(AMBER, AMBER))
	var focus := _style(Color.TRANSPARENT, AMBER)
	focus.draw_center = false
	focus.shadow_size = 0
	b.add_theme_stylebox_override("focus", focus)
	b.add_theme_stylebox_override("disabled", _style(DARK, Color("#5f5244")))
	for key in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(key, DARK if accent else WHITE)
	b.add_theme_color_override("font_pressed_color", DARK)
	b.add_theme_color_override("font_disabled_color", DIM)
	b.pressed.connect(action)
	_place(parent, b, rect)
	return b

func _eligible(m: Dictionary) -> bool:
	return m.ready and m.unlocked

func _first_new_path()->Dictionary:
	if not _new_paths.is_empty():
		for m in _catalog:
			if m.id==_new_paths[0]:return m
	return {}

func _launch(m: Dictionary) -> void:
	if visible and not _campaign_profile_blocked and _eligible(m):
		hide()
		mission_selected.emit(str(m.id))

func _home() -> void:
	_screen("home")
	_campaign_slot_button = _button(_content, _campaign_slot_caption(), Rect2(841, 22, 185, 42), _campaign_slots)
	_campaign_slot_button.tooltip_text = "Пять независимых кампаний и их сохранения"
	var next := {}
	var total := {"mission":0, "training":0}
	var finished := {"mission":0, "training":0}
	for m in _catalog:
		if m.ready and total.has(m.kind):
			total[m.kind] += 1
			if m.id in _done:
				finished[m.kind] += 1
		if _eligible(m) and not m.id in _done:
			if next.is_empty() or (next.kind == "training" and m.kind == "mission"):
				next = m
	if not _new_paths.is_empty():next=_first_new_path()
	var heading := _label(_content, "DEEP SHIFT", Rect2(56, 109, 405, 57), 47, WHITE)
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_shadow_color", Color("#291507"))
	heading.add_theme_constant_override("shadow_offset_y", 2)
	_label(_content, "Прогресс недоступен" if _campaign_profile_blocked else "Вылазки: %d/%d   ·   Обучение: %d/%d" % [finished.mission, total.mission, finished.training, total.training], Rect2(57, 178, 410, 34), 18, AMBER if _campaign_profile_blocked else DIM)
	_continue_button = _button(_content, "Продолжить", Rect2(56, 233, 410, 62), func():
		if _continue_available and not _campaign_profile_blocked:
			continue_requested.emit(), true)
	_checkpoint_label = _label(_content, "", Rect2(58, 300, 407, 29), 16, DIM)
	_sync_continue()
	var mission_caption := "Выбор миссии"
	var launch := _list.bind("mission")
	if not next.is_empty() and not _campaign_profile_blocked:
		if next.kind == "training":
			mission_caption = "К следующему уроку" if finished.training else "К первому уроку"
		else:
			mission_caption = "К следующей вылазке" if finished.mission else "К первой вылазке"
		# First-time players see the same briefing and checkpoint choices as in the list.
		launch = _list.bind(str(next.kind), true)
		_label(_content, str(next.title), Rect2(58, 384, 407, 28), 16, GOLD)
	var start := _button(_content, mission_caption, Rect2(56, 339, 410, 45), launch, not _continue_available)
	start.disabled = _campaign_profile_blocked
	_button(_content, "Кампания", Rect2(56, 432, 410, 46), _list.bind("mission")).disabled = _campaign_profile_blocked
	_button(_content, "Обучение", Rect2(56, 487, 410, 46), _list.bind("training")).disabled = _campaign_profile_blocked
	_button(_content, ("Жесты и справка" if TouchHelp.enabled() else "Справочник"), Rect2(56, 542, 198, 46), _guide)
	_button(_content, "Графика и звук", Rect2(268, 542, 198, 46), func(): settings_requested.emit())
	_button(_content, "Выйти из игры", Rect2(56, 597, 410, 42), func(): quit_requested.emit())
	if _campaign_profile_blocked:
		_campaign_slot_button.grab_focus()
	elif _continue_available:
		_continue_button.grab_focus()
	else:
		start.grab_focus()

func _list(kind: String, prefer_unfinished: bool = false, focus_lesson: String = "") -> void:
	if _campaign_profile_blocked:return
	_screen(kind)
	var active := _campaign_tabs(kind)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_place(_content, scroll, Rect2(52, 157, 493, 476))
	var items := VBoxContainer.new()
	items.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	items.add_theme_constant_override("separation", 6)
	scroll.add_child(items)
	_brief = Control.new()
	_place(_content, _brief, Rect2(571, 157, 457, 476))
	var first := {}
	for m in _catalog:
		if m.kind != kind:
			continue
		var prefix := "Сохранено" if m.id in _checkpoints else (("Готово" if m.id in _done else "Доступно") if _eligible(m) else ("Закрыто" if m.ready else "В работе"))
		if m.id in _new_paths:prefix="Новая"
		var line := _button(items, "%02d   %s   /   %s" % [_rows.size() + 1, prefix, m.title], Rect2(), _detail.bind(m, _rows.size()))
		line.custom_minimum_size.y = 55
		line.alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.tooltip_text = ("Только что открыто: " if m.id in _new_paths else "")+str(m.title)
		if m.id in _done and _last_results.has(m.id):line.tooltip_text+=" · Итог сохранён"
		line.add_theme_font_size_override("font_size", 17)
		line.focus_entered.connect(_detail.bind(m, _rows.size()))
		_rows.append(line)
		if first.is_empty() or (_eligible(m) and (not _eligible(first) or (prefer_unfinished and first.id in _done and not m.id in _done))):
			first = m
	if kind=="mission" and not _new_paths.is_empty():first=_first_new_path()
	if kind=="training" and not focus_lesson.is_empty():
		for m in _catalog:
			if m.kind==kind and m.id==focus_lesson:
				first=m
				break
	if not first.is_empty():
		_rows[_catalog.filter(func(m): return m.kind == kind).find(first)].grab_focus()
	else:
		_label(_brief, "Нет вылазок в этой категории.", Rect2(0, 0, 440, 100), 22, WHITE)
		active.grab_focus()

func _campaign_tabs(active: String) -> Button:
	var current: Button
	var pages := ["mission","map","training"]
	var labels := ["Кампания","Карта","Обучение"]
	for i in pages.size():
		var id: String = pages[i]
		var action := _map if id == "map" else _list.bind(id)
		var tab := _button(_content,labels[i],Rect2(52+i*165,90,157,48),action,id == active)
		if id == active:
			current = tab
	if active in ["mission","map"]:
		_last_result_button=_button(_content,"Последний итог",Rect2(571,90,457,48),_toggle_last_result)
		_last_result_button.hide()
	elif active=="training":
		_training_hint=_label(_content,"",Rect2(571,90,230,48),14,GOLD)
		_training_next=_button(_content,"",Rect2(809,90,219,48),_select_next_lesson)
		_training_hint.hide()
		_training_next.hide()
	return current

func _select_next_lesson() -> void:
	if not visible or _page!="training" or _campaign_profile_blocked or not is_instance_valid(_training_next) or not _training_next.visible:
		return
	var target:=str(_training_next.get_meta("next_lesson",""))
	var lessons:=_catalog.filter(func(m): return m.kind=="training")
	for i in lessons.size():
		if lessons[i].id==target and _eligible(lessons[i]):
			_rows[i].grab_focus()
			return

func _sync_training_route(parent:Dictionary) -> void:
	if not is_instance_valid(_training_hint) or not is_instance_valid(_training_next):return
	_training_hint.hide()
	_training_next.hide()
	if _training_next.has_meta("next_lesson"):_training_next.remove_meta("next_lesson")
	if parent.id not in _done:return
	var practice_ids: Array=[]
	for id in [BELT_PRACTICE_ID,MissionCatalog.POWER_PRACTICE_ID,MissionCatalog.POWER_RESERVE_PRACTICE_ID,MissionCatalog.CARRIER_PRACTICE_ID,ADVANCED_PRACTICE_ID,LASER_PRACTICE_ID,CRUSHER_PRACTICE_ID,MissionCatalog.DRILL_RELAY_PRACTICE_ID,MissionCatalog.SLUG_PRACTICE_ID]:
		if MissionCatalog.practice_parent(id)==parent.id:practice_ids.append(id)
	if practice_ids.is_empty():return
	var earned:=practice_ids.filter(func(id):return id in _earned_practices).size()
	_training_hint.text="Практики пройдены: %d/%d"%[earned,practice_ids.size()] if earned==practice_ids.size() else "Рекомендуем практики\nНеобязательно · %d/%d"%[earned,practice_ids.size()]
	_training_hint.show()
	var lessons:=_catalog.filter(func(m): return m.kind=="training")
	var i:=lessons.find(parent)+1
	if i>0 and i<lessons.size() and _eligible(lessons[i]):
		var id:String=lessons[i].id
		_training_next.text="К уроку %s →"%id.substr(1)
		_training_next.tooltip_text="Открыть карточку следующего урока, не начиная его. Практики необязательны."
		_training_next.set_meta("next_lesson",id)
		_training_next.show()

func _map() -> void:
	if _campaign_profile_blocked:return
	_screen("map")
	_campaign_tabs("map")
	var board := Panel.new()
	board.add_theme_stylebox_override("panel",_style(Color("#27231e"),Color("#7d694d")))
	_place(_content,board,Rect2(52,157,493,476))
	var map_lines := Control.new()
	map_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(board,map_lines,Rect2(Vector2.ZERO,board.size))
	var legend := _label(board,"✓ Пройдено     + Новое     • Доступно     ○ Закрыто" if not _new_paths.is_empty() else "✓ Пройдено     • Доступно     ○ Закрыто",Rect2(18,449,457,21),13,DIM)
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_brief = Control.new()
	_place(_content,_brief,Rect2(571,157,457,476))
	var missions: Array = _catalog.filter(func(m): return m.kind == "mission")
	var points := {}
	var grouped := {}
	var tier_count := 0
	for m in missions:
		if not grouped.has(m.tier):
			grouped[m.tier] = []
		grouped[m.tier].append(m)
		tier_count = maxi(tier_count,int(m.tier))
	for tier in range(1,tier_count+1):
		var row: Array = grouped.get(tier,[])
		for i in row.size():
			points[row[i].id] = Vector2(247+(float(i)-float(row.size()-1)*0.5)*134,28+(tier-1)*33)
	map_lines.draw.connect(func():
		for tier in range(1,tier_count+1):
			var y := 28 + (tier-1)*33
			var tone: Color = [Color("#322820"),Color("#292924"),Color("#27312d")][(tier-1)%3]
			map_lines.draw_rect(Rect2(9,y-16,475,33),tone)
			map_lines.draw_line(Vector2(15,y+16),Vector2(478,y+16),Color("#40342a"),1.0)
		for m in missions:
			for parent in m.get("unlock_ids", []):
				if not points.has(parent): continue
				var live: bool = parent in _done
				map_lines.draw_line(points[parent],points[m.id],Color("#bd9d59") if live else Color("#675341"),2.0,true))
	var first_index := 0
	var first_available := false
	for i in missions.size():
		var m: Dictionary = missions[i]
		var center: Vector2 = points[m.id]
		var label: String = str(m.id).substr(1)
		var ready: bool = _eligible(m)
		var completed_mission: bool = m.id in _done
		var marker := "✓ " if completed_mission else "+ " if m.id in _new_paths else "• " if ready else "○ "
		var node := _button(board,marker+label,Rect2(center-Vector2(39,13),Vector2(78,26)),_detail.bind(m,i),ready and not completed_mission)
		if completed_mission:
			node.add_theme_stylebox_override("normal",_style(Color("#303b29"),Color("#829955")))
		node.add_theme_font_size_override("font_size",15)
		node.add_theme_color_override("font_focus_color",DARK if ready and not completed_mission else WHITE)
		node.tooltip_text = str(m.title) + (" · пройдено" if completed_mission else " · только что открыто" if m.id in _new_paths else " · доступно" if ready else " · закрыто")
		if completed_mission and _best_ticks.has(m.id):node.tooltip_text+=" · "+_best_time(m.id)
		if completed_mission and _last_results.has(m.id):node.tooltip_text+=" · Итог сохранён"
		node.focus_entered.connect(_detail.bind(m,i))
		_rows.append(node)
		if ready and not completed_mission and not first_available:
			first_index = i
			first_available = true
		if not _new_paths.is_empty() and m.id==_new_paths[0]:first_index=i;first_available=true
	if not _rows.is_empty():
		_rows[first_index].grab_focus()

func _best_time(id:String)->String:
	var seconds:=floori(int(_best_ticks[id])*preload("res://game/mine_sim.gd").STEP)
	var stamp:=("%d:%02d:%02d"%[floori(seconds/3600.),floori(seconds/60.)%60,seconds%60]) if seconds>=3600 else ("%02d:%02d"%[floori(seconds/60.),seconds%60])
	return "Лучшее время: "+stamp

func _detail(m: Dictionary, index: int) -> void:
	_showing_result=false
	_last_result_body=null
	_last_result_scroll=null
	_result_mission=m
	_result_index=index
	if is_instance_valid(_last_result_button):
		var complete:bool=m.id in _done and m.kind=="mission"
		var recorded:bool=complete and _last_results.has(m.id)
		_last_result_button.visible=complete
		_last_result_button.disabled=not recorded
		_last_result_button.text="Последний успешный итог" if recorded else "Итог не записан"
		_last_result_button.tooltip_text="Открыть ведомость последней успешной вылазки" if recorded else "Нет достоверной записи о последнем прохождении."
	_sync_training_route(m)
	_clear(_brief)
	if _page != "map":
		for i in _rows.size():
			_rows[i].add_theme_color_override("font_color", GOLD if index == i else DIM)
		_rows[index].add_theme_color_override("font_focus_color", GOLD)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _style(Color("#241d19f9"), Color("#846846")))
	_place(_brief, panel, Rect2(Vector2.ZERO, _brief.size))
	_label(panel, "ЯРУС %02d   /   %s" % [m.tier, "ПРОЙДЕНО" if m.id in _done else "ИНСТРУКТАЖ"] + ("   /   "+_best_time(m.id) if m.id in _done and _best_ticks.has(m.id) else ""), Rect2(24, 24, 405, 30), 15, GOLD)
	var title := _label(panel, str(m.title), Rect2(24, 55, 405, 103), 28, WHITE)
	var briefing := str(m.get("briefing", ""))
	if not m.unlocked and not m.get("unlock_titles", []).is_empty():
		var unlocks: Array = m.unlock_titles
		var names := " / ".join(PackedStringArray(unlocks))
		briefing = ("Чтобы открыть, пройдите: " if unlocks.size() == 1 else "Достаточно пройти одну из миссий: ") + names
	var has_practice: bool = m.id in ["t02","t03","t04","t06","t07","t08"]
	if m.id == "t02":
		briefing = "Возьмите бур, лопату и молоток. Пробурите отмеченную стену и доставьте кристалл. Расчистка завала и укрепление стены необязательны."
	elif m.id == "t06":
		briefing = "Стройте по очереди: энергопуть, электростанцию и жизнеобеспечение. Шахтёры доставят материалы. Питание появится после постройки. Запаса хватит на всю цепочку."
	elif m.id == "t07":
		briefing = "Запитайте телеплощадку и закажите Granite Grinder (8). В южном штреке можно сравнить ручной бур и учебный Small Digger."
	var goal_label := _label(panel, TouchHelp.present(str(m.objective)), Rect2(24, 120, 405, 100), 19, WHITE)
	_brief_body = _label(panel, TouchHelp.present(briefing), Rect2(24, 220, 405, 100), 15 if has_practice else 17, DIM)
	if m.id == "t02":
		_practice_row(panel, BELT_PRACTICE_ID, "Практика: пояс инструментов", "Продолжить практику", "Заново", _belt_practice_resume, 331)
	elif m.id == "t03":
		_practice_row(panel, MissionCatalog.POWER_PRACTICE_ID, "Практика: электростанция", "Продолжить практику", "Заново", _power_practice_resume, 273)
		_practice_row(panel, MissionCatalog.POWER_RESERVE_PRACTICE_ID, "Практика: запас кристаллов", "Продолжить запас", "Сначала", _power_reserve_practice_resume, 331)
	elif m.id == "t04":
		_practice_row(panel, MissionCatalog.CARRIER_PRACTICE_ID, "Практика: грузовой паром", "Продолжить паром", "Заново", _carrier_practice_resume, 331)
	elif m.id == "t06":
		_practice_row(panel, ADVANCED_PRACTICE_ID, "Практика: супертелепорт", "Продолжить практику", "Заново", _advanced_practice_resume, 273)
		_practice_row(panel, LASER_PRACTICE_ID, "Практика: горный лазер", "Продолжить лазер", "Сначала", _laser_practice_resume, 331)
	elif m.id == "t07":
		_practice_row(panel, CRUSHER_PRACTICE_ID, "Практика: Chrome Crusher", "Продолжить практику", "Сначала", _crusher_practice_resume, 273)
		_practice_row(panel, MissionCatalog.DRILL_RELAY_PRACTICE_ID, "Практика: эстафета буров", "Продолжить эстафету", "Сначала", _relay_practice_resume, 331)
	elif m.id == "t08":
		_practice_row(panel, MissionCatalog.SLUG_PRACTICE_ID, "Практика: отпугиватель слизней", "Продолжить практику", "Заново", _slug_practice_resume, 331)
	var status := "Повторить" if m.id in _done else "Начать вылазку"
	if not m.ready:
		status = "В разработке"
	elif not m.unlocked:
		status = "Миссия закрыта"
	var has_checkpoint: bool = m.id in _checkpoints
	var go := _button(panel, "Начать заново" if has_checkpoint and _eligible(m) else status,
			Rect2(230,392,203,59) if has_checkpoint else Rect2(24,392,409,59), _launch.bind(m), not has_checkpoint)
	go.disabled = not _eligible(m)
	go.focus_neighbor_left = go.get_path_to(_rows[index])
	var primary := go
	if has_checkpoint:
		var resume := _button(panel, "Продолжить", Rect2(24,392,196,59), func():
			mission_checkpoint_requested.emit(str(m.id)), true)
		resume.tooltip_text = "Открыть последнее сохранение именно этой миссии."
		resume.focus_neighbor_left = resume.get_path_to(_rows[index])
		if not go.disabled:
			resume.focus_neighbor_right = resume.get_path_to(go)
			go.focus_neighbor_left = go.get_path_to(resume)
		primary = resume
	_rows[index].focus_neighbor_right = _rows[index].get_path_to(primary)
	if is_instance_valid(_last_result_button) and _last_result_button.visible and not _last_result_button.disabled:
		primary.focus_neighbor_top=primary.get_path_to(_last_result_button)
		_last_result_button.focus_neighbor_bottom=_last_result_button.get_path_to(primary)
		_last_result_button.focus_neighbor_left=_last_result_button.get_path_to(_rows[index])

	# File actions and practice launches stay in place. The body uses the space
	# actually needed by the title/goal and paginates only if it still overflows.
	var limit := 325 if m.id in ["t02","t04","t08"] else (267 if has_practice else 384)
	_layout_brief(panel,title,goal_label,limit)

func _toggle_last_result() -> void:
	if not visible or _page not in ["mission","map"] or _result_mission.is_empty():
		return
	if _showing_result:
		_detail(_result_mission,_result_index)
		_last_result_button.grab_focus()
		return
	var id:String=_result_mission.id
	if id not in _done or not _last_results.has(id) or not is_instance_valid(_last_result_button):
		return
	_showing_result=true
	_brief_pages=1
	_clear(_brief)
	var panel:=Panel.new()
	panel.add_theme_stylebox_override("panel",_style(Color("#241d19f9"),Color("#846846")))
	_place(_brief,panel,Rect2(Vector2.ZERO,_brief.size))
	_label(panel,"ПОСЛЕДНЯЯ УСПЕШНАЯ ВЫЛАЗКА",Rect2(24,22,409,30),16,GOLD)
	var title:=_label(panel,str(_result_mission.title),Rect2(24,56,409,70),25,WHITE)
	title.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	_label(panel,_best_time(id) if _best_ticks.has(id) else "Лучшее время: не записано",Rect2(24,129,409,30),16,AMBER)
	_last_result_scroll=ScrollContainer.new()
	_last_result_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_place(panel,_last_result_scroll,Rect2(24,168,409,278))
	_last_result_body=_label(_last_result_scroll,CampaignResult.format_record(_last_results[id]),Rect2(0,0,389,278),17,WHITE)
	_last_result_body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	_last_result_body.clip_text=false
	_last_result_body.mouse_filter=Control.MOUSE_FILTER_PASS
	_last_result_body.tooltip_text="Вскрыто стен: завершённое физическое вскрытие; без обвалов и расчистки щебня.\nНовые области: впервые обследованные исходные сухие области, а не все разведанные клетки.\nРуды принято: добыча, фактически принятая складом; без возвратов и поставок прямо на стройку.\nСтройки: завершённые экспедицией сооружения; без исходных зданий, дорог, улучшений и ремонта.\nНе записано — достоверной истории в исходном сохранении нет."
	_last_result_body.custom_minimum_size.x=389
	_last_result_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_last_result_button.text="Вернуться к инструктажу"
	_last_result_button.tooltip_text="Закрыть ведомость (Esc)"
	_last_result_button.focus_neighbor_bottom=_last_result_button.get_path_to(_rows[_result_index])
	# The row remains navigable; a new selection restores its briefing.
	_rows[_result_index].focus_neighbor_right=_rows[_result_index].get_path_to(_last_result_button)
	_last_result_button.grab_focus()

func _required_text_height(label:Label) -> float:
	var n:=maxi(1,label.get_line_count())
	return float(n*label.get_line_height()+(n-1)*label.get_theme_constant("line_spacing")+2)

func _layout_brief(panel:Control,title:Label,goal:Label,limit:float) -> void:
	if title.get_line_count()>1:
		title.add_theme_font_size_override("font_size",24)
	title.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	goal.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	_brief_body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	title.size.y=_required_text_height(title)
	goal.position.y=title.position.y+title.size.y+7
	goal.size.y=_required_text_height(goal)
	_brief_body.position.y=goal.position.y+goal.size.y+7
	var available:=limit-_brief_body.position.y
	var line_height:=_brief_body.get_line_height()
	var gap:=_brief_body.get_theme_constant("line_spacing")
	var total:=_brief_body.get_line_count()
	_brief_page=0
	_brief_pages=1
	_brief_body.size.y=available
	if _required_text_height(_brief_body)<=available:
		_brief_per_page=total
		return
	var nav_height:=29
	_brief_per_page=maxi(1,floori((available-nav_height-2+gap)/float(line_height+gap)))
	_brief_pages=ceili(float(total)/_brief_per_page)
	_brief_body.size.y=available-nav_height
	_brief_body.max_lines_visible=_brief_per_page
	_brief_previous=_button(panel,"◀",Rect2(24,limit-27,73,25),func():_set_brief_page(_brief_page-1))
	_brief_next=_button(panel,"▶",Rect2(356,limit-27,73,25),func():_set_brief_page(_brief_page+1))
	for nav in [_brief_previous,_brief_next]:
		nav.add_theme_font_size_override("font_size",14)
		nav.size.y=27
	_brief_previous.tooltip_text="Предыдущая страница инструктажа (Page Up)"
	_brief_next.tooltip_text="Следующая страница инструктажа (Page Down)"
	_brief_indicator=_label(panel,"",Rect2(102,limit-27,249,25),15,DIM)
	_brief_indicator.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_set_brief_page(0)

func _set_brief_page(i:int) -> void:
	if _brief_pages<=1 or not is_instance_valid(_brief_body):return
	_brief_page=clampi(i,0,_brief_pages-1)
	_brief_body.lines_skipped=_brief_page*_brief_per_page
	_brief_indicator.text="Инструктаж   %d / %d" % [_brief_page+1,_brief_pages]
	_brief_previous.disabled=_brief_page==0
	_brief_next.disabled=_brief_page+1==_brief_pages

func _guide() -> void:
	_screen("guide")
	_label(_content, ("Жесты и управление" if TouchHelp.enabled() else "Справочник"), Rect2(52, 82, 610, 72), 49, WHITE)
	var lines := [
		["01   /   Бурение", "Выбери «Бурение» и щёлкни по стене. Повторный щелчок отменит задачу. Экипаж сам дойдёт до места работы."],
		["02   /   Снабжение", "Следи за доставкой кристаллов на базу. Руда нужна для дорог и построек. Проверяй стоимость перед строительством."],
		["03   /   Техника", "Построй электростанцию и подключи телепорт к сети. Выбери «Техника» и нажми на работающий телепорт."],
		["04   /   Камера и отряд", "Колесо меняет масштаб. Зажатое колесо перемещает карту. Начни рамку ЛКМ на пустом месте и дай группе приказ ПКМ."]
	]
	if TouchHelp.enabled():lines=TouchHelp.QUICK
	for i in lines.size():
		var y := 174 + i * 112
		_label(_content, lines[i][0], Rect2(55, y, 580, 30), 19, AMBER)
		_label(_content, lines[i][1], Rect2(55, y + 34, 610, 77), 17, WHITE)
	(_content.get_child(1) as Button).grab_focus()

func _poly(points: Array, color: Color) -> void:
	_art.draw_colored_polygon(PackedVector2Array(points), color)

func _panel(rect: Rect2, face: Color) -> void:
	_art.draw_rect(rect, Color("#0d0b0a"))
	_art.draw_rect(rect.grow(-3), Color("#85674c"))
	_art.draw_rect(rect.grow(-7), Color("#382820"))
	_art.draw_rect(rect.grow(-10), face)
	_art.draw_line(rect.position + Vector2(10, 9), rect.position + Vector2(rect.size.x - 10, 9), Color("#b0906d"), 2)
	_art.draw_line(rect.end - Vector2(rect.size.x - 10, 9), rect.end - Vector2(10, 9), Color("#130e0c"), 2)
	for x in [rect.position.x + 14, rect.end.x - 14]:
		for y in [rect.position.y + 14, rect.end.y - 14]:
			_art.draw_circle(Vector2(x, y), 4, Color("#161210"), true, -1.0, true)
			_art.draw_line(Vector2(x - 2, y + 1), Vector2(x + 2, y - 1), Color("#947553"), 1)

func _paint() -> void:
	_art.draw_rect(Rect2(Vector2.ZERO, SIZE), Color("#211a17"))
	var stones := [Color("#342822"), Color("#2d211d"), Color("#261d1b"), Color("#382b23")]
	for y in range(0, 680, 47):
		for x in range(-65, 1080, 91):
			var ox := x + (int(y / 47.0) % 2) * 44
			var oy := y + ((x + 65) * 13 + y) % 13
			var p := Vector2(ox, oy)
			_poly([p, p + Vector2(77, 3), p + Vector2(89, 17), p + Vector2(73, 43), p + Vector2(2, 39)], stones[absi(x + y) % stones.size()])
	_panel(Rect2(21, 14, 1038, 58), Color("#292019"))
	if _page == "home":
		_panel(Rect2(22, 79, 480, 561), Color("#261e19"))
		_panel(Rect2(514, 79, 545, 561), Color("#201814"))
		_paint_mine()
	else:
		_panel(Rect2(23, 80, 1034, 570), Color("#241d19"))
		_art.draw_line(Vector2(557, 150), Vector2(557, 628), Color("#3d2c22"), 2)
	_art.draw_line(Vector2(27, 653), Vector2(1053, 653), Color("#9c7145"), 2)
	_hazard_strip(Vector2(37, 660), 1004, 10)

func _hazard_strip(pos: Vector2, width: int, height: int) -> void:
	_art.draw_rect(Rect2(pos, Vector2(width, height)), Color("#120f0e"))
	for x in range(0, width - 18, 30):
		var p := pos + Vector2(x, 0)
		_poly([p + Vector2(11, 0), p + Vector2(24, 0), p + Vector2(13, height), p + Vector2(0, height)], Color("#b67c39"))

func _paint_mine() -> void:
	_art.draw_texture_rect(SHIFT_COVER, Rect2(525, 91, 522, 535), false)

func _practice_row(panel: Control, id: String, start: String, resume: String, restart: String, saved: bool, y: int) -> void:
	var earned:=id in _earned_practices
	var status:="Пройдена" if earned else "Есть сохранение" if saved else "Не пройдена"
	var caption:=start.trim_prefix("Практика: ") + " · " + status
	var state:=_label(panel,caption,Rect2(24,y,409,19),13,AMBER if earned else DIM)
	state.set_meta("practice_id",id)
	state.set_meta("practice_status","earned" if earned else "saved" if saved else "new")
	state.tooltip_text="Практика успешно завершена в этом профиле" if earned else "Сохранение ещё не подтверждает успешное прохождение" if saved else "Успешное прохождение не записано"
	var primary_resume:=saved and not earned
	var practice:=_button(panel,(restart if saved else "Повторить практику") if earned else resume if saved else start,Rect2(24,y+20,275 if saved else 409,36),_launch_practice.bind(id,primary_resume),earned)
	practice.disabled=_campaign_profile_blocked
	practice.set_meta("practice_id",id)
	practice.set_meta("practice_action","resume" if primary_resume else "start")
	practice.tooltip_text="Начать практику заново; подтверждённый успех останется в профиле." if earned else "Дополнительное упражнение. Не входит в список или зачёт основных уроков."
	if saved:
		var alternate:=_button(panel,"Открыть F5" if earned else restart,Rect2(307,y+20,126,36),_launch_practice.bind(id,earned))
		alternate.disabled=_campaign_profile_blocked
		alternate.set_meta("practice_id",id)
		alternate.set_meta("practice_action","resume" if earned else "start")
		if earned:
			alternate.add_theme_font_size_override("font_size",16)
			alternate.tooltip_text="Продолжить отдельное сохранение F5; оно может быть сделано до успешного прохождения."

func _launch_practice(id:String,resume:bool)->void:
	if not visible or _page!="training" or _campaign_profile_blocked:return
	if resume:mission_checkpoint_requested.emit(id)
	else:mission_selected.emit(id)
