extends Node

const M07_HOVER_CLUE := "Это его Hover Scout. Ищите шахтёра рядом."
const Simulation = preload("res://game/mine_sim.gd")
const WorkerActivity = preload("res://game/worker_activity.gd")
const MineView = preload("res://game/mine_view.gd")
const MineHud = preload("res://game/mine_hud.gd")
const Radar = preload("res://game/mine_radar.gd")
const ConstructionView = preload("res://game/visual/construction_view.gd")
const PileView = preload("res://game/visual/pile_view.gd")
const Campaign = preload("res://missions/campaign.gd")
const MissionSave = preload("res://game/mission_save.gd")
const GraphicsSettings = preload("res://game/graphics_settings.gd")
const GraphicsMenu = preload("res://game/graphics_menu.gd")
const MissionPauseMenu = preload("res://game/pause_menu.gd")
const CampaignMenu = preload("res://game/campaign_menu.gd")
const MineLighting = preload("res://game/visual/mine_lighting.gd")
const ShovelStroke := preload("res://game/visual/shovel_stroke.gd")
const MineSoundBank = preload("res://game/audio/mine_sound_bank.gd")
const MineEnvironmentAudio = preload("res://game/audio/mine_environment_audio.gd")
const SANDBOX = preload("res://missions/mine_01.tres")
const SAVE_PATH = "user://campaign.cfg"
const CampaignSlots=preload("res://game/campaign_slots.gd")
var active_campaign_slot:=1
var _campaign_selection_blocked:=false
var _campaign_read_blocked:=false
const PROFILE_RETRY := "Профиль не записан · Повторить"
var _profile_unwritten := false
const TOOLS = ["dig", "road", "power_station", "teleport_pad", "support_station", "vehicle", "upgrade", "vehicle_grinder", "dynamite"]

const CrewProfile=preload("res://game/campaign_crew.gd")
var crew_service = CrewProfile.new()
var sim = Simulation.new()
var world = MineView.new()
var light_rig = MineLighting.new()
var hud = MineHud.new()
var radar = Radar.new()
var construction = ConstructionView.new()
var loose_resources = PileView.new()
var paused := false
const BASE_GAME_PACE := preload("res://game/pc_tempo.gd").CLOCK_RATE
const SPEED_STEPS := [0.50, 0.75, 1.0, 1.25, 1.50, 2.0]
var speed := 1.0
var _time_label := Label.new()
var _quit_dialog := ConfirmationDialog.new()
var _building_to_return := Simulation.NONE
var _primary_store_to_keep := Simulation.NONE
var _loaded_to_return:=-1
var _evacuation_dialog := ConfirmationDialog.new()
var _evacuation_index := -1
var _name_dialog:=ConfirmationDialog.new()
var _name_edit:=LineEdit.new()
var _name_hint:=Label.new()
var _name_index:=-1
var _worker_names:Dictionary={}
var menu = CampaignMenu.new()
var graphics = GraphicsSettings.new()
var graphics_menu = GraphicsMenu.new()
var pause_menu = MissionPauseMenu.new()
var _was_paused_before_menu := false
var completed: Array = []
var completed_practices:Array=[]
var best_mission_ticks:Dictionary={}
const CampaignResult=preload("res://game/campaign_result.gd")
var last_mission_results:Dictionary={}
var _record_live_attempt:=false
var current_id := ""
# Presentation-only cycle; file schema and simulation are deliberately untouched.
var _home_cycle_order:Array=[]
var _home_cycle_target:Dictionary={}
var _home_cycle_pose:Array=[]
var mode := "dig"
var _last_finished := false
var _opened_by_report:Array=[]
var _power_arrival:=preload("res://game/visual/final_power_arrival.gd").new()
var _arrival_win_sound:=false
var _selected_structure := Vector2i(-1, -1)
var _terrain_card_cell:=Simulation.NONE
var _terrain_card_kind:=""
var _selected_vehicle := -1
var _selected_parked := Vector2i(-1, -1)
var _carrier_driver := -1
var _selected_miner := -1
var _course_preview_key:Array=[]
var _course_preview_labels:Dictionary={}
var _food_preview_key:Array=[]
var _food_preview_state:=""
var _group_meal_key:Array=[]
var _group_meal_ready:=0
var _group_meal_explanation:=""
var _miner_pick_owner:=-1
var _truck_load_owner:=-1
var _truck_load_kind:=""
var _stationary_mining_aim := false
var _dock_facing := Vector2i.RIGHT
var _power_layout_step:=0
var _pad_layout_step:=0
var _support_layout_step:=0
var _dock_layout_step:=0
var _last_fog_state: int = -1
var _revealed_walls: Dictionary = {}
var _last_discovered: Array[Vector2i] = []
var _last_crystal_contact := Simulation.NONE
var _last_landslide_impact := Simulation.NONE
var _unread_landslides := 0
var _unread_evacuations := 0
var _last_evacuation_site := Simulation.NONE
var _last_evacuated_miner := -1
var _rescue_notice_open := false
var _unread_found:=0
var _last_found_site:=Simulation.NONE
var _last_found_worker:=-1
var _last_found_water:=false
var _found_notice_pending:Array=[]
var _rescue_notice_kind:="evacuation"
const DISPATCH_KINDS:=["evacuation","found","monster","slug","drain","damage","trained","upgraded","landslide","crystal_loss"]
const TRAINED_ROLES:Dictionary={"driver":"водителя","sailor":"моряка","geologist":"геолога","pilot":"пилота","engineer":"инженера","explosives_expert":"взрывника"}
var _threat_notices:Dictionary={}
var _threat_notice_pending:Array=[]
var _survey_seams: Array[Vector2i] = []
const GRID_EDGES := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const DIGGABLE_WALLS := ["dirt","wall", "hard_rock", "crystal", "ore"]
const SURVEYABLE_FLOOR := ["floor", "base", "rubble", "water", "lava"]
var _sound := AudioStreamPlayer2D.new()
var _rumble := AudioStreamPlayer2D.new()
var _ambient := AudioStreamPlayer.new()
var _music_resume_sec:=0.0
var _score_started:=false
var _cave_bed := AudioStreamPlayer.new()
var _drill_contact := AudioStreamPlayer2D.new()
var _footsteps := AudioStreamPlayer2D.new()
var _step_voices: Array[AudioStreamPlayer2D] = []
var _step_voice_index := 0
var _resource_voices: Array[AudioStreamPlayer2D] = []
var _resource_voice_index := 0
var _extra_machine_players: Dictionary = {}
var _machine_levels: Dictionary = {}
var _engine_travelled: Dictionary = {}
var _engine_motion: Dictionary = {}
var _engine_kinds: Dictionary = {}
const ENGINE_LOOP_CUES := ["engine_light_loop","engine_heavy_loop","engine_water_loop","engine_air_loop"]
const ENGINE_VOICES_PER_CUE := 3
var _engine_loop_slots: Dictionary = {}
const ENGINE_CUES := {"small_digger":"engine_light_loop","small_truck":"engine_light_loop",
	"granite_grinder":"engine_heavy_loop","chrome_crusher":"engine_heavy_loop","loader_dozer":"engine_heavy_loop",
	"small_laser_cutter":"engine_light_loop","large_laser_cutter":"engine_heavy_loop",
	"rapid_rider":"engine_water_loop","cargo_carrier":"engine_water_loop",
	"hover_scout":"engine_air_loop","tunnel_scout":"engine_air_loop"}
const ENGINE_SAMPLES := {"granite_grinder":"engine_walker_loop","chrome_crusher":"engine_crusher_loop"}
const MACHINE_BUS := &"Mine Machines"
const SFX_BUS := &"Mine SFX"
# Per-miner physical work contacts; no synthetic releases on camera or mute.
var _drill_contacts: Dictionary = {}
var _drill_release_voices: Array[AudioStreamPlayer2D] = []
const DRILL_LOOP_CUES := ["drill_contact_loop","drill_hard_loop","drill_heavy_loop"]
const DRILL_VOICES_PER_CUE := 3
const VEHICLE_DRILL_SAMPLES := {"granite_grinder":"drill_walker_loop","chrome_crusher":"drill_crusher_loop"}
# Slots are stable while the same worker is touching the same wall. A quiet
# former slot fades before reuse; other contacts do not restart with it.
var _drill_loop_slots: Dictionary = {}
var _drill_level := 0.0
var _last_footstep := -10000
var _step_pitch := 0
var _sound_bank := MineSoundBank.new()
var _environment_audio := MineEnvironmentAudio.new()
const BASE_VOICES_PER_CUE:=3
var _base_loop_slots:Dictionary={}
# Bounded distinct physical excavation impacts, separate from mission/UI cues.
const EXCAVATION_VOICE_COUNT := 4
var _excavation_voices: Array[AudioStreamPlayer2D] = []
var _excavation_slot_events: Array[Dictionary] = []
var _excavation_voice_index := 0
var _excavation_seen_tick := -2147483647
var _excavation_seen: Dictionary = {}
var _construction_audio := AudioStreamPlayer2D.new()
var _construction_voices: Array[AudioStreamPlayer2D] = []
var _teleport_voices: Array[AudioStreamPlayer2D] = []
var _action_voice_index := 0
var _ui_audio := AudioStreamPlayer.new()
var _defense_warning := AudioStreamPlayer.new()
var _rock_warning := AudioStreamPlayer2D.new()
# A nearby audible warning briefly makes room in the existing work mix.
# Never alter the user's slider, the warning sample or foot/cargo/UI sounds.
var _rock_warning_cell:=Simulation.NONE
var _machine_setting_db:=0.
var _warning_work_db:=0.
var _creature_voices:Array[AudioStreamPlayer2D]=[]
var _mechanism_voices:Array[AudioStreamPlayer2D]=[]
const SERVICE_LOOPS := ["workshop_hoist_loop","recharge_hum_loop"]
const SERVICE_VOICES_PER_CUE:=3
var _service_loop_slots:Dictionary={}
const CREATURE_LOOPS := ["slug_slide_loop","bat_flight_loop"]
const CREATURE_VOICES_PER_CUE:=3
var _creature_loop_slots:Dictionary={}
const TOOL_WORK_CUES := ["shovel_work_loop","wall_hammer_loop","repair_ratchet_loop","dozer_scoop_loop"]
const TOOL_VOICES_PER_CUE := 3
var _tool_loop_slots:Dictionary={}

var _follow_held_key: Key = KEY_NONE
var _follow_held_owner := -1
var _follow_held_cell := Vector2i(-1,-1)

func _ready() -> void:
	get_window().min_size = Vector2i(800, 480)
	get_tree().set_auto_accept_quit(false)
	get_window().close_requested.connect(_on_window_close_requested)
	add_child(world)
	world.add_child(light_rig)
	light_rig.setup(world.cam)
	world.add_child(construction)
	construction.material_factory = Callable(world,"_cargo_model")
	construction.setdown_poses = Callable(world,"visible_construction_setdowns")
	sim.construction_audio_event.connect(_on_construction_sound)
	sim.vehicle_teleported.connect(_on_vehicle_teleported)
	sim.land_vehicle_arrived.connect(_on_land_vehicle_arrival)
	sim.empty_vehicle_arrived.connect(func(cell):world.announce_empty_vehicle_arrival(cell,sim.elapsed_active_seconds()))
	world.add_child(loose_resources)
	hud.reinforcement_forecast=_reinforcement_forecast
	add_child(hud)
	add_child(radar)
	radar.discovery_pending_changed.connect(hud.set_radar_discovery_pending)
	hud.layout_changed.connect(radar.set_toolbar_clearance)
	radar.set_toolbar_clearance(hud.toolbar_right_edge())
	hud.add_child(_time_label)
	_time_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_time_label.offset_left = -103
	_time_label.offset_right = 103
	_time_label.offset_top = 18
	_time_label.add_theme_font_size_override("font_size", 19)
	_time_label.add_theme_color_override("font_color", Color("#ffe398"))
	_time_label.add_theme_color_override("font_outline_color", Color("#0a2022"))
	_time_label.add_theme_constant_override("outline_size", 7)
	_time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_time_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time_label.hide()
	add_child(menu)
	add_child(pause_menu)
	add_child(graphics_menu)
	for panel in [menu,hud,pause_menu]:panel.profile_retry_requested.connect(_save_progress)
	pause_menu.continue_requested.connect(_close_pause_menu)
	pause_menu.briefing_requested.connect(_open_field_brief)
	pause_menu.restart_requested.connect(func():
		if not pause_menu.visible or not pause_menu.confirming_restart:return
		pause_menu.hide()
		_reset())
	pause_menu.save_requested.connect(_save_from_pause_menu)
	pause_menu.settings_requested.connect(_open_graphics)
	pause_menu.menu_requested.connect(_show_menu)
	pause_menu.quit_requested.connect(_confirm_quit)
	add_child(_quit_dialog)
	_quit_dialog.title = "Выйти из игры?"
	_quit_dialog.dialog_text = "Закрыть Deep Shift?"
	_quit_dialog.ok_button_text = "Выйти"
	_quit_dialog.cancel_button_text = "Отмена"
	_quit_dialog.confirmed.connect(func(): get_tree().quit())
	_quit_dialog.canceled.connect(_close_quit_modal.call_deferred)
	add_child(_evacuation_dialog)
	_evacuation_dialog.title = "Эвакуировать шахтёра?"
	_evacuation_dialog.ok_button_text = "Телепортировать"
	_evacuation_dialog.cancel_button_text = "Отмена"
	_evacuation_dialog.dialog_autowrap = true
	_style_confirmation(_quit_dialog)
	_style_confirmation(_evacuation_dialog)
	_evacuation_dialog.confirmed.connect(_confirm_miner_evacuation)
	_evacuation_dialog.canceled.connect(func():
		_primary_store_to_keep=Simulation.NONE
		_loaded_to_return=-1
		_evacuation_dialog.ok_button_text="Телепортировать"
		_evacuation_index = -1
		_building_to_return = Simulation.NONE
		_close_evacuation_modal.call_deferred())
	add_child(_name_dialog)
	_name_dialog.title="Имя шахтёра"
	_name_dialog.ok_button_text="Сохранить имя"
	_name_dialog.cancel_button_text="Отмена"
	_name_dialog.dialog_hide_on_ok=false
	_name_dialog.exclusive=true
	var name_box:=VBoxContainer.new()
	name_box.add_theme_constant_override("separation",10)
	_name_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_name_hint.custom_minimum_size.x=220
	_name_hint.text="До 11 знаков. Пустое поле снимает имя."
	name_box.add_child(_name_hint)
	_name_edit.max_length=CrewProfile.MAX_NAME_CHARS
	_name_edit.placeholder_text="Имя"
	_name_edit.custom_minimum_size=Vector2(220,36)
	_name_edit.add_theme_color_override("font_color",Color("#fff1d2"))
	_name_edit.add_theme_stylebox_override("normal",_confirmation_plate(Color("#252d2a"),Color("#83654a")))
	name_box.add_child(_name_edit)
	_name_dialog.add_child(name_box)
	_style_confirmation(_name_dialog)
	_name_dialog.register_text_enter(_name_edit)
	_name_dialog.confirmed.connect(_confirm_worker_name)
	_name_dialog.canceled.connect(_cancel_worker_name)
	_name_dialog.close_requested.connect(_cancel_worker_name)
	_name_dialog.window_input.connect(_name_modal_input)
	_name_edit.gui_input.connect(_name_modal_input)
	menu.quit_requested.connect(_confirm_quit)
	_attach_spatial_voice(_sound)
	_attach_spatial_voice(_rumble)
	for _i in EXCAVATION_VOICE_COUNT:
		var impact:=AudioStreamPlayer2D.new()
		_attach_spatial_voice(impact)
		_excavation_voices.append(impact);_excavation_slot_events.append({})
	add_child(_ambient)
	_defense_warning.bus=SFX_BUS
	add_child(_defense_warning)
	_attach_spatial_voice(_rock_warning)
	_cave_bed.bus=SFX_BUS
	add_child(_cave_bed)
	_attach_spatial_voice(_drill_contact)
	for _i in 4:
		var voice:=AudioStreamPlayer2D.new()
		_attach_spatial_voice(voice)
		voice.bus=MACHINE_BUS
		_drill_release_voices.append(voice)
	_attach_spatial_voice(_footsteps)
	_step_voices.append(_footsteps)
	for _i in 3:
		var voice := AudioStreamPlayer2D.new()
		_attach_spatial_voice(voice)
		_step_voices.append(voice)
	for _i in 3:
		var voice := AudioStreamPlayer2D.new()
		_attach_spatial_voice(voice)
		_resource_voices.append(voice)
	for _i in 5:
		var voice:=AudioStreamPlayer2D.new()
		_attach_spatial_voice(voice)
		_creature_voices.append(voice)
	for _i in 4:
		var voice:=AudioStreamPlayer2D.new()
		_attach_spatial_voice(voice)
		_mechanism_voices.append(voice)
	for cue in ["drill_hard_loop","drill_heavy_loop","engine_light_loop","engine_heavy_loop","engine_water_loop","engine_air_loop"] + MineEnvironmentAudio.CUES + TOOL_WORK_CUES + CREATURE_LOOPS + SERVICE_LOOPS:
		var player := AudioStreamPlayer2D.new()
		_attach_spatial_voice(player)
		_extra_machine_players[cue] = player
	for cue in DRILL_LOOP_CUES:
		var primary: AudioStreamPlayer2D = _drill_contact if cue=="drill_contact_loop" else _extra_machine_players[cue]
		primary.bus=MACHINE_BUS
		primary.panning_strength=1.4
		var slots: Array = [{"voice":primary,"worker":-1,"target":Simulation.NONE,"sample":"","level":0.0}]
		for _i in range(1,DRILL_VOICES_PER_CUE):
			var voice:=AudioStreamPlayer2D.new()
			_attach_spatial_voice(voice)
			voice.bus=MACHINE_BUS
			voice.panning_strength=1.4
			slots.append({"voice":voice,"worker":-1,"target":Simulation.NONE,"sample":"","level":0.0})
		_drill_loop_slots[cue]=slots
	for cue in ENGINE_LOOP_CUES:
		var primary:AudioStreamPlayer2D=_extra_machine_players[cue]
		primary.bus=MACHINE_BUS
		primary.panning_strength=1.15
		var engine_slots:Array=[{"voice":primary,"worker":-1,"kind":"","level":0.}]
		for _i in range(1,ENGINE_VOICES_PER_CUE):
			var voice:=AudioStreamPlayer2D.new()
			_attach_spatial_voice(voice)
			voice.bus=MACHINE_BUS
			voice.panning_strength=1.15
			engine_slots.append({"voice":voice,"worker":-1,"kind":"","level":0.})
		_engine_loop_slots[cue]=engine_slots
	for cue in TOOL_WORK_CUES:
		var primary:AudioStreamPlayer2D=_extra_machine_players[cue]
		var tool_slots:Array=[{"voice":primary,"worker":-1,"target":Simulation.NONE,"level":0.}]
		for _i in range(1,TOOL_VOICES_PER_CUE):
			var voice:=AudioStreamPlayer2D.new()
			_attach_spatial_voice(voice)
			tool_slots.append({"voice":voice,"worker":-1,"target":Simulation.NONE,"level":0.})
		_tool_loop_slots[cue]=tool_slots
	for cue in CREATURE_LOOPS:
		var primary:AudioStreamPlayer2D=_extra_machine_players[cue]
		var slots:Array=[{"voice":primary,"actor":-1,"level":0.}]
		for _i in range(1,CREATURE_VOICES_PER_CUE):
			var voice:=AudioStreamPlayer2D.new()
			_attach_spatial_voice(voice)
			slots.append({"voice":voice,"actor":-1,"level":0.})
		_creature_loop_slots[cue]=slots
	for cue in SERVICE_LOOPS:
		var primary:AudioStreamPlayer2D=_extra_machine_players[cue]
		var slots:Array=[{"voice":primary,"worker":-1,"site":Simulation.NONE,"level":0.}]
		for _i in range(1,SERVICE_VOICES_PER_CUE):
			var voice:=AudioStreamPlayer2D.new()
			_attach_spatial_voice(voice)
			slots.append({"voice":voice,"worker":-1,"site":Simulation.NONE,"level":0.})
		_service_loop_slots[cue]=slots
	for cue in MineEnvironmentAudio.STRUCTURE_CUES:
		var primary:AudioStreamPlayer2D=_extra_machine_players[cue]
		var slots:Array=[{"voice":primary,"site":Simulation.NONE,"level":0.}]
		for _i in range(1,BASE_VOICES_PER_CUE):
			var voice:=AudioStreamPlayer2D.new()
			_attach_spatial_voice(voice)
			slots.append({"voice":voice,"site":Simulation.NONE,"level":0.})
		_base_loop_slots[cue]=slots
	_attach_spatial_voice(_construction_audio)
	_construction_voices.append(_construction_audio)
	for _i in 3:
		var voice:=AudioStreamPlayer2D.new()
		_attach_spatial_voice(voice)
		_construction_voices.append(voice)
	for _i in 2:
		var voice:=AudioStreamPlayer2D.new()
		_attach_spatial_voice(voice)
		_teleport_voices.append(voice)
	_ui_audio.bus=SFX_BUS
	add_child(_ui_audio)
	_connect_ui_buttons(self)
	get_tree().node_added.connect(_on_ui_node_added)
	world.tile_pressed.connect(_on_tile_pressed)
	world.truck_target_pressed.connect(_order_truck_load)
	world.construction_hint_changed.connect(hud.set_construction_hint)
	world.set_crew_action_icons(hud.crew_action_icons())
	world.drill_helper_pressed.connect(_on_drill_helper_pressed)
	world.vehicle_pressed.connect(_on_vehicle_pressed)
	world.mobile_mining_toggled.connect(_toggle_mobile_mining)
	if world.has_signal("parked_vehicle_pressed"):
		world.connect("parked_vehicle_pressed", _on_tile_pressed)
	world.miner_pressed.connect(func(index):_on_miner_pressed(index,not world.has_meta("single_box_selection")))
	world.crew_box_selected.connect(_on_crew_box_selected)
	world.crew_pointer_blocked = func(point: Vector2) -> bool:
		return hud.blocks_crew_pointer(point) or (radar.visible and radar.panel.get_global_rect().has_point(point))
	world.miner_footfall.connect(_on_miner_footfall)
	world.grinder_footfall.connect(_on_grinder_footfall)
	world.pile_command.connect(_order_selected_pickup)
	world.specimen_command.connect(_order_selected_pickup)
	world.specimen_picker=loose_resources.specimen_at
	world.rubble_command.connect(_order_selected_rubble)
	world.ground_command.connect(_order_selected_unit)
	world.follow_context_changed.connect(_cancel_follow_hold)
	get_window().focus_exited.connect(_cancel_follow_hold)
	get_viewport().gui_focus_changed.connect(func(_control): _cancel_follow_hold())
	sim.ceiling_collapse.connect(_on_ceiling_collapse)
	sim.excavation_sound.connect(_on_excavation_sound)
	sim.crystal_excavated.connect(_on_crystal_excavated)
	sim.depot_crystal_delivered.connect(_on_depot_crystal_delivered)
	sim.resource_handled.connect(_on_resource_handled)
	sim.visible_landslide_impact.connect(_on_landslide_impact)
	sim.sonic_repellent_activated.connect(_on_sonic_repellent)
	sim.sonic_slug_retreated.connect(_on_sonic_slug_retreated)
	sim.staged_seam_yielded.connect(_on_staged_seam_yielded)
	sim.defense_freeze_started.connect(_on_toy_freeze_started)
	sim.defense_freeze_contact.connect(_on_toy_freeze_contact)
	sim.defense_pusher_contact.connect(_on_pusher_contact)
	sim.defense_light_contact.connect(_on_light_guard_contact)
	sim.defense_store_struck.connect(_on_defense_store_struck)
	sim.structure_damaged.connect(_on_structure_damaged)
	sim.crystal_lost.connect(_on_crystal_lost)
	sim.defense_alarm_changed.connect(_on_defense_alarm_changed)
	sim.erosion_front_breached.connect(_on_erosion_front_breached)
	sim.rockfall_warning_started.connect(_on_rockfall_warning_started)
	sim.creature_audio_event.connect(_on_creature_audio_event)
	sim.fence_contact.connect(_on_fence_contact)
	sim.bat_contact.connect(_on_bat_contact)
	sim.spider_slipped.connect(_on_spider_slipped)
	sim.ice_frightened.connect(_on_ice_frightened)
	sim.rock_miner_tossed.connect(_on_rock_miner_tossed)
	world.miner_toss_landed.connect(_on_miner_toss_landed)
	sim.mechanism_audio_event.connect(_on_mechanism_audio_event)
	sim.vehicle_route_motion.connect(func(index:int,kind:String):_engine_travelled[index]=kind)
	sim.truck_unloaded.connect(world.announce_truck_dump)
	sim.truck_field_unloaded.connect(world.announce_truck_dump)
	sim.loaded_truck_returned.connect(_on_loaded_truck_departed)
	sim.carrier_transferred.connect(world.announce_carrier_transfer)
	sim.worker_evacuated.connect(_on_worker_evacuated)
	sim.worker_rescued.connect(_on_worker_rescued)
	sim.threat_dispatch.connect(_on_threat_dispatch)
	sim.course_completed.connect(func(index:int, role:String):
		if crew_service.taught(index,role):_save_progress()
		if index>=0 and index<sim.workers.size():
			_record_site_notice("trained",sim.workers[index].cell,"Шахтёр %d получил навык %s."%[index+1,TRAINED_ROLES.get(role,"специалиста")]))
	sim.unit_upgrade_completed.connect(func(cell:Vector2i,detail:String):_record_site_notice("upgraded",cell,detail))
	sim.belt_course_completed.connect(func(index:int,level:int):
		if crew_service.taught_belt(index,level):_save_progress())
	sim.shield_exit_for_service.connect(func(index:int, voluntary:bool):
		if crew_service.evacuation(index,voluntary):_save_progress())
	sim.reinforcement_arrived.connect(_on_reinforcement_arrived)
	hud.restart_requested.connect(_reset)
	hud.save_requested.connect(_save_current_mission)
	hud.repair_requested.connect(_repair_selected)
	hud.defense_alert_requested.connect(_toggle_defense_alert)
	hud.engineer_training_requested.connect(_train_engineer_selected)
	hud.explosives_training_requested.connect(_train_explosives_selected)
	hud.geologist_training_requested.connect(_train_geologist_selected)
	hud.transport_training_requested.connect(_train_transport_selected)
	hud.personal_course_menu_changed.connect(_sync_structure_inspection)
	hud.personal_course_requested.connect(_train_selected_miner)
	hud.refinery_requested.connect(_refine_selected)
	hud.refinery_auto_requested.connect(_toggle_refinery_auto_selected)
	hud.reinforcement_requested.connect(_request_reinforcement_selected)
	hud.main_reinforcement_requested.connect(_request_main_reinforcement)
	hud.parked_board_requested.connect(_board_selected_parked)
	hud.carrier_load_requested.connect(_load_selected_carrier)
	hud.rapid_rider_mode_requested.connect(_toggle_selected_rapid_rider_mode)
	hud.rapid_cargo_requested.connect(_rapid_cargo_action)
	hud.vehicle_dismount_requested.connect(_dismount_selected_vehicle)
	hud.vehicle_return_requested.connect(_return_selected_vehicle)
	hud.miner_evacuation_requested.connect(_evacuate_selected_miner)
	hud.miner_drop_requested.connect(_drop_selected_miner_cargo)
	hud.energy_requested.connect(_energy_selected)
	hud.structure_power_requested.connect(_toggle_selected_structure_power)
	hud.dock_orientation_requested.connect(_rotate_dock_orientation)
	hud.occupying_miner_requested.connect(_select_building_occupant)
	hud.road_reclaim_requested.connect(_reclaim_selected_road)
	hud.erosion_patch_requested.connect(_patch_selected_ground)
	hud.cancel_site_requested.connect(_cancel_selected_site)
	hud.vehicle_upgrade_requested.connect(_upgrade_selected_vehicle)
	hud.truck_field_unload_requested.connect(_unload_selected_truck)
	hud.truck_pickup_requested.connect(_aim_truck_load)
	hud.stack_cycle_requested.connect(_cycle_land_stack)
	hud.crew_stack_requested.connect(_cycle_crew_stack)
	hud.personal_pick_requested.connect(_aim_personal_pick)
	hud.engine_upgrade_requested.connect(_upgrade_selected_engine)
	hud.scanner_upgrade_requested.connect(_upgrade_selected_scanner)
	hud.miner_tool_requested.connect(_equip_selected_miner)
	hud.sonic_exchange_requested.connect(_exchange_selected_gear)
	hud.miner_belt_requested.connect(_upgrade_selected_belt)
	hud.feed_worker_requested.connect(_feed_selected_miner)
	hud.stationary_mining_requested.connect(_toggle_stationary_mining)
	hud.menu_requested.connect(_show_menu)
	hud.report_menu_requested.connect(_show_report_list)
	hud.rockfall_focus_requested.connect(_focus_active_rockfall)
	hud.landslide_impact_focus_requested.connect(_focus_landslide_impact)
	hud.landslide_impact_dismiss_requested.connect(_dismiss_landslide_impact)
	hud.rescue_notice_toggle_requested.connect(_toggle_rescue_notice)
	hud.rescue_notice_focus_requested.connect(_focus_rescue_notice)
	hud.rescue_notice_dismiss_requested.connect(_dismiss_rescue_notice)
	hud.rescue_notice_next_requested.connect(_next_rescue_notice)
	hud.crystal_focus_requested.connect(_focus_last_crystal)
	hud.field_goal_focus_requested.connect(_focus_field_goal)
	hud.terrain_card_requested.connect(_terrain_card_action)
	hud.mode_selected.connect(_select_mode)
	hud.view_requested.connect(_view_action)
	hud.time_requested.connect(_time_action)
	if hud.has_signal("priority_requested"):
		hud.connect("priority_requested", _priority_action)
	hud.resource_priority_requested.connect(_resource_priority_action)
	radar.focus_requested.connect(func(cell):
		_reset_home_cycle()
		world.focus_radar_cell(cell))
	menu.mission_selected.connect(_start)
	menu.continue_requested.connect(_resume_current_mission)
	menu.mission_checkpoint_requested.connect(_resume_mission_checkpoint)
	menu.settings_requested.connect(_open_graphics)
	menu.campaign_slot_requested.connect(_select_campaign_slot)
	graphics_menu.close_requested.connect(_close_graphics)
	graphics_menu.apply_requested.connect(_apply_graphics)
	graphics.load_preferences()
	graphics.apply(get_window(), light_rig)
	world.orbit_speed_scale = float(graphics.snapshot().orbit_speed) / 100.0
	world.edge_pan_enabled = bool(graphics.snapshot().edge_pan)
	world.field_hints_enabled = bool(graphics.snapshot().field_hints)
	world.terrain_context_enabled=bool(graphics.snapshot().context_terrain_card)
	_sync_audio_mix()
	_apply_hud_scale()
	var position:=CampaignSlots.read_selection()
	_campaign_selection_blocked=position==0
	active_campaign_slot=maxi(position,1)
	_load_progress()
	_show_menu()

func _focus_active_rockfall() -> void:
	if not world.visible or not hud.visible or menu.visible or pause_menu.visible or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or sim.finished or sim.failed:
		return
	var cell := world.active_rockfall_focus(sim)
	if cell != Vector2i(-1, -1):
		world.focus_cell(cell, 6.5)

func _on_landslide_impact(cell: Vector2i) -> void:
	# Only surveyed wall falls enter this notice, not ceiling events or excavation debris.
	if not world.visible or sim.finished or sim.failed:
		return
	if current_id not in ["m05", "m15"]:
		_record_site_notice("landslide",cell,"Со стены сошла осыпь.")
		return
	_last_landslide_impact = cell
	_unread_landslides += 1
	hud.set_landslide_impact_count(_unread_landslides)

func _can_use_landslide_impact() -> bool:
	return world.visible and hud.can_use_landslide_impact() and not menu.visible and not pause_menu.visible \
		and not graphics_menu.visible and not (_evacuation_dialog.visible or _name_dialog.visible) and not _quit_dialog.visible \
		and not sim.finished and not sim.failed and world.active_rockfall_focus(sim) == Simulation.NONE \
		and _last_landslide_impact != Simulation.NONE \
		and (not sim.fog_enabled or sim.revealed.has(_last_landslide_impact))

func _focus_landslide_impact() -> void:
	if _can_use_landslide_impact():
		# Look along Ice Spy's narrow corridor instead of through the near ridge.
		var orbit: float = -PI / 2.0 if current_id == "m15" and _matches_current_layout() else INF
		world.focus_cell(_last_landslide_impact, 6.5, orbit)

func _dismiss_landslide_impact() -> void:
	if _can_use_landslide_impact():
		_reset_landslide_impact()

func _reset_landslide_impact() -> void:
	_last_landslide_impact = Simulation.NONE
	_unread_landslides = 0
	hud.set_landslide_impact_count(0)

func _on_crystal_excavated(cell: Vector2i) -> void:
	# Do not discover anything: an excavation contact reports only its own
	# already-visible cell, never pre-placed piles or survey results.
	if world.visible and (not sim.fog_enabled or sim.revealed.has(cell)):
		_last_crystal_contact = cell

func _on_depot_crystal_delivered(cell: Vector2i) -> void:
	if not paused and world.visible and not graphics_menu.visible and not (_evacuation_dialog.visible or _name_dialog.visible) and not _quit_dialog.visible \
			and (not sim.fog_enabled or sim.revealed.has(cell)):
		world.announce_depot_crystal_receipt(cell)

func _has_crystal_contact() -> bool:
	return _last_crystal_contact != Simulation.NONE and not sim.finished and not sim.failed \
		and (not sim.fog_enabled or sim.revealed.has(_last_crystal_contact)) \
		and int(sim.piles.get(_last_crystal_contact, {}).get("crystal", 0)) > 0

# Goal framing is a player choice. An unrevealed craft or a hidden support
# tile must never be discoverable by clicking the desk or pressing its key.
const LakeOfFireMap := preload("res://missions/lake_of_fire.gd")

func _surveyed_lake_detour() -> Vector2i:
	if current_id != "m22" or sim.base != LakeOfFireMap.STORE or not sim.stored_crystal_goal or sim.finished or sim.failed:
		return Simulation.NONE
	# Two map lookups per bank, not a path search every idle frame. Do not mark
	# a far gate when the first northern gallery is still sealed.
	for i in LakeOfFireMap.NORTH.size():
		var gate: Vector2i = LakeOfFireMap.NORTH[i]
		var bridge: Vector2i = LakeOfFireMap.SOUTH[i]
		if not sim.revealed.has(gate):
			return Simulation.NONE
		match str(sim.cells.get(gate, "")):
			"wall":
				if sim.revealed.has(bridge) and sim.cells.get(bridge) == "lava":
					return gate
				return Simulation.NONE
			"floor", "rubble":
				continue
			_:
				return Simulation.NONE
	return Simulation.NONE

func _visible_field_goal() -> Vector2i:
	if sim.finished or sim.failed:return Simulation.NONE
	if current_id in ["t02","t04","t05",Campaign.CARRIER_PRACTICE_ID] and world.lesson_display_cell!=Simulation.NONE:
		var marker:Vector2i=world.lesson_display_cell
		if sim.cells.has(marker) and (not sim.fog_enabled or sim.revealed.has(marker)):return marker
	if current_id=="m06" and not sim.recovered_vehicle and sim.revealed.has(sim.recover_cell):
		# Once aboard, the object is no longer at the original wall. Frame
		# the moving found rig rather than an empty parking cell.
		for w in sim.workers:
			if w.get("recovery_rig",false) and w.state=="recovery_return":
				return w.cell if sim.revealed.has(w.cell) else Simulation.NONE
		return sim.recover_cell
	if current_id in ["m10","m20"] and not sim.recovered_hq and sim.hq_cell!=Simulation.NONE and sim.revealed.has(sim.hq_cell):
		return sim.hq_cell
	if current_id=="m09" and sim.recover_cell!=Simulation.NONE and sim.revealed.has(sim.recover_cell):
		return sim.recover_cell
	if current_id=="m18" and sim.base==Vector2i(3,8) and _oresome_repair_stage()!="":
		return Vector2i(2,8)
	if current_id=="m21" and sim.base==Vector2i(3,8) and _air_repair_stage() in ["rubble","road"]:
		return Vector2i(2,8)
	if current_id == "m22":return _surveyed_lake_detour()
	return Simulation.NONE

func _reset_home_cycle()->void:
	_home_cycle_order.clear()
	_home_cycle_target.clear()
	_home_cycle_pose.clear()

func _home_camera_pose()->Array:
	return [world.camera_navigation_serial,world.view_mode,world.pan,world.orbit,world.zoom,world.top_camera_elevation,world.focus_cells]

func _home_cycle_targets()->Array:
	var targets:Array=[]
	var known:Array[Vector2i]=[]
	for cell:Vector2i in sim.structures:
		if (sim.fog_enabled and not sim.revealed.has(cell)) or not sim.structures[cell].kind in Simulation.BUILDINGS or sim.structures[cell].kind=="energy_fence":continue
		known.append(cell)
	# A relocated depot is the primary now, not its historical coordinate.
	known.sort_custom(func(a:Vector2i,b:Vector2i):return a.y<b.y if a.y!=b.y else a.x<b.x)
	if known.has(sim.base) and sim.structures[sim.base].kind=="tool_store":
		known.erase(sim.base)
		known.push_front(sim.base)
	for cell in known:targets.append({"kind":"building","cell":cell})
	if not targets.is_empty():return targets
	# No known HQ: never jump to a concealed base. Worker identity, not
	# moving position, determines stable order; no hidden/stowed units.
	for i in sim.workers.size():
		var w:Dictionary=sim.workers[i]
		if w.state in ["evacuated","carrier_stowed"] or w.get("shield",100)<=0 or (sim.fog_enabled and not sim.revealed.has(w.cell)):continue
		targets.append({"kind":"crew","index":i})
	return targets

func _focus_home_cycle()->void:
	if current_id.is_empty() or not world.visible or not hud.visible or menu.visible or pause_menu.visible or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or is_instance_valid(hud._homecoming) or sim.finished or sim.failed:return
	var targets:=_home_cycle_targets()
	if targets.is_empty():
		_reset_home_cycle()
		return
	# Any manual pan/zoom/orbit or new/removed known object restarts at
	# the current primary. A worker walking does not restart the cycle.
	var previous:int=-1
	if targets==_home_cycle_order and _home_camera_pose()==_home_cycle_pose:
		previous=targets.find(_home_cycle_target)
	_home_cycle_order=targets.duplicate(true)
	_home_cycle_target=targets[(previous+1)%targets.size()].duplicate(true)
	_cancel_follow_hold()
	if _home_cycle_target.kind=="building":
		world.focus_surveyed_goal(_home_cycle_target.cell)
	else:
		world.focus_cell(sim.workers[_home_cycle_target.index].cell,7.)
	_home_cycle_pose=_home_camera_pose()

func _focus_field_goal() -> void:
	if paused or not world.visible or not hud.visible or menu.visible or pause_menu.visible or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible:return
	var target:=_visible_field_goal()
	if target!=Simulation.NONE:
		_reset_home_cycle()
		# This is an explicit inspection request, not an automatic camera pull.
		# View the M09 vehicle down its already surveyed approach corridor.
		if current_id=="m09":world.focus_cell(target,6.4,-1.4)
		elif current_id in ["m06","m10","m20"]:world.focus_surveyed_goal(target)
		else:world.focus_cell(target,8.5)

func _focus_last_crystal() -> void:
	if not world.visible or not hud.visible or menu.visible or pause_menu.visible or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible:
		return
	if hud.can_focus_crystal() and _has_crystal_contact():
		world.focus_cell(_last_crystal_contact, 6.5)

func _notification(what: int) -> void:
	if what not in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_GO_BACK_REQUEST] or not is_node_ready() or not is_instance_valid(world) or not world.touch_enabled:return
	# Back cancels an explicitly armed one-shot touch command first. Capture
	# it before clearing contacts/mode, then preserve the existing modal
	# priority. Backgrounding must still pause and save regardless of mode.
	var touch_action_armed:bool=world.touch_mode!="tap"
	world.cancel_touch()
	world.touch_mode="tap"
	_cancel_follow_hold()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _name_dialog.visible:_cancel_worker_name()
		elif _quit_dialog.visible:
			_quit_dialog.hide()
			_quit_dialog.canceled.emit()
		elif _evacuation_dialog.visible:
			_evacuation_dialog.hide()
			_evacuation_dialog.canceled.emit()
		elif graphics_menu.visible:
			if not graphics_menu.close_touch_popup():_close_graphics()
		elif pause_menu.visible:
			if pause_menu.confirming_restart:pause_menu._restart_prompt(false)
			else:_close_pause_menu()
		elif hud.touch_camera_menu_open():hud._touch_camera_menu.get_popup().hide()
		elif menu.visible and menu._page!="home":menu._back_from_page()
		elif world.visible and touch_action_armed:
			hud.set_touch_actions("tap",world.view_mode!="top",world.crew_box_enabled and not paused and not sim.failed and not sim.finished)
		elif world.visible:
			var back:=InputEventKey.new()
			back.keycode=KEY_ESCAPE
			back.pressed=true
			_unhandled_key_input(back)
		else:_confirm_quit()
		return
	if world.visible and not sim.finished and not sim.failed:
		_open_pause_menu()
		_save_current_mission()
		paused=true
		world.animation_paused=true
		_update_speed_label()
		_sync_mine_ambience()

const TouchHelp=preload("res://game/touch_help.gd")
const TouchSafeArea=preload("res://game/touch_safe_area.gd")
var _touch_safe_rect:=Rect2()
var _touch_safe_canvas:=Rect2()
var _touch_safe_poll:=0.0
var _touch_pause_overlay_key:Array=[]

func _refresh_touch_safe_area()->void:
	if not world.touch_enabled:return
	var canvas:=get_viewport().get_visible_rect()
	var safe:=TouchSafeArea.current(get_viewport())
	if safe==_touch_safe_rect and canvas==_touch_safe_canvas:return
	_touch_safe_rect=safe
	_touch_safe_canvas=canvas
	world.touch_safe_rect=safe
	hud.set_touch_safe_rect(safe,canvas)
	radar.set_touch_safe_rect(safe)
	menu.set_touch_safe_rect(safe)
	pause_menu.set_touch_safe_rect(safe,canvas)
	graphics_menu.set_touch_safe_rect(safe,canvas)

func _process(delta: float) -> void:
	if world.touch_enabled:
		_touch_safe_poll-=delta
		if _touch_safe_poll<=0.0 or get_viewport().get_visible_rect()!=_touch_safe_canvas or "--touch-test" in OS.get_cmdline_user_args():
			_touch_safe_poll=.25
			_refresh_touch_safe_area()
		world.touch_modal=not hud.visible or menu.visible or pause_menu.visible or graphics_menu.visible or _name_dialog.visible or _evacuation_dialog.visible or _quit_dialog.visible or is_instance_valid(hud._homecoming) or hud.touch_camera_menu_open()
		if world.touch_modal:
			world.cancel_touch()
			world.touch_mode="tap"
		hud.set_touch_actions(world.touch_mode,world.view_mode!="top",world.crew_box_enabled and not paused and not sim.failed and not sim.finished)
	if current_id.is_empty() or not world.visible:
		_touch_pause_overlay_key.clear()
		return
	var modal: bool = graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible
	if not paused and not modal:
		sim.advance(delta * BASE_GAME_PACE * speed, _tick_follow_hold if _follow_held_key != KEY_NONE else Callable())
	if world.crew_box_enabled and (modal or paused or sim.finished or sim.failed):
		world.clear_crew_box()
	world.orbit_input_blocked = modal or pause_menu.visible
	world.animation_paused = modal or paused
	# The opaque Android expedition pause panel owns all field interaction.
	# Its first frame (and any state/layout change) still synchronizes the
	# full scene. Repeating identical terrain/actor/lighting work while the
	# simulation cannot advance only wastes CPU/battery. Quick pause on the
	# uncovered field, graphics edits, dialogs and desktop remain unchanged.
	if world.touch_enabled and paused and pause_menu.visible and not modal and not sim.finished and not sim.failed and not _power_arrival.active():
		var overlay_key:Array=[current_id,sim.elapsed_ticks,sim.message,world.camera_navigation_serial,_touch_safe_rect,_touch_safe_canvas,pause_menu.reading_brief,pause_menu.confirming_restart]
		if overlay_key==_touch_pause_overlay_key:return
		_touch_pause_overlay_key=overlay_key
	else:_touch_pause_overlay_key.clear()
	_sync_mine_ambience()
	_update_fog()
	_sync_found_notices()
	_sync_threat_notices()
	_sync_mine_foley(delta)
	var crystal_contact := _has_crystal_contact()
	if not crystal_contact:
		_last_crystal_contact = Simulation.NONE
	hud.set_crystal_contact(crystal_contact)
	hud.set_field_goal_available(_visible_field_goal()!=Simulation.NONE)
	world.render(sim,delta)
	if _power_arrival.active():
		if sim.finished:
			_power_arrival.present(world,0. if paused or modal else delta)
		else:
			_power_arrival.clear()
	hud.defer_win_report(_power_arrival.active())
	light_rig.render(sim,world.terrain_revision())
	construction.render(sim)
	loose_resources.render(sim)
	var radar_dir:Vector3=-world.cam.global_basis.z
	var radar_focus:Vector3=world.center+world.pan if world.view_mode=="top" else world.cam.position
	radar.set_camera_pose(Vector2(radar_focus.x,radar_focus.z),Vector2(radar_dir.x,radar_dir.z))
	radar.render(sim, 0.0 if paused or modal or pause_menu.visible else delta)
	_sync_structure_inspection()
	hud.render(sim)
	if sim.finished and not _last_finished:
		_last_finished = true
		_arrival_win_sound=_power_arrival.active()
		if not _arrival_win_sound:_play_effect(1)
		var crew_changed:bool=crew_service.settle(sim.workers)
		if Campaign.PLAYABLE.has(current_id) and not completed.has(current_id):
			_opened_by_report=Campaign.opened_by_victory(completed,current_id)
			completed.append(current_id)
			hud.set_opened_campaign_missions(_opened_by_report.map(func(id):return Campaign.entry(id,completed).title))
			crew_changed=true
		var best_changed:=false
		if _record_live_attempt and Campaign.PLAYABLE.has(current_id) and current_id.begins_with("m") and sim.elapsed_ticks>0 and sim.elapsed_ticks<int(best_mission_ticks.get(current_id,Simulation.MAX_ELAPSED_TICKS+1)):
			best_mission_ticks[current_id]=sim.elapsed_ticks
			best_changed=true
		var result_changed:=false
		if _record_live_attempt and Campaign.PLAYABLE.has(current_id) and current_id.begins_with("m") and not sim.failed:
			var earned:=CampaignResult.capture(sim)
			if CampaignResult.valid(earned):
				last_mission_results[current_id]=earned
				result_changed=true
		var practice_changed:=false
		if _record_live_attempt and not sim.failed and Campaign.practice_parent(current_id)!="" and not completed_practices.has(current_id):
			completed_practices.append(current_id)
			practice_changed=true
		if crew_changed or best_changed or result_changed or practice_changed:_save_progress()
		if current_id == "m25":
			hud.show_campaign_finale(sim.crystals if sim.stored_crystal_goal else -1)

	if _arrival_win_sound and not _power_arrival.active():
		_arrival_win_sound=false
		_play_effect(1)

func _reset_power_arrival()->void:
	_power_arrival.clear()
	_arrival_win_sound=false
	hud.defer_win_report(false)

func _input(event: InputEvent) -> void:
	# A GUI control can consume key-up, so release an existing latch here.
	if event is InputEventKey and not event.pressed and event.keycode == _follow_held_key:
		_cancel_follow_hold()

func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(hud._homecoming):
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if _name_dialog.visible:
		if event.keycode==KEY_ESCAPE:_cancel_worker_name()
		get_viewport().set_input_as_handled()
		return
	if _evacuation_dialog.visible or _quit_dialog.visible:
		get_viewport().set_input_as_handled()
		return
	if graphics_menu.visible:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_F10:
			_close_graphics()
			get_viewport().set_input_as_handled()
		return
	if pause_menu.visible:
		if pause_menu.reading_brief:
			match event.keycode:
				KEY_ESCAPE, KEY_F4:_close_pause_menu()
				KEY_PAGEUP, KEY_UP:pause_menu.scroll_brief(-1)
				KEY_PAGEDOWN, KEY_DOWN:pause_menu.scroll_brief(1)
			get_viewport().set_input_as_handled()
			return
		if pause_menu.confirming_restart:
			if event.keycode == KEY_ESCAPE:pause_menu._restart_prompt(false)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE:
			_close_pause_menu()
		elif event.keycode == KEY_F10:
			_open_graphics()
		elif event.keycode == KEY_F4:_open_field_brief()
		elif event.keycode == KEY_F5 and not pause_menu._save.disabled:
			_save_from_pause_menu()
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_F10:
		_open_graphics()
		get_viewport().set_input_as_handled()
		return
	if not world.visible:
		return
	if event.keycode==KEY_ESCAPE and _terrain_card_cell!=Simulation.NONE:
		_close_terrain_card()
		get_viewport().set_input_as_handled();return
	if event.keycode==KEY_ESCAPE and world.truck_load_aim:
		_clear_truck_load();_sync_structure_inspection();get_viewport().set_input_as_handled();return
	if event.keycode == KEY_F6 or (event.keycode==KEY_ESCAPE and hud.keyboard_desk_open()):
		hud.toggle_keyboard_desk()
		get_viewport().set_input_as_handled()
		return
	if _power_arrival.active() and event.keycode in [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER]:
		_power_arrival.clear()
		_process(0.)
		get_viewport().set_input_as_handled()
		return
	if world.view_mode != "top" and event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_Z, KEY_X]:
		if not paused and not _stationary_mining_aim and get_viewport().gui_get_focus_owner() == null:
			_follow_cursor_input(event.keycode)
		get_viewport().set_input_as_handled()
		return
	if event.keycode == KEY_ESCAPE:
		if _stationary_mining_aim:
			_set_stationary_aim(false)
			sim.message = "Выбор породы отменён."
			_sync_structure_inspection()
			hud.render(sim)
		else:
			if sim.is_selected_driller_held(_selected_miner) or sim.is_classic_worker_held(_selected_miner):
				_release_selected_holds()
				_selected_miner=-1
				_sync_structure_inspection();hud.render(sim)
			_open_pause_menu()
	elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		_open_worker_name()
	elif event.keycode == KEY_SPACE:
		_time_action("pause")
	elif event.keycode == KEY_F4:
		_open_field_brief()
	elif event.keycode == KEY_F9:
		_focus_field_goal()
	elif event.keycode == KEY_HOME:
		_focus_home_cycle()
	elif event.keycode == KEY_TAB:
		_reset_home_cycle()
		world.cycle_camera_worker()
	elif event.keycode == KEY_G:
		hud.select_mode("collect")
	elif event.keycode == KEY_T:
		hud.select_mode("vehicle_truck")
	elif event.keycode == KEY_B:
		hud.select_mode("docks")
	elif event.keycode == KEY_V:
		hud.select_mode("vehicle_rider")
	elif event.keycode == KEY_F:
		hud.select_mode("energy_fence")
	elif event.keycode == KEY_H:
		hud.select_mode("reinforce")
	elif event.keycode == KEY_M:
		_view_action("radar")
	elif event.keycode == KEY_U:
		_view_action("crew_vitals")
	elif event.keycode >= KEY_F1 and event.keycode <= KEY_F3:
		_view_action(["top","shoulder","eye"][event.keycode - KEY_F1])
	elif event.keycode == KEY_F8:
		_focus_active_rockfall()
	elif event.keycode == KEY_F5:
		_save_current_mission()
	elif event.keycode == KEY_R:
		_reset()
	elif event.keycode >= KEY_1 and event.keycode <= KEY_9:
		hud.select_mode(TOOLS[event.keycode - KEY_1])
	else:
		return
	get_viewport().set_input_as_handled()

func _start(id: String) -> void:
	if _campaign_read_blocked:return
	var entry := Campaign.entry(id, completed)
	if entry.is_empty() or not entry.ready or not entry.unlocked:
		return
	current_id = id
	_reset()
	menu.hide()
	world.show()
	hud.show()

func _show_report_list() -> void:
	var entry := Campaign.entry(current_id, completed)
	var focus_lesson:=Campaign.practice_parent(current_id)
	if focus_lesson=="" and sim.finished and not sim.failed and Campaign.lesson_has_practice(current_id):
		focus_lesson=current_id
	_show_menu("mission" if entry.get("kind", "mission") == "mission" else "training",focus_lesson)

func _show_menu(report_page: String = "",focus_lesson:String="") -> void:
	_close_terrain_card()
	_reset_home_cycle()
	_release_selected_holds()
	_primary_store_to_keep=Simulation.NONE
	_evacuation_dialog.ok_button_text="Телепортировать"
	_loaded_to_return=-1
	_clear_truck_load()
	_reset_power_arrival()
	world.clear_crew_box()
	_cancel_follow_hold()
	_evacuation_dialog.hide()
	_name_dialog.hide();_name_index=-1
	_building_to_return = Simulation.NONE
	_evacuation_index = -1
	pause_menu.hide()
	world.hide()
	_sync_mine_ambience()
	_sync_mine_foley(0.0)
	_sound.stop()
	_rumble.stop()
	_stop_action_audio()
	hud.hide()
	radar.hide()
	menu.show()
	menu.set_advanced_practice_resume(not _practice_slot(Campaign.ADVANCED_PRACTICE_ID).is_empty(),
		not _practice_slot(Campaign.LASER_PRACTICE_ID).is_empty(), not _practice_slot(Campaign.BELT_PRACTICE_ID).is_empty(),
		not _practice_slot(Campaign.CRUSHER_PRACTICE_ID).is_empty(), not _practice_slot(Campaign.POWER_PRACTICE_ID).is_empty(),
		not _practice_slot(Campaign.POWER_RESERVE_PRACTICE_ID).is_empty(), not _practice_slot(Campaign.DRILL_RELAY_PRACTICE_ID).is_empty(),
		not _practice_slot(Campaign.SLUG_PRACTICE_ID).is_empty(), not _practice_slot(Campaign.CARRIER_PRACTICE_ID).is_empty())
	var slot := _valid_slot()
	var title := "" if slot.is_empty() else str(Campaign.entry(slot.mission_id, completed).title)
	if not slot.is_empty() and slot.mission_id in completed:
		title += " · уже пройдена"
	menu.set_campaign_profile_blocked(_campaign_read_blocked)
	menu.set_continue_available(not slot.is_empty() and not _campaign_read_blocked, title)
	# Home selects its initial keyboard focus from the just-validated slot.
	_refresh_campaign_slots()
	menu.show_campaign(Campaign.catalog(completed), completed.duplicate(), MissionSave.checkpoint_ids(Campaign.PLAYABLE.keys(),_campaign_path(MissionSave.SLOT),_campaign_path(MissionSave.CHECKPOINT_DIR)), report_page, _opened_by_report if report_page=="mission" else [], best_mission_ticks,last_mission_results,completed_practices.duplicate(),focus_lesson)

func _open_pause_menu() -> void:
	_touch_pause_overlay_key.clear()
	_clear_truck_load()
	world.clear_crew_box()
	_cancel_follow_hold()
	if not world.visible or pause_menu.visible or graphics_menu.visible:
		return
	_was_paused_before_menu = paused
	paused = true
	world.animation_paused = true
	world.orbit_input_blocked = true
	_update_speed_label()
	var entry := Campaign.entry(current_id,completed)
	var title := str(entry.get("title","Deep Shift"))
	pause_menu.open(title,(Campaign.PLAYABLE.has(current_id) or PRACTICE_SLOTS.has(current_id)) and not sim.finished and not sim.failed,not hud._field_briefing.is_empty() and not sim.finished and not sim.failed)
	_sync_mine_ambience()
	_sync_mine_foley(0.0)

func _open_field_brief()->void:
	if not world.visible or not hud.visible or hud._field_briefing.is_empty() or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or sim.finished or sim.failed:return
	if not pause_menu.visible:_open_pause_menu()
	var brief: String = hud._field_briefing
	var abandoned:Vector2i=sim.resource_priority.get("found_scout_pilot",Simulation.NONE)
	if current_id=="m07" and abandoned!=Simulation.NONE and sim.has_independent_driver_request(abandoned):
		brief+="\n\nНа дальнем берегу найден пустой Tunnel Scout. Выберите его без шахтёра и запросите пилота. Пилоту нужен сухой проход к машине; если свободного пилота нет, понадобится запитанная телеплощадка для обучения. Поиски пропавшего ещё не закончены."
	if sim.lava_field_pusher():
		brief+="\n\nЧтобы прикрыть добычу, отправьте свободного шахтёра на склад кнопкой «Взять толкатель». Дайте ему позицию перед приближающимся лавовым монстром на сухом подходе. При тревоге шахтёр ненадолго оттолкнёт его; по руслу лавы преследовать нельзя. Монстр может вернуться. Для спасения кристалла его всё равно нужно забрать и увезти."
	if sim.ice_field_pusher():
		brief+="\n\nДля сопровождения выберите свободного пешего шахтёра и отправьте его на склад кнопкой «Взять толкатель». Разместите его между носильщиком и приближающимся ледяным монстром, затем включите оборонную тревогу. Импульс ненадолго оттолкнёт монстра, но не принесёт кристаллов и не заменит поиски транспорта."
	if current_id=="m09" and sim.resource_priority.has("fence_spans"):
		brief+="\n\nПодход к складу можно защитить без тревоги. Постройте электростанцию и закажите секцию ограды (F, 2 руды). Шахтёр принесёт её со склада. Оставьте одну свободную клетку по прямой между секцией и запитанным зданием или второй секцией: поле включится после доставки."
	if current_id=="m11" and sim.resource_priority.has("depot_quarry_kit"):
		brief+="\n\nНа исходном берегу 16 кристаллов, четыре спрятаны за твёрдой породой. Улучшите склад и обучите шахтёра. Для сухого маршрута не нужна ни лодка, ни новая постройка. Добытое нужно доставить: цель — 15 на складе."
	if current_id=="m08" and sim.resource_priority.has("depot_quarry_kit"):
		brief+="\n\nЮжный отсек можно открыть и обычным буром. Для задания с зарядом вызовите уже обученного шахтёра или отправьте одного на курс на складе второго уровня. Специалист заберёт комплект на складе и сам отнесёт к стене. Прибытие подкрепления не считается находкой."
	if sim.resource_priority.has("ice_pickup_watch"):
		brief+="\n\nЕсли ледяной монстр уже тянется к кристаллу, команда не отправит за ним пешего сборщика. Самосвал может забрать добычу; личный приказ выбранному шахтёру остаётся на ваш риск."
	if sim.resource_priority.has("northwest_salvage"):
		brief+="\n\nНа северо-западе лава уже идёт к жиле. Отправьте бурильщика и носильщиков, пока там есть сухая рабочая площадка. Кристаллы, оставшиеся на площадке, утонут; вынесенные с неё можно доставить позже."
	if sim.resource_priority.has("lava_pocket_seam"):
		brief+="\n\nЕсли у почти выработанной жилы заметен сильный жар, можно отменить бурение и вынести уже добытые кристаллы. Последняя порция откроет горячую полость; не оставляйте людей и добычу на пути лавы."
	if sim.resource_priority.has("air_ice_braces"):
		brief+="\n\nК северу от штаба две грани прочной породы осыпаются на проход. Укрепите каждую отдельно. Если завал уже возник, крепь не расчистит его: оставьте шахтёру с лопатой отдельный приказ."
	if sim.resource_priority.get("air_raiders_port",false):
		brief+="\n\nПополнение: вызовите шахтёра через действующий порт со свободным выходом. Запитанная станция воздуха обеспечивает десять человек; для большего экипажа понадобится ещё одна. Пока сеть оборвана, следите за остатком воздуха."
	if current_id=="m25":
		var loose:int=preload("res://missions/rocky_horror.gd").visible_cache_stock(sim)
		if loose>0:brief+="\n\nДальняя пещера: на открытом полу видно %d ЭК. Их можно забирать без бурения. В запасе склада они появятся только после разгрузки."%loose
	if sim.resource_priority.get("finale_cavern_patrol",false):brief+="\n\nВ дальней пещере замечены каменные монстры. Собирайте кристаллы самосвалами и прикрывайте колонну, пока груз не уехал."
	if sim.resource_priority.get("finale_crew_port",false):
		brief+="\n\nОтряд сопровождения: вызовите свободных шахтёров со склада или телеплощадки. Одна запитанная станция воздуха обслуживает до десяти человек, включая водителей. Пешие шахтёры могут добывать кристаллы или взять на складе толкатели для защиты колонны."
	if sim.resource_priority.has("basics_light_fleet"):
		brief+="\n\nНа запитанной телеплощадке можно заказать пустой бурильщик за 1 ЭК или самосвал за 2 ЭК. Каждой машине нужен свой водитель. Обучите водителей заранее: слизень может обесточить школу."
	if sim.resource_priority.has("basics_five_holes"):
		brief+="\n\nНа больших запасах слизни могут выйти из разных разведанных нор одновременно. Следите за подходами к электростанции: если один слизень ушёл, другие ещё могут быть рядом."
	if sim.resource_priority.has("basics_belt_exchange"):
		brief+="\n\nДля отдельного часового с обычным двухместным поясом можно обменять бур на отпугиватель. Выберите обмен в карточке. На складе заменят только указанный инструмент; там же его можно обменять обратно."
	if sim.resource_priority.has("basics_sonic_belt"):
		brief+="\n\nНа посту у слизней полезен отпугиватель на поясе. Возьмите комплект в карточке шахтёра до выхода, затем укажите место обычной командой «Отпугнуть слизня». Без комплекта шахтёр сначала вернётся на склад."
	if sim.resource_priority.has("frozen_grid_reserve"):
		brief+="\n\nЭлектростанции нужен запас: последний потраченный ЭК отключает сеть и подачу воздуха. Кристалл в породе, куче или кузове ещё не на складе. Можно добыть запас до стройки; уже работающий транспорт не останавливается при отключении базы."
	if sim.resource_priority.get("frozen_truck_fleet",false):
		brief+="\n\nСамосвал может подбирать кристаллы рядом с ледяным монстром. Для отдельной машины нужны работающая станция воздуха, запитанная телеплощадка и 2 кристалла; затем назначьте обученного водителя. Транспорт покупать необязательно."
		if sim.resource_priority.get("frozen_digger_partner",false):
			brief+=" При действующей электростанции можно отдельно заказать пустой Small Digger за 1 кристалл. Для работы в паре назначьте второго водителя: один бурит проход, другой вывозит добычу."
	if sim.resource_priority.has("lava_truck_contact"):
		brief+="\n\nЕсли лавовый монстр подошёл, не оставляйте самосвал на месте. Уведите его правой кнопкой мыши: удар повреждает корпус и вызывает тревогу. Прочность видна в карточке машины."
	if sim.resource_priority.get("finale_truck_fleet",false):
		brief+="\n\nДальние залежи можно вывозить несколькими самосвалами. На запитанной телеплощадке при работающей станции воздуха закажите пустые машины (по 2 кристалла); каждой назначьте своего водителя. Кристаллы в кузове ещё не поступили на склад."
	if sim.resource_priority.get("lava_truck_fleet",false):
		brief+="\n\nДо вскрытия восточных залежей можно подготовить несколько пустых самосвалов. Закажите машины на запитанной телеплощадке при работающей станции воздуха (2 кристалла каждая). Назначьте отдельного водителя каждой машине."
	if sim.resource_priority.get("eastern_lava_chamber",false):
		brief+="\n\nВ открытой восточной пещере спят лавовые монстры. Выберите, кого послать за кристаллами: приблизившись, шахтёр или машина может разбудить ближайшего монстра. Если не хотите отправлять туда носильщиков, выключите автосбор."
	if sim.resource_priority.get("staged_digger",false):
		brief+="\n\nНа севере и юге есть кристаллические жилы. Обучите водителя на станции воздуха и закажите Small Digger на запитанной телеплощадке (2 руды и 1 кристалл). У открытой грани в виде из кабины нажмите ↑ в режиме бурения. Четыре порции упадут на пол: их ещё нужно доставить."
	if sim.resource_priority.get("field_crystal_intake",false):
		brief+="\n\nДоставка кристаллов: пока доступной электростанции нет, пешие шахтёры несут кристаллы на склад. Когда она построена, они несут новую добычу прямо на электростанцию."
		if current_id in ["m18","m21"]:brief+=" Доставленный кристалл не восстанавливает разорванный энергопуть: для подачи воздуха нужно соединить штаб."
	if current_id=="t03" and sim.require_building==Simulation.TRAINING_POWER_UPGRADE_GOAL and sim._has_powered_building("power_station") and not sim._has_powered_building("power_station",2) and not sim._has_powered_building("teleport_pad"):
		if not sim.structures.values().any(func(b):return b.kind=="teleport_pad") and not sim.construction_sites.values().any(func(site):return site.kind=="teleport_pad"):
			brief = "Как вернуть площадку\nНовая площадка стоит 8 руды. Оставьте ещё 5 на улучшение станции, если нет блока. Саму новую площадку улучшать не нужно.\n\nНе хватает руды на оба здания? Площадка проводит ток и может заменить дорожку: сначала проложите к станции временный обход (2). Выберите старую дорожку (1): если «Разобрать» доступно, верните 2 руды и поставьте туда площадку (4). Когда она заработает, разберите лишние дорожки обхода.\n\n" + brief
	# The live status strip is not the whole win condition. In a saved game
	# use its restored objective, not the current campaign catalogue's rules.
	var campaign_goal:bool=current_id.begins_with("m") and Campaign.PLAYABLE.has(current_id)
	var candidate:=_reinforcement_forecast() if campaign_goal else ""
	if not candidate.is_empty():brief=candidate+"\n\n"+brief
	pause_menu.show_brief(TouchHelp.present(brief),hud.field_objective if campaign_goal else "",_brief_progress() if campaign_goal else "")

func _brief_progress()->String:
	var lines:=PackedStringArray()
	if sim.goal>0:
		lines.append(("На складе: %d/%d крист." % [sim.crystals,sim.goal]) if sim.stored_crystal_goal else ("Доставлено: %d/%d крист." % [sim.delivered_crystals,sim.goal]))
	if sim.rescue_goal>0:lines.append("Найдено: %d/%d." % [sim.rescued,sim.rescue_goal])
	if sim.water_rescue_goal>0:lines.append("Переправлено: %d/%d." % [sim.water_rescued,sim.water_rescue_goal])
	if sim.recovered_hq:lines.append("Штаб найден.")
	if current_id in ["m11","m12","m19"] and sim.rescue_goal==0 and sim.water_rescue_goal==0 and sim.rescued>0:
		var extra:="Дополнительно: найдено шахтёров — %d." % sim.rescued
		if sim.water_rescued>0:extra=extra.trim_suffix(".")+"; по воде — %d." % sim.water_rescued
		lines.append(extra)
	return "\n".join(lines)


func _close_pause_menu() -> void:
	_touch_pause_overlay_key.clear()
	if not pause_menu.visible:
		return
	pause_menu.hide()
	paused = _was_paused_before_menu
	world.animation_paused = paused
	world.orbit_input_blocked = false
	_update_speed_label()
	_sync_mine_ambience()

func _save_from_pause_menu() -> void:
	var saved := _save_current_mission()
	pause_menu.set_status("Сохранено." if saved else "Не удалось сохранить.",saved)

func _on_window_close_requested() -> void:
	# Don't leave a destructive in-mission prompt underneath the exit confirmation.
	if _name_dialog.visible:
		_cancel_worker_name()
		_confirm_quit.call_deferred()
		return
	if _evacuation_dialog.visible:
		_primary_store_to_keep=Simulation.NONE
		_evacuation_dialog.ok_button_text="Телепортировать"
		_building_to_return = Simulation.NONE
		_evacuation_index = -1
		_evacuation_dialog.hide()
		_confirm_quit.call_deferred()
		return
	_confirm_quit()

func _confirm_quit() -> void:
	if _quit_dialog.visible:
		return
	_cancel_follow_hold()
	_quit_dialog.dialog_text = "Выйти из Deep Shift?\nНесохранённые изменения пропадут." if world.visible else "Закрыть Deep Shift?"
	if _profile_unwritten:
		_quit_dialog.dialog_text = "Профиль не записан. При выходе изменения\nпрогресса и экипажа будут потеряны.\nОтмените выход, чтобы повторить запись."
	_quit_dialog.popup_centered(Vector2i(442,176) if _profile_unwritten else Vector2i(372,142))
	_quit_dialog.get_cancel_button().grab_focus()
	if world.visible:
		world.orbit_input_blocked = true
		world.animation_paused = true
		_sync_mine_ambience()
		_sync_mine_foley(0.0)

func _close_quit_modal() -> void:
	if _quit_dialog.visible or not world.visible:
		return
	world.orbit_input_blocked = pause_menu.visible or graphics_menu.visible
	world.animation_paused = paused or graphics_menu.visible
	_sync_mine_ambience()
	if pause_menu.visible and not graphics_menu.visible:
		pause_menu.focus_continue()

func _style_confirmation(dialog: ConfirmationDialog) -> void:
	var palette := Theme.new()
	var brass := Color("#d7a260")
	var panel := _confirmation_plate(Color("#242523"), Color("#83654a"))
	panel.content_margin_left = 18.0
	panel.content_margin_right = 18.0
	panel.content_margin_top = 13.0
	panel.content_margin_bottom = 14.0
	var title_plate := panel.duplicate() as StyleBoxFlat
	title_plate.bg_color = Color("#3d332a")
	title_plate.expand_margin_top = 34.0
	palette.set_stylebox("embedded_border", "Window", title_plate)
	palette.set_stylebox("embedded_unfocused_border", "Window", title_plate)
	palette.set_color("title_color", "Window", brass)
	palette.set_stylebox("panel", "AcceptDialog", panel)
	palette.set_constant("buttons_min_height", "AcceptDialog", 34)
	palette.set_stylebox("normal", "Button", _confirmation_plate(Color("#3b2e24"), Color("#a27e57")))
	palette.set_stylebox("hover", "Button", _confirmation_plate(Color("#624935"), brass))
	palette.set_stylebox("pressed", "Button", _confirmation_plate(Color("#523422"), brass))
	var focus := _confirmation_plate(Color.TRANSPARENT, Color("#ace5cb"))
	focus.draw_center = false
	palette.set_stylebox("focus", "Button", focus)
	for state in ["font_color", "font_focus_color", "font_hover_color"]:
		palette.set_color(state, "Button", Color("#fff1d2"))
	palette.set_color("font_color", "Label", Color("#fff1d2"))
	dialog.theme = palette
	for button in [dialog.get_cancel_button(), dialog.get_ok_button()]:
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _confirmation_plate(fill: Color, edge: Color) -> StyleBoxFlat:
	var plate := StyleBoxFlat.new()
	plate.bg_color = fill
	plate.border_color = edge
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(3)
	plate.content_margin_left = 11.0
	plate.content_margin_right = 11.0
	return plate

func _open_graphics() -> void:
	_clear_truck_load()
	_cancel_follow_hold()
	if world.visible:
		world.orbit_input_blocked = true
	graphics_menu.open(graphics.snapshot())

func _close_graphics() -> void:
	graphics_menu.hide()
	world.orbit_input_blocked = pause_menu.visible
	if pause_menu.visible:
		pause_menu.focus_continue()

func _apply_graphics(values: Dictionary) -> void:
	graphics.set_preferences(values)
	if not graphics.snapshot().classic_selection_hold:sim.release_classic_worker()
	if not graphics.snapshot().context_terrain_card:_close_terrain_card()
	graphics.apply(get_window(), light_rig)
	world.orbit_speed_scale = float(graphics.snapshot().orbit_speed) / 100.0
	world.edge_pan_enabled = bool(graphics.snapshot().edge_pan)
	world.field_hints_enabled = bool(graphics.snapshot().field_hints)
	world.terrain_context_enabled=bool(graphics.snapshot().context_terrain_card)
	_sync_audio_mix()
	_apply_hud_scale()
	graphics_menu.show_result(graphics.save_preferences() == OK)

func _apply_hud_scale() -> void:
	var preference: String = graphics.snapshot().hud_scale
	hud.set_ui_scale(preference)
	radar.set_ui_scale(preference)

func _valid_slot() -> Dictionary:
	var slot := MissionSave.read_slot(_campaign_path(MissionSave.SLOT))
	if slot.is_empty() or not Campaign.PLAYABLE.has(slot.mission_id):
		return {}
	return slot

const ADVANCED_PRACTICE_SLOT := "user://advanced_practice.rrs"
const LASER_PRACTICE_SLOT := "user://laser_practice.rrs"
const BELT_PRACTICE_SLOT := "user://belt_practice.rrs"
const CRUSHER_PRACTICE_SLOT := "user://crusher_practice.rrs"
const PRACTICE_SLOTS := {
	Campaign.CARRIER_PRACTICE_ID: "user://carrier_practice.rrs",
	Campaign.SLUG_PRACTICE_ID: "user://slug_practice.rrs",
	Campaign.DRILL_RELAY_PRACTICE_ID: "user://drill_relay.rrs",
	Campaign.POWER_RESERVE_PRACTICE_ID: "user://power_reserve.rrs",
	Campaign.POWER_PRACTICE_ID: "user://power_bay.rrs",
	Campaign.ADVANCED_PRACTICE_ID: ADVANCED_PRACTICE_SLOT,
	Campaign.LASER_PRACTICE_ID: LASER_PRACTICE_SLOT,
	Campaign.BELT_PRACTICE_ID: BELT_PRACTICE_SLOT,
	Campaign.CRUSHER_PRACTICE_ID: CRUSHER_PRACTICE_SLOT,
}

func _practice_slot(id: String) -> Dictionary:
	if not PRACTICE_SLOTS.has(id):
		return {}
	var slot := MissionSave.read_slot(_campaign_path(PRACTICE_SLOTS[id]))
	if id == Campaign.POWER_RESERVE_PRACTICE_ID and not Campaign.is_power_reserve_slot(slot):
		return {}
	return slot if slot.get("mission_id", "") == id else {}

func _save_current_mission() -> bool:
	if _campaign_read_blocked:return false
	if not world.visible or sim.finished or sim.failed:
		return false
	if PRACTICE_SLOTS.has(current_id):
		var persisted := MissionSave.write_slot(current_id, sim, _campaign_path(PRACTICE_SLOTS[current_id]), world.manual_top_zoom(), _score_position(), world.manual_top_orbit(), world.liquid_flow_checkpoint(sim), world.industrial_motion_checkpoint(sim), _worker_names,world.manual_top_focus(),_pending_contact_checkpoint()) == OK
		var lesson := "урока «Продвинутые здания»"
		if current_id == Campaign.BELT_PRACTICE_ID:
			lesson = "урока о бурении"
		elif current_id == Campaign.POWER_RESERVE_PRACTICE_ID:
			lesson = "практики «Запас кристаллов»"
		elif current_id == Campaign.POWER_PRACTICE_ID:
			lesson = "урока о строительстве базы"
		elif current_id == Campaign.CRUSHER_PRACTICE_ID:
			lesson = "урока «Механизированное бурение»"
		elif current_id == Campaign.DRILL_RELAY_PRACTICE_ID:
			lesson = "практики «Эстафета буров»"
		elif current_id == Campaign.CARRIER_PRACTICE_ID:
			lesson = "урока о транспорте"
		elif current_id == Campaign.SLUG_PRACTICE_ID:
			lesson = "урока «Защита базы»"
		sim.message = "Практика сохранена отдельно. Продолжить можно из %s." % lesson if persisted else "Не удалось записать практику."
		hud.render(sim)
		return persisted
	if not Campaign.PLAYABLE.has(current_id):
		return false
	var outcome := MissionSave.save_checkpoint(current_id, sim, world.manual_top_zoom(), crew_service.checkpoint(), _score_position(), world.manual_top_orbit(), world.liquid_flow_checkpoint(sim), world.industrial_motion_checkpoint(sim), _worker_names,world.manual_top_focus(),_pending_contact_checkpoint(),_campaign_path(MissionSave.SLOT),_campaign_path(MissionSave.CHECKPOINT_DIR))
	var saved: bool = outcome.checkpoint_error == OK
	if saved:
		sim.message = "Вылазка сохранена. Можно продолжить из списка миссий."
	else:
		sim.message = "Не удалось записать сохранение."
	hud.render(sim)
	return saved

func _resume_current_mission() -> void:
	if _campaign_read_blocked:return
	var slot := _valid_slot()
	if not _restore_mission_slot(slot):
		menu.set_continue_available(false)

func _resume_mission_checkpoint(id: String) -> void:
	if _campaign_read_blocked:return
	if not menu.visible:
		return
	if PRACTICE_SLOTS.has(id):
		if not _restore_mission_slot(_practice_slot(id)):
			_show_menu()
		return
	if not Campaign.PLAYABLE.has(id):
		return
	var slot := MissionSave.read_checkpoint(id,_campaign_path(MissionSave.SLOT),_campaign_path(MissionSave.CHECKPOINT_DIR))
	if not _restore_mission_slot(slot):
		_show_menu()

func _restore_mission_slot(slot: Dictionary) -> bool:
	_release_selected_holds()
	if slot.is_empty() or (slot.get("mission_id") == Campaign.POWER_RESERVE_PRACTICE_ID and not Campaign.is_power_reserve_slot(slot)) or not MissionSave.restore(sim, slot):
		return false
	current_id = slot.mission_id
	_set_worker_names(slot.get("worker_names",{}))
	# A genuine older battery checkpoint may purchase newly refundable
	# buildings, but no receipt is ever inferred for existing structures.
	if current_id=="m16" and sim.battery_mode and sim.collect_piles and Campaign.mission(current_id).get("field_building_return",false):
		sim.resource_priority["field_building_return"]=true
	crew_service.resume(current_id,slot.get("service",{}),sim.workers)
	if crew_service.adopt_saved_names(_worker_names,sim.workers):_save_progress()
	# Missing name metadata from an older checkpoint can be filled from the
	# same live reserve identity, unless this sortie explicitly cleared it.
	for ix in crew_service.assigned:
		if _worker_names.has(ix) or crew_service.name_edits.has(ix):continue
		var prior_name:String=crew_service.name_of(crew_service.assigned[ix])
		if prior_name!="":_worker_names[ix]=prior_name
	world.set_worker_names(_worker_names)
	sim.rehydrate_stored_reserve_power(current_id == Campaign.POWER_RESERVE_PRACTICE_ID)
	# A logged discovery is not a fresh radio call on Continue.
	if sim.has_unseen_den_status():sim.message="Вылазка продолжена."
	if current_id == "m07" and sim.message == M07_HOVER_CLUE:
		sim.message = Campaign.mission("m07").objective
	# Not a save override: only the current authored training map has the loan.
	sim.set_training_rider_dock(Campaign.mission(current_id).get("training_rider_dock",Simulation.NONE) if current_id == "t04" and _matches_current_layout() else Simulation.NONE)
	# Slower drilling in these missions applies only to a fresh expedition. A checkpoint's
	# normalized live drill progress retains the tempo it was started with.
	if current_id not in ["m10", "m11", "m12", "m13", "m15", "m16", "m17", "m18", "m19", "m20", "m21", "m22", "m23", "m24", "m25", "t07", Campaign.DRILL_RELAY_PRACTICE_ID, Campaign.CRUSHER_PRACTICE_ID] and _matches_current_layout():
		sim.work_tempo = Campaign.tempo_for_mission(current_id)
	var entry := Campaign.entry(current_id, completed)
	var objective: String = entry.objective
	if current_id == "m04" and sim.require_building == "support_station" and sim.goal == 3:
		# Older local saves can contain the removed collection quota.
		sim.goal = 0
		sim._check_objective()
	if current_id == "m01" and not sim.stored_crystal_goal:
		objective = "Пробурите проход к складу. Доставьте 5 кристаллов." if _matches_current_layout() else "Пробурите северный проход к складу. Доставьте 5 кристаллов."
	elif current_id == "m03" and not sim.stored_crystal_goal:
		objective = "Доставьте 5 кристаллов."
		if sim.require_landslide_clear:
			objective = "Расчистите путь после обвала и доставьте 5 кристаллов."
	elif current_id == "m05":
		objective = "После обвала расчистите проход и доставьте %d кристаллов." % sim.goal if sim.require_landslide_clear else "Доставьте %d кристаллов. Укрепляйте стены, чтобы остановить осыпи." % sim.goal
	elif current_id == "m07" and sim.rescue_goal == 2:
		objective = "Найдите двух отрезанных шахтёров до исчерпания воздуха."
	elif current_id == "m10" and not sim.stored_crystal_goal:
		objective = "Найдите дежурного у безопасного штаба и доставьте 15 кристаллов."
	elif current_id == "m11" and not sim.stored_crystal_goal:
		objective = "Доставьте 15 кристаллов."
		if sim.water_rescue_goal > 0:
			objective = "Переправьте шахтёра на Rapid Rider и доставьте 15 кристаллов."
	elif current_id == "m12" and not sim.stored_crystal_goal:
		objective = "Доставьте 20 кристаллов."
	elif current_id == "m13" and not sim.stored_crystal_goal:
		objective = "Доставьте 20 кристаллов, пока есть воздух. Остерегайтесь каменного монстра."
	elif current_id == "m14" and not sim.stored_crystal_goal:
		objective = "Откройте пятерым шахтёрам путь к складу и доставьте 20 кристаллов до исчерпания воздуха."
	elif current_id in ["m15", "m16"] and not sim.stored_crystal_goal:
		objective = "Доставьте 25 кристаллов."
		if current_id == "m16":
			objective = "Соедините две группы шахтёров и доставьте 25 кристаллов."
	elif current_id == "m17" and not sim.stored_crystal_goal:
		objective = "Доставьте 30 кристаллов до исчерпания воздуха. Защитите склад от лавового монстра."
	elif current_id in ["m18", "m19"] and not sim.stored_crystal_goal:
		objective = "Доставьте 35 кристаллов."
	elif current_id in ["m21", "m22"] and not sim.stored_crystal_goal:
		objective = "Доставьте 40 кристаллов."
	elif current_id == "m23" and not sim.stored_crystal_goal:
		objective = "Доставьте 45 кристаллов."
	elif current_id == "m24" and not sim.stored_crystal_goal:
		objective = "Доставьте 45 кристаллов до исчерпания воздуха."
	elif current_id == "m25" and not sim.stored_crystal_goal:
		objective = "Доставьте 50 кристаллов."
	elif current_id == "t01" and sim.move_goal_cell == Vector2i(-1,-1):
		objective = "Отметьте зелёную жилу. Доставьте 1 кристалл на склад."
	elif current_id == "t02" and not sim.strict_tools:
		objective = "Пробурите доступную породу и доставьте кристалл на склад."
	elif current_id == "t03" and sim.require_building != Simulation.TRAINING_POWER_UPGRADE_GOAL:
		objective = "Улучшите склад и телеплощадку. Подключите электростанцию." if sim.classic_power else "Постройте энергопуть, электростанцию и подключённую телеплощадку."
	elif current_id=="t04" and sim.vehicle_lesson().is_empty():
		objective="Обучите водителя. Самосвалом доставьте минимум 2 ресурса."
	elif current_id=="t07" and not sim.classic_drill_relay():
		objective=Campaign.LEGACY_T07.objective
	elif current_id == "t05" and not sim.strict_explosives_training:
		objective = "Освободите проход через твёрдую стену и добудьте кристалл."
	var old_tools_lesson:bool=current_id=="t02" and sim.width==11 and sim.height==6 and sim.base==Vector2i(2,3) and sim.strict_tools and sim.required_tools==["drill","shovel","hammer"] and sim.cells.get(Vector2i(2,5))=="solid_rock"
	if (_matches_current_layout() or old_tools_lesson) and objective==entry.objective:
		var design:=Campaign.mission(current_id)
		hud.configure(entry.title,objective,design.get("field_intro",""),_continued_briefing(design.briefing),design.get("recovery_name",""))
	else:
		hud.configure(entry.title,objective,"",objective,Campaign.PLAYABLE.get(current_id,{}).get("recovery_name",""))
	if crew_service.archived:
		sim.message="Архивная вылазка: её состав не изменяет текущий резерв корабля."
	_present_mission(false,slot.get("score_sec",-1.0),slot.get("liquid_flow",{}),slot.get("industrial_motion",{}))
	for ix:int in slot.get("pending_contacts",[]):
		var actor:Dictionary=sim.monsters[ix]
		_threat_notice_pending.append({"kind":"slug" if actor.kind=="slug" else "monster","site":actor.den,"creature":actor.kind,"actor":actor,"seen":false})
	if slot.has("manual_orbit"):
		world.restore_manual_top_orbit(slot.manual_orbit)
	if slot.has("manual_zoom"):
		world.restore_manual_top_zoom(slot.manual_zoom)
	if slot.has("manual_focus"):world.restore_manual_top_focus(slot.manual_focus)
	menu.hide()
	world.show()
	hud.show()
	return true

func _follow_selection_index() -> int:
	if _selected_vehicle >= 0:
		return _selected_vehicle
	return _selected_miner

func _cancel_follow_hold() -> void:
	_follow_held_key = KEY_NONE
	_follow_held_owner = -1
	_follow_held_cell = Vector2i(-1,-1)

func _follow_cursor_input(key: Key) -> void:
	var unit := _follow_selection_index()
	if key in [KEY_UP, KEY_DOWN, KEY_Z, KEY_X]:
		# A second direction never interrupts the grid edge already underway.
		_cancel_follow_hold()
	if world.camera_worker != unit or not sim.can_follow_drive(unit):
		return
	if key in [KEY_LEFT, KEY_RIGHT]:
		world.follow_cursor_turn(unit, key == KEY_LEFT)
	elif _follow_step_or_drill(unit, key):
		_sync_structure_inspection()
		hud.render(sim)

func _follow_step_or_drill(unit: int, key: Key) -> bool:
	var direction: Vector2i = world.follow_cursor_direction(unit)
	if key in [KEY_Z,KEY_X] and not sim.can_follow_strafe(unit):return false
	var step:=direction if key==KEY_UP else -direction if key==KEY_DOWN else Vector2i(direction.y,-direction.x) if key==KEY_Z else Vector2i(-direction.y,direction.x)
	if sim.request_follow_step(unit, step):
		world.retain_follow_cursor_heading(unit)
		_follow_held_key = key
		_follow_held_owner = unit
		_follow_held_cell = sim.workers[unit].target
		return true
	# A blocked step ends this hold. Even a successful front-wall drill
	# is never repeated or followed by walking through the opened tile.
	return key == KEY_UP and mode == "dig" and sim.request_follow_drill(unit, direction)

func _tick_follow_hold() -> void:
	if _follow_held_key == KEY_NONE:
		return
	var unit := _follow_held_owner
	if (paused or not world.visible or world.view_mode == "top" or pause_menu.visible or graphics_menu.visible
			or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or _stationary_mining_aim
			or get_viewport().gui_get_focus_owner() != null
			or world.camera_worker != unit or _follow_selection_index() != unit or unit >= sim.workers.size()):
		_cancel_follow_hold()
		return
	var w: Dictionary = sim.workers[unit]
	if w.stun > 0.0 or not w.cargo.is_empty() or not w.cargo_units.is_empty():
		_cancel_follow_hold()
		return
	if (w.state=="direct_move" or (w.vehicle=="rapid_rider" and sim.rapid_rider_manual(unit) and w.state=="rider_manual_move")) and w.target == _follow_held_cell:
		return
	var just_arrived: bool = w.cell == _follow_held_cell and sim.can_follow_drive(unit)
	var key := _follow_held_key
	_cancel_follow_hold()
	if just_arrived:
		_follow_step_or_drill(unit, key)

func _view_action(action: String) -> void:
	if world.touch_enabled and action.begins_with("touch_"):
		if action.begins_with("touch_hold_"):
			if world.view_mode!="top" and not paused:
				var key:Key={"move":KEY_UP,"pickup":KEY_DOWN,"rubble":KEY_LEFT,"assist":KEY_RIGHT,"rotate_l":KEY_Z,"rotate_r":KEY_X}.get(action.trim_prefix("touch_hold_"),KEY_NONE)
				if key!=KEY_NONE:_follow_cursor_input(key)
			return
		if action.begins_with("touch_release_"):
			if world.view_mode!="top":_cancel_follow_hold()
			return
		if action == "touch_next_worker":
			_reset_home_cycle()
			world.cycle_camera_worker()
		elif action == "touch_frame":
			_reset_home_cycle()
			world.set_view_mode("top")
			world._frame_board(sim)
		elif action == "touch_help":
			_open_pause_menu()
			pause_menu.show_brief(TouchHelp.full())
			pause_menu._title.text="ЖЕСТЫ И УПРАВЛЕНИЕ"
		elif action == "touch_name":
			_open_worker_name()
		elif action == "touch_pause":
			_time_action("pause")
		elif action == "touch_goal":
			_focus_field_goal()
		elif world.view_mode!="top":
			# Direction controls use button-down/up to preserve held stepping;
			# their release-generated pressed signal must never issue a second step.
			return
		elif action in ["touch_rotate_l","touch_rotate_r"]:
			world._rotate_orbit(0.15 if action=="touch_rotate_l" else -0.15)
		else:
			var choice:=action.trim_prefix("touch_")
			world.touch_mode="tap" if world.touch_mode==choice else choice
		return
	if action=="home_cycle":
		_focus_home_cycle()
		return
	if action not in ["crew_vitals","radar"]:_reset_home_cycle()
	if action in ["eye","shoulder"]:
		_close_terrain_card()
		_release_selected_holds()
	if action in ["eye","shoulder","top"]:_clear_truck_load()
	if action in ["eye","shoulder","top"]:
		world.clear_crew_box()
	match action:
		"crew_vitals":
			if not sim.finished and not sim.failed:
				world.crew_vitals_enabled = not world.crew_vitals_enabled
				world._sync_crew_vitals(sim)
				hud.set_crew_vitals_control(true,world.crew_vitals_enabled)
		"radar":
			radar.visible = not radar.visible
			radar.render(sim, 0.0)
		"zoom_in", "zoom_out":
			world._zoom_scale(1.12 if action == "zoom_in" else 1.0 / 1.12)
		"pan_up", "pan_down", "pan_left", "pan_right":
			var direction: Vector2 = {"pan_up": Vector2.UP, "pan_down": Vector2.DOWN,
				"pan_left": Vector2.LEFT, "pan_right": Vector2.RIGHT}[action]
			world._pan_pixels(direction * 55.0)
		"shoulder", "eye":
			world.follow_selected_unit(_follow_selection_index())
			world.set_view_mode(action)
		_:
			world.set_view_mode(action)

func _time_action(action: String) -> void:
	if action in ["pause","pause_menu"]:_clear_truck_load()
	match action:
		"pause_menu": _open_pause_menu()
		"pause":
			_cancel_follow_hold()
			paused = not paused
			world.animation_paused = paused or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible
			world.clear_crew_box()
		"slower", "faster":
			var step := SPEED_STEPS.find(speed)
			speed = SPEED_STEPS[clampi(step + (1 if action == "faster" else -1), 0, SPEED_STEPS.size() - 1)]
	_update_speed_label()

func _update_speed_label() -> void:
	_time_label.visible = paused or not is_equal_approx(speed, 1.0)
	_time_label.text = "‖ ПАУЗА" if paused else "×%s" % speed

func _priority_action(action: String) -> void:
	if action.begins_with("jobs:"):
		var parts := action.split(":")
		if parts.size() in [2,3]: sim.adjust_job(parts[1],parts[2] if parts.size()==3 else "")
		_sync_resource_priority()
	elif action=="toggle_service_jobs":
		sim.toggle_service_jobs()
		_sync_resource_priority()
	elif action=="toggle_barriers":
		sim.toggle_site_barrier_priority()
		_sync_resource_priority()
	elif action == "toggle_auto_collect" and sim.collect_piles and sim.has_method("set_auto_collect"):
		sim.set_auto_collect(not sim.get("auto_collect"))
	elif action.begins_with("prioritize_") and sim.has_method("prioritize_job"):
		sim.prioritize_job(action.trim_prefix("prioritize_"))
	hud.render(sim)

func _resource_priority_action(action: String) -> void:
	if not world.visible or not sim.collect_piles or graphics_menu.visible:
		return
	if action == "split_jobs":
		sim.toggle_split_resource_jobs()
	elif action == "reset":
		sim.reset_resource_priority()
	elif action.begins_with("first_"):
		sim.set_resource_priority(action.trim_prefix("first_"))
	elif action.begins_with("toggle_"):
		sim.toggle_resource_collection(action.trim_prefix("toggle_"))
	_sync_resource_priority()
	hud.render(sim)

func _sync_resource_priority() -> void:
	hud.set_site_barrier_priority(sim.site_barrier_priority_available(),sim.site_barrier_priority_enabled())
	var active: bool = sim.collect_piles and (sim.allowed_modes.is_empty() or sim.allowed_modes.has("collect"))
	if not active:
		hud.set_resource_priority_inspection(false,"map",true,true)
		return
	var info: Dictionary = sim.resource_priority_info()
	hud.set_resource_priority_inspection(true,str(info.first),bool(info.crystal_enabled),bool(info.ore_enabled),sim.split_resource_jobs())

func _on_ceiling_collapse(cell: Vector2i) -> void:
	if world.visible and (not sim.fog_enabled or sim.revealed.has(cell)):
		world.announce_ceiling_collapse(cell)
		_play_excavation_impact("cave_in",cell,-4.0)

func _on_excavation_sound(cue: String, cell: Vector2i) -> void:
	if not world.visible or (sim.fog_enabled and not sim.revealed.has(cell)):
		return
	if cue == "excavation_charge_release":
		_play_excavation_impact("wall_release",cell,-4.0)
		return
	if cue == "cave_in":
		_play_excavation_impact(cue,cell,-4.0)
		return
	if cue != "shovel_release" and current_id == "m02" and _survey_seams.has(cell):
		_play_excavation_impact("wall_release",cell,-4.0)
		return
	_play_excavation_impact(cue,cell,-3.0)

# Physical events at different faces in one simulation tick deserve different
# spatial voices, not a global wall-clock throttle. Same cue/cell/tick is a
# coalesced contact; a real later rubble layer is eligible again. No generated
# sounds: the same existing recorded streams are selected by _play_mine_sound.
func _play_excavation_impact(cue:String,cell:Vector2i,offset:float)->void:
	if _sound_muted or not world.visible or paused or graphics_menu.visible or pause_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or (sim.fog_enabled and not sim.revealed.has(cell)):return
	var point:=Vector3(cell.x,.25,cell.y)
	var weight:=_world_audio_weight(point)
	if weight<=.001:return
	var tick:int=sim.elapsed_ticks if sim.elapsed_ticks>=0 else -1-Engine.get_physics_frames()
	if tick!=_excavation_seen_tick:
		_excavation_seen_tick=tick;_excavation_seen.clear()
	var key:=cue+"@"+str(cell)
	if _excavation_seen.has(key):return
	_excavation_seen[key]=true
	var index:=_excavation_voice_index%EXCAVATION_VOICE_COUNT
	_excavation_voice_index+=1
	var voice:=_excavation_voices[index]
	var base_gain:=offset+linear_to_db(weight)
	_excavation_slot_events[index]={"cue":cue,"cell":cell,"tick":tick,"position":world.cam.unproject_position(point),"base_gain":base_gain,"gain":base_gain}
	voice.position=_excavation_slot_events[index].position
	# Share same-tick transient energy within the fixed pool. Do not restart
	# earlier voices; the master limiter remains the final safety net.
	var count:=0
	for e in _excavation_slot_events:
		if not e.is_empty() and e.tick==tick:count+=1
	var share:=linear_to_db(1./sqrt(float(maxi(1,count))))
	for i in _excavation_slot_events.size():
		var entry:=_excavation_slot_events[i]
		if entry.is_empty() or entry.tick!=tick:continue
		entry.gain=float(entry.base_gain)+share
		_excavation_voices[i].volume_db=entry.gain
	_play_mine_sound(cue,voice)

func _stop_excavation_audio()->void:
	for voice in _excavation_voices:voice.stop()
	for i in _excavation_slot_events.size():_excavation_slot_events[i]={}
	_excavation_voice_index=0;_excavation_seen_tick=-2147483647;_excavation_seen.clear()

# Soft visibility/distance rolloff for game-world sounds. The zoomed-out
# strategy view still retains a quiet sense of activity without abrupt cuts.
func _world_audio_weight(point:Vector3)->float:
	var camera:Camera3D=world.cam
	if not is_instance_valid(camera) or not camera.is_position_in_frustum(point):return 0.0
	var center:=get_viewport().get_visible_rect().size*.5
	if center.x<=0 or center.y<=0:return 0.0
	var screen:=camera.unproject_position(point)
	var edge:=maxf(absf(screen.x-center.x)/center.x,absf(screen.y-center.y)/center.y)
	var edge_gain:=1.0-smoothstep(.58,1.0,edge)
	var distance_gain:=lerpf(.35,1.0,1.0-smoothstep(17.0,34.0,camera.global_position.distance_to(point)))
	return edge_gain*distance_gain

func _play_world_single(cue:String,cell:Vector2i,voice:AudioStreamPlayer2D,offset:float)->void:
	if paused or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible:return
	var point:=Vector3(cell.x,.25,cell.y)
	var weight:=_world_audio_weight(point)
	if weight<=.001:return
	voice.position=world.cam.unproject_position(point)
	voice.volume_db=offset+linear_to_db(weight)
	_play_mine_sound(cue,voice)

func _on_grinder_footfall(index:int,cell:Vector2i)->void:
	_play_action_at("walker_foot",cell,_mechanism_voices,-6.5,world.view_mode=="eye" and world.camera_worker==index)

# Device availability is kept separate from mixing rules. The isolated audio
# QA scene overrides this one check to feed an in-memory AudioEffectCapture.
# The soundtrack has its own output policy, untouched by this test seam.
func _field_audio_output_enabled()->bool:
	return DisplayServer.get_name()!="headless"

func _on_miner_footfall(cell: Vector2i, kind: String) -> void:
	if not _field_audio_output_enabled() or _sound_muted or not world.visible or paused or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or sim.finished or sim.failed:
		return
	var point:=Vector3(cell.x,.2,cell.y)
	var weight:=_world_audio_weight(point)
	if (sim.fog_enabled and not sim.revealed.has(cell)) or weight<=.001:
		return
	# Distinct recorded steps; allow four independent heel contacts to overlap.
	# Choose a free voice where possible instead of suppressing another miner.
	var voice := _step_voices[_step_voice_index]
	for candidate in _step_voices:
		if not candidate.playing:
			voice = candidate
			break
	_step_voice_index = (_step_voice_index+1) % _step_voices.size()
	_step_pitch = (_step_pitch + 1) % 3
	voice.pitch_scale = [.96,1.035,1.0][_step_pitch]
	voice.volume_db = -8.0 + linear_to_db(weight)
	voice.position = world.cam.unproject_position(Vector3(cell.x,.05,cell.y))
	var suffix := "" if _step_pitch == 0 else "_%d" % _step_pitch
	_play_mine_sound("boot_" + kind + suffix, voice)

func _on_resource_handled(cue:String,cell:Vector2i)->void:
	if not _field_audio_output_enabled() or _sound_muted or not world.visible or paused or (sim.fog_enabled and not sim.revealed.has(cell)):
		return
	var point:=Vector3(cell.x,.18,cell.y)
	var weight:=_world_audio_weight(point)
	if weight<=.001:return
	var voice:=_resource_voices[_resource_voice_index]
	for candidate in _resource_voices:
		if not candidate.playing:
			voice=candidate
			break
	_resource_voice_index=(_resource_voice_index+1)%_resource_voices.size()
	voice.position=world.cam.unproject_position(point)
	voice.volume_db=-7.0+linear_to_db(weight)
	_play_mine_sound(cue,voice)

func _on_reinforcement_arrived(_port: Vector2i, bay: Vector2i, _index: int) -> void:
	var veteran:String=crew_service.dispatch(_index,sim.workers[_index])
	if veteran!="":
		var custom:String=crew_service.name_of(veteran)
		if custom!="":
			_worker_names[_index]=custom
			world.set_worker_names(_worker_names)
		sim.message="С корабля вернулся специалист: %s%s." % [custom+" · " if custom!="" else "",crew_service.specialties(veteran,sim.workers[_index].has("belt_level"))]
	if not world.visible or (sim.fog_enabled and not sim.revealed.has(bay)):
		return
	world.announce_miner_arrival(bay)
	_play_action_at("reinforcement_arrive",bay,_teleport_voices,-3.0)

func _on_vehicle_teleported(cue:String,cell:Vector2i)->void:
	_play_action_at(cue,cell,_teleport_voices,-3.0)

func _on_land_vehicle_arrival(index:int,cell:Vector2i)->void:
	if index<0 or index>=sim.workers.size() or not world.visible or (sim.fog_enabled and not sim.revealed.has(cell)):return
	world.announce_land_vehicle_arrival(index,cell,sim.workers[index].vehicle,sim.elapsed_active_seconds())


func _on_construction_sound(cue: String, cell: Vector2i) -> void:
	if cue=="construction_complete" and current_id=="m02" and not sim.finished and world.visible and sim.structures.get(cell,{}).get("kind","")=="power_station" and sim.structures[cell].powered:
		_power_arrival.begin(cell)
	if cue=="construction_complete" and world.visible and sim.roads.has(cell) and not sim.structures.has(cell) and (not sim.fog_enabled or sim.revealed.has(cell)):
		world.note_road_placed(cell,sim.elapsed_active_seconds())
	if cue in ["construction_barrier","construction_ore","construction_stud","construction_crystal","construction_complete"]:
		var pad_arrived:bool=cue=="construction_complete" and sim.structures.get(cell,{}).get("kind","")=="teleport_pad"
		_play_action_at("teleport_pad_materialize" if pad_arrived else cue,cell,_construction_voices,-4.0)

func _play_action_at(cue:String,cell:Vector2i,voices:Array[AudioStreamPlayer2D],gain_offset:float,local_listener:=false)->void:
	if not _field_audio_output_enabled() or _sound_muted or not world.visible or paused or (sim.fog_enabled and not sim.revealed.has(cell)):
		return
	var point:=Vector3(cell.x,.25,cell.y)
	var weight:=1.0 if local_listener else _world_audio_weight(point)
	if weight<=.001:return
	var voice:=voices[_action_voice_index%voices.size()]
	for candidate in voices:
		if not candidate.playing:
			voice=candidate
			break
	_action_voice_index+=1
	voice.position=get_viewport().get_visible_rect().get_center() if local_listener else world.cam.unproject_position(point)
	voice.volume_db=gain_offset+linear_to_db(weight)
	_play_mine_sound(cue,voice)

func _stop_action_audio()->void:
	_stop_excavation_audio()
	for voice in _mechanism_voices:voice.stop()
	for voice in _creature_voices:voice.stop()
	_defense_warning.stop()
	_rock_warning.stop()
	_rock_warning_cell=Simulation.NONE
	_sync_warning_work_gain(0.,false)
	for voice in _construction_voices:voice.stop()
	for voice in _teleport_voices:voice.stop()

# Alerts are events, never an ambient repeating alarm. Save/continue restores
# state without emitting a fresh event. A canceled warning cannot keep sounding.
func _on_defense_alarm_changed(active:bool)->void:
	if not active:
		_defense_warning.stop()
		return
	if _sound_muted or not world.visible or paused or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible:
		return
	_defense_warning.volume_db=-5.0
	_play_mine_sound("defense_warning",_defense_warning)

# One physical break per simultaneous front, not one beep per tile. The
# nearest audible, explored member represents the front; hidden lava is silent.
func _on_erosion_front_breached(cells:Array[Vector2i])->void:
	if graphics_menu.visible or pause_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or not world.visible or paused or _sound_muted:return
	var weight:=0.0
	var best:=Simulation.NONE
	for cell in cells:
		if sim.fog_enabled and not sim.revealed.has(cell):continue
		var candidate:=_world_audio_weight(Vector3(cell.x,.25,cell.y))
		if candidate>weight:
			weight=candidate
			best=cell
	if best!=Simulation.NONE:_play_action_at("lava_crust_break",best,_mechanism_voices,-3.0)

func _on_rockfall_warning_started(cell:Vector2i)->void:
	if _sound_muted or not world.visible or paused or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or (sim.fog_enabled and not sim.revealed.has(cell)):
		return
	var point:=Vector3(cell.x,.5,cell.y)
	var weight:=_world_audio_weight(point)
	if weight<=.001:return
	# One nearby crackle is enough even if several walls warn simultaneously.
	if _rock_warning.playing:return
	_rock_warning.position=world.cam.unproject_position(point)
	_rock_warning.volume_db=-6.0+linear_to_db(weight)
	_play_mine_sound("rock_warning",_rock_warning)
	if _rock_warning.playing:_rock_warning_cell=cell

func _sync_warning_work_gain(delta:float,allow:bool)->void:
	var target:=0.
	if allow and _rock_warning.playing and _rock_warning_cell!=Simulation.NONE:
		var at:=_rock_warning_cell
		target=-6.*smoothstep(.35,.85,_world_audio_weight(Vector3(at.x,.5,at.y)))
	else:_rock_warning_cell=Simulation.NONE
	# About 60 ms in and 240 ms back out. Muting, menus and pausing
	# immediately restore the normal bus; no AudioServer effect is persisted.
	var gain:=move_toward(_warning_work_db,target,maxf(0.,delta)*(100. if target<_warning_work_db else 25.)) if allow else 0.
	if is_equal_approx(gain,_warning_work_db):return
	_warning_work_db=gain
	var bus:=AudioServer.get_bus_index(MACHINE_BUS)
	if bus>=0:AudioServer.set_bus_volume_db(bus,_machine_setting_db+gain)

func _on_mechanism_audio_event(cue:String,cell:Vector2i)->void:
	if cue=="dozer_settle" and world.visible and (not sim.fog_enabled or sim.revealed.has(cell)):
		world.announce_dozer_settle(sim,cell)
	if graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible:return
	_play_action_at(cue,cell,_mechanism_voices,-6.5 if cue=="dozer_settle" else -3.0 if cue.begins_with("mining_pulse") else -5.0)

func _on_rock_miner_tossed(monster:int,worker:int,origin:Vector2,landing:Vector2i)->void:
	if world.visible:
		world.announce_rock_miner_toss(monster,worker,origin,landing,sim.elapsed_active_seconds())
		_on_creature_audio_event("miner_toss",Vector2i(origin.round()))

func _on_miner_toss_landed(cell:Vector2i)->void:
	_on_creature_audio_event("miner_landing",cell)

func _on_ice_frightened(miner_index:int)->void:
	if world.visible and miner_index>=0 and miner_index<sim.workers.size():
		world.announce_miner_fright(miner_index,sim.workers[miner_index].target,sim.elapsed_active_seconds())

func _on_spider_slipped(miner_index:int,cell:Vector2i)->void:
	if world.visible and miner_index>=0 and miner_index<sim.workers.size():
		world.announce_spider_slip(miner_index,cell,sim.elapsed_active_seconds())

func _on_bat_contact(flock_index:int,miner_index:int,panicked:bool)->void:
	if world.visible and flock_index>=0 and miner_index>=0 and miner_index<sim.workers.size():
		var w:Dictionary=sim.workers[miner_index]
		world.announce_bat_contact(flock_index,miner_index,w.target,panicked,sim.elapsed_active_seconds())

func _on_fence_contact(monster_index:int,cell:Vector2i)->void:
	if world.visible and monster_index>=0 and monster_index<sim.monsters.size() and sim.monsters[monster_index].kind in ["rock","ice","lava"] and (not sim.fog_enabled or sim.revealed.has(cell)):
		world.announce_fence_contact(monster_index,cell,sim.elapsed_active_seconds())

func _on_creature_audio_event(cue:String,cell:Vector2i)->void:
	if graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible:return
	# Quiet foot contacts and bites, stronger discrete threat and defense events.
	var gain:float=-7.0 if cue.ends_with("_step") or cue.begins_with("miner_") else -4.0
	_play_action_at(cue,cell,_creature_voices,gain)

func _on_sonic_repellent(cell: Vector2i) -> void:
	if world.visible and (not sim.fog_enabled or sim.revealed.has(cell)):
		world.announce_sonic_repellent(cell)
		_on_creature_audio_event("sonic_pulse",cell)

func _on_sonic_slug_retreated(_cell: Vector2i) -> void:
	if current_id == Campaign.SLUG_PRACTICE_ID and not sim.finished:
		sim.monsters_repelled = 1
		sim._check_objective()

func _on_staged_seam_yielded(cell: Vector2i, floor_cell: Vector2i, _remaining: int) -> void:
	if not world.visible or (sim.fog_enabled and not (sim.revealed.has(cell) and sim.revealed.has(floor_cell))):
		return
	world.announce_seam_material(cell,floor_cell,sim.staged_seam_material(cell))
	_play_excavation_impact("dig",floor_cell,-3.0)

func _toggle_defense_alert() -> void:
	if not world.visible or graphics_menu.visible or not sim.defense_alert_enabled:
		return
	sim.toggle_defense_alert()
	_sync_structure_inspection()
	hud.render(sim)

func _on_crystal_lost(cell:Vector2i,from_stock:bool,stored_after:int)->void:
	var detail:="Украден 1 ЭК из запасов.\nОсталось на тот момент: %d."%stored_after if from_stock else "Монстр забрал с пола 1 ЭК.\nСклад тогда не изменился: %d."%stored_after
	_record_site_notice("crystal_loss",cell,detail)

func _on_structure_damaged(cell:Vector2i,kind:String,remaining:int,cause:String)->void:
	var name:String=Simulation.BUILDINGS.get(kind,"Здание")
	var detail:="%s: %d%% после %s."%[name,remaining,"удара" if cause=="strike" else "обвала"]
	_record_site_notice("damage",cell,detail)

func _on_defense_store_struck(cell: Vector2i) -> void:
	if world.visible and (not sim.fog_enabled or sim.revealed.has(cell)):
		_play_world_single("wall_release",cell,_rumble,-4.0)

func _on_pusher_contact(worker:int,monster:int,_distance:float)->void:
	if not world.visible:return
	world.announce_freezer_pulse(worker,monster,sim.elapsed_active_seconds(),"pusher")
	_on_creature_audio_event("sonic_pulse",sim.monsters[monster].cell)

func _on_light_guard_contact(worker:int,monster:int,at:Vector2i)->void:
	if not world.visible or (sim.fog_enabled and not sim.revealed.has(at)):return
	# The target actor may be gone before the next rendered frame. Preserve
	# only the authorized contact tile and use the existing fantasy sound.
	world.announce_light_guard_pulse(worker,monster,at,sim.elapsed_active_seconds())
	_on_creature_audio_event("sonic_pulse",at)

func _on_toy_freeze_contact(worker_index:int,monster_index:int)->void:
	if world.visible and worker_index>=0 and monster_index>=0:
		world.announce_freezer_pulse(worker_index,monster_index,sim.elapsed_active_seconds())

func _on_toy_freeze_started(cell: Vector2i) -> void:
	_on_creature_audio_event("freeze_burst",cell)

func _set_worker_names(names:Dictionary)->void:
	_worker_names=names.duplicate()
	world.set_worker_names(_worker_names)

func _open_worker_name()->void:
	if not world.visible or not hud.visible or menu.visible or graphics_menu.visible or pause_menu.visible or _quit_dialog.visible or _evacuation_dialog.visible or _name_dialog.visible or mode!="dig" or world.view_mode!="top" or sim.finished or sim.failed or not _is_selectable_miner(_selected_miner):return
	var w:Dictionary=sim.workers[_selected_miner]
	if not CrewProfile.can_name(w):
		sim.message="Имя доступно шахтёру после обучения или улучшения."
		hud.render(sim);return
	_name_index=_selected_miner
	_name_dialog.title="Имя шахтёра %d"%(_name_index+1)
	_name_hint.text="До 11 знаков. Пустое поле снимает имя."
	_name_edit.text=str(_worker_names.get(_name_index,""))
	_cancel_follow_hold()
	_name_dialog.popup_centered_clamped(Vector2i(340,170),.88)
	_name_edit.grab_focus();_name_edit.select_all()
	world.orbit_input_blocked=true
	world.animation_paused=true
	_sync_mine_ambience();_sync_mine_foley(0.)

func _name_modal_input(event:InputEvent)->void:
	if _name_dialog.visible and event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
		_name_dialog.set_input_as_handled()
		_cancel_worker_name()

func _cancel_worker_name()->void:
	_name_index=-1
	_name_dialog.hide()
	_close_name_modal.call_deferred()

func _close_name_modal()->void:
	if _name_dialog.visible:return
	world.orbit_input_blocked=pause_menu.visible or graphics_menu.visible or _evacuation_dialog.visible or _quit_dialog.visible
	world.animation_paused=paused or graphics_menu.visible or _evacuation_dialog.visible or _quit_dialog.visible
	_sync_mine_ambience();_sync_mine_foley(0.)

func _confirm_worker_name()->void:
	var name:=_name_edit.text.strip_edges()
	if name!="" and not CrewProfile.valid_name(name):
		_name_hint.text="Введите до 11 видимых знаков."
		return
	var index:=_name_index
	if not _is_selectable_miner(index) or not CrewProfile.can_name(sim.workers[index]):
		_cancel_worker_name();return
	if name=="":_worker_names.erase(index)
	else:_worker_names[index]=name
	if crew_service.rename_worker(index,name,sim.workers[index]):_save_progress()
	world.set_worker_names(_worker_names)
	_cancel_worker_name()
	_sync_structure_inspection();hud.render(sim)

func _drop_selected_miner_cargo()->void:
	sim.release_classic_worker()
	if not world.visible or graphics_menu.visible or pause_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or mode!="dig" or not _is_selectable_miner(_selected_miner):return
	if sim.request_drop_miner_cargo(_selected_miner):
		world.announce_manual_drop(_selected_miner,sim.workers[_selected_miner].cell,sim.elapsed_active_seconds())
		_sync_structure_inspection()
		hud.render(sim)

func _evacuate_selected_miner() -> void:
	sim.release_classic_worker()
	_loaded_to_return=-1
	if not world.visible or graphics_menu.visible or pause_menu.visible or mode != "dig" or not _is_selectable_miner(_selected_miner):
		return
	if (sim.voluntary_evacuation_enabled() and paused) or not sim.can_evacuate_worker(_selected_miner):
		return
	_building_to_return = Simulation.NONE
	_evacuation_dialog.title = "Эвакуировать шахтёра?"
	_evacuation_index = _selected_miner
	_evacuation_dialog.dialog_text = "Шахтёр %d покинет эту миссию и не сможет вернуться.\nЕсли нужный навык есть только у него,\nкоманде придётся обучить замену." % (_evacuation_index + 1)
	if sim.voluntary_evacuation_enabled() and not sim.shield_enabled:
		var name:=str(_worker_names.get(_evacuation_index,"Шахтёр %d"%(_evacuation_index+1)))
		_evacuation_dialog.dialog_text="%s покинет эту вылазку до её завершения.\nРасход воздуха уменьшится.\nПолученные навыки сохранятся при выполнении миссии."%name
	_cancel_follow_hold()
	_evacuation_dialog.popup_centered_clamped(Vector2i(440,162), 0.88)
	_evacuation_dialog.get_cancel_button().grab_focus()
	world.orbit_input_blocked = true
	world.animation_paused = true
	_sync_mine_ambience()
	_sync_mine_foley(0.0)

func _close_evacuation_modal() -> void:
	if (_evacuation_dialog.visible or _name_dialog.visible):
		return
	world.orbit_input_blocked = pause_menu.visible or graphics_menu.visible
	world.animation_paused = paused or graphics_menu.visible
	_sync_mine_ambience()
	_sync_mine_foley(0.0)

func _confirm_miner_evacuation() -> void:
	if _primary_store_to_keep != Simulation.NONE:
		var target:=_primary_store_to_keep
		var previous:Vector2i=sim.base
		_primary_store_to_keep=Simulation.NONE
		_evacuation_dialog.ok_button_text="Телепортировать"
		_close_evacuation_modal.call_deferred()
		if world.visible and mode=="dig" and not paused and _primary_relocation_selected() and sim.primary_relocation_candidate(_selected_structure)==target and sim.request_primary_relocation(target):
			_selected_structure=target
			world.announce_vehicle_departure(previous)
			world.render(sim)
		_sync_structure_inspection();hud.render(sim)
		return
	if _loaded_to_return>=0:
		var i:=_loaded_to_return;_loaded_to_return=-1;_close_evacuation_modal.call_deferred()
		if world.visible and mode=="dig" and not paused and _selected_vehicle==i and sim.is_loaded_returnable_vehicle(i):
			sim.request_return_vehicle(i);_sync_structure_inspection();hud.render(sim)
		return
	if _building_to_return != Simulation.NONE:
		var cell := _building_to_return
		_building_to_return = Simulation.NONE
		_close_evacuation_modal.call_deferred()
		if world.visible and mode=="dig" and (current_id=="t03" or sim.field_building_return()) and _selected_structure==cell:
			_finish_building_return(cell)
		return
	var index := _evacuation_index
	_evacuation_index = -1
	_close_evacuation_modal.call_deferred()
	if not world.visible or not _is_selectable_miner(index):
		return
	if sim.request_evacuate_worker(index):
		world.render(sim)
		_sync_structure_inspection()
		hud.render(sim)

# Original dispatch kinds share the same compact surface but preserve their
# independent unread counts and actual positions.
func _notice_site(kind:String)->Vector2i:
	if kind=="found":return _last_found_site
	if kind=="evacuation":return _last_evacuation_site
	return _threat_notices.get(kind,{}).get("site",Simulation.NONE)

func _notice_available(kind:String)->bool:
	var count:int=_unread_found if kind=="found" else (_unread_evacuations if kind=="evacuation" else _threat_notices.get(kind,{}).get("count",0))
	var site:=_notice_site(kind)
	return count>0 and (not sim.fog_enabled or sim.revealed.has(site))

func _available_dispatch_kinds()->Array:
	return DISPATCH_KINDS.filter(func(kind):return _notice_available(kind))

func _can_use_rescue_notice() -> bool:
	return (world.visible and hud.visible and not menu.visible and not pause_menu.visible
		and not graphics_menu.visible and not (_evacuation_dialog.visible or _name_dialog.visible) and not _quit_dialog.visible
		and not sim.finished and not sim.failed and not _available_dispatch_kinds().is_empty())

func _sync_rescue_notice_ui()->void:
	var available:=_available_dispatch_kinds()
	if not _rescue_notice_open or not available.has(_rescue_notice_kind):_rescue_notice_kind=available[0] if not available.is_empty() else "evacuation"
	if available.is_empty():_rescue_notice_open=false
	var visible_threats:Dictionary={}
	for kind in available:
		if not _threat_notices.has(kind):continue
		var event:Dictionary=_threat_notices[kind]
		if event.has("places") and event.places.size()>1:
			var view:=event.duplicate()
			var ix:=maxi(0,event.focus_index)
			view.detail=event.places[ix].detail
			view["place_number"]=ix+1;view["place_count"]=event.places.size()
			visible_threats[kind]=view
		else:visible_threats[kind]=event
	hud.set_rescue_notice(_unread_evacuations if available.has("evacuation") else 0,_last_evacuated_miner,_rescue_notice_open,
		_unread_found if available.has("found") else 0,_last_found_worker,_rescue_notice_kind,_last_found_water,visible_threats)

func _toggle_rescue_notice() -> void:
	if not _can_use_rescue_notice():return
	_rescue_notice_open = not _rescue_notice_open
	_sync_rescue_notice_ui()

func _next_rescue_notice()->void:
	if not _rescue_notice_open or not _can_use_rescue_notice():return
	var available:=_available_dispatch_kinds()
	if available.size()>1:
		_rescue_notice_kind=available[(available.find(_rescue_notice_kind)+1)%available.size()]
		_sync_rescue_notice_ui()

func _focus_rescue_notice() -> void:
	if not _rescue_notice_open or not _can_use_rescue_notice() or not _notice_available(_rescue_notice_kind):return
	var event:Dictionary=_threat_notices.get(_rescue_notice_kind,{})
	if event.has("places") and event.places.size()>1:
		for step in range(1,event.places.size()+1):
			var ix:int=(event.focus_index+step)%event.places.size()
			var point:Vector2i=event.places[ix].site
			if sim.fog_enabled and not sim.revealed.has(point):continue
			event.focus_index=ix
			world.focus_cell(point,6.5)
			_sync_rescue_notice_ui()
			return
	else:world.focus_cell(_notice_site(_rescue_notice_kind),6.5)

func _dismiss_rescue_notice() -> void:
	if not _rescue_notice_open or not _can_use_rescue_notice():return
	if _rescue_notice_kind=="found":
		_unread_found=0;_last_found_site=Simulation.NONE;_last_found_worker=-1;_last_found_water=false
	elif _rescue_notice_kind=="evacuation":
		_unread_evacuations=0;_last_evacuation_site=Simulation.NONE;_last_evacuated_miner=-1
	else:_threat_notices.erase(_rescue_notice_kind)
	_sync_rescue_notice_ui()

func _reset_rescue_notice() -> void:
	_unread_evacuations = 0
	_last_evacuation_site = Simulation.NONE
	_last_evacuated_miner = -1
	_unread_found=0;_last_found_site=Simulation.NONE;_last_found_worker=-1;_last_found_water=false
	_found_notice_pending.clear();_threat_notices.clear();_threat_notice_pending.clear()
	_rescue_notice_open=false;_rescue_notice_kind="evacuation"
	hud.set_rescue_notice(0,-1,false)

# Only actual local events, not state inferred from a loaded slot.
func _record_site_notice(kind:String,cell:Vector2i,detail:String)->void:
	if not world.visible or menu.visible or (sim.fog_enabled and not sim.revealed.has(cell)):return
	var previous:Dictionary=_threat_notices.get(kind,{})
	# Incidents and distinct locations differ: two hits can damage the same
	# site twice. Keep its newest message once; oldest sites stay reachable.
	var places:Array=previous.get("places",[])
	var old:=places.find_custom(func(p):return p.site==cell)
	if old>=0:places.remove_at(old)
	places.push_front({"site":cell,"detail":detail})
	_threat_notices[kind]={"count":int(previous.get("count",0))+1,"site":cell,"detail":detail,"places":places,"focus_index":-1}
	_sync_rescue_notice_ui()

func _on_threat_dispatch(kind:String,cell:Vector2i,creature_kind:String,actor:Dictionary)->void:
	if world.visible and not menu.visible:
		# A second emergence supersedes an unobserved one from the same
		# actor. Already observed events retain their independent counts.
		if kind!="drain":
			for pending in _threat_notice_pending.duplicate():
				if pending.kind==kind and not pending.seen and is_same(pending.actor,actor):_threat_notice_pending.erase(pending)
		_threat_notice_pending.append({"kind":kind,"site":cell,"creature":creature_kind,"actor":actor,"seen":not sim.fog_enabled or sim.revealed.has(cell)})

# Save only outstanding, real, unsighted emergence signals. A snapshot of
# every hidden actor would replay old or already dismissed notifications.
func _pending_contact_checkpoint()->Array:
	var ids:Array=[]
	for event in _threat_notice_pending:
		if event.seen or event.kind not in ["monster","slug"] or event.actor.state not in ["roaming","retreating"]:continue
		if sim.revealed.has(Vector2i(Vector2(event.actor.pos).round())):continue
		var ix:int=sim.monsters.find_custom(func(m):return is_same(m,event.actor))
		if ix>=0 and not ids.has(ix):ids.append(ix)
	return ids

func _sync_threat_notices()->void:
	if _threat_notice_pending.is_empty():return
	var changed:=false
	for event in _threat_notice_pending.duplicate():
		var site:Vector2i=event.site
		if not event.seen and sim.fog_enabled:
			# A hidden monster is not a map hint. If it later becomes a real
			# surveyed live contact, report its current cell, not a stale den.
			# Gone actors and old unseen outages must not replay.
			if event.kind=="drain" or event.actor.state in ["gone","warning"]:
				_threat_notice_pending.erase(event)
				continue
			site=Vector2i(Vector2(event.actor.pos).round())
			if not sim.revealed.has(site):continue
		var previous:Dictionary=_threat_notices.get(event.kind,{})
		_threat_notices[event.kind]={"count":int(previous.get("count",0))+1,"site":site,"creature":event.creature}
		_threat_notice_pending.erase(event)
		changed=true
	if changed:_sync_rescue_notice_ui()

func _on_worker_evacuated(index: int, cell: Vector2i) -> void:
	if _selected_miner == index:
		_release_selected_holds()
		_selected_miner = -1
	if _selected_vehicle == index:_selected_vehicle = -1
	if world.visible and (not sim.fog_enabled or sim.revealed.has(cell)):
		_last_evacuation_site = cell
		_last_evacuated_miner = index
		_unread_evacuations += 1
		_sync_rescue_notice_ui()
		world.announce_miner_evacuation(cell)
		_play_action_at("teleport_depart",cell,_teleport_voices,-3.0)

func _on_worker_rescued(index:int,cell:Vector2i,by_water:bool)->void:
	if world.visible and not menu.visible:_found_notice_pending.append({"worker":index,"cell":cell,"water":by_water})

func _sync_found_notices()->void:
	if _found_notice_pending.is_empty():return
	var changed:=false
	for event in _found_notice_pending.duplicate():
		# Simulation can recruit through the just-opened route before the
		# same frame's normal fog update. Never show the position before that.
		if sim.fog_enabled and not sim.revealed.has(event.cell):continue
		_found_notice_pending.erase(event)
		_unread_found+=1;_last_found_site=event.cell;_last_found_worker=event.worker;_last_found_water=event.water
		changed=true
	if changed:_sync_rescue_notice_ui()

func _select_mode(tool: String) -> void:
	_close_terrain_card()
	if tool!="dig":_release_selected_holds()
	_clear_truck_load()
	world.clear_crew_box()
	mode = tool
	var reserve_notice:String=sim.ice_reserve_order_warning(tool)
	if not reserve_notice.is_empty():sim.message=reserve_notice
	world.mobile_mining_index = _selected_vehicle if mode == "crusher_beam" and _is_selectable_crusher(_selected_vehicle) else -1
	world.single_cell_placement_mode = tool if tool in Simulation.SINGLE_CELL_PLACEMENT else ""
	_sync_dock_orientation()
	_set_stationary_aim(false)
	world.update_dock_preview()
	if not world.allow_vehicle_pick:
		_carrier_driver = -1
		_selected_parked = Vector2i(-1, -1)
	if not world.allow_vehicle_pick and _selected_vehicle != -1 and not (tool == "crusher_beam" and _is_selectable_crusher(_selected_vehicle)):
		_selected_vehicle = -1
		_sync_structure_inspection()

func _sync_dock_orientation() -> void:
	var supported: bool = mode == "docks" and sim.docks_footprint_enabled
	var dock_option:bool=mode=="docks" and not sim.docks_footprint_enabled
	if dock_option and _dock_layout_step>0:_dock_facing=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP][_dock_layout_step-1]
	var plant: bool = mode == "power_station" and current_id == Campaign.POWER_PRACTICE_ID
	var geo := mode == "geological_center"
	var refinery := mode == "ore_refinery"
	var super_pad := mode == "super_teleport"
	var workshop:=mode=="upgrade_station"
	var power_option:=mode=="power_station" and not plant and current_id!=Campaign.POWER_RESERVE_PRACTICE_ID
	if power_option and _power_layout_step>0: _dock_facing= [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP][_power_layout_step-1]
	world.full_power_preview=power_option and _power_layout_step>0
	var pad_option:=mode in ["teleport_pad","support_station"]
	var layout_step:=_support_layout_step if mode=="support_station" else _pad_layout_step
	if pad_option and layout_step>0:_dock_facing=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP][layout_step-1]
	world.full_pad_preview=pad_option and layout_step>0
	if plant:
		sim.set_meta(&"experimental_plant_facing", _dock_facing)
	world.dock_preview_enabled = supported or (dock_option and _dock_layout_step>0)
	world.dock_preview_facing = _dock_facing
	var arrows := {Vector2i.RIGHT:"→",Vector2i.DOWN:"↓",Vector2i.LEFT:"←",Vector2i.UP:"↑"}
	hud.set_dock_orientation_inspection(supported or plant or geo or refinery or super_pad or workshop or power_option or pad_option or dock_option,str(arrows[_dock_facing]),plant,geo,refinery,super_pad,workshop,power_option,_power_layout_step,pad_option,layout_step,dock_option,_dock_layout_step,mode=="support_station")

func _rotate_dock_orientation() -> void:
	if not world.visible or pause_menu.visible or graphics_menu.visible:
		return
	if mode=="docks" and not sim.docks_footprint_enabled:
		_dock_layout_step=(_dock_layout_step+1)%5
		_sync_dock_orientation()
		world.update_dock_preview()
		return
	if mode in ["teleport_pad","support_station"]:
		if mode=="support_station":_support_layout_step=(_support_layout_step+1)%5
		else:_pad_layout_step=(_pad_layout_step+1)%5
		_sync_dock_orientation()
		world.update_dock_preview()
		return
	if mode=="power_station" and current_id not in [Campaign.POWER_PRACTICE_ID,Campaign.POWER_RESERVE_PRACTICE_ID]:
		_power_layout_step=(_power_layout_step+1)%5
		_sync_dock_orientation()
		world.update_dock_preview()
		return
	if not ((mode == "docks" and sim.docks_footprint_enabled) or (mode == "power_station" and current_id == Campaign.POWER_PRACTICE_ID) or mode in ["geological_center","ore_refinery","super_teleport","upgrade_station"]):
		return
	_dock_facing = Vector2i(-_dock_facing.y,_dock_facing.x)
	_sync_dock_orientation()
	world.update_dock_preview()

func _set_stationary_aim(active: bool) -> void:
	if active:
		world.clear_crew_box()
	_stationary_mining_aim = active
	world.allow_vehicle_pick = mode == "dig" and not active

func _toggle_stationary_mining() -> void:
	if not world.visible or graphics_menu.visible or mode != "dig":
		return
	if _stationary_mining_aim:
		_set_stationary_aim(false)
		sim.message = "Выбор породы отменён."
	elif sim.stationary_mining_range(_selected_structure) > 0 and (sim.stationary_mining_pulses(_selected_structure) > 0 or sim.crystals > 0):
		_set_stationary_aim(true)
		world.set_view_mode("top")
		sim.message = "Выберите разведанную стену в радиусе 5 клеток."
	_sync_structure_inspection()
	hud.render(sim)

func _on_drill_helper_pressed(cell: Vector2i) -> void:
	if cell!=_terrain_card_cell:_close_terrain_card()
	if current_id.is_empty() or not world.visible or pause_menu.visible or graphics_menu.visible:
		return
	sim.release_classic_worker()
	if _stationary_mining_aim or mode != "dig" or not Simulation.PcTempo.supports_assisted_hand_drilling(sim.work_tempo):
		_on_tile_pressed(cell)
		return
	if (sim.fog_enabled and not sim.revealed.has(cell)) or sim.finished or sim.failed or not sim.queued.has(cell):
		return
	if sim.request_drill_helper(cell):
		_play_effect(0)
	else:
		sim.message = "Помощник недоступен. Нужен свободный шахтёр и открытый подход с другой стороны."
	hud.render(sim)


func _on_tile_pressed(cell: Vector2i) -> void:
	if current_id.is_empty() or not world.visible or pause_menu.visible:
		return
	if cell!=_terrain_card_cell:_close_terrain_card()
	sim.release_classic_worker()
	var queued_before: int = sim.queued.size()
	var ore_before: int = sim.ore
	if _stationary_mining_aim:
		var station := _selected_structure
		if cell == station:
			_toggle_stationary_mining()
			return
		if sim.request_stationary_mining_pulse(station,cell):
			world.announce_stationary_mining(station,cell)
			_set_stationary_aim(false)
			_play_effect(0)
		_sync_structure_inspection()
		hud.render(sim)
		return
	if sim.fog_enabled and not sim.revealed.has(cell):
		return
	_release_selected_holds()
	if mode in ["dig","upgrade","fuel_station","power_station"]:
		cell=sim.experimental_plant_body_owner(cell)
	if mode in ["dig","upgrade","geological_center","super_teleport"]:
		cell = sim.geology_apron_owner(cell)
	if mode in ["dig","upgrade","ore_refinery"]:
		cell = sim.refinery_back_owner(cell)
	if mode == "docks" and world.dock_preview_enabled:
		if sim.construction_sites.get(cell,{}).get("kind","") == "docks":
			sim.action_at(cell,"docks")
		elif sim.request_oriented_dock(cell,_dock_facing):
			_play_effect(0)
		_sync_structure_inspection()
		hud.render(sim)
		return
	if mode == "crusher_beam":
		if _is_selectable_crusher(_selected_vehicle) and sim.request_crusher_beam(_selected_vehicle,cell):
			world.announce_crusher_excavation(_selected_vehicle,cell)
			_play_effect(0)
		_sync_structure_inspection()
		hud.render(sim)
		return
	if mode == "sonic_repellent":
		if _is_selectable_miner(_selected_miner):
			sim.request_sonic_repellent(_selected_miner,cell)
		else:
			sim.message = "Сначала выберите свободного пешего шахтёра."
		_sync_structure_inspection()
		hud.render(sim)
		return
	if mode == "dig" and _known_parked(cell):
		_play_ui_cue("ui_select")
		_selected_parked = cell
		_selected_structure = cell if sim.parked_vehicles[cell].get("on_super_pad",false) else Vector2i(-1,-1)
		_selected_vehicle = -1
		_sync_structure_inspection()
		return
	_selected_parked = Vector2i(-1, -1)
	_selected_vehicle = -1
	_selected_miner = -1
	if mode=="dig" and world.view_mode=="top" and graphics.snapshot().context_terrain_card:
		# Specialty tutorial reclamation remains in its existing inspector.
		var info:Dictionary={} if current_id=="t03" and sim.roads.has(cell) else sim.terrain_card(cell)
		if not info.is_empty():
			_selected_structure=Simulation.NONE
			world.clear_crew_box()
			_terrain_card_cell=cell
			_terrain_card_kind=str(sim.cells.get(cell,""))
			_play_ui_cue("ui_select")
			_sync_structure_inspection();hud.render(sim)
			return
	_close_terrain_card()
	if mode=="dig" and sim.construction_sites.has(cell):
		_selected_structure=cell
		_play_ui_cue("ui_select")
		_sync_structure_inspection()
		hud.render(sim)
		return
	var seam: bool = sim.battery_mode and sim.recharge_cells.has(cell)
	var patchable:bool=mode=="dig" and sim.erosion_patchable(cell)
	var selected_road: bool = mode == "dig" and _offers_road_removal() and sim.roads.has(cell)
	_selected_structure = cell if sim.structures.has(cell) or (mode == "dig" and (seam or selected_road or patchable)) else Vector2i(-1, -1)
	_sync_structure_inspection()
	# In the default tool, a building click inspects it. Explicit build/upgrade tools
	# still act on the tile normally.
	if mode == "dig" and (sim.structures.has(cell) or seam or selected_road or patchable):
		_play_ui_cue("ui_select")
		if current_id == "m11" and cell == Campaign.WATER_LOT_FAR_DOCK and sim.structures.get(cell,{}).get("kind","") == "docks":
			sim.message = "Дальние доки без питания. Восстановите разрывы в энергопути (2)." if not sim.structures[cell].powered else "Дальние доки работают. Обучите моряка и закажите Rapid Rider (V)."
			hud.render(sim)
		if cell == sim.get_training_rider_dock() and sim.structures.get(cell,{}).get("kind","") == "docks":
			sim.message = "Учебные доки: обучите моряка, затем V → сюда. Катер бесплатно." if sim.structures[cell].powered else "Учебные доки без питания. Подключите путь рядом со складом."
			hud.render(sim)
		return
	var can_start_assembly:bool=mode in ["teleport_pad","power_station","support_station","super_teleport"] and not sim.structures.has(cell) and not sim.construction_sites.has(cell)
	sim.action_at(cell, mode, _dock_facing if mode in ["geological_center","ore_refinery","super_teleport","upgrade_station"] or (mode=="power_station" and world.full_power_preview) or (mode in ["teleport_pad","support_station"] and world.full_pad_preview) else Vector2i.ZERO)
	if can_start_assembly and sim.structures.get(cell,{}).get("kind","")==mode:
		world.note_instant_assembly(sim,cell)
	if sim.queued.size() != queued_before or sim.ore != ore_before:
		_play_effect(0)

func _toggle_mobile_mining(index:int)->void:
	if not world.visible or paused or graphics_menu.visible or pause_menu.visible or index!=_selected_vehicle or not _is_selectable_crusher(index):return
	if mode=="crusher_beam":
		hud.select_mode("dig")
		return
	if mode=="dig" and sim.workers[index].state=="idle" and hud._mode_selectable("crusher_beam"):
		hud.select_mode("crusher_beam")

# Only already visible, crewed ground rigs can share this inspection control.
# Click picking, vehicle orders, cursor hover and double-click retain their
# usual semantics. Never read or change parked, covered or carried hulls.
func _visible_land_stack()->Array[int]:
	var out:Array[int]=[]
	if mode!="dig" or not world.visible or world.view_mode!="top" or not world.allow_vehicle_pick or not _is_manual_land_rig(_selected_vehicle) or _truck_load_owner>=0 or sim.finished or sim.failed:return out
	if not world.fleets.has(_selected_vehicle):return out
	var anchor:Node3D=world.fleets[_selected_vehicle]
	if not anchor.is_visible_in_tree() or world._stowed(_selected_vehicle):return out
	var cell:Vector2i=sim.workers[_selected_vehicle].cell
	for k:int in world.fleets:
		if not _is_manual_land_rig(k) or sim.workers[k].cell!=cell or world._stowed(k):continue
		var rig:Node3D=world.fleets[k]
		if rig.is_visible_in_tree() and rig.global_position.distance_squared_to(anchor.global_position)<=0.04:out.append(k)
	out.sort()
	return out

# Workers standing at one simulated point may be drawn on different depot
# steps to avoid mesh intersections. The screen ray remains untouched; let a
# deliberate inspector action select another member at this known position.
func _visible_crew_stack()->Array[int]:
	var out:Array[int]=[]
	if mode!="dig" or not world.visible or world.view_mode!="top" or not world.allow_vehicle_pick or not _is_selectable_miner(_selected_miner) or sim.finished or sim.failed or not world.crew_box_indices.is_empty() or world.truck_load_aim or _stationary_mining_aim:return out
	var anchor:Dictionary=sim.workers[_selected_miner]
	if _selected_miner>=world.miners.size() or not world.miners[_selected_miner].is_visible_in_tree() or anchor.state=="carrier_stowed" or anchor.get("ferry_passenger",false):return out
	for k in mini(world.miners.size(),sim.workers.size()):
		if not _is_selectable_miner(k) or not world.miners[k].is_visible_in_tree():continue
		var other:Dictionary=sim.workers[k]
		if other.cell!=anchor.cell or other.state=="carrier_stowed" or other.get("ferry_passenger",false):continue
		if Vector2(other.pos).distance_squared_to(Vector2(anchor.pos))<=.04:out.append(k)
	return out

func _cycle_crew_stack()->void:
	if pause_menu.visible or graphics_menu.visible or _quit_dialog.visible or _name_dialog.visible or _evacuation_dialog.visible:return
	var group:=_visible_crew_stack()
	if group.size()>1:_on_miner_pressed(group[(group.find(_selected_miner)+1)%group.size()],false)

func _cycle_land_stack()->void:
	if pause_menu.visible or graphics_menu.visible or _quit_dialog.visible:return
	var group:=_visible_land_stack()
	if group.size()<2:return
	_selected_vehicle=group[(group.find(_selected_vehicle)+1)%group.size()]
	_play_ui_cue("ui_select");_sync_structure_inspection();hud.render(sim)

func _on_vehicle_pressed(index: int) -> void:
	if mode != "dig" or not world.visible or not (_is_manual_land_rig(index) or _is_selectable_scout(index) or _is_selectable_dozer(index) or _is_selectable_crusher(index) or _is_selectable_carrier(index) or _is_selectable_rapid_rider(index)):
		return
	_close_terrain_card()
	_release_selected_holds()
	_play_ui_cue("ui_select")
	var boarded_candidate := _selected_vehicle if _selected_vehicle >= 0 else _selected_miner
	_carrier_driver = boarded_candidate if _is_selectable_carrier(index) and not _is_selectable_carrier(_selected_vehicle) else _carrier_driver if index == _selected_vehicle else -1
	_selected_parked = Vector2i(-1, -1)
	_selected_structure = Vector2i(-1, -1)
	_selected_miner = -1
	_selected_vehicle = index
	_sync_structure_inspection()
	hud.render(sim)

func _on_crew_box_selected(count: int) -> void:
	_close_terrain_card()
	_release_selected_holds()
	_selected_miner = -1
	_selected_vehicle = -1
	_selected_parked = Simulation.NONE
	_selected_structure = Simulation.NONE
	_sync_structure_inspection()
	if count > 0:
		sim.message = "В группе: %d. ПКМ отправит свободных на разведанную сушу." % count
		if _group_meal_active():sim.message+=" Кнопка в карточке отправит свободных голодных поесть."
		hud.render(sim)

func _release_selected_holds()->void:
	sim.release_selected_driller()
	sim.release_classic_worker()

func _on_miner_pressed(index: int, direct_click:bool=true) -> void:
	if not world.visible or _stationary_mining_aim or not _is_selectable_miner(index):
		return
	_close_terrain_card()
	# Selection hold is armed by this deliberate player click, never by HUD
	# refreshes, hovering, or repeated clicks on an already selected miner.
	var changed:bool=_selected_miner!=index or _selected_vehicle>=0 or _selected_parked!=Simulation.NONE or _selected_structure!=Simulation.NONE
	if changed:_release_selected_holds()
	elif not direct_click:sim.release_classic_worker()
	_play_ui_cue("ui_select")
	_selected_parked = Vector2i(-1, -1)
	_selected_structure = Vector2i(-1, -1)
	_selected_vehicle = -1
	_selected_miner = index
	if mode=="dig" and world.view_mode=="top" and not paused and not pause_menu.visible and not graphics_menu.visible and not _evacuation_dialog.visible and not _name_dialog.visible and not _quit_dialog.visible:
		if direct_click and graphics.snapshot().classic_selection_hold:
			# Re-clicking the same miner after an order can deliberately stop him again.
			if not sim.is_classic_worker_held(index):
				sim.release_selected_driller()
				sim.hold_classic_worker(index)
		elif changed:sim.hold_selected_driller(index)
	_sync_structure_inspection()
	hud.render(sim)

func _is_selectable_miner(index: int) -> bool:
	if index < 0 or index >= sim.workers.size():
		return false
	var w: Dictionary = sim.workers[index]
	return w.state != "evacuated" and w.vehicle.is_empty() and (not sim.fog_enabled or sim.revealed.has(w.cell))

func _order_selected_pickup(cell: Vector2i,requested:String="") -> void:
	if paused and sim.resource_priority.has("specimen_pickup"):return
	if requested!="" and (not sim.resource_priority.has("specimen_pickup") or not world.crew_box_indices.is_empty()):return
	if not world.visible or graphics_menu.visible or pause_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _stationary_mining_aim or mode != "dig" or not _is_selectable_miner(_selected_miner):
		return
	if sim.finished or sim.failed:
		return
	sim.release_classic_worker()
	if sim.request_pickup(_selected_miner,cell,requested):
		sim.message = ("Шахтёр идёт за рудой." if requested=="ore" else "Шахтёр идёт за кристаллом.") if requested!="" else "Шахтёр идёт за добычей."
		_sync_structure_inspection()
	elif not sim.can_order_pickup(sim.workers[_selected_miner]):
		sim.message = "Здесь нужен свободный шахтёр, которому доступен сбор."
	elif sim.all_loose_held_for_build(cell):
		sim.message = "Этот груз уже зарезервирован для стройки. Чтобы освободить его, отмените стройку."
	elif requested!="" and sim.piles.has(cell) and not sim._paused_piles.has(cell) and sim._available_pile(cell).get(requested,0)<=0:
		sim.message="Эта руда уже назначена к перевозке." if requested=="ore" else "Этот кристалл уже назначен к перевозке."
	else:
		sim.message = "Выберите свободную добычу с открытым путём до склада."
	hud.render(sim)

func _order_selected_rubble(cell:Vector2i)->void:
	sim.release_classic_worker()
	if not sim.resource_priority.get("personal_rubble_order",false) or not world.visible or paused or graphics_menu.visible or pause_menu.visible or menu.visible or _stationary_mining_aim or (_evacuation_dialog.visible or _name_dialog.visible or _quit_dialog.visible) or mode!="dig" or world.view_mode!="top" or sim.finished or sim.failed or not world.crew_box_indices.is_empty() or _selected_vehicle>=0 or _selected_parked!=Simulation.NONE or _selected_structure!=Simulation.NONE or not _is_selectable_miner(_selected_miner):return
	if sim.fog_enabled and not sim.revealed.has(cell):
		sim.message="Сначала разведайте этот участок."
	elif sim.cells.get(cell,"")!="rubble":
		sim.message="Ctrl+ПКМ: выберите разведанный завал."
	else:
		var w:Dictionary=sim.workers[_selected_miner]
		sim.message="Личный приказ недоступен. Нужен свободный пеший шахтёр." if w.state!="idle" or not w.cargo.is_empty() or not w.cargo_units.is_empty() else "Этому шахтёру недоступна расчистка выбранного завала."
		sim.request_personal_rubble(_selected_miner,cell)
	_sync_structure_inspection();hud.render(sim)

func _order_selected_unit(cell: Vector2i) -> void:
	if not world.visible or graphics_menu.visible or pause_menu.visible:
		return
	if not world.crew_box_indices.is_empty():
		if paused or mode != "dig" or _stationary_mining_aim or world.view_mode != "top" or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or sim.finished or sim.failed or (sim.fog_enabled and not sim.revealed.has(cell)) or sim.cells.get(cell,"") not in ["floor","rubble","base"]:
			return
		var sent := 0
		for index in world.crew_box_indices:
			if not _is_selectable_miner(index):
				continue
			var worker: Dictionary = sim.workers[index]
			# Group movement is not individual task override. Jobs and cargo
			# continue even if the worker was idle at the time of selection.
			if worker.state not in ["idle","direct_move"] or not worker.cargo.is_empty() or not worker.cargo_units.is_empty() or worker.stun > 0.0 or worker.get("ferry_passenger",false) or worker.has("rapid_berth"):
				continue
			sim.request_move(index,cell)
			if sim.workers[index].state == "direct_move" and sim.workers[index].target == cell:
				sent += 1
		sim.message = "К точке идут: %d из %d." % [sent,world.crew_box_indices.size()] if sent > 0 else "Нет свободных шахтёров с сухим проходом к точке."
		hud.render(sim)
		return
	# A deliberate command releases the optional hold, even when the target
	# cannot be reached. Preserve a previously assigned pile until a verified
	# new dry route is accepted; a loaded miner must not lose his delivery.
	if sim.is_classic_worker_held(_selected_miner):
		if paused or mode!="dig" or world.view_mode!="top" or (_evacuation_dialog.visible or _name_dialog.visible or _quit_dialog.visible):return
		if sim.resource_priority.get("personal_wall_order",false) and sim.cells.get(cell,"") in ["dirt","wall"]:
			var i:=_selected_miner
			sim.release_classic_worker()
			if sim._holdable_face(i):sim.hold_selected_driller(i)
			sim.request_personal_wall(i,cell)
			sim.release_selected_driller()
		else:
			sim.request_classic_move(_selected_miner,cell)
		_sync_structure_inspection();hud.render(sim)
		return
	# A personal wall order uses the selected foot worker only. The group
	# branch above still accepts dry ground only, and the separate LMB
	# terrain handler keeps its ordinary communal work queue.
	if sim.resource_priority.get("personal_wall_order",false) and mode=="dig" and world.view_mode=="top" and _selected_vehicle<0 and _selected_parked==Simulation.NONE and _selected_structure==Simulation.NONE and _is_selectable_miner(_selected_miner) and (not sim.fog_enabled or sim.revealed.has(cell)) and sim.cells.get(cell,"") in ["dirt","wall"]:
		if not paused and not (_evacuation_dialog.visible or _name_dialog.visible or _quit_dialog.visible) and not _stationary_mining_aim and not sim.finished and not sim.failed:
			# Some early eligibility refusals have no message; give a precise
			# default. The simulator replaces it for a contested face,
			# an unreachable route, or a successful actual assignment.
			var miner:Dictionary=sim.workers[_selected_miner]
			if sim.is_selected_driller_held(_selected_miner):
				sim.message="Шахтёр уже ждёт у этой стены. Выберите другую стену или пол." if miner.target==cell else "Личный приказ недоступен. Шахтёр продолжает ждать."
			elif miner.state!="idle" or not miner.get("tools",[]).has("drill") or not miner.cargo.is_empty() or not miner.cargo_units.is_empty():
				sim.message="Личный приказ недоступен. Нужен свободный шахтёр с буром."
			else:
				sim.message="Эту стену нельзя поручить выбранному шахтёру."
			sim.request_personal_wall(_selected_miner,cell)
			_sync_structure_inspection();hud.render(sim)
		return
	if sim.is_selected_driller_held(_selected_miner):
		if not paused and mode=="dig" and world.view_mode=="top" and not (_evacuation_dialog.visible or _name_dialog.visible or _quit_dialog.visible):
			sim.redirect_held_driller(_selected_miner,cell)
			_sync_structure_inspection();hud.render(sim)
		return
	if _is_selectable_rapid_rider(_selected_vehicle):
		var rider := _selected_vehicle
		if sim.cells.get(cell,"") == "water":
			sim.request_rapid_rider_move(rider,cell)
		elif sim.rapid_rider_manual(rider) and sim.request_rapid_rider_exit(rider,cell):
			_selected_vehicle = -1
			_selected_miner = rider
			_update_fog()
		_sync_structure_inspection()
		hud.render(sim)
		return
	if _is_selectable_carrier(_selected_vehicle):
		if sim.fog_enabled and not sim.revealed.has(cell):
			return
		var sailor: Dictionary = sim.workers[_selected_vehicle]
		if sim.cells.get(cell, "") == "water":
			sim.request_move(_selected_vehicle, cell)
		elif int(sailor.get("carrier_passenger", -1)) >= 0:
			sim.request_carrier_unload(_selected_vehicle, cell)
		elif int(sailor.get("carrier_foot_passenger", -1)) >= 0:
			sim.request_carrier_unload_foot(_selected_vehicle, cell)
		_sync_structure_inspection()
		hud.render(sim)
		return
	var dozer := _is_selectable_dozer(_selected_vehicle)
	var crusher := _is_selectable_crusher(_selected_vehicle)
	var land_rig := _is_manual_land_rig(_selected_vehicle)
	var unit := _selected_vehicle if dozer or crusher or land_rig or _is_selectable_scout(_selected_vehicle) else _selected_miner
	if not (dozer or crusher or land_rig or _is_selectable_scout(unit) or _is_selectable_miner(unit)):
		return
	if (land_rig or crusher) and ((sim.fog_enabled and not sim.revealed.has(cell)) or sim.cells.get(cell, "") in ["water", "lava"]):
		return
	if dozer and sim.cells.get(cell,"") == "rubble" and (not sim.fog_enabled or sim.revealed.has(cell)):
		sim.request_dozer_clear(unit,cell)
	else:
		sim.request_move(unit,cell)
	_sync_structure_inspection()
	hud.render(sim)

func _exchange_selected_gear()->void:
	sim.release_classic_worker()
	if not _personal_order_context() or not _is_selectable_miner(_selected_miner):return
	sim.request_belt_exchange(_selected_miner);_sync_structure_inspection();hud.render(sim)

func _equip_selected_miner(tool: String) -> void:
	sim.release_classic_worker()
	if not world.visible or graphics_menu.visible or not _is_selectable_miner(_selected_miner):
		return
	sim.request_tool(_selected_miner,tool)
	_sync_structure_inspection()
	hud.render(sim)

func _upgrade_selected_belt() -> void:
	sim.release_classic_worker()
	if not world.visible or graphics_menu.visible or pause_menu.visible or _quit_dialog.visible or (_evacuation_dialog.visible or _name_dialog.visible) or (current_id != Campaign.BELT_PRACTICE_ID and not sim.resource_priority.get("field_belt",false)):
		return
	sim.request_belt_upgrade(_selected_miner)
	_sync_structure_inspection()
	hud.render(sim)

func _feed_selected_miner() -> void:
	sim.release_classic_worker()
	if _group_meal_active():
		var count:int=world.crew_box_indices.size()
		var sent:int=sim.request_group_meal(world.crew_box_indices)
		_group_meal_key.clear()
		_sync_structure_inspection()
		if sent>0:sim.message="На станцию за едой идут: %d из %d." % [sent,count]
		elif not _group_meal_explanation.is_empty():sim.message=_group_meal_explanation
		hud.render(sim)
		return
	if not world.visible or graphics_menu.visible or not _is_selectable_miner(_selected_miner):
		return
	sim.request_feed_worker(_selected_miner)
	_sync_structure_inspection()
	hud.render(sim)

func _is_selectable_scout(index: int) -> bool:
	if index < 0 or index >= sim.workers.size():
		return false
	var w: Dictionary = sim.workers[index]
	return w.vehicle in ["hover_scout","tunnel_scout"] and (not sim.fog_enabled or sim.revealed.has(w.cell))

func _is_selectable_rapid_rider(index: int) -> bool:
	if index < 0 or index >= sim.workers.size():
		return false
	var w: Dictionary = sim.workers[index]
	return w.vehicle == "rapid_rider" and (not sim.fog_enabled or sim.revealed.has(w.cell))

func _toggle_selected_rapid_rider_mode() -> void:
	if not world.visible or graphics_menu.visible or mode != "dig":
		return
	if _is_selectable_rapid_rider(_selected_vehicle):
		sim.set_rapid_rider_manual(_selected_vehicle,not sim.rapid_rider_manual(_selected_vehicle))
	elif _is_selectable_miner(_selected_miner) and sim.rapid_rider_berth(_selected_miner) != Vector2i(-1,-1):
		if sim.request_reboard_rapid_rider(_selected_miner):
			_selected_vehicle = _selected_miner
			_selected_miner = -1
	_sync_structure_inspection()
	hud.render(sim)

func _rapid_cargo_action(action: String) -> void:
	if not world.visible or graphics_menu.visible or mode != "dig" or not _is_selectable_miner(_selected_miner):
		return
	if action == "take":
		sim.request_take_rapid_cargo(_selected_miner)
	elif action == "deliver":
		sim.request_deliver_rapid_cargo(_selected_miner)
	_sync_structure_inspection()
	hud.render(sim)

func _is_selectable_carrier(index: int) -> bool:
	if index < 0 or index >= sim.workers.size():
		return false
	var w: Dictionary = sim.workers[index]
	return w.vehicle == "cargo_carrier" and (not sim.fog_enabled or sim.revealed.has(w.cell))


func _can_load_selected_carrier() -> bool:
	return _is_selectable_carrier(_selected_vehicle) and sim.can_carrier_load(_selected_vehicle, _carrier_driver)


func _load_selected_carrier() -> void:
	if world.visible and mode == "dig" and _can_load_selected_carrier():
		sim.request_carrier_load(_selected_vehicle, _carrier_driver)
		_sync_structure_inspection()


func _is_selectable_dozer(index: int) -> bool:
	if index < 0 or index >= sim.workers.size():
		return false
	var w: Dictionary = sim.workers[index]
	return w.vehicle == "loader_dozer" and (not sim.fog_enabled or sim.revealed.has(w.cell))

func _is_selectable_crusher(index: int) -> bool:
	if index < 0 or index >= sim.workers.size():
		return false
	var w: Dictionary = sim.workers[index]
	return w.vehicle in ["chrome_crusher","small_laser_cutter","large_laser_cutter"] and (not sim.fog_enabled or sim.revealed.has(w.cell))

func _is_upgradable_vehicle(index: int) -> bool:
	if index < 0 or index >= sim.workers.size():
		return false
	var w: Dictionary = sim.workers[index]
	return (sim.allowed_modes.is_empty() or sim.allowed_modes.has("upgrade_vehicle")) and (w.vehicle in Simulation.VEHICLE_DRILL_KIT_KINDS or w.vehicle == "large_laser_cutter" or (w.vehicle=="hover_scout" and sim.classic_hover_upgrades()) or (w.vehicle=="loader_dozer" and sim.classic_dozer_upgrades())) and (not sim.fog_enabled or sim.revealed.has(w.cell))

func _is_manual_land_rig(index: int) -> bool:
	if index < 0 or index >= sim.workers.size():
		return false
	var w: Dictionary = sim.workers[index]
	return w.vehicle in ["small_truck","small_digger","granite_grinder"] and (not sim.fog_enabled or sim.revealed.has(w.cell))

func _upgrade_selected_scanner()->void:
	if not world.visible or not _is_upgradable_vehicle(_selected_vehicle):return
	var amount:int=sim.ore
	sim.request_vehicle_scanner_upgrade(_selected_vehicle)
	if sim.ore<amount:_play_effect(0)
	_sync_structure_inspection()
	hud.render(sim)

func _upgrade_selected_engine() -> void:
	if not world.visible or not _is_upgradable_vehicle(_selected_vehicle):
		return
	var amount: int = sim.ore
	sim.request_vehicle_engine_upgrade(_selected_vehicle)
	if sim.ore < amount:
		_play_effect(0)
	_sync_structure_inspection()
	hud.render(sim)

func _clear_truck_load()->void:
	_miner_pick_owner=-1;_truck_load_owner=-1;_truck_load_kind="";world.truck_load_aim=false

func _truck_load_context()->bool:
	return _personal_order_context()

func _personal_order_context()->bool:
	return world.visible and hud.visible and not menu.visible and not paused and not pause_menu.visible and not graphics_menu.visible and not _evacuation_dialog.visible and not _name_dialog.visible and not _quit_dialog.visible and not _stationary_mining_aim and mode=="dig" and world.view_mode=="top" and not sim.failed and not sim.finished

func _personal_pick_context()->bool:
	return sim.resource_priority.has("personal_pick_menu") and _truck_load_context() and world.crew_box_indices.is_empty() and _is_selectable_miner(_selected_miner) and _selected_vehicle<0 and _selected_structure==Simulation.NONE and _selected_parked==Simulation.NONE

func _aim_personal_pick(kind:String)->void:
	if not _personal_pick_context() or kind not in ["ore","crystal"]:return
	var w:Dictionary=sim.workers[_selected_miner]
	if w.get("personal_pickup",false) and w.pile_kind==kind:
		sim.cancel_personal_pickup(_selected_miner);_clear_truck_load()
	elif _miner_pick_owner==_selected_miner and _truck_load_kind==kind:_clear_truck_load()
	elif (sim.personal_pick_kinds(_selected_miner)&(1 if kind=="ore" else 2))!=0:
		_clear_truck_load();_miner_pick_owner=_selected_miner;_truck_load_kind=kind;world.truck_load_aim=true
		sim.message="Укажите клетку с рудой. Esc — отмена." if kind=="ore" else "Укажите клетку с кристаллом. Esc — отмена."
	_sync_structure_inspection();hud.render(sim)

func _aim_truck_load(kind:String)->void:
	if not _truck_load_context() or kind not in ["ore","crystal"]:return
	var status:String=sim.truck_pickup_status(_selected_vehicle)
	if status=="ordered" and sim.workers[_selected_vehicle].pile_kind==kind:
		sim.cancel_truck_pickup(_selected_vehicle);_clear_truck_load();_sync_structure_inspection();hud.render(sim);return
	if status!="ready":return
	if _truck_load_owner==_selected_vehicle and _truck_load_kind==kind:
		_clear_truck_load()
	else:
		_truck_load_owner=_selected_vehicle;_truck_load_kind=kind;world.truck_load_aim=true
		sim.message="Укажите клетку с рудой. Esc — отмена." if kind=="ore" else "Укажите клетку с кристаллом. Esc — отмена."
	_sync_structure_inspection();hud.render(sim)

func _order_truck_load(cell:Vector2i)->void:
	if _miner_pick_owner>=0:
		if not _personal_pick_context() or _miner_pick_owner!=_selected_miner or not world.truck_load_aim:return
		if sim.request_pickup(_selected_miner,cell,_truck_load_kind):
			sim.message="Шахтёр идёт за рудой." if _truck_load_kind=="ore" else "Шахтёр идёт за кристаллом.";_clear_truck_load()
		else:sim.message="Нужен свободный выбранный материал и разведанный путь к складу."
		_sync_structure_inspection();hud.render(sim);return
	if not _truck_load_context() or _truck_load_owner!=_selected_vehicle or not world.truck_load_aim:return
	if sim.request_truck_pickup(_truck_load_owner,cell,_truck_load_kind):
		_clear_truck_load()
	else:
		sim.message="Здесь нет свободной выбранной добычи с разведанным путём к складу."
	_sync_structure_inspection();hud.render(sim)

func _unload_selected_truck()->void:
	if not world.visible or paused or graphics_menu.visible or pause_menu.visible or _quit_dialog.visible or _evacuation_dialog.visible or _name_dialog.visible or mode!="dig":return
	if sim.request_truck_field_unload(_selected_vehicle):
		_sync_structure_inspection();hud.render(sim)

func _upgrade_selected_vehicle() -> void:
	if not world.visible or not _is_upgradable_vehicle(_selected_vehicle):
		return
	var amount: int = sim.ore
	sim.request_vehicle_upgrade(_selected_vehicle)
	if sim.ore < amount:
		_play_effect(0)
	_sync_structure_inspection()
	hud.render(sim)

func _known_parked(cell: Vector2i) -> bool:
	return (sim.vehicle_parking or sim.parked_vehicles.get(cell,{}).get("kind") in Simulation.WATER_RETURNABLE) and (not sim.fog_enabled or sim.revealed.has(cell)) and sim.parked_vehicles.has(cell)


func _can_inspect_parkable(index: int) -> bool:
	if not sim.vehicle_parking or index < 0 or index >= sim.workers.size():
		return false
	var driver: Dictionary = sim.workers[index]
	return sim.can_inspect_dismount(driver) and (not sim.fog_enabled or sim.revealed.has(driver.cell))


func _board_selected_parked() -> void:
	sim.release_classic_worker()
	if not world.visible or mode!="dig" or not _known_parked(_selected_parked):return
	var rig:Dictionary=sim.parked_vehicles[_selected_parked]
	if sim.has_independent_driver_request(_selected_parked) and (rig.get("driver_requested",false) or not _is_selectable_miner(_selected_miner)):
		sim.request_empty_vehicle_driver(_selected_parked)
	elif _is_selectable_miner(_selected_miner):
		sim.request_parked_board(_selected_miner,_selected_parked)
	_sync_structure_inspection()
	hud.render(sim)


func _dismount_selected_vehicle() -> void:
	if not world.visible or not _can_inspect_parkable(_selected_vehicle):
		return
	var index := _selected_vehicle
	# Keep the visible parked chassis pointed where the driver stopped.
	var rig:=world.fleets.get(index) as Node3D
	var yaw_deg:=-1
	if is_instance_valid(rig) and sim.workers[index].vehicle in Simulation.PARK_HEADING_KINDS:
		var forward:=rig.global_basis.z
		yaw_deg=posmod(roundi(rad_to_deg(atan2(forward.x,forward.z))),360)
	sim.request_dismount(index,yaw_deg)
	if _is_selectable_miner(index):
		_selected_vehicle = -1
		_selected_miner = index
	_sync_structure_inspection()


func _on_loaded_truck_departed(i:int,cell:Vector2i)->void:
	# Presentation only. A second player's selection or cold Continue must
	# not reselect the driver, duplicate the return, or replay the shimmer.
	if _selected_vehicle==i:_selected_vehicle=-1;_selected_miner=i;_selected_parked=Simulation.NONE;_selected_structure=Simulation.NONE
	world.announce_vehicle_departure(cell);_sync_structure_inspection();hud.render(sim)

func _primary_relocation_selected()->bool:
	if current_id not in ["m10","m19"] or mode!="dig" or sim.finished or sim.failed or not sim.primary_relocation_enabled() or not sim.resource_priority.get("primary_relocation",{}).is_empty():return false
	if sim.fog_enabled and not sim.revealed.has(_selected_structure):return false
	var building:Dictionary=sim.structures.get(_selected_structure,{})
	return _selected_structure==sim.base or (building.get("kind","")=="tool_store" and building.has("field_store_front"))

func _request_primary_relocation_dialog()->void:
	if paused or _evacuation_dialog.visible or _name_dialog.visible or _quit_dialog.visible or not _primary_relocation_selected():return
	var target:Vector2i=sim.primary_relocation_candidate(_selected_structure)
	if target==Simulation.NONE or not sim.primary_relocation_error(target).is_empty():return
	_primary_store_to_keep=target;_building_to_return=Simulation.NONE;_loaded_to_return=-1;_evacuation_index=-1
	_evacuation_dialog.title="Перенести главный склад?"
	_evacuation_dialog.ok_button_text="Перенести"
	_evacuation_dialog.dialog_text="Склад (%d, %d) станет главным. Прежний склад будет отправлен на корабль без возврата материалов; его улучшения не переносятся. Руда, кристаллы и шахтёры остаются на своих местах. Старая сеть питания может отключиться."%[target.x,target.y]
	_cancel_follow_hold()
	_evacuation_dialog.popup_centered_clamped(Vector2i(475,225),.90)
	_evacuation_dialog.get_cancel_button().grab_focus();world.orbit_input_blocked=true;world.animation_paused=true
	_sync_mine_ambience();_sync_mine_foley(0.)

func _return_selected_vehicle() -> void:
	if not world.visible or graphics_menu.visible or pause_menu.visible or mode != "dig":
		return
	if _primary_relocation_selected():
		_request_primary_relocation_dialog();return
	if sim.parked_return_value(_selected_parked)>0:
		if sim.request_return_empty_vehicle(_selected_parked):_selected_parked=Simulation.NONE
		_sync_structure_inspection()
		hud.render(sim)
		return
	if sim.building_return_value(_selected_structure)!=Vector2i.ZERO:
		var cell:=_selected_structure
		if (current_id=="t03" or sim.field_building_return()) and sim.building_return_error(cell).is_empty():
			if (_evacuation_dialog.visible or _name_dialog.visible):return
			var paid:Vector2i=sim.building_return_value(cell)
			_building_to_return=cell
			_evacuation_index=-1
			_evacuation_dialog.title="Отправить здание на корабль?"
			_evacuation_dialog.dialog_text="%s исчезнет. На месте останется %d руды и %d энергокристаллов. Склад получит их только после доставки. Питание может отключиться." % [Simulation.BUILDINGS.get(sim.structures[cell].kind,"Здание"),paid.x,paid.y]
			if (sim.resource_priority.has("paid_air_salvage") or (sim.field_building_return() and current_id in ["m09","m12","m13","m14","m15","m22"])) and sim.structures[cell].kind=="support_station" and sim.structures[cell].powered:
				_evacuation_dialog.dialog_text+=" Эта станция снабжает воздухом до 10 шахтёров. В шахте сейчас: %d."%sim.active_worker_count()
			if sim.structures[cell].level>1:_evacuation_dialog.dialog_text+=" Улучшения не возвращаются."
			_cancel_follow_hold()
			_evacuation_dialog.popup_centered_clamped(Vector2i(475,200),0.90)
			_evacuation_dialog.get_cancel_button().grab_focus()
			world.orbit_input_blocked=true
			world.animation_paused=true
			_sync_mine_ambience();_sync_mine_foley(0.0)
		else:_finish_building_return(cell)
		return

	var index := _selected_vehicle if _selected_vehicle >= 0 else _selected_miner
	if index < 0 or index >= sim.workers.size():return
	if sim.is_loaded_returnable_vehicle(index):
		if paused or _evacuation_dialog.visible or _name_dialog.visible or not sim.can_return_vehicle(index):return
		var units:Array=sim.workers[index].cargo_units
		_loaded_to_return=index;_building_to_return=Simulation.NONE;_evacuation_index=-1
		_clear_truck_load();_evacuation_dialog.title="Отправить гружёный погрузчик?" if sim.workers[index].vehicle=="loader_dozer" else "Отправить гружёный самосвал?"
		_evacuation_dialog.dialog_text="Водитель останется в шахте. На земле останутся груз (руда: %d, кристаллы: %d) и ещё %d ЭК за шасси. Склад получит их только после доставки. Улучшения не возвращаются."%[units.count("ore"),units.count("crystal"),sim.vehicle_return_value(index)]
		_cancel_follow_hold();_evacuation_dialog.popup_centered_clamped(Vector2i(475,205),.90)
		_evacuation_dialog.get_cancel_button().grab_focus();world.orbit_input_blocked=true;world.animation_paused=true
		_sync_mine_ambience();_sync_mine_foley(0.);return
	var cell: Vector2i = sim.workers[index].get("rapid_berth",sim.workers[index].cell)
	if sim.request_return_vehicle(index):
		_selected_vehicle = -1
		_selected_miner = index
		_selected_parked = Vector2i(-1,-1)
		_selected_structure = Vector2i(-1,-1)
		world.announce_vehicle_departure(cell)
	_sync_structure_inspection()
	hud.render(sim)

func _field_workshop_occupant(cell:Vector2i)->bool:
	return bool(sim.resource_priority.get("field_belt",false)) and sim.structures.get(cell,{}).get("kind")=="upgrade_station"

func _idle_building_occupant(cell:Vector2i)->int:
	if mode!="dig":return -1
	var workshop:=_field_workshop_occupant(cell)
	if not workshop and ((current_id!="t03" and not sim.field_building_return()) or sim.building_return_value(cell)==Vector2i.ZERO):return -1
	for i in sim.workers.size():
		var w:Dictionary=sim.workers[i]
		if w.cell==cell and w.state=="idle" and w.cargo.is_empty() and _is_selectable_miner(i) and (not workshop or w.get("engineer",false)):return i
	return -1

func _select_building_occupant()->void:
	if not world.visible or paused or graphics_menu.visible or pause_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible):return
	var i:=_idle_building_occupant(_selected_structure)
	if i<0:return
	var workshop:=_field_workshop_occupant(_selected_structure)
	_on_miner_pressed(i,false)
	sim.message="Инженер выбран. Можно взять инструмент или улучшить пояс." if workshop else "Шахтёр выбран. ПКМ по свободному полу, чтобы освободить площадку."
	hud.render(sim)

func _finish_building_return(cell:Vector2i)->void:
	if sim.request_return_building(cell):
		world.announce_building_departure(cell,sim.elapsed_active_seconds())
		_selected_structure=Simulation.NONE
	_sync_structure_inspection();hud.render(sim)

func _sync_parking_inspection() -> void:
	if world.has_signal("parked_vehicle_pressed"):
		world.set("selected_parked_vehicle", _selected_parked if _known_parked(_selected_parked) else Vector2i(-1, -1))
	if mode == "dig" and _known_parked(_selected_parked):
		var rig: Dictionary = sim.parked_vehicles[_selected_parked]
		var hull:int=int(rig.get("chassis_integrity",100)) if sim.resource_priority.has("lava_truck_contact") and rig.kind=="small_truck" else int(rig.get("gauntlet_hull_integrity",100)) if sim.resource_priority.has("gauntlet_rock_chassis") and rig.kind=="small_digger" else -1
		var windup:int=int(rig.get("gauntlet_strike_ticks",0))
		var miner: Dictionary = sim.workers[_selected_miner] if _is_selectable_miner(_selected_miner) else {}
		var licensed: bool = miner.get("sailor",false) if rig.kind in Simulation.WATER_RETURNABLE else miner.get("pilot", false) if rig.kind == "tunnel_scout" else not (sim.strict_driver or rig.get("independent_driver",false) or rig.kind in ["hover_scout", "loader_dozer"]) or miner.get("driver", false)
		var vacant: bool = miner.get("state", "") == "idle" and miner.get("cargo", "").is_empty() and miner.get("cargo_units", []).is_empty()
		if sim.has_independent_driver_request(_selected_parked) and rig.get("driver_requested",false):
			hud.set_parking_inspection("cancel_board",rig.kind,true,false,hull,windup)
		elif sim.has_independent_driver_request(_selected_parked) and miner.is_empty():
			var boarding:bool=sim.workers.any(func(w):return w.state=="boarding_parked" and w.target==_selected_parked)
			hud.set_parking_inspection("auto_board",rig.kind,true,boarding,hull,windup)
		else:
			hud.set_parking_inspection("board", rig.kind, licensed and vacant and sim._rider_board_powered(rig), miner.get("state", "") == "boarding_parked",hull,windup)
	elif mode == "dig" and _can_inspect_parkable(_selected_vehicle):
		var driver: Dictionary = sim.workers[_selected_vehicle]
		var dry: bool = sim.cells.get(driver.cell, "") in ["floor", "rubble"] and not sim.structures.has(driver.cell) and not sim._is_pad_approach(driver.cell) and not sim._is_dock_approach(driver.cell)
		var free: bool = driver.state == "idle" and driver.cargo.is_empty() and driver.cargo_units.is_empty() and not driver.get("recovery_rig", false)
		var hull:int=int(driver.get("chassis_integrity",100)) if sim.resource_priority.has("lava_truck_contact") and driver.vehicle=="small_truck" else int(driver.get("gauntlet_hull_integrity",100)) if sim.resource_priority.has("gauntlet_rock_chassis") and driver.vehicle=="small_digger" else -1
		hud.set_parking_inspection("exit", driver.vehicle, dry and free,false,hull,int(driver.get("gauntlet_strike_ticks",0)))
	else:
		hud.set_parking_inspection("", "", false)


func _miner_task_hint(miner: Dictionary) -> String:
	var index:=_selected_miner
	if index<0 or index>=sim.workers.size() or not is_same(sim.workers[index],miner):index=sim.workers.find_custom(func(w):return is_same(w,miner))
	return WorkerActivity.describe(sim,miner,index)

const M02_RESERVE_MESSAGE := "G → запас. Резервная галерея открыта."

const POWER_CHAIN_FIVE := ["1/5", "2/5", "3/5", "4/5", "5/5"]
const POWER_CHAIN_SIX := ["1/6", "2/6", "3/6", "4/6", "5/6"]

func _path_to_power_hint(steps: Array = POWER_CHAIN_FIVE) -> String:
	if sim.finished:
		return "Электростанция подключена."
	# Brief event override, not a mandatory task: the next normal action
	# replaces the message and restores the actual construction step.
	if current_id == "m02" and sim.message == M02_RESERVE_MESSAGE and sim.revealed.has(Campaign.PATH_TO_POWER_RESERVE) and sim.piles.has(Campaign.PATH_TO_POWER_RESERVE):
		return "G → запас в восточной галерее. Затем продолжайте стройку."
	var pad: Dictionary = {}
	for building in sim.structures.values():
		if building.kind == "teleport_pad" and int(building.get("level", 1)) >= int(pad.get("level",0)):
			pad = building
	var station_site:=Simulation.NONE
	var pad_site:=Simulation.NONE
	for cell in sim.construction_sites:
		var site:Dictionary=sim.construction_sites[cell]
		if site.kind=="power_station" and station_site==Simulation.NONE:station_site=cell
		elif site.kind=="teleport_pad" and pad_site==Simulation.NONE:pad_site=cell
	if station_site!=Simulation.NONE:
		return _supply_progress_hint(station_site,steps[4] + " · Электростанция")
	if sim.structures[sim.base].level < 2:
		if sim.ore < 5 and sim.studs == 0:
			return _path_to_power_shortage(steps[0], "ore", 5)
		return steps[0] + " · Нажмите 7 → щёлкните по складу · %s." % ("1 блок" if sim.studs > 0 else "5 руды")
	if not sim.roads.values().has(true):
		if sim.construction_sites.values().any(func(site): return site.kind == "road"):
			return steps[1] + " · Шахтёры укладывают путь."
		if sim.ore < 2:
			return _path_to_power_shortage(steps[1], "ore", 2)
		return steps[1] + " · 2 → клетка у склада: энергопуть · 2 руды."
	if pad.is_empty():
		if pad_site!=Simulation.NONE:
			return _supply_progress_hint(pad_site,steps[2] + " · Телеплощадка")
		if sim.ore < 8:
			return _path_to_power_shortage(steps[2], "ore", 8)
		return steps[2] + " · 4 → свободная клетка у пути: телеплощадка · 8 руды."
	if int(pad.get("level", 1)) < 2:
		if sim.ore < 5 and sim.studs == 0:
			return _path_to_power_shortage(steps[3], "ore", 5)
		return steps[3] + " · 7 → щёлкните по телеплощадке · %s." % ("1 блок" if sim.studs > 0 else "5 руды")
	if sim.crystals < 2:
		return _path_to_power_shortage(steps[4], "crystal", 2)
	if sim.ore < 12:
		return _path_to_power_shortage(steps[4], "ore", 12)
	return steps[4] + " · 3 → клетка у сети: электростанция. Мало места? Продлите путь."

# Reservations are not deliveries. Pausing dispatch still lets existing carriers finish.
func _supply_progress_hint(cell:Vector2i,title:String)->String:
	var site:Dictionary=sim.construction_sites[cell]
	var fences:=int(site.get("barriers_placed",Simulation.CONSTRUCTION_BARRIER_COUNT))
	var en_route:=0
	for worker in sim.workers:
		if worker.supply_site==cell and worker.state=="supply_deliver" and not worker.cargo.is_empty():en_route+=1
	if site.get("surface_patch",false):return "Ремонт эрозии: работа лопатой" if site.delivered==2 else ("Ремонт почвы: руда %d/2 · в пути %d"%[site.delivered,en_route])
	if site.get("portable_fence",false):return "Готовая секция: в пути" if en_route else "Готовая секция: ожидает доставки"
	if fences<Simulation.CONSTRUCTION_BARRIER_COUNT:
		if not sim.site_barrier_priority_enabled():
			return "Ограды %d/%d · %s" % [fences,Simulation.CONSTRUCTION_BARRIER_COUNT,"В пути: %d. Затем пауза." % en_route if en_route else "Пауза. Включите «Ограды»."]
		return "%s: ограды %d/%d%s" % [title,fences,Simulation.CONSTRUCTION_BARRIER_COUNT," · в пути %d" % en_route if en_route else ""]
	return "%s: груз %d/%d%s" % [title,int(site.delivered),int(site.total)," · в пути %d" % en_route if en_route else ""]

func _path_to_power_shortage(stage: String, kind: String, units: int, show_balance := false, missing_pad := false) -> String:
	var needs := ("Нужно %d руды" if kind=="ore" else "Нужны %d кристалла") % units
	var available := int(sim.ore if kind=="ore" else sim.crystals)
	if show_balance and kind=="ore":
		needs = "На складе %d/%d руды" % [available,units]
	var known:Dictionary=sim.revealed if sim.fog_enabled else sim.cells
	var incoming := 0
	var claimed := 0
	for worker in sim.workers:
		if worker.state=="collecting" and worker.pile_kind==kind:
			claimed+=1
		if worker.state!="hauling": continue
		var carried:Array=worker.get("cargo_units",[])
		incoming+=carried.count(kind) if not carried.is_empty() else int(worker.cargo==kind)
	if incoming>0 and available+incoming>=units:
		return "%s · Груз в пути: %d. Дождитесь сдачи на склад." % [stage,incoming]
	if claimed>0 and available+incoming+claimed>=units:
		return "%s · Шахтёры уже забирают груз для склада." % stage
	for cell in sim.piles:
		if not known.has(cell) or int(sim.piles[cell].get(kind,0))<=0: continue
		var location := "в восточной галерее" if current_id=="m02" and cell==Campaign.PATH_TO_POWER_RESERVE else "у склада" if current_id=="m02" and cell==Vector2i(4,3) else "на разведанном полу"
		return "%s · G → запас %s. %s." % [stage,location,needs]
	for cell in known:
		if sim.cells.get(cell)!=kind: continue
		for d in GRID_EDGES:
			if known.has(cell+d) and sim.cells.get(cell+d) in ["floor","rubble","base"]:
				return "%s · Бур → %s. %s." % [stage,"рудная жила" if kind=="ore" else "зелёная жила",needs]
	if current_id=="m02" and _matches_current_layout():
		var gate := Campaign.PATH_TO_POWER_GATE
		if sim.revealed.has(gate) and sim.cells.get(gate, "") in DIGGABLE_WALLS:
			for worker in sim.workers:
				if worker.target == gate and worker.state == "digging" and worker.path.is_empty() and float(worker.progress) > 0.0:
					return "%s · %s. Бурение восточного прохода: %d%%." % [stage, needs, clampi(floori(float(worker.progress) * 100.0), 0, 99)]
			if sim.queued.has(gate):
				return "%s · %s. Отмеченная стена на востоке в очереди." % [stage, needs]
			return "%s · %s. Бурите отмеченную стену на востоке." % [stage, needs]
		
	# Only when the visible face, piles and incoming loads are exhausted. Never
	# advertise a free refund on a connection that still powers a building.
	if current_id=="t03" and show_balance and kind=="ore":
		if incoming>0 or claimed>0:
			return "%s · %s. Дождитесь сдачи оставшегося груза." % [stage,needs]
		if missing_pad:
			if sim.roads.has(_selected_structure):
				if sim.preview_training_road_reclaim(_selected_structure):
					return "%s · %d/%d руды. Лишний путь: «Разобрать» (+2)." % [stage,available,units]
				return "%s · %d/%d руды. Этот путь нужен. Нет лишнего? Esc → заново." % [stage,available,units]
			return "%s · %d/%d руды. Проверьте лишний путь (1); иначе Esc → заново." % [stage,available,units]
		if sim.roads.has(_selected_structure):
			return "%s · %s. Нужный путь не снять: выберите станцию → «На корабль»." % [stage,needs] if not sim.preview_training_road_reclaim(_selected_structure) else "%s · %s. Лишний путь: «Разобрать» вернёт 2." % [stage,needs]
		if sim.structures.get(_selected_structure,{}).get("kind","")=="power_station":
			if _idle_building_occupant(_selected_structure)>=0:
				return "%s · Шахтёр на станции. «Выбрать шахтёра» → ПКМ на пол." % stage
			return "%s · %s. «На корабль»: материалы останутся у станции." % [stage,needs]
		return "%s · %s. Жила пуста. Выберите путь или станцию (1)." % [stage,needs]
	return ("%s · %s. Заберите добычу (G) или разберите лишний путь." if _uses_training_road_reclaim() else "%s · %s. Добудьте ресурс и доставьте его на склад.") % [stage, needs]

func _uses_training_road_reclaim() -> bool:
	# Both lessons start without prebuilt paths. The simulation rejects the last live connection.
	return current_id == "m02" or (current_id == "t03" and sim.require_building == Simulation.TRAINING_POWER_UPGRADE_GOAL)

func _offers_road_removal()->bool:
	return _uses_training_road_reclaim() or (current_id.begins_with("m") and Campaign.PLAYABLE.has(current_id) and (sim.allowed_modes.is_empty() or sim.allowed_modes.has("road")))

func _reclaim_selected_road() -> void:
	if not world.visible or graphics_menu.visible or pause_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or mode != "dig" or not _offers_road_removal():
		return
	var removed:bool=sim.reclaim_training_road(_selected_structure) if _uses_training_road_reclaim() else sim.remove_field_road(_selected_structure)
	if removed:
		_selected_structure = Vector2i(-1, -1)
		_play_effect(0)
		world.render(sim,0.)
	_sync_structure_inspection()
	hud.render(sim)

func _patch_selected_ground()->void:
	if not world.visible or paused or graphics_menu.visible or pause_menu.visible or mode!="dig":return
	sim.request_erosion_patch(_selected_structure)
	_sync_structure_inspection();hud.render(sim)

func _cancel_selected_site()->void:
	if not world.visible or paused and pause_menu.visible or graphics_menu.visible or mode!="dig":return
	if sim.cancel_construction(_selected_structure):
		_selected_structure=Simulation.NONE
		_sync_structure_inspection()
		hud.render(sim)

# Route previews are useful only while the worker’s course chooser is open.
# Starting a course always checks current power, occupation, worker and topology again.
func _selected_course_labels(index:int)->Dictionary:
	if mode!="dig":_course_preview_key.clear();return {}
	if not hud._course_open:
		_course_preview_key.clear()
		return sim.personal_course_options(index)
	var w:Dictionary=sim.workers[index]
	var epoch:=floori(float(sim.elapsed_ticks)/8.) if sim.elapsed_ticks>=0 else floori(float(Time.get_ticks_msec())/250.)
	var probe:=[index,w.cell,w.state,epoch]
	if probe!=_course_preview_key:
		_course_preview_key=probe
		_course_preview_labels={}
		var choices:Dictionary=sim.personal_course_options(index,true)
		for role in choices:_course_preview_labels[role]=choices[role].status
	return _course_preview_labels

# Finding an actual serving bay can require several path searches. Only the
# selected, otherwise eligible miner needs this preview. A live food order
# always rechecks the route; this small UI cache never authorizes gameplay.
func _group_meal_active()->bool:
	return (sim.food_enabled and mode=="dig" and world.view_mode=="top" and world.visible and world.crew_box_indices.size()>1
		and _selected_miner<0 and _selected_vehicle<0 and _selected_parked==Simulation.NONE and _selected_structure==Simulation.NONE
		and not paused and not menu.visible and not graphics_menu.visible and not pause_menu.visible and not _evacuation_dialog.visible
		and not _name_dialog.visible and not _quit_dialog.visible and not sim.failed and not sim.finished)

func _sync_group_meal()->void:
	if not _group_meal_active():
		_group_meal_key.clear();_group_meal_ready=0;_group_meal_explanation=""
		hud.set_group_food_inspection(0,0,"");return
	# Do not pathfind every rendered frame. Recheck on day-to-day service
	# changes or the same short refresh period used for individual meals.
	var epoch:=floori(float(sim.elapsed_ticks)/8.) if sim.elapsed_ticks>=0 else floori(float(Time.get_ticks_msec())/250.)
	var key:Array=[epoch,world.terrain_revision(),sim.revealed.size(),sim.structures.size(),sim.construction_sites.size(),sim.parked_vehicles.size()]
	var states:Array[String]=[]
	for p:Vector2i in sim.structures:
		var b:Dictionary=sim.structures[p]
		if b.kind=="support_station":key.append([p,b.powered,sim.support_service_facing(p)])
	for index:int in world.crew_box_indices:
		var state:String=sim.group_food_state(index);states.append(state)
		key.append([index,state,sim.workers[index].cell if index>=0 and index<sim.workers.size() else Simulation.NONE])
	if key!=_group_meal_key:
		_group_meal_key=key;_group_meal_ready=0
		var reasons:Dictionary={}
		for j in states.size():
			var state:String=states[j]
			if state=="ready":
				if sim.can_feed_worker(world.crew_box_indices[j]):_group_meal_ready+=1;continue
				state="no_route"
			if state=="walking":state="eating"
			reasons[state]=1+int(reasons.get(state,0))
		var parts:=PackedStringArray()
		const SKIP:={"no_station":"Нет станции","no_power":"Нет питания","no_route":"Нет пути","full":"Сыты","busy":"Заняты","eating":"Уже идут или едят","unavailable":"Недоступны"}
		for reason:String in SKIP:
			if reasons.has(reason):parts.append("%s: %d" % [SKIP[reason],reasons[reason]])
		_group_meal_explanation="; ".join(parts) if not parts.is_empty() else "Отправить выбранных шахтёров к запитанной станции."
	hud.set_group_food_inspection(world.crew_box_indices.size(),_group_meal_ready,_group_meal_explanation)

func _selected_food_service(index:int)->String:
	var state:String=sim.food_service_state(index)
	if state!="ready":
		_food_preview_key.clear()
		return state
	var epoch:=floori(float(sim.elapsed_ticks)/8.) if sim.elapsed_ticks>=0 else floori(float(Time.get_ticks_msec())/250.)
	var probe:=[index,sim.workers[index].cell,world.terrain_revision(),sim.revealed.size(),sim.structures.size(),sim.construction_sites.size(),sim.parked_vehicles.size(),epoch]
	if probe!=_food_preview_key:
		_food_preview_key=probe
		_food_preview_state="ready" if sim.can_feed_worker(index) else "no_route"
	return _food_preview_state

func _close_terrain_card()->void:
	if _terrain_card_cell==Simulation.NONE:return
	_terrain_card_cell=Simulation.NONE;_terrain_card_kind=""
	world.set_terrain_selection(Simulation.NONE)
	hud.set_terrain_card({})

func _sync_terrain_card()->void:
	if _terrain_card_cell==Simulation.NONE:return
	if mode!="dig" or world.view_mode!="top" or not graphics.snapshot().context_terrain_card or sim.finished or sim.failed or (sim.fog_enabled and not sim.revealed.has(_terrain_card_cell)) or sim.cells.get(_terrain_card_cell,"")!=_terrain_card_kind:
		_close_terrain_card();return
	var info:Dictionary=sim.terrain_card(_terrain_card_cell)
	if info.is_empty():
		_close_terrain_card();return
	world.set_terrain_selection(_terrain_card_cell)
	hud.set_terrain_card(info)

func _terrain_card_action(id:String)->void:
	if id=="close":
		_close_terrain_card();return
	if _terrain_card_cell==Simulation.NONE or not world.visible or not hud.visible or menu.visible or pause_menu.visible or graphics_menu.visible or _evacuation_dialog.visible or _name_dialog.visible or _quit_dialog.visible:return
	_sync_terrain_card()
	if _terrain_card_cell==Simulation.NONE:return
	if sim.terrain_card_action(_terrain_card_cell,id):_play_effect(0)
	_sync_structure_inspection();hud.render(sim)

func _sync_structure_inspection() -> void:
	world.mobile_mining_index = _selected_vehicle if mode == "crusher_beam" and _is_selectable_crusher(_selected_vehicle) else -1
	if _follow_held_key != KEY_NONE and _follow_selection_index() != _follow_held_owner:
		_cancel_follow_hold()
	hud.begin_inspection_update()
	var stack:=_visible_land_stack()
	hud.set_stack_position(stack.find(_selected_vehicle)+1,stack.size())
	var crew_stack:=_visible_crew_stack()
	hud.set_crew_stack(crew_stack.find(_selected_miner)+1,crew_stack.size())
	_collect_structure_inspection()
	var site:Dictionary=sim.construction_sites.get(_selected_structure,{})
	if mode=="dig" and not site.is_empty() and not sim.finished and not sim.failed and (not sim.fog_enabled or sim.revealed.has(_selected_structure)):
		var remain:Vector3i=sim.site_remaining_materials(_selected_structure)
		hud.set_site_inspection("Монтаж склада · 1 шахтёр, без материалов" if site.has("field_store_front") else _supply_progress_hint(_selected_structure,"") if (site.get("portable_fence",false) or site.get("surface_patch",false)) else "Руда %d · блоки %d · ЭК %d"%[remain.x,remain.y,remain.z],site.get("surface_patch",false))
	else:hud.set_site_inspection("")
	hud.end_inspection_update()
	_sync_terrain_card()


const TRANSPORT_POST_HINT:="Все на посту. Отмените тревогу или пошлите шахтёра."

# Only name the vehicle actually travelling to the surveyed goal. A nearby
# parked hull or bystander is not the assigned expedition.
func _recovery_rig_caption(w:Dictionary)->String:
	return str({"small_digger":"Small Digger","small_truck":"Самосвал"}.get(w.get("vehicle",""),""))

func _recovery_objective_hint() -> String:
	if current_id=="m20":
		if sim.recovered_hq:return "Экспедиция добралась до штаба."
		if not sim.revealed.has(sim.hq_cell):return "Найдите штаб до исчерпания воздуха."
		for w in sim.workers:
			if w.state=="recovering" and not w.path.is_empty() and w.path.back()==sim.hq_cell:
				var vehicle:=_recovery_rig_caption(w)
				return vehicle+" едет к штабу." if not vehicle.is_empty() else "Шахтёр идёт к штабу."
		return "Штаб обнаружен. Доберитесь до него."
	if current_id == "m10":
		var stock := "%d/%d крист." % [sim.crystals, sim.goal]
		if sim.finished:
			return "Склад найден. Кристаллы собраны."
		if sim.recovered_hq:
			return "Накопите кристаллы · " + stock
		return ("Дойдите до склада · " if sim.revealed.has(sim.hq_cell) else "Найдите склад · ") + stock
	if current_id == "m09":
		if sim.recovered_vehicle:
			var arrived:Array=sim.workers.filter(func(w):return w.state!="evacuated" and w.cell==sim.recover_cell)
			if arrived.size()==1:
				var vehicle:=_recovery_rig_caption(arrived[0])
				if not vehicle.is_empty():return vehicle+" прибыл к транспорту."
			return "Шахтёры дошли до транспорта."
		if sim.ice_empty_reserve_stops_air() and not sim.revealed.has(sim.recover_cell):
			return "Склад пуст. Доставьте ЭК для воздуха."
		if not sim.revealed.has(sim.recover_cell):return "Найдите транспорт."
		for w in sim.workers:
			if (w.state=="recovering" or (w.state=="direct_move" and sim.resource_priority.get("transport_guard_post",false))) and not w.path.is_empty() and w.path.back()==sim.recover_cell:
				var vehicle:=_recovery_rig_caption(w)
				return vehicle+" едет к транспорту." if not vehicle.is_empty() else "Шахтёр идёт к транспорту."
		return TRANSPORT_POST_HINT if sim.transport_guard_wait() else "Транспорт обнаружен. Дождитесь шахтёра."
	if sim.recovered_vehicle:
		return "Экскаватор вернулся на базу."
	if sim.workers.any(func(w): return w.state == "recovery_return"):
		return "Экскаватор возвращается на базу."
	if sim.revealed.has(sim.recover_cell):
		if sim.strict_driver and not sim.workers.any(func(w): return w.get("driver", false)):
			if sim.workers.any(func(w): return w.state == "training_driver"):
				return "Дождитесь, пока водитель закончит обучение."
			if not sim.structures.values().any(func(b): return b.kind == "support_station" and b.powered):
				if sim.structures.values().any(func(b): return b.kind == "support_station"):
					return "Выберите станцию воздуха и включите её."
				if sim.construction_sites.values().any(func(site): return site.kind == "support_station"):
					return "Дождитесь, пока шахтёры построят станцию воздуха."
				if sim.ore < Simulation.BUILD_ORE or sim.crystals < Simulation.BUILD_CRYSTALS:
					return "Отметьте материалы у склада для сбора (G)."
				return "Постройте станцию воздуха рядом со складом (5)."
			return "Выберите станцию воздуха и обучите водителя."
		if current_id=="m06" and sim.strict_driver:
			if sim.workers.any(func(w):return w.state=="recovering" and w.get("driver",false) and not w.path.is_empty() and w.path.back()==sim.recover_cell):
				return "Водитель идёт за экскаватором."
			return "Свободный водитель сам заберёт экскаватор."
		return "Дойдите до экскаватора."
	if sim.strict_explosives_training and not sim.workers.any(func(w): return w.get("explosives_expert", false)):
		if int(sim.structures.get(sim.base,{}).get("level",0)) < 2:
			if sim.ore >= 5:
				return "Улучшите склад (7). Нужно 5 руды."
			return "Дождитесь доставки руды к складу. Нужно 5 руды." if sim.auto_collect else "Отметьте руду у склада для сбора (G)."
		if sim.workers.any(func(w): return w.state == "training_explosives"):
			return "Дождитесь, пока подрывник закончит обучение."
		return "Выберите склад и обучите подрывника."
	if current_id=="m06" and sim.strict_explosives_training:
		# Use only surveyed rock. Old saves and unopened rooms reveal no target.
		var known:=0;var ordered:=[]
		for p in sim.revealed:
			if sim.cells.get(p)!="hard_rock":continue
			known+=1
			if sim.blast_cells.has(p):ordered.append(p)
		if known==0:return "1: пробурите обычную стену у склада."
		if not ordered.is_empty():
			# Report a real current order, not the first surveyed untouched face.
			for phase in ["carry_quarry_kit","collect_quarry_kit"]:
				for w in sim.workers:
					if w.target in ordered and w.state==phase:
						return "Заряд назначен. Специалист несёт комплект к стене." if phase=="carry_quarry_kit" else "Заряд назначен. Специалист идёт за комплектом на склад."
			return "Заряд назначен. Дождитесь подрывника."
		return "9: выберите любую из трёх разведанных стен." if known==3 and sim.resource_priority.has("three_quarry_faces") else "9: укажите разведанную твёрдую стену."
	return "Откройте проход к экскаватору."


func _water_stock_objective_hint() -> String:
	var stock := "На складе: %d/%d крист." % [sim.crystals, sim.goal]
	if sim.finished or sim.failed:
		return stock
	if current_id=="m12" and sim.oxygen_economy and sim.rescued>0:
		return stock+" · Найдено шахтёров: %d"%sim.rescued
	if sim.rescued > 0 or sim.water_rescued > 0:
		return stock + " · Доп. спасение выполнено"
	var visible_rescue: bool = sim.stranded.any(func(cell): return not sim.fog_enabled or sim.revealed.has(cell))
	# A ferry passenger leaves the stranded list before being brought ashore.
	if visible_rescue or sim.workers.any(func(w): return w.get("ferry_passenger", false)):
		return stock + " · Спасение необязательно"
	return stock + " · Расходы уменьшают запас"

func _belt_practice_hint() -> String:
	var worker: Dictionary = sim.workers[0]
	if worker.state == "upgrading_belt":
		return "Дождитесь, пока шахтёр закончит тренировку на складе."
	if worker.get("belt_level", 0) == 0:
		return "Выберите шахтёра и нажмите «Улучшить пояс»."
	if not worker.get("tools", []).has("hammer"):
		return "После тренировки заберите молоток со склада."
	return "Откройте проход и доставьте кристалл на склад."

func _laser_practice_hint() -> String:
	var seam := Campaign.LASER_PRACTICE_SEAM
	if sim.revealed.has(seam) and sim.cells.get(seam, "") == "floor":
		return "Доставьте добытый кристалл на склад."
	var station := Campaign.LASER_PRACTICE_STATION
	if not sim.structures.get(station, {}).get("powered", false):
		return "Включите питание горного лазера."
	if _selected_structure != station or not _stationary_mining_aim:
		return "Выберите лазер и нажмите «Резать породу»."
	return "Наведите лазер на открывшуюся жилу." if sim.revealed.has(seam) else "Наведите лазер на твёрдую стену справа."


func _crusher_practice_hint() -> String:
	var crusher: int = sim.workers.find_custom(func(w): return w.vehicle == "chrome_crusher")
	if crusher < 0:
		if sim.structures.get(Campaign.CRUSHER_PRACTICE_PAD, {}).get("level",0) < 2:
			return "Улучшите запитанный супертелепорт до II уровня."
		if sim.workers.any(func(w): return w.get("boarding_vehicle", "") == "chrome_crusher"):
			return "Водитель идёт на супертелепорт за машиной."
		if not sim.workers.any(func(w): return w.get("driver", false)):
			return "Обучите водителя на запитанной станции воздуха."
		return "Выберите Chrome Crusher в меню техники и щёлкните по супертелепорту II."
	if sim.cells.get(Campaign.CRUSHER_PRACTICE_DRILL_FACE) == "hard_rock":
		return "Отметьте первую твёрдую стену обычным буром. Кристалл не расходуется."
	if sim.cells.get(Campaign.CRUSHER_PRACTICE_BEAM_FACE) == "hard_rock":
		return "Подведите Chrome Crusher по прямой к стене. Выберите «Разрезать породу»."
	return "Пробурите жилу и доставьте кристалл на склад."

func _power_reserve_practice_hint() -> String:
	if sim.finished:
		return "Сеть работает: на складе есть кристалл."
	var plant: Dictionary = {}
	for structure: Dictionary in sim.structures.values():
		if structure.kind == "power_station":
			plant = structure
			break
	if plant.is_empty():
		if sim.construction_sites.values().any(func(site): return site.kind == "power_station"):
			return "Шахтёры несут 12 руды и 2 кристалла на стройку."
		return "Поставьте электростанцию (3) у энергопути."
	if sim.crystals == 0:
		if sim.workers.any(func(worker): return worker.state == "hauling" and (worker.get("cargo","") == "crystal" or worker.get("cargo_units",{}).has("crystal"))):
			return "Кристалл в пути. Сеть включится после сдачи на склад."
		if sim.auto_collect:
			return "Станция без питания. Дождитесь сдачи кристалла."
		return "Станция без питания. Отметьте свободный кристалл (G)."
	return "На складе есть кристалл. Проверьте подключение станции."


# The vehicle lesson's marker follows the instruction, not a destination
# that the trainee cannot yet use. Only the authored lesson supplies this state.
func _transport_lesson_target(lesson:Dictionary) -> Vector2i:
	if lesson.is_empty() or sim.finished or sim.truck_delivered<sim.truck_delivery_goal:return Simulation.NONE
	if not lesson.water:
		if sim.workers.any(func(w):return w.vehicle=="rapid_rider"):return Simulation.LESSON_WATER_TARGET
		for worker in sim.workers:
			if worker.has("rapid_berth"):return worker.rapid_berth
		return sim.get_training_rider_dock()
	if not lesson.flight:
		if sim.workers.any(func(w):return w.vehicle=="tunnel_scout"):return Simulation.LESSON_FLIGHT_TARGET
		if sim.workers.any(func(w):return w.get("pilot",false)):
			for at in sim.parked_vehicles:
				if sim.parked_vehicles[at].get("kind","")=="tunnel_scout":return at
		for at in sim.structures:
			if sim.structures[at].kind=="teleport_pad" and sim.structures[at].powered:return at
	return Simulation.NONE

func _tunnel_lesson_status() -> String:
	var face:=Vector2i(4,2)
	var resource:=Vector2i(5,2)
	if sim.finished:return "Кристалл доставлен: 1/1."
	if not sim.workers.any(func(w):return w.get("explosives_expert",false)):
		world.lesson_display_cell=sim.base
		if sim.structures.get(sim.base,{}).get("level",1)<2:return "Улучшите склад до II уровня (7)."
		if sim.workers.any(func(w):return w.state=="training_explosives"):return "Шахтёр проходит обучение на складе."
		return "Выберите склад (1) и обучите специалиста."
	if sim.cells.get(face)=="hard_rock":
		world.lesson_display_cell=face
		return "Специалист открывает проход." if sim.blast_cells.has(face) else "Специалист готов. Укажите стену под стрелкой (9)."
	if sim.cells.get(resource)=="crystal":
		world.lesson_display_cell=resource
		return "Проход открыт. Отметьте кристалл (1)."
	return "Дождитесь доставки кристалла на склад."

func _truck_lesson_hint() -> String:
	var progress := "%d/%d" % [mini(sim.truck_delivered, sim.truck_delivery_goal), sim.truck_delivery_goal]
	var lesson:Dictionary=sim.vehicle_lesson()
	if not lesson.is_empty():
		if sim.finished:return "Урок завершён: самосвал, катер, Tunnel Scout."
		if sim.truck_delivered>=sim.truck_delivery_goal:
			if not lesson.water:
				if sim.workers.any(func(w):return w.vehicle=="rapid_rider"):return "2/2 · Катер: ПКМ по воде у дальнего берега."
				if sim.workers.any(func(w):return w.has("rapid_berth")):return "2/2 · Вернитесь в катер и доплывите до метки."
				if sim.workers.any(func(w):return w.state=="launching"):return "2/2 · Моряк идёт к катеру."
				if sim.workers.any(func(w):return w.get("sailor",false)):return "2/2 · Закажите Rapid Rider в южных доках."
				return "2/2 · Выберите южные доки, обучите моряка."
			if not lesson.flight:
				if sim.workers.any(func(w):return w.vehicle=="tunnel_scout"):return "Катер ✓ · Перелетите лаву на сухой восточный берег."
				if sim.workers.any(func(w):return w.get("pilot",false)):return "Катер ✓ · Выберите пилота и учебный Tunnel Scout."
				return "Катер ✓ · Обучите пилота на телеплощадке."
	if sim.finished:
		return "Самосвал доставил ресурсы: " + progress + "."
	if sim.workers.any(func(worker): return worker.vehicle == "small_truck"):
		if sim.workers.any(func(worker): return worker.vehicle == "small_truck" and worker.state in ["collecting","hauling"]):
			return "Самосвал в рейсе. Доставлено: " + progress + "."
		if not sim.piles.is_empty():
			return "Дождитесь самосвала. Доставлено: " + progress + "." if sim.auto_collect else "Отметьте груз (G) или включите автосбор."
		return "Пробурите стену с рудой или кристаллом."
	if sim.workers.any(func(worker): return worker.get("boarding_vehicle","") == "small_truck"):
		return "Водитель идёт за самосвалом на телеплощадку."
	if not sim._has_powered_building("power_station"):
		return "Цель: 2 ресурса. Поставьте электростанцию (3) у склада."
	if not sim._has_powered_building("support_station"):
		if sim.structures.values().any(func(b): return b.kind == "support_station"):
			return "Подключите станцию воздуха к сети и включите её."
		return "Поставьте станцию воздуха рядом с сетью (5)."
	if not sim._has_powered_building("teleport_pad"):
		if sim.structures.values().any(func(b): return b.kind == "teleport_pad"):
			return "Подключите телеплощадку к сети и включите её."
		return "Поставьте телеплощадку рядом с сетью (4)."
	if sim.workers.any(func(worker): return worker.state == "training_driver"):
		return "Дождитесь, пока водитель закончит обучение."
	if not sim.workers.any(func(worker): return worker.get("driver",false)):
		return "Выберите станцию воздуха и нажмите «Обучить»."
	return "Закажите самосвал (T → телеплощадка)."


func _drill_relay_hint() -> String:
	if sim.finished:
		return "Эстафета завершена. Кристалл на складе."
	if sim.workers.is_empty():
		return "Найдите водителя."
	var pilot: Dictionary = sim.workers[0]
	var classic:bool=sim.classic_drill_relay()
	var faces:Array=Campaign.DrillRelay.CLASSIC_FACES if classic else Campaign.DRILL_RELAY_FACES
	if classic and sim.cells.get(Campaign.DrillRelay.CLASSIC_HAND_FACE)=="dirt":
		if current_id=="t07" and sim.queued.has(Campaign.DrillRelay.CLASSIC_HAND_FACE):
			if pilot.target==Campaign.DrillRelay.CLASSIC_HAND_FACE and pilot.state=="digging" and pilot.path.is_empty() and pilot.progress>0.:
				return "1/4 · Шахтёр бурит вручную."
			return "1/4 · Бурение назначено."
		return "1/4 · Отметьте грунтовую стену (1). Шахтёр пробурит её вручную."
	var rigs := ["small_digger","granite_grinder","chrome_crusher"]
	var names := ["Small Digger","Granite Grinder","Chrome Crusher"]
	for stage in faces.size():
		var face: Vector2i = faces[stage]
		if sim.cells.get(face,"") != "dirt":
			continue
		var name: String = names[stage]
		if pilot.vehicle == rigs[stage]:
			if current_id=="t07" and classic and sim.queued.has(face):
				var active:bool=pilot.target==face and pilot.state=="digging" and pilot.path.is_empty() and pilot.progress>0.
				return "%d/4 · %s: %s" % [stage+2,name,"идёт бурение." if active else "бурение назначено."]
			return "%d/%d · %s: отметьте рыхлый грунт (1)." % [stage+(2 if classic else 1),4 if classic else 3,name]
		if not pilot.vehicle.is_empty():
			return "Выберите текущую машину, нажмите «Выйти», затем пересядьте в %s." % name
		if pilot.state == "boarding_parked":
			return "Водитель идёт к %s." % name
		return "Выберите водителя, затем %s и нажмите «Сесть»." % name
	if pilot.vehicle == "chrome_crusher":
		var bay: Vector2i = Campaign.DrillRelay.CLASSIC_EXIT if classic else Campaign.DRILL_RELAY_EXIT
		if pilot.cell == bay and pilot.state == "idle":
			return "Выберите Chrome Crusher и нажмите «Выйти»."
		world.lesson_display_cell = bay
		return "Правой кнопкой подведите Chrome Crusher к золотой метке."
	if pilot.state == "hauling":
		return "Шахтёр несёт кристалл на склад."
	return "Отметьте свободный кристалл для доставки на склад (G)."


# Only already-surveyed M18 infrastructure can suggest a repair. Old layouts
# without the surviving Support Station keep the ordinary stock objective.
func _oresome_repair_stage() -> String:
	var gap := Vector2i(2,8)
	var station := Vector2i(1,6)
	if sim.finished or sim.failed or not sim.stored_crystal_goal or not sim.revealed.has(gap) or not sim.revealed.has(station):
		return ""
	var support: Dictionary = sim.structures.get(station,{})
	if support.get("kind","") != "support_station" or support.get("powered",false):
		return ""
	if sim.cells.get(gap) == "rubble":return "rubble"
	if sim.cells.get(gap) == "floor" and not sim.roads.has(gap):return "road"
	return ""

func _oresome_field_hint() -> String:
	var stock := ("%s %d/%d." % ["Запас штаба" if sim.resource_priority.get("field_crystal_intake",false) else "Склад",sim.crystals,sim.goal])
	match _oresome_repair_stage():
		"rubble":return stock + " Расчистите завал у склада (1)."
		"road":return stock + " Проложите энергопуть на расчищенной клетке (2)."
	return stock

func _air_repair_stage() -> String:
	var gap:=Vector2i(2,8)
	var support:=Vector2i(1,8)
	if not sim.oxygen_economy or sim.finished or sim.failed or sim.oxygen_rate()>=0.:return ""
	if not sim.revealed.has(gap) or not sim.revealed.has(support):return ""
	var station:Dictionary=sim.structures.get(support,{})
	if station.get("kind","")!="support_station":return ""
	if sim.cells.get(gap)=="rubble":return "rubble"
	if sim.cells.get(gap)=="floor" and not sim.roads.has(gap):return "road"
	return "" if station.get("powered",false) else "power"

func _air_raiders_hint() -> String:
	match _air_repair_stage():
		"rubble":return "Воздух убывает. Расчистите завал у склада (1)."
		"road":return "Воздух убывает. Проложите путь на расчищенной клетке (2)."
		"power":return "Воздух убывает. Проверьте питание станции воздуха."
	return ("%s %d/%d крист." % ["Запас штаба" if sim.resource_priority.get("field_crystal_intake",false) else "На складе",sim.crystals,sim.goal])

func _lava_escape_hint() -> String:
	if sim.finished:
		return "На складе %d/%d крист." % [sim.crystals, sim.goal]
	# The original five keep their worker slots, including after a checkpoint.
	# Count actual positions, not the destinations of orders still in flight.
	var east := 0
	var west := 0
	for i in mini(5, sim.workers.size()):
		var worker: Dictionary = sim.workers[i]
		if worker.state == "evacuated":
			continue
		var cell: Vector2i = worker.cell
		# Column 5 is the first open ground east of the fallback wall.
		if cell.x >= 5 and sim.cells.get(cell) in ["floor", "rubble", "base"]:
			east += 1
		else:
			west += 1
	if west > 0:
		var count := "%d/%d на востоке · " % [east,east+west]
		if sim.cells.get(Vector2i(2, 10)) != "lava":
			return count + "ЛКМ: рамка. ПКМ: на восток."
		var fallback := Vector2i(4, 12)
		if sim.revealed.has(fallback):
			if sim.cells.get(fallback) in ["floor", "rubble"]:
				return count + "Проход пробит. Ведите отставших через него."
			return count + "Лава отрезала выход. Бурите рыхлую стену справа."
		return count + "Лава отрезала выход. Ищите обход."
	if not sim.revealed.has(sim.base):
		return "Команда миновала лаву. Найдите склад."
	return "На складе %d/%d крист. · Пополняйте запас." % [sim.crystals, sim.goal]


func _ice_spy_hint() -> String:
	var stock := "Запас %d/%d крист." % [sim.crystals, sim.goal]
	if sim.finished:
		return stock
	var landing: Vector2i = sim._landslide_cell
	if sim.revealed.has(landing) and sim.cells.get(landing) == "rubble":
		if sim.queued.has(landing):
			return "Расчистка завала назначена · " + stock
		return stock + " · Завал замедляет проход (1)."
	var source: Vector2i = sim._landslide_source
	var risk: Dictionary = sim.collapse_sources.get(source, {})
	if sim.revealed.has(source) and not sim.reinforced_walls.has(source) \
			and not sim.cells.get(source, "") in ["floor", "rubble"] \
			and int(risk.get("bursts", 0)) > 0:
		return "Укрепите осыпающуюся стену (H) · " + stock
	return "Следите за воздухом · " + stock


# Only the two base training desks use these contextual steps. Other tasks,
# including optional practices, keep their own instructions.
func _training_power_hint(defence: bool) -> String:
	if sim.finished:
		return "Монстр ушёл. База в безопасности." if defence else "Станция воздуха работает. Цепочка готова."
	if sim.failed:
		return sim.message
	if not sim.roads.values().has(true):
		if not sim.roads.is_empty():return "Соедините энергопуть со складом."
		if sim.construction_sites.values().any(func(s):return s.kind=="road"):return "1/3 · Материалы везут на энергопуть."
		return "1/3 · Энергопуть (2) рядом со складом."
	if not sim._has_powered_building("power_station"):
		if sim.structures.values().any(func(b):return b.kind=="power_station"):return "2/3 · Подключите электростанцию к сети."
		if sim.construction_sites.values().any(func(s):return s.kind=="power_station"):return "2/3 · Строится электростанция. Дождитесь сдачи."
		return "2/3 · Электростанция (3) рядом с сетью."
	var target := "energy_fence" if defence else "support_station"
	if sim._has_powered_building(target):
		if defence and sim.monsters.any(func(m):return m.state=="retreating"):
			return "Монстр отступает. Дождитесь его ухода."
		return "Ограда под током. Дождитесь монстра." if defence else "Станция воздуха работает."
	if sim.structures.values().any(func(b):return b.kind==target):
		return "Подключите ограду к сети." if defence else "Подключите станцию воздуха к сети."
	if sim.construction_sites.values().any(func(s):return s.kind==target):
		return "3/3 · Материалы везут на стройку."
	return "3/3 · Ограда (F) рядом с энергопутём." if defence else "3/3 · Станция воздуха (5) рядом с сетью."


func _first_movement_lesson_hint() -> String:
	if sim.finished:return "Шахтёр прибыл. Кристалл на складе."
	if sim.workers.is_empty():return ""
	var w:Dictionary=sim.workers[0]
	if not sim.move_goal_reached:
		if w.state=="direct_move" and w.target==sim.move_goal_cell:return "Шахтёр идёт к метке. Дождитесь прибытия."
		return "ПКМ по золотой метке на полу." if _selected_miner==0 else "ЛКМ по шахтёру: выберите его."
	if w.state=="hauling" and w.cargo=="crystal":return "Шахтёр несёт кристалл на склад."
	if w.state=="collecting":return "Шахтёр идёт за добычей."
	if sim.piles.values().any(func(p):return int(p.get("crystal",0))>0):
		return "Кристалл на полу. Дождитесь автосбора." if sim.auto_collect else "G → щёлкните по кристаллу на полу."
	if sim.queued.has(Vector2i(4,1)) or (w.state=="digging" and sim.cells.get(w.target)=="crystal"):return "Бурение жилы назначено. Дождитесь добычи."
	return "Метка достигнута. 1 → зелёную жилу: добыть кристалл."

func _first_tools_lesson_hint() -> String:
	if sim.finished:return "Инструменты получены. Кристалл на складе."
	if sim.workers.is_empty():return ""
	var w:Dictionary=sim.workers[0]
	var kit:Array=w.get("tools",[])
	var labels:Dictionary={"drill":"Бур","shovel":"Лопата","hammer":"Молоток"}
	if w.state=="fetching_tool":
		return "Шахтёр идёт на склад: «%s»." % labels.get(w.get("tool_pending",""),"Инструмент")
	var gate:=Vector2i(4,2)
	if "drill" in kit and sim.revealed.has(gate) and sim.cells.get(gate)=="wall":
		world.lesson_display_cell=gate
		return "Нужный проход: бурение назначено." if sim.queued.has(gate) else "1 → стену под стрелкой: здесь нужный проход."
	if "shovel" in kit and not "hammer" in kit and sim.revealed.has(gate) and sim.cells.get(gate)=="rubble":
		world.lesson_display_cell=gate
		if sim.queued.has(gate):return "Расчистка идёт. Затем возьмите «Молоток»."
		return "Расчистка (1) по желанию. Молоток возьмите на складе."
	for tool in ["drill","shovel","hammer"]:
		if tool in kit:continue
		if w.state != "idle":
			return "После работы возьмите на складе «%s»." % labels[tool]
		return ("Нажмите «%s» в панели шахтёра." if _selected_miner==0 else "ЛКМ по шахтёру → «%s».") % labels[tool]
	if w.state=="hauling":return "Шахтёр несёт добычу на склад."
	if sim.piles.values().any(func(p):return int(p.get("crystal",0))>0):
		return "Дождитесь доставки кристалла." if sim.auto_collect else "G → отметьте кристалл для доставки."
	var seam:=Vector2i(5,2)
	if sim.revealed.has(seam) and sim.cells.get(seam)=="crystal":
		world.lesson_display_cell=seam
		if sim.queued.has(seam):return "Бурение жилы назначено. Затем доставьте кристалл."
		return "1 → жилу под стрелкой. Укрепление (H) необязательно." if sim.reinforced_walls.is_empty() else "1 → зелёную жилу под стрелкой."
	return "Дождитесь доставки кристалла на склад."

# Only after the generator is actually operating in the construction lesson.
# A replacement pad need not be upgraded once the power station already exists.
func _t03_pad_recovery_hint() -> String:
	var any_pad := false
	for cell in sim.structures:
		var b: Dictionary = sim.structures[cell]
		if b.kind!="teleport_pad":continue
		any_pad=true
		if sim._connected.has(cell) and b.get("manual_off",false):
			return "Выберите телеплощадку (1) → «Включить»."
	for cell in sim.construction_sites:
		if sim.construction_sites[cell].kind=="teleport_pad":
			return _supply_progress_hint(cell,"Телеплощадка")
	if any_pad:
		return "Нет связи: соедините телеплощадку энергопутём (2)."
	if sim.ore<8:
		return _path_to_power_shortage("Нет площадки","ore",8,true,true)
	if sim.ore<13 and sim.studs==0 and not sim._has_powered_building("power_station",2):
		return "Нет площадки: %d/13 руды на стройку и улучшение. F4: обход." % sim.ore
	return "Нет площадки. 4 → у энергопути: телеплощадка за 8 руды."

# Guide the optional logistics exercise using surveyed objects only. The
# highlighted building sites are suggestions, not mission constraints.
func _carrier_practice_hint() -> String:
	if sim.finished:
		return "Шахтёр на дальнем берегу. Практика завершена."
	var exit:Vector2i=Campaign.CARRIER_PRACTICE_EXIT
	if sim.workers.any(func(w):return w.vehicle=="" and w.state not in ["carrier_stowed","evacuated"] and w.cell.x>=13):
		world.lesson_display_cell=exit if sim.revealed.has(exit) else Simulation.NONE
		return "Доведите высаженного шахтёра до золотой метки на дальнем берегу."
	for w in sim.workers:
		if w.vehicle=="cargo_carrier":
			world.lesson_display_cell=w.cell
			return "ПКМ по воде: переправьтесь к дальнему берегу, затем ПКМ по свободной суше." if w.has("carrier_foot_passenger") else "Подведите пешего шахтёра к парому: шахтёр → паром → «Погрузить»."
	for cell in sim.parked_vehicles:
		if sim.parked_vehicles[cell].kind=="cargo_carrier":
			world.lesson_display_cell=cell
			var rig:Dictionary=sim.parked_vehicles[cell]
			if not sim.structures.get(rig.dock_origin,{}).get("powered",false):
				return "Включите питание доков, чтобы моряк смог подняться на паром."
			if rig.get("driver_requested",false) or sim.workers.any(func(w):return w.state=="boarding_parked" and w.target==cell):
				return "Подождите: моряк учится или идёт к причалу."
			return "Выберите пустой Cargo Carrier и нажмите «Моряк»."
	var anchors:Dictionary={}
	for p in sim.structures:
		var b:Dictionary=sim.structures[p]
		if b.kind in ["support_station","super_teleport","docks"] and (not anchors.has(b.kind) or b.level>sim.structures[anchors[b.kind]].level):
			anchors[b.kind]=p
	for p in sim.construction_sites:
		if sim.construction_sites[p].kind in ["support_station","super_teleport","docks"]:
			world.lesson_display_cell=p
			return "Дождитесь доставки материалов и завершения постройки."
	var ore_needed:int=0
	for kind in ["support_station","super_teleport","docks"]:
		if not anchors.has(kind):ore_needed+=int({"support_station":7,"super_teleport":25,"docks":8}[kind])
		elif kind!="docks" and sim.structures[anchors[kind]].level<2:ore_needed+=5
	if sim.ore<ore_needed:
		for p in sim.piles:
			if sim.revealed.has(p) and sim.piles[p].ore>0:
				world.lesson_display_cell=p
				break
		return "Соберите запасы: ещё %d руды на постройки и улучшения." % (ore_needed-sim.ore)
	for kind in ["support_station","super_teleport","docks"]:
		var title:String={"support_station":"станцию воздуха","super_teleport":"супертелепорт","docks":"доки"}[kind]
		var marker:Vector2i=anchors.get(kind,{"support_station":Campaign.CARRIER_PRACTICE_SUPPORT,"super_teleport":Campaign.CARRIER_PRACTICE_SUPER,"docks":Campaign.CARRIER_PRACTICE_DOCK}[kind])
		world.lesson_display_cell=marker if sim.revealed.has(marker) else Simulation.NONE
		if not anchors.has(kind):
			return "Постройте %s у энергопути." % title if kind=="support_station" else "Постройте супертелепорт: площадка 2×2, две дороги, направление вниз." if kind=="super_teleport" else "Разведайте берег и постройте доки: причал направо, дорога слева."
		if not sim.structures[marker].powered:
			return "Включите питание: %s." % title
		if kind!="docks" and sim.structures[marker].level<2:
			return "Улучшите %s до II уровня." % title
	world.lesson_display_cell=anchors.get("docks",Simulation.NONE)
	return "Техника → тяжёлая → пустой Cargo Carrier (4 кристалла) → доки."

func _collect_structure_inspection() -> void:
	world.lesson_display_cell = Simulation.NONE
	if current_id == Campaign.DRILL_RELAY_PRACTICE_ID or (current_id=="t07" and sim.classic_drill_relay()):
		hud.set_live_objective(_drill_relay_hint())
	elif current_id == Campaign.SLUG_PRACTICE_ID:
		if sim.finished:
			hud.set_live_objective("Слизень отступил от устройства.")
		else:
			world.lesson_display_cell = Campaign.SLUG_PRACTICE_SITE
			if sim.monsters.any(func(monster): return monster.has("sonic_retreat")):
				hud.set_live_objective("Импульс попал в цель. Слизень отступает.")
			elif sim.workers.any(func(worker): return str(worker.state).begins_with("sonic_")):
				hud.set_live_objective("Дождитесь, пока шахтёр установит и включит отпугиватель.")
			else:
				hud.set_live_objective("Выберите шахтёра → «Отпугнуть слизня» → метка.")
	elif current_id == Campaign.CARRIER_PRACTICE_ID:
		hud.set_live_objective(_carrier_practice_hint())
	elif current_id=="t01" and sim.move_goal_cell!=Simulation.NONE:
		hud.set_live_objective(_first_movement_lesson_hint())
	elif current_id=="t02" and sim.strict_tools and sim.required_tools.has("hammer"):
		hud.set_live_objective(_first_tools_lesson_hint())
	elif current_id=="t06" and sim.require_road and sim.require_building=="support_station" and sim.staged_build:
		hud.set_live_objective(_training_power_hint(false))
	elif current_id=="t08" and sim.require_road and sim.defense_alert_enabled and sim.monster_goal==1:
		hud.set_live_objective(_training_power_hint(true))
	elif current_id == "m02":
		hud.set_live_objective(_path_to_power_hint())
	elif current_id == "m14" and sim.stored_crystal_goal and _matches_current_layout():
		hud.set_live_objective(_lava_escape_hint())
	elif current_id=="m18" and sim.stored_crystal_goal and sim.base==Vector2i(3,8):
		hud.set_live_objective(_oresome_field_hint())
	elif current_id=="m21" and sim.oxygen_economy and sim.base==Vector2i(3,8):
		hud.set_live_objective(_air_raiders_hint())
	elif current_id == "m22" and sim.base == LakeOfFireMap.STORE and sim.stored_crystal_goal:
		var gate := _surveyed_lake_detour()
		var stock := "На складе %d/%d." % [sim.crystals, sim.goal]
		if gate != Simulation.NONE:
			var action := "Бурение заказано." if sim.queued.has(gate) else ("Бурите ближний северный проход." if gate == LakeOfFireMap.NORTH[0] else "Бурите дальний северный проход.")
			hud.set_live_objective(stock + " Юг затоплен. " + action)
		else:
			hud.set_live_objective(stock)
	elif current_id == "m15" and sim.stored_crystal_goal and _matches_current_layout():
		hud.set_live_objective(_ice_spy_hint())
	elif current_id == "t03" and sim.require_building == Simulation.TRAINING_POWER_UPGRADE_GOAL:
		if sim.finished:
			hud.set_live_objective("Электростанция улучшена.")
		elif sim._has_powered_building("power_station") and sim._has_powered_building("teleport_pad"):
			var final_hint := "Улучшите электростанцию (7 → щелчок по зданию)."
			if sim.studs==0 and sim.ore<5:
				final_hint = _path_to_power_shortage("6/6", "ore", 5, true)
			hud.set_live_objective(final_hint)
		elif sim._has_powered_building("power_station"):
			hud.set_live_objective(_t03_pad_recovery_hint())
		else:
			hud.set_live_objective(_path_to_power_hint(POWER_CHAIN_SIX))
	elif current_id == "t04" and sim.strict_driver and sim.truck_delivery_goal > 0 and _matches_current_layout():
		hud.set_live_objective(_truck_lesson_hint())
		var lesson:Dictionary=sim.vehicle_lesson()
		world.lesson_display_cell=_transport_lesson_target(lesson)
	elif current_id=="t05" and sim.strict_explosives_training and sim.base==Vector2i(2,3):
		hud.set_live_objective(_tunnel_lesson_status())

	elif current_id in ["m06", "m09", "m10", "m20"]:
		hud.set_live_objective(_recovery_objective_hint())
	elif current_id in ["m11", "m12"] and sim.stored_crystal_goal and sim.goal > 0 and sim.rescue_goal == 0 and sim.water_rescue_goal == 0:
		hud.set_live_objective(_water_stock_objective_hint())
	elif current_id == Campaign.BELT_PRACTICE_ID:
		hud.set_live_objective(_belt_practice_hint())
	elif current_id == Campaign.LASER_PRACTICE_ID:
		hud.set_live_objective(_laser_practice_hint())
	elif current_id == Campaign.CRUSHER_PRACTICE_ID:
		hud.set_live_objective(_crusher_practice_hint())
	elif current_id == Campaign.POWER_RESERVE_PRACTICE_ID:
		hud.set_live_objective(_power_reserve_practice_hint())
	var road_selected: bool = mode == "dig" and _offers_road_removal() and sim.roads.has(_selected_structure)
	var training_reclaim:bool=_uses_training_road_reclaim()
	var road_removable:bool=road_selected and (sim.preview_training_road_reclaim(_selected_structure) if training_reclaim else sim.can_remove_field_road(_selected_structure))
	hud.set_road_reclaim_inspection(road_selected,road_removable,training_reclaim)
	hud.set_erosion_patch_inspection(mode=="dig" and sim.erosion_patchable(_selected_structure),sim.ore>=Simulation.EROSION_PATCH_ORE)
	hud.set_defense_alert_inspection(sim.defense_alert_enabled,sim.defense_alert_active,sim.lava_field_pusher())
	hud.set_freezer_available(sim.freezer_available())
	hud.set_pusher_available(sim.pusher_available())
	hud.set_light_guard_inspection(sim.light_guard_available(), _is_selectable_miner(_selected_miner) and sim.workers[_selected_miner].get("light_guard_spent",false))
	hud.set_spanner_available(sim.strict_repair)
	hud.set_sonic_available(sim.resource_priority.has("basics_sonic_belt"))
	hud.set_belt_exchange(sim.belt_exchange_offer(_selected_miner) if _personal_order_context() else "")
	world.selected_structure = _selected_structure if mode == "dig" and (sim.structures.has(_selected_structure) or road_selected) else Vector2i(-1,-1)
	var station: Dictionary = sim.structures.get(_selected_structure,{})
	var show_power: bool = mode == "dig" and sim.can_toggle_structure_power(_selected_structure)
	hud.set_structure_power_inspection(show_power,bool(station.get("powered",false)),bool(station.get("manual_off",false)))
	var is_explosives_depot: bool = mode == "dig" and sim.strict_explosives_training and station.get("kind","") == "tool_store"
	var qualified := 0
	var explosives_pending := false
	if is_explosives_depot:
		for worker in sim.workers:
			qualified += int(worker.get("explosives_expert",false))
			explosives_pending = explosives_pending or worker.state == "training_explosives"
	hud.set_explosives_training(is_explosives_depot,is_explosives_depot and sim.can_train_explosives(_selected_structure),explosives_pending,qualified,int(station.get("level",1)))
	var station_selected: bool = mode == "dig" and station.get("kind","") == "mining_laser"
	var station_powered: bool = station_selected and sim.stationary_mining_range(_selected_structure) > 0
	var station_left: int = sim.stationary_mining_pulses(_selected_structure) if station_selected else 0
	if _stationary_mining_aim and not station_powered:
		_set_stationary_aim(false)
	hud.set_stationary_mining_inspection(station_selected,station_powered,_stationary_mining_aim,
		station_left,sim.stationary_mining_capacity(_selected_structure) if station_selected else 0,station_left > 0 or sim.crystals > 0)
	var rider_selected := mode == "dig" and _is_selectable_rapid_rider(_selected_vehicle)
	var rider: Dictionary = sim.workers[_selected_vehicle] if rider_selected else {}
	var passenger := bool(rider.get("ferry_passenger",false))
	var berth_selected: bool = mode == "dig" and _is_selectable_miner(_selected_miner) and sim.rapid_rider_berth(_selected_miner) != Vector2i(-1,-1)
	var cargo_owner := _selected_vehicle if rider_selected else _selected_miner
	var rider_cargo: String = sim.rapid_cargo_kind(cargo_owner) if mode == "dig" else ""
	hud.set_rapid_rider_inspection(rider_selected or berth_selected,rider_selected and sim.rapid_rider_manual(_selected_vehicle),
		sim.can_reboard_rapid_rider(_selected_miner) if berth_selected else rider_selected and not passenger and rider_cargo.is_empty() and rider.get("state","") in ["idle","ferry_pickup","rider_manual_move"],passenger,berth_selected)
	hud.set_rapid_cargo_inspection(berth_selected or (rider_selected and sim.rapid_rider_manual(_selected_vehicle)) or not rider_cargo.is_empty(),
		rider_cargo,berth_selected and sim.can_take_rapid_cargo(_selected_miner),not rider_cargo.is_empty() and not rider_selected and sim.can_deliver_rapid_cargo(_selected_miner))
	var carrier := _is_selectable_carrier(_selected_vehicle) and mode == "dig"
	var sailor: Dictionary = sim.workers[_selected_vehicle] if carrier else {}
	hud.set_carrier_inspection(carrier, int(sailor.get("carrier_passenger", -1)) >= 0,
		carrier and _can_load_selected_carrier(), carrier and sailor.get("state","idle") != "idle",
		int(sailor.get("carrier_foot_passenger", -1)) >= 0)
	if sim.vehicle_parking and not _known_parked(_selected_parked) and _can_inspect_parkable(_selected_miner):
		_selected_parked = Vector2i(-1, -1)
		_selected_vehicle = _selected_miner
		_selected_miner = -1
	_sync_parking_inspection()
	_sync_reinforcement_inspection()
	_sync_energy_inspection()
	var scout_selected := _is_selectable_scout(_selected_vehicle)
	var dozer_selected := _is_selectable_dozer(_selected_vehicle)
	var crusher_selected := _is_selectable_crusher(_selected_vehicle)
	hud.set_crusher_inspection(crusher_selected and current_id != Campaign.DRILL_RELAY_PRACTICE_ID,
		int(sim.workers[_selected_vehicle].get("crusher_pulses",0)) if crusher_selected else 0,
		2 if crusher_selected and sim.workers[_selected_vehicle].vehicle == "small_laser_cutter" else 4)
	hud.set_scout_inspection(scout_selected, scout_selected and sim.workers[_selected_vehicle].state == "direct_move", scout_selected and sim.workers[_selected_vehicle].vehicle == "tunnel_scout")
	var dozer_state: String = sim.workers[_selected_vehicle].state if dozer_selected else ""
	hud.set_dozer_inspection(dozer_selected,"clearing_dozer" if dozer_state == "dozer_clearing" else dozer_state, sim.workers[_selected_vehicle].cargo_units.size() if dozer_selected else 0)
	var pick_status:String=sim.truck_pickup_status(_selected_vehicle) if mode=="dig" and world.view_mode=="top" else ""
	if not pick_status.is_empty() and not _truck_load_context():pick_status="busy"
	if _miner_pick_owner>=0:
		if not _personal_pick_context() or _miner_pick_owner!=_selected_miner or not sim.can_order_pickup(sim.workers[_selected_miner]):_clear_truck_load()
	elif world.truck_load_aim and (_truck_load_owner!=_selected_vehicle or pick_status!="ready"):_clear_truck_load()
	if _personal_pick_context():
		var w:Dictionary=sim.workers[_selected_miner]
		hud.set_personal_pick_options(sim.personal_pick_kinds(_selected_miner),_truck_load_kind if _miner_pick_owner>=0 else "",w.pile_kind if w.get("personal_pickup",false) else "")
	else:hud.set_personal_pick_options(0,"","")
	hud.set_truck_pickup(pick_status,sim.workers[_selected_vehicle].pile_kind if pick_status=="ordered" else _truck_load_kind)
	var field_status:String=sim.truck_field_unload_status(_selected_vehicle) if mode=="dig" else ""
	if field_status.is_empty():hud.set_truck_field_unload("",0,0)
	else:
		var truck:Dictionary=sim.workers[_selected_vehicle]
		hud.set_truck_field_unload(field_status,truck.cargo_units.size(),sim.field_cargo_capacity(truck))
	if _is_upgradable_vehicle(_selected_vehicle):
		var driver: Dictionary = sim.workers[_selected_vehicle]
		hud.set_vehicle_upgrade(driver.vehicle, sim.vehicle_upgrade_completed(driver), driver.state == "upgrading_vehicle", sim.vehicle_engine_cost(driver)>0, driver.get("engine_upgraded",false), driver.get("engine_upgrade_pending",false), sim.vehicle_engine_cost(driver), sim.vehicle_scanner_cost(driver)>0, driver.get("cutter_scanner" if driver.vehicle=="large_laser_cutter" else "vehicle_scanner",false), driver.get("scanner_upgrade_pending",false), sim.classic_dozer_cargo() and driver.vehicle=="loader_dozer", driver.vehicle=="large_laser_cutter" and driver.get("progressive_mining",false))
	else:
		if not scout_selected and not dozer_selected and not crusher_selected and not _is_manual_land_rig(_selected_vehicle) and not _is_selectable_carrier(_selected_vehicle) and not rider_selected:
			_selected_vehicle = -1
		hud.set_vehicle_upgrade("", false, false)
	var return_index:=_selected_vehicle if _selected_vehicle>=0 else _selected_miner if berth_selected else -1
	var refundable: int = sim.vehicle_return_value(return_index) if mode == "dig" else 0
	var building_paid:Vector2i=sim.building_return_value(_selected_structure) if mode=="dig" else Vector2i.ZERO
	var workshop_occupant:=_field_workshop_occupant(_selected_structure)
	hud._occupant_action.visible = (building_paid!=Vector2i.ZERO or workshop_occupant) and _idle_building_occupant(_selected_structure)>=0
	hud._occupant_action.tooltip_text = "Выбрать инженера у станции для инструментов, пояса или перемещения." if workshop_occupant else "Шахтёр на площадке. Выберите его и укажите ПКМ, куда отойти."
	var parked_paid:int=sim.parked_return_value(_selected_parked) if mode=="dig" else 0
	if _primary_relocation_selected():
		var target:Vector2i=sim.primary_relocation_candidate(_selected_structure)
		var reason:String="Постройте новый склад; если складов несколько, выберите тот, который должен стать главным." if target==Simulation.NONE else sim.primary_relocation_error(target)
		hud.set_vehicle_return_inspection(true,reason.is_empty() and not paused,0,false,0,false,"Снимите паузу для переноса склада." if paused and reason.is_empty() else reason,false,true)
	elif parked_paid>0:
		hud.set_vehicle_return_inspection(true,sim.can_return_empty_vehicle(_selected_parked),parked_paid,sim.parked_vehicles[_selected_parked].get("kind") in Simulation.WATER_RETURNABLE)
	elif building_paid!=Vector2i.ZERO:
		var reason:String=sim.building_return_error(_selected_structure)
		hud.set_vehicle_return_inspection(true,reason.is_empty(),building_paid.y,false,building_paid.x,true,reason)
	else:
		var freight:bool=sim.is_loaded_returnable_vehicle(return_index)
		var reason:String=sim.loaded_vehicle_return_error(return_index) if freight else ""
		hud.set_vehicle_return_inspection(refundable > 0,refundable > 0 and (reason.is_empty() if freight else sim.can_return_vehicle(return_index)),refundable,sim.water_vehicle_return_kind(return_index),0,false,reason,freight)
	world.selected_vehicle = _selected_vehicle
	if _is_selectable_miner(_selected_miner):
		var miner: Dictionary = sim.workers[_selected_miner]
		hud.set_miner_drop_inspection(mode=="dig" and sim.can_drop_miner_cargo(_selected_miner),str(miner.get("cargo","")))
		hud.set_miner_inspection(_selected_miner,miner.get("tools",[]),str(miner.get("tool_pending","")),miner.get("geologist",false),miner.get("pilot",false),_miner_task_hint(miner),str(_worker_names.get(_selected_miner,"")),CrewProfile.can_name(miner),sim.resource_priority.get("personal_wall_order",false) and mode=="dig" and world.view_mode=="top" and _selected_parked==Simulation.NONE and _selected_structure==Simulation.NONE,sim.resource_priority.get("personal_rubble_order",false) and mode=="dig" and world.view_mode=="top" and _selected_parked==Simulation.NONE and _selected_structure==Simulation.NONE and _selected_vehicle<0,WorkerActivity.command_hint(sim,miner,_selected_miner))
		hud.set_personal_courses(_selected_course_labels(_selected_miner))
		hud.set_belt_inspection(2 + int(miner.belt_level) if miner.has("belt_level") else 0,
			sim.can_upgrade_belt(_selected_miner), miner.state == "upgrading_belt")
		hud.set_food_inspection(float(miner.get("nutrition",1.0)) if sim.food_enabled else -1.0,
			_selected_food_service(_selected_miner))
	else:
		if _selected_miner>=0:_release_selected_holds()
		_selected_miner = -1
		hud.set_miner_drop_inspection(false,"")
		hud.set_miner_inspection(-1,[],"")
		_course_preview_key.clear()
		hud.set_personal_courses({})
		hud.set_belt_inspection(0,false,false)
		hud.set_food_inspection(-1.0,"unavailable")
	_sync_group_meal()
	var show_shield: bool = sim.shield_enabled and _selected_miner >= 0
	hud.set_miner_shield_inspection(show_shield,sim.worker_shield(_selected_miner) if show_shield else 0)
	var show_departure:bool=_selected_miner>=0 and (show_shield or sim.voluntary_evacuation_enabled())
	var moored:bool=show_departure and sim.workers[_selected_miner].has("rapid_berth")
	hud.set_miner_evacuation_inspection(show_departure and mode=="dig",show_departure and sim.can_evacuate_worker(_selected_miner) and (not sim.voluntary_evacuation_enabled() or not paused),moored)
	world.selected_miner = _selected_miner
	var engineers := 0
	var geologists := 0
	var geology_training := false
	var drivers := 0
	var sailors := 0
	var pilots := 0
	var transport_pending := false
	var training := false
	var repair_assignee:=0
	var repair_work:=-1
	var refining := false
	var refinery_phase := ""
	var arrived := 0
	var locked_cost := 0
	for worker_ix in sim.workers.size():
		var w:Dictionary=sim.workers[worker_ix]
		if w.state=="evacuated":continue
		if w.get("engineer", false):
			engineers += 1
		if w.get("geologist", false):
			geologists += 1
		if w.get("driver", false):
			drivers += 1
		if w.get("sailor", false):
			sailors += 1
		if w.get("pilot", false):
			pilots += 1
		if w.target != _selected_structure:
			continue
		training = training or w.state == "training_engineer"
		geology_training = geology_training or w.state == "training_geologist"
		transport_pending = transport_pending or w.state in ["training_driver","training_sailor","training_pilot"]
		if w.state=="repairing":
			repair_assignee=worker_ix+1
			repair_work=-2 if w.stun>0. else -1 if not w.path.is_empty() else clampi(floori(w.progress*100.),0,99)
		if str(w.state).begins_with("refinery_"):
			refining = true
			refinery_phase = w.state
			arrived = int(w.get("refinery_inputs",0))
			locked_cost = int(w.get("refinery_cost",0))
	if not sim.structures.has(_selected_structure) or (sim.fog_enabled and not sim.revealed.has(_selected_structure)):
		hud.set_structure_integrity(-1)
		hud.set_engineer_training(false, false, engineers)
		hud.set_geology_inspection(false, false, geologists)
		hud.set_transport_training("", false, false, drivers, sailors, pilots)
		hud.set_refinery_inspection(false, false, sim.studs)
		hud.set_refinery_auto_inspection(false,false,false,0,5)
		return
	var building: Dictionary = sim.structures[_selected_structure]
	hud.set_structure_integrity(int(building.get("integrity", 100)), repair_assignee>0, _selected_structure in sim.pending_repairs(),repair_assignee,repair_work)
	var role := _transport_role(str(building.kind))
	var action_allowed: bool = sim.allowed_modes.is_empty() or sim.allowed_modes.has("train_" + role)
	hud.set_transport_training(role if action_allowed else "", action_allowed and not role.is_empty() and building.powered, transport_pending, drivers, sailors, pilots)
	var is_workshop: bool = building.kind == "upgrade_station"
	hud.set_engineer_training(is_workshop and building.powered, is_workshop and training, engineers)
	var is_center: bool = building.kind == "geological_center"
	var scan_range: int = sim.geology_radius(_selected_structure) if is_center else 0
	var local_contacts: int = sim.geology_contacts(_selected_structure).size() if scan_range > 0 else 0
	var can_train: bool = is_center and building.powered and (sim.allowed_modes.is_empty() or sim.allowed_modes.has("train_geologist"))
	hud.set_geology_inspection(can_train, is_center and geology_training, geologists, int(building.level) if is_center else 0, scan_range, local_contacts)
	var is_refinery: bool = building.kind == "ore_refinery"
	var recipe: int = locked_cost if refining and locked_cost > 0 else sim.refinery_recipe(_selected_structure) if is_refinery else 5
	if is_refinery and not building.powered and refinery_phase != "refinery_output":
		refinery_phase = "offline"
	var show_auto := current_id == "m18" and is_refinery and mode == "dig"
	var intake: Dictionary = sim.refinery_auto_info(_selected_structure) if show_auto else {}
	var auto_busy: bool = bool(intake.get("casting",false)) or int(intake.get("reserved",0)) > 0
	hud.set_refinery_inspection(is_refinery and building.powered and not auto_busy, is_refinery and refining, sim.studs, recipe, refinery_phase, arrived)
	hud.set_refinery_auto_inspection(show_auto,bool(intake.get("enabled",false)),show_auto and building.powered,
		int(intake.get("input",0)),int(intake.get("recipe",5)))

func _sync_energy_inspection() -> void:
	if not sim.battery_mode:
		hud.set_energy_inspection("",sim.discharged_crystals if sim.discharged_crystals>0 else -1,0,false,false)
		return
	var kind := _energy_context()
	var charge := 0.0
	var pending := false
	if not kind.is_empty():
		charge = float(sim.station_charge.get(_selected_structure,0.0)) if kind == "station" else 0.0
		for w in sim.workers:
			if w.target == _selected_structure and w.state in ["battery_pickup","fuel_deliver","recharge_deliver","recharging","recharge_return","spent_pickup","spent_return"]:
				pending = true
				break
	var enabled: bool = (kind == "station" and charge <= 0.0 and sim.crystals > 0) or (kind == "seam" and sim.discharged_crystals > 0)
	var percent := roundi(100.0*charge/maxf(0.01,float(sim.charge_seconds)))
	hud.set_energy_inspection(kind,sim.discharged_crystals,percent,pending,enabled)

func _energy_context() -> String:
	if not sim.battery_mode or (sim.fog_enabled and not sim.revealed.has(_selected_structure)):
		return ""
	if sim.recharge_cells.has(_selected_structure):
		return "seam"
	if sim.structures.get(_selected_structure,{}).get("kind","") == "power_station":
		return "station"
	return ""

func _toggle_selected_structure_power() -> void:
	if not world.visible or graphics_menu.visible or mode != "dig":
		return
	if sim.toggle_structure_power(_selected_structure):
		world.render(sim)
		light_rig.render(sim,world.terrain_revision())
	_sync_structure_inspection()
	hud.render(sim)

func _energy_selected() -> void:
	if not world.visible or graphics_menu.visible:
		return
	var kind := _energy_context()
	if kind.is_empty():
		return
	sim.action_at(_selected_structure,"fuel_station" if kind == "station" else "recharge_crystal")
	_sync_structure_inspection()
	hud.render(sim)

func _transport_role(kind: String) -> String:
	return "driver" if kind == "support_station" else "sailor" if kind == "docks" else "pilot" if kind == "teleport_pad" else ""

func _train_selected_miner(role:String)->void:
	sim.release_classic_worker()
	if not world.visible or not hud._course_open or graphics_menu.visible or pause_menu.visible or paused or _evacuation_dialog.visible or _name_dialog.visible or _quit_dialog.visible or mode!="dig" or not _is_selectable_miner(_selected_miner):return
	_course_preview_key.clear()
	if sim.request_personal_course(_selected_miner,role):hud._course_open=false
	_sync_structure_inspection()
	hud.render(sim)

func _train_transport_selected() -> void:
	if not world.visible or not sim.structures.has(_selected_structure) or (sim.fog_enabled and not sim.revealed.has(_selected_structure)):
		return
	var role := _transport_role(str(sim.structures[_selected_structure].kind))
	if role.is_empty():
		return
	sim.action_at(_selected_structure, "train_" + role)
	_sync_structure_inspection()
	hud.render(sim)

func _train_engineer_selected() -> void:
	if not world.visible or not sim.structures.has(_selected_structure) or (sim.fog_enabled and not sim.revealed.has(_selected_structure)):
		return
	sim.action_at(_selected_structure, "train_engineer")
	_sync_structure_inspection()
	hud.render(sim)

func _train_explosives_selected() -> void:
	if not world.visible or graphics_menu.visible or mode != "dig":
		return
	sim.request_explosives_training(_selected_structure)
	_sync_structure_inspection()
	hud.render(sim)

func _train_geologist_selected() -> void:
	if not world.visible or not sim.structures.has(_selected_structure) or (sim.fog_enabled and not sim.revealed.has(_selected_structure)):
		return
	sim.action_at(_selected_structure, "train_geologist")
	_sync_structure_inspection()
	hud.render(sim)

func _toggle_refinery_auto_selected() -> void:
	if not world.visible or graphics_menu.visible or current_id != "m18" or mode != "dig":
		return
	sim.toggle_refinery_auto(_selected_structure)
	_sync_structure_inspection()
	hud.render(sim)

func _refine_selected() -> void:
	if not world.visible or not sim.structures.has(_selected_structure) or (sim.fog_enabled and not sim.revealed.has(_selected_structure)):
		return
	var before: int = sim.ore
	sim.action_at(_selected_structure, "refine_ore")
	if sim.ore < before:
		_play_effect(0)
	_sync_structure_inspection()
	hud.render(sim)

var _main_recruit_topology:Array=[]
var _main_recruit_ports:Array[Vector2i]=[]

func _main_recruit_order_allowed()->bool:
	return world.visible and hud.visible and not menu.visible and not paused and not pause_menu.visible and not graphics_menu.visible and not _name_dialog.visible and not _evacuation_dialog.visible and not _quit_dialog.visible and not sim.finished and not sim.failed

func _known_reinforcement_ports()->Array[Vector2i]:
	var surveyed:Array[Vector2i]=[]
	for cell:Vector2i in sim.structures:
		var b:Dictionary=sim.structures[cell]
		if b.get("kind","") in ["tool_store","teleport_pad"] and b.get("powered",false) and sim._connected.has(cell) and (not sim.fog_enabled or sim.revealed.has(cell)):
			surveyed.append(cell)
	surveyed.sort_custom(func(a:Vector2i,b:Vector2i):return a.y<b.y or (a.y==b.y and a.x<b.x))
	if sim.base in surveyed:
		surveyed.erase(sim.base);surveyed.push_front(sim.base)
	# Cache the actual route checks by surveyed topology, not worker movement.
	# Bays are checked separately every time. No path search per idle frame.
	var topology:=[world.terrain_revision(),sim.base,sim.fog_enabled,sim.revealed.size(),surveyed,sim._land_entrances(),Simulation.experimental_plant_body_owners(sim.structures,sim.construction_sites),Simulation.refinery_back_owners(sim.structures,sim.construction_sites)]
	if topology!=_main_recruit_topology:
		_main_recruit_topology=topology
		_main_recruit_ports.clear()
		for c in surveyed:
			if sim._reinforcement_port_powered(c):_main_recruit_ports.append(c)
	return _main_recruit_ports

func _reinforcement_forecast()->String:
	if crew_service.mission!=current_id or current_id.is_empty() or not sim.reinforcements_enabled or sim.finished or sim.failed or (not sim.allowed_modes.is_empty() and not sim.allowed_modes.has("request_reinforcement")) or _known_reinforcement_ports().is_empty():return ""
	var with_belt:=bool(sim.resource_priority.get("field_belt",false))
	var id:String=crew_service.next_available(with_belt)
	var label:="С корабля прибудет: " if sim.pending_reinforcement.is_empty() else "По текущей заявке: "
	var candidate:=label+"шахтёр без специальности."
	if not id.is_empty():
		var custom:String=crew_service.name_of(id)
		candidate=label+(custom+" · " if not custom.is_empty() else "")+crew_service.specialties(id,with_belt)+"."
	var count:int=sim.active_worker_count()
	if not sim.oxygen_economy or sim.oxygen_remaining<0. or count>=sim.reinforcement_capacity():return candidate
	var now:=_air_rate_number(sim.oxygen_rate())
	var next:=_air_rate_number(sim.oxygen_rate_for_crew(count+1))
	var capacity_note:=" Сейчас запас полон." if sim.oxygen_remaining>=sim.oxygen_capacity and is_zero_approx(sim.oxygen_rate()) else ""
	return candidate+"\n\nПосле прибытия: %d → %d чел., воздух %s → %s ед./игр. с. При той же сети."%[count,count+1,now,next]+capacity_note

static func _air_rate_number(rate:float)->String:
	if is_zero_approx(rate):return "0"
	var value:=String.num(absf(rate),2)
	if value.contains("."):value=value.rstrip("0").trim_suffix(".")
	return ("+" if rate>0. else "−")+value.replace(".",",")

func _sync_main_reinforcement(offered:bool)->void:
	if not offered:
		_main_recruit_topology.clear();_main_recruit_ports.clear()
		hud.set_main_reinforcement(false,false,"")
		return
	var ports:=_known_reinforcement_ports()
	var available:=not ports.is_empty()
	var ready:=false
	var hint:="Вызвать шахтёра с корабля (бесплатно)."
	if available:
		if not _main_recruit_order_allowed():hint="Пополнение · продолжите игру."
		elif not sim.pending_reinforcement.is_empty():hint="Пополнение · шахтёр уже в пути."
		elif sim.active_worker_count()>=sim.reinforcement_capacity():hint="Пополнение · достигнут предел экипажа."
		elif not ports.any(func(c):return sim._reinforcement_bay(c)!=Simulation.NONE):hint="Пополнение · дождитесь свободного выхода."
		else:ready=true
	hud.set_main_reinforcement(available,ready,hint)

func _request_main_reinforcement()->void:
	if not _main_recruit_order_allowed() or not sim.reinforcements_enabled or (not sim.allowed_modes.is_empty() and not sim.allowed_modes.has("request_reinforcement")) or not sim.pending_reinforcement.is_empty() or sim.active_worker_count()>=sim.reinforcement_capacity():return
	for cell in _known_reinforcement_ports():
		if sim._reinforcement_bay(cell)!=Simulation.NONE and sim._reinforcement_port_powered(cell):
			sim.request_reinforcement(cell)
			break
	_sync_reinforcement_inspection()

func _sync_reinforcement_inspection() -> void:
	var offered: bool = sim.reinforcements_enabled and (sim.allowed_modes.is_empty() or sim.allowed_modes.has("request_reinforcement"))
	_sync_main_reinforcement(offered)
	if not offered:
		hud.set_reinforcement_inspection(false, false, 0, 0, -1.0)
		return
	var building: Dictionary = sim.structures.get(_selected_structure, {})
	var selectable: bool = (not sim.fog_enabled or sim.revealed.has(_selected_structure)) and building.get("kind", "") in ["tool_store", "teleport_pad"]
	var powered: bool = selectable and building.get("powered", false)
	var remaining := float(sim.pending_reinforcement.get("remaining", -1.0))
	var check_bay:bool=(sim.oxygen_economy and sim.reinforcements_enabled) or sim.resource_priority.get("air_raiders_port",false) or (current_id in ["m12","m22"] and sim.reinforcements_enabled) or (sim.resource_priority.has("shore_port_crew") and building.has("field_store_front"))
	var exit_blocked:bool=selectable and powered and check_bay and sim._reinforcement_bay(_selected_structure)==Simulation.NONE
	hud.set_reinforcement_inspection(selectable, powered, sim.active_worker_count(), sim.reinforcement_capacity(), remaining,exit_blocked)


func _request_reinforcement_selected() -> void:
	if (sim.resource_priority.get("air_raiders_port",false) or (current_id in ["m12","m22"] and sim.reinforcements_enabled)) and not _main_recruit_order_allowed():return
	if not world.visible or not sim.structures.has(_selected_structure) or (sim.fog_enabled and not sim.revealed.has(_selected_structure)):
		return
	sim.request_reinforcement(_selected_structure)
	_sync_reinforcement_inspection()


func _repair_selected() -> void:
	if not world.visible or not sim.structures.has(_selected_structure) or (sim.fog_enabled and not sim.revealed.has(_selected_structure)):
		return
	sim.request_repair(_selected_structure)
	_sync_structure_inspection()
	hud.render(sim)

func _reset() -> void:
	_close_terrain_card()
	_release_selected_holds()
	_name_dialog.hide();_name_index=-1
	_set_worker_names({})
	crew_service.begin(current_id)
	if current_id == "sandbox":
		sim.load_mission({"rows": Array(SANDBOX.rows), "goal": SANDBOX.goal})
		hud.configure(SANDBOX.title, "Доставьте 10 кристаллов.")
	else:
		var data := Campaign.mission(current_id)
		if data.is_empty():
			return
		var entry := Campaign.entry(current_id, completed)
		sim.load_mission(data)
		sim.rehydrate_stored_reserve_power(current_id == Campaign.POWER_RESERVE_PRACTICE_ID)
		sim.message = data.briefing
		hud.configure(entry.title, entry.objective, data.get("field_intro", ""), data.briefing, data.get("recovery_name",""))
	sim.fog_enabled = current_id != "sandbox" and Campaign.mission(current_id).get("fog", false)
	sim.revealed.clear()
	sim.start_expedition_area_history()
	_present_mission(true)

# Only used after the existing layout/objective checks: unknown older maps
# keep the objective-only fallback, not today's geographical instructions.
func _continued_briefing(authored: String) -> String:
	if not sim.resource_priority.has("personal_pick_menu"):authored=authored.trim_suffix(Campaign.PICK_MENU_NOTE)
	match current_id:
		"m23":
			var salvage:=authored if sim.resource_priority.has("field_building_return") else authored.trim_suffix(Campaign.M23_SALVAGE_BRIEF)
			var current:=salvage if sim.resource_priority.has("basics_rock_chamber") else salvage.trim_suffix(Campaign.M23_ROCK_BRIEF)
			if not sim.reinforcements_enabled:current=current.trim_suffix(Campaign.M23_CREW_BRIEF)
			return current if sim.oxygen_economy else current.replace(Campaign.M23_AIR_BRIEF,Campaign.M23_OLD_AIR_BRIEF)
		"m20":
			var current:=authored if sim.resource_priority.has("gauntlet_rock_chassis") else authored.trim_suffix(Campaign.M20_CHASSIS_NOTE)
			if sim.hq_cell!=Campaign.M20_SHORE_HQ:current=current.trim_suffix(Campaign.M20_SHORE_NOTE)
			if not sim.resource_priority.has("gauntlet_foot_contact"):current=current.trim_suffix(Campaign.M20_FOOT_NOTE)
			return current if sim.resource_priority.has("gauntlet_east_contact") else current.trim_suffix(Campaign.M20_CONTACT_NOTE)
		"m21":
			var coast:=authored if sim.resource_priority.has("fence_spans") else authored.trim_suffix(Campaign.AIR_PERIMETER_NOTE)
			return coast if sim.resource_priority.has("paid_air_salvage") else coast.trim_suffix(Campaign.AIR_SALVAGE_NOTE)
		"m02","m24":
			return authored if sim.resource_priority.has("specimen_pickup") else authored.trim_suffix(Campaign.SPECIMEN_NOTE)
		"m25":
			return authored if sim.resource_priority.has("fence_spans") else authored.trim_suffix(preload("res://missions/rocky_horror.gd").FIELD_NOTE)
		"t08":
			return authored if sim.resource_priority.has("fence_spans") else authored.trim_suffix(Campaign.T08_SPAN_NOTE)
		"m18":
			var current:=authored if sim.resource_priority.has("oresome_freight_loop") else authored.trim_suffix(Campaign.M18_LOOP_NOTE)
			return current if sim.resource_priority.has("oresome_light_fleet") else current.trim_suffix(Campaign.M18_FLEET_NOTE)
		"m22":
			var current:=authored if sim.oxygen_economy else authored.trim_suffix(LakeOfFireMap.CREW_NOTE)
			return current if sim.resource_priority.has("lake_light_fleet") else current.trim_suffix(LakeOfFireMap.FLEET_NOTE)
		"m12":
			var current:=authored if sim.collect_piles else authored.trim_suffix(Campaign.M12_FREIGHT_NOTE)
			if not sim.reinforcements_enabled:current=current.trim_suffix(Campaign.M12_CREW_NOTE)
			return current if sim.oxygen_economy else current.trim_suffix(Campaign.M12_AIR_NOTE).replace("отрезанной группы","шахтёра")
		"m03":
			return authored if sim.resource_priority.has("northern_cache") else authored.trim_suffix(Campaign.M03_CACHE_NOTE)
		"t02":
			return authored if sim.resource_priority.has("support_outcrop") else authored.trim_suffix(Campaign.T02_OUTCROP_NOTE)
		"m06":
			var faces:=authored if sim.resource_priority.has("three_quarry_faces") else authored.trim_suffix(Campaign.M06_FACE_NOTE)
			return faces if sim.resource_priority.get("field_site_supply",false) else faces.trim_suffix(Campaign.M06_FIELD_SUPPLY)
		"m10":
			var relocation:=authored if sim.resource_priority.has("primary_relocation") else authored.trim_suffix(Campaign.M10_PRIMARY_RELOCATION)
			return relocation if sim.resource_priority.has("erosion_patch_locks") else relocation.trim_suffix(Campaign.M10_EROSION_PATCH)
		"m19":
			var coast:=authored if sim.resource_priority.has("uneven_shore") else authored.trim_suffix(preload("res://missions/fire_n_water.gd").SHORE_GRADE_NOTE)
			var primary:=coast if sim.resource_priority.has("primary_relocation") else coast.trim_suffix(preload("res://missions/fire_n_water.gd").SHORE_PRIMARY_NOTE)
			var dock:=primary if sim.resource_priority.has("shore_dock_return") else primary.trim_suffix(preload("res://missions/fire_n_water.gd").SHORE_DOCK_RETURN)
			var crew:=dock if sim.voluntary_evacuation_enabled() else dock.trim_suffix(preload("res://missions/fire_n_water.gd").SHORE_CREW_RETURN)
			var recovery:=crew if sim.resource_priority.has("paid_air_salvage") else crew.trim_suffix(preload("res://missions/fire_n_water.gd").SHORE_AIR_RETURN)
			var air:=recovery if sim.resource_priority.get("field_site_supply",false) else recovery.trim_suffix(preload("res://missions/fire_n_water.gd").SHORE_AIR_SUPPLY)
			var shore:=air if sim.resource_priority.has("shore_patch_supply") else air.trim_suffix(preload("res://missions/fire_n_water.gd").PATCH_NOTE)
			return shore if sim.resource_priority.has("shore_port_crew") else shore.trim_suffix(preload("res://missions/fire_n_water.gd").SHORE_CREW_NOTE)
		"m05","m09":
			if current_id=="m05" and not sim.resource_priority.has("natural_shield_falls"):authored=authored.trim_suffix(Campaign.M05_SHIELD_NOTE)
			var rubble:=authored if sim.resource_priority.get("personal_rubble_order",false) else authored.trim_suffix(Campaign.PERSONAL_RUBBLE_NOTE)
			return rubble if sim.resource_priority.get("field_rubble_shovel",false) else rubble.trim_suffix(Campaign.EARLY_FIELD_SHOVEL)
		"m04":
			return Campaign.M04_BUILD + (Campaign.M04_STAGED if sim.staged_build else "") + (Campaign.M04_PAD_BARRIERS if sim.resource_priority.get("emergency_pad_barriers",false) else "") + (Campaign.M04_FIELD_SUPPLY if sim.resource_priority.get("field_site_supply",false) else Campaign.M04_NO_DIG) + (Campaign.M04_AIR if sim.oxygen_economy and sim.reinforcements_enabled else "") + (Campaign.M04_POOL_NOTE if sim.fog_enabled and sim.cells.get(Campaign.M04_POOL[0])=="water" else "")
		"m08":
			return Campaign.M08_RESCUE + (Campaign.M08_AIR if sim.oxygen_economy else "") + (Campaign.M08_PORT if sim.resource_priority.has("rescue_port_crew") else "")
		"m13":
			var air: String = Campaign.M13_AIR if sim.oxygen_economy else " Запитанная станция жизнеобеспечения останавливает расход воздуха, но не пополняет запас."
			return Campaign.M13_THREAT + (Campaign.M13_PORT if sim.reinforcements_enabled else "") + (Campaign.M13_SLUG if not sim.population_slug.is_empty() else "") + air + (Campaign.M13_MEAL if sim.food_enabled else "")
		"m14":
			return Campaign.M14_ORDERS + (Campaign.M14_RETURN if sim.voluntary_evacuation_enabled() and sim.oxygen_economy else "") + Campaign.M14_ROUTE + (Campaign.M14_PASSAGE if sim.resource_priority.has("passage_lava") else "")
	return authored

func _matches_current_layout() -> bool:
	var rows: Array = Campaign.mission(current_id).get("rows", [])
	return not rows.is_empty() and rows.size() == sim.height and rows[0].length() == sim.width

func _present_mission(fresh_opening := false, saved_score := -1.0, liquid_history:Dictionary = {}, industrial_history:Dictionary={}) -> void:
	_close_terrain_card()
	world.terrain_context_legacy_road=current_id=="t03"
	_reset_home_cycle()
	_release_selected_holds()
	_clear_truck_load()
	_food_preview_key.clear()
	_ambient.stop()
	_ambient.stream_paused=false
	_score_started=false
	# Old expeditions have no audio clock. Keep their old approximate cue, bounded to one suite.
	_music_resume_sec=0.0 if fresh_opening else (saved_score if saved_score>=0.0 else fposmod(maxf(0.,sim.elapsed_active_seconds()/BASE_GAME_PACE),MissionSave.SCORE_CYCLE_SEC))
	_reset_power_arrival()
	world.clear_crew_box()
	world.crew_box_enabled = true
	_cancel_follow_hold()
	world.allow_drill_helper_pick = Simulation.PcTempo.supports_assisted_hand_drilling(sim.work_tempo) and sim.has_method("request_drill_helper")
	hud.set_drill_helper_hint(world.allow_drill_helper_pick)
	construction.reset()
	_stop_action_audio()
	_stop_work_audio()
	_rumble.stop()
	_drill_level = 0.0
	_last_footstep = -10000
	_dock_facing = Vector2i.RIGHT
	_power_layout_step=0
	_pad_layout_step=0
	_support_layout_step=0
	_dock_layout_step=0
	if current_id == Campaign.POWER_PRACTICE_ID:
		sim.set_meta(&"experimental_plant_facing", _dock_facing)
	elif sim.has_meta(&"experimental_plant_facing"):
		sim.remove_meta(&"experimental_plant_facing")
	_set_stationary_aim(false)
	_selected_vehicle = -1
	_carrier_driver = -1
	_selected_parked = Vector2i(-1, -1)
	_selected_miner = -1
	_selected_structure = Vector2i(-1, -1)
	_sync_structure_inspection()
	_last_fog_state = -1
	_revealed_walls.clear()
	_last_discovered.clear()
	_last_crystal_contact = Simulation.NONE
	hud.set_crystal_contact(false)
	_reset_landslide_impact()
	_reset_rescue_notice()
	world.crew_vitals_enabled = false
	hud.set_crew_vitals_control(true,false)
	_survey_seams.assign(Campaign.mission(current_id).get("survey_seams", []) if _matches_current_layout() else [])
	radar.reset_view()
	# Both oxygen expeditions occupy ice caverns in the Windows campaign.
	# This selects art and surface contact foley, not monster rules or movement.
	world.set_frozen_geology(current_id in ["m04", "m07", "m08", "m09", "m15", "m16", "m21"], current_id == "m07")
	world.set_eroded_cap_transition(current_id == "m10")
	world.field_tools_lesson = current_id=="t02" and sim.strict_tools and sim.required_tools.has("hammer")
	world.set_volcanic_geology(current_id in ["m17", "m18", "m22", "m24"])
	world.practice_opening_zoom = 1.20 if current_id == Campaign.LASER_PRACTICE_ID else 1.22 if current_id == Campaign.BELT_PRACTICE_ID else 1.18 if current_id == Campaign.POWER_PRACTICE_ID else 1.0
	world.practice_opening_orbit = -0.62 if current_id == Campaign.LASER_PRACTICE_ID else -1.0 if current_id == Campaign.BELT_PRACTICE_ID else MineView.CAMERA_ORBIT
	# A cold save immediately after returning one of the five is still
	# the opening, not an expedition overview. The generic orbit hides
	# active miners behind the west rim and breaks an ordinary drag.
	var frame_lava_crew:bool=false
	if current_id=="m14" and _matches_current_layout():
		frame_lava_crew=fresh_opening
		if not frame_lava_crew and sim.voluntary_evacuation_enabled() and not sim.revealed.has(sim.base) and sim.cells.get(Vector2i(2,10))!="lava":
			frame_lava_crew=sim.workers.all(func(w):return w.state=="evacuated" or (w.state=="idle" and w.cell.x<5))
	if frame_lava_crew:
		# Once the route changes or the remaining crew leaves the opening,
		# normal Continue framing stays intact.
		world.practice_opening_zoom = 1.01
		world.practice_opening_orbit = 0.02
	if current_id == "t03" and sim.require_building == Simulation.TRAINING_POWER_UPGRADE_GOAL:
		# Look along the compact construction bay instead of through the near rock rim.
		world.practice_opening_zoom = 1.01
		world.practice_opening_orbit = 1.00
	if current_id == "t01" and sim.move_goal_cell != Simulation.NONE:
		# Keep the first lesson's worker, rally marker and seam on the near side of the rim.
		world.practice_opening_zoom = 1.20 if get_viewport().get_visible_rect().size.y<600 else 1.26
		world.practice_opening_orbit = -1.60
	world.keep_shore_work_scale = current_id=="m11" and _matches_current_layout() and sim.stored_crystal_goal
	# Rock Hard starts inside a small working pocket. Frame the crew, not
	# the dark surround; explicit wheel zooms still restore after Continue.
	if current_id == "m13" and _matches_current_layout() and sim.reinforcements_enabled:
		world.practice_opening_zoom = 1.57 if get_viewport().get_visible_rect().size.y < 600 else 1.72
	# Water Works must keep the depot and west end of the dry crossing in
	# view together. Ordinary reveal framing widens after the shore opens.
	if current_id == "m12" and _matches_current_layout() and sim.stored_crystal_goal:
		world.practice_opening_zoom = 1.36 if get_viewport().get_visible_rect().size.y < 600 else 1.50
	# Lake of Fire starts with a large surveyed area; keep both crossings in
	# view while spending less of the viewport on the empty surround.
	if current_id == "m22" and _matches_current_layout() and sim.stored_crystal_goal:
		world.practice_opening_zoom = 1.36 if get_viewport().get_visible_rect().size.y < 600 else 1.48
		world.practice_opening_orbit = 1.0
	world.frame_scale_for_drill_lesson = current_id == "t07" and sim.classic_drill_relay() and _matches_current_layout()
	world.frame_scale_for_power_mission = current_id == "m02" and _matches_current_layout() and sim.classic_power
	# Keep the surveyed gate, the reserve and the work cells beside the store clickable.
	if current_id == "m02" and _matches_current_layout() and sim.classic_power:
		world.practice_opening_zoom = 1.01
		world.practice_opening_orbit = -0.27
	if current_id == "t05" and sim.strict_explosives_training:
		# Keep the Tool Store and both worked faces visible beyond the foreground rim.
		world.practice_opening_zoom = 1.03
		world.practice_opening_orbit = 2.55
	if current_id == "t06" and sim.require_road and sim.require_building == "support_station" and _matches_current_layout():
		# A view from the open side leaves the timed three-building route unobstructed.
		world.practice_opening_zoom = 1.03
		world.practice_opening_orbit = -1.43
	world.practice_opening_pan = Vector3.ZERO
	if frame_lava_crew and get_viewport().get_visible_rect().size.y < 640:
		# The crew must stay outside the miner card even after a single selection.
		world.practice_opening_pan = Vector3(-0.8, 0, 2.4)
	if fresh_opening and current_id=="m16" and _matches_current_layout() and sim.food_enabled and sim.battery_mode:
		# Frame the two known starting crews and both approaches to the divide,
		# not the whole revealed outer rim. On Continue, saved wheel zoom wins.
		var short_view := get_viewport().get_visible_rect().size.y < 600
		world.practice_opening_zoom = 1.75 if short_view else 1.94
		world.practice_opening_orbit = -0.48
		world.practice_opening_pan = Vector3(-5.3,0,2.7) if short_view else Vector3(-3.8,0,0)
	world.top_camera_elevation = MineView.CAMERA_ELEVATION
	if current_id=="m03" and _matches_current_layout() and sim.stored_crystal_goal:
		# Look across the first slide rather than through the foreground face.
		# Preserve the recovered default on Continue; an explicit saved orbit wins.
		world.practice_opening_zoom = 1.01
		world.practice_opening_orbit = 0.45
		world.top_camera_elevation = 1.42
	if current_id == "t08" and sim.defense_alert_enabled:
		# Look across the intended powered defense line, not through the foreground ridge.
		world.practice_opening_zoom = 1.03
		world.practice_opening_orbit = -0.20
		if fresh_opening and get_viewport().get_visible_rect().size.y < 640:
			# Keep the selected miner’s card clear of the safe side of the fence.
			world.practice_opening_orbit = -0.08
			world.top_camera_elevation = 1.03
			world.practice_opening_pan = Vector3(0,0,2.1)
	if current_id == "t02" and sim.strict_tools:
		# Keep both the Tool Store and the low rubble visible in the compact training shaft.
		world.practice_opening_zoom = 1.28 if get_viewport().get_visible_rect().size.y<600 else 1.42
		world.practice_opening_orbit = -2.30
		world.top_camera_elevation = 2.30
	if current_id == Campaign.SLUG_PRACTICE_ID:
		world.practice_opening_zoom = 1.05
		world.practice_opening_orbit = 0.02
		world.top_camera_elevation = 2.4
	if current_id == Campaign.DRILL_RELAY_PRACTICE_ID or (current_id=="t07" and sim.classic_drill_relay()):
		# The south rim must not cover the parked drill or its driver after each break.
		world.practice_opening_zoom = 1.12
		world.practice_opening_orbit = -0.22
		world.top_camera_elevation = 2.22
	world.reset_framing()
	world.restore_liquid_flow_history(liquid_history)
	world.restore_industrial_motion_history(industrial_history)
	_update_fog()
	_opened_by_report=[];hud.set_opened_campaign_missions([])
	_record_live_attempt=not sim.finished and not sim.failed
	_last_finished = sim.finished and current_id=="m02" and not fresh_opening
	paused = false
	world.animation_paused = false
	speed = 1.0
	_update_speed_label()
	mode = "dig"
	hud.select_mode("dig")
	_sync_resource_priority()
	world.set_view_mode("top")
	world.render(sim)
	light_rig.render(sim,world.terrain_revision())
	construction.render(sim)
	loose_resources.render(sim)
	radar.render(sim, 0.0)
	hud.render(sim)

func _update_fog() -> void:
	if not sim.fog_enabled:
		return
	var starts: Array[Vector2i] = []
	var boats: Array[Vector2i] = []
	var air_scouts: Array[Vector2i] = []
	var river_survey := current_id == "m07" and _matches_current_layout()
	for worker in sim.workers:
		if worker.state in ["carrier_stowed","evacuated"]:
			continue
		# In the rescue river, a hovering scout surveys only the adjacent tiles;
		# dry landing is still needed to explore the reachable cavern.
		var terrain: String = sim.cells.get(worker.cell,"")
		if worker.vehicle == "tunnel_scout" and terrain in ["water","lava"]:
			if river_survey and terrain == "water" and not air_scouts.has(worker.cell):
				air_scouts.append(worker.cell)
			continue
		var frontier := boats if worker.vehicle in ["rapid_rider","cargo_carrier"] else starts
		if not frontier.has(worker.cell):
			frontier.append(worker.cell)
	var signature: int = hash([starts, boats, air_scouts, sim.cells])
	if signature == _last_fog_state:
		return
	var breaches: Array[Vector2i] = []
	if _last_fog_state != -1:
		for cell in _revealed_walls:
			if sim.cells.get(cell, "") in ["floor", "rubble"]:
				breaches.append(cell)
	_last_fog_state = signature
	var opened: Dictionary = {}
	_reveal_region(starts, ["floor", "base", "rubble"], opened)
	_reveal_region(boats, ["water"], opened)
	sim.finish_expedition_opening_survey()
	for scout_cell in air_scouts:
		for d in GRID_EDGES:
			var neighbor: Vector2i = scout_cell + d
			if sim.cells.has(neighbor):
				sim.revealed[neighbor] = true
	_revealed_walls.clear()
	for cell in sim.revealed:
		if sim.cells.get(cell, "") in DIGGABLE_WALLS:
			_revealed_walls[cell] = true
	if not breaches.is_empty() and not opened.is_empty():
		_detect_chamber_discovery(breaches, opened)
	# A newly observed group should supersede the generic "cavern opened" text.
	if sim.resource_priority.get("finale_cavern_patrol",true)==false:sim.discover_finale_cavern_patrol()
	if world.has_method("set_survey_seam"):
		var marker := Simulation.NONE
		for cell in _survey_seams:
			if _revealed_walls.has(cell):
				marker = cell
				break
		world.set_survey_seam(marker)

func _detect_chamber_discovery(breaches: Array[Vector2i], opened: Dictionary) -> void:
	# A discovery starts beyond an already-known wall that was actually mined.
	# Moving a worker, loading a game, or revealing just more wall faces is not one.
	var discovered: Array[Vector2i] = []
	var visited: Dictionary = {}
	var primary_breach := Simulation.NONE
	for breach in breaches:
		var pocket: Array[Vector2i] = []
		for edge in GRID_EDGES:
			var first: Vector2i = breach + edge
			if opened.has(first) and not visited.has(first):
				pocket.append(first)
				visited[first] = true
		var ii := 0
		while ii < pocket.size():
			var pos := pocket[ii]
			ii += 1
			for edge in GRID_EDGES:
				var next: Vector2i = pos + edge
				if opened.has(next) and not visited.has(next):
					pocket.append(next)
					visited[next] = true
		if not pocket.is_empty():
			if primary_breach == Simulation.NONE:
				primary_breach = breach
			discovered.append_array(pocket)
	if discovered.size() < 3 or sim.finished or sim.failed:
		return
	_last_discovered = discovered.duplicate()
	var power_gallery := current_id == "m02" and _survey_seams.has(primary_breach)
	if power_gallery:
		sim.message = M02_RESERVE_MESSAGE
	elif current_id == "m07" and _matches_current_layout() and _discovered_rescue_hover(discovered):
		sim.message = M07_HOVER_CLUE
	elif current_id == "m09" and discovered.has(sim.recover_cell):
		sim.message = TRANSPORT_POST_HINT if sim.transport_guard_wait() else "Транспорт обнаружен. Дождитесь шахтёра."
	elif current_id == "m06" and discovered.has(sim.recover_cell):
		sim.message = "Экскаватор найден. Забрать его может водитель." if sim.strict_driver else "Экскаватор виден. Дойдите до него."
	elif current_id == "m10" and discovered.has(sim.hq_cell):
		sim.message = "Склад виден. Дойдите до него."
	else:
		sim.message = "Вскрыли галерею. Смотрите радар."
	if world.has_method("announce_discovery"):
		world.announce_discovery(discovered, primary_breach)
	radar.mark_discovery(discovered)
	if power_gallery:
		world.announce_breakthrough(sim, primary_breach)
	else:
		_play_effect(2)

func _discovered_rescue_hover(discovered: Array[Vector2i]) -> bool:
	for parked in Campaign.mission("m07").get("parked_vehicles", []):
		if parked.kind == "hover_scout" and discovered.has(parked.cell):
			return sim.parked_vehicles.get(parked.cell, {}).get("kind", "") == "hover_scout"
	return false

func _reveal_region(starts: Array[Vector2i], traversable: Array, opened: Dictionary) -> void:
	var frontier: Array[Vector2i] = starts.duplicate()
	var visited: Dictionary = {}
	for p in starts:
		visited[p] = true
	var i := 0
	while i < frontier.size():
		var p := frontier[i]
		i += 1
		# Only dry terrain actually traversed by the existing ground flood,
		# never wall faces, adjacent shores from boats, or geology contacts.
		if traversable.has("floor"):
			sim.observe_expedition_dry_area(p)
		if not sim.revealed.has(p) and sim.cells.get(p, "") in SURVEYABLE_FLOOR:
			opened[p] = true
		sim.revealed[p] = true
		for d in GRID_EDGES:
			var n: Vector2i = p + d
			if not sim.cells.has(n) or visited.has(n):
				continue
			visited[n] = true
			if not sim.revealed.has(n) and sim.cells[n] in SURVEYABLE_FLOOR:
				opened[n] = true
			sim.revealed[n] = true
			if sim.cells[n] in traversable:
				frontier.append(n)

func _campaign_path(path:String)->String:
	return CampaignSlots.path_for(active_campaign_slot,path)

func _refresh_campaign_slots(error:String="")->void:
	var summaries:Array=[]
	for slot in range(1,CampaignSlots.COUNT+1):
		var p:=CampaignSlots.profile(slot)
		var ids:Array=completed if slot==active_campaign_slot and not _campaign_read_blocked else p.get("completed",[])
		var practice_ids:Array=completed_practices if slot==active_campaign_slot and not _campaign_read_blocked else p.get("practices",[])
		var manual:=MissionSave.read_slot(CampaignSlots.path_for(slot,MissionSave.SLOT))
		var title: String=""
		if not manual.is_empty() and Campaign.PLAYABLE.has(manual.mission_id):title=str(Campaign.entry(manual.mission_id,ids).title)
		summaries.append({"slot":slot,"completed":ids.filter(func(id):return id.begins_with("m")).size(),"training":ids.filter(func(id):return id.begins_with("t")).size(),"practices":practice_ids.size(),"continuation":title,"inaccessible":not p.accessible})
	menu.set_campaign_slots(0 if _campaign_selection_blocked else active_campaign_slot,summaries,error,not _profile_unwritten)

func _select_campaign_slot(slot:int)->void:
	if not menu.visible or world.visible or graphics_menu.visible or (slot==active_campaign_slot and not _campaign_selection_blocked and not _campaign_read_blocked):return
	if _profile_unwritten:
		_refresh_campaign_slots("Сначала повторите запись текущего профиля.")
		return
	if CampaignSlots.select(slot)!=OK:
		_refresh_campaign_slots("Не удалось открыть позицию. Текущая кампания не изменена.")
		return
	active_campaign_slot=slot
	_campaign_selection_blocked=false
	_opened_by_report.clear()
	current_id=""
	_record_live_attempt=false
	_load_progress()
	_show_menu()

func _load_progress() -> void:
	completed=[]
	completed_practices.clear()
	best_mission_ticks.clear()
	last_mission_results.clear()
	crew_service.load_profile({})
	var p:=CampaignSlots.profile(active_campaign_slot)
	_campaign_read_blocked=_campaign_selection_blocked or not p.accessible
	if _campaign_read_blocked:return
	crew_service.load_profile(p.crew)
	completed=p.completed
	completed_practices=p.practices
	var records:Variant=p.best
	if records is Dictionary:
		for id in completed:
			var ticks:Variant=records.get(id)
			if id.begins_with("m") and typeof(ticks)==TYPE_INT and ticks>0 and ticks<=Simulation.MAX_ELAPSED_TICKS:best_mission_ticks[id]=ticks

	var results:Variant=p.results
	if results is Dictionary:
		for id in completed:
			if id.begins_with("m") and CampaignResult.valid(results.get(id)):
				last_mission_results[id]=results[id].duplicate(true)

func _save_progress() -> void:
	if _campaign_read_blocked:return
	var cfg := ConfigFile.new()
	cfg.set_value("campaign", "completed", completed)
	if not completed_practices.is_empty():cfg.set_value("campaign","completed_practices",completed_practices)
	if not best_mission_ticks.is_empty():cfg.set_value("campaign","best_mission_ticks",best_mission_ticks)
	if not last_mission_results.is_empty():cfg.set_value("campaign","last_mission_results",last_mission_results)
	var service:Dictionary=crew_service.profile()
	if not service.is_empty():cfg.set_value("campaign","crew_service",service)
	var path:=_campaign_path(SAVE_PATH)
	var failed := cfg.save(path+".tmp")!=OK or MissionSave._publish(path+".tmp",path)!=OK
	if failed==_profile_unwritten:return
	_profile_unwritten=failed
	if failed:push_warning("Не удалось сохранить прогресс кампании.")
	for panel in [menu,hud,pause_menu]:panel.set_profile_retry(PROFILE_RETRY if failed else "")
	if menu.visible:_refresh_campaign_slots()

func _on_ui_node_added(node:Node)->void:
	if node is BaseButton and is_ancestor_of(node):_connect_ui_button(node)

func _connect_ui_buttons(node:Node)->void:
	if node is BaseButton:_connect_ui_button(node)
	for child in node.get_children():_connect_ui_buttons(child)

func _connect_ui_button(button:BaseButton)->void:
	if button.has_meta("deep_shift_audio_button"):return
	button.set_meta("deep_shift_audio_button",true)
	button.button_down.connect(func():
		if button.is_visible_in_tree() and not button.disabled:_play_ui_cue("ui_button"))

func _play_ui_cue(cue:String)->void:
	_ui_audio.volume_db=-8.0
	_play_mine_sound(cue,_ui_audio)

func _play_effect(index: int) -> void:
	if index==1:
		_sound.position=get_viewport().get_visible_rect().size*.5
		_sound.volume_db=-3.0
		_play_mine_sound("mission_complete",_sound)
	else:
		_play_ui_cue("ui_order" if index==0 else "ui_discovery")

func _play_mine_sound(cue: String, player: Node) -> void:
	if not _field_audio_output_enabled() or _sound_muted:
		return
	player.stream = _sound_bank.get_stream(cue)
	if player.stream != null:
		player.play()

var _sound_muted := false
var _music_muted := false

func _sync_audio_mix() -> void:
	var settings: Dictionary = graphics.snapshot()
	var volume: int = settings.sound_volume
	var music: int = settings.music_volume
	_sound_muted = volume <= 0
	_music_muted = music <= 0
	var gain := linear_to_db(maxf(0.001,float(volume) / 100.0))
	var bus_index:=AudioServer.get_bus_index(SFX_BUS)
	if bus_index>=0:
		AudioServer.set_bus_volume_db(bus_index,gain)
		AudioServer.set_bus_mute(bus_index,_sound_muted)
	var machines:=AudioServer.get_bus_index(MACHINE_BUS)
	if machines>=0:
		_machine_setting_db=linear_to_db(maxf(.001,float(settings.machine_volume)/100.0))
		AudioServer.set_bus_volume_db(machines,_machine_setting_db+_warning_work_db)
		AudioServer.set_bus_mute(machines,settings.machine_volume==0)
	_ambient.volume_db = linear_to_db(maxf(0.001,float(music) / 100.0)) - 8.5
	if _sound_muted:
		_sound.stop()
		_rumble.stop()
		_stop_action_audio()
		_ui_audio.stop()
	_sync_mine_ambience()
	_sync_mine_foley(0.0)

func _score_position() -> float:
	if not _score_started or _ambient.stream_paused:return _music_resume_sec
	return fposmod(maxf(0.0,_ambient.get_playback_position()),MissionSave.SCORE_CYCLE_SEC)

func _sync_mine_ambience() -> void:
	if DisplayServer.get_name() == "headless":return
	if _music_muted or current_id.is_empty() or not world.visible or sim.finished or sim.failed:
		if _score_started:
			_music_resume_sec=_score_position()
			_ambient.stop()
			_ambient.stream_paused=false
			_score_started=false
		return
	var hold:bool=paused or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible
	if not _score_started:
		if hold:return
		_ambient.stream=_sound_bank.get_stream("cave_music")
		if _ambient.stream==null:return
		_ambient.play(_music_resume_sec)
		_score_started=true
	elif hold!=_ambient.stream_paused:
		if hold:_music_resume_sec=_score_position()
		_ambient.stream_paused=hold

func _sync_mine_foley(delta: float) -> void:
	if not _field_audio_output_enabled():
		if _sound_muted or not world.visible or paused or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or sim.finished or sim.failed:
			_stop_excavation_audio()
			_stop_tool_work_audio()
			_stop_creature_loop_audio()
			_stop_service_loop_audio()
			_stop_environment_audio()
		return
	if _sound_muted or current_id.is_empty() or not world.visible or paused or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or sim.finished or sim.failed:
		_sync_warning_work_gain(0.,false)
		_cave_bed.stop()
		_stop_work_audio()
		if paused or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or _sound_muted:
			_sound.stop()
			_rumble.stop()
			_stop_action_audio()
		return
	_sync_warning_work_gain(delta,true)
	_cave_bed.volume_db = -3.0
	if not _cave_bed.playing:
		_play_mine_sound("cave_base_loop", _cave_bed)
	_sync_active_work_foley(delta)
	_sync_service_loops(delta)
	_sync_creature_loops(delta)
	_sync_environment_voices(delta)

# Separate work planning from output-device availability for offline regression.
func _sync_active_work_foley(delta: float) -> void:
	var physical_contacts: Dictionary = {}
	var audible_contacts: Dictionary = {}
	var tools: Dictionary = {}
	var engines: Dictionary = {}
	# Consume actual fixed-step movement contacts once per audio update.
	# A large legitimate displacement at slow display rates is still
	# powered travel; a reboard/teleport position change is not.
	var travelled:=_engine_travelled
	_engine_travelled={}
	for i in sim.workers.size():
		if sim.is_selected_driller_held(i) or sim.is_classic_worker_held(i):continue
		var worker: Dictionary = sim.workers[i]
		var position: Vector2 = worker.get("pos",Vector2(worker.cell))
		var cell := Vector2i(roundi(position.x),roundi(position.y))
		var visible: bool = not sim.fog_enabled or sim.revealed.has(cell)
		var kind:String=worker.get("vehicle","")
		var moving:bool=not kind.is_empty() and travelled.get(i,"")==kind and worker.state not in ["evacuated","carrier_stowed"]
		var drive_cue: String = ENGINE_CUES.get(kind,"")
		var age := float(_engine_motion.get(i,1.0))
		if _engine_kinds.get(i,"")!=kind:age=1.
		age = 0.0 if moving else age + maxf(delta,0.0)
		_engine_motion[i] = age
		_engine_kinds[i]=kind
		var contact:bool=worker.path.is_empty() and float(worker.progress)>0.0 and float(worker.get("stun",0.0))<=0.0
		var breathing:bool=sim.exhaustion_breather_phase(worker,i)>=0.
		var working: bool = worker.state in ["digging","dozer_clearing"] and contact
		# The original engine voice is attached to the vehicle's 3D container.
		# Its own driven chassis must not disappear from the mix just because
		# the eye camera is in front of (or inside) that chassis.
		var engine_point:=Vector3(position.x,.25,position.y)
		var engine_local:bool=world.view_mode=="eye" and world.camera_worker==i
		if not drive_cue.is_empty() and visible and (age < .095 or working) and worker.state != "evacuated":
			var power := (1.0 if age < .095 else .67)*(1.0 if engine_local else _world_audio_weight(engine_point))
			if power>.001:
				var projected:Vector2=get_viewport().get_visible_rect().get_center() if engine_local else world.cam.unproject_position(engine_point)
				engines[i]={"cue":drive_cue,"kind":kind,"weight":power,"pitch":.92 if working else 1.07,
					"position":projected}
		if not contact:
			continue
		var target: Vector2i = worker.target
		var material: String = sim.cells.get(target,"")
		var tool_cue: String = ""
		if worker.state == "reinforcing" and DIGGABLE_WALLS.has(material):
			tool_cue="wall_hammer_loop"
		elif worker.state == "repairing" and int(sim.structures.get(target,{}).get("integrity",100))<100:
			tool_cue="repair_ratchet_loop"
		elif material == "rubble" and worker.state in ["digging","dozer_clearing"]:
			tool_cue="shovel_work_loop" if drive_cue.is_empty() else "dozer_scoop_loop"
		if not tool_cue.is_empty():
			if breathing:continue
			var point:=Vector3(target.x,.42,target.y)
			var hand_local:bool=tool_cue=="shovel_work_loop" and world.view_mode=="eye" and world.camera_worker==i
			if visible and (not sim.fog_enabled or sim.revealed.has(target)) and (hand_local or world.cam.is_position_in_frustum(point)):
				var weight:=1.0 if hand_local else _world_audio_weight(point)
				# The tool mixer turns sum of weights into sqrt(sum). Shape
				# the hand recording with actual blade contact *before* grouping,
				# so a lifting worker cannot move the sound away from another blade.
				if tool_cue=="shovel_work_loop":
					weight *= ShovelStroke.contact(float(worker.progress)) ** 2
				if weight>.001:
					var projected:Vector2=get_viewport().get_visible_rect().get_center() if hand_local else world.cam.unproject_position(point)
					tools[i]={"cue":tool_cue,"target":target,"weight":weight,"position":projected}
			continue
		if worker.state != "digging":
			continue
		if not DIGGABLE_WALLS.has(material):
			continue
		var cue := "drill_heavy_loop" if not drive_cue.is_empty() else ("drill_hard_loop" if material in ["hard_rock","crystal","ore"] else "drill_contact_loop")
		var point := Vector3(target.x,.42,target.y)
		# PC top view treated work as spatial sound; directly controlled
		# drilling had a non-positional voice. The latter must not vanish
		# when the first-person camera is close to the impact point.
		var local_listener:bool=world.view_mode=="eye" and world.camera_worker==i
		var spatial_gain:=1.0 if local_listener else _world_audio_weight(point)
		var audible:bool=visible and (not sim.fog_enabled or sim.revealed.has(target)) and spatial_gain>.001
		var sample:String=VEHICLE_DRILL_SAMPLES.get(kind,cue)
		# A brief rest keeps the same physical claimed face. Silence its
		# working loop without inventing a wall completion or release tail.
		physical_contacts[i] = {"target":target,"cue":cue,"sample":sample,"audible":audible and not breathing}
		if not audible or breathing:
			continue
		var envelope := spatial_gain
		if current_id == "m02" and _survey_seams.has(target):
			var remaining := (1.0-float(worker.progress))*sim._dig_duration(worker)/(BASE_GAME_PACE*speed)
			envelope *= smoothstep(.19,.46,remaining)
		if envelope>.001:
			var projected:Vector2=get_viewport().get_visible_rect().get_center() if local_listener else world.cam.unproject_position(point)
			audible_contacts[i] = {"target":target,"cue":cue,"sample":sample,"weight":envelope,"position":projected}
	# A physical motor release is different from the wall's rockfall cue.
	# Camera and projection changes cannot create or replay this event.
	_emit_drill_releases(physical_contacts)
	_drill_contacts = physical_contacts
	_sync_drill_loops(audible_contacts,delta)
	_sync_engine_loops(engines,delta)
	_sync_tool_loops(tools,delta)

# The original positional sound API supported simultaneous instances. These
# are our existing recorded tool performances, not new audio. Apply the same
# previous aggregate work gain to individually positioned, stable sources.
func _sync_tool_loops(audible:Dictionary,delta:float)->void:
	var total_weight:float=audible.values().reduce(func(total,rec):return total+float(rec.weight),0.0)
	for cue in TOOL_WORK_CUES:
		var slots:Array=_tool_loop_slots[cue]
		var claimed:Dictionary={}
		for slot in slots:
			var rec:Dictionary=audible.get(slot.worker,{})
			if rec.get("cue","")==cue and rec.get("target",Simulation.NONE)==slot.target:
				claimed[slot.worker]=true
			elif float(slot.level)<=.001:
				slot.worker=-1;slot.target=Simulation.NONE
		var waiting:Array=[]
		for owner in audible:
			if not claimed.has(owner) and audible[owner].cue==cue:waiting.append(owner)
		waiting.sort_custom(func(a,b):
			var x:float=audible[a].weight
			var y:float=audible[b].weight
			return a<b if is_equal_approx(x,y) else x>y)
		for slot in slots:
			if slot.worker>=0 or waiting.is_empty():continue
			var owner:int=waiting.pop_front()
			slot.worker=owner;slot.target=audible[owner].target
			claimed[owner]=true
		var count:float=0.
		for owner in claimed:count+=float(audible[owner].weight)
		var desired:=minf(.86,.74*sqrt(count))/maxf(1.0,sqrt(total_weight))
		var previous:float=_machine_levels.get(cue,0.)
		var budget:=move_toward(previous,desired,maxf(0.,delta)*(5. if desired>previous else 6.))
		var raw_sum:=0.
		for slot in slots:
			var rec:Dictionary=audible.get(slot.worker,{})
			var active:bool=claimed.has(slot.worker) and rec.get("target",Simulation.NONE)==slot.target
			var target:float=desired*float(rec.weight)/maxf(count,.001) if active else 0.
			var current:float=slot.level
			slot.level=move_toward(current,target,maxf(0.,delta)*(5. if target>current else 6.))
			raw_sum+=float(slot.level)
		var limiter:=minf(1.,budget/maxf(raw_sum,.001))
		var actual:=0.
		for j in slots.size():
			var slot:Dictionary=slots[j]
			var voice:AudioStreamPlayer2D=slot.voice
			slot.level=float(slot.level)*limiter
			var rec:Dictionary=audible.get(slot.worker,{})
			var active:bool=claimed.has(slot.worker) and rec.get("target",Simulation.NONE)==slot.target
			if active:_place_loop(voice,Vector2(rec.position),delta)
			voice.volume_db=-3.+linear_to_db(maxf(.001,float(slot.level)))
			if float(slot.level)<=.001:
				voice.stop()
				if not active:slot.worker=-1;slot.target=Simulation.NONE
			elif not voice.playing:
				voice.stream=_sound_bank.get_stream(cue)
				if voice.stream!=null:
					# Offset only additional plays of the existing recording to
					# avoid several identical accents summing coherently.
					var phase:=0. if j==0 else fposmod(.37*float(j)+.11*float(posmod(hash([slot.worker,slot.target]),7)),maxf(.001,voice.stream.get_length()))
					voice.play(phase)
			actual+=float(slot.level)
		_machine_levels[cue]=actual

func _stop_tool_work_audio()->void:
	for cue in _tool_loop_slots:
		for slot in _tool_loop_slots[cue]:
			slot.voice.stop();slot.worker=-1;slot.target=Simulation.NONE;slot.level=0.
		_machine_levels[cue]=0.

# Original PC configuration permitted simultaneous instances of a drill.
# Use a small stable pool, not one centroid emitter per recording family.
# Per-family and global budgets retain single-source calibration and bound
# the *sum* of amplitudes, including a briefly fading departing source.
func _sync_drill_loops(audible: Dictionary, delta: float) -> void:
	var weights: Dictionary = {}
	var selected_by_cue: Dictionary = {}
	var total_sources := 0
	for cue in DRILL_LOOP_CUES:
		var slots: Array = _drill_loop_slots[cue]
		var claimed: Dictionary = {}
		# First reserve still-valid sources, regardless of sorting by distance.
		for slot in slots:
			var owner: int = slot.worker
			var rec: Dictionary = audible.get(owner,{})
			if rec.get("cue","")==cue and rec.get("target",Simulation.NONE)==slot.target and rec.get("sample",cue)==slot.sample:
				claimed[owner]=true
			elif float(slot.level)<=.001:
				slot.worker=-1
				slot.target=Simulation.NONE
				slot.sample=""
		var waiting: Array = []
		for owner in audible:
			if not claimed.has(owner) and audible[owner].cue==cue:
				waiting.append(owner)
		waiting.sort_custom(func(a,b):
			var x: float = audible[a].weight
			var y: float = audible[b].weight
			return a<b if is_equal_approx(x,y) else x>y)
		for slot in slots:
			if slot.worker>=0 or waiting.is_empty():continue
			var owner: int = waiting.pop_front()
			slot.worker=owner
			slot.target=audible[owner].target
			slot.sample=audible[owner].get("sample",cue)
			claimed[owner]=true
		var sum_weight:=0.0
		for owner in claimed:
			sum_weight+=float(audible[owner].weight)
		selected_by_cue[cue]=claimed
		weights[cue]=sum_weight
		total_sources+=claimed.size()
	# Keep crowd attenuation independent of camera distance so a distant
	# group cannot become relatively louder as its weights shrink.
	var cap:=maxf(1.0,sqrt(float(total_sources)))
	_drill_level=0.0
	for cue in DRILL_LOOP_CUES:
		var slots: Array = _drill_loop_slots[cue]
		var selected: Dictionary = selected_by_cue[cue]
		var weight: float = weights[cue]
		var desired:=minf(1.0,.72*minf(1.0,weight)+.14*maxf(0.0,weight-1.0))/cap
		var previous: float = _machine_levels.get(cue,0.0)
		var budget:=move_toward(previous,desired,maxf(0.0,delta)*(5.0 if desired>previous else 6.0))
		var raw_sum:=0.0
		for slot in slots:
			var rec: Dictionary = audible.get(slot.worker,{})
			var active: bool = selected.has(slot.worker) and rec.get("target",Simulation.NONE)==slot.target and rec.get("sample",cue)==slot.sample
			var target: float = desired*float(rec.weight)/maxf(weight,.001) if active else 0.0
			var current: float = slot.level
			slot.level=move_toward(current,target,maxf(0.0,delta)*(5.0 if target>current else 6.0))
			raw_sum+=float(slot.level)
		var limiter:=minf(1.0,budget/maxf(raw_sum,.001))
		var actual:=0.0
		for j in slots.size():
			var slot: Dictionary = slots[j]
			var voice: AudioStreamPlayer2D = slot.voice
			slot.level=float(slot.level)*limiter
			var rec: Dictionary = audible.get(slot.worker,{})
			var active: bool = selected.has(slot.worker) and rec.get("target",Simulation.NONE)==slot.target and rec.get("sample",cue)==slot.sample
			if active:
				_place_loop(voice,Vector2(rec.position),delta)
			voice.volume_db=(-1.0 if cue=="drill_contact_loop" else -2.0)+linear_to_db(maxf(.001,float(slot.level)))
			if float(slot.level)<=.001:
				voice.stop()
				if not active:
					slot.worker=-1
					slot.target=Simulation.NONE
					slot.sample=""
			elif not voice.playing:
				voice.stream=_sound_bank.get_stream(slot.sample)
				if voice.stream!=null:
					# Different phases prevent identical samples from combining
					# coherently when two workers reach their faces together.
					var phase:=0.0 if j==0 else fposmod(.73*float(j)+.17*float(posmod(hash([slot.worker,slot.target]),11)),4.6)
					voice.play(phase)
			actual+=float(slot.level)
		_machine_levels[cue]=actual
		_drill_level+=actual

# Motors follow actual machines rather than merging their locations into
# a single emitter. Stable slots fade before reuse; preserve single gain.
func _sync_engine_loops(audible:Dictionary,delta:float)->void:
	for cue in ENGINE_LOOP_CUES:
		var slots:Array=_engine_loop_slots[cue]
		var claimed:Dictionary={}
		for slot in slots:
			var rec:Dictionary=audible.get(slot.worker,{})
			if rec.get("cue","")==cue and rec.get("kind","")==slot.kind:
				claimed[slot.worker]=true
			elif float(slot.level)<=.001:
				slot.worker=-1
				slot.kind=""
		var waiting:Array=[]
		for owner in audible:
			if not claimed.has(owner) and audible[owner].cue==cue:waiting.append(owner)
		waiting.sort_custom(func(a,b):
			var x:float=audible[a].weight
			var y:float=audible[b].weight
			return a<b if is_equal_approx(x,y) else x>y)
		for slot in slots:
			if slot.worker>=0 or waiting.is_empty():continue
			var who:int=waiting.pop_front()
			slot.worker=who
			slot.kind=audible[who].kind
			claimed[who]=true
		var sum_weight:=0.
		for who in claimed:sum_weight+=float(audible[who].weight)
		var desired:=minf(.82,.60*sqrt(sum_weight))
		var prev:float=_machine_levels.get(cue,0.)
		var budget:=move_toward(prev,desired,maxf(0.,delta)*(5. if desired>prev else 6.))
		var raw_sum:=0.
		for slot in slots:
			var rec:Dictionary=audible.get(slot.worker,{})
			var active:bool=claimed.has(slot.worker) and rec.get("kind","")==slot.kind
			var target:float=desired*float(rec.weight)/maxf(sum_weight,.001) if active else 0.
			var level:float=slot.level
			slot.level=move_toward(level,target,maxf(0.,delta)*(5. if target>level else 6.))
			raw_sum+=float(slot.level)
		var limit:=minf(1.,budget/maxf(raw_sum,.001))
		var actual:=0.
		for j in slots.size():
			var slot:Dictionary=slots[j]
			var voice:AudioStreamPlayer2D=slot.voice
			slot.level=float(slot.level)*limit
			var rec:Dictionary=audible.get(slot.worker,{})
			var active:bool=claimed.has(slot.worker) and rec.get("kind","")==slot.kind
			if active:
				_place_loop(voice,Vector2(rec.position),delta)
				voice.pitch_scale=lerpf(voice.pitch_scale,float(rec.pitch),1.-exp(-maxf(delta,0.)*5.))
			voice.volume_db=-2.+linear_to_db(maxf(.001,float(slot.level)))
			if float(slot.level)<=.001:
				voice.stop()
				if not active:
					slot.worker=-1
					slot.kind=""
					voice.pitch_scale=1.
			elif not voice.playing:
				voice.stream=_sound_bank.get_stream(ENGINE_SAMPLES.get(slot.kind,cue))
				if voice.stream!=null:
					var window:=maxf(.1,voice.stream.get_length()-.1)
					voice.play(0. if j==0 else fposmod(.73*float(j)+.17*float(posmod(hash([slot.worker,slot.kind]),11)),window))
			actual+=float(slot.level)
		_machine_levels[cue]=actual

func _emit_drill_releases(current: Dictionary) -> void:
	var batch:Array[Dictionary]=[]
	var sums:Dictionary={}
	var loudest:Dictionary={}
	for i in _drill_contacts:
		var previous: Dictionary = _drill_contacts[i]
		var active: Dictionary = current.get(i,{})
		if active.get("target",Simulation.NONE)==previous.target and active.get("cue","")==previous.cue and active.get("sample",active.get("cue",""))==previous.get("sample",previous.cue):
			continue
		if not previous.audible:continue
		var target: Vector2i = previous.target
		# Off-screen, unseen or muted work must never play a delayed tail.
		var local_listener:bool=world.view_mode=="eye" and world.camera_worker==int(i)
		if sim.fog_enabled and not sim.revealed.has(target):continue
		var weight:=1.0 if local_listener else _world_audio_weight(Vector3(target.x,.25,target.y))
		if weight<=.001:continue
		var cue: String = str(previous.get("sample",previous.cue)).replace("_loop","_release")
		batch.append({"cue":cue,"target":target,"local":local_listener,"offset":-7.0 if previous.cue=="drill_heavy_loop" else -8.0})
		sums[cue]=float(sums.get(cue,0.0))+weight
		loudest[cue]=maxf(float(loudest.get(cue,0.0)),weight)
	# Identical tails triggered on the same mixer quantum are coherent.
	# Keep their positions and simultaneous mechanical stops, but cap the
	# total amplitude at the loudest individual stop. A single stop is unchanged.
	for event in batch:
		var trim:=linear_to_db(float(loudest[event.cue])/float(sums[event.cue]))
		_play_action_at(event.cue,event.target,_drill_release_voices,float(event.offset)+trim,event.local)

# Workshop motion lives at the vehicle's actual service bay, not the
# building's center. Recharge is a seam-local hum. Multiple real services
# use separate stable instances of the existing recordings.
func _sync_service_loops(delta:float)->void:
	var audible:Dictionary={}
	for i in sim.workers.size():
		var worker:Dictionary=sim.workers[i]
		if worker.state not in ["upgrading_vehicle","recharging"] or not worker.path.is_empty() or float(worker.progress)<=0 or float(worker.get("stun",0.0))>0:continue
		var cell:Vector2i=worker.target
		var cue:String=""
		var at:=Vector2(cell)
		if worker.state=="upgrading_vehicle" and sim.structures.get(cell,{}).get("powered",false):
			cue="workshop_hoist_loop";at=Vector2(worker.get("pos",Vector2(worker.cell)))
		elif worker.state=="recharging" and sim.recharge_cells.has(cell) and worker.cargo=="discharged":
			cue="recharge_hum_loop"
		if cue.is_empty():continue
		var point:=Vector3(at.x,.5,at.y)
		var work_cell:=Vector2i(at.round())
		if (sim.fog_enabled and (not sim.revealed.has(cell) or not sim.revealed.has(work_cell))) or not world.cam.is_position_in_frustum(point):continue
		var weight:=_world_audio_weight(point)
		if weight>.001:audible[i]={"cue":cue,"site":cell,"position":world.cam.unproject_position(point),"weight":weight}
	for cue in SERVICE_LOOPS:
		var slots:Array=_service_loop_slots[cue]
		var claimed:Dictionary={}
		for slot in slots:
			var rec:Dictionary=audible.get(slot.worker,{})
			if rec.get("cue","")==cue and rec.get("site",Simulation.NONE)==slot.site:claimed[slot.worker]=true
			elif float(slot.level)<=.001:slot.worker=-1;slot.site=Simulation.NONE
		var waiting:Array=[]
		for worker in audible:
			if not claimed.has(worker) and audible[worker].cue==cue:waiting.append(worker)
		waiting.sort_custom(func(a,b):
			var x:float=audible[a].weight
			var y:float=audible[b].weight
			return a<b if is_equal_approx(x,y) else x>y)
		for slot in slots:
			if slot.worker>=0 or waiting.is_empty():continue
			slot.worker=waiting.pop_front();slot.site=audible[slot.worker].site;claimed[slot.worker]=true
		var count:=0.
		for worker in claimed:count+=float(audible[worker].weight)
		var desired:=minf(.85,.70*sqrt(count))
		var previous:float=_machine_levels.get(cue,0.)
		var budget:=move_toward(previous,desired,maxf(0.,delta)*(5. if desired>previous else 6.))
		var raw_sum:=0.
		for slot in slots:
			var rec:Dictionary=audible.get(slot.worker,{})
			var active:bool=claimed.has(slot.worker) and rec.get("site",Simulation.NONE)==slot.site
			var target:float=desired*float(rec.weight)/maxf(count,.001) if active else 0.
			var level:float=slot.level
			slot.level=move_toward(level,target,maxf(0.,delta)*(5. if target>level else 6.))
			raw_sum+=float(slot.level)
		var limiter:=minf(1.,budget/maxf(raw_sum,.001))
		var actual:=0.
		for j in slots.size():
			var slot:Dictionary=slots[j]
			var voice:AudioStreamPlayer2D=slot.voice
			slot.level=float(slot.level)*limiter
			var rec:Dictionary=audible.get(slot.worker,{})
			var active:bool=claimed.has(slot.worker) and rec.get("site",Simulation.NONE)==slot.site
			if active:_place_loop(voice,Vector2(rec.position),delta)
			voice.volume_db=-4.+linear_to_db(maxf(.001,float(slot.level)))
			if float(slot.level)<=.001:
				voice.stop()
				if not active:slot.worker=-1;slot.site=Simulation.NONE
			elif not voice.playing:
				voice.stream=_sound_bank.get_stream(cue)
				if voice.stream!=null:
					var phase:=0. if j==0 else fposmod(.29*float(j)+.09*float(posmod(hash([slot.worker,slot.site]),7)),maxf(.001,voice.stream.get_length()))
					voice.play(phase)
			actual+=float(slot.level)
		_machine_levels[cue]=actual

func _stop_service_loop_audio()->void:
	for cue in _service_loop_slots:
		for slot in _service_loop_slots[cue]:
			slot.voice.stop();slot.worker=-1;slot.site=Simulation.NONE;slot.level=0.
		_machine_levels[cue]=0.

# Existing recordings follow their own moving visible actor rather than
# a phantom mid-point between flocks/slugs. Keep the prior mix ceiling
# (including fading departing actors); never create audible fog hints.
func _sync_creature_loops(delta:float)->void:
	var audible:Dictionary={}
	for i in sim.monsters.size():
		var creature:Dictionary=sim.monsters[i]
		if creature.kind not in ["slug","bat"] or creature.state not in ["roaming","retreating"] or creature.next==Simulation.NONE or creature.get("defense_frozen",0.0)>0.0:continue
		var pos:Vector2=creature.pos
		if pos.distance_squared_to(Vector2(creature.cell))<.000001:continue
		var cell:=Vector2i(roundi(pos.x),roundi(pos.y))
		var point:=Vector3(pos.x,.6 if creature.kind=="bat" else .18,pos.y)
		if (sim.fog_enabled and not sim.revealed.has(cell)) or not world.cam.is_position_in_frustum(point):continue
		var weight:=_world_audio_weight(point)
		if weight>.001:audible[i]={"cue":"bat_flight_loop" if creature.kind=="bat" else "slug_slide_loop","weight":weight,"position":world.cam.unproject_position(point)}
	for cue in CREATURE_LOOPS:
		var slots:Array=_creature_loop_slots[cue]
		var claimed:Dictionary={}
		for slot in slots:
			if audible.get(slot.actor,{}).get("cue","")==cue:claimed[slot.actor]=true
			elif float(slot.level)<=.001:slot.actor=-1
		var waiting:Array=[]
		for actor in audible:
			if not claimed.has(actor) and audible[actor].cue==cue:waiting.append(actor)
		waiting.sort_custom(func(a,b):
			var x:float=audible[a].weight
			var y:float=audible[b].weight
			return a<b if is_equal_approx(x,y) else x>y)
		for slot in slots:
			if slot.actor>=0 or waiting.is_empty():continue
			slot.actor=waiting.pop_front();claimed[slot.actor]=true
		var count:=0.
		for actor in claimed:count+=float(audible[actor].weight)
		var desired:=minf(.68,.57*sqrt(count))
		var previous:float=_machine_levels.get(cue,0.)
		var budget:=move_toward(previous,desired,maxf(0.,delta)*(5. if desired>previous else 6.))
		var raw_sum:=0.
		for slot in slots:
			var target:float=desired*float(audible[slot.actor].weight)/maxf(count,.001) if claimed.has(slot.actor) else 0.
			var level:float=slot.level
			slot.level=move_toward(level,target,maxf(0.,delta)*(5. if target>level else 6.))
			raw_sum+=float(slot.level)
		var limiter:=minf(1.,budget/maxf(raw_sum,.001))
		var actual:=0.
		for j in slots.size():
			var slot:Dictionary=slots[j]
			var voice:AudioStreamPlayer2D=slot.voice
			slot.level=float(slot.level)*limiter
			var active:bool=claimed.has(slot.actor)
			if active:_place_loop(voice,Vector2(audible[slot.actor].position),delta)
			voice.volume_db=-5.+linear_to_db(maxf(.001,float(slot.level)))
			if float(slot.level)<=.001:
				voice.stop()
				if not active:slot.actor=-1
			elif not voice.playing:
				voice.stream=_sound_bank.get_stream(cue)
				if voice.stream!=null:
					# Offset additional copies of the existing recording
					# so identical accents need not coincide.
					var phase:=0. if j==0 else fposmod(.31*float(j)+.09*float(posmod(hash(slot.actor),7)),maxf(.001,voice.stream.get_length()))
					voice.play(phase)
			actual+=float(slot.level)
		_machine_levels[cue]=actual

func _stop_creature_loop_audio()->void:
	for cue in _creature_loop_slots:
		for slot in _creature_loop_slots[cue]:
			slot.voice.stop();slot.actor=-1;slot.level=0.
		_machine_levels[cue]=0.

# Small industrial machines own actual surveyed world locations. Preserve
# the prior aggregate level, but distribute it over three bounded local
# voices; broad water/lava beds still use their one original spatial bed.
func _sync_environment_voices(delta:float)->void:
	if _sound_muted or current_id.is_empty() or not world.visible or paused or graphics_menu.visible or (_evacuation_dialog.visible or _name_dialog.visible) or _quit_dialog.visible or sim.finished or sim.failed:
		_stop_environment_audio()
		return
	var groups:=_environment_audio.sample(sim,world.cam)
	for cue in MineEnvironmentAudio.CUES:
		var rec:Dictionary=groups.get(cue,{})
		if _base_loop_slots.has(cue):
			_sync_base_loop(cue,rec,delta)
			continue
		var player:AudioStreamPlayer2D=_extra_machine_players[cue]
		var level:float=rec.get("level",0.0)
		if level>.001:_place_loop(player,rec.position,delta)
		_set_work_loop(cue,player,level,delta,-3.0)

func _sync_base_loop(cue:String,record:Dictionary,delta:float)->void:
	var audible:Dictionary=record.get("sites",{})
	var slots:Array=_base_loop_slots[cue]
	var claimed:Dictionary={}
	for slot in slots:
		if audible.has(slot.site):claimed[slot.site]=true
		elif float(slot.level)<=.001:slot.site=Simulation.NONE
	var waiting:Array=[]
	for site in audible:
		if not claimed.has(site):waiting.append(site)
	waiting.sort_custom(func(a,b):
		var x:float=audible[a].weight
		var y:float=audible[b].weight
		return (a.y<b.y or (a.y==b.y and a.x<b.x)) if is_equal_approx(x,y) else x>y)
	for slot in slots:
		if slot.site!=Simulation.NONE or waiting.is_empty():continue
		slot.site=waiting.pop_front();claimed[slot.site]=true
	var total:=0.
	for site in claimed:total+=float(audible[site].weight)
	var desired:float=record.get("level",0.) if total>.001 else 0.
	var previous:float=_machine_levels.get(cue,0.)
	var budget:=move_toward(previous,desired,maxf(0.,delta)*(5. if desired>previous else 6.))
	var raw_sum:=0.
	for slot in slots:
		var target:float=desired*float(audible[slot.site].weight)/maxf(total,.001) if claimed.has(slot.site) else 0.
		var level:float=slot.level
		slot.level=move_toward(level,target,maxf(0.,delta)*(5. if target>level else 6.))
		raw_sum+=float(slot.level)
	var limiter:=minf(1.,budget/maxf(raw_sum,.001))
	var actual:=0.
	for j in slots.size():
		var slot:Dictionary=slots[j]
		var voice:AudioStreamPlayer2D=slot.voice
		slot.level=float(slot.level)*limiter
		var active:bool=claimed.has(slot.site)
		if active:_place_loop(voice,Vector2(audible[slot.site].position),delta)
		voice.volume_db=-3.+linear_to_db(maxf(.001,float(slot.level)))
		if float(slot.level)<=.001:
			voice.stop()
			if not active:slot.site=Simulation.NONE
		elif not voice.playing:
			voice.stream=_sound_bank.get_stream(cue)
			if voice.stream!=null:
				var phase:=0. if j==0 else fposmod(.37*float(j)+.09*float(posmod(hash(slot.site),7)),maxf(.001,voice.stream.get_length()))
				voice.play(phase)
		actual+=float(slot.level)
	_machine_levels[cue]=actual

func _stop_environment_audio()->void:
	for cue in MineEnvironmentAudio.CUES:
		if _base_loop_slots.has(cue):
			for slot in _base_loop_slots[cue]:
				slot.voice.stop();slot.site=Simulation.NONE;slot.level=0.
		elif _extra_machine_players.has(cue):_extra_machine_players[cue].stop()
		_machine_levels[cue]=0.

func _attach_spatial_voice(voice: AudioStreamPlayer2D) -> void:
	# Projection onto the visible viewport preserves a readable stereo field
	# even when the strategy camera zooms high above the cavern.
	voice.bus=SFX_BUS
	voice.max_distance=10000.0
	voice.attenuation=0.0
	voice.panning_strength=.7
	add_child(voice)

func _place_loop(player: AudioStreamPlayer2D, sound_position: Vector2, delta: float) -> void:
	player.position=player.position.lerp(sound_position,1.0-exp(-maxf(delta,0.0)*9.0)) if player.playing else sound_position

func _set_work_loop(cue: String, player: AudioStreamPlayer2D, target: float, delta: float, offset: float) -> void:
	var level := float(_machine_levels.get(cue,0.0))
	level = move_toward(level,target,maxf(0.0,delta)*(5.0 if target>level else 6.0))
	_machine_levels[cue] = level
	player.volume_db = offset+linear_to_db(maxf(.001,level))
	if level <= .001:
		player.stop()
	elif not player.playing:
		_play_mine_sound(cue,player)

func _stop_work_audio() -> void:
	_drill_contact.stop()
	for slots in _drill_loop_slots.values():
		for slot in slots:
			slot.voice.stop()
			slot.worker=-1
			slot.target=Simulation.NONE
			slot.sample=""
			slot.level=0.0
	for slots in _engine_loop_slots.values():
		for slot in slots:
			slot.voice.stop()
			slot.voice.pitch_scale=1.
			slot.worker=-1
			slot.kind=""
			slot.level=0.
	_stop_tool_work_audio()
	_stop_creature_loop_audio()
	_stop_service_loop_audio()
	_stop_environment_audio()
	for voice in _drill_release_voices: voice.stop()
	_drill_contacts.clear()
	for voice in _step_voices: voice.stop()
	for voice in _resource_voices: voice.stop()
	for player in _extra_machine_players.values(): player.stop()
	_machine_levels.clear()
	_engine_travelled.clear()
	_engine_motion.clear()
	_engine_kinds.clear()
	_drill_level = 0.0
