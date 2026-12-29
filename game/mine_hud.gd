extends CanvasLayer
## Displays mission state, emitting intent without changing simulation state.

signal layout_changed(toolbar_right: float)
signal restart_requested
signal save_requested
signal repair_requested
signal structure_power_requested
signal dock_orientation_requested
signal cancel_site_requested
signal erosion_patch_requested
signal road_reclaim_requested
signal engineer_training_requested
signal sonic_exchange_requested
signal crew_stack_requested
signal stack_cycle_requested
signal truck_field_unload_requested
signal truck_pickup_requested(kind:String)
signal vehicle_upgrade_requested
signal engine_upgrade_requested
signal scanner_upgrade_requested
signal refinery_requested
signal refinery_auto_requested
signal transport_training_requested
signal miner_evacuation_requested
signal miner_drop_requested
signal personal_pick_requested(kind:String)
signal miner_tool_requested(tool: String)
signal personal_course_menu_changed
signal personal_course_requested(role: String)
signal miner_belt_requested
signal feed_worker_requested
signal defense_alert_requested
signal explosives_training_requested
signal stationary_mining_requested
signal energy_requested
signal geologist_training_requested
signal reinforcement_requested
signal main_reinforcement_requested
signal parked_board_requested
signal vehicle_dismount_requested
signal occupying_miner_requested
signal vehicle_return_requested
signal carrier_load_requested
signal rapid_rider_mode_requested
signal rapid_cargo_requested(action: String)
signal rockfall_focus_requested
signal landslide_impact_focus_requested
signal landslide_impact_dismiss_requested
signal rescue_notice_toggle_requested
signal rescue_notice_focus_requested
signal rescue_notice_dismiss_requested
signal rescue_notice_next_requested
signal terrain_card_requested(id:String)
signal field_goal_focus_requested
signal crystal_focus_requested
signal menu_requested
signal report_menu_requested
signal mode_selected(mode: String)
signal view_requested(mode: String)
signal time_requested(action: String)
signal priority_requested(action: String)
signal resource_priority_requested(action: String)

const INK := Color("#171a1ff9")
const EDGE := Color("#7d7a73")
const WHITE := Color("#eaf5f8")
const DIM := Color("#a2bcc8")
const MINT := Color("#52f8cf")
const COPPER := Color("#a56545")
const CRYSTAL_GREEN := Color("#91f44c")
const AMBER := Color("#ffc260")
const ALERT := Color("#ff8c83")
const TOOLS := [
	["dig", "Бурение", "Бесплатно", "Отметь стену для бурения или щебень для расчистки."],
	["reinforce", "Укрепить стену", "Молоток", "Выбери стену. Свободный шахтёр установит крепь; повторный клик отменяет работу."],
	["sonic_repellent", "Отпугнуть слизня", "Из склада", "Сначала выбери пешего шахтёра в режиме бурения. Затем включи эту команду и укажи разведанную сухую клетку."],
	["tool_store","Полевой склад","Без материалов","Постройте дополнительный склад одним пешим шахтёром. Сюда можно сдавать добычу и приходить за инструментами."],
	["road", "Дорожка", "1 руда", "Проложи дорожку от базы или запитанной клетки."],
	["power_station", "Электростанция", "2 руды + 1 кр.", "Выбери клетку пола рядом с базой или сетью."],
	["teleport_pad", "Телеплощадка", "2 руды + 1 кр.", "Нужны электростанция и свободная клетка у сети."],
	["support_station", "Станция воздуха", "2 руды + 1 кр.", "Нужны электростанция и свободная клетка у сети."],
	["mining_laser", "Проходческий лазер", "1 кр. + руда/блоки", "Тратит 15 руды или 3 блока и 1 кристалл. Нужны запитанные электростанция, телеплощадка и станция жизнеобеспечения II уровня. Режет разведанную породу на расстоянии до 5 клеток."],
	["geological_center", "Геологический центр", "3 заряж. кр. + руда/блоки", "Тратит 15 руды. Если руды меньше 15, вместо неё нужны 3 строительных блока. В обоих случаях нужны 3 заряженных кристалла и запитанная станция жизнеобеспечения II уровня. Две свободные клетки пола; кнопка Повернуть меняет направление площадки."],
	["ore_refinery", "Переработчик руды", "20 руды + 3 кр.", "Нужна запитанная станция жизнеобеспечения II уровня. Две свободные клетки пола и запитанная дорожка перед входом; Повернуть меняет направление. Перерабатывает руду в блоки."],
	["upgrade_station", "Станция улучшений", "20 руды + 3 кр.", "Нужна запитанная станция жизнеобеспечения второго уровня. Нужна запитанная дорожка под краном. Здесь шахтёры могут стать инженерами; второй уровень станции ускоряет монтаж вдвое."],
	["vehicle_empty_digger","Пустой Small Digger","1 кристалл","Запитанная площадка, электростанция и станция воздуха. После доставки назначьте обученного водителя."],
	["vehicle", "Small Digger", "2 руды + 1 кр.", "Выбери запитанную телеплощадку. Нужен свободный шахтёр."],
	["upgrade", "7  Улучшить", "5 руды или 1 блок", "Выбери запитанную станцию жизнеобеспечения. В классическом режиме также доступны склад инструментов и телеплощадка."],
	["vehicle_empty_grinder","Пустой Granite Grinder","3 кристалла","Запитанный полный супертелепорт, площадка I, электростанция и станция воздуха II. Затем назначьте водителя."],
	["vehicle_grinder", "8  Granite Grinder", "4 руды + 2 кр.", "Нужна запитанная телеплощадка. Быстро бурит твёрдую породу, но медленно едет."],
	["energy_fence", "Энергобарьер", "2 руды", "Отгоняет каменных монстров. Нужна запитанная электростанция; строй рядом с запитанной клеткой."],
	["super_teleport", "Супертелепорт", "20 руды + 2 кр.", "Нужны запитанная телеплощадка и станция жизнеобеспечения второго уровня. Принимает тяжёлую технику. Две клетки корпуса и две запитанные дорожки перед входом."],
	["vehicle_empty_dozer","Пустой Loader Dozer","4 кристалла","Запитанный полный супертелепорт, площадка II, электростанция и станция воздуха. Затем назначьте водителя."],
	["vehicle_loader_dozer", "Погрузчик-бульдозер", "4 кристалла", "Выбери запитанный супертелепорт. Нужен водитель. Быстро убирает щебень на суше, не бурит и не возит груз."],
	["vehicle_empty_chrome","Пустой Chrome Crusher","5 кристаллов","Запитанный улучшенный супертелепорт, склад, площадка I, электростанция и станция воздуха II. Затем назначьте водителя."],
	["vehicle_chrome_crusher", "Chrome Crusher", "5 кристаллов", "Выбери запитанный улучшенный супертелепорт. Нужен обученный водитель."],
	["vehicle_empty_small_cutter","Пустой Small Laser Cutter","3 кристалла","Запитанная площадка II, склад, электростанция и станция воздуха. Затем назначьте водителя."],
	["vehicle_small_laser_cutter", "Малый горный резак", "3 кристалла", "Выбери запитанную телеплощадку второго уровня. Нужны работающая станция воздуха и обученный водитель."],
	["vehicle_empty_large_cutter","Пустой Large Laser Cutter","4 кристалла","Запитанный улучшенный супертелепорт, склад, площадка I, электростанция и станция воздуха II. Затем назначьте водителя."],
	["vehicle_large_laser_cutter", "Большой горный резак", "4 кристалла", "Выбери улучшенный запитанный супертелепорт. Нужны станция воздуха II уровня и обученный водитель."],
	["crusher_beam", "Разрезать породу", "Расход заряда", "Наведи излучатель на разведанную стену в радиусе 3 клеток. Не стреляет сквозь породу или закрытые углы."],
	["vehicle_empty_tunnel","Пустой Tunnel Scout","3 кристалла","Запитанная площадка II, электростанция и станция воздуха. После доставки назначьте пилота."],
	["vehicle_tunnel_scout", "Туннельный разведчик", "3 кристалла", "Выбери запитанную телеплощадку второго уровня. Нужны запитанная станция жизнеобеспечения и обученный пилот. Летит над водой и лавой, но не через стены."],
	["vehicle_empty_carrier","Пустой Cargo Carrier","4 кристалла","Запитанные доки, склад, площадка I, электростанция, станция воздуха II и улучшенный супертелепорт. Затем назначьте моряка."],
	["vehicle_cargo_carrier", "Грузовой паром", "4 кристалла", "Выбери запитанные доки. Нужен свободный обученный моряк и свободная клетка воды у причала."],
	["vehicle_empty_scout","Пустой Hover Scout","1 кристалл","Выбери запитанную телеплощадку при работающей станции воздуха. Машина пока без водителя; затем нажми «Водитель»."],
	["vehicle_scout", "Разведчик Hover Scout", "1 кристалл", "Выбери запитанную телеплощадку. Нужны запитанная станция жизнеобеспечения и обученный водитель. Только по суше; не бурит и не возит груз."],
	["vehicle_empty_truck","Пустой самосвал","2 кристалла","Запитанная площадка и станция воздуха. Назначьте обученного водителя после доставки машины."],
	["vehicle_truck", "Самосвал", "2 кристалла", "Нужны запитанная телеплощадка и станция поддержки. Перевозит до трёх ресурсов за рейс, после улучшения — до шести. Не бурит."],
	["docks", "Док", "8 руды + 1 кр.", "Нужна запитанная телеплощадка. Построй док на берегу у воды."],
	["vehicle_empty_rider","Пустой Rapid Rider","2 кристалла","Запитанные доки, склад, телеплощадка I и электростанция. Затем назначьте моряка."],
	["vehicle_rider", "Rapid Rider", "2 кристалла", "Выбери запитанный док. Катер перевозит потерявшихся шахтёров через воду."],
	["collect", "Сбор ресурсов", "Приоритет", "Отметь кучу руды или кристаллов, чтобы шахтёры забрали её в первую очередь."],
	["dynamite", "9  Динамит", "Горные работы", "Открывает обычную и твёрдую породу. Сплошная скала непроходима."],
]

# Native delayed tooltip, with the same authored tool pictograms as the rail.
# Status is conveyed by a label as well as color, so grey is not the only cue.
# Native tooltip invokes the read-only roster lookup on demand, not every frame.
var reinforcement_forecast:Callable
class ReinforcementButton extends Button:
	var lookup:Callable
	var wrap_text:Callable
	func _get_tooltip(_at:Vector2)->String:
		if not is_visible_in_tree() or not lookup.is_valid():return tooltip_text
		var candidate:String=lookup.call()
		var text_value:=tooltip_text if candidate.is_empty() else tooltip_text+"\n"+candidate
		return wrap_text.call(text_value) if wrap_text.is_valid() else text_value

class DependencyButton extends Button:
	var base_tip:String=""
	var reserve_notice:=""
	func tip_with_notice()->String:return base_tip if reserve_notice.is_empty() else base_tip+"\n"+reserve_notice
	var dependency_rows:Array=[]
	var dependency_icons:Dictionary={}
	var active_card:WeakRef
	func set_dependencies(rows:Array,icons:Dictionary,notice:="")->void:
		reserve_notice=notice
		dependency_rows=rows
		dependency_icons=icons
		var details:PackedStringArray=[]
		for row in rows:details.append(("✓ " if row.ready else "○ ")+row.name+" · "+row.status)
		var message:=tip_with_notice()+("\nНеобходимые постройки:\n"+"\n".join(details) if not details.is_empty() else "")
		if tooltip_text!=message:tooltip_text=message
		# The pointer can stay over the button as a foundation finishes or a
		# power consumer changes state. Refresh an existing native card too.
		var opened:=active_card.get_ref() as PanelContainer if active_card!=null else null
		if is_instance_valid(opened) and not rows.is_empty():
			var column:=opened.get_child(0) as VBoxContainer
			if column.get_child_count()==rows.size()+2:
				column.get_child(0).text=tip_with_notice()
				for i in rows.size():_apply_row(column.get_child(i+2),rows[i])
	func _apply_row(line:HBoxContainer,row:Dictionary)->void:
		var icon:TextureRect=line.get_child(0)
		icon.texture=dependency_icons.get(row.kind)
		icon.modulate=Color.WHITE if row.ready else Color("#747b82")
		var label:Label=line.get_child(1)
		label.text=("✓ " if row.ready else "○ ")+row.name+" · "+row.status
		label.add_theme_color_override("font_color",Color("#52f8cf") if row.ready else Color("#a2bcc8"))
	func _make_custom_tooltip(_for_text:String)->Object:
		if dependency_rows.is_empty() or disabled:return null
		var panel:=PanelContainer.new()
		panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var box:=StyleBoxFlat.new()
		box.bg_color=Color("#191c21")
		box.border_color=Color("#a56545")
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:box.set_content_margin(side,8)
		panel.add_theme_stylebox_override("panel",box)
		var column:=VBoxContainer.new()
		column.mouse_filter=Control.MOUSE_FILTER_IGNORE
		panel.add_child(column)
		var title:=Label.new()
		title.text=tip_with_notice()
		title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		title.custom_minimum_size.x=270
		title.add_theme_font_size_override("font_size",13)
		title.add_theme_color_override("font_color",Color("#eaf5f8"))
		title.mouse_filter=Control.MOUSE_FILTER_IGNORE
		column.add_child(title)
		var heading:=Label.new()
		heading.text="Требуется · по разведанной карте"
		heading.add_theme_font_size_override("font_size",12)
		heading.add_theme_color_override("font_color",Color("#ffc260"))
		heading.mouse_filter=Control.MOUSE_FILTER_IGNORE
		column.add_child(heading)
		for row in dependency_rows:
			var line:=HBoxContainer.new()
			line.mouse_filter=Control.MOUSE_FILTER_IGNORE
			column.add_child(line)
			var icon:=TextureRect.new()
			icon.custom_minimum_size=Vector2(24,24)
			icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
			line.add_child(icon)
			var label:=Label.new()
			label.add_theme_font_size_override("font_size",12)
			label.mouse_filter=Control.MOUSE_FILTER_IGNORE
			line.add_child(label)
			_apply_row(line,row)
		active_card=weakref(panel)
		return panel

const DEPENDENCY_TOOLS:=["power_station","teleport_pad","support_station","energy_fence","docks","super_teleport","geological_center","ore_refinery","upgrade_station","mining_laser","vehicle_empty_scout","vehicle_empty_digger","vehicle_empty_truck","vehicle_empty_tunnel","vehicle_empty_dozer","vehicle_empty_grinder","vehicle_empty_chrome","vehicle_empty_large_cutter","vehicle_empty_small_cutter","vehicle_empty_rider","vehicle_empty_carrier"]
var _dependency_hover:String=""
var _dependency_sim:Variant=null
var _dependency_icons:Dictionary={}

var _root: Control
var _ui_scale_mode := "auto"
var _head: Panel
var _foot: Panel
var _rail: Panel
const QUICK_VEHICLE_ALTERNATIVES := {"vehicle_small_laser_cutter":"vehicle_empty_small_cutter","vehicle_large_laser_cutter":"vehicle_empty_large_cutter","vehicle_chrome_crusher":"vehicle_empty_chrome","vehicle_cargo_carrier":"vehicle_empty_carrier","vehicle_rider":"vehicle_empty_rider","vehicle":"vehicle_empty_digger","vehicle_truck":"vehicle_empty_truck","vehicle_scout":"vehicle_empty_scout","vehicle_tunnel_scout":"vehicle_empty_tunnel","vehicle_loader_dozer":"vehicle_empty_dozer","vehicle_grinder":"vehicle_empty_grinder"}
const HEAVY_VEHICLE_TOOLS := ["vehicle_grinder","vehicle_empty_grinder","vehicle_empty_dozer","vehicle_loader_dozer","vehicle_chrome_crusher","vehicle_empty_chrome","vehicle_large_laser_cutter","vehicle_empty_large_cutter","vehicle_cargo_carrier","vehicle_empty_carrier"]
var _tool_page := "mine"
var _page_caption: Label
var _page_buttons: Dictionary = {}
var _flight: Panel
var _defense_auto_guard := false
var _defense_button: Button
var _defense_available := false
var _freezer_available := false
var _pusher_available := false
var _light_guard_available := false
var _light_guard_spent := false
var _sonic_exchange:Button
var _exchange_kind:=""
var _sonic_available:=false
var _spanner_available := false
var _defense_active := false
var _steering: Control
var _home_cycle_button: Button
const TouchHelp=preload("res://game/touch_help.gd")
var _touch_keys: Dictionary = {}
var _touch_last_mode: String=""
var _touch_last_follow:=false
var _touch_last_group:=false
var _touch_group: Button
var _touch_camera_menu: MenuButton
var _crew_vitals_button: Button
var _priority: Panel
var _resource_controls: Control
var _resource_priority_buttons: Dictionary = {}
var _barrier_priority_button:Button
var _barrier_priority_visible:=false
var _resource_priority_active := false
var _split_pickup_mode := false
var _split_jobs_button: Button
var _resource_priority_state: Array = []
var _priority_show_auto := false
var _priority_has_order := false
var _terrain_card_panel: Panel
var _terrain_card_title: Label
var _terrain_card_status: Label
var _terrain_card_close: Button
var _terrain_card_scroll: ScrollContainer
var _terrain_card_rows: VBoxContainer
var _terrain_card_buttons: Dictionary = {}
var _terrain_card_reasons: Dictionary = {}
var _terrain_card_info: Dictionary = {}
var _terrain_card_ids: Array = []
var _inspection: Panel
var _miner_evacuation: Button
var _miner_drop: Button
var _personal_pick_keys:Dictionary={}
var _miner_dock: Panel
var _food_label: Label
var _food_action: Button
var _food_gauge: Control
var _food_percent := -1
var _food_state := "unavailable"
var _group_food_total := 0
var _group_food_ready := 0
var _group_food_explanation := ""
var _group_food_drawn := false

var _miner_label: Label
var _miner_task := ""
var _miner_command_hint := ""
var _miner_personal_wall := false
var _miner_personal_rubble := false
var _miner_custom_name:=""
var _miner_rename_allowed:=false
var _miner_shield_label: Label
var _miner_shield_bar: ProgressBar
var _miner_shield_active := false
var _miner_shield := 100
var _miner_shield_drawn := -1
var _miner_buttons: Dictionary = {}
var _miner_index := -1
var _miner_tools: Array = []
var _miner_pending := ""
var _miner_geologist := false
var _miner_pilot := false
var _integrity_line: Label
var _repair: Button
var _training: Button
var _training_label: Label
var _vehicle_info: Label
var _engine_info: Label
var _engine_action: Button
var _engine_available := false
var _engine_cost := 0
var _scanner_info:Label
var _scanner_action:Button
var _dozer_cargo_available:=false
var _large_dual_available:=false
var _scanner_available:=false
var _scanner_upgraded:=false
var _scanner_pending:=false
var _engine_upgraded := false
var _engine_pending := false
var _stud_count: Label
var _transport_count: Label
var _transport_label: Label
var _transport_action: Button
var _energy_label: Label
var _energy_action: Button
var _geology_label: Label
var _geology_action: Button
var _scout_status: Label
var _reinforcement_label: Label
var _parking_label: Label
var _carrier_label: Label
var _rapid_label: Label
var _rapid_cargo_label: Label
var _rapid_cargo_button: Button
var _rapid_cargo_active := false
var _rapid_cargo_kind := ""
var _rapid_cargo_take := false
var _rapid_cargo_deliver := false
var _rapid_mode_button: Button
var _rapid_active := false
var _rapid_manual := false
var _rapid_can_toggle := false
var _rapid_passenger := false
var _rapid_moored := false
var _explosives_label: Label
var _explosives_action: Button
var _explosives_active := false
var _explosives_available := false
var _explosives_pending := false
var _explosives_qualified := 0
var _explosives_level := 0
var _stationary_mining_label: Label
var _stationary_mining_button: Button
var _stationary_mining_active := false
var _stationary_mining_powered := false
var _stationary_mining_aiming := false
var _stationary_mining_can_arm := true
var _stationary_mining_left := 0
var _stationary_mining_max := 0
var _carrier_load: Button
var _carrier_active := false
var _carrier_loaded := false
var _carrier_foot_loaded := false
var _carrier_loadable := false
var _carrier_moving := false
var _parking_action: Button
var _return_label: Label
var _occupant_action: Button
var _return_action: Button
var _return_active := false
var _return_available := false
var _return_crystals := 0
var _return_water := false
var _return_ore:=0
var _return_building:=false
var _return_reason:=""
var _return_loaded:=false
var _return_primary_relocation:=false
var _parking_mode := ""
var _parking_vehicle := ""
var _parking_hull:=-1
var _parking_windup:=0
var _parking_available := false
var _parking_pending := false
var _reinforcement_button: Button
var _main_recruit_button: Button
var _main_recruit_glyph: TextureRect
var _main_recruit_offered := false
var _reinforcement_port := false
var _reinforcement_exit_blocked := false
var _reinforcement_powered := false
var _reinforcement_count := 0
var _reinforcement_limit := 0
var _reinforcement_remaining := -1.0
var _scout_active := false
var _scout_moving := false
var _scout_airborne := false
var _dozer_active := false
var _dozer_state := ""
var _dozer_load := 0
var _geology_available := false
var _geology_pending := false
var _geologists := 0
var _geology_level := 0
var _geology_range := 0
var _geology_contacts := 0
var _discharged: Label
var _energy_mode := ""
var _energy_percent := 0
var _energy_pending := false
var _energy_enabled := false
var _transport_role := ""
var _transport_available := false
var _transport_pending := false
var _drivers := 0
var _sailors := 0
var _pilots := 0
var _refinery_label: Label
var _refinery_auto_label: Label
var _refinery_auto_button: Button
var _refinery_auto_visible := false
var _refinery_auto_enabled := false
var _refinery_auto_powered := false
var _refinery_auto_input := 0
var _refinery_auto_recipe := 0
var _refinery_action: Button
var _refinery_available := false
var _refinery_pending := false
var _studs := 0
var _ore_per_stud := 5
var _refinery_phase := ""
var _refinery_arrived := 0
var _vehicle_action: Button
var _truck_load_status:=""
var _truck_load_kind:=""
var _crew_stack_position:=Vector2i.ZERO
var _crew_stack_cycle:Button
var _stack_cycle:Button
var _stack_position:=Vector2i.ZERO
var _truck_load_title:Label
var _truck_load_ore:Button
var _truck_load_crystal:Button
var _truck_field_status:=""
var _truck_field_units:=0
var _truck_field_capacity:=0
var _upgrade_vehicle_kind := ""
var _vehicle_upgraded := false
var _vehicle_upgrade_pending := false
var _training_available := false
var _training_pending := false
var _engineers := 0
var _selected_integrity := -1
var _power_label: Label
var _power_action: Button
var _dock_heading_label: Label
var _dock_heading_button: Button
var _site_materials:= ""
var _site_material_label:Label
var _site_cancel:Button
var _erosion_patch_label:Label
var _erosion_patch_button:Button
var _erosion_patch_active:=false
var _erosion_patch_affordable:=false
var _road_reclaim_label: Label
var _road_reclaim_button: Button
var _road_reclaim_active := false
var _road_reclaim_allowed := false
var _road_training_reclaim := true
var _dock_orientation_active := false
var _plant_orientation_active := false
var _geo_orientation_active := false
var _refinery_orientation_active := false
var _super_orientation_active := false
var _workshop_orientation_active := false
var _power_layout_active:=false
var _power_layout_step:=0
var _pad_layout_active:=false
var _support_layout_active:=false
var _pad_layout_step:=0
var _dock_layout_active:=false
var _dock_layout_step:=0
var _dock_heading := ""
var _power_active := false
var _power_actual := false
var _power_manual_off := false
var _repair_pending := false
var _repair_waiting := false
var _repair_assignee := 0
var _repair_work := -1
var _auto_button: Button
var _job_rows: Dictionary = {}
var _job_disclosure: Button
var _job_reset: Button
var _service_jobs_button: Button
var _jobs_open := false
var _display_jobs: Array = []
var _desk_focus_order: Array = []
var _paused_job_names: Array[String] = []
var _flight_buttons: Array[Button] = []
var _radar_key: Button
var _radar_unread := false
var _title: Label
var _goal_focus: Button
var _objective: Label
var _resources: Label
var _ore_readout: Label
var _delivery_readout: Label
var _operations: Label
var _oxygen: Label
var _crusher_active := false
var _crusher_pulses := 0
var _crusher_capacity := 4
var _hint: Label
var _tool_hint_text := ""
var _preview_reason := ""
var _preview_allowed := false
var _drill_helper_hint := false
var _dig_desk_mask := 0
var _belt_slots := 0
var _belt_available := false
var _belt_training := false
var _belt_action: Button
const COURSE_NAMES:={"driver":"Водитель","pilot":"Пилот","sailor":"Моряк","engineer":"Инженер","geologist":"Геолог","explosives":"Взрывник"}
const COURSE_STATES:={"ready":"Начать обучение этого шахтёра.","learned":"Уже обучен.","training":"Учится.","busy":"Сначала завершите текущее задание.","level":"Нужен склад II уровня.","dark":"На станции нет питания.","occupied":"Станция обучает другого шахтёра.","bay_busy":"Рабочее место мастерской занято.","no_route":"До станции нет разведанного пути."}
var _course_action:Button
var _course_keys:Dictionary={}
var _courses:Dictionary={}
var _course_open:=false

var _status: Label
var _erosion_warning: Label
var _rubble_count_only := false
var _rockfall_warning: Button
var _landslide_impact: Button
var _landslide_dismiss: Button
var _landslide_impact_count := 0
var _rescue_notice_badge: Button
var _rescue_notice_panel: Panel
var _rescue_notice_detail: Label
var _notice_panel_height:=108.0
var _rescue_notice_focus: Button
var _rescue_notice_close: Button
var _rescue_notice_next:Button
var _crystal_contact: Button
var _has_crystal_contact := false
var _menu: Button
var _progress: ProgressBar
var _victory: Panel
var _win_report_deferred:=false
func defer_win_report(value:bool)->void:
	if _win_report_deferred==value:return
	_win_report_deferred=value
	# render() caches simulation state, which does not change after victory.
	_last_state.clear()

var _report_badge: Label
var _report_heading: Label
var _result: Label
var _report_runtime: Label
var _report_survey: Label
var _ledger_button:Button
var _ledger:Label
var _finale_epilogue: Label
var _report_scene: Button
var _homecoming:Control
var _report_replay: Button
signal profile_retry_requested
var _profile_retry:Button
var _report_menu: Button
var _campaign_finale := false
var _campaign_finale_stock := -1
var _mode := "dig"
var _last_state: Array = []
var _critical_oxygen_phase: int = -1

var _last_inspection_state: Array = []
var _inspection_depth := 0
var _inspection_draws := 0
var _tools: Dictionary = {}
var _mission_title := "Шахта 01"
var _mission_objective := "Доставьте кристаллы на базу."
const CLASSIC_COSTS := {"road": "2 руды", "teleport_pad": "8 руды", "power_station": "12 руды + 2 кр."}
const CLASSIC_HINTS := {
	"teleport_pad": "После улучшения склада выбери свободную клетку рядом с сетью.",
	"power_station": "После улучшения телеплощадки выбери свободную клетку рядом с сетью.",
}

# 0 = historic recipe; 1 = offer ore; 2 = offer the refinery-block alternative.
var _bulk_price:=0
var _bulk_refinery:=false
var _bulk_super:=false
var _classic_power := false
var _classic_grinder_delivery:=false
var _dynamite_allowed := false
var _has_piles := false
var _fence_enabled := false
var _slug_repellent_allowed := false
var _allowed_modes: Array = []
var _field_store_enabled:=false
var _empty_scout_enabled:=false
var _empty_digger_enabled:=false
var _light_fleet_only:=false
var _has_air_limit := false
var _has_water := false
var _has_rescue_goal := false


func _ready() -> void:
	layer = 10
	_root = Control.new()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head = _panel(_root)
	_foot = _panel(_root)
	_rail = _panel(_root)
	_flight = _panel(_root)
	_defense_button = _button(_root, "Тревога", func(): defense_alert_requested.emit())
	_defense_button.add_theme_font_size_override("font_size", 12)
	_defense_button.hide()
	_steering = Control.new()
	_steering.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_steering)
	_steering.draw.connect(_draw_steering)
	if OS.has_feature("android") or "--touch-test" in OS.get_cmdline_user_args():
		for spec in [["Идти","touch_move",Vector2(0,0)],["Взять","touch_pickup",Vector2(66,0)],["Убрать","touch_rubble",Vector2(132,0)],["Помощь","touch_assist",Vector2(0,47)],["Пауза","touch_pause",Vector2(66,47)],["Цель","touch_goal",Vector2(132,47)],["↶","touch_rotate_l",Vector2(0,94)],["Камера","touch_camera",Vector2(66,94)],["↷","touch_rotate_r",Vector2(132,94)]]:
			var action: String=spec[1]
			var key:Button
			if action=="touch_camera":
				_touch_camera_menu=MenuButton.new()
				key=_button(_steering,spec[0],func():pass,false,_touch_camera_menu)
				var popup:=_touch_camera_menu.get_popup()
				popup.add_item("К базе / знакомым объектам",0)
				popup.add_item("Следующий шахтёр",1)
				popup.add_item("Обзор всей открытой зоны",2)
				popup.add_item("Жесты и управление",3)
				popup.id_pressed.connect(func(id:int):view_requested.emit(["home_cycle","touch_next_worker","touch_frame","touch_help"][id]))
				popup.add_theme_font_size_override("font_size",17)
				popup.add_theme_constant_override("v_separation",12)
				popup.visibility_changed.connect(func():
					if popup.visible:_clamp_touch_popup.call_deferred())
			else:key=_button(_steering,spec[0],func():view_requested.emit(action))
			key.focus_mode=Control.FOCUS_NONE
			key.toggle_mode=action in ["touch_move","touch_pickup","touch_rubble","touch_assist"]
			key.add_theme_font_size_override("font_size",14)
			_place(key,spec[2].x,spec[2].y,64,45)
			_touch_keys[action]=key
			if action in ["touch_move","touch_pickup","touch_rubble","touch_assist","touch_rotate_l","touch_rotate_r"]:
				key.button_down.connect(func():view_requested.emit("touch_hold_"+action.trim_prefix("touch_")))
				key.button_up.connect(func():view_requested.emit("touch_release_"+action.trim_prefix("touch_")))
	else:
		for spec in [["▲","pan_up",Vector2(43,7),"Сдвиг вверх"],["▼","pan_down",Vector2(43,73),"Сдвиг вниз"],["◀","pan_left",Vector2(10,40),"Сдвиг влево"],["▶","pan_right",Vector2(76,40),"Сдвиг вправо"],["+","zoom_in",Vector2(112,25),"Приблизить"],["−","zoom_out",Vector2(112,56),"Отдалить"]]:
			var id: String = spec[1]
			var key := _button(_steering, spec[0], func(): view_requested.emit(id))
			key.tooltip_text = spec[3]
			_place(key, spec[2].x, spec[2].y, 28, 27)
	# This camera command occupies the former decorative centre of the
	# steering pad; there is no new panel or change to its footprint.
	_home_cycle_button = _button(_steering, "", func(): view_requested.emit("home_cycle"))
	_home_cycle_button.accessibility_name = "К базе/объектам (Home)"
	_home_cycle_button.draw.connect(_draw_home_cycle_glyph)
	_home_cycle_button.tooltip_text = "К базе/объектам · Home\nПервое нажатие: известный основной склад. Повторно: другие разведанные строения; если их нет — видимый экипаж. Только камера."
	_place(_home_cycle_button, 43, 40, 28, 27)
	if not _touch_keys.is_empty():_home_cycle_button.hide()
	_crew_vitals_button = _button(_root,"Экипаж · U",func():view_requested.emit("crew_vitals"))
	_crew_vitals_button.add_theme_font_size_override("font_size",12)
	_crew_vitals_button.toggle_mode = true
	_crew_vitals_button.tooltip_text = "Показать текущие задачи шахтёров, а также щит и еду, где они используются · U"
	_crew_vitals_button.hide()
	if not _touch_keys.is_empty():
		_touch_group=_button(_root,"Группа",func():view_requested.emit("touch_group"))
		_touch_group.toggle_mode=true
		_touch_group.focus_mode=Control.FOCUS_NONE
		_touch_group.add_theme_font_size_override("font_size",12)
		_touch_group.hide()
	_miner_dock = _panel(_root)
	_miner_label = _label(_miner_dock, "", 13, MINT)
	_crew_stack_cycle=_button(_miner_dock,"",func():crew_stack_requested.emit())
	_crew_stack_cycle.add_theme_font_size_override("font_size",12)
	_crew_stack_cycle.tooltip_text="Выбрать следующего пешего шахтёра в этой точке. Это не приказ группе."
	_crew_stack_cycle.hide()
	_miner_label.mouse_filter=Control.MOUSE_FILTER_STOP
	if not _touch_keys.is_empty():
		_miner_label.gui_input.connect(func(event):
			if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed and _miner_rename_allowed:
				view_requested.emit("touch_name"))

	_place(_miner_label, 12, 6, 212, 19)
	_miner_shield_label = _label(_miner_dock, "", 11, MINT)
	_miner_shield_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place(_miner_shield_label, 151, 3, 73, 16)
	_miner_shield_bar = ProgressBar.new()
	_miner_shield_bar.show_percentage = false
	_miner_shield_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_miner_shield_bar.add_theme_stylebox_override("background", _box(Color("#242b30"), Color.TRANSPARENT, 2))
	_miner_dock.add_child(_miner_shield_bar)
	_place(_miner_shield_bar, 162, 20, 62, 3)
	_miner_shield_label.hide()
	_miner_shield_bar.hide()
	_miner_evacuation = _button(_miner_dock, "Телепорт на корабль", func(): miner_evacuation_requested.emit())
	_miner_evacuation.add_theme_font_size_override("font_size", 12)
	_miner_evacuation.hide()
	_miner_drop=_button(_miner_dock,"Оставить груз",func():miner_drop_requested.emit())
	_miner_drop.add_theme_font_size_override("font_size",12)
	_miner_drop.hide()
	for mineral:String in ["ore","crystal"]:
		var key:=_button(_miner_dock,"",func():personal_pick_requested.emit(mineral))
		key.add_theme_font_size_override("font_size",12);key.hide();_personal_pick_keys[mineral]=key
	for item in [["drill", "Бур", "бур"], ["shovel", "Лопата", "лопату"], ["hammer", "Молоток", "молоток"], ["freezer", "Заморозка", "заморозку"], ["pusher", "Толкатель", "толкатель"], ["spanner","Ключ","гаечный ключ"],["sonic","Отпугиватель","отпугиватель"],["light_guard","Световой луч","световой луч"]]:
		var id: String = item[0]
		var key := _button(_miner_dock, "", func(): miner_tool_requested.emit(id))
		key.add_theme_font_size_override("font_size", 11)
		var x := 8 + 74 * _miner_buttons.size()
		_place(key, x, 27, 72, 26)
		_miner_buttons[id] = [key, item[1], item[2]]
		if id in ["freezer","pusher","spanner","sonic","light_guard"]:
			key.hide()
	_sonic_exchange=_button(_miner_dock,"",func():sonic_exchange_requested.emit())
	_sonic_exchange.add_theme_font_size_override("font_size",11);_sonic_exchange.hide()
	_belt_action = _button(_miner_dock, "", func(): miner_belt_requested.emit())
	_belt_action.add_theme_font_size_override("font_size", 12)
	_belt_action.hide()
	_course_action=_button(_miner_dock,"Курсы",func():
		_course_open=not _course_open
		personal_course_menu_changed.emit()
		_refresh_miner())
	_course_action.add_theme_font_size_override("font_size",12);_course_action.hide()
	for role:String in COURSE_NAMES:
		var b:=_button(_miner_dock,COURSE_NAMES[role],func():personal_course_requested.emit(role))
		b.add_theme_font_size_override("font_size",11);b.hide();_course_keys[role]=b
	_food_label = _label(_miner_dock, "", 12, AMBER)
	_food_label.hide()
	_place(_food_label, 54, 59, 76, 22)
	_food_gauge = Control.new()
	_food_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_miner_dock.add_child(_food_gauge)
	_food_gauge.draw.connect(_draw_food_gauge)
	_place(_food_gauge, 10, 62, 40, 16)
	_food_gauge.hide()
	_food_action = _button(_miner_dock, "Покормить", func(): feed_worker_requested.emit())
	_food_action.add_theme_font_size_override("font_size", 12)
	_food_action.tooltip_text = "Отправить выбранного шахтёра поесть на станцию жизнеобеспечения."
	_place(_food_action, 135, 57, 92, 26)
	_food_action.hide()
	_miner_dock.hide()
	_inspection = _panel(_root)
	_integrity_line = _label(_inspection, "", 13, WHITE)
	_place(_integrity_line, 14, 8, 118, 24)
	_repair = _button(_inspection, "Ремонт", func(): repair_requested.emit())
	_repair.tooltip_text = "Поручить шахтёру ремонт выбранного здания."
	_place(_repair, 135, 8, 92, 26)
	_power_label = _label(_inspection, "", 11, WHITE)
	_power_action = _button(_inspection, "", func(): structure_power_requested.emit())
	_power_action.add_theme_font_size_override("font_size", 12)
	_power_label.hide()
	_power_action.hide()
	_training_label = _label(_inspection, "Инженеры", 13, MINT)
	_training = _button(_inspection, "Обучить", func(): engineer_training_requested.emit())
	_training.tooltip_text = "Поручить свободному шахтёру обучение на инженера."
	_vehicle_info = _label(_inspection, "", 13, WHITE)
	_stack_cycle=_button(_inspection,"",func():stack_cycle_requested.emit())
	_stack_cycle.add_theme_font_size_override("font_size",12)
	_stack_cycle.tooltip_text="Выбрать следующую из машин, стоящих в этой точке."
	_stack_cycle.hide()
	_truck_load_title=_label(_inspection,"Загрузить",12,MINT)
	_truck_load_ore=_button(_inspection,"Руда",func():truck_pickup_requested.emit("ore"))
	_truck_load_crystal=_button(_inspection,"Кристалл",func():truck_pickup_requested.emit("crystal"))
	for b in [_truck_load_ore,_truck_load_crystal]:b.add_theme_font_size_override("font_size",12)

	_vehicle_action = _button(_inspection, "Улучшить", func():
		if not _truck_field_status.is_empty():truck_field_unload_requested.emit()
		else:vehicle_upgrade_requested.emit())
	_vehicle_action.add_theme_font_size_override("font_size", 12)
	_engine_info = _label(_inspection, "", 13, WHITE)
	_engine_action = _button(_inspection, "За 15 руды", func(): engine_upgrade_requested.emit())
	_engine_action.add_theme_font_size_override("font_size",12)
	_engine_info.hide()
	_engine_action.hide()
	_scanner_info=_label(_inspection,"Сканер: 4 кл.",13,WHITE)
	_scanner_action=_button(_inspection,"За 5 руды",func(): scanner_upgrade_requested.emit())
	_scanner_action.add_theme_font_size_override("font_size",12)
	_scanner_info.hide()
	_scanner_action.hide()
	_refinery_label = _label(_inspection, "Переработка руды", 13, WHITE)
	_refinery_action = _button(_inspection, "Переработать", func(): refinery_requested.emit())
	_refinery_action.add_theme_font_size_override("font_size", 11)
	_refinery_action.tooltip_text = "Поручить переработку руды в строительный блок."
	_refinery_auto_label = _label(_inspection, "", 13, Color("#abdfe9"))
	_refinery_auto_button = _button(_inspection, "", func(): refinery_auto_requested.emit())
	_refinery_auto_button.add_theme_font_size_override("font_size", 12)
	_refinery_auto_label.hide()
	_refinery_auto_button.hide()
	_transport_label = _label(_inspection, "", 13, WHITE)
	_transport_action = _button(_inspection, "Обучить", func(): transport_training_requested.emit())
	_transport_action.add_theme_font_size_override("font_size", 12)
	_energy_label = _label(_inspection, "", 13, MINT)
	_energy_action = _button(_inspection, "", func(): energy_requested.emit())
	_energy_action.add_theme_font_size_override("font_size", 12)
	_geology_label = _label(_inspection, "", 13, Color("#abdfe9"))
	_geology_action = _button(_inspection, "Обучить", func(): geologist_training_requested.emit())
	_geology_action.add_theme_font_size_override("font_size", 12)
	_geology_action.hide()
	_geology_label.hide()
	_scout_status = _label(_inspection, "", 13, Color("#abdfe9"))
	_scout_status.hide()
	_reinforcement_label = _label(_inspection, "", 13, Color("#abdfe9"))
	_reinforcement_label.hide()
	_reinforcement_button = _ship_button(_inspection, "Пополнение", func(): reinforcement_requested.emit())
	_reinforcement_button.add_theme_font_size_override("font_size", 11)
	_reinforcement_button.hide()
	_parking_label = _label(_inspection, "", 13, Color("#abdfe9"))
	_parking_action = _button(_inspection, "", func():
		if _parking_mode in ["board","auto_board","cancel_board"]:
			parked_board_requested.emit()
		elif _parking_mode == "exit":
			vehicle_dismount_requested.emit())
	_parking_label.hide()
	_parking_action.hide()
	_carrier_label = _label(_inspection, "", 13, Color("#abdfe9"))
	_carrier_load = _button(_inspection, "Погрузить", func(): carrier_load_requested.emit())
	_carrier_load.tooltip_text = "Погрузить выбранную сухопутную машину с водителем у берега."
	_carrier_label.hide()
	_carrier_load.hide()
	_stationary_mining_label = _label(_inspection, "", 13, Color("#abdfe9"))
	_stationary_mining_button = _button(_inspection, "Резать породу", func(): stationary_mining_requested.emit())
	_stationary_mining_button.add_theme_font_size_override("font_size", 11)
	_stationary_mining_button.tooltip_text = "Затем выбери разведанную стену в радиусе 5 клеток."
	_stationary_mining_label.hide()
	_stationary_mining_button.hide()
	_explosives_label = _label(_inspection, "", 13, AMBER)
	_explosives_action = _button(_inspection, "Обучить", func(): explosives_training_requested.emit())
	_explosives_action.add_theme_font_size_override("font_size", 12)
	_explosives_label.hide()
	_explosives_action.hide()
	_return_label = _label(_inspection, "", 13, Color("#abdfe9"))
	_return_action = _button(_inspection, "На корабль", func(): vehicle_return_requested.emit())
	_return_action.add_theme_font_size_override("font_size", 12)
	_occupant_action = _button(_inspection, "Выбрать шахтёра", func(): occupying_miner_requested.emit())
	_occupant_action.tooltip_text="Шахтёр на площадке. Выберите его и укажите ПКМ, куда отойти."
	_occupant_action.hide()
	_return_label.hide()
	_return_action.hide()
	_rapid_label = _label(_inspection, "", 12, Color("#abdfe9"))
	_rapid_mode_button = _button(_inspection, "", func(): rapid_rider_mode_requested.emit())
	_rapid_mode_button.add_theme_font_size_override("font_size", 11)
	_rapid_label.hide()
	_rapid_mode_button.hide()
	_rapid_cargo_label = _label(_inspection, "", 12, Color("#abdfe9"))
	_rapid_cargo_button = _button(_inspection, "", func(): rapid_cargo_requested.emit("take" if _rapid_cargo_kind.is_empty() else "deliver"))
	_rapid_cargo_button.add_theme_font_size_override("font_size", 12)
	_rapid_cargo_label.hide()
	_rapid_cargo_button.hide()
	_dock_heading_label = _label(_inspection, "", 12, Color("#abdfe9"))
	_dock_heading_button = _button(_inspection, "Повернуть", func(): dock_orientation_requested.emit())
	_dock_heading_button.add_theme_font_size_override("font_size", 12)
	_dock_heading_button.tooltip_text = "Повернуть текущий чертёж доков. Он показывает вход с суши и причал на воде."
	_dock_heading_label.hide()
	_dock_heading_button.hide()
	_site_material_label=_label(_inspection,"",11,Color("#abdfe9"))
	_site_cancel=_button(_inspection,"Отменить стройку",func():cancel_site_requested.emit())
	_site_material_label.hide();_site_cancel.hide()
	_erosion_patch_label=_label(_inspection,"Эрозия",12,Color("#edc399"))
	_erosion_patch_button=_button(_inspection,"Ремонт · 2 руды",func():erosion_patch_requested.emit())
	_erosion_patch_button.add_theme_font_size_override("font_size",11)
	_erosion_patch_button.tooltip_text="Доставить две единицы руды и временно остановить эрозию. Лаву вернуть нельзя."
	_erosion_patch_label.hide();_erosion_patch_button.hide()
	_road_reclaim_label = _label(_inspection, "Дорожка", 12, Color("#abdfe9"))
	_road_reclaim_button = _button(_inspection, "Разобрать · +2 руды", func(): road_reclaim_requested.emit())
	_road_reclaim_button.add_theme_font_size_override("font_size", 11)
	_road_reclaim_button.tooltip_text = "Снять выбранную дорожку и вернуть 2 единицы руды."
	_road_reclaim_label.hide()
	_road_reclaim_button.hide()
	_inspection.hide()
	_priority = _panel(_root)
	_priority.hide()
	_job_disclosure = _button(_priority,"▸ Задания",func(): _jobs_open = not _jobs_open; _layout_priority_panel())
	_job_disclosure.tooltip_text = "Настроить очерёдность новых заданий свободной бригады."
	_job_disclosure.focus_mode = Control.FOCUS_ALL
	_job_disclosure.add_theme_font_size_override("font_size",11)
	_place(_job_disclosure,4,2,90,20)
	_barrier_priority_button=_button(_priority,"Ограды",func():priority_requested.emit("toggle_barriers"))
	_barrier_priority_button.toggle_mode=true
	_barrier_priority_button.add_theme_font_size_override("font_size",10)
	_place(_barrier_priority_button,96,2,61,19)
	_barrier_priority_button.hide()
	_auto_button = _button(_priority, "", func(): priority_requested.emit("toggle_auto_collect"))
	_place(_auto_button, 7, 23, 126, 28)
	for job in [["dig","Бурение"],["clear","Расчистка"],["build","Стройка"],["haul","Автосбор"],["crystal","Кристаллы"],["ore","Руда"],["repair","Ремонт"],["brace","Укрепл."],["driver","Посадка"],["recharge","Зарядка"]]:
		var id: String = job[0]
		var row := []
		for command in ["toggle","up","down","first"]:
			var key := _button(_priority,"",func(): priority_requested.emit(("prioritize_"+id) if command=="first" else ("jobs:"+command+":"+id)))
			key.add_theme_font_size_override("font_size",11)
			key.focus_mode = Control.FOCUS_ALL
			key.text = {"toggle":"✓","up":"↑","down":"↓","first":job[1]}[command]
			key.tooltip_text = "Разрешить или приостановить новые задания; текущие будут завершены." if command=="toggle" else {"up":"На одну позицию выше","down":"На одну позицию ниже","first":"Назначить самым высоким приоритетом"}[command]
			row.append(key)
		_job_rows[id] = row
	_job_reset = _button(_priority,"Сброс",func(): priority_requested.emit("jobs:reset"))
	_job_reset.tooltip_text="Восстановить исходный порядок заданий."
	_service_jobs_button=_button(_priority,"Службы +",func():priority_requested.emit("toggle_service_jobs"))
	_service_jobs_button.focus_mode=Control.FOCUS_ALL
	_service_jobs_button.add_theme_font_size_override("font_size",10)
	_service_jobs_button.tooltip_text="Очередность ремонта, укрепления, экипажа и автозарядки, если есть зарядная жила."
	_job_reset.focus_mode = Control.FOCUS_ALL
	_job_reset.add_theme_font_size_override("font_size",11)
	_resource_controls = Control.new()
	_resource_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_priority.add_child(_resource_controls)
	_resource_controls.hide()
	for spec in [["first_crystal","Кристаллы",6,0,72,"Собирать кристаллы в первую очередь."], ["toggle_crystal","",81,0,43,"Разрешить или запретить автоматический сбор кристаллов."], ["first_ore","Руда",6,25,72,"Собирать руду в первую очередь."], ["toggle_ore","",81,25,43,"Разрешить или запретить автоматический сбор руды."], ["reset","↺",128,0,27,"Вернуть нейтральный порядок по карте."]]:
		var id: String = spec[0]
		var key := _button(_resource_controls, spec[1], func(): resource_priority_requested.emit(id))
		key.tooltip_text = spec[5]
		key.add_theme_font_size_override("font_size", 11)
		_place(key, spec[2], spec[3], spec[4], 23)
		_resource_priority_buttons[id] = key
	_split_jobs_button=_button(_resource_controls,"⇄",func():resource_priority_requested.emit("split_jobs"))
	_split_jobs_button.focus_mode=Control.FOCUS_ALL
	_split_jobs_button.add_theme_font_size_override("font_size",11)
	_resource_priority_buttons["split_jobs"]=_split_jobs_button
	for mode in [["▦", "Вид сверху", "top"], ["◈", "Камера за плечом (F2). Стрелки: шаг и поворот. Z/X: боковое движение шахтёра, Hover Scout, Granite Grinder и Tunnel Scout. Самолёт может перелетать воду и лаву. ↑ бурит доступную стену только с буром.", "shoulder"], ["◉", "Вид из кабины (F3). Стрелки: шаг и поворот. Z/X: боковое движение шахтёра, Hover Scout, Granite Grinder и Tunnel Scout. Самолёт может перелетать воду и лаву. ↑ бурит доступную стену только с буром.", "eye"], ["◎", "Радар", "radar"]]:
		var id: String = mode[2]
		var key := _button(_flight, mode[0], func(): view_requested.emit(id))
		key.tooltip_text = mode[1]
		if id=="radar":
			_radar_key=key
			key.draw.connect(_draw_radar_unread)
		_flight_buttons.append(key)
	for mode in [["−", "Замедлить", "slower"], ["+", "Ускорить", "faster"]]:
		var id: String = mode[2]
		var key := _button(_flight, mode[0], func(): time_requested.emit(id))
		key.tooltip_text = mode[1]
		_flight_buttons.append(key)
	_title = _label(_head, _mission_title.to_upper(), 17, AMBER)
	_objective = _label(_head, _mission_objective, 14, WHITE)
	_objective.tooltip_text = _mission_objective
	_objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_objective.max_lines_visible = 2
	_objective.add_theme_constant_override("line_spacing", -4)
	_objective.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_objective.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_goal_focus = _button(_head, "К цели ↗", func(): field_goal_focus_requested.emit())
	_goal_focus.add_theme_font_size_override("font_size",13)
	_goal_focus.tooltip_text = "Посмотреть на место текущей задачи (F9). Камера, не приказ шахтёру."
	_goal_focus.hide()
	_resources = _label(_head, "", 16, CRYSTAL_GREEN)
	_ore_readout = _label(_head, "", 16, Color("#ffd097"))
	_delivery_readout = _label(_head, "", 15, CRYSTAL_GREEN)
	_discharged = _label(_head, "", 13, Color("#cfb6ef"))
	_discharged.mouse_filter = Control.MOUSE_FILTER_PASS
	_discharged.tooltip_text = "Разряженные кристаллы на складе. Они не питают технику или здания; зарядная жила может вернуть их в рабочий запас."
	_discharged.hide()
	_stud_count = _label(_head, "", 13, Color("#ffd097"))
	_stud_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stud_count.hide()
	_transport_count = _label(_head, "", 13, Color("#abdfe9"))
	_transport_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_transport_count.hide()
	_operations = _label(_head, "", 14, DIM)
	_oxygen = _label(_head, "", 16, CRYSTAL_GREEN)
	_oxygen.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_oxygen.hide()
	_menu = _button(_head, "Меню", func(): time_requested.emit("pause_menu"))
	_menu.tooltip_text = "Меню паузы (Esc): сохранить, настройки, начать заново или выйти."
	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.add_theme_stylebox_override("background", _box(Color("#233744"), Color.TRANSPARENT, 2))
	_progress.add_theme_stylebox_override("fill", _box(CRYSTAL_GREEN, Color.TRANSPARENT, 2))
	_head.add_child(_progress)
	_hint = _label(_foot, "", 13, Color("#7db978"))
	_status = _label(_foot, "", 15, Color("#b2e899"))
	_status.mouse_filter = Control.MOUSE_FILTER_PASS
	_erosion_warning = _label(_foot, "", 14, AMBER)
	_erosion_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_erosion_warning.hide()
	_rockfall_warning = _button(_foot, "", func(): rockfall_focus_requested.emit())
	_rockfall_warning.add_theme_font_size_override("font_size", 13)
	_rockfall_warning.add_theme_color_override("font_color", ALERT)
	_rockfall_warning.tooltip_text = "Перевести камеру к месту возможного обвала (F8)"
	_rockfall_warning.hide()
	_landslide_impact = _button(_foot, "", func(): landslide_impact_focus_requested.emit())
	_landslide_impact.add_theme_font_size_override("font_size", 12)
	_landslide_impact.add_theme_color_override("font_color", AMBER)
	_landslide_impact.tooltip_text = "Перевести камеру к месту последней осыпи"
	_landslide_impact.hide()
	_landslide_dismiss = _button(_foot, "×", func(): landslide_impact_dismiss_requested.emit())
	_landslide_dismiss.add_theme_font_size_override("font_size", 14)
	_landslide_dismiss.tooltip_text = "Убрать сообщение о прошедшей осыпи"
	_landslide_dismiss.hide()
	_crystal_contact = _button(_foot, "Кристалл ↗", func(): crystal_focus_requested.emit())
	# Small original cut-crystal glyph, created once; no banner over gameplay.
	var crystal_glyph:=Image.new()
	if crystal_glyph.load_svg_from_string('<svg width="13" height="14" viewBox="0 0 13 14" xmlns="http://www.w3.org/2000/svg"><path fill="#416d2d" d="M1 7l4-5 5-1 2 6-5 6-5-1z"/><path fill="#9fdc39" d="M2 7l4-4 3-1-2 7-4 2z"/><path fill="#6cab32" d="M7 9l2-7 2 5-4 5z"/><path fill="#d2f879" d="M2 7l4-4 3-1-4 5z"/></svg>')==OK:
		_crystal_contact.icon=ImageTexture.create_from_image(crystal_glyph)
	_crystal_contact.add_theme_font_size_override("font_size", 12)
	_crystal_contact.add_theme_color_override("font_color", MINT)
	_crystal_contact.tooltip_text = "Перевести камеру к последнему добытому кристаллу"
	_crystal_contact.hide()
	_rescue_notice_badge = _button(_foot,"",func():rescue_notice_toggle_requested.emit())
	_rescue_notice_badge.add_theme_font_size_override("font_size",12)
	_rescue_notice_badge.add_theme_color_override("font_color",Color("#addeff"))
	_rescue_notice_badge.tooltip_text = "Сообщение о безопасной эвакуации"
	_rescue_notice_badge.hide()
	_rescue_notice_panel = _panel(_root,Color("#4c7790"))
	_rescue_notice_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_rescue_notice_panel.z_index = 2
	var notice_heading := _label(_rescue_notice_panel,"СВЯЗЬ  /  L.M.S. EXPLORER",12,Color("#addeff"))
	_place(notice_heading,14,9,272,18)
	_rescue_notice_detail = _label(_rescue_notice_panel,"",13,WHITE)
	_rescue_notice_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(_rescue_notice_detail,14,27,272,39)
	_rescue_notice_focus = _button(_rescue_notice_panel,"К месту ↗",func():rescue_notice_focus_requested.emit())
	_rescue_notice_focus.add_theme_color_override("font_color",MINT)
	_rescue_notice_focus.tooltip_text = "Перевести камеру к месту последней эвакуации"
	_place(_rescue_notice_focus,14,72,117,25)
	_rescue_notice_close = _button(_rescue_notice_panel,"Прочитано",func():rescue_notice_dismiss_requested.emit())
	_place(_rescue_notice_close,166,72,120,25)
	_rescue_notice_next=_button(_rescue_notice_panel,"Другие ↔",func():rescue_notice_next_requested.emit())
	_rescue_notice_next.tooltip_text="Показать другой непрочитанный тип сообщения."
	_rescue_notice_next.add_theme_font_size_override("font_size",12)
	_rescue_notice_next.hide()
	_rescue_notice_panel.hide()
	_page_caption = _label(_rail, "", 12, AMBER)
	_page_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_main_recruit_button=_ship_button(_rail,"",func():main_reinforcement_requested.emit())
	_main_recruit_button.hide()
	_main_recruit_button.disabled=true
	_main_recruit_glyph=TextureRect.new()
	_main_recruit_glyph.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_main_recruit_glyph.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	_main_recruit_glyph.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_main_recruit_glyph.texture=_pictogram("reinforcement")
	_main_recruit_button.add_child(_main_recruit_glyph)
	_main_recruit_button.draw.connect(func():_draw_socket(_main_recruit_button,"reinforcement"))
	for tab in [["build","Стройка"],["vehicles","Техника"],["mine","‹ Назад"],["vehicles_quick","Быстр."],["vehicles_heavy","Больш."]]:
		var key: String = tab[0]
		var nav := _button(_rail, tab[1], func(): _open_tool_page(key))
		nav.tooltip_text = "Быстрая доставка и посадка вместе (старый маршрут)" if key=="vehicles_quick" else "Большая техника" if key=="vehicles_heavy" else tab[1]
		_page_buttons[key] = nav
	for spec in TOOLS:
		var id: String = spec[0]
		var button := _button(_rail, "", func(): select_mode(id), id in DEPENDENCY_TOOLS)
		button.tooltip_text = "%s. %s" % [spec[2], spec[3]]
		if button is DependencyButton:
			button.mouse_entered.connect(func(): _hover_dependency(id))
			button.mouse_exited.connect(func(): _leave_dependency(id))
		var title := _label(button, spec[1], 14, WHITE)
		var cost := _label(button, spec[2], 12, DIM)
		var glyph := TextureRect.new()
		glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glyph.texture = _pictogram(id)
		button.add_child(glyph)
		button.draw.connect(func(): _draw_socket(button, id))
		var hotkey := {"reinforce": "H", "sonic_repellent": "", "road": "2", "power_station": "3", "teleport_pad": "4", "support_station": "5", "vehicle": "6", "upgrade": "7", "vehicle_grinder": "8", "dynamite": "9", "collect": "G", "vehicle_truck": "T", "vehicle_scout": "", "vehicle_empty_scout":"", "vehicle_empty_dozer":"", "vehicle_empty_grinder":"","vehicle_empty_chrome":"","vehicle_empty_large_cutter":"","vehicle_empty_small_cutter":"", "vehicle_empty_tunnel":"", "vehicle_empty_digger":"", "vehicle_empty_truck":"", "vehicle_tunnel_scout": "", "vehicle_loader_dozer": "", "vehicle_chrome_crusher": "", "vehicle_small_laser_cutter": "", "vehicle_large_laser_cutter": "", "crusher_beam": "", "super_teleport": "", "energy_fence": "F", "docks": "B", "vehicle_rider": "V", "vehicle_empty_rider":"", "vehicle_empty_carrier":"", "vehicle_cargo_carrier": "", "upgrade_station": "", "ore_refinery": "", "geological_center": "", "mining_laser": ""}.get(id, str(_tools.size() + 1)) as String
		var badge := _label(button, hotkey, 11, AMBER)
		_tools[id] = [button, title, cost, glyph, badge]

	_init_terrain_card()
	_victory = _panel(_root, MINT)
	_victory.visible = false
	_report_badge = _label(_victory, "ЭКСПЕДИЦИЯ   /   ОТЧЁТ", 13, MINT)
	_report_heading = _label(_victory, "Задача выполнена", 23, WHITE)
	_result = _label(_victory, "", 15, DIM)
	_report_runtime = _label(_victory, "", 15, WHITE)
	_report_survey = _label(_victory, "", 15, WHITE)
	_ledger = _label(_victory,"",14,WHITE)
	_ledger.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_ledger.mouse_filter=Control.MOUSE_FILTER_PASS # Show the methodology tooltip on the expanded ledger.
	_ledger.hide()
	_ledger_button=_button(_victory,"Сводка базы",func():
		_ledger.visible=not _ledger.visible
		_ledger_button.text="Свернуть" if _ledger.visible else "Сводка базы"
		_layout())
	_ledger_button.focus_mode=Control.FOCUS_ALL
	_finale_epilogue = _label(_victory, "Кристаллов хватит, чтобы запустить\nдвигатели и взять курс домой.", 15, WHITE)
	_finale_epilogue.hide()
	for label in [_report_badge, _report_heading, _result, _report_runtime, _report_survey, _finale_epilogue]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_report_badge, 8, 15, 344, 22)
	_place(_report_heading, 8, 43, 344, 36)
	_place(_result, 8, 87, 344, 26)
	_report_replay = _button(_victory, "Сыграть ещё", func(): restart_requested.emit())
	_report_menu = _button(_victory, "К списку миссий", func(): report_menu_requested.emit())
	_report_scene = _button(_victory, "Посмотреть финал", _open_homecoming)
	_profile_retry=_button(_victory,"",func():profile_retry_requested.emit())
	_profile_retry.hide()
	for b in [_report_replay,_report_menu,_report_scene,_profile_retry]:b.focus_mode=Control.FOCUS_ALL
	_report_scene.hide()
	_root.resized.connect(_layout)
	_refresh_tools()
	_layout()


var _last_touch_objective:=""
func set_live_objective(text_: String) -> void:
	if not _touch_keys.is_empty():
		if text_==_last_touch_objective:return
		_last_touch_objective=text_
		text_=TouchHelp.present(text_)
	if is_instance_valid(_objective) and _objective.text != text_:
		_objective.text = text_
		_objective.tooltip_text = text_

# The briefing is kept in the normal hover tooltip. Its short field message
# must fit at the bottom of the playable scene before the first player action.
var _field_intro: String = ""
var _field_briefing: String = ""
var field_objective: String = "" # Canonical goal configured for this exact expedition or restored slot.
var _recovery_name: String = ""
var _last_status_value: String = ""

func configure(title: String, objective: String, field_intro: String = "", field_briefing: String = "", recovery_name: String = "") -> void:
	set_terrain_card({})
	_dependency_sim=null
	_dependency_hover=""
	for id in DEPENDENCY_TOOLS:
		if _tools.has(id):_tools[id][0].set_dependencies([], {})
	_field_intro = field_intro
	_field_briefing = field_briefing
	field_objective = objective
	_recovery_name = recovery_name
	_last_status_value = ""
	_last_touch_objective=""
	set_structure_integrity(-1)
	set_structure_power_inspection(false, false, false)
	set_dock_orientation_inspection(false, "")
	set_erosion_patch_inspection(false,false)
	set_road_reclaim_inspection(false, false)
	set_engineer_training(false, false, 0)
	set_vehicle_upgrade("", false, false)
	set_refinery_inspection(false, false, 0)
	set_refinery_auto_inspection(false, false, false, 0, 0)
	set_transport_training("", false, false, 0, 0)
	set_miner_inspection(-1, [], "")
	set_miner_shield_inspection(false, 0)
	set_food_inspection(-1.0, "unavailable")
	set_group_food_inspection(0,0,"")
	set_defense_alert_inspection(false, false)
	set_freezer_available(false)
	set_light_guard_inspection(false,false)
	set_resource_priority_inspection(false, "map", true, true)
	set_explosives_training(false, false, false, 0, 0)
	set_stationary_mining_inspection(false, false, false, 0, 0)
	set_energy_inspection("", -1, 0, false, false)
	set_geology_inspection(false, false, 0)
	set_scout_inspection(false, false)
	set_dozer_inspection(false)
	set_crusher_inspection(false)
	set_reinforcement_inspection(false, false, 0, 0, -1.0)
	set_parking_inspection("", "", false)
	set_vehicle_return_inspection(false, false, 0)
	set_carrier_inspection(false, false)
	set_rapid_rider_inspection(false, false, false, false)
	set_rapid_cargo_inspection(false, "", false, false)
	_campaign_finale = false
	_campaign_finale_stock = -1
	_jobs_open = false
	_tool_page = "mine"
	_mission_title = title
	_mission_objective = objective
	if is_node_ready():
		_title.text = title.to_upper()
		_objective.text = TouchHelp.present(objective)
		_objective.tooltip_text = _objective.text
		_objective.mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_field_goal_available(false)
		_status.text = ""
		_erosion_warning.hide()
		_rockfall_warning.hide()
		_victory.hide()
		_ledger.hide()
		_ledger_button.text="Сводка базы"
		_finale_epilogue.hide()
		_report_scene.hide()
		_foot.show()
		_rail.show()
		_oxygen.hide()
		_bulk_refinery=false
		_bulk_super=false
		_bulk_price=0
		_classic_power = false
		_classic_grinder_delivery=false
		_dynamite_allowed = false
		_has_piles = false
		_has_water = false
		_priority.hide()
		_refresh_tools()
		_has_air_limit = false
		_has_rescue_goal = false
		_layout()
		_last_state.clear()


# Optional, read-only terrain inspector. Each control emits an exact intent
# rather than inferring a toggle from the current caption or hover target.
func _init_terrain_card() -> void:
	_terrain_card_panel = _panel(_root, AMBER)
	_terrain_card_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_terrain_card_title = _label(_terrain_card_panel, "", 16, AMBER)
	_terrain_card_close = _button(_terrain_card_panel, "Закрыть", func(): terrain_card_requested.emit("close"))
	_terrain_card_close.focus_mode = Control.FOCUS_ALL
	_terrain_card_close.accessibility_name = "Закрыть карточку участка"
	_terrain_card_close.tooltip_text = "Закрыть карточку без изменения задания."
	_terrain_card_scroll = ScrollContainer.new()
	_terrain_card_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_terrain_card_scroll.follow_focus = true
	_terrain_card_panel.add_child(_terrain_card_scroll)
	_terrain_card_rows = VBoxContainer.new()
	_terrain_card_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terrain_card_rows.add_theme_constant_override("separation", 5)
	_terrain_card_scroll.add_child(_terrain_card_rows)
	_terrain_card_status = _label(_terrain_card_rows, "", 14, WHITE)
	_terrain_card_status.clip_text = false
	_terrain_card_status.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_terrain_card_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_terrain_card_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terrain_card_panel.hide()

func _terrain_intent(id:String) -> void:
	if _terrain_card_panel.is_visible_in_tree() and _terrain_card_buttons.has(id) and not _terrain_card_buttons[id].disabled:
		terrain_card_requested.emit(id)

func set_terrain_card(info:Dictionary) -> void:
	if not is_instance_valid(_terrain_card_panel):return
	if info == _terrain_card_info:
		if info.is_empty():_terrain_card_panel.hide()
		return
	var was_visible:=_terrain_card_panel.visible
	var focus_id := ""
	var owner := get_viewport().gui_get_focus_owner()
	if owner==_terrain_card_close:focus_id="close"
	else:
		for id in _terrain_card_buttons:
			if _terrain_card_buttons[id]==owner:focus_id=id;break
	_terrain_card_info=info.duplicate(true)
	if info.is_empty() or (is_instance_valid(_victory) and _victory.visible):
		_terrain_card_panel.hide()
		_terrain_card_info.clear()
		return
	_terrain_card_title.text=str(info.get("title","Участок"))
	_terrain_card_title.tooltip_text=_terrain_card_title.text
	_terrain_card_status.text=str(info.get("status",""))
	_terrain_card_status.visible=not _terrain_card_status.text.is_empty()
	var commands:Array=info.get("commands",[])
	var ids:Array=commands.map(func(command):return str(command.get("id","")))
	if ids!=_terrain_card_ids:
		for node in _terrain_card_rows.get_children():
			if node!=_terrain_card_status:
				_terrain_card_rows.remove_child(node)
				node.queue_free()
		_terrain_card_buttons.clear()
		_terrain_card_reasons.clear()
		_terrain_card_ids=ids.duplicate()
		for id:String in ids:
			var button:=_button(_terrain_card_rows,"",_terrain_intent.bind(id))
			button.clip_text=true
			button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			button.focus_mode=Control.FOCUS_ALL
			button.custom_minimum_size.y=30
			_terrain_card_buttons[id]=button
			var reason:=_label(_terrain_card_rows,"",13,DIM)
			reason.clip_text=false
			reason.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
			reason.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			reason.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			_terrain_card_reasons[id]=reason
	for command in commands:
		var id:String=str(command.get("id",""))
		var button:Button=_terrain_card_buttons[id]
		button.text=str(command.get("label",id))
		button.disabled=not bool(command.get("enabled",false))
		var reason:Label=_terrain_card_reasons[id]
		reason.text=str(command.get("reason",""))
		reason.visible=not reason.text.is_empty()
		button.tooltip_text=button.text+("\n"+reason.text if reason.visible else "")
		button.accessibility_name=button.text
		# Reason is visible text (including for touch users), not hover only.
		button.accessibility_description=reason.text
	var focus_order:Array=[_terrain_card_close]
	for id in ids:
		if not _terrain_card_buttons[id].disabled:focus_order.append(_terrain_card_buttons[id])
	for i in focus_order.size():
		var node:Button=focus_order[i]
		node.focus_previous=node.get_path_to(focus_order[posmod(i-1,focus_order.size())])
		node.focus_next=node.get_path_to(focus_order[(i+1)%focus_order.size()])
		node.focus_neighbor_top=node.focus_previous
		node.focus_neighbor_bottom=node.focus_next
	_terrain_card_panel.show()
	_layout_terrain_card()
	if not was_visible or focus_id=="close":_terrain_card_close.grab_focus()
	elif not focus_id.is_empty():
		if _terrain_card_buttons.has(focus_id) and not _terrain_card_buttons[focus_id].disabled:_terrain_card_buttons[focus_id].grab_focus()
		else:_terrain_card_close.grab_focus()

func _layout_terrain_card() -> void:
	if not is_instance_valid(_terrain_card_panel) or not _terrain_card_panel.visible:return
	if _victory.visible:
		set_terrain_card({});return
	var left:=280.0 # clear independent radar and toolbar
	var right:=_rail.position.x-8.0
	if _priority.visible and _priority.position.x>left:right=minf(right,_priority.position.x-8.0)
	var width:=minf(388.0,right-left)
	if width<210.0:
		left=maxf(72.0,right-252.0)
		width=maxf(210.0,right-left)
	var x:=left+(right-left-width)*0.5
	var y:=12.0
	var bottom:=_foot.position.y-10.0
	# Normally terrain and object selection are mutually exclusive, but a
	# changing live inspector must never be obscured by the terrain card.
	for panel in [_inspection,_miner_dock,_rescue_notice_panel]:
		if panel.visible and x<panel.position.x+panel.size.x+5.0 and x+width>panel.position.x-5.0:
			bottom=minf(bottom,panel.position.y-6.0)
	# Fit a short card to its contents. Long reasons use the internal
	# scroll area rather than expanding over the rest of the HUD.
	var line_chars:=maxf(16.,(width-38.)/6.8)
	var desired:=60.0 + _terrain_card_ids.size()*35.0
	if _terrain_card_status.visible:desired+=5.0+18.0*maxf(1.,ceilf(_terrain_card_status.text.length()/line_chars))
	for reason:Label in _terrain_card_reasons.values():
		if reason.visible:desired+=5.0+17.0*maxf(1.,ceilf(reason.text.length()/line_chars))
	var height:=clampf(minf(bottom-y,desired),96.0,410.0)
	_place(_terrain_card_panel,x,y,width,height)
	_place(_terrain_card_title,12,7,width-104,30)
	_place(_terrain_card_close,width-90,8,78,28)
	_place(_terrain_card_scroll,12,42,width-24,height-53)

func blocks_crew_pointer(point: Vector2) -> bool:
	if not visible or not is_instance_valid(_root):
		return false
	# Decorative panels ignore normal GUI events; the crew drag must still
	# treat their occupied screen rectangles as HUD rather than map.
	for node in _root.get_children():
		var panel := node as Control
		if panel != null and panel.is_visible_in_tree() and panel.get_global_rect().has_point(point):
			return true
	return false


func show_campaign_finale(stock_count := -1) -> void:
	_campaign_finale = true
	_campaign_finale_stock = stock_count
	if is_node_ready():
		_victory.show()
		_refresh_inspection()
		_refresh_miner()
		_foot.hide()
		_rail.hide()
		_finale_epilogue.show()
		_report_scene.show()
		_report_scene.grab_focus()
		_layout()
		_show_finale_report()


func _open_homecoming() -> void:
	if not _campaign_finale or not _victory.visible or is_instance_valid(_homecoming):return
	var scene=preload("res://game/visual/homecoming.gd").new()
	_homecoming=scene
	_victory.hide()
	add_child(scene) # Full window, outside the scaled dashboard root.
	scene.dismissed.connect(func():
		_homecoming=null
		scene.queue_free()
		_victory.show()
		_report_scene.grab_focus()
	)

func _show_finale_report() -> void:
	_report_badge.text = "ЭКСПЕДИЦИЯ   /   ФИНАЛЬНЫЙ ОТЧЁТ"
	_report_badge.add_theme_color_override("font_color", AMBER)
	_report_heading.text = "Финальная миссия пройдена"
	_report_heading.add_theme_font_size_override("font_size", 18)
	_result.text = "На складе %d кристаллов." % _campaign_finale_stock if _campaign_finale_stock >= 0 else "Цель по доставке 50 кристаллов выполнена."


func select_mode(mode: String) -> void:
	if not _mode_selectable(mode):
		return
	for spec in TOOLS:
		if spec[0] == mode:
			var previous:=_mode
			_mode = mode
			if is_node_ready():
				var page:=_tool_page_for_mode(mode)
				if page!=_tool_page:_open_tool_page(page)
				_update_selection(previous)
			mode_selected.emit(mode)
			return


func set_site_inspection(materials:String,patch:=false)->void:
	if is_instance_valid(_site_cancel):_site_cancel.text="Отменить ремонт" if patch else "Отменить стройку"
	_site_materials=materials
	if is_node_ready():_refresh_inspection()

func set_structure_integrity(percent:int, pending:=false, waiting:=false, assignee:=0, work:=-1) -> void:
	_selected_integrity = -1 if percent < 0 else clampi(percent, 0, 100)
	_repair_pending = pending
	_repair_waiting = waiting
	_repair_assignee = assignee if pending else 0
	_repair_work = clampi(work,-2,99) if pending else -1
	if is_node_ready():
		_refresh_inspection()


func set_engineer_training(available: bool, pending: bool, count: int) -> void:
	_training_available = available
	_training_pending = pending
	_engineers = maxi(0, count)
	if is_node_ready():
		_refresh_inspection()


func set_crew_stack(index:int,count:int)->void:
	var v:=Vector2i(index,count) if count>1 else Vector2i.ZERO
	if _crew_stack_position==v:return
	_crew_stack_position=v;_refresh_miner()

func set_stack_position(index:int,count:int)->void:
	var v:=Vector2i(index,count) if count>1 else Vector2i.ZERO
	if _stack_position==v:return
	_stack_position=v;_refresh_inspection()

func set_truck_pickup(status:String,kind:String)->void:
	if status==_truck_load_status and kind==_truck_load_kind:return
	_truck_load_status=status;_truck_load_kind=kind;_refresh_inspection()

func set_truck_field_unload(status:String,units:int,capacity:int)->void:
	if status==_truck_field_status and units==_truck_field_units and capacity==_truck_field_capacity:return
	_truck_field_status=status;_truck_field_units=units;_truck_field_capacity=capacity;_refresh_inspection()

func set_vehicle_upgrade(kind: String, upgraded: bool, pending: bool, engine_available := false, engine_upgraded := false, engine_pending := false, engine_cost := 15, scanner_available:=false, scanner_upgraded:=false, scanner_pending:=false,dozer_cargo_available:=false,large_dual_available:=false) -> void:
	var next_kind := kind if kind in ["small_truck", "small_digger", "large_laser_cutter", "granite_grinder", "chrome_crusher", "hover_scout", "loader_dozer"] else ""
	if _upgrade_vehicle_kind == next_kind and _vehicle_upgraded == upgraded and _vehicle_upgrade_pending == pending and _engine_available == engine_available and _engine_upgraded == engine_upgraded and _engine_pending == engine_pending and _engine_cost == engine_cost and _scanner_available==scanner_available and _scanner_upgraded==scanner_upgraded and _scanner_pending==scanner_pending and _dozer_cargo_available==dozer_cargo_available and _large_dual_available==large_dual_available:
		return
	_upgrade_vehicle_kind = next_kind
	_vehicle_upgraded = upgraded
	_vehicle_upgrade_pending = pending
	_engine_available = engine_available
	_engine_upgraded = engine_upgraded
	_engine_pending = engine_pending
	_engine_cost = engine_cost
	_scanner_available=scanner_available
	_scanner_upgraded=scanner_upgraded
	_scanner_pending=scanner_pending
	_dozer_cargo_available=dozer_cargo_available
	_large_dual_available=large_dual_available
	if is_node_ready():
		_refresh_inspection()


func set_refinery_inspection(available: bool, pending: bool, studs: int, ore_per_stud: int = 5, phase := "", arrived := 0) -> void:
	if _refinery_available == available and _refinery_pending == pending and _studs == studs and _ore_per_stud == ore_per_stud and _refinery_phase == phase and _refinery_arrived == arrived:
		return
	_refinery_available = available
	_refinery_pending = pending
	_studs = maxi(0, studs)
	_ore_per_stud = maxi(1, ore_per_stud)
	_refinery_phase = phase
	_refinery_arrived = arrived
	if is_node_ready():
		_refresh_inspection()


func set_transport_training(role: String, available: bool, pending: bool, drivers: int, sailors: int, pilots: int = 0) -> void:
	_transport_role = role if role in ["driver", "sailor", "pilot"] else ""
	_transport_available = available
	_transport_pending = pending
	_drivers = maxi(0, drivers)
	_sailors = maxi(0, sailors)
	_pilots = maxi(0, pilots)
	if is_node_ready():
		_refresh_inspection()


func set_personal_pick_options(kinds:int,aim:String,ordered:String)->void:
	for kind:String in _personal_pick_keys:
		var b:Button=_personal_pick_keys[kind];var bit:=1 if kind=="ore" else 2
		b.visible=kinds!=0 or not ordered.is_empty()
		b.disabled=kind!=ordered if not ordered.is_empty() else ((kinds&bit)==0 and aim!=kind)
		b.text="Отмена" if aim==kind or ordered==kind else ("Поднять руду" if kind=="ore" else "Поднять ЭК")
		b.tooltip_text="Отменить только поручение этого шахтёра." if ordered==kind else ("Снять выбор цели." if aim==kind else "Щёлкните по клетке с этим материалом. Точно попадать в камень не нужно.")
	if is_node_ready():_layout_miner()

func set_miner_drop_inspection(active:bool,kind:String)->void:
	if not is_node_ready():return
	_miner_drop.visible=active
	_miner_drop.text="Оставить руду" if kind=="ore" else "Оставить кристалл"
	_miner_drop.tooltip_text="Положить фактически поднятый ресурс на пол. Собрать его снова можно командой «Собрать»."
	_layout_miner()

func set_miner_inspection(index: int, tools: Array, pending: String, geologist: bool = false, pilot: bool = false, task: String = "", custom_name: String="", rename_allowed:=false, personal_wall:=false, personal_rubble:=false, command_hint:="") -> void:
	if index>=0 and _group_food_total>0:set_group_food_inspection(0,0,"")
	if _miner_index == index and _miner_tools == tools and _miner_pending == pending and _miner_geologist == geologist and _miner_pilot == pilot and _miner_task == task and _miner_custom_name==custom_name and _miner_rename_allowed==rename_allowed and _miner_personal_wall==personal_wall and _miner_personal_rubble==personal_rubble and _miner_command_hint==command_hint:
		return
	if _miner_index!=index:_course_open=false
	_miner_index = index
	_miner_tools = tools.duplicate()
	_miner_pending = pending
	_miner_geologist = geologist
	_miner_pilot = pilot
	_miner_task = task
	_miner_command_hint=command_hint
	_miner_custom_name=custom_name;_miner_rename_allowed=rename_allowed;_miner_personal_wall=personal_wall;_miner_personal_rubble=personal_rubble
	if is_node_ready():
		_refresh_miner()


func set_defense_alert_inspection(available: bool, active: bool, auto_guard:=false) -> void:
	if _defense_available == available and _defense_active == active and _defense_auto_guard == auto_guard:
		return
	_defense_available = available
	_defense_active = active
	_defense_auto_guard = auto_guard
	if is_node_ready():
		_refresh_defense()
		_refresh_miner()
		_layout_priority_panel()


func _refresh_defense() -> void:
	_defense_button.visible = _defense_available and not _victory.visible
	_defense_button.text = "Отбой" if _defense_active else "Тревога"
	if _defense_auto_guard:
		_defense_button.tooltip_text = "Снять тревогу. Новое повреждение здания включит её снова." if _defense_active else "Поставить шахтёров с толкателем на пост. При повреждении здания тревога включится автоматически."
	elif _freezer_available or _pusher_available or _light_guard_available:
		_defense_button.tooltip_text = "Снять тревогу и вернуть шахтёров к обычным задачам." if _defense_active else "Подать тревогу. Шахтёры с защитными инструментами будут на посту."
	else:
		_defense_button.tooltip_text = "Снять сигнал повреждения зданий." if _defense_active else "Подать тревогу. При повреждении здания тревога включится автоматически."


func set_miner_shield_inspection(active: bool, shield: int) -> void:
	var percent := clampi(shield, 0, 100)
	if _miner_shield_active == active and _miner_shield == percent:
		return
	_miner_shield_active = active
	_miner_shield = percent
	if is_node_ready():
		_refresh_miner_shield()


func set_miner_evacuation_inspection(shown: bool, available: bool, moored: bool = false) -> void:
	_miner_evacuation.disabled = not available
	_miner_evacuation.tooltip_text = "Телепортировать шахтёра на корабль до конца вылазки." if available else "Нельзя эвакуировать последнего шахтёра, носильщика с грузом или занятого спецзаданием."
	if moored:_miner_evacuation.tooltip_text = "Моряк отвечает за пришвартованный катер и не может покинуть его."
	if _miner_evacuation.visible != shown:
		_miner_evacuation.visible = shown
		_layout_miner()

func _refresh_miner_shield() -> void:
	var shown := _miner_shield_active and _miner_index >= 0 and not _victory.visible
	_miner_shield_label.visible = shown
	_miner_shield_bar.visible = shown
	_place(_miner_label, 12, 6, 139 if shown else 212, 19)
	if _miner_index >= 0:
		var role := "Пилот" if _miner_pilot else "Геолог" if _miner_geologist else "Шахтёр"
		var heading:="%s %d"%[role,_miner_index+1]
		var caption:=heading if _miner_custom_name.is_empty() else _miner_custom_name
		_miner_label.text = (caption if not shown or not _miner_custom_name.is_empty() else "№%d"%(_miner_index+1)) + ("  ·  "+_miner_task if not _miner_task.is_empty() else "")
		_miner_label.tooltip_text = heading+(" · "+_miner_custom_name if not _miner_custom_name.is_empty() else "")+". "+("Сейчас: %s. "%_miner_task if not _miner_task.is_empty() else "")+(_miner_command_hint if not _miner_command_hint.is_empty() else "Занят текущим действием.")+(" Enter: имя." if _miner_rename_allowed else " Имя доступно после обучения или улучшения.")
		if _miner_task=="Ждёт приказа":
			_miner_label.tooltip_text = "Сейчас: Ждёт приказа. Шахтёр временно остановил обычное бурение. ПКМ по разведанному полу — направить его туда. Выберите другой объект — бурение продолжится."
		if _miner_personal_wall:
			_miner_label.tooltip_text += " ПКМ по обычной разведанной стене — личный приказ свободному или ожидающему приказа шахтёру. ЛКМ — общая очередь."
			if _miner_task=="Ждёт приказа":_miner_label.tooltip_text += " Повторный ПКМ по удержанной стене не снимает удержание."
		if _miner_personal_rubble and not _miner_command_hint.is_empty():
			_miner_label.tooltip_text += " Ctrl+ПКМ по разведанному завалу — личная расчистка. Нет лопаты? Свободный шахтёр сначала получит её на складе. Обычный ПКМ — пройти."
	if shown and _miner_shield_drawn != _miner_shield:
		_miner_shield_drawn = _miner_shield
		var tint := ALERT if _miner_shield <= 25 else AMBER if _miner_shield <= 60 else MINT
		_miner_shield_label.text = "Щит %d%%" % _miner_shield
		_miner_shield_label.add_theme_color_override("font_color", tint)
		_miner_shield_bar.add_theme_stylebox_override("fill", _box(tint, Color.TRANSPARENT, 2))
		_miner_shield_bar.value = _miner_shield


func set_belt_inspection(slots: int, available: bool, training: bool) -> void:
	if slots == _belt_slots and available == _belt_available and training == _belt_training:
		return
	_belt_slots = slots
	_belt_available = available
	_belt_training = training
	_refresh_miner()


func set_freezer_available(available:bool)->void:
	if available==_freezer_available:return
	_freezer_available=available
	_refresh_miner()
	_refresh_defense()

func set_pusher_available(available:bool)->void:
	if available==_pusher_available:return
	_pusher_available=available
	_refresh_miner()
	_refresh_defense()

func set_light_guard_inspection(available:bool,spent:bool)->void:
	if _light_guard_available==available and _light_guard_spent==spent:return
	_light_guard_available=available
	_light_guard_spent=spent
	_refresh_miner()
	_refresh_defense()

func set_belt_exchange(kind:String)->void:
	if kind==_exchange_kind:return
	_exchange_kind=kind;_refresh_miner()

func set_sonic_available(value:bool)->void:
	if value==_sonic_available:return
	_sonic_available=value;_refresh_miner()

func set_spanner_available(available:bool)->void:
	if available==_spanner_available:return
	_spanner_available=available
	_refresh_miner()

func set_personal_courses(courses:Dictionary)->void:
	if courses==_courses:return
	_courses=courses
	if courses.is_empty():_course_open=false
	_refresh_miner()

func _group_food_active()->bool:
	return _group_food_total>=2 and _miner_index<0


func _refresh_miner() -> void:
	if is_instance_valid(_crew_stack_cycle):
		_crew_stack_cycle.visible=_miner_index>=0 and not _group_food_active() and _crew_stack_position.y>1
		if _crew_stack_cycle.visible:_crew_stack_cycle.text="В этой клетке: %d из %d  →"%[_crew_stack_position.x,_crew_stack_position.y]
	if is_instance_valid(_sonic_exchange):_sonic_exchange.hide()
	if _group_food_active():
		_miner_dock.visible=not _victory.visible
		_miner_label.text="Выбрано: %d"%_group_food_total
		_miner_label.tooltip_text=TouchHelp.present("Выбрана группа пеших шахтёров. ПКМ по разведанному полу — идти вместе.")
		_place(_miner_label,12,6,212,19)
		_miner_shield_label.hide();_miner_shield_bar.hide()
		for entry in _miner_buttons.values():entry[0].hide()
		for b in _course_keys.values():b.hide()
		_course_action.hide();_belt_action.hide();_miner_evacuation.hide();_miner_drop.hide()
		_layout_miner()
		return
	_miner_dock.visible = _miner_index >= 0 and not _victory.visible
	if _miner_index >= 0:
		for id in _miner_buttons:
			var entry: Array = _miner_buttons[id]
			var key: Button = entry[0]
			key.visible = not _course_open and (_freezer_available if id=="freezer" else _pusher_available if id=="pusher" else _spanner_available if id=="spanner" else _sonic_available if id=="sonic" else _light_guard_available if id=="light_guard" else true)
			var owned := _miner_tools.has(id)
			var waiting: bool = _miner_pending == id
			var full := _belt_slots > 0 and _miner_tools.size() >= _belt_slots
			key.disabled = owned or not _miner_pending.is_empty() or full or _belt_training
			var pickup_label: String = "Взять " + entry[2] if id in ["freezer","pusher","sonic"] else entry[1]
			key.text = "В очереди" if waiting else "%s ✓" % entry[1] if owned else pickup_label
			key.tooltip_text = "Уже у шахтёра: %s." % entry[1] if owned else "Шахтёр идёт за инструментом: %s." % entry[1] if waiting else "Нет свободного места на поясе." if full else "Забрать со склада %s." % entry[2]
			if id=="shovel" and _miner_personal_rubble:key.tooltip_text+=" Ctrl+ПКМ по завалу — личное поручение по расчистке."
			if id=="light_guard":
				key.text="Луч: израсходован (0/1)" if owned and _light_guard_spent else "Световой луч · 1/1" if owned else "В пути" if waiting else "Взять световой луч"
				key.tooltip_text=("Импульс уже израсходован. Повторного заряда в этой вылазке нет." if owned and _light_guard_spent else
					"Один условный импульс на шахтёра и вылазку, только по видимому монстру при тревоге. ЭК не расходуются. " + key.tooltip_text)
			key.add_theme_color_override("font_disabled_color", MINT if owned and not (id=="light_guard" and _light_guard_spent) else AMBER)
	_sonic_exchange.visible=_miner_index>=0 and not _course_open and _sonic_available and _exchange_kind!=""
	if _sonic_exchange.visible:
		_sonic_exchange.text={"sonic":"Бур → отпугиватель","drill":"Отпугиватель → бур","cancel":"Отменить обмен"}[_exchange_kind]
		_sonic_exchange.tooltip_text="Отменить до выдачи: старый инструмент останется на поясе." if _exchange_kind=="cancel" else "Обмен в складе: "+_sonic_exchange.text+". Остальные инструменты останутся у шахтёра."
		var sonic:Button=_miner_buttons["sonic"][0]
		sonic.text="В пути" if _exchange_kind=="cancel" else "На поясе ✓" if _miner_tools.has("sonic") else "Нет места"
		sonic.tooltip_text="Пояс заполнен. Для указанной замены используйте соседнюю кнопку со стрелкой." if _exchange_kind!="cancel" else "Шахтёр идёт на склад для обмена."
	_course_action.visible=_miner_index>=0 and not _courses.is_empty()
	_course_action.text="Назад" if _course_open else "Курсы"
	_course_action.tooltip_text="К инструментам" if _course_open else "Выбрать специальность именно для этого шахтёра."
	var column:=0
	for role:String in _course_keys:
		var b:Button=_course_keys[role]
		b.visible=_course_open and _courses.has(role)
		if not b.visible:continue
		var state:String=_courses[role]
		b.disabled=state!="ready";b.tooltip_text=COURSE_NAMES[role]+": "+str(COURSE_STATES.get(state,""))
		b.text=COURSE_NAMES[role]+(" ✓" if state=="learned" else "")
		_place(b,8+(column%3)*74,27+floori(column/3.0)*29,72,26);column+=1
	_belt_action.visible = _miner_index >= 0 and _belt_slots > 0
	_belt_action.disabled = not _belt_available
	_belt_action.text = "%d/%d · %s" % [_miner_tools.size(), _belt_slots, "На тренировке" if _belt_training else "Улучшить пояс" if _belt_slots < 5 else "Пояс улучшен"]
	_belt_action.tooltip_text = "После тренировки на складе пояс вмещает ещё один инструмент."
	_refresh_miner_shield()
	_layout_miner()


func set_food_inspection(nutrition: float, state: String) -> void:
	_food_percent = -1 if nutrition < 0.0 else clampi(roundi(nutrition * 100.0), 0, 100)
	_food_state = state
	_refresh_inspection()


# Main passes only currently selected eligible people, never vehicle or
# other inspector data. Keep existing action signal and batch redraw key.
func set_group_food_inspection(total:int,ready:int,explanation:String)->void:
	_group_food_total=maxi(total,0) if total>=2 else 0
	_group_food_ready=clampi(ready,0,_group_food_total)
	_group_food_explanation=explanation if _group_food_total>0 else ""
	_refresh_inspection()


func _refresh_food() -> void:
	var group:=_group_food_active()
	var switched:=group!=_group_food_drawn
	_group_food_drawn=group
	if group:
		_food_gauge.hide()
		_food_label.visible=_group_food_ready==0
		_food_label.text=_group_food_explanation if not _group_food_explanation.is_empty() else "Нет готовых шахтёров"
		_food_label.tooltip_text=_food_label.text
		_food_action.show()
		_food_action.text="Покормить %d/%d"%[_group_food_ready,_group_food_total]
		_food_action.disabled=_group_food_ready==0
		_food_action.tooltip_text=("Отправить готовых шахтёров к доступной запитанной станции." if _group_food_ready>0 else "Нет готовых шахтёров.")+(" "+_group_food_explanation if not _group_food_explanation.is_empty() else "")
		_refresh_miner()
		return
	var visible_food := _food_percent >= 0
	_food_label.visible = visible_food
	_food_gauge.visible = visible_food
	_food_action.visible = visible_food
	if visible_food:
		_food_label.text = "Еда %d%%" % _food_percent
		_food_label.tooltip_text=""
		const LABELS={"no_station":"Нет станции","no_power":"Нет питания","no_route":"Нет пути","full":"Сыт","busy":"Занят","walking":"Идёт за едой","eating":"Обедает","ready":"Покормить"}
		const HINTS={"no_station":"Постройте станцию жизнеобеспечения и подайте на неё питание.","no_power":"Станция жизнеобеспечения есть, но не запитана.","no_route":"Нет разведанного пешего пути к запитанной станции. Откройте проход или освободите вход.","busy":"Нужен пеший шахтёр без груза, готовый прервать работу.","full":"Этот шахтёр пока не голоден.","walking":"Шахтёр идёт к станции жизнеобеспечения.","eating":"Шахтёр ест у станции.","ready":"Отправить этого шахтёра к доступной запитанной станции."}
		_food_action.text=LABELS.get(_food_state,"Недоступно")
		_food_action.tooltip_text=HINTS.get(_food_state,"Питание недоступно.")
		_food_action.disabled=_food_state!="ready"
		_food_gauge.queue_redraw()
	if switched:_refresh_miner()


func _draw_food_gauge() -> void:
	var full := ceili(_food_percent / 25.0)
	for slice in range(4):
		var x := 1.0 + 10.0 * slice
		var active := slice < full
		_food_gauge.draw_rect(Rect2(x, 2, 8, 12), Color("#241f23"))
		_food_gauge.draw_rect(Rect2(x + 1, 3, 6, 3), Color("#d99e61") if active else Color("#67564c"))
		_food_gauge.draw_rect(Rect2(x + 1, 7, 6, 2), Color("#9fc461") if active else Color("#45483a"))
		_food_gauge.draw_rect(Rect2(x + 1, 10, 6, 2), Color("#d18949") if active else Color("#5d463b"))


func _layout_miner() -> void:
	var y := _inspection.position.y if _inspection.visible else _foot.position.y
	if _group_food_active():
		# One row for the existing meal action; if none can go, reserve
		# a separate short reason row. Individual tools never consume space.
		var show_reason:=_group_food_ready==0
		var height:=85 if show_reason else 59
		_miner_evacuation.hide();_miner_drop.hide()
		for b:Button in _personal_pick_keys.values():b.hide()
		_place(_miner_dock,_inspection.position.x,y-height-6,237,height)
		_place(_food_action,8,27,221,26)
		_place(_food_label,12,57,212,22)
		return
	var defense_extra := 29 if _freezer_available or _pusher_available else 0
	var light_extra:=29*int(_light_guard_available)
	var spanner_extra:=29*int(_spanner_available)+29*int(_sonic_available)
	var tools_extra:=(29 if _courses.size()>3 else 0) if _course_open else defense_extra+light_extra+spanner_extra
	var extra:=tools_extra+(29 if _belt_action.visible or _course_action.visible else 0)
	_place(_belt_action,8,56+tools_extra,141 if _course_action.visible else 221,26)
	_place(_course_action,152 if _belt_action.visible else 8,56+tools_extra,77 if _belt_action.visible else 221,26)
	var evac_y := (88 if _food_label.visible else 58) + extra
	var drop_y := evac_y + (29 if _miner_evacuation.visible else 0)
	var pick:bool=not _personal_pick_keys.is_empty() and _personal_pick_keys.ore.visible
	var height := drop_y + (29 if _miner_drop.visible or pick else 0)
	if _crew_stack_cycle.visible:
		_place(_crew_stack_cycle,8,height-1,221,26);height+=29
	if pick:
		_place(_personal_pick_keys.ore,8,drop_y,108,25)
		_place(_personal_pick_keys.crystal,121,drop_y,108,25)
	_place(_miner_evacuation, 8, evac_y, 221, 25)
	_place(_miner_drop,8,drop_y,221,25)
	_place(_miner_dock, _inspection.position.x, y - height - 6, 237, height)
	_place(_miner_buttons["freezer"][0], 8, 56, 105, 26)
	_place(_miner_buttons["pusher"][0], 116, 56, 113, 26)
	_place(_miner_buttons["light_guard"][0], 8, 56+defense_extra, 221, 26)
	_place(_miner_buttons["spanner"][0], 8, 56+defense_extra+light_extra, 221, 26)
	var sonic_y:=56+defense_extra+light_extra+29*int(_spanner_available)
	_place(_miner_buttons["sonic"][0],8,sonic_y,81 if _sonic_exchange.visible else 221,26)
	_place(_sonic_exchange,94,sonic_y,135,26)
	_place(_food_label, 54, 59 + extra, 76, 22)
	_place(_food_gauge, 10, 62 + extra, 40, 16)
	_place(_food_action, 135, 57 + extra, 92, 26)


func set_energy_inspection(mode: String, stored: int, percent: int, pending: bool, enabled: bool) -> void:
	_energy_mode = mode if mode in ["station", "seam"] else ""
	_energy_percent = clampi(percent, 0, 100)
	_energy_pending = pending
	_energy_enabled = enabled
	if is_node_ready():
		_discharged.visible = stored >= 0
		_discharged.text = "Разряж. %d" % stored if stored >= 0 else ""
		_layout_crystal_readouts()
		_refresh_inspection()


func set_geology_inspection(available: bool, pending: bool, count: int, level: int = 0, scan_range: int = 0, contacts: int = 0) -> void:
	_geology_available = available
	_geology_pending = pending
	_geologists = maxi(0, count)
	_geology_level = maxi(0, level)
	_geology_range = maxi(0, scan_range)
	_geology_contacts = maxi(0, contacts)
	if is_node_ready():
		_refresh_inspection()


func set_scout_inspection(active: bool, moving: bool, airborne: bool = false) -> void:
	_scout_active = active
	_scout_moving = moving
	_scout_airborne = airborne
	if is_node_ready():
		_refresh_inspection()


func set_dozer_inspection(active: bool, state: String = "", load: int = 0) -> void:
	_dozer_active = active
	_dozer_state = state
	_dozer_load = clampi(load,0,2)
	if is_node_ready():
		_refresh_inspection()

func set_crusher_inspection(active: bool, pulses: int = 0, capacity: int = 4) -> void:
	if _crusher_active == active and _crusher_pulses == pulses and _crusher_capacity == capacity:
		return
	var changed := _crusher_active != active
	_crusher_active = active
	_crusher_pulses = pulses
	_crusher_capacity = capacity
	if is_node_ready():
		if changed:
			_refresh_tools()
			# A selected cutter adds a real mining-rail action. Relayout it
			# immediately instead of leaving a formerly hidden placeholder.
			_layout()
		_refresh_inspection()


func set_main_reinforcement(offered:bool,ready:bool,hint:String)->void:
	var changed:=_main_recruit_offered!=offered
	_main_recruit_offered=offered
	if not is_node_ready():return
	_main_recruit_button.disabled=not ready
	_main_recruit_button.tooltip_text=hint
	_main_recruit_glyph.modulate=Color.WHITE if ready else Color("#66747e")
	if changed:_layout()

func set_reinforcement_inspection(port: bool, powered: bool, count: int, limit: int, remaining: float, exit_blocked:=false) -> void:
	_reinforcement_exit_blocked=exit_blocked
	_reinforcement_port = port
	_reinforcement_powered = powered
	_reinforcement_count = count
	_reinforcement_limit = limit
	_reinforcement_remaining = remaining
	if is_node_ready():
		_refresh_inspection()


func set_parking_inspection(mode: String, kind: String, available: bool, pending: bool = false,hull:=-1,windup:=0) -> void:
	_parking_hull=hull
	_parking_windup=windup
	_parking_mode = mode if mode in ["board", "exit","auto_board","cancel_board"] else ""
	_parking_vehicle = kind
	_parking_available = available
	_parking_pending = pending
	if is_node_ready():
		_refresh_inspection()


func set_carrier_inspection(active: bool, loaded: bool, loadable: bool = false, moving: bool = false, foot_loaded: bool = false) -> void:
	_carrier_active = active
	_carrier_loaded = loaded
	_carrier_loadable = loadable
	_carrier_moving = moving
	_carrier_foot_loaded = foot_loaded
	if is_node_ready():
		_refresh_inspection()


func set_stationary_mining_inspection(active: bool, powered: bool, aiming: bool, left: int, maximum: int, can_arm: bool = true) -> void:
	_stationary_mining_active = active
	_stationary_mining_powered = powered
	_stationary_mining_aiming = aiming
	_stationary_mining_can_arm = can_arm
	_stationary_mining_left = maxi(0, left)
	_stationary_mining_max = maxi(0, maximum)
	_refresh_inspection()


func set_explosives_training(active: bool, available: bool, pending: bool, qualified: int, level: int) -> void:
	_explosives_active = active
	_explosives_available = available
	_explosives_pending = pending
	_explosives_qualified = maxi(0, qualified)
	_explosives_level = level
	_refresh_inspection()


func set_refinery_auto_inspection(visible: bool, enabled: bool, powered: bool, input: int, recipe: int) -> void:
	_refinery_auto_visible = visible
	_refinery_auto_enabled = enabled
	_refinery_auto_powered = powered
	_refinery_auto_input = maxi(0, input)
	_refinery_auto_recipe = maxi(0, recipe)
	_refresh_inspection()


func set_vehicle_return_inspection(active: bool, available: bool, crystal_count: int, water := false, ore_count:=0, building:=false, reason:="", loaded:=false, primary_relocation:=false) -> void:
	_return_active = active
	_return_available = available
	_return_crystals = maxi(0, crystal_count)
	_return_water=water
	_return_ore=ore_count
	_return_building=building
	_return_reason=reason;_return_loaded=loaded
	_return_primary_relocation=primary_relocation
	_refresh_inspection()


func set_structure_power_inspection(active: bool, actual_power: bool, manual_off: bool) -> void:
	_power_active = active
	_power_actual = actual_power
	_power_manual_off = manual_off
	_refresh_inspection()


func set_rapid_rider_inspection(active: bool, manual: bool, can_toggle: bool, passenger: bool, moored: bool = false) -> void:
	_rapid_active = active
	_rapid_manual = manual
	_rapid_can_toggle = can_toggle
	_rapid_passenger = passenger
	_rapid_moored = moored
	_refresh_inspection()


func set_rapid_cargo_inspection(active: bool, kind: String, can_take: bool, can_deliver: bool) -> void:
	_rapid_cargo_active = active
	_rapid_cargo_kind = kind if kind in ["ore", "crystal"] else ""
	_rapid_cargo_take = can_take
	_rapid_cargo_deliver = can_deliver
	_refresh_inspection()


func set_dock_orientation_inspection(active: bool, heading: String, plant := false, geo := false, refinery := false, super_pad := false, workshop := false, power_option:=false, power_step:=0, pad_option:=false, pad_step:=0, dock_option:=false, dock_step:=0,support_option:=false) -> void:
	_dock_layout_active=active and dock_option
	_dock_layout_step=dock_step
	_pad_layout_active=active and pad_option
	_support_layout_active=active and support_option
	_pad_layout_step=pad_step
	_power_layout_active=active and power_option
	_power_layout_step=power_step
	_workshop_orientation_active=active and workshop
	_super_orientation_active=active and super_pad
	_refinery_orientation_active = active and refinery
	_geo_orientation_active = active and geo
	_plant_orientation_active = active and plant
	_dock_orientation_active = active
	_dock_heading = heading if active else ""
	_refresh_inspection()


func set_erosion_patch_inspection(active:bool,affordable:bool)->void:
	if _erosion_patch_active==active and _erosion_patch_affordable==affordable:return
	_erosion_patch_active=active;_erosion_patch_affordable=affordable
	if is_node_ready():_refresh_inspection()

func set_road_reclaim_inspection(active: bool, allowed: bool,training:=true) -> void:
	_road_reclaim_active = active
	_road_reclaim_allowed = allowed
	_road_training_reclaim=training
	_refresh_inspection()


func begin_inspection_update() -> void:
	_inspection_depth += 1


func end_inspection_update() -> void:
	_inspection_depth = maxi(0,_inspection_depth - 1)
	if _inspection_depth == 0:
		_refresh_inspection()


func _refresh_inspection() -> void:
	if _inspection_depth > 0 or not is_node_ready():
		return
	var remaining_tenths := roundi(_reinforcement_remaining * 10.0)
	var state := [
		_victory.visible, _stack_position, _erosion_patch_active, _erosion_patch_affordable, _truck_load_status, _truck_load_kind, _truck_field_status, _truck_field_units, _truck_field_capacity, _site_materials, _selected_integrity, _repair_pending, _repair_waiting, _repair_assignee, _repair_work, _power_active, _power_actual, _power_manual_off, _dock_orientation_active, _plant_orientation_active, _geo_orientation_active, _refinery_orientation_active, _super_orientation_active, _workshop_orientation_active, _power_layout_active, _power_layout_step, _pad_layout_active, _pad_layout_step, _support_layout_active, _dock_layout_active, _dock_layout_step, _dock_heading, _road_reclaim_active, _road_reclaim_allowed, _road_training_reclaim, _training_available, _training_pending, _engineers,
		_upgrade_vehicle_kind, _vehicle_upgraded, _vehicle_upgrade_pending, _engine_available, _engine_upgraded, _engine_pending, _engine_cost, _scanner_available, _scanner_upgraded, _scanner_pending, _dozer_cargo_available, _large_dual_available,
		_refinery_available, _refinery_pending, _refinery_phase, _refinery_arrived, _ore_per_stud, _studs,
		_transport_role, _transport_available, _transport_pending, _drivers, _sailors, _pilots,
		_energy_mode, _energy_percent, _energy_pending, _energy_enabled,
		_geology_level, _geology_range, _geology_contacts, _geology_available, _geology_pending, _geologists,
		_scout_active, _scout_moving, _scout_airborne, _dozer_active, _dozer_state, _dozer_load, _crusher_active, _crusher_pulses,
		_reinforcement_port, _reinforcement_powered, _reinforcement_exit_blocked, _reinforcement_count, _reinforcement_limit,
		_reinforcement_remaining >= 0.0, _reinforcement_remaining > 0.0, remaining_tenths,
		_parking_mode, _parking_vehicle, _parking_available, _parking_pending, _parking_hull, _parking_windup,
		_rapid_active, _rapid_manual, _rapid_can_toggle, _rapid_passenger, _rapid_moored,
		_rapid_cargo_active, _rapid_cargo_kind, _rapid_cargo_take, _rapid_cargo_deliver,
		_return_active, _return_available, _return_crystals, _return_water, _return_ore, _return_building, _return_reason, _return_loaded, _return_primary_relocation,
		_carrier_active, _carrier_loaded, _carrier_loadable, _carrier_moving, _carrier_foot_loaded,
		_food_percent, _food_state, _group_food_total, _group_food_ready, _group_food_explanation, _miner_index,
		_refinery_auto_visible, _refinery_auto_enabled, _refinery_auto_powered, _refinery_auto_input, _refinery_auto_recipe,
		_explosives_active, _explosives_available, _explosives_pending, _explosives_qualified, _explosives_level,
		_stationary_mining_active, _stationary_mining_powered, _stationary_mining_aiming, _stationary_mining_left, _stationary_mining_max, _stationary_mining_can_arm,
	]
	if state == _last_inspection_state:
		return
	_last_inspection_state = state
	_inspection_draws += 1
	var previous_inspection := Rect2(_inspection.position, _inspection.size)
	var inspection_was_visible := _inspection.visible
	var previous_group:=Rect2(_miner_dock.position,_miner_dock.size) if _group_food_drawn and _miner_dock.visible else Rect2()
	_refresh_food()
	var can_train := _training_available or _training_pending
	var has_structure := _selected_integrity >= 0
	var has_vehicle := not _upgrade_vehicle_kind.is_empty() or not _truck_field_status.is_empty()
	var can_refine := _refinery_available or _refinery_pending or _refinery_phase == "offline"
	_stack_cycle.visible=_stack_position.y>1
	if _stack_cycle.visible:_stack_cycle.text="Машина %d из %d  →"%[_stack_position.x,_stack_position.y]
	_inspection.visible = (_stack_cycle.visible or not _site_materials.is_empty() or has_structure or can_train or _engineers > 0 or has_vehicle or not _truck_load_status.is_empty() or can_refine or not _transport_role.is_empty() or not _energy_mode.is_empty() or _geology_level > 0 or _geology_pending or _geology_available or _scout_active or _dozer_active or _crusher_active or _reinforcement_port or _reinforcement_remaining >= 0.0 or not _parking_mode.is_empty() or _carrier_active or _stationary_mining_active or _explosives_active or _refinery_auto_visible or _return_active or _power_active or _rapid_active or _rapid_cargo_active or _dock_orientation_active or _road_reclaim_active or _erosion_patch_active) and not _victory.visible
	_refinery_label.visible = can_refine
	_refinery_action.visible = can_refine
	var may_cancel := _refinery_pending and _refinery_phase != "refinery_output"
	_refinery_action.disabled = not may_cancel and (_refinery_pending or not _refinery_available)
	_refinery_action.text = "Отменить" if may_cancel else "Переработать"
	_refinery_label.text = "%d руды → 1 блок" % _ore_per_stud
	match _refinery_phase:
		"refinery_pickup", "refinery_input":
			_refinery_label.text = "Руда: %d / %d" % [_refinery_arrived,_ore_per_stud]
		"refinery_processing":
			_refinery_label.text = "Литьё: %d / %d" % [_refinery_arrived,_ore_per_stud]
		"refinery_output":
			_refinery_action.text = "На склад"
		"offline":
			_refinery_label.text = "Нет питания"
			if not may_cancel: _refinery_action.text = "Пауза"
	_refinery_action.tooltip_text = "Отменить партию и вернуть зарезервированную руду." if may_cancel else "За один цикл перерабатывает %d руды в 1 строительный блок. Нужен свободный шахтёр." % _ore_per_stud
	_stud_count.visible = _studs > 0 or can_refine
	_stud_count.text = "Блоки  %d" % _studs
	_transport_label.visible = not _transport_role.is_empty()
	_transport_action.visible = _transport_label.visible
	_transport_action.disabled = _transport_pending or not _transport_available
	_transport_action.text = "В очереди" if _transport_pending else "Обучить"
	if _transport_label.visible:
		match _transport_role:
			"driver":
				_transport_label.text = "Водители  %d" % _drivers
				_transport_action.tooltip_text = "Обучить свободного шахтёра на водителя на станции жизнеобеспечения."
			"sailor":
				_transport_label.text = "Моряки  %d" % _sailors
				_transport_action.tooltip_text = "Обучить свободного шахтёра на моряка в доках."
			"pilot":
				_transport_label.text = "Пилоты  %d" % _pilots
				_transport_action.tooltip_text = "Обучить свободного шахтёра на пилота на запитанной телеплощадке."
	_transport_count.visible = _drivers > 0 or _sailors > 0 or _pilots > 0
	_transport_count.text = "Вод. %d  ·  Мор. %d" % [_drivers, _sailors]
	if _pilots > 0:
		_transport_count.text += "  ·  Пил. %d" % _pilots

	_layout_studs()
	_vehicle_info.visible = has_vehicle and _upgrade_vehicle_kind!="hover_scout" and (_upgrade_vehicle_kind!="loader_dozer" or _dozer_cargo_available)
	_vehicle_action.visible = _vehicle_info.visible
	_vehicle_action.disabled = (_vehicle_upgrade_pending and ((_upgrade_vehicle_kind!="loader_dozer" and not _large_dual_available) or _engine_pending or _scanner_pending)) or _vehicle_upgraded
	_engine_info.visible = has_vehicle and _engine_available
	_engine_action.visible = _engine_info.visible
	_engine_info.text = "Двигатель ×1,6" if _upgrade_vehicle_kind=="loader_dozer" else "Двигатель ×1,67" if _upgrade_vehicle_kind=="hover_scout" else "Двигатель ×1,5" if _upgrade_vehicle_kind=="small_truck" else "Двигатель ×2"
	_engine_info.add_theme_color_override("font_color", MINT if _engine_upgraded else WHITE)
	_engine_action.disabled = _engine_upgraded or (_vehicle_upgrade_pending and not _engine_pending)
	_engine_action.text = "Отменить" if _engine_pending else "Улучшено" if _engine_upgraded else "За %d руды" % _engine_cost
	_engine_action.tooltip_text = ("Установить двигатель за %d руды; скорость движения +60%%, расчистка щебня без изменений." if _upgrade_vehicle_kind=="loader_dozer" else "Установить двигатель за %d руды; скорость 3 → 5 относительно настроек оригинала." if _upgrade_vehicle_kind=="hover_scout" else "Установить двигатель за %d руды; скорость движения +50%%, грузоподъёмность прежняя." if _upgrade_vehicle_kind=="small_truck" else "Установить двигатель за %d руды; скорость движения удваивается, бурение не меняется.") % _engine_cost
	_scanner_info.text="Сканер: 5 кл." if _upgrade_vehicle_kind in ["granite_grinder","loader_dozer","large_laser_cutter"] else "Сканер: 4 кл."
	_scanner_info.visible=has_vehicle and _scanner_available
	_scanner_action.visible=_scanner_info.visible
	_scanner_info.add_theme_color_override("font_color",MINT if _scanner_upgraded else WHITE)
	_scanner_action.disabled=_scanner_upgraded or (_vehicle_upgrade_pending and not _scanner_pending)
	_scanner_action.text="Отменить" if _scanner_pending else "Улучшено" if _scanner_upgraded else "За 5 руды"
	_scanner_action.tooltip_text="Показывает залежи в радиусе %d клеток на радаре, не открывая проход." % (5 if _upgrade_vehicle_kind in ["granite_grinder","loader_dozer","large_laser_cutter"] else 4)
	if has_vehicle and _upgrade_vehicle_kind!="hover_scout" and (_upgrade_vehicle_kind!="loader_dozer" or _dozer_cargo_available):
		var truck := _upgrade_vehicle_kind == "small_truck"
		var scanner := _upgrade_vehicle_kind == "large_laser_cutter" and not _large_dual_available
		var twin := _upgrade_vehicle_kind in ["granite_grinder", "chrome_crusher"]
		var dozer := _upgrade_vehicle_kind=="loader_dozer"
		var cost := 25 if _large_dual_available else 5 if truck or scanner or dozer else 20 if twin else 10
		_vehicle_info.text = "Второй излучатель" if _large_dual_available else "Кузова: 2" if dozer and _vehicle_upgraded else "Кузова: 0 → 2" if dozer else "Сканер: 5 кл." if scanner else "Кузов: 6" if truck and _vehicle_upgraded else "Кузов: 3 → 6" if truck else "Второй бур" if twin else "Усиленный бур"
		_vehicle_info.add_theme_color_override("font_color", MINT if _vehicle_upgraded else WHITE)
		_vehicle_action.text = ("Отменить" if dozer or _large_dual_available else "В мастерской") if _vehicle_upgrade_pending and not _engine_pending and not _scanner_pending else "Улучшено" if _vehicle_upgraded else "За %d руды" % cost
		_vehicle_action.tooltip_text = "Установить второй излучатель за 25 руды: один импульс даёт вдвое больше работы по породе, прежний расход заряда." if _large_dual_available else "Установить две корзины за 5 руды. Бульдозер сможет автоматически собирать до двух ресурсов." if dozer else "Установить сканер руды и кристаллов за 5 руды. Он отмечает контакты на радаре, не открывая проход." if scanner else "Увеличить вместимость самосвала с 3 до 6 единиц за %d руды." % cost if truck else "Установить второй бур за %d руды. Скорость движения не меняется." % cost if twin else "Заказать усиленный бур за %d руды." % cost
	if not _truck_field_status.is_empty():
		_vehicle_info.visible=true;_vehicle_action.visible=true
		_vehicle_info.text="В кузове: %d/%d" % [_truck_field_units,_truck_field_capacity]
		_vehicle_info.add_theme_color_override("font_color",WHITE)
		_vehicle_action.disabled=_truck_field_status!="ready"
		_vehicle_action.text={"ready":"Выгрузить","loading":"Погрузка","pending":"Остановка","tipping":"Разгрузка","no_floor":"Нет места"}.get(_truck_field_status,"Выгрузить")
		_vehicle_action.tooltip_text={"ready":"Оставить содержимое кузова здесь, не зачисляя на склад.","loading":"Дождитесь окончания погрузки.","pending":"Завершает текущий отрезок до места разгрузки.","tipping":"Кузов опускается. Груз уже на земле.","no_floor":"Нужна разведанная сухая клетка без построек и чужих заявок."}.get(_truck_field_status,"")
	_truck_load_title.visible=not _truck_load_status.is_empty()
	_truck_load_title.text="Заказ:" if _truck_load_status=="ordered" else "Указать:" if _truck_load_kind!="" else "Загрузить"
	for pair in [[_truck_load_ore,"ore"],[_truck_load_crystal,"crystal"]]:
		var button:Button=pair[0];var kind:String=pair[1]
		button.visible=_truck_load_title.visible;button.disabled=_truck_load_status!="ready" and not (_truck_load_status=="ordered" and kind==_truck_load_kind)
		button.text="Отмена" if kind==_truck_load_kind else ("Руда" if kind=="ore" else "Кристалл")
		button.tooltip_text={"full":"В кузове нет места.","busy":"Дождитесь, пока машина освободится.","ordered":"Машина едет за выбранной добычей."}.get(_truck_load_status,"Укажите клетку с нужной добычей. Повторный клик отменяет выбор.")
	_integrity_line.visible = has_structure
	_training_label.visible = can_train or _engineers > 0
	_training.visible = can_train
	_training.disabled = _training_pending or not _training_available
	_training.text = "В очереди" if _training_pending else "Обучить"
	_training_label.text = "Инженеры  %d" % _engineers
	_energy_label.visible = not _energy_mode.is_empty()
	_energy_action.visible = _energy_label.visible
	_energy_action.disabled = _energy_pending or not _energy_enabled
	var is_station := _energy_mode == "station"
	_energy_label.text = "Заряд  %d%%" % _energy_percent if is_station else "Перезарядка"
	_energy_action.text = "В работе" if _energy_pending else "Загрузить" if is_station else "Зарядить"
	_energy_action.tooltip_text = "Загрузить заряженный кристалл на электростанцию." if is_station else "Поручить зарядить кристалл у этой жилы."
	_geology_action.visible = _geology_level > 0 or _geology_available or _geology_pending
	_geology_label.visible = _geology_action.visible
	_geology_action.disabled = _geology_pending or not _geology_available
	_geology_action.text = "В очереди" if _geology_pending else "Обучить"
	_geology_label.text = "Геологи  %d" % _geologists
	_geology_action.tooltip_text = "Обучить шахтёра на геолога. Уровень %d; радиус %d; контактов %d; геологов %d." % [_geology_level, _geology_range, _geology_contacts, _geologists]
	if _geology_level > 0:
		_geology_label.text = "Рад. %d · %d сигн." % [_geology_range, _geology_contacts] if _geology_range > 0 else "Радар без питания"
	_scout_status.visible = _scout_active or _dozer_active or _crusher_active
	_scout_status.text = "Разведчик: в пути · ПКМ" if _scout_moving else "Разведчик · ПКМ: ехать"
	_scout_status.tooltip_text = "ПКМ по доступной разведанной сухой клетке, чтобы направить разведчика."
	if _scout_airborne:
		_scout_status.text = "Разведчик: в полёте · ПКМ" if _scout_moving else "Туннельный · ПКМ: лететь"
		_scout_status.tooltip_text = "ПКМ по разведанной клетке. Воду и лаву можно перелететь, стены нельзя. F2/F3: стрелки, Z/X — боковой полёт."
	if _dozer_active:
		_scout_status.text = "Бульдозер расчищает" if _dozer_state == "clearing_dozer" else "Бульдозер в пути" if _dozer_state == "direct_move" else "Бульдозер · ПКМ: щебень / пол"
		_scout_status.tooltip_text = "ПКМ по разведанному щебню: расчистить. ПКМ по сухому полу: ехать."
		if _dozer_state=="collecting":
			_scout_status.text="Собирает · %d/2"%_dozer_load
		elif _dozer_state=="hauling":
			_scout_status.text="На склад · %d/2"%_dozer_load
		elif _dozer_state=="cargo_waiting":
			_scout_status.text="Ждёт путь · %d/2"%_dozer_load
		elif _dozer_state=="upgrading_vehicle":
			_scout_status.text="В мастерской"
		if _dozer_cargo_available and _vehicle_upgraded:
			_scout_status.tooltip_text+="\nС установленными корзинами собирает до двух ресурсов автоматически."

	if _crusher_active:
		_scout_status.text = "Импульсы: %d" % _crusher_pulses if _crusher_pulses > 0 else "Импульсы: %d за 1 ЭК" % _crusher_capacity
		_scout_status.tooltip_text = "Для движения нажми ПКМ по разведанной суше. В разделе работ выбери «Разрезать породу» для скрытых за стеной проходов."

	var incoming := _reinforcement_remaining >= 0.0
	_reinforcement_label.visible = _reinforcement_port or incoming
	_reinforcement_button.visible = _reinforcement_port
	_reinforcement_button.disabled = incoming or _reinforcement_exit_blocked or not _reinforcement_powered or _reinforcement_count >= _reinforcement_limit
	_reinforcement_label.text = "Экипаж  %d/%d" % [_reinforcement_count, _reinforcement_limit]
	if incoming:
		_reinforcement_label.text = "Прибытие: %.1f с" % _reinforcement_remaining if _reinforcement_remaining > 0 else "Ожидает места"
	_reinforcement_button.text = "В пути" if incoming else "Пополнение"
	_reinforcement_button.tooltip_text = "Вызвать шахтёра с корабля. Рядом нужна свободная клетка." if _reinforcement_powered else "Нужен подключённый и запитанный склад или телеплощадка."
	if _reinforcement_exit_blocked:_reinforcement_button.tooltip_text="Освободите выход: рядом с выбранным складом или телеплощадкой нужна свободная клетка."
	_parking_label.visible = not _parking_mode.is_empty()
	_parking_action.visible = _parking_label.visible
	_parking_action.disabled = not _parking_available or _parking_pending
	var parked := _parking_mode in ["board","auto_board","cancel_board"]
	var rig: String = {"rapid_rider":"Rapid Rider","cargo_carrier":"Cargo Carrier","hover_scout":"Hover Scout", "tunnel_scout":"Tunnel Scout", "small_digger":"Small Digger", "granite_grinder":"Granite Grinder","chrome_crusher":"Chrome Crusher","large_laser_cutter":"Large Laser Cutter","small_laser_cutter":"Small Laser Cutter", "small_truck":"Самосвал", "loader_dozer":"Бульдозер"}.get(_parking_vehicle, _parking_vehicle)
	_parking_label.text = rig if _parking_hull<0 else "%s %d%%"%[rig,_parking_hull]
	_parking_label.tooltip_text = "" if _parking_hull<0 else "Прочность корпуса: %d%%. %s"%[_parking_hull,("Монстр замахивается! Уезжайте." if _parking_windup>0 else "Не останавливайтесь возле активного каменного монстра.") if _parking_vehicle=="small_digger" else "Не останавливайтесь возле активного лавового монстра."]
	if _parking_windup>0:_parking_label.text+=" !"
	_parking_action.text = "В пути" if _parking_pending else ("Моряк" if _parking_vehicle in ["rapid_rider","cargo_carrier"] else "Пилот" if _parking_vehicle=="tunnel_scout" else "Водитель") if _parking_mode=="auto_board" else "Отменить" if _parking_mode=="cancel_board" else "Сесть" if parked else "Выйти"
	_parking_action.tooltip_text = "Сесть в выбранную машину. Нужен свободный шахтёр с подходящим навыком." if parked else "Выйти и оставить машину. Остановись на свободной сухой клетке."
	if _parking_mode=="auto_board":_parking_action.tooltip_text="Найти свободного водителя; если никто не обучен, пройти курс в запитанной станции воздуха."
	if _parking_mode=="cancel_board":_parking_action.tooltip_text="Отменить ожидание водителя для этой машины."
	if parked and _parking_vehicle == "tunnel_scout":
		_parking_action.tooltip_text = "Найти свободного пилота; если никто не обучен, пройти курс на запитанной телеплощадке." if _parking_mode=="auto_board" else "Отменить ожидание пилота." if _parking_mode=="cancel_board" else "Сесть в Tunnel Scout может только свободный шахтёр, обученный пилотированию."
	if parked and _parking_vehicle in ["rapid_rider","cargo_carrier"]:
		_parking_action.tooltip_text="Найти свободного моряка; если никто не обучен, пройти курс в запитанных доках." if _parking_mode=="auto_board" else "Отменить ожидание моряка." if _parking_mode=="cancel_board" else "Для посадки нужны обученный моряк и запитанные доки."
	_carrier_label.visible = _carrier_active
	_carrier_load.visible = _carrier_active and not (_carrier_loaded and _carrier_foot_loaded)
	_carrier_load.disabled = _carrier_moving or not _carrier_loadable
	_carrier_load.tooltip_text = "Принять выбранного пассажира или машину с водителем." if _carrier_loadable else "Выбери пешего шахтёра или пустую малую машину на соседнем берегу, затем паром."
	_carrier_label.text = "Паром: машина и шахтёр" if _carrier_loaded and _carrier_foot_loaded else "Паром: машина" if _carrier_loaded else "Паром: шахтёр" if _carrier_foot_loaded else "Паром · ПКМ вода"
	_carrier_label.tooltip_text = "ПКМ по воде: плыть. ПКМ по свободному разведанному берегу: выгрузить сначала машину, затем шахтёра."
	_stationary_mining_label.visible = _stationary_mining_active
	_stationary_mining_button.visible = _stationary_mining_active
	_stationary_mining_label.text = "%d/%d · ЛКМ ≤5 кл." % [_stationary_mining_left, _stationary_mining_max] if _stationary_mining_aiming else "Заряд %d/%d" % [_stationary_mining_left, _stationary_mining_max]
	_stationary_mining_label.tooltip_text = "Заряд %d/%d, дальность 5 клеток." % [_stationary_mining_left, _stationary_mining_max]
	if _stationary_mining_powered and _stationary_mining_can_arm and _stationary_mining_left == 0 and not _stationary_mining_aiming:
		_stationary_mining_label.text = "0/%d · ЭК со склада" % _stationary_mining_max
		_stationary_mining_label.tooltip_text = "Заряженный кристалл будет взят со склада только после выбора подходящей стены."
	_stationary_mining_label.add_theme_color_override("font_color", DIM if not _stationary_mining_powered else AMBER if _stationary_mining_aiming else MINT)
	_stationary_mining_button.disabled = not _stationary_mining_aiming and (not _stationary_mining_powered or not _stationary_mining_can_arm)
	_stationary_mining_button.text = "Отмена" if _stationary_mining_aiming else "Резать породу"
	_stationary_mining_button.tooltip_text = "Выбери разведанную стену в радиусе 5 клеток." if _stationary_mining_powered else "Лазер без питания."
	_explosives_label.visible = _explosives_active
	_explosives_action.visible = _explosives_active
	_explosives_label.text = "Склад I → II" if _explosives_level < 2 else "Склад II · Взрывник %d" % _explosives_qualified
	_explosives_label.add_theme_font_size_override("font_size", 11)
	_explosives_action.disabled = _explosives_pending or not _explosives_available or _explosives_level < 2
	_explosives_action.text = "Обучение" if _explosives_pending else "Обучить"
	_explosives_action.tooltip_text = "На складе II уровня шахтёр может получить игровую квалификацию «Взрывник»."
	_refinery_auto_label.visible = _refinery_auto_visible
	_refinery_auto_button.visible = _refinery_auto_visible
	_refinery_auto_label.text = "Приём %d/%d" % [_refinery_auto_input, _refinery_auto_recipe]
	_refinery_auto_button.text = "Авто: вкл." if _refinery_auto_enabled else "Авто: выкл."
	_refinery_auto_button.disabled = not _refinery_auto_powered and not _refinery_auto_enabled
	_refinery_auto_button.tooltip_text = "При наличии питания новая руда направляется в переработчик. Повторное нажатие выключает автоподачу."
	_return_label.visible = _return_active
	_return_action.visible = _return_active
	_return_action.disabled = not _return_available
	_return_action.text = "Перенести" if _return_primary_relocation else "На корабль"
	_return_label.text = ("Доки · %d ЭК" if _return_water else "Возврат · %d ЭК") % _return_crystals
	_return_action.tooltip_text = "Водитель останется на месте. Возвращённые кристаллы выпадут на землю." if _return_available else "Остановите машину без груза на свободной сухой клетке. Водитель останется, кристаллы выпадут на землю."
	if _return_water:
		_return_action.tooltip_text="Моряк останется на берегу. Кристаллы выпадут у доков." if _return_available else "Подведите пустой катер к запитанным докам и освободите причал и выход."
	if _return_loaded:
		_return_label.text="Груз + %d ЭК"%_return_crystals
		_return_action.tooltip_text="Оставить водителя, содержимое кузова и кристаллы шасси в шахте." if _return_available else _return_reason
	if _return_building:
		_return_label.text="%dР · %d ЭК"%[_return_ore,_return_crystals]
		_return_action.tooltip_text="Отправить здание на корабль. Оплаченные материалы останутся на полу; часть базы может потерять питание." if _return_available else _return_reason

	if _return_primary_relocation:
		_return_label.text="Главный склад"
		_return_action.tooltip_text="Оставить выбранный новый склад главным и отправить прежний на корабль. Запасы и шахтёры остаются в шахте." if _return_available else _return_reason

	_power_label.visible = _power_active
	_power_action.visible = _power_active
	_power_label.text = "Вручную выкл." if _power_manual_off else "Питание: есть" if _power_actual else "Нет питания"
	_power_label.add_theme_color_override("font_color", MINT if _power_actual and not _power_manual_off else AMBER)
	_power_action.text = "Включить" if _power_manual_off else "Отключить"
	_power_action.tooltip_text = "Разрешить работу здания. Без подключённой сети питание не появится." if _power_manual_off else "Отключить только функции этого здания. Дорожки и соседние здания не отключатся."
	_rapid_label.visible = _rapid_active
	_rapid_mode_button.visible = _rapid_active
	_rapid_label.text = "Пассажир на борту" if _rapid_passenger else "ПКМ по воде" if _rapid_manual else "Rapid Rider · авто"
	_rapid_mode_button.text = "Автоспасение" if _rapid_manual else "Вручную"
	_rapid_mode_button.disabled = not _rapid_can_toggle or _rapid_passenger
	_rapid_mode_button.tooltip_text = "Сначала доставьте пассажира." if _rapid_passenger else "Вернуть автоматическое спасение. Пока катер управляется вручную, ПКМ по разведанной воде ведёт катер, ПКМ по соседнему разведанному берегу высаживает моряка." if _rapid_manual else "Перейти на ручное управление: ПКМ по разведанной воде."
	if _rapid_moored:
		_rapid_label.text = "Катер у берега"
		_rapid_mode_button.text = "Сесть в катер"
		_rapid_mode_button.tooltip_text = "Сесть в свой катер с соседней клетки берега." if _rapid_can_toggle else "Подойдите к катеру по соседней клетке берега."
	_rapid_cargo_label.visible = _rapid_cargo_active
	_rapid_cargo_button.visible = _rapid_cargo_active
	var cargo_empty := _rapid_cargo_kind.is_empty()
	_rapid_cargo_label.text = "Груз: %s" % {"ore": "руда", "crystal": "кристалл"}.get(_rapid_cargo_kind, "пусто")
	_rapid_cargo_button.text = "Поднять" if cargo_empty else "На склад"
	_rapid_cargo_button.disabled = not (_rapid_cargo_take if cargo_empty else _rapid_cargo_deliver)
	_rapid_cargo_button.tooltip_text = "Поднять одну единицу ресурса на этой клетке берега." if cargo_empty else "Доставить груз на склад. Сначала сойдите на берег, откуда есть сухой разведанный путь."
	_dock_heading_label.visible = _dock_orientation_active
	_dock_heading_button.visible = _dock_orientation_active
	_dock_heading_button.focus_mode = Control.FOCUS_ALL if _plant_orientation_active or _geo_orientation_active or _refinery_orientation_active or _super_orientation_active or _workshop_orientation_active or _power_layout_active or _pad_layout_active or _dock_layout_active else Control.FOCUS_NONE
	_dock_heading_label.text = ("Кран: площадка %s" if _workshop_orientation_active else "Супертелепорт: вход %s" if _super_orientation_active else "Переработчик: вход %s" if _refinery_orientation_active else ("Геоцентр: площадка %s" if _geo_orientation_active else ("Станция: вход %s" if _plant_orientation_active else "Доки: причал %s"))) % _dock_heading
	if _dock_layout_active:
		_dock_heading_label.text="Доки: компактные" if _dock_layout_step==0 else "Причал 3×1: "+_dock_heading
		_dock_heading_button.text="Полная" if _dock_layout_step==0 else ("Компакт." if _dock_layout_step==4 else "Повернуть")
		_dock_heading_button.tooltip_text="Перед корпусом нужен энергопуть, позади — разведанная свободная вода. Стрелка указывает на воду."
	elif _pad_layout_active:
		_dock_heading_label.text=("Воздух: компактная" if _pad_layout_step==0 else "Воздух 2×1: "+_dock_heading) if _support_layout_active else ("Телепорт: компактный" if _pad_layout_step==0 else "Телепорт 2×1: "+_dock_heading)
		_dock_heading_button.text="Полная" if _pad_layout_step==0 else ("Компакт." if _pad_layout_step==4 else "Повернуть")
		_dock_heading_button.tooltip_text="Станция 2×1: 15 руды или 3 блока, и 3 кристалла. Перед входом нужен запитанный энергопуть." if _support_layout_active else "Площадка с отдельным передним энергопутём. Перебирайте направления, затем вернитесь к компактной."
	elif _power_layout_active:
		_dock_heading_label.text="Станция: компактная" if _power_layout_step==0 else "Станция 2×2: "+_dock_heading
		_dock_heading_button.text="Полная" if _power_layout_step==0 else ("Компакт." if _power_layout_step==4 else "Повернуть")
		_dock_heading_button.tooltip_text="Полноразмерная станция: два блока корпуса, одна дорожка. Перебирайте направления, затем вернитесь к компактной."
	else:
		_dock_heading_button.text="Повернуть"
		_dock_heading_button.tooltip_text="Повернуть текущий чертёж."
	_erosion_patch_label.visible=_erosion_patch_active;_erosion_patch_button.visible=_erosion_patch_active;_erosion_patch_button.disabled=not _erosion_patch_affordable
	_road_reclaim_label.visible = _road_reclaim_active
	_road_reclaim_button.visible = _road_reclaim_active
	_road_reclaim_button.disabled = not _road_reclaim_allowed
	if _road_training_reclaim:
		_road_reclaim_button.text="Разобрать · +2 руды"
		_road_reclaim_label.text = "Лишний путь" if _road_reclaim_allowed else "Нужен сети"
		_road_reclaim_button.tooltip_text = "Снять этот участок и вернуть 2 руды." if _road_reclaim_allowed else "Нельзя разобрать нужный путь или занятую площадку."
	else:
		_road_reclaim_button.text="Снять → щебень"
		_road_reclaim_label.text="Энергопуть" if _road_reclaim_allowed else "Вход / занят"
		_road_reclaim_button.tooltip_text="Останется щебень, сеть может отключиться. Руда не возвращается." if _road_reclaim_allowed else "Нельзя удалить обязательный вход или занятый участок."
	_site_material_label.visible=not _site_materials.is_empty()
	_site_material_label.text=_site_materials
	_site_cancel.visible=_site_material_label.visible
	if not _touch_keys.is_empty():
		for label in [_scout_status,_carrier_label,_stationary_mining_label,_rapid_label]:
			label.text=TouchHelp.present(label.text)
			label.tooltip_text=TouchHelp.present(label.tooltip_text)
		_rapid_mode_button.tooltip_text=TouchHelp.present(_rapid_mode_button.tooltip_text)
	_layout_inspection()
	var current_group:=Rect2(_miner_dock.position,_miner_dock.size) if _group_food_drawn and _miner_dock.visible else Rect2()
	if inspection_was_visible != _inspection.visible or previous_inspection != Rect2(_inspection.position, _inspection.size) or previous_group!=current_group:
		_layout_priority_panel()
	_repair.visible = _selected_integrity >= 0 and _selected_integrity < 100
	_repair.disabled = _repair_pending
	if _repair_pending:
		var actor:="Шахтёр №%d" % _repair_assignee
		if _repair_work==-2:
			_repair.text="Задержка"
			_repair.tooltip_text=actor+" временно не может продолжить работу."
		elif _repair_work<0:
			_repair.text="На подходе"
			_repair.tooltip_text=actor+" идёт к выбранному зданию."
		else:
			_repair.text="Ремонт %d%%" % _repair_work
			_repair.tooltip_text=actor+" ремонтирует здание. Процент показывает ход работы, не прочность."
	else:
		_repair.text="В очереди ×" if _repair_waiting else "Ремонт"
		_repair.tooltip_text="Заявка на ремонт ожидает назначения. Нажмите для отмены." if _repair_waiting else "Поручить шахтёру ремонт выбранного здания."
	if _selected_integrity >= 0:
		_integrity_line.text = "Прочность  %d%%" % _selected_integrity
		_integrity_line.add_theme_color_override("font_color", ALERT if _selected_integrity <= 40 else AMBER if _selected_integrity < 100 else MINT)


func _layout_inspection() -> void:
	var rows := int(_stack_cycle.visible) + 2*int(_site_material_label.visible) + int(_selected_integrity >= 0) + int(_training_label.visible) + int(_truck_load_title.visible) + int(_vehicle_info.visible) + int(_engine_info.visible) + int(_scanner_info.visible) + int(_refinery_label.visible) + int(_transport_label.visible) + int(_energy_label.visible) + int(_geology_label.visible) + int(_scout_status.visible) + int(_reinforcement_label.visible) + int(_parking_label.visible) + int(_carrier_label.visible) + int(_stationary_mining_label.visible) + int(_explosives_label.visible) + int(_refinery_auto_label.visible) + int(_return_label.visible) + int(_power_label.visible) + int(_rapid_label.visible) + int(_rapid_cargo_label.visible) + int(_dock_heading_label.visible) + int(_road_reclaim_label.visible) + int(_erosion_patch_label.visible)
	var height := maxi(42, 42 + (rows - 1) * 29)
	_place(_inspection, _inspection.position.x, _foot.position.y - height - 5, 237, height)
	var y := 37 if _selected_integrity >= 0 else 8
	_place(_stack_cycle,14,y,212,26)
	if _stack_cycle.visible:y+=29
	_place(_site_material_label,14,y,212,24)
	_place(_site_cancel,14,y+29,212,26)
	if _site_material_label.visible:y+=58
	_place(_power_label, 14, y, 118, 24)
	_place(_power_action, 135, y, 92, 26)
	if _power_label.visible:
		y += 29
	_place(_dock_heading_label, 14, y, 118, 24)
	_place(_dock_heading_button, 135, y, 92, 26)
	if _dock_heading_label.visible:
		y += 29
	_place(_erosion_patch_label,14,y,92,24);_place(_erosion_patch_button,110,y,117,26)
	if _erosion_patch_label.visible:y+=29
	_place(_road_reclaim_label, 14, y, 92, 24)
	_place(_road_reclaim_button, 110, y, 117, 26)
	if _road_reclaim_label.visible:
		y += 29
	_place(_training_label, 14, y, 118, 24)
	_place(_training, 135, y, 92, 26)
	if _training_label.visible:
		y += 29
	_place(_truck_load_title,14,y,73,24)
	_place(_truck_load_ore,86,y,59,26)
	_place(_truck_load_crystal,149,y,78,26)
	if _truck_load_title.visible:y+=29
	_place(_vehicle_info, 14, y, 118, 24)
	_place(_vehicle_action, 135, y, 92, 26)
	if _vehicle_info.visible:
		y += 29
	_place(_engine_info, 14, y, 118, 24)
	_place(_engine_action, 135, y, 92, 26)
	if _engine_info.visible:
		y += 29
	_place(_scanner_info,14,y,118,24)
	_place(_scanner_action,135,y,92,26)
	if _scanner_info.visible:
		y+=29
	_place(_refinery_label, 14, y, 118, 24)
	_place(_refinery_action, 135, y, 92, 26)
	if _refinery_label.visible:
		y += 29
	_place(_refinery_auto_label, 14, y, 118, 24)
	_place(_refinery_auto_button, 135, y, 92, 26)
	if _refinery_auto_label.visible:
		y += 29
	_place(_transport_label, 14, y, 118, 24)
	_place(_transport_action, 135, y, 92, 26)
	if _transport_label.visible:
		y += 29
	_place(_energy_label, 14, y, 118, 24)
	_place(_energy_action, 135, y, 92, 26)
	if _energy_label.visible:
		y += 29
	_place(_geology_label, 14, y, 118, 24)
	_place(_geology_action, 135, y, 92, 26)
	if _geology_label.visible:
		y += 29
	_place(_scout_status, 14, y, 212, 24)
	if _scout_status.visible:
		y += 29
	_place(_reinforcement_label, 14, y, 118 if _reinforcement_port else 212, 24)
	_place(_reinforcement_button, 135, y, 92, 26)
	if _reinforcement_label.visible:
		y += 29
	_place(_parking_label, 14, y, 118, 24)
	_place(_parking_action, 135, y, 92, 26)
	if _parking_label.visible:
		y += 29
	_place(_return_label, 14, y, 118, 24)
	_place(_return_action, 135, y, 92, 26)
	if _return_label.visible:
		y += 29
	_place(_carrier_label, 14, y, 118 if _carrier_load.visible else 212, 24)
	_place(_carrier_load, 135, y, 92, 26)
	if _carrier_label.visible:
		y += 29
	_place(_rapid_label, 14, y, 118, 24)
	_place(_rapid_mode_button, 135, y, 92, 26)
	if _rapid_label.visible:
		y += 29
	_place(_rapid_cargo_label, 14, y, 118, 24)
	_place(_rapid_cargo_button, 135, y, 92, 26)
	if _rapid_cargo_label.visible:
		y += 29
	_place(_stationary_mining_label, 14, y, 118, 24)
	_place(_stationary_mining_button, 135, y, 92, 26)
	if _stationary_mining_label.visible:
		y += 29
	_place(_explosives_label, 14, y, 118, 24)
	_place(_explosives_action, 135, y, 92, 26)
	_layout_miner()


func _layout_crystal_readouts() -> void:
	var reserved := 118 if _has_air_limit else 0
	var delivery_x := 267 if _discharged.visible else 170
	_place(_discharged, 168, 44, 94, 22)
	_place(_delivery_readout, delivery_x, 44, _head.size.x - delivery_x - 16 - reserved, 22)
	_delivery_readout.add_theme_font_size_override("font_size", 13 if _discharged.visible else 15)


func _layout_studs() -> void:
	var reserved := 94 if _stud_count.visible else 0
	_place(_stud_count, _head.size.x - 105, 65, 89, 17)
	var crew_width := 170 if _pilots > 0 else 112
	_place(_transport_count, _head.size.x - 16 - crew_width - reserved, 65, crew_width, 17)
	if _transport_count.visible:
		reserved += crew_width + 5
	_place(_operations, 16, 65, _head.size.x - 32 - reserved, 17)


func _tool_category(id: String) -> String:
	if id in ["vehicle_empty_small_cutter","vehicle_empty_large_cutter","vehicle_empty_chrome","vehicle_empty_carrier","vehicle_empty_rider","vehicle", "vehicle_grinder", "vehicle_truck", "vehicle_rider", "vehicle_cargo_carrier", "vehicle_scout", "vehicle_empty_scout", "vehicle_empty_truck", "vehicle_empty_digger", "vehicle_empty_tunnel", "vehicle_empty_dozer", "vehicle_empty_grinder", "vehicle_tunnel_scout", "vehicle_loader_dozer", "vehicle_chrome_crusher", "vehicle_small_laser_cutter", "vehicle_large_laser_cutter"]:
		return "vehicles"
	if id in ["tool_store","road", "power_station", "teleport_pad", "support_station", "energy_fence", "docks", "upgrade", "upgrade_station", "ore_refinery", "geological_center", "super_teleport", "mining_laser"]:
		return "build"
	return "mine"


# Keep one icon per regular vehicle on the primary rail: when the original
# independent purchase is available, the combined old shortcut lives one click
# deeper. Keyboard/direct shortcuts still open the old command automatically.
func _tool_page_for_mode(id:String)->String:
	var alternative:String=QUICK_VEHICLE_ALTERNATIVES.get(id,"")
	if not alternative.is_empty() and _mode_selectable(alternative):return "vehicles_quick"
	if id in HEAVY_VEHICLE_TOOLS and _has_independent_vehicle_options():return "vehicles_heavy"
	return _tool_category(id)

func _has_independent_vehicle_options()->bool:
	for mode in QUICK_VEHICLE_ALTERNATIVES.values():
		if _mode_selectable(mode):return true
	return false

func _has_quick_vehicle_page()->bool:
	for id in QUICK_VEHICLE_ALTERNATIVES:
		if _mode_selectable(id) and _tool_page_for_mode(id)=="vehicles_quick":return true
	return false

func _has_heavy_vehicle_page()->bool:
	for id in HEAVY_VEHICLE_TOOLS:
		if _mode_selectable(id) and _tool_page_for_mode(id)=="vehicles_heavy":return true
	return false

func _open_tool_page(page: String) -> void:
	_tool_page = page
	_layout()


func set_ui_scale(mode: String) -> void:
	_ui_scale_mode = mode if mode in ["auto", "compact", "large"] else "auto"
	if is_node_ready():
		_layout()


func set_opened_campaign_missions(titles:Array)->void:
	_report_menu.text="Новые вылазки: %d" % titles.size() if not titles.is_empty() else "К списку миссий"
	_report_menu.tooltip_text="Открыты: "+", ".join(titles) if not titles.is_empty() else ""

func set_profile_retry(caption:String)->void:
	_profile_retry.text=caption
	_profile_retry.visible=not caption.is_empty()
	_menu.text="Меню (!)" if _profile_retry.visible else "Меню"
	_menu.tooltip_text="Профиль не записан. Откройте меню для повторной попытки." if _profile_retry.visible else "Меню паузы (Esc): сохранить, настройки, начать заново или выйти."
	_layout()

func _layout_report(w: float, h: float) -> void:
	var extra := 44 if _campaign_finale else 0
	var details:=174 if _ledger.visible else 0
	var panel_height := 214 + details + extra + (48 if _campaign_finale else 0)
	if _profile_retry.visible:panel_height+=44
	_place(_profile_retry,18,panel_height-54,324,38)
	_place(_victory, (w - 360) / 2.0, (h - panel_height) / 2.0, 360, panel_height)
	_place(_finale_epilogue, 16, 114, 328, 43)
	_place(_report_runtime, 16, 121 + extra, 160, 24)
	_place(_report_survey, 184, 121 + extra, 160, 24)
	_report_badge.add_theme_font_size_override("font_size",11 if _campaign_finale else 13)
	_place(_report_badge,8,13,206,26)
	_place(_ledger_button,220,9,125,32)
	_place(_ledger,18,147+extra,324,170)
	_place(_report_replay, 18, 158 + extra + details, 155, 40)
	_place(_report_menu, 187, 158 + extra + details, 155, 40)
	_place(_report_scene, 18, 248 + details, 324, 40)


func _fit_mission_title() -> void:
	var font := _title.get_theme_font("font")
	var font_size := 17
	var available_width := _title.size.x
	while font_size > 14 and font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > available_width:
		font_size -= 1
	_title.add_theme_font_size_override("font_size", font_size)
	# Keep the full title available when even the smallest readable size needs an ellipsis.
	var clipped := font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > available_width
	_title.tooltip_text = _mission_title if clipped else ""
	_title.mouse_filter = Control.MOUSE_FILTER_PASS if clipped else Control.MOUSE_FILTER_IGNORE


func touch_camera_menu_open()->bool:
	return is_instance_valid(_touch_camera_menu) and _touch_camera_menu.get_popup().visible

func _clamp_touch_popup()->void:
	if is_instance_valid(_touch_camera_menu):
		TouchSafeArea.clamp_window(_touch_camera_menu.get_popup(),_touch_popup_safe)

func set_touch_actions(mode: String, follow: bool, group: bool) -> void:
	if _touch_keys.is_empty():return
	if mode==_touch_last_mode and follow==_touch_last_follow and group==_touch_last_group:return
	_touch_last_mode=mode
	_touch_last_follow=follow
	_touch_last_group=group
	_touch_group.visible=group and not follow
	_touch_group.set_pressed_no_signal(mode=="group")
	for action in _touch_keys:
		var b:Button = _touch_keys[action]
		if action!="touch_camera":
			b.toggle_mode=not follow and action in ["touch_move","touch_pickup","touch_rubble","touch_assist"]
			b.set_pressed_no_signal(action == "touch_"+mode and not follow)
	var labels: Dictionary = {"touch_move":"▲","touch_pickup":"▼","touch_rubble":"←","touch_assist":"→","touch_rotate_l":"↞","touch_rotate_r":"↠"} if follow else {"touch_move":"Идти","touch_pickup":"Взять","touch_rubble":"Убрать","touch_assist":"Помощь","touch_rotate_l":"↶","touch_rotate_r":"↷"}
	for action in labels:_touch_keys[action].text=labels[action]

const TouchSafeArea=preload("res://game/touch_safe_area.gd")
var _touch_popup_safe:=Rect2()
func set_touch_safe_rect(safe:Rect2,canvas:Rect2)->void:
	if _touch_keys.is_empty():return
	_touch_popup_safe=safe
	TouchSafeArea.inset(_root,safe,canvas)
	_layout()
	_clamp_touch_popup.call_deferred()

func _layout() -> void:
	# Use actual usable canvas height, not a 1280x800 virtual window. Scaling
	# slower than the resolution keeps controls legible without taking the same
	# proportion of the scene on larger monitors. Ultrawide uses the same density.
	var height := _root.size.y if not _touch_keys.is_empty() else get_viewport().get_visible_rect().size.y
	var base := 0.88*pow(clampf(height/720.0,0.65,3.5),0.38)
	var zoom: float = {"auto": 1.0, "compact": 0.88, "large": 1.15}[_ui_scale_mode]
	var max_zoom := 0.96 if height < 680.0 else 1.56
	var s := clampf(base*zoom,0.72,max_zoom)
	_root.scale = Vector2.ONE * s
	var w := _root.size.x / s
	var h := _root.size.y / s
	var edge := 12
	var bar_w := minf(w - 2 * edge, 513)
	var head_h := 126
	_place(_head, edge, h - head_h - edge, bar_w, head_h)
	_layout_report(w,h)
	_place(_menu, bar_w - 94, 8, 82, 32)
	var oxygen_width := 118 if _has_air_limit else 0
	_place(_title, 12, 4, bar_w - 114, 34)
	_fit_mission_title()
	_place(_resources, 35, 44, 44, 22)
	_place(_ore_readout, 110, 44, 50, 22)
	_layout_crystal_readouts()
	_place(_oxygen, bar_w - 16 - oxygen_width, 44, oxygen_width, 22)
	_layout_studs()
	_layout_field_goal()
	_place(_progress, 12, head_h - 4, bar_w - 24, 2)
	var rail_w := 78.0
	_place(_steering, w - edge - 147, h - edge - 111, 145, 110)
	if _touch_keys.is_empty():_place(_crew_vitals_button,w-edge-120,h-edge-140,118,25)
	else:
		_place(_steering,w-edge-196,h-edge-140,196,140)
		_place(_crew_vitals_button,w-edge-196,h-edge-185,96,40)
		_place(_touch_group,w-edge-96,h-edge-185,96,40)
	var rail_x := w - rail_w - edge
	var rows := 0
	var has_quick:=_has_quick_vehicle_page()
	var has_heavy:=_has_heavy_vehicle_page()
	if (_tool_page=="vehicles_quick" and not has_quick) or (_tool_page=="vehicles_heavy" and not has_heavy):_tool_page="vehicles"
	var categories := {"build": false, "vehicles": false}
	for spec in TOOLS:
		var id: String = spec[0]
		var category := _tool_category(id)
		var present := _mode_available(id)
		var on_page:bool=_tool_page_for_mode(id)==_tool_page
		_tools[id][0].visible = present and on_page
		if present and on_page:
			rows += 1
		if category != "mine" and _mode_selectable(id):
			categories[category] = true
	_page_buttons["mine"].visible = _tool_page != "mine"
	for category in categories:
		_page_buttons[category].visible = _tool_page == "mine" and categories[category]
	_page_buttons["vehicles"].visible = _page_buttons["vehicles"].visible or _tool_page in ["vehicles_quick","vehicles_heavy"]
	_page_buttons["vehicles_quick"].visible = _tool_page=="vehicles" and has_quick
	_page_buttons["vehicles_heavy"].visible = _tool_page=="vehicles" and has_heavy
	var nav_count:int=0
	for nav in _page_buttons.values():
		if nav.visible:nav_count+=1
	var panel_y := edge + 18
	var available_slots := h - panel_y - edge - 156 - nav_count * 33
	# Keep the original vertical rail for normal pages. Compatibility orders
	# can outgrow a short screen; use a second column only when the minimum
	# icon height would otherwise collide with the steering controls.
	var columns := 2 if _tool_page=="vehicles_quick" and available_slots/maxf(1,rows)<29.0 else 1
	var slot_rows := ceili(float(rows)/columns)
	var main_recruit:=_main_recruit_offered and _tool_page=="mine"
	_main_recruit_button.visible=main_recruit
	var original_slots_height:float
	var slot_h:float
	if not _touch_keys.is_empty():
		# Allocate the real remaining height, including caption/nav and a
		# separate row for the full-width recruit action. Prefer wider icon
		# columns over squeezing controls or covering the command panel.
		available_slots=h-panel_y-edge-191-38-nav_count*37
		columns=1
		while columns<4 and (ceili(float(rows)/columns)+int(main_recruit))*47.0>available_slots:
			columns+=1
		slot_rows=ceili(float(rows)/columns)+int(main_recruit)
		rail_w=88.0+72.0*(columns-1)
		rail_x=w-rail_w-edge
		slot_h=clampf(available_slots/maxf(1,slot_rows),1,60)
		original_slots_height=slot_rows*slot_h
	else:
		if columns==2:
			rail_w=140.
			rail_x=w-rail_w-edge
		slot_h=clampf(available_slots / maxf(1, slot_rows), 29, 60)
		# Reuse former desktop rectangle. Contextual recruit shares rows.
		original_slots_height=slot_rows*slot_h
		if main_recruit:
			slot_rows+=1
			slot_h=original_slots_height/slot_rows
	var nav_step:=37 if not _touch_keys.is_empty() else 33
	_place(_rail, rail_x, panel_y, rail_w, original_slots_height + 38 + nav_count * nav_step)
	_page_caption.text = {"mine":"РАБОТЫ","build":"СТРОЙКА","vehicles":"ТЕХНИКА","vehicles_quick":"БЫСТРО","vehicles_heavy":"БОЛЬШИЕ"}[_tool_page]
	_place(_page_caption, 8, 8, rail_w - 16, 19)
	var nav_y := 29 + slot_rows * slot_h
	for category in ["mine", "build", "vehicles", "vehicles_quick", "vehicles_heavy"]:
		var nav: Button = _page_buttons[category]
		if nav.visible:
			_place(nav, 9, nav_y, rail_w - 18, nav_step-3)
			nav_y += nav_step
	_place(_foot, edge, h - 48 - head_h - edge - 4, bar_w, 48)
	_inspection.position.x = edge if h >= 700 else edge + 239
	_layout_inspection()
	if _touch_keys.is_empty():
		_place(_flight, edge, panel_y, 46, 215)
		_place(_defense_button, edge, panel_y + 220, 68, 27)
	else:
		_place(_flight,edge,panel_y,62,282)
		_place(_defense_button,edge,panel_y+287,83,36)
	_layout_priority_panel()
	for index in _flight_buttons.size():
		var y := 7 + index * 32 + (7 if index >= 4 else 0)
		if _touch_keys.is_empty():_place(_flight_buttons[index], 7, y, 32, 28)
		else:_place(_flight_buttons[index],7,7+index*44+(4 if index>=4 else 0),48,40)
		_flight_buttons[index].add_theme_font_size_override("font_size", 18)
		_flight_buttons[index].add_theme_color_override("font_color", Color("#d0ff9a") if index in [0,3] else Color("#fbf0d7"))
		_flight_buttons[index].add_theme_stylebox_override("normal", _box(Color("#173836"), Color("#598378"), 5))
	_layout_warning()
	_layout_rescue_notice()
	_layout_terrain_card()
	var index := 0
	if main_recruit:
		var recruit_w:=rail_w-18.
		_place(_main_recruit_button,9,29,recruit_w,slot_h-4)
		var recruit_glyph_size:=minf(minf(44.,slot_h-11),recruit_w-8)
		_place(_main_recruit_glyph,(recruit_w-recruit_glyph_size)/2.,(slot_h-3-recruit_glyph_size)/2.,recruit_glyph_size,recruit_glyph_size)
		index=columns if not _touch_keys.is_empty() else 1
	for spec in TOOLS:
		var id: String = spec[0]
		if not _tools[id][0].visible:
			continue
		var entry: Array = _tools[id]
		var button_w := (rail_w-9.*(columns+1))/columns
		var column := index%columns
		var row := floori(float(index)/columns)
		_place(entry[0], 9+column*(button_w+9), 29 + row * slot_h, button_w, slot_h - 4)
		entry[1].hide()
		entry[2].hide()
		var glyph_size := minf(minf(44.0, slot_h - 11),button_w-8)
		_place(entry[3], (button_w - glyph_size) / 2.0, (slot_h - 3 - glyph_size) / 2.0, glyph_size, glyph_size)
		_place(entry[4], 4, 1, 16, 15)
		index += 1
	layout_changed.emit(toolbar_right_edge())


func toolbar_right_edge() -> float:
	return _root.position.x+(_flight.position.x + _flight.size.x)*_root.scale.x


func set_resource_priority_inspection(active: bool, first: String, crystal_enabled: bool, ore_enabled: bool, split := false) -> void:
	_resource_priority_active = active
	_split_pickup_mode=split
	if not is_node_ready():
		return
	var state := [active, first, crystal_enabled, ore_enabled, split]
	if state == _resource_priority_state:
		return
	_resource_priority_state = state
	for kind in ["crystal", "ore"]:
		var preference: Button = _resource_priority_buttons["first_" + kind]
		var toggle: Button = _resource_priority_buttons["toggle_" + kind]
		var enabled := crystal_enabled if kind == "crystal" else ore_enabled
		preference.text = ("• " if first == kind else "") + ("Кристаллы" if kind == "crystal" else "Руда")
		preference.add_theme_color_override("font_color", MINT if first == kind else WHITE)
		toggle.text = "Вкл." if enabled else "Выкл."
		toggle.add_theme_color_override("font_color", MINT if enabled else DIM)
	_resource_priority_buttons["reset"].disabled = first == "map" and crystal_enabled and ore_enabled
	for id in ["first_crystal","toggle_crystal","first_ore","toggle_ore","reset"]:
		_resource_priority_buttons[id].visible=not split
	_split_jobs_button.text="⇄ Общий автосбор" if split else "⇄"
	_split_jobs_button.tooltip_text="Объединить обе строки на месте более высокого приоритета. Включение отдельных ресурсов сохранится." if split else "Разделить автосбор: кристаллы и руду можно независимо поставить выше или ниже других заданий."
	_layout_priority_panel()


func set_site_barrier_priority(active:bool,enabled:bool)->void:
	_barrier_priority_visible=active
	if not is_instance_valid(_barrier_priority_button):return
	_barrier_priority_button.visible=active
	_barrier_priority_button.set_pressed_no_signal(enabled)
	_barrier_priority_button.text="Ограды" if enabled else "Ограды ‖"
	_barrier_priority_button.tooltip_text="Автодоставка ограждений включена. Материалы понесут после установки." if enabled else "Доставка ограждений на паузе. Нажмите, чтобы возобновить стройку."
	_layout_priority_panel()

func keyboard_desk_open() -> bool:
	var owner := get_viewport().gui_get_focus_owner()
	return _jobs_open and owner!=null and _priority.is_ancestor_of(owner)

func toggle_keyboard_desk() -> void:
	if not _priority.is_visible_in_tree() or not _priority_has_order: return
	var opening := not keyboard_desk_open()
	_jobs_open = opening
	_layout_priority_panel()
	if opening: _job_rows[_display_jobs[0]][0].grab_focus()
	else: get_viewport().gui_release_focus()

func _layout_priority_panel() -> void:
	var show_jobs := _jobs_open and _priority_has_order
	_job_disclosure.text = ("▾" if show_jobs else "▸") + (" Задания" if _paused_job_names.is_empty() else " Задания %d/%d" % [_display_jobs.size()-_paused_job_names.size(),_display_jobs.size()])
	_job_disclosure.tooltip_text = "F6: открыть или закрыть список заданий." if _paused_job_names.is_empty() else "На паузе: " + ", ".join(_paused_job_names) + ". Начатые задания продолжаются."
	# A styled Button's minimum can exceed its requested size (notably the
	# header at small density). Lay out from actual minimums rather than
	# fixed overlapping rectangles.
	var header_h:=maxf(20.,ceilf(_job_disclosure.get_combined_minimum_size().y))
	if _barrier_priority_button.visible:header_h=maxf(header_h,ceilf(_barrier_priority_button.get_combined_minimum_size().y))
	_place(_job_disclosure,4,2,90,header_h)
	_place(_barrier_priority_button,96,2,61,header_h)
	var auto_top:=2.+header_h+2.
	var auto_h:=maxf(28.,ceilf(_auto_button.get_combined_minimum_size().y))
	_place(_auto_button,7,auto_top,126,auto_h)
	var offset:float=auto_top+auto_h+2. if _priority_show_auto else auto_top
	var row_h:=23.
	for id in _display_jobs:
		for button in _job_rows[id]:row_h=maxf(row_h,ceilf(button.get_combined_minimum_size().y))
	var row_step:=row_h+1.
	for id in _job_rows:
		var rank := _display_jobs.find(id)
		for j in 4:
			var button: Button = _job_rows[id][j]
			button.visible = show_jobs and rank>=0
			_place(button,[4,105,132,27][j],offset+row_step*rank,[21,25,25,76][j],row_h)
	if show_jobs and _desk_focus_order != _display_jobs:
		_desk_focus_order = _display_jobs.duplicate()
		var matrix: Array = [[_job_disclosure]]
		for id in _display_jobs:
			var r: Array = _job_rows[id]
			matrix.append([r[0],r[3],r[1],r[2]])
		matrix.append([_job_reset,_service_jobs_button])
		for y in matrix.size():
			for x in matrix[y].size():
				var b: Button = matrix[y][x]
				for spec in [["focus_neighbor_top",0,-1],["focus_neighbor_bottom",0,1],["focus_neighbor_left",-1,0],["focus_neighbor_right",1,0]]:
					var tx:int=x
					var ty:int=y
					var dest:Button=b
					while true:
						tx+=int(spec[1]);ty+=int(spec[2])
						if ty<0 or ty>=matrix.size() or tx<0 or (spec[1]!=0 and tx>=matrix[ty].size()):break
						var col := 0 if ty==matrix.size()-1 and spec[2]!=0 else mini(tx,matrix[ty].size()-1)
						var other:Button=matrix[ty][col]
						if not ((col==2 and ty==1) or (col==3 and ty==matrix.size()-2)):
							dest=other;break
					b.set(spec[0],b.get_path_to(dest))
	_job_reset.visible = show_jobs
	_service_jobs_button.visible=show_jobs
	_service_jobs_button.text="Службы −" if "repair" in _display_jobs else "Службы +"
	var rows_height:float=row_step*_display_jobs.size()
	var reset_h:=maxf(23.,maxf(ceilf(_job_reset.get_combined_minimum_size().y),ceilf(_service_jobs_button.get_combined_minimum_size().y)))
	_place(_job_reset,5,offset+rows_height,72,reset_h)
	_place(_service_jobs_button,81,offset+rows_height,75,reset_h)
	var base_height:float = offset + (rows_height+reset_h+3 if show_jobs else 2)
	var resource_height:float=26 if _split_pickup_mode else 53
	if _split_pickup_mode and is_instance_valid(_split_jobs_button):
		resource_height=maxf(resource_height,ceilf(_split_jobs_button.get_combined_minimum_size().y)+3.)
	var height:float = base_height + (resource_height if _resource_priority_active else 0)
	var edge := 12
	var first_y := _flight.position.y + _flight.size.y + ((45 if not _touch_keys.is_empty() else 35) if _defense_button.visible else 5)
	var room:bool = first_y + height < _foot.position.y
	# The inspector can rise above the footer when a damaged building is
	# selected. Respect its real bounds, including the expanded alarm desk.
	if room and _inspection.visible:
		room = not Rect2(Vector2(edge,first_y),Vector2(162,height)).intersects(Rect2(_inspection.position,_inspection.size).grow(4.))
	if room and _group_food_active() and _miner_dock.visible:
		room = not Rect2(Vector2(edge,first_y),Vector2(162,height)).intersects(Rect2(_miner_dock.position,_miner_dock.size).grow(4.))
	# A short viewport has no room above the mission caption at left. Dock
	# beside the existing command rail instead, clear of the footer/steering.
	var fallback_x:=maxf(edge+52.,_rail.position.x-174.)
	_place(_priority, edge if room else fallback_x, first_y if room else _rail.position.y, 162, height)
	_place(_resource_controls, 0, base_height - 2, 162, resource_height-3)
	if is_instance_valid(_split_jobs_button):
		_place(_split_jobs_button,6 if _split_pickup_mode else 128,0 if _split_pickup_mode else 25,149 if _split_pickup_mode else 27,23)
	_resource_controls.visible = _resource_priority_active
	_priority.visible = not _victory.visible and (_priority_show_auto or _priority_has_order or _resource_priority_active or _barrier_priority_visible)
	_layout_terrain_card()


func set_field_goal_available(active:bool) -> void:
	if _goal_focus.visible==active:return
	_goal_focus.visible=active
	_layout_field_goal()

func _layout_field_goal() -> void:
	var w:=_head.size.x
	var badge:=89. if _goal_focus.visible else 0.
	_place(_objective,16,85,w-32-badge,36)
	_place(_goal_focus,w-16-83,83,83,28)

func set_crystal_contact(active: bool) -> void:
	if _has_crystal_contact == active:
		return
	_has_crystal_contact = active
	if is_node_ready():
		_layout_warning()

func can_focus_crystal() -> bool:
	return is_instance_valid(_crystal_contact) and _crystal_contact.is_visible_in_tree()

func _wrap_status_tooltip(message: String) -> String:
	# The stock tooltip doesn't word-wrap. Briefings can span several sentences.
	var font := _status.get_theme_font("font", "TooltipLabel")
	var font_size := _status.get_theme_font_size("font_size", "TooltipLabel")
	var lines := PackedStringArray()
	for paragraph in message.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			var next := word if line.is_empty() else line + " " + word
			if not line.is_empty() and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > 420.0:
				lines.append(line)
				line = word
			else:
				line = next
		lines.append(line)
	return "\n".join(lines)


func set_crew_vitals_control(available: bool, enabled: bool) -> void:
	_crew_vitals_button.visible = available
	_crew_vitals_button.set_pressed_no_signal(enabled)
	_crew_vitals_button.text = ("Состояние ✓" if enabled else "Состояние") if not _touch_keys.is_empty() else ("Экипаж ✓ · U" if enabled else "Экипаж · U")

const THREAT_DISPATCH_LABELS:Dictionary={"crystal_loss":"Потери ЭК","monster":"Монстры","slug":"Слизни","drain":"Утечка","damage":"Повреждения","landslide":"Осыпь","trained":"Обучение","upgraded":"Улучшено"}
const THREAT_DISPATCH_CREATURES:Dictionary={"rock":"Каменный монстр","ice":"Ледяной монстр","lava":"Лавовый монстр"}

func set_rescue_notice(count: int, worker: int, opened: bool, found_count:=0, found_worker:=-1, kind:="evacuation", by_water:=false, threats:Dictionary={}) -> void:
	var total:int=count+found_count
	var categories:int=int(count>0)+int(found_count>0)
	for threat in threats.values():
		total+=int(threat.count)
		categories+=1
	var multiple:=categories>1
	_rescue_notice_focus.text="К месту ↗"
	var threatened:=threats.has("monster") or threats.has("slug") or threats.has("drain") or threats.has("damage") or threats.has("landslide") or threats.has("crystal_loss")
	_rescue_notice_badge.visible = total > 0
	_rescue_notice_panel.visible = total > 0 and opened and _foot.visible
	_rescue_notice_next.visible=multiple
	if multiple:_rescue_notice_badge.text="?  Связь · %d"%total
	elif found_count>0:_rescue_notice_badge.text="?  Найдено · %d"%found_count
	elif count>0:_rescue_notice_badge.text="?  Эвакуация · %d"%count
	elif not threats.is_empty():_rescue_notice_badge.text="%s  %s · %d"%["!" if threatened else "✓",THREAT_DISPATCH_LABELS.get(threats.keys()[0],"Связь"),total]
	_rescue_notice_badge.tooltip_text="Непрочитанные сообщения с места работ и об угрозах."
	_rescue_notice_badge.add_theme_color_override("font_color",Color("#ffd088") if threatened else (MINT if count==0 and (found_count>0 or not threats.is_empty()) else Color("#addeff")))
	if kind=="found" and found_count>0:
		_rescue_notice_detail.text=("Шахтёр %d доставлен катером к докам." if by_water else "Найден шахтёр %d, он присоединился к команде.")%(found_worker+1)
		_rescue_notice_detail.tooltip_text="Найдено шахтёров в непрочитанном сообщении: %d"%found_count
		_rescue_notice_focus.tooltip_text="Перевести камеру к месту последнего спасения."
	elif kind=="evacuation" and count>0:
		_rescue_notice_detail.text = "Шахтёр %d в безопасности, на корабле." % (worker+1)
		_rescue_notice_detail.tooltip_text = "Эвакуаций в непрочитанном сообщении: %d" % count
		_rescue_notice_focus.tooltip_text="Перевести камеру к месту последней эвакуации."
	elif threats.has(kind):
		var event:Dictionary=threats[kind]
		match kind:
			"monster":_rescue_notice_detail.text="%s вышел из укрытия."%THREAT_DISPATCH_CREATURES.get(event.creature,"Монстр")
			"slug":_rescue_notice_detail.text="Слизень выбрался из лаза и угрожает базе."
			"drain":_rescue_notice_detail.text="Слизень отнял энергию у здания."
			"damage","trained","upgraded","landslide","crystal_loss":_rescue_notice_detail.text=event.detail
		_rescue_notice_detail.tooltip_text="Событий этого типа: %d"%event.count
		if kind=="upgraded" and event.detail.contains("\n"):
			_rescue_notice_detail.tooltip_text+="\n"+_wrap_status_tooltip(event.detail)+"\nДля заказа ещё нужны ресурсы, свободное место и, при необходимости, экипаж."
		_rescue_notice_focus.tooltip_text="Перевести камеру к месту последнего события."
		if event.get("place_count",0)>1:
			var index_label:="%d/%d"%[event.place_number,event.place_count]
			_rescue_notice_focus.text=("Место "+index_label) if event.place_count<10 else (index_label+" ↗")
			_rescue_notice_focus.tooltip_text="Перейти к месту события. Повторное нажатие покажет другое место."
			_rescue_notice_detail.tooltip_text+="\nМесто "+index_label+"; здесь показано последнее сообщение из этой точки."
	# Only the opened radio can grow to read the real unlock list. Existing
	# one/two-line messages keep their exact previous compact dimensions.
	var detail_h:=39.
	if kind=="upgraded" and threats.has(kind) and str(threats[kind].detail).contains("\n"):
		detail_h=maxf(39.,float(_rescue_notice_detail.get_line_count()*_rescue_notice_detail.get_line_height())+4.)
	_place(_rescue_notice_detail,14,27,272,detail_h)
	var buttons_y:=detail_h+33.
	_notice_panel_height=buttons_y+36.
	if multiple:
		_place(_rescue_notice_focus,14,buttons_y,82,25)
		_place(_rescue_notice_next,101,buttons_y,86,25)
		_place(_rescue_notice_close,192,buttons_y,94,25)
	else:
		_place(_rescue_notice_focus,14,buttons_y,117,25)
		_place(_rescue_notice_close,166,buttons_y,120,25)
	_layout_rescue_notice()

func _layout_rescue_notice() -> void:
	var badge_width := 128 if _rescue_notice_badge.visible else 0
	_place(_hint,16,24,_foot.size.x-32-badge_width,19)
	_place(_rescue_notice_badge,_foot.size.x-16-badge_width,25,128,20)
	# Keep the dispatch clear of the lower-left selection panel.
	_place(_rescue_notice_panel,maxf(12.0,_rail.position.x-310.0),maxf(12.0,_foot.position.y-_notice_panel_height-4.),300,_notice_panel_height)
	_layout_terrain_card()

func set_landslide_impact_count(count: int) -> void:
	if _landslide_impact_count == count:
		return
	_landslide_impact_count = count
	if is_node_ready():
		_layout_warning()

func can_use_landslide_impact() -> bool:
	return _landslide_impact.is_visible_in_tree()

func set_radar_discovery_pending(value:bool)->void:
	if _radar_unread==value:return
	_radar_unread=value
	_radar_key.tooltip_text="Радар (M): открыта новая галерея" if value else "Радар"
	_radar_key.queue_redraw()

func _draw_radar_unread()->void:
	if not _radar_unread:return
	var center:=Vector2(_radar_key.size.x-6.,6.)
	_radar_key.draw_circle(center,3.8,Color("#10231a"))
	_radar_key.draw_circle(center,2.6,CRYSTAL_GREEN)

func _layout_warning() -> void:
	var active_hazard := _rockfall_warning.visible or (_erosion_warning.visible and not _rubble_count_only)
	var show_impact := _landslide_impact_count > 0 and not active_hazard
	_landslide_impact.visible = show_impact
	_landslide_dismiss.visible = show_impact
	if show_impact:
		_landslide_impact.text = "Осыпь: %d  ·  К месту" % _landslide_impact_count
	# Generic rubble info uses the same slot; actionable hazards still override it.
	_crystal_contact.visible = _has_crystal_contact and not active_hazard and not show_impact
	_erosion_warning.self_modulate.a = 0.0 if show_impact or _crystal_contact.visible else 1.0
	var badge_width := (226 if _erosion_warning.text.contains(" · ") or _erosion_warning.text.begins_with("▲") else 162) if _erosion_warning.visible else 0
	if _rockfall_warning.visible or show_impact:
		badge_width = 166
	elif _crystal_contact.visible:
		badge_width = 102
	_place(_crystal_contact, _foot.size.x - 16 - badge_width, 2, badge_width, 24)
	_place(_status, 16, 4, _foot.size.x - 32 - badge_width - (3 if badge_width>0 else 0), 20)
	_place(_rockfall_warning, _foot.size.x - 16 - badge_width, 2, badge_width, 24)
	_place(_landslide_impact, _foot.size.x - 16 - badge_width, 2, maxi(1,badge_width - 30), 24)
	_place(_landslide_dismiss, _foot.size.x - 42, 2, 26, 24)
	_place(_erosion_warning, _foot.size.x - 16 - badge_width, 4, badge_width, 20)


func _mode_available(mode: String) -> bool:
	match mode:
		"tool_store":return _field_store_enabled
		"vehicle_empty_digger":return _empty_scout_enabled and _empty_digger_enabled
		"vehicle_empty_scout", "vehicle_empty_tunnel", "vehicle_empty_dozer", "vehicle_empty_grinder","vehicle_empty_chrome","vehicle_empty_large_cutter","vehicle_empty_small_cutter":return _empty_scout_enabled and not _light_fleet_only
		"vehicle_empty_truck":return _empty_scout_enabled and _has_piles
		"mining_laser":
			return _allowed_modes.is_empty() or _allowed_modes.has(mode)
		"vehicle_grinder":
			return not _classic_power
		"vehicle_chrome_crusher", "vehicle_small_laser_cutter", "vehicle_large_laser_cutter":
			return not _classic_power
		"crusher_beam":
			return _crusher_active
		"energy_fence":
			return _fence_enabled
		"sonic_repellent":
			return _slug_repellent_allowed
		"vehicle_truck":
			return _has_piles and not _classic_power
		"docks", "vehicle_rider", "vehicle_empty_rider", "vehicle_cargo_carrier", "vehicle_empty_carrier":
			return _has_water and not _classic_power
		"collect":
			return _has_piles
		"dynamite":
			return not _classic_power and _dynamite_allowed
		_:
			return true


func _mode_selectable(mode: String) -> bool:
	return _mode_available(mode) and (_allowed_modes.is_empty() or _allowed_modes.has(mode))


func _grinder_delivery_hint()->String:
	return "Супертелепорт, станция воздуха II и обученный водитель. Три кристалла, без руды."

func _heavy_delivery_hint()->String:
	return "Запитанный супертелепорт II, телеплощадка, станция воздуха II, электростанция, склад и водитель."

func _hover_dependency(id:String)->void:
	_dependency_hover=id
	_refresh_dependency_hover()

func _leave_dependency(id:String)->void:
	if _dependency_hover==id:_dependency_hover=""
	if _tools.has(id):_tools[id][0].set_dependencies([], {})

func _refresh_dependency_hover()->void:
	if _dependency_hover.is_empty() or not (_dependency_sim is Object) or not _dependency_sim.has_method("tool_dependencies"):return
	var button:DependencyButton=_tools[_dependency_hover][0]
	if button.disabled or not button.is_visible_in_tree():return
	var rows:Array=_dependency_sim.tool_dependencies(_dependency_hover)
	var notice:String=_dependency_sim.ice_reserve_order_warning(_dependency_hover) if _dependency_sim.has_method("ice_reserve_order_warning") else ""
	if rows==button.dependency_rows and notice==button.reserve_notice and button.tooltip_text.begins_with(button.base_tip):return
	for row in rows:
		if _dependency_icons.has(row.kind):continue
		_dependency_icons[row.kind]=_tools[row.kind][3].texture if _tools.has(row.kind) else _pictogram(row.kind)
	button.set_dependencies(rows,_dependency_icons,notice)

func _bulk_cost_crystals(id:String)->int:
	if _bulk_price<=0:return 0
	if id=="super_teleport" and _bulk_super:return 2
	return 3 if id=="upgrade_station" or (id=="ore_refinery" and _bulk_refinery) else 0

func _bulk_hint(crystals:int)->String:
	return "20 руды или 4 строительных блока, а также %d кристалла." % crystals

func _refresh_tools() -> void:
	for spec in TOOLS:
		var id: String = spec[0]
		var entry: Array = _tools[id]
		var button: Button = entry[0]
		var cost: Label = entry[2]
		cost.text = str(CLASSIC_COSTS.get(id, spec[2])) if _classic_power else spec[2]
		var hint: String = CLASSIC_HINTS.get(id, spec[3]) if _classic_power else spec[3]
		var crystal_cost:=_bulk_cost_crystals(id)
		if crystal_cost:
			if _bulk_price==2:cost.text="4 блока + %d кр." % crystal_cost
			hint=_bulk_hint(crystal_cost)+" "+hint
		elif id=="vehicle_grinder" and _classic_grinder_delivery:
			cost.text="3 кр."
			hint=_grinder_delivery_hint()
		elif _classic_grinder_delivery and id in ["vehicle_chrome_crusher","vehicle_large_laser_cutter"]:
			hint=_heavy_delivery_hint()
		button.tooltip_text = "%s • %s\n%s" % [spec[1], cost.text, hint]
		button.visible = _mode_available(id)
		button.disabled = not _mode_selectable(id)
		button.self_modulate = Color("#718088") if button.disabled else Color.WHITE
		entry[3].modulate = Color("#66747e") if button.disabled else Color.WHITE
		entry[4].modulate = Color("#718088") if button.disabled else Color.WHITE
		if button.disabled:
			button.tooltip_text = "%s — недоступно в этой миссии" % spec[1]
		if button is DependencyButton:
			button.base_tip=button.tooltip_text
			button.set_dependencies([], {})
	if not _mode_selectable(_mode):
		_mode = ""
		for spec in TOOLS:
			if _mode_selectable(spec[0]):
				_mode = spec[0]
				_tool_page = _tool_page_for_mode(_mode)
				mode_selected.emit(_mode)
				break
		if _mode.is_empty():
			_tool_hint_text = "Нет доступных команд."
			_refresh_hint()
	_refresh_drill_helper_tooltip()
	_update_selection()


func set_drill_helper_hint(active: bool) -> void:
	if _drill_helper_hint == active:
		return
	_drill_helper_hint = active
	if is_node_ready():
		_refresh_drill_helper_tooltip()
		_update_selection()


func _dig_click_hint() -> String:
	match _dig_desk_mask:
		1: return "ЛКМ по завалу: расчистить. Стены в очередь."
		8: return "ЛКМ по стене: бурить. Завалы в очередь."
		9: return "ЛКМ: в очередь. Бурение и расчистка на паузе."
	return "Бурение / расчистка · ЛКМ: стена / завал."

func _refresh_drill_helper_tooltip() -> void:
	var tool: Button = _tools["dig"][0]
	if not tool.disabled:
		tool.tooltip_text = "Бурение и расчистка • Бесплатно\n" + _dig_click_hint()
		if _drill_helper_hint and not (_dig_desk_mask & 1):
			tool.tooltip_text += "\nShift+ЛКМ по отмеченной стене: назначить помощника с другой стороны."


func _update_selection(previous: String = "") -> void:
	for spec in TOOLS:
		# Normal changes only affect the old and new buttons. A mission,
		# theme/hint or permission refresh still rebuilds all tool states.
		if not previous.is_empty() and spec[0]!=previous and spec[0]!=_mode:continue
		var selected: bool = spec[0] == _mode
		var entry: Array = _tools[spec[0]]
		var button: Button = entry[0]
		var title: Label = entry[1]
		button.add_theme_stylebox_override("normal", _button_face(selected, false))
		button.queue_redraw()
		title.add_theme_color_override("font_color", AMBER if selected else WHITE)
		if not button.disabled:
			entry[3].modulate = Color("#ffffbf") if selected else Color.WHITE
		if selected:
			var hint: String = CLASSIC_HINTS.get(_mode, spec[3]) if _classic_power else spec[3]
			var crystal_cost:=_bulk_cost_crystals(_mode)
			if crystal_cost:hint=_bulk_hint(crystal_cost)+" "+hint
			elif _mode=="vehicle_grinder" and _classic_grinder_delivery:hint=_grinder_delivery_hint()
			elif _classic_grinder_delivery and _mode in ["vehicle_chrome_crusher","vehicle_large_laser_cutter"]:hint=_heavy_delivery_hint()
			_tool_hint_text = _dig_click_hint() if _mode=="dig" else "%s  ·  %s  ·  %s" % [spec[1], entry[2].text, hint]
			_refresh_hint()

func set_construction_hint(reason: String, allowed := false) -> void:
	if _preview_reason == reason and _preview_allowed == allowed:
		return
	_preview_reason = reason
	_preview_allowed = allowed
	_refresh_hint()

func _refresh_hint() -> void:
	if not is_instance_valid(_hint):
		return
	var caption:=_tool_hint_text if _preview_reason.is_empty() else _preview_reason
	_hint.text = TouchHelp.present(caption) if not _touch_keys.is_empty() else caption
	_hint.add_theme_color_override("font_color",Color("#7db978") if _preview_reason.is_empty() or _preview_allowed else AMBER)


func _cell_revealed(sim, cell: Variant) -> bool:
	if not (cell is Vector2i):
		return false
	if sim.get("fog_enabled") != true:
		return true
	var revealed: Variant = sim.get("revealed")
	return (revealed is Dictionary or revealed is Array) and revealed.has(cell)


func _revealed_cell_count(sim, property: String, positive_only := false) -> int:
	var tiles: Variant = sim.get(property)
	if not (tiles is Dictionary):
		return 0
	var count := 0
	for cell in tiles:
		if _cell_revealed(sim, cell) and (not positive_only or float(tiles[cell]) > 0):
			count += 1
	return count


func _visible_collapses(sim) -> int:
	var count := 0
	var sources: Variant = sim.get("collapse_sources")
	if sources is Dictionary:
		for cell in sources:
			if sources[cell].warning and _cell_revealed(sim, cell):
				count += 1
	return count

func _revealed_lava_monsters(sim, monsters: Variant) -> int:
	if not (monsters is Array):
		return 0
	var fog: bool = sim.get("fog_enabled") == true
	var revealed: Variant = sim.get("revealed")
	var count := 0
	for monster in monsters:
		if not (monster is Dictionary) or monster.get("kind") != "lava" or monster.get("state") not in ["warning", "roaming"]:
			continue
		if fog and (not (revealed is Dictionary or revealed is Array) or not revealed.has(monster.get("cell"))):
			continue
		count += 1
	return count


# Small luminance changes on the existing O₂ text, never a full on/off flash.
# Simulation ticks freeze on pause and survive a cold Continue.
func _tint_critical_oxygen(phase:int)->void:
	if _critical_oxygen_phase==phase:return
	_critical_oxygen_phase=phase
	_oxygen.add_theme_color_override("font_color",ALERT.lerp(WHITE,0.035*float(mini(phase,6-phase))))

func render(sim) -> void:
	if not is_node_ready():
		return
	_dependency_sim=sim
	var shield_mode: bool = sim.get("shield_enabled") == true and sim is Object and sim.has_method("active_worker_count")
	var crew_total: int = sim.active_worker_count() if sim is Object and sim.has_method("active_worker_count") else sim.workers.size()
	var busy := 0
	for worker in sim.workers:
		if worker.get("state", "idle") not in ["idle","evacuated"]:
			busy += 1
	var delivered: Variant = sim.get("delivered_crystals")
	if delivered == null:
		delivered = sim.crystals
	var raw_air: Variant = sim.get("oxygen_remaining")
	var air := -1 if raw_air == null or float(raw_air) < 0.0 else ceili(float(raw_air))
	var buildings: Variant = sim.get("structures")
	var stable_air: bool = air >= 0 and buildings is Dictionary and buildings.values().any(
			func(b): return b.get("kind") == "support_station" and b.get("powered", false))
	var raw_capacity: Variant = sim.get("oxygen_capacity")
	var capacity := float(raw_capacity) if raw_capacity is float or raw_capacity is int else 0.0
	var recovery: bool = air >= 0 and capacity > 0.0 and sim is Object and sim.has_method("oxygen_rate")
	var signed_air_rate := float(sim.oxygen_rate()) if sim is Object and sim.has_method("oxygen_rate") else (0.0 if stable_air else -1.0)
	var rate_tenths := roundi(signed_air_rate * 10.0) if recovery else 0
	var air_cap := ceili(capacity) if recovery else 0
	var failed: bool = sim.get("failed") == true
	var low_air: bool = air > 0 and air <= 30 and signed_air_rate < 0.0 and not sim.finished and not failed
	var critical_percent:=-1
	var critical_phase:=0
	if recovery and float(raw_air)>0.0 and float(raw_air)<=capacity*.1+0.000001 and not sim.finished and not failed:
		critical_percent=clampi(ceili(float(raw_air)*100.0/capacity-0.000001),1,10)
		critical_phase=floori(float(maxi(0,int(sim.get("elapsed_ticks"))))/10.0)%6

	var rescued := int(sim.get("rescued")) if sim.get("rescued") != null else 0
	var classic_power: bool = sim.get("classic_power") == true
	var classic_grinder:bool=sim is Object and sim.has_method("classic_grinder_delivery") and sim.classic_grinder_delivery()
	var raw_modes: Variant = sim.get("allowed_modes")
	var allowed_modes: Array = raw_modes.duplicate() if raw_modes is Array else []
	var dynamite_allowed: bool = not (allowed_modes is Array) or allowed_modes.is_empty() or allowed_modes.has("dynamite")
	var has_piles: bool = sim.get("collect_piles") == true
	var auto_collect: Variant = sim.get("auto_collect")
	var raw_order: Variant = sim.get("job_order")
	var order: Array = raw_order.duplicate() if raw_order is Array else []
	var has_water: bool = sim.cells.find_key("water") != null
	var water_rescue_goal := int(sim.water_rescue_goal)
	var water_rescued := int(sim.water_rescued)
	var raw_rescue_goal: Variant = sim.get("rescue_goal")
	var rescue_goal := int(raw_rescue_goal) if raw_rescue_goal != null else 0
	var erosion_count := _revealed_cell_count(sim, "erosion_cracks")
	var collapse_count := _visible_collapses(sim)
	var rubble_count := _revealed_cell_count(sim, "rubble_depth")
	var drain_count := _revealed_cell_count(sim, "slug_drains", true)
	var hq: Variant = sim.get("hq_cell")
	var hq_revealed: bool = hq is Vector2i and sim.cells.has(hq) and _cell_revealed(sim, hq)
	var recovered_hq: bool = hq_revealed and sim.get("recovered_hq") == true
	var hq_journey: bool = hq is Vector2i and sim.cells.has(hq) and sim.goal==0
	var raw_monster_goal: Variant = sim.get("monster_goal")
	var monster_goal := int(raw_monster_goal) if raw_monster_goal != null else 0
	# Discover-only targets finish at the found person's shelter, before
	# anyone needs to walk to HQ. Use objective facts from this save, not
	# the mission title, and do not conflate an actual ferry landing or
	# another required task with the discovery itself.
	var dry_discovery_only: bool = (
		rescue_goal > 0 and sim.goal==0 and water_rescue_goal==0 and water_rescued==0
		and not hq_journey and not sim.cells.has(sim.get("recover_cell")) and not sim.cells.has(sim.get("move_goal_cell"))
		and sim.get("require_building") in [null,""] and sim.get("require_vehicle")!=true
		and sim.get("require_road")!=true and sim.get("require_blast")!=true and sim.get("require_landslide_clear")!=true
		and sim.get("truck_delivery_goal") in [null,0] and monster_goal==0
		and (sim.get("required_tools")==null or sim.get("required_tools").is_empty())
	)
	var raw_repelled: Variant = sim.get("monsters_repelled")
	var repelled := int(raw_repelled) if raw_repelled != null else 0
	var monsters: Variant = sim.get("monsters")
	var lava_monsters := _revealed_lava_monsters(sim, monsters)
	var dens: Variant = sim.get("monster_dens")
	var stock_ambushes: Variant = sim.get("stock_lava_ambushes")
	var monster_mission: bool = monster_goal > 0 or (monsters is Array and not monsters.is_empty()) or ((dens is Array or dens is Dictionary) and not dens.is_empty()) or (stock_ambushes is Array and not stock_ambushes.is_empty())
	# A briefed but unopened chamber must allow preparation, without
	# creating actors, contacts or a discovery marker through the fog.
	var policy:Variant=sim.get("resource_priority")
	var can_prepare_fence:bool=policy is Dictionary and policy.has("basics_rock_chamber")
	var fence_enabled: bool = (monster_mission or can_prepare_fence) and (not (allowed_modes is Array) or allowed_modes.is_empty() or allowed_modes.has("energy_fence"))
	var stock_slugs: Variant = sim.get("stock_slug")
	var population_slugs: Variant = sim.get("population_slug")
	var slug_possible: bool = (stock_slugs is Dictionary and not stock_slugs.is_empty()) or (population_slugs is Dictionary and not population_slugs.is_empty()) or (monsters is Array and monsters.any(func(m): return m.kind == "slug"))
	var stock_goal: bool = sim.get("stored_crystal_goal") == true
	var crystal_progress: int = sim.crystals if stock_goal else delivered
	var disabled_jobs := int(sim.resource_priority.get("paused_jobs",0)) if sim.get("resource_priority") is Dictionary else 0
	var mixed:bool=sim.resource_priority.get("legacy_mixed_orders",false) if sim.get("resource_priority") is Dictionary else false
	var crystal_enabled:bool=sim.resource_priority.get("crystal_enabled",true) if sim.get("resource_priority") is Dictionary else true
	var ore_enabled:bool=sim.resource_priority.get("ore_enabled",true) if sim.get("resource_priority") is Dictionary else true
	var bulk_refinery:bool=sim.get("resource_priority") is Dictionary and sim.resource_priority.get("field_stud_refinery",false)
	var bulk_super:bool=sim.get("resource_priority") is Dictionary and sim.resource_priority.get("field_stud_super",false)
	var workshop_price:=0
	if sim.get("resource_priority") is Dictionary and sim.resource_priority.get("field_stud_workshop",false):workshop_price=2 if sim.ore<20 else 1
	var field_store:bool=sim is Object and sim.has_method("field_stores_enabled") and sim.field_stores_enabled()
	var light_only:bool=sim.light_fleet_only()
	var empty_digger:bool=sim.offers_empty_land_vehicle("small_digger")
	var state := [empty_digger,light_only,field_store,bulk_super,bulk_refinery,workshop_price,mixed,disabled_jobs,crystal_enabled,ore_enabled, sim.crystals, delivered, stock_goal, sim.goal, sim.ore, busy, crew_total, shield_mode, sim.queued.size(), sim.finished, sim.message, air, stable_air, recovery, low_air, critical_percent, rate_tenths, air_cap, failed, rescued, rescue_goal, dry_discovery_only, classic_power, dynamite_allowed, has_piles, auto_collect, order, has_water, water_rescued, water_rescue_goal, erosion_count, monster_mission, fence_enabled, slug_possible, monster_goal, repelled, allowed_modes, lava_monsters, drain_count, hq_revealed, recovered_hq, collapse_count, rubble_count, classic_grinder]
	if state == _last_state:
		if critical_percent>=0:_tint_critical_oxygen(critical_phase)
		return
	_last_state = state
	_critical_oxygen_phase=-1
	if _dig_desk_mask != (disabled_jobs & 9):
		_dig_desk_mask = disabled_jobs & 9
		_refresh_drill_helper_tooltip()
		if _mode=="dig":
			_tool_hint_text = _dig_click_hint()
			_refresh_hint()
	_rockfall_warning.visible = collapse_count > 0 and not sim.finished and not failed
	_rockfall_warning.text = "▲ Обвал: %d  ·  К месту" % collapse_count
	_rubble_count_only = rubble_count>0 and erosion_count==0 and drain_count==0 and lava_monsters==0
	_erosion_warning.visible = not _rockfall_warning.visible and (erosion_count > 0 or lava_monsters > 0 or drain_count > 0 or rubble_count > 0)
	if drain_count > 0:
		_erosion_warning.text = "ϟ Сбой сети: %d" % drain_count
		if erosion_count > 0 or lava_monsters > 0:
			_erosion_warning.text += " · Опасности: %d" % (erosion_count + lava_monsters)
	elif lava_monsters > 0:
		_erosion_warning.text = "▲ Лавовые: %d · Трещины: %d" % [lava_monsters, erosion_count] if erosion_count > 0 else "▲ Лавовый монстр: %d" % lava_monsters
	elif erosion_count > 0:
		_erosion_warning.text = "⚠  Трещины: %d" % erosion_count
	else:
		_erosion_warning.text = "Щебень: %d" % rubble_count
	_erosion_warning.add_theme_color_override("font_color", Color("#ddbcff") if drain_count > 0 else Color("#ff9a59") if lava_monsters else AMBER)
	_layout_warning()
	var empty_allowed:bool=sim.get("vehicle_parking")==true and not classic_power
	var tools_changed := _empty_digger_enabled!=empty_digger or _light_fleet_only!=light_only or _field_store_enabled!=field_store or _bulk_super!=bulk_super or _bulk_refinery!=bulk_refinery or _bulk_price!=workshop_price or _empty_scout_enabled!=empty_allowed or _classic_grinder_delivery!=classic_grinder or _classic_power != classic_power or _dynamite_allowed != dynamite_allowed or _has_piles != has_piles or _has_water != has_water or _fence_enabled != fence_enabled or _slug_repellent_allowed != slug_possible or _allowed_modes != allowed_modes
	if tools_changed:
		_empty_digger_enabled=empty_digger
		_light_fleet_only=light_only
		_field_store_enabled=field_store
		_bulk_super=bulk_super
		_bulk_refinery=bulk_refinery
		_bulk_price=workshop_price
		_empty_scout_enabled=empty_allowed
		_classic_power = classic_power
		_classic_grinder_delivery=classic_grinder
		_dynamite_allowed = dynamite_allowed
		_has_piles = has_piles
		_has_water = has_water
		_fence_enabled = fence_enabled
		_slug_repellent_allowed = slug_possible
		_allowed_modes = allowed_modes
		_refresh_tools()
	if tools_changed or _has_air_limit != (air >= 0) or _has_rescue_goal != (rescue_goal > 0):
		_has_air_limit = air >= 0
		_has_rescue_goal = rescue_goal > 0
		_layout()
	_refresh_dependency_hover()
	_oxygen.visible = _has_air_limit
	if _has_air_limit:
		var reserve := "%02d:%02d" % [floori(air / 60.0), air % 60]
		_oxygen.mouse_filter = Control.MOUSE_FILTER_PASS if recovery else Control.MOUSE_FILTER_IGNORE
		_oxygen.add_theme_font_size_override("font_size", 11 if low_air else 13 if recovery else 16)
		if recovery:
			var trend := "↑" if rate_tenths > 0 else "↓" if rate_tenths < 0 else "•"
			var cap := "%02d:%02d" % [floori(air_cap / 60.0), air_cap % 60]
			var signed_rate := ("+" if rate_tenths > 0 else "") + ("%.1f" % (rate_tenths / 10.0))
			_oxygen.text = "Воздух %s %s" % [reserve, trend]
			_oxygen.tooltip_text = "Запас %s из %s. Изменение: %s с за игровую секунду." % [reserve, cap, signed_rate]
			_oxygen.add_theme_color_override("font_color", MINT if rate_tenths >= 0 or air > 30 else ALERT if air <= 15 else AMBER)
		else:
			_oxygen.text = "Воздух ✓" if stable_air else "Воздух  " + reserve
			_oxygen.tooltip_text = ("Станция работает. Запас не расходуется: " if stable_air else "Оставшийся запас: ") + reserve
			_oxygen.add_theme_color_override("font_color", MINT if stable_air or air > 30 else ALERT if air <= 15 else AMBER)
		if low_air:
			# Keep the countdown in its own existing slot. Do not steal the
			# rockfall/erosion status strip or emit any repeated cue.
			_oxygen.text = "Мало воздуха %s" % reserve
			_oxygen.add_theme_color_override("font_color", ALERT if air <= 15 else AMBER)
		if critical_percent>=0:
			var direction:="↑" if signed_air_rate>0 else "↓" if signed_air_rate<0 else "="
			_oxygen.add_theme_font_size_override("font_size",11)
			_oxygen.text = "O₂! %d%% · %s %s" % [critical_percent,reserve,direction]
			_oxygen.tooltip_text = "Критический запас воздуха: %d%%. " % critical_percent + _oxygen.tooltip_text
			_tint_critical_oxygen(critical_phase)
	_resources.text = "%d" % sim.crystals
	_ore_readout.text = "%d" % sim.ore
	_delivery_readout.text = (("Запас" if stock_goal else "Доставлено") + " %d/%d") % [crystal_progress, sim.goal] if sim.goal > 0 else ""
	_operations.text = "В работе %d/%d  ·  Очередь %d" % [mini(busy, crew_total), crew_total, sim.queued.size()]
	if water_rescue_goal > 0:
		_operations.text += "  ·  Катером %d/%d" % [water_rescued, water_rescue_goal]
	elif _has_rescue_goal:
		_operations.text += ("  ·  Найдено %d/%d" if dry_discovery_only else "  ·  Спасено %d/%d") % [rescued, rescue_goal]
	if monster_mission:
		_operations.text += ("  ·  Отогнано %d/%d" % [repelled, monster_goal]) if monster_goal > 0 else ("  ·  Отогнано %d" % repelled)
	if hq_revealed:
		_operations.text += ("  ·  Разведчик у штаба" if hq_journey else "  ·  Штаб восстановлен") if recovered_hq else "  ·  Штаб обнаружен"
	_progress.visible = sim.goal > 0
	_progress.max_value = maxi(1, sim.goal)
	_progress.value = crystal_progress
	var status_message := str(sim.message) if not str(sim.message).is_empty() else "Командный терминал готов."
	var is_field_intro := not _field_intro.is_empty() and status_message == _field_briefing
	var display_status := _field_intro if is_field_intro else status_message
	if not _touch_keys.is_empty():display_status=_status.text if _last_status_value==status_message else TouchHelp.present(display_status)
	if _status.text != display_status or _last_status_value != status_message:
		_status.text = display_status
		_last_status_value = status_message
		_status.tooltip_text = _wrap_status_tooltip(TouchHelp.present(status_message) if not _touch_keys.is_empty() else status_message)
	var ended: bool = sim.finished or failed
	_victory.visible = ended and not _win_report_deferred and not is_instance_valid(_homecoming)
	if ended:set_terrain_card({})
	_refresh_defense()
	_refresh_inspection()
	_refresh_miner()
	_foot.visible = not ended
	if ended:
		_rescue_notice_panel.hide()
		_crew_vitals_button.hide()
	_rail.visible = not ended
	var show_auto: bool = has_piles and auto_collect is bool
	_priority_show_auto = show_auto
	_priority_has_order = not order.is_empty()
	_paused_job_names.clear()
	var enabled_jobs:Dictionary={"dig":(disabled_jobs&1)==0,"clear":(disabled_jobs&8)==0,"build":(disabled_jobs&2)==0,"haul":(disabled_jobs&4)==0,"crystal":crystal_enabled,"ore":ore_enabled,"repair":(disabled_jobs&16)==0,"brace":(disabled_jobs&32)==0,"driver":(disabled_jobs&64)==0,"recharge":(disabled_jobs&128)==0}
	var titles:Dictionary={"dig":"Бурение","clear":"Расчистка","build":"Стройка","haul":"Автосбор","crystal":"Кристаллы","ore":"Руда","repair":"Ремонт","brace":"Укрепл.","driver":"Посадка","recharge":"Зарядка"}
	for id in order:
		if not enabled_jobs.get(id,false):_paused_job_names.append(str(titles.get(id,id)).to_lower())
	_display_jobs = order
	_auto_button.visible = show_auto
	for id in _job_rows:
		var rank := order.find(id)
		var enabled:bool=enabled_jobs.get(id,false)
		var row: Array = _job_rows[id]
		row[0].text = "✓" if enabled else "×"
		row[3].text = ("%d " % (rank+1))+ str(titles.get(id,id))
		row[3].tooltip_text = "Старый порядок: бурение и расчистка идут по очереди команд. Смените порядок стрелками, чтобы разделить приоритеты." if mixed and id in ["dig","clear"] else "Назначить самым высоким приоритетом: "+str({"repair":"ремонт зданий","brace":"укрепление стен","driver":"назначение экипажа пустого транспорта","recharge":"автоматическая отправка разряженных кристаллов на известную жилу"}.get(id,titles.get(id,id)))
		row[3].add_theme_color_override("font_color",WHITE if enabled else DIM)
		row[0].add_theme_color_override("font_color",MINT if enabled else DIM)
		row[1].disabled = rank<=0
		row[2].disabled = rank>=order.size()-1
	if show_auto:
		_auto_button.text = "Автосбор: вкл." if auto_collect else "Автосбор: выкл."
		_auto_button.tooltip_text = "Шахтёры подбирают и неотмеченные ресурсы. Нажми, чтобы выключить." if auto_collect else "Шахтёры подбирают только отмеченные ресурсы. Нажми, чтобы включить."
		_auto_button.add_theme_color_override("font_color", MINT if auto_collect else DIM)
	_layout_priority_panel()
	if ended:
		var accent := ALERT if failed else MINT
		_victory.add_theme_stylebox_override("panel", _box(INK, accent, 8))
		_report_badge.add_theme_color_override("font_color", accent)
		_report_badge.text = "ЭКСПЕДИЦИЯ   /   ОТЧЁТ"
		_report_heading.add_theme_font_size_override("font_size", 23)
		_report_heading.text = "Миссия провалена" if failed else "Задача выполнена"
		if _campaign_finale and not failed:
			_show_finale_report()
		elif sim.get("require_building") == "support_station" and sim.goal==0 and air>=0 and (not failed or air==0):
			if failed:
				_report_heading.text = "Воздух закончился"
				_result.text = "Сначала генератор, затем станция воздуха."
			else:
				_result.text = "Станция жизнеобеспечения запитана."
		elif not _recovery_name.is_empty() and sim.goal==0 and failed and air==0:
			_report_heading.text = "Воздух закончился"
			_result.text = "До %s не добрались." % _recovery_name
		elif not _recovery_name.is_empty() and sim.goal==0 and not failed and sim.get("recovered_vehicle")==true:
			# Some historical recovery missions ended on reaching the site,
			# not on the trip home. Describe what this save actually did.
			if sim.get("recover_to_base")==true:
				_report_heading.text = "Машина на базе"
				var trained_return:bool=sim.workers.any(func(w):return w.get("recovery_rig",false) and w.get("driver",false) and w.cell==sim.base)
				_result.text = ("Водитель вернул %s на базу." if trained_return else "%s вернулся на базу.") % _recovery_name
			else:
				_report_heading.text = "Команда у транспорта"
				_result.text = "Шахтёры дошли до %s." % _recovery_name
		elif hq_journey and not failed and recovered_hq:
			_report_heading.text = "Разведчик у штаба"
			# One scout physically reached the objective. A separate ferry
			# crew can still be on the water; do not credit it with arriving.
			var arrival: String = "Цель достигнута."
			var present: Array = sim.workers.filter(func(w):return w.cell==hq and w.state not in ["evacuated","carrier_stowed"])
			if present.size()==1:
				match present[0].vehicle:
					"":arrival="Добрался пешком."
					"small_digger":arrival="Прибыл на Small Digger."
					"small_truck":arrival="Прибыл на самосвале."
			_result.text = arrival + (" Воздух: %02d:%02d."%[floori(air/60.),air%60] if air>=0 else "")
		elif hq_journey and failed and not recovered_hq and air==0:
			_report_heading.text = "Воздух закончился"
			_result.text = "Разведчик не добрался до штаба."
		elif failed and air==0 and rescue_goal>0 and sim.goal==0:
			_report_heading.text = "Воздух закончился"
			_result.text = "Найдено шахтёров: %d из %d." % [rescued,rescue_goal]
		elif failed:
			_result.text = "В строю не осталось шахтёров." if shield_mode and crew_total == 0 else "Запас воздуха исчерпан." if air == 0 else str(sim.message)
		elif dry_discovery_only:
			_report_heading.text = "Шахтёр найден" if rescue_goal==1 else "Группа найдена"
			_result.text = "Найдено шахтёров: %d из %d." % [rescued,rescue_goal]
		elif _has_rescue_goal:
			_result.text = "Спасено: %d/%d" % [rescued, rescue_goal]
			if sim.goal>0:
				_result.text += "   /   Доставлено: %d кр." % delivered
		elif stock_goal and water_rescue_goal==0 and water_rescued>0:
			# An optional boat rescue counts only after physical disembarkation;
			# a revealed island, purchased hull or passenger in transit is not a rescue.
			_report_heading.text = "Катер доставил шахтёра" if water_rescued==1 else "Катером спасено: %d" % water_rescued
			_result.text = "На складе: %d/%d кр.    /    Доставлено: %d кр." % [sim.crystals,sim.goal,delivered]
		elif stock_goal:
			_result.text = "На складе: %d кр.    /    Доставлено: %d кр." % [sim.crystals,delivered]
		else:
			_result.text = "Доставлено: %d кр.    /    Остаток руды: %d" % [delivered, sim.ore]
		_format_report_metrics(sim)

func _format_report_metrics(sim) -> void:
	var seconds: float = sim.elapsed_active_seconds() if sim.has_method("elapsed_active_seconds") else -1.0
	var duration := ""
	if seconds >= 0:
		var whole := floori(seconds)
		duration = "%02d:%02d" % [floori(whole / 60.0), whole % 60] if whole < 3600 else "%02d:%02d:%02d" % [floori(whole / 3600.0), floori((whole % 3600) / 60.0), whole % 60]
	_report_runtime.text = "Время " + duration if not duration.is_empty() else "Время не записано"
	_report_runtime.tooltip_text = "Игровое время без пауз." if not duration.is_empty() else "В старом сохранении не было счётчика времени."
	var surveyed := 0
	if sim.get("fog_enabled") == true:
		for cell in sim.revealed:
			if sim.cells.get(cell, "") in ["floor", "rubble", "base", "water", "lava"]:
				surveyed += 1
	_report_survey.text = "Разведано: %d" % surveyed if surveyed > 0 else "Экипаж: %d" % sim.workers.size()
	_report_survey.tooltip_text = "Число открытых клеток проходов и водоёмов." if surveyed > 0 else "Число шахтёров к концу вылазки."

	var lines:=PackedStringArray(["Склад: ЭК %d · Руда %d"%[sim.crystals,sim.ore]])
	if sim.get("delivered_crystals") is int:lines.append("Доставлено добычи: %d ЭК"%sim.delivered_crystals)
	var crew:int=sim.active_worker_count() if sim.has_method("active_worker_count") else sim.workers.size()
	var standing:=0
	if sim.get("structures") is Dictionary:
		for cell in sim.structures:
			if sim.get("fog_enabled")==true and not sim.revealed.has(cell):continue
			if sim.structures[cell].kind in preload("res://game/mine_sim.gd").BUILDINGS:standing+=1
	lines.append("В строю: %d · Сооружений: %d"%[crew,standing])
	var oxygen:Variant=sim.get("oxygen_remaining");var capacity:Variant=sim.get("oxygen_capacity")
	if oxygen!=null and oxygen>=0:
		if capacity!=null and capacity>0:lines.append("Остаток воздуха: %d%%"%clampi(roundi(100.*oxygen/capacity),1 if oxygen>0 else 0,100))
		else:lines.append("Остаток воздуха: %d с"%ceili(oxygen))
	var walls:int=sim.expedition_walls_opened() if sim.has_method("expedition_walls_opened") else -1
	lines.append("Стен вскрыто работами: %d"%walls if walls>=0 else "Вскрытие стен: не записано")
	_ledger.tooltip_text="Стены, полностью вскрытые бурением, зарядом или горным лазером. Обвалы, расчистка и промежуточная добыча в жиле не считаются." if walls>=0 else "В старом сохранении не велась история вскрытия стен. Точное число неизвестно."
	var areas:int=sim.expedition_areas_discovered() if sim.has_method("expedition_areas_discovered") else -1
	if areas>=0:
		lines.append("Новых сухих областей: %d"%areas)
	elif areas==-2:
		lines.append("Сухие области: без тумана")
	else:
		lines.append("Сухие области: не записано")
	_ledger.tooltip_text+="\n\nНовые сухие области — авторский показатель Deep Shift, не оценка оригинальной игры.\nУчитываются впервые обследованные участки исходной сухой географии,\nсвязанные по четырём направлениям. Стартовые области, новые проходы\nи георадар сами по себе не засчитываются."
	if areas==-1:_ledger.tooltip_text+=" История областей в сохранении не записана."
	elif areas==-2:_ledger.tooltip_text+=" В миссии без тумана показатель не применяется."
	var ore_delivered:int=sim.expedition_ore_delivered() if sim.has_method("expedition_ore_delivered") else -1
	var built:int=sim.expedition_buildings_completed() if sim.has_method("expedition_buildings_completed") else -1
	lines.append("Руды принято складом: %d"%ore_delivered if ore_delivered>=0 else "Приёмка руды: не записана")
	lines.append("Строек завершено: %d"%built if built>=0 else "Стройки: не записаны")
	_ledger.tooltip_text+="\n\nПриёмка руды — только фактически принятая складом добыча,\nбез строительных возвратов и отмен. Прямые поставки стройкам\nи переработка не засчитываются. Текущий запас указан отдельно."
	_ledger.tooltip_text+="\nСтройки — завершённые сооружения, включая возведённые повторно.\nНе учитываются исходные здания, дороги, улучшения и ремонт."
	if ore_delivered<0 or built<0:_ledger.tooltip_text+=" История экономики в сохранении не записана."
	_ledger.text="\n".join(lines)


func _panel(parent: Control, border := EDGE) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	panel.draw.connect(func(): _draw_chassis(panel, border))
	parent.add_child(panel)
	return panel


func _label(parent: Control, caption: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parent.add_child(label)
	return label


func _ship_button(parent:Control,caption:String,action:Callable)->Button:
	var b:=ReinforcementButton.new();b.lookup=reinforcement_forecast;b.wrap_text=_wrap_status_tooltip
	return _button(parent,caption,action,false,b)

func _button(parent: Control, caption: String, action: Callable, dependency:=false, instance:Button=null) -> Button:
	var button:Button = instance if instance!=null else (DependencyButton.new() if dependency else Button.new())
	button.text = caption
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", WHITE)
	button.add_theme_stylebox_override("normal", _button_face(false, false))
	button.add_theme_stylebox_override("hover", _button_face(true, false))
	button.add_theme_stylebox_override("pressed", _button_face(true, true))
	button.add_theme_stylebox_override("disabled", _box(Color("#242528"), Color("#514945"), 4))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _box(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	if border.a > 0.0:
		box.border_color = border
		box.set_border_width_all(1)
	return box


func _place(control: Control, x: float, y: float, w: float, h: float) -> void:
	control.position = Vector2(roundf(x), roundf(y))
	control.size = Vector2(maxf(0, roundf(w)), maxf(0, roundf(h)))

func _draw_socket(button: Button, id: String) -> void:
	var w := button.size.x
	var h := button.size.y
	if w <= 14.0 or h <= 14.0:
		return
	var selected := _mode == id and not button.disabled
	var rim := Color("#af7660") if not selected else Color("#ffca65")
	var bevel := PackedVector2Array([Vector2(1,7),Vector2(7,1),Vector2(w-7,1),Vector2(w-1,7),Vector2(w-1,h-7),Vector2(w-7,h-1),Vector2(7,h-1),Vector2(1,h-7)])
	button.draw_colored_polygon(bevel, Color("#734037") if not button.disabled else Color("#453634"))
	for i in bevel.size():
		button.draw_line(bevel[i],bevel[(i+1)%bevel.size()],rim if i < 3 else rim.darkened(0.52),2.3,true)
	button.draw_rect(Rect2(7,7,w-14,h-14), Color("#172421") if selected else Color("#252522"))
	button.draw_rect(Rect2(7,7,w-14,h-14), Color("#6a9366") if selected else Color("#4c3430"),false,1.7)
	for pin in [Vector2(5,h-5),Vector2(w-5,5)]:
		button.draw_circle(pin,1.15,Color("#d2b199"))
	if selected:
		button.draw_rect(Rect2(w-10,h-10,4,4), Color("#d7ee6d"))


func _draw_home_cycle_glyph() -> void:
	# Vector icon rather than a platform-dependent font glyph. Its tooltip
	# and accessibility name carry the full camera-only command.
	var c:=_home_cycle_button.size*0.5
	var color:=Color("#d0ff9a")
	_home_cycle_button.draw_polyline(PackedVector2Array([c+Vector2(-9,-1), c+Vector2(0,-8), c+Vector2(9,-1)]),color,2.0,true)
	_home_cycle_button.draw_polyline(PackedVector2Array([c+Vector2(-6,-1),c+Vector2(-6,7),c+Vector2(6,7),c+Vector2(6,-1)]),color,1.8,true)
	_home_cycle_button.draw_polyline(PackedVector2Array([c+Vector2(-2,7),c+Vector2(-2,2),c+Vector2(2,2),c+Vector2(2,7)]),color,1.4,true)


func _draw_steering() -> void:
	if not _touch_keys.is_empty():return
	var center := Vector2(57,54)
	_steering.draw_circle(center + Vector2(0,3), 54, Color("#0c0e0fe8"))
	_steering.draw_circle(center, 53, Color("#665f51"))
	_steering.draw_arc(center, 51, PI, TAU, 30, Color("#bbab86"), 2, true)
	_steering.draw_circle(center, 46, Color("#363834"))
	_steering.draw_circle(center, 15, Color("#0d1914"))
	_steering.draw_arc(center, 14, 0, TAU, 24, Color("#887e56"), 1.6, true)
	_steering.draw_circle(center, 5, Color("#bbe56c"))
	_steering.draw_rect(Rect2(108,20,36,68), Color("#514b3d"), true)
	_steering.draw_rect(Rect2(108,20,36,68), Color("#9a8665"), false, 1.5)


# Buttons never mutate these fixed theme resources after assignment.
var _button_faces:Dictionary={}
func _button_face(active: bool, down: bool) -> StyleBoxFlat:
	var key:=int(active)+2*int(down)
	if _button_faces.has(key):return _button_faces[key]
	var fill := Color("#382819") if down else (Color("#58613a") if active else Color("#4b4438"))
	var edge := AMBER if active else COPPER
	var face := _box(fill, edge, 6)
	face.border_blend = true
	face.set_border_width_all(3)
	face.border_width_top = 2
	face.border_width_bottom = 4
	face.shadow_color = Color("#040406d6")
	face.shadow_size = 3
	face.shadow_offset = Vector2(0, 2)
	_button_faces[key]=face
	return face


func _draw_chassis(panel: Panel, border: Color) -> void:
	var w := panel.size.x
	var h := panel.size.y
	if w < 20.0 or h < 20.0:
		return
	var corners := PackedVector2Array([Vector2(0,10),Vector2(10,0),Vector2(w-10,0),Vector2(w,10),Vector2(w,h-10),Vector2(w-10,h),Vector2(10,h),Vector2(0,h-10),Vector2(0,10)])
	panel.draw_colored_polygon(corners.slice(0,8), Color("#1a1e23fc"))
	for y in range(13, int(h)-8, 4):
		var tint := Color("#25282c") if y % 12 == 1 else Color("#202329")
		panel.draw_line(Vector2(8,y), Vector2(w-8,y), tint, 1)
	for i in range(1, corners.size()):
		panel.draw_line(corners[i-1],corners[i],Color("#0b0c0f"),5.0,true)
	var inner := PackedVector2Array([Vector2(4,11),Vector2(11,4),Vector2(w-11,4),Vector2(w-4,11),Vector2(w-4,h-11),Vector2(w-11,h-4),Vector2(11,h-4),Vector2(4,h-11),Vector2(4,11)])
	for i in range(1, inner.size()):
		var bevel := border.lightened(0.26) if i < 4 else border.darkened(0.43)
		panel.draw_line(inner[i-1],inner[i],bevel,3.8,true)
	for corner in [Vector2(9,10),Vector2(w-9,10),Vector2(9,h-10),Vector2(w-9,h-10)]:
		panel.draw_circle(corner+Vector2(0,1.3),3.7,Color("#0d0f11"))
		panel.draw_circle(corner,3.2,Color("#77756d"))
		panel.draw_arc(corner,2.4,PI,TAU,8,Color("#b7ad94"),0.8,true)
		panel.draw_line(corner-Vector2(1.7,-0.6),corner+Vector2(1.7,-0.6),Color("#25242a"),1.1,true)
	if w > 210:
		for step in range(7):
			var x := w-68+step*7
			panel.draw_line(Vector2(x,h-9),Vector2(x+4,h-14),Color("#b88240"),2)
	if panel == _head:
		var tube := PackedVector2Array([Vector2(8,h-31),Vector2(8,h-15),Vector2(16,h-8),Vector2(68,h-8)])
		panel.draw_polyline(tube, Color("#3d241d"),6.0,true)
		panel.draw_polyline(tube, Color("#b67447"),2.8,true)
		panel.draw_circle(Vector2(68,h-8),3.7,Color("#af815a"))
		panel.draw_colored_polygon(PackedVector2Array([Vector2(24,43),Vector2(30,49),Vector2(27,62),Vector2(20,65),Vector2(16,54),Vector2(19,47)]), Color("#75dd47"))
		panel.draw_line(Vector2(24,43),Vector2(22,59),Color("#d4ff94"),1.8,true)
		panel.draw_colored_polygon(PackedVector2Array([Vector2(87,58),Vector2(90,48),Vector2(101,45),Vector2(106,54),Vector2(100,62),Vector2(90,63)]), Color("#c8844a"))
		panel.draw_line(Vector2(90,49),Vector2(100,46),Color("#ffd889"),1.8,true)
	if panel == _foot:
		var screen := Rect2(11, 6, w-22, h-12)
		panel.draw_rect(screen, Color("#12261b"))
		panel.draw_rect(screen, Color("#71855b"), false, 1.4)
		for y in range(10, int(h)-8, 3):
			panel.draw_line(Vector2(13,y), Vector2(w-13,y), Color(0.65,0.92,0.52,0.065))
	if panel == _rail:
		for y in range(22,int(h)-21,13):
			panel.draw_line(Vector2(5,y+5),Vector2(7,y),Color("#aea18a"),1.0)
			panel.draw_line(Vector2(w-7,y+5),Vector2(w-5,y),Color("#594f43"),1.0)
		panel.draw_line(Vector2(5,19),Vector2(5,h-19),Color("#806144"),1.6)
		panel.draw_line(Vector2(w-5,19),Vector2(w-5,h-19),Color("#42342b"),2)


# Use the same small pictograms as the existing toolbar. Additional
# task-only symbols are code-native, cached once with the view.
func crew_action_icons()->Dictionary:
	var icons:Dictionary={}
	for id in ["dig","reinforce","collect","tool_store","power_station","support_station","vehicle","teleport_pad","upgrade","upgrade_station","ore_refinery","sonic_repellent","dynamite","road","crew_crystal","crew_ore","crew_stud","crew_shovel","crew_spanner","crew_idle","crew_walk","crew_alert","crew_freezer","crew_pusher","crew_light_guard"]:
		icons[id]=_tools[id][3].texture if _tools.has(id) else _pictogram(id)
	return icons

func _pictogram(id: String) -> Texture2D:
	if id=="vehicle_empty_scout":id="vehicle_scout"
	if id=="vehicle_empty_digger":id="vehicle"
	if id=="vehicle_empty_tunnel":id="vehicle_tunnel_scout"
	if id=="vehicle_empty_dozer":id="vehicle_loader_dozer"
	if id=="vehicle_empty_grinder":id="vehicle_grinder"
	if id=="vehicle_empty_chrome":id="vehicle_chrome_crusher"
	if id=="vehicle_empty_large_cutter":id="vehicle_large_laser_cutter"
	if id=="vehicle_empty_small_cutter":id="vehicle_small_laser_cutter"
	if id=="vehicle_empty_rider":id="vehicle_rider"
	if id=="vehicle_empty_carrier":id="vehicle_cargo_carrier"
	if id=="vehicle_empty_truck":id="vehicle_truck"
	var paths := {
		"crew_crystal":"M12 2L5 8L7 18L12 22L17 18L19 8ZM12 2V22M5 8L12 12L19 8",
		"crew_ore":"M3 15L6 7L13 4L20 8L22 15L17 20L8 21ZM6 7L12 11L13 4M12 11L17 20M12 11L20 8",
		"crew_stud":"M3 9L12 5L21 9V17L12 21L3 17ZM3 9L12 13L21 9M12 13V21M8 7L12 5L16 7L12 9Z",
		"crew_shovel":"M7 5L10 2L13 5L10 8ZM10 8L16 14M13 16L18 11L21 14L21 18L17 22L13 21L11 19Z",
		"crew_spanner":"M4 3L7 6L10 5L11 2L14 5L13 10L20 17L17 20L10 13L5 14L2 11L6 10L7 7Z",
		"crew_idle":"M3 12A2 2 0 1 0 7 12A2 2 0 1 0 3 12M10 12A2 2 0 1 0 14 12A2 2 0 1 0 10 12M17 12A2 2 0 1 0 21 12A2 2 0 1 0 17 12",
		"crew_walk":"M3 10H15L11 6L14 3L22 12L14 21L11 18L15 14H3Z",
		"crew_alert":"M12 2L23 21H1ZM12 8V14M12 18V19",
		"crew_freezer":"M12 2V22M3 7L21 17M3 17L21 7M8 4L12 8L16 4M8 20L12 16L16 20M4 3L6 9L1 11M20 21L18 15L23 13",
		"crew_pusher":"M2 9H8V15H2ZM8 12H12M13 5L18 12L13 19M18 5L23 12L18 19",
		"crew_light_guard":"M12 2L14 9L22 12L14 15L12 22L10 15L2 12L10 9Z",
		"dig": "M4 20L14 10M13 5L19 5L23 10L20 13L16 10L13 13L10 10Z",
		"reinforce": "M4 21L15 10M13 7L17 3L22 8L18 12ZM2 9H8V15H2M2 5H8M5 5V9",
		"road": "M4 22L9 4M20 22L15 4M12 5V8M12 11V14M12 17V21",
		"tool_store": "M3 19H21V22H3ZM5 19V9H19V19M4 9L12 3L20 9M9 19V12H15V19M6 11H8M16 11H18",
		"power_station": "M13 3L6 13H11L10 21L18 10H13Z",
		"teleport_pad": "M3 19H21V22H3ZM7 16Q12 10 17 16M5 12Q12 3 19 12M12 7V3",
		"reinforcement": "M12 2V7M9 5L12 8L15 5M7 12Q7 9 10 9H14Q17 9 17 12M6 13H18M8 14V19H16V14M10 19V22M14 19V22",
		"support_station": "M8 5H16V21H8ZM9 5V3H15V5M10 13H14M12 11V15",
		"vehicle": "M3 15H20V20H3ZM7 15V9H13L17 15M20 16L23 13M7 17V18M16 17V18",
		"vehicle_grinder": "M2 14H16V21H2ZM5 14V8H12L16 14M17 15L22 11V22L17 18M6 17V18M12 17V18",
		"dynamite": "M12 2L14 8L20 5L17 11L23 13L17 15L20 21L14 18L12 23L10 18L4 21L7 15L1 13L7 11L4 5L10 8Z",
		"energy_fence": "M3 4V21M21 4V21M2 21H6M18 21H22M4 10H8M16 10H20M12 5L8 13H12L11 19L16 11H12Z",
		"super_teleport": "M2 19H22V22H2ZM5 19V9H9V19M15 19V9H19V19M9 10Q12 4 15 10M12 4V2M5 14H9M15 14H19",
		"vehicle_loader_dozer": "M3 16H16V21H3ZM6 16V9H12L16 16M16 17L20 14L22 11V20H17M5 18H14M8 18V20M12 18V20",
		"vehicle_chrome_crusher": "M2 14H17V20H2ZM5 14V8H10L14 14M15 14L22 11V17L17 19M5 19H6M9 19H10M13 19H14",
		"vehicle_small_laser_cutter": "M2 16H19V21H2ZM6 16V10H15L20 16M14 13L20 8H23V12L18 15M5 19H7M12 19H14",
		"vehicle_large_laser_cutter": "M2 15H20V21H2ZM5 15V7H12V15M13 15L17 11V5H23V9H19V14M5 19H7M10 19H12M15 19H17",
		"crusher_beam": "M2 10H8V15H2ZM9 12H17M18 5L22 9V17L18 21M15 7L17 10M15 17L17 14",
		"sonic_repellent": "M3 16H15V21H3ZM6 16V10H12V16M9 10V5M14 8Q18 12 14 16M18 5Q24 12 18 19",
		"vehicle_tunnel_scout": "M2 14L9 11L11 7H15L17 11L22 14L20 16H16L14 19H10L8 16H4ZM5 8H19M12 5V8M5 18V21M19 18V21",
		"vehicle_cargo_carrier": "M2 14H22L19 19H5ZM5 14V9H19V14M8 9V5H16V9M2 21H22M7 17H17",
		"vehicle_scout": "M2 14L7 9H13L16 11L22 14L18 17H7ZM8 9L11 5H15L17 10M5 18H20M8 21H18M1 12H5M1 16H4",
		"vehicle_truck": "M2 5H14L12 12H3ZM2 15H20V11L17 8H14V15M2 15V18H4M9 18H14M19 18H21V15M5 18A2 2 0 1 0 9 18A2 2 0 1 0 5 18M15 18A2 2 0 1 0 19 18A2 2 0 1 0 15 18",
		"docks": "M4 20V7M20 20V7M4 10H20M8 10V4H16V10M2 14Q5 11 8 14T14 14T22 14M2 19Q5 16 8 19T14 19T22 19",
		"vehicle_rider": "M2 12H22L18 17H6ZM9 12V6H15L18 12M2 20Q5 18 8 20T14 20T22 20",
		"collect": "M2 14L9 18H15L22 14M2 16L8 21H16L22 16M12 2L8 7L12 12L16 7Z",
		"mining_laser": "M3 19H22V22H3ZM7 19V12H12V18H17V19M8 12L6 8L10 5L16 9L14 12ZM16 7L21 3M17 10H23M13 5L15 1",
		"geological_center": "M3 19H21V22H3ZM7 19V12H17V19M12 12L17 4M8 5Q8 11 15 11L19 6",
		"ore_refinery": "M3 19H21V22H3ZM5 19V10H12V5H17V10H20V19M8 13H11V17H8ZM15 13H18V17H15Z",
		"upgrade_station": "M3 19H21V22H3ZM6 19V9H18V19M8 9V5H16V9M12 12L9 15H11V17H13V15H15Z",
		"upgrade": "M4 20H20M8 17V10H4L12 3L20 10H16V17",
	}
	var category := _tool_category(id)
	var palette: Array = {"mine":["#ffe194","#b9672b"],"build":["#d4dfef","#668eaa"],"vehicles":["#ffdb4a","#b46b19"]}[category]
	if id in ["collect", "support_station", "teleport_pad","crew_crystal","reinforcement"]:
		palette = ["#d9ff93","#5caa49"]
	if id in ["dynamite", "energy_fence","crew_alert"]:
		palette = ["#ffb37c","#b7332b"]
	if id in ["crew_stud","crew_idle","crew_walk","crew_spanner"]:palette=["#d4dfef","#668eaa"]
	if id=="crew_freezer":palette=["#d8fbff","#69aacb"]
	if id=="crew_light_guard":palette=["#fff2ff","#c48bff"]
	var svg := '<svg width="64" height="64" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><defs><linearGradient id="c" x2="0" y2="1"><stop stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient></defs><ellipse cx="12" cy="21" rx="10" ry="2" fill="#171414" opacity=".58"/><path d="%s" transform="translate(0 1)" fill="#211915" stroke="#181411" stroke-width="2.4" stroke-linejoin="round"/><path d="%s" fill="url(#c)" fill-opacity=".92" stroke="%s" stroke-width="1.25" stroke-linecap="round" stroke-linejoin="round"/><path d="%s" fill="none" stroke="#fff4c4" stroke-opacity=".36" stroke-width=".5" stroke-linejoin="round"/></svg>' % [palette[0], palette[1], paths.get(id, ""), paths.get(id, ""), palette[0], paths.get(id, "")]
	var image := Image.new()
	image.load_svg_from_string(svg)
	return ImageTexture.create_from_image(image)
