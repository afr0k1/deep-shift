extends CanvasLayer
## Expedition terminal: mission selection, checkpoint resume and graphics settings.
signal mission_selected(id: String)
signal continue_requested
signal mission_checkpoint_requested(id: String)
signal settings_requested
signal quit_requested

const WHITE := Color("#fff1d2")
const DIM := Color("#c1b19b")
const GOLD := Color("#f0ad48")
const AMBER := Color("#ffcf72")
const DARK := Color("#1b1715")
const SIZE := Vector2(1080, 680)

var _catalog: Array
var _done: Array
var _checkpoints: Array = []
var _page := "home"
var _surface := Control.new()
var _stage := Control.new()
var _art := Control.new()
var _content := Control.new()
var _brief: Control
var _time := 0.0
var _rows: Array[Button] = []
var _continue_available := false
var _continue_caption := ""
var _continue_button: Button
var _checkpoint_label: Label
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
	_fit()
	hide()

func _fit() -> void:
	var ratio := minf(_surface.size.x / SIZE.x, _surface.size.y / SIZE.y)
	_stage.scale = Vector2.ONE * ratio
	_stage.position = (_surface.size - SIZE * ratio) / 2
	_surface.queue_redraw()

func show_campaign(missions: Array, completed: Array, checkpoints: Array = []) -> void:
	_catalog = missions
	_done = completed
	_checkpoints = checkpoints.duplicate()
	show()
	_home()

func set_advanced_practice_resume(available: bool, laser_available := false, belt_available := false, crusher_available := false, power_available := false, reserve_available := false, relay_available := false, slug_available := false) -> void:
	_advanced_practice_resume = available
	_laser_practice_resume = laser_available
	_belt_practice_resume = belt_available
	_crusher_practice_resume = crusher_available
	_power_practice_resume = power_available
	_power_reserve_practice_resume = reserve_available
	_relay_practice_resume = relay_available
	_slug_practice_resume = slug_available

func set_continue_available(enabled: bool, caption: String = "") -> void:
	_continue_available = enabled
	_continue_caption = caption
	_sync_continue()

func _sync_continue() -> void:
	if _page != "home" or not is_instance_valid(_continue_button):
		return
	_continue_button.disabled = not _continue_available
	_continue_button.tooltip_text = _continue_caption if _continue_available else "Нет сохранённой вылазки."
	_checkpoint_label.text = _continue_caption if _continue_available and not _continue_caption.is_empty() else (
		"Сохранённая вылазка" if _continue_available else "Нет сохранённой вылазки")

func _process(delta: float) -> void:
	if visible:
		_time += delta
		_art.queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel") and _page != "home":
		_home()
		get_viewport().set_input_as_handled()

func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _screen(page: String) -> void:
	_page = page
	_rows.clear()
	_clear(_content)
	_label(_content, "DS-01   /   ПОДЗЕМНЫЕ ЭКСПЕДИЦИИ", Rect2(52, 26, 520, 32), 15, GOLD)
	if page != "home":
		_button(_content, "Назад   ·   Esc", Rect2(841, 22, 185, 42), _home)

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

func _launch(m: Dictionary) -> void:
	if visible and _eligible(m):
		hide()
		mission_selected.emit(str(m.id))

func _home() -> void:
	_screen("home")
	var next := {}
	var count := 0
	var finished := 0
	for m in _catalog:
		if m.ready:
			count += 1
			if m.id in _done:
				finished += 1
		if _eligible(m) and not m.id in _done:
			if next.is_empty() or (next.kind == "training" and m.kind == "mission"):
				next = m
	var heading := _label(_content, "DEEP SHIFT", Rect2(56, 109, 405, 57), 47, WHITE)
	heading.autowrap_mode = TextServer.AUTOWRAP_OFF
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_shadow_color", Color("#291507"))
	heading.add_theme_constant_override("shadow_offset_y", 2)
	_label(_content, "Завершено вылазок: %d / %d" % [finished, count], Rect2(57, 178, 410, 34), 18, DIM)
	_continue_button = _button(_content, "Продолжить", Rect2(56, 233, 410, 62), func():
		if _continue_available:
			continue_requested.emit(), true)
	_checkpoint_label = _label(_content, "", Rect2(58, 300, 407, 29), 16, DIM)
	_sync_continue()
	var mission_caption := "Выбор миссии"
	var launch := _list.bind("mission")
	if not next.is_empty():
		mission_caption = "Начать экспедицию" if _done.is_empty() else "Следующая вылазка"
		launch = _launch.bind(next)
		_label(_content, str(next.title), Rect2(58, 384, 407, 28), 16, GOLD)
	var start := _button(_content, mission_caption, Rect2(56, 339, 410, 45), launch, not _continue_available)
	_button(_content, "Кампания", Rect2(56, 432, 410, 46), _list.bind("mission"))
	_button(_content, "Обучение", Rect2(56, 487, 410, 46), _list.bind("training"))
	_button(_content, "Справочник", Rect2(56, 542, 198, 46), _guide)
	_button(_content, "Графика и звук", Rect2(268, 542, 198, 46), func(): settings_requested.emit())
	_button(_content, "Выйти из игры", Rect2(56, 597, 410, 42), func(): quit_requested.emit())
	_label(_content, "СТАНЦИЯ 01   /   КОНТРОЛЬ ДОСТУПА", Rect2(58, 646, 410, 24), 14, DIM)
	if _continue_available:
		_continue_button.grab_focus()
	else:
		start.grab_focus()

func _list(kind: String) -> void:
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
		var line := _button(items, "%02d   %s   /   %s" % [_rows.size() + 1, prefix, m.title], Rect2(), _detail.bind(m, _rows.size()))
		line.custom_minimum_size.y = 55
		line.alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.tooltip_text = str(m.title)
		line.add_theme_font_size_override("font_size", 17)
		line.focus_entered.connect(_detail.bind(m, _rows.size()))
		_rows.append(line)
		if first.is_empty() or (_eligible(m) and not _eligible(first)):
			first = m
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
	return current

func _map() -> void:
	_screen("map")
	_campaign_tabs("map")
	var board := Panel.new()
	board.add_theme_stylebox_override("panel",_style(Color("#27231e"),Color("#7d694d")))
	_place(_content,board,Rect2(52,157,493,476))
	var map_lines := Control.new()
	map_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(board,map_lines,Rect2(Vector2.ZERO,board.size))
	var legend := _label(board,"✓ Пройдено     • Доступно     ○ Закрыто",Rect2(18,449,457,21),13,DIM)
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
		var marker := "✓ " if completed_mission else "• " if ready else "○ "
		var node := _button(board,marker+label,Rect2(center-Vector2(39,13),Vector2(78,26)),_detail.bind(m,i),ready and not completed_mission)
		if completed_mission:
			node.add_theme_stylebox_override("normal",_style(Color("#303b29"),Color("#829955")))
		node.add_theme_font_size_override("font_size",15)
		node.add_theme_color_override("font_focus_color",DARK if ready and not completed_mission else WHITE)
		node.tooltip_text = str(m.title) + (" · пройдено" if completed_mission else " · доступно" if ready else " · закрыто")
		node.focus_entered.connect(_detail.bind(m,i))
		_rows.append(node)
		if ready and not completed_mission and not first_available:
			first_index = i
			first_available = true
	if not _rows.is_empty():
		_rows[first_index].grab_focus()

func _detail(m: Dictionary, index: int) -> void:
	_clear(_brief)
	if _page != "map":
		for i in _rows.size():
			_rows[i].add_theme_color_override("font_color", GOLD if index == i else DIM)
		_rows[index].add_theme_color_override("font_focus_color", GOLD)
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _style(Color("#241d19f9"), Color("#846846")))
	_place(_brief, panel, Rect2(Vector2.ZERO, _brief.size))
	_label(panel, "ЯРУС %02d   /   %s" % [m.tier, "ПРОЙДЕНО" if m.id in _done else "ИНСТРУКТАЖ"], Rect2(24, 24, 405, 30), 15, GOLD)
	_label(panel, str(m.title), Rect2(24, 63, 405, 103), 28, WHITE)
	var briefing := str(m.get("briefing", ""))
	if not m.unlocked and not m.get("unlock_titles", []).is_empty():
		var unlocks: Array = m.unlock_titles
		var names := " / ".join(PackedStringArray(unlocks))
		briefing = ("Чтобы открыть, пройдите: " if unlocks.size() == 1 else "Достаточно пройти одну из миссий: ") + names
	var has_practice: bool = m.id in ["t02","t03","t06","t07","t08"]
	if m.id == "t02":
		briefing = "Возьмите на складе бур, лопату и молоток. Откройте проход, расчистите завал, укрепите стену и доставьте кристалл. Твёрдой породе нужна техника."
	elif m.id == "t06":
		briefing = "Стройте по очереди: энергопуть, электростанцию и жизнеобеспечение. Шахтёры доставят материалы. Питание появится после постройки. Запаса хватит на всю цепочку."
	elif m.id == "t07":
		briefing = "Запитайте телеплощадку и закажите Granite Grinder (8). В южном штреке можно сравнить ручной бур и учебный Small Digger."
	_label(panel, str(m.objective), Rect2(24, 129 if has_practice else 165, 405, 72 if has_practice else 93), 19, WHITE)
	_label(panel, briefing, Rect2(24, 205 if has_practice else 264, 405, 95 if has_practice else 116), 15 if has_practice else 17, DIM)
	if m.id == "t02":
		_practice_row(panel, BELT_PRACTICE_ID, "Практика: пояс инструментов", "Продолжить практику", "Заново", _belt_practice_resume, 337)
	elif m.id == "t03":
		_practice_row(panel, MissionCatalog.POWER_PRACTICE_ID, "Практика: электростанция", "Продолжить практику", "Заново", _power_practice_resume, 306)
		_practice_row(panel, MissionCatalog.POWER_RESERVE_PRACTICE_ID, "Практика: запас кристаллов", "Продолжить запас", "Сначала", _power_reserve_practice_resume, 347)
	elif m.id == "t06":
		_practice_row(panel, ADVANCED_PRACTICE_ID, "Практика: супертелепорт", "Продолжить практику", "Заново", _advanced_practice_resume, 306)
		_practice_row(panel, LASER_PRACTICE_ID, "Практика: горный лазер", "Продолжить лазер", "Сначала", _laser_practice_resume, 347)
	elif m.id == "t07":
		_practice_row(panel, CRUSHER_PRACTICE_ID, "Практика: Chrome Crusher", "Продолжить практику", "Сначала", _crusher_practice_resume, 306)
		_practice_row(panel, MissionCatalog.DRILL_RELAY_PRACTICE_ID, "Практика: эстафета буров", "Продолжить эстафету", "Сначала", _relay_practice_resume, 347)
	elif m.id == "t08":
		_practice_row(panel, MissionCatalog.SLUG_PRACTICE_ID, "Практика: отпугиватель слизней", "Продолжить практику", "Заново", _slug_practice_resume, 337)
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

func _guide() -> void:
	_screen("guide")
	_label(_content, "Справочник", Rect2(52, 82, 610, 72), 49, WHITE)
	var lines := [
		["01   /   Бурение", "Выбери «Бурение» и щёлкни по стене. Повторный щелчок отменит задачу. Экипаж сам дойдёт до места работы."],
		["02   /   Снабжение", "Следи за доставкой кристаллов на базу. Руда нужна для дорог и построек. Проверяй стоимость перед строительством."],
		["03   /   Техника", "Построй электростанцию и подключи телепорт к сети. Выбери «Техника» и нажми на работающий телепорт."],
		["04   /   Камера и отряд", "Колесо меняет масштаб. Зажатое колесо перемещает карту. Начни рамку ЛКМ на пустом месте и дай группе приказ ПКМ."]
	]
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
	var glow := Vector2(784, 343)
	for i in range(21, 0, -1):
		_art.draw_circle(glow, float(i) * 10, Color(0.61, 0.30, 0.10, 0.032))
	# Broken rock faces frame a hand-built aperture.
	_poly([Vector2(526, 93), Vector2(1045, 93), Vector2(1045, 206), Vector2(1002, 174), Vector2(931, 183), Vector2(871, 148), Vector2(756, 157), Vector2(684, 184), Vector2(604, 163), Vector2(526, 225)], Color("#443022"))
	_poly([Vector2(526, 93), Vector2(725, 93), Vector2(620, 220), Vector2(606, 339), Vector2(648, 458), Vector2(526, 570)], Color("#382720"))
	_poly([Vector2(1045, 93), Vector2(955, 121), Vector2(971, 256), Vector2(929, 424), Vector2(1045, 552)], Color("#4b3426"))
	_poly([Vector2(527, 522), Vector2(667, 476), Vector2(764, 458), Vector2(872, 466), Vector2(1044, 519), Vector2(1044, 625), Vector2(527, 625)], Color("#4b3324"))
	_poly([Vector2(528, 550), Vector2(725, 495), Vector2(800, 468), Vector2(964, 509), Vector2(1044, 570), Vector2(1044, 628), Vector2(528, 628)], Color("#2b2320"))
	# Riveted opening, lamps and mine rails, intentionally separate from UI buttons.
	var arch := PackedVector2Array([Vector2(671, 511), Vector2(671, 278), Vector2(712, 216), Vector2(854, 216), Vector2(900, 275), Vector2(900, 490)])
	_art.draw_polyline(arch, Color("#201813"), 27, true)
	_art.draw_polyline(arch, Color("#836449"), 17, true)
	_art.draw_polyline(arch, Color("#a8865e"), 3, true)
	_art.draw_line(Vector2(754, 450), Vector2(666, 618), Color("#857360"), 6, true)
	_art.draw_line(Vector2(821, 450), Vector2(897, 618), Color("#857360"), 6, true)
	for i in range(7):
		var t := float(i * i) / 36.0
		_art.draw_line(Vector2(755, 451).lerp(Vector2(665, 613), t) - Vector2(9, 0), Vector2(820, 451).lerp(Vector2(897, 613), t) + Vector2(9, 0), Color("#553c2b"), 3.0 + 5.0 * t)
	for x in [697, 873]:
		var lamp := Vector2(x, 252)
		for j in range(4, 0, -1):
			_art.draw_circle(lamp, j * 9.0, Color(1.0, 0.57, 0.18, 0.07 + 0.02 * sin(_time * 2.8)))
		_art.draw_circle(lamp, 6, Color("#ffcf75"))
	# Mineral silhouettes add a small emerald accent to the otherwise warm scene.
	for i in range(5):
		var base := Vector2(916 + i * 18, 507 + absf(float(i - 2)) * 7)
		var tip := base + Vector2((i - 2) * 9, -84 + absf(float(i - 2)) * 15)
		var crown := base.lerp(tip, 0.72)
		_poly([base - Vector2(12, 0), crown - Vector2(14, 0), tip, crown + Vector2(13, 1), base + Vector2(11, 0)], Color("#27634a"))
		_poly([base, crown, tip, crown + Vector2(13, 1), base + Vector2(11, 0)], Color("#61a56b"))
		_art.draw_line(tip, crown - Vector2(14, 0), Color("#bdd692"), 1, true)
	_hazard_strip(Vector2(684, 283), 200, 8)
	for i in range(29):
		var p := Vector2(551 + (i * 197) % 471, 167 + fposmod(float(i * 83) - _time * (4 + i % 8), 415))
		_art.draw_circle(p, 1.0 + (i % 3) * 0.25, Color("#ffcc8b6a"))


func _practice_row(panel: Control, id: String, start: String, resume: String, restart: String, saved: bool, y: int) -> void:
	var practice := _button(panel, resume if saved else start, Rect2(24,y,275 if saved else 409,36), func():
		if saved:
			mission_checkpoint_requested.emit(id)
		else:
			mission_selected.emit(id))
	practice.tooltip_text = "Дополнительное упражнение. Не входит в список или зачёт основных уроков."
	if saved:
		_button(panel, restart, Rect2(307,y,126,36), func(): mission_selected.emit(id))
