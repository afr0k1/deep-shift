extends RefCounted

signal belt_course_completed(worker_index:int,level:int)
signal course_completed(index: int, role: String)
signal unit_upgrade_completed(cell:Vector2i, detail:String)
signal shield_exit_for_service(index: int, voluntary: bool)
signal worker_evacuated(index: int, cell: Vector2i)
signal worker_rescued(index:int, cell:Vector2i, by_water:bool)
signal reinforcement_arrived(port: Vector2i, bay: Vector2i, index: int)
signal ceiling_collapse(cell: Vector2i)
signal visible_landslide_impact(cell: Vector2i)
signal defense_freeze_started(cell: Vector2i)
signal rock_miner_tossed(monster_index: int, worker_index: int, origin: Vector2, landing: Vector2i)
signal defense_pusher_contact(worker_index: int, monster_index: int, distance: float)
signal defense_freeze_contact(worker_index: int, monster_index: int)
signal defense_store_struck(cell: Vector2i)
signal defense_alarm_changed(active: bool)
signal erosion_front_breached(cells: Array[Vector2i])
signal rockfall_warning_started(cell: Vector2i)
signal creature_audio_event(cue: String, cell: Vector2i)
# Dispatch is a simulation event, separate from repeating vocal/contact foley.
signal threat_dispatch(kind:String, cell:Vector2i, creature_kind:String, actor:Dictionary)
signal fence_contact(monster_index:int,cell:Vector2i)
signal bat_contact(flock_index:int,miner_index:int,panicked:bool)
signal spider_slipped(miner_index:int,cell:Vector2i)
signal ice_frightened(miner_index:int)
signal mechanism_audio_event(cue: String, cell: Vector2i)
signal vehicle_route_motion(index:int,kind:String)
signal vehicle_route_segment(index:int,kind:String,from:Vector2,to:Vector2)
signal pedestrian_route_motion(index:int,from:Vector2,to:Vector2)
signal truck_unloaded(index: int, units: Array, at: float)
signal carrier_transferred(index: int, shore: Vector2i, water: Vector2i)
signal staged_seam_yielded(cell: Vector2i, pile_cell: Vector2i, remaining: int)
signal sonic_repellent_activated(cell: Vector2i)
signal sonic_slug_retreated(cell: Vector2i)
signal excavation_sound(cue: String, cell: Vector2i)
signal crystal_excavated(cell: Vector2i)
signal depot_crystal_delivered(cell: Vector2i)
signal resource_handled(cue: String, cell: Vector2i)
signal construction_audio_event(cue: String, cell: Vector2i)
signal vehicle_teleported(cue: String, cell: Vector2i)
signal empty_vehicle_arrived(cell:Vector2i)
signal land_vehicle_arrived(index: int, cell: Vector2i)

const TRAINING_POWER_UPGRADE_GOAL := "upgraded_power_station"
const DIRECTIONS = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const WATER_RETURNABLE := {"rapid_rider":2,"cargo_carrier":4}
const INDEPENDENT_VEHICLE_COSTS := {"small_digger":1,"small_truck":2,"tunnel_scout":3,"loader_dozer":4,"granite_grinder":3,"chrome_crusher":5,"large_laser_cutter":4,"small_laser_cutter":3}
const INDEPENDENT_SUPER_KINDS := ["loader_dozer","granite_grinder","chrome_crusher","large_laser_cutter"]
const INDEPENDENT_VEHICLE_TOOL_KINDS := {"vehicle_empty_scout":"hover_scout","vehicle_empty_digger":"small_digger","vehicle_empty_truck":"small_truck","vehicle_empty_tunnel":"tunnel_scout","vehicle_empty_dozer":"loader_dozer","vehicle_empty_grinder":"granite_grinder","vehicle_empty_chrome":"chrome_crusher","vehicle_empty_large_cutter":"large_laser_cutter","vehicle_empty_small_cutter":"small_laser_cutter","vehicle_empty_rider":"rapid_rider","vehicle_empty_carrier":"cargo_carrier"}
const RETURNABLE := {"small_digger":1,"granite_grinder":2,"small_truck":2,"hover_scout":1,"loader_dozer":4,"chrome_crusher":5,"small_laser_cutter":3,"large_laser_cutter":4}
const PARKABLE := ["small_digger", "granite_grinder", "small_truck", "hover_scout", "loader_dozer", "tunnel_scout"]
const CARRIER_PAYLOADS := ["small_digger", "small_truck"]
const NONE = Vector2i(-1, -1)
const STEP = 1.0 / 30.0
const DrillRelay := preload("res://missions/drill_relay.gd")
const PcTempo := preload("res://game/pc_tempo.gd")
const CONSTRUCTION_SETDOWN_SECONDS := 0.34
const MAX_ELAPSED_TICKS := 946080000
const SPEED = 3.2
const DIG_TIME = 1.25
const TILES = {"#":"wall", "D":"dirt", "C":"crystal", "O":"ore", ".":"floor", "W":"floor", "B":"base",
	"N":"floor", "H":"hard_rock", "S":"solid_rock", "L":"lava", "R":"floor", "~":"water", "A":"water", "E":"floor", "M":"floor", "*":"floor", "U":"floor", "Y":"floor"}
const BUILDINGS = {"power_station":"Электростанция", "teleport_pad":"Телеплощадка",
	"support_station":"Станция жизнеобеспечения", "docks":"Доки", "upgrade_station":"Станция улучшений", "ore_refinery":"Переработчик руды", "geological_center":"Геологический центр", "mining_laser":"Стационарный горный лазер", "super_teleport":"Супертелепорт", "energy_fence":"Энергетическое ограждение"}
# Only declarative one-cell footprints; oriented Docks are handled separately.
const SINGLE_CELL_PLACEMENT := ["road", "teleport_pad", "power_station", "support_station",
	"upgrade_station", "ore_refinery", "geological_center", "mining_laser", "super_teleport", "energy_fence"]
const BUILD_ORE = 2
const BUILD_CRYSTALS = 1
const VEHICLE_SPEED = 4.2
const HEAVY_DRILL_KINDS := ["granite_grinder", "chrome_crusher"]
const HEAVY_DRILL_COST := 20
# Original PC configuration describes different wall-work constants. We
# use a fixed seven-unit pulse in Deep Shift instead of inheriting the
# retail frame-dependent elapsed-time quirk. Values are relative work,
# not a claim about exact retail clicks at any frame rate.
const MOBILE_MINING_RESISTANCE := {
	"small_laser_cutter":{"dirt":6.0,"wall":14.0,"hard_rock":200.0},
	"large_laser_cutter":{"dirt":7.0,"wall":11.0,"hard_rock":150.0},
	"chrome_crusher":{"dirt":3.5,"wall":7.0,"hard_rock":10.5},
}
const MOBILE_MINING_PULSE_WORK := 7.0
const VEHICLE_DRILL_KIT_KINDS := ["small_digger", "small_truck", "granite_grinder", "chrome_crusher"]
const VEHICLE_DIG_TIME = 0.6
const GRINDER_SPEED = 2.5
const TRUCK_SPEED = 3.7
const SCOUT_SPEED = 5.2
const TUNNEL_SCOUT_SPEED = 5.8
const TRUCK_CAPACITY = 3
const UPGRADED_TRUCK_CAPACITY = 6
# Authored pacing, not a measured retail duration. The 1999 Collect activity
# owns its cargo before it waits. 12 sim ticks at the normal .8 game clock
# gives the truck half a second on screen to settle before driving off.
const TRUCK_COLLECT_TICKS := 12
const VEHICLE_UPGRADE_TIME = 2.5
const LARGE_CUTTER_SCANNER_COST := 5
const LARGE_CUTTER_SCANNER_RADIUS := 5
const GRINDER_HARD_DIG_TIME = 0.25
const SPIDER_STUN_SECONDS = 0.45
const PUSHER_RECOVERY := .63
const ROCK_TOSS_RECOVERY := .56
const MONSTER_SPEED = 1.55
const ICE_MONSTER_SPEED = 1.8
const SLUG_SPEED = 1.15
const BAT_SPEED = 2.4
const BAT_PATROL_RADIUS = 5
const BAT_SCARE_SECONDS = 0.6
const BAT_CONTACT_COOLDOWN = 3.0
const BAT_FOLLOW_SECONDS = 2.1
const ICE_PANIC_SECONDS = 1.1
# Rocky Horror: one authored Emerge-map encounter in the northern gallery.
const ROCK_EMERGE_WALL := Vector2i(8,3)
const ROCK_EMERGE_LANDING := Vector2i(8,4)
const ROCK_EMERGE_SECONDS := 2.4
const ROCK_EMERGE_RELEASE_AT := 1.78
const ROCK_WALL_RETURN_SECONDS := 1.15
const ROCK_STAMP_SECONDS := 1.65
const ROCK_STAMP_CONTACT_AT := 1.0
const ROCK_STORE_STRIKE_SECONDS = .72
const ROCK_STORE_CONTACT_AT = .30
const ICE_MEAL_SECONDS = .90
const ICE_MEAL_CRUNCH_AT = .36
const MONSTER_RETRY_DELAY = 6.0

var width := 0
var height := 0
var cells: Dictionary = {}
var base := NONE
var workers: Array[Dictionary] = []
var queued: Array[Vector2i] = []
var roads: Dictionary = {}
var erosion_cracks: Dictionary = {}
var _erosion_cells: Array[Vector2i] = []
var _erosion_age: Dictionary = {}
var _erosion_bonus_cells: Dictionary = {}
var _erosion_seconds := 5.0
var _erosion_road_bonus := 3.0
var revealed: Dictionary = {}
var fog_enabled := false
var structures: Dictionary = {}
var delivered_crystals := 0
var truck_delivered := 0
var truck_delivery_goal := 0
var require_building := ""
var require_vehicle := false
var required_vehicle_kind := ""
var allowed_modes: Array = []
var classic_power := false
var staged_build := false
var collect_piles := false
var auto_collect := true
var resource_priority: Dictionary = {"first":"map","crystal_enabled":true,"ore_enabled":true}
var share_builder_with_collection := false
var job_order: Array[String] = ["dig", "clear", "build", "haul"]
var piles: Dictionary = {}
var priority_order: Array[Vector2i] = []
var _paused_piles: Dictionary = {}
var construction_sites: Dictionary = {}
var _connected: Dictionary = {}
var require_road := false
var require_blast := false
var recover_cell := NONE
var recover_to_base := false
var recovered_vehicle := false
var hq_cell := NONE
var recovered_hq := false
var blast_count := 0
var blast_cells: Dictionary = {}
var require_landslide_clear := false
var oxygen_remaining := -1.0
var oxygen_economy := false
var oxygen_capacity := -1.0
var failed := false
var rescue_goal := 0
var water_rescue_goal := 0
var water_rescued := 0
var rescued := 0
var stranded: Array[Vector2i] = []
var spiders: Array[Vector2i] = []
var monsters: Array[Dictionary] = []
var monster_goal := 0
var monster_kind := "rock"
var monsters_repelled := 0
var _monster_delay := 5.0
var slug_drains: Dictionary = {}
var _slug_drain_seconds := 5.0
var _landslide_fired := false
var crystals := 0
var ore := 0
var studs := 0
var battery_mode := false
var station_charge: Dictionary = {}
var spent_at_station: Dictionary = {}
var discharged_crystals := 0
var recharge_cells: Array[Vector2i] = []
var charge_seconds := 20.0
var recharge_seconds := 1.5
var goal := 10
var stored_crystal_goal := false
var finished := false
var message := ""
var reinforced_walls: Dictionary = {}
var collapse_sources: Dictionary = {}
var ceiling_hazards: Dictionary = {}
var rubble_depth: Dictionary = {}
var staged_seams: Dictionary = {}
var excavation_rubble := false
var strict_repair := false
var strict_driver := false
var strict_sailor := false
var strict_tools := false
var docks_footprint_enabled := false
var shield_enabled := false
var defense_alert_enabled := false
var defense_alert_active := false
var strict_explosives_training := false
var reinforcements_enabled := false
var pending_reinforcement: Dictionary = {}
var population_slug: Dictionary = {}
var stock_slug: Dictionary = {}
var stock_lava_ambushes: Array[Dictionary] = []
var vehicle_parking := false
var parked_vehicles: Dictionary = {}
var cargo_carrier_cell := NONE
var cargo_carrier_recovered := false
var move_goal_cell := NONE
var move_goal_reached := false
var required_tools: Array[String] = []
var _starting_tools: Array[String] = []
var _landslide_source := NONE
var _landslide_cell := NONE
var _clock := 0.0
var elapsed_ticks := 0
var assisted_drill_work: Dictionary = {}
var mobile_mining_work: Dictionary = {}
var work_tempo := PcTempo.LEGACY
const CONSTRUCTION_BARRIER_COUNT:=2
const SITE_BARRIER_META:=&"site_barriers_enabled"
var food_enabled := false
var food_seconds := 120.0
var _dirty := true
# Transient, UI-only: runtime metadata never enters old mission-save schemas.
const RECLAIM_PREVIEW_META := &"field_road_reclaim_preview"

func set_drill_relay(enabled: bool, classic:=false) -> void:
	if enabled:
		set_meta(&"drill_relay", "classic" if classic else "practice")
	elif has_meta(&"drill_relay"):
		remove_meta(&"drill_relay")

func classic_drill_relay()->bool:
	return get_meta(&"drill_relay","")=="classic"

# Authored geology is not transient save state. A breached tile and its remaining
# layers ARE saved, so loading a cleared gallery cannot regenerate a deposit.
func set_excavation_deposits(points:Array)->void:
	set_meta(&"excavation_deposits",points.duplicate())

func _loose_mineral_message(kind: String) -> String:
	var found := "Энергокристалл найден." if kind == "crystal" else "Руда добыта."
	if not auto_collect:
		return found + " Автосбор выключен."
	if not resource_priority.get(kind + "_enabled", true):
		return found + " Автосбор этого ресурса выключен."
	return found

func _leaves_rubble(point:Vector2i)->bool:
	return excavation_rubble or point in get_meta(&"excavation_deposits",[])

func set_site_barriers(enabled:bool)->void:
	if enabled:set_meta(SITE_BARRIER_META,true)
	elif has_meta(SITE_BARRIER_META):remove_meta(SITE_BARRIER_META)

func set_classic_grinder_delivery(enabled:bool)->void:
	if enabled:set_meta(&"classic_grinder_delivery",true)
	elif has_meta(&"classic_grinder_delivery"):remove_meta(&"classic_grinder_delivery")

func classic_grinder_delivery()->bool:
	return has_meta(&"classic_grinder_delivery")

func set_classic_digger_upgrades(enabled:bool)->void:
	if enabled:set_meta(&"classic_digger_upgrades",true)
	elif has_meta(&"classic_digger_upgrades"):remove_meta(&"classic_digger_upgrades")

func classic_digger_upgrades()->bool:
	return has_meta(&"classic_digger_upgrades")

func set_classic_truck_upgrades(enabled:bool)->void:
	if enabled:set_meta(&"classic_truck_upgrades",true)
	elif has_meta(&"classic_truck_upgrades"):remove_meta(&"classic_truck_upgrades")

func classic_truck_upgrades()->bool:
	return has_meta(&"classic_truck_upgrades")

func set_classic_hover_upgrades(enabled:bool)->void:
	if enabled:set_meta(&"classic_hover_upgrades",true)
	elif has_meta(&"classic_hover_upgrades"):remove_meta(&"classic_hover_upgrades")

func classic_hover_upgrades()->bool:
	return has_meta(&"classic_hover_upgrades")

func set_classic_dozer_upgrades(enabled:bool)->void:
	if enabled:set_meta(&"classic_dozer_upgrades",true)
	elif has_meta(&"classic_dozer_upgrades"):remove_meta(&"classic_dozer_upgrades")

func classic_dozer_upgrades()->bool:
	return has_meta(&"classic_dozer_upgrades")

func set_classic_dozer_engine(enabled:bool)->void:
	if enabled:set_meta(&"classic_dozer_engine",true)
	elif has_meta(&"classic_dozer_engine"):remove_meta(&"classic_dozer_engine")

func classic_dozer_engine()->bool:
	return has_meta(&"classic_dozer_engine")

func set_classic_dozer_cargo(enabled:bool)->void:
	if enabled:set_meta(&"classic_dozer_cargo",true)
	elif has_meta(&"classic_dozer_cargo"):remove_meta(&"classic_dozer_cargo")

func classic_dozer_cargo()->bool:
	return has_meta(&"classic_dozer_cargo")

func set_classic_building_return(enabled:bool)->void:
	if enabled:set_meta(&"classic_building_return",true)
	elif has_meta(&"classic_building_return"):remove_meta(&"classic_building_return")

func classic_building_return()->bool:
	return has_meta(&"classic_building_return")

func set_classic_bat_drop(enabled:bool)->void:
	if enabled:set_meta(&"classic_bat_drop",true)
	elif has_meta(&"classic_bat_drop"):remove_meta(&"classic_bat_drop")

func classic_bat_drop()->bool:
	return has_meta(&"classic_bat_drop")

func set_classic_bat_panic(enabled:bool)->void:
	if enabled:set_meta(&"classic_bat_panic",true)
	elif has_meta(&"classic_bat_panic"):remove_meta(&"classic_bat_panic")

func classic_bat_panic()->bool:
	return has_meta(&"classic_bat_panic")

func set_classic_spider_slip(enabled:bool)->void:
	if enabled:set_meta(&"classic_spider_slip",true)
	elif has_meta(&"classic_spider_slip"):remove_meta(&"classic_spider_slip")

func classic_spider_slip()->bool:
	return has_meta(&"classic_spider_slip")

func set_classic_ice_drop(enabled:bool)->void:
	if enabled:set_meta(&"classic_ice_drop",true)
	elif has_meta(&"classic_ice_drop"):remove_meta(&"classic_ice_drop")

func classic_ice_drop()->bool:
	return has_meta(&"classic_ice_drop")

func set_classic_ice_meal(enabled:bool)->void:
	if enabled:set_meta(&"classic_ice_meal",true)
	elif has_meta(&"classic_ice_meal"):remove_meta(&"classic_ice_meal")

func classic_ice_meal()->bool:
	return has_meta(&"classic_ice_meal")

func set_classic_rock_meal(enabled:bool)->void:
	if enabled:set_meta(&"classic_rock_meal",true)
	elif has_meta(&"classic_rock_meal"):remove_meta(&"classic_rock_meal")

func classic_rock_meal()->bool:
	return has_meta(&"classic_rock_meal")

func set_classic_lava_meal(enabled:bool)->void:
	if enabled:set_meta(&"classic_lava_meal",true)
	elif has_meta(&"classic_lava_meal"):remove_meta(&"classic_lava_meal")

func classic_lava_meal()->bool:
	return has_meta(&"classic_lava_meal")

func set_classic_road_stamp(enabled:bool)->void:
	if enabled:set_meta(&"classic_road_stamp",true)
	elif has_meta(&"classic_road_stamp"):remove_meta(&"classic_road_stamp")

func classic_road_stamp()->bool:
	return has_meta(&"classic_road_stamp")

func set_classic_all_rock_stamps(enabled:bool)->void:
	if enabled:set_meta(&"classic_all_rock_stamps",true)
	elif has_meta(&"classic_all_rock_stamps"):remove_meta(&"classic_all_rock_stamps")

func classic_all_rock_stamps()->bool:
	return has_meta(&"classic_all_rock_stamps")

func set_rock_wall_emergence(status:String)->void:
	if not status.is_empty():set_meta(&"rock_wall_emergence",status)
	elif has_meta(&"rock_wall_emergence"):remove_meta(&"rock_wall_emergence")

func rock_wall_emergence()->String:
	return str(get_meta(&"rock_wall_emergence",""))

func set_classic_store_strike(enabled:bool)->void:
	if enabled:set_meta(&"classic_store_strike",true)
	elif has_meta(&"classic_store_strike"):remove_meta(&"classic_store_strike")

func classic_store_strike()->bool:
	return has_meta(&"classic_store_strike")

func pusher_available()->bool:
	return defense_alert_enabled and (classic_store_strike() or bool(resource_priority.get("field_pusher",false)))

func freezer_available()->bool:
	return defense_alert_enabled and not bool(resource_priority.get("field_alarm_only",false))


# Exact ore-based M02 and M24 purchase recipes, not original retail costs claimed
# for our authored campaign. Never refund a stud-paid or preplaced building.
static func building_return_terms(kind:String,classic:bool=false)->Vector2i:
	if classic:
		match kind:
			"teleport_pad":return Vector2i(8,0)
			"power_station":return Vector2i(12,2)
			_:return Vector2i.ZERO
	match kind:
		"power_station","support_station","teleport_pad":return Vector2i(2,1)
		"upgrade_station","ore_refinery":return Vector2i(20,3)
		"geological_center":return Vector2i(15,3)
		"mining_laser":return Vector2i(15,1)
		"super_teleport":return Vector2i(20,2)
		"docks":return Vector2i(8,1)
		_:return Vector2i.ZERO

# Separate paid-receipt capability. Do not opt another mission into the
# older classic_building_return power-generation policy.
func field_building_return()->bool:
	return bool(resource_priority.get("field_building_return",false))

static func field_building_return_terms(kind:String,record:Dictionary)->Vector2i:
	if kind=="support_station" and record.has("support_facing"):return Vector2i(15,3)
	return building_return_terms(kind,false)

func building_return_value(cell:Vector2i)->Vector2i:
	if not classic_building_return() and not field_building_return():return Vector2i.ZERO
	return structures.get(cell,{}).get("building_paid",Vector2i.ZERO)

func _building_return_footprint(cell:Vector2i,building:Dictionary)->Array[Vector2i]:
	var occupied:Array[Vector2i]=[cell]
	if building.has("pad_facing"):occupied.append(cell+building.pad_facing)
	if building.has("support_facing"):occupied.append(cell+building.support_facing)
	if building.has("geo_facing"):occupied.append(cell+building.geo_facing)
	if building.has("refinery_facing"):occupied.append(cell-building.refinery_facing)
	if building.has("super_facing"):occupied.append(cell+super_side(building.super_facing))
	if building.has("full_power_facing"):
		occupied.append(cell+super_side(building.full_power_facing))
		occupied.append(cell+building.full_power_facing)
	if building.has("plant_facing"):occupied.append_array(experimental_plant_body(cell,building.plant_facing))
	if building.has("workshop_facing"):occupied.append(cell+building.workshop_facing)
	return occupied

func building_return_error(cell:Vector2i)->String:
	var paid:=building_return_value(cell)
	if paid==Vector2i.ZERO or finished or failed:return "Эта постройка не имеет оплаченного возврата."
	if fog_enabled and not revealed.has(cell):return "Площадка ещё не разведана."
	var b:Dictionary=structures[cell]
	if int(b.get("auto_refine_ore",0))>0:return "Сначала закончите переработку руды."
	if slug_drains.has(cell) or station_charge.has(cell) or spent_at_station.has(cell) or pending_reinforcement.get("cell",NONE)==cell:return "Сначала освободите работающий механизм."
	if piles.has(cell) or construction_sites.has(cell) or parked_vehicles.has(cell) or cells.get(cell)!="floor":return "Освободите пол для возвращаемых материалов."
	if parked_vehicles.values().any(func(rig):return rig.get("dock_origin",NONE)==cell):return "Сначала верните или освободите катер в доках."
	var occupied:=_building_return_footprint(cell,b)
	for w in workers:
		if w.state=="evacuated":continue
		if w.cell in occupied or occupied.has(w.target) or occupied.has(w.boarding_cell) or occupied.has(w.supply_site) or occupied.has(w.pile_cell) or w.path.any(func(p):return occupied.has(p)) or w.ferry_dock==cell:
			return "Освободите площадку и завершите обслуживание."
	return ""

func request_return_building(cell:Vector2i)->bool:
	var reason:=building_return_error(cell)
	if not reason.is_empty():
		message=reason
		return false
	var paid:=building_return_value(cell)
	_erase_pending_repair(cell)
	structures.erase(cell)
	piles[cell]={"ore":paid.x,"crystal":paid.y}
	if paid.y>0:piles[cell]["return_crystal"]=paid.y
	_dirty=true
	_update_power()
	_check_objective()
	message="Здание возвращено. Соберите оставленные материалы."
	vehicle_teleported.emit("teleport_depart",cell)
	return true

func dozer_has_cargo_kit(w:Dictionary)->bool:
	return classic_dozer_cargo() and w.vehicle=="loader_dozer" and w.get("vehicle_upgraded",false)

func _classic_heavy_structure_specs()->Array:
	return [["tool_store",1,"powered","Склад"],["teleport_pad",1,"powered","Телеплощадка I"],["power_station",1,"powered","Электростанция"],["support_station",2,"powered","Станция воздуха II"]]

func _classic_heavy_dependencies()->bool:
	return _dependency_specs_met(_classic_heavy_structure_specs())

func load_mission(data: Dictionary) -> void:
	share_builder_with_collection = data.get("share_builder_with_collection",false)
	set_classic_grinder_delivery(data.get("classic_grinder_delivery",false))
	set_classic_digger_upgrades(data.get("classic_digger_upgrades",false))
	set_classic_truck_upgrades(data.get("classic_truck_upgrades",false))
	set_classic_hover_upgrades(data.get("classic_hover_upgrades",false))
	set_classic_dozer_upgrades(data.get("classic_dozer_upgrades",false))
	set_classic_dozer_engine(data.get("classic_dozer_engine",false))
	set_classic_dozer_cargo(data.get("classic_dozer_cargo",false))
	set_classic_building_return(data.get("classic_building_return",false))
	set_classic_bat_drop(data.get("classic_bat_drop",false))
	set_classic_bat_panic(data.get("classic_bat_panic",false))
	set_classic_spider_slip(data.get("classic_spider_slip",false))
	set_classic_ice_drop(data.get("classic_ice_drop",false))
	set_classic_ice_meal(data.get("classic_ice_meal",false))
	set_classic_rock_meal(data.get("classic_rock_meal",false))
	set_classic_lava_meal(data.get("classic_lava_meal",false))
	set_classic_store_strike(data.get("classic_store_strike",false))
	set_rock_wall_emergence("pending" if data.get("rock_wall_emergence",false) else "")
	set_classic_road_stamp(data.get("classic_road_stamp",false))
	set_classic_all_rock_stamps(data.get("classic_all_rock_stamps",false))
	set_site_barriers(data.get("construction_barrier_delivery",false))
	set_drill_relay(data.get("drill_relay", false),data.get("classic_drill_relay",false))
	_set_stored_reserve_enabled(false)
	var rows: Array = data.rows
	assisted_drill_work.clear()
	mobile_mining_work.clear()
	work_tempo = clampi(int(data.get("work_tempo",PcTempo.LEGACY)),PcTempo.LEGACY,PcTempo.HOT_STUFF_HEAVY)
	height = rows.size()
	width = rows[0].length()
	cells.clear()
	workers.clear()
	queued.clear()
	base = NONE
	roads.clear()
	erosion_cracks.clear()
	_erosion_cells.clear()
	_erosion_age.clear()
	_erosion_bonus_cells.clear()
	_erosion_seconds = maxf(STEP, float(data.get("erosion_seconds", 5.0)))
	_erosion_road_bonus = maxf(0.0, float(data.get("erosion_road_bonus", 3.0)))
	structures.clear()
	delivered_crystals = 0
	truck_delivered = 0
	truck_delivery_goal = int(data.get("truck_delivery_goal", 0))
	crystals = int(data.get("crystals", 0))
	ore = int(data.get("ore", 0))
	studs = maxi(0, int(data.get("studs", 0)))
	battery_mode = bool(data.get("battery_mode", false))
	station_charge.clear()
	spent_at_station.clear()
	discharged_crystals = maxi(0, int(data.get("discharged_crystals", 0)))
	recharge_cells.clear()
	charge_seconds = maxf(STEP, float(data.get("charge_seconds", 20.0)))
	recharge_seconds = maxf(STEP, float(data.get("recharge_seconds", 1.5)))
	require_building = str(data.get("require_building", ""))
	require_vehicle = bool(data.get("require_vehicle", false))
	required_vehicle_kind = str(data.get("required_vehicle_kind", ""))
	allowed_modes = Array(data.get("allowed_modes", []))
	reinforced_walls.clear()
	collapse_sources.clear()
	ceiling_hazards.clear()
	rubble_depth.clear()
	staged_seams.clear()
	excavation_rubble = bool(data.get("excavation_rubble", false))
	set_excavation_deposits(data.get("excavation_deposits",[]))
	strict_repair = bool(data.get("strict_repair", false))
	strict_driver = bool(data.get("strict_driver", false))
	strict_sailor = bool(data.get("strict_sailor", false))
	strict_tools = bool(data.get("strict_tools", false))
	docks_footprint_enabled = bool(data.get("docks_footprint_enabled", false))
	shield_enabled = bool(data.get("shield_enabled", false))
	defense_alert_enabled = bool(data.get("defense_alert_enabled", false))
	defense_alert_active = false
	strict_explosives_training = bool(data.get("strict_explosives_training", false))
	reinforcements_enabled = bool(data.get("reinforcements_enabled", false))
	pending_reinforcement.clear()
	population_slug.clear()
	stock_slug.clear()
	stock_lava_ambushes.clear()
	vehicle_parking = bool(data.get("vehicle_parking", false))
	parked_vehicles.clear()
	cargo_carrier_cell = NONE
	cargo_carrier_recovered = false
	move_goal_cell = data.get("move_goal_cell", NONE)
	move_goal_reached = false
	required_tools.clear()
	for tool in data.get("required_tools", []):
		if tool is String and tool in ["drill", "shovel", "hammer", "freezer"] and not required_tools.has(tool):
			required_tools.append(tool)
	_starting_tools.clear()
	for tool in data.get("starting_tools", ["drill"] if strict_tools else []):
		if tool is String and tool in ["drill", "shovel", "hammer", "freezer"] and not _starting_tools.has(tool):
			_starting_tools.append(tool)
	_landslide_source = data.get("landslide_source", NONE)
	_landslide_cell = data.get("landslide_cell", NONE)
	_landslide_fired = false
	classic_power = bool(data.get("classic_power", false))
	staged_build = bool(data.get("staged_build", false))
	collect_piles = bool(data.get("collect_piles", false))
	auto_collect = bool(data.get("auto_collect", true))
	resource_priority = {"first":"map","crystal_enabled":true,"ore_enabled":true}
	if collect_piles and bool(data.get("battery_mode",false)) and bool(data.get("field_building_return",false)):resource_priority["field_building_return"]=true
	if strict_tools and bool(data.get("auto_field_tools",false)):resource_priority["auto_field_tools"]=true
	if automatic_field_tools() and bool(data.get("field_belt",false)):resource_priority["field_belt"]=true
	if bool(data.get("voluntary_evacuation",false)):resource_priority["voluntary_evacuation"]=true
	if defense_alert_enabled and bool(data.get("field_defense",false)):resource_priority["field_defense"]=true
	if defense_alert_enabled and bool(data.get("field_alarm_only",false)):resource_priority["field_alarm_only"]=true
	if resource_priority.get("field_defense",false) and bool(data.get("field_pusher",false)):resource_priority["field_pusher"]=true
	if resource_priority.get("field_defense",false) and bool(data.get("field_guard_duty",false)):resource_priority["field_guard_duty"]=true
	job_order.assign(["dig", "clear", "build", "haul"])
	piles.clear()
	priority_order.clear()
	_paused_piles.clear()
	construction_sites.clear()
	require_road = bool(data.get("require_road", false))
	require_blast = bool(data.get("require_blast", false))
	recover_cell = data.get("recover_cell", NONE)
	recover_to_base = bool(data.get("recover_to_base", false))
	recovered_vehicle = false
	hq_cell = data.get("hq_cell", NONE)
	recovered_hq = false
	blast_count = 0
	blast_cells.clear()
	require_landslide_clear = bool(data.get("require_landslide_clear", false))
	oxygen_remaining = float(data.get("oxygen_seconds", -1.0))
	oxygen_economy = bool(data.get("oxygen_economy", false)) and oxygen_remaining > 0.0
	oxygen_capacity = oxygen_remaining if oxygen_economy else -1.0
	failed = false
	rescue_goal = int(data.get("rescue_goal", 0))
	water_rescue_goal = int(data.get("water_rescue_goal", 0))
	water_rescued = 0
	rescued = 0
	stranded.clear()
	spiders.clear()
	monsters.clear()
	monster_goal = int(data.get("monster_goal", 0))
	var configured_kind := str(data.get("monster_kind", "rock"))
	monster_kind = configured_kind if configured_kind in ["ice", "lava"] else "rock"
	monsters_repelled = 0
	_monster_delay = maxf(0.0, float(data.get("monster_delay", 5.0)))
	slug_drains.clear()
	_slug_drain_seconds = maxf(STEP, float(data.get("slug_drain_seconds", 5.0)))
	goal = int(data.get("goal", 10))
	stored_crystal_goal = bool(data.get("stored_crystal_goal", false))
	finished = false
	_clock = 0.0
	elapsed_ticks = 0
	food_enabled = bool(data.get("food_enabled", false))
	food_seconds = clampf(float(data.get("food_seconds", 120.0)), 2.0, 3600.0)
	_dirty = true
	for y in range(height):
		assert(rows[y].length() == width)
		for x in range(width):
			var p := Vector2i(x, y)
			var ch: String = rows[y][x]
			cells[p] = TILES[ch]
			if ch == "B":
				base = p
			elif ch == "E":
				_erosion_cells.append(p)
			elif ch == "R":
				roads[p] = false
			elif ch == "W":
				_add_worker(p)
			elif ch == "N":
				stranded.append(p)
			elif ch == "*" and collect_piles:
				piles[p] = {"ore": 0, "crystal": 1}
			elif ch in ["M", "U", "Y"]:
				var kind: String = {"M": monster_kind, "U": "slug", "Y": "bat"}[ch]
				monsters.append({"kind": kind, "den": p, "cell": p, "pos": Vector2(p), "state": "warning",
					"warning": _monster_delay, "repelled": false, "next": NONE})
	var slug_den: Vector2i = data.get("population_slug_den", NONE)
	if cells.get(slug_den, "") == "floor" and not monsters.any(func(m): return m.den == slug_den):
		var cadence := maxf(STEP, float(data.get("population_slug_cadence", 1.0)))
		var roll_seed: int = int(data.population_slug_seed) if data.has("population_slug_seed") else randi_range(1, 2147483646)
		population_slug = {"den":slug_den, "cadence":cadence, "remaining":cadence,
			"rng":clampi(roll_seed, 1, 2147483646)}
	var ambush_dens := {}
	for entry in data.get("stock_lava_ambushes", []):
		var den: Vector2i = entry.get("den", NONE)
		var threshold := int(entry.get("threshold", 0))
		if threshold < 1 or threshold > 10000 or stock_lava_ambushes.size() >= 32 or ambush_dens.has(den) or not cells.get(den, "") in ["floor", "lava"] or monsters.any(func(m): return m.den == den):
			continue
		ambush_dens[den] = true
		stock_lava_ambushes.append({"threshold":threshold,"den":den,"warning":clampf(float(entry.get("warning", 1.5)),0.0,60.0),"triggered":false})
	for point in data.get("staged_seams", []):
		if point is Vector2i and cells.get(point, "") == "ore":
			staged_seams[point] = 4
	var stock_dens: Array[Vector2i] = []
	for den in data.get("stock_slug_dens", []):
		if den is Vector2i and stock_dens.size() < 32 and den != population_slug.get("den", NONE) and not stock_dens.has(den) and cells.get(den, "") == "floor" and not monsters.any(func(m): return m.den == den):
			stock_dens.append(den)
	if not stock_dens.is_empty():
		var cadence := clampf(float(data.get("stock_slug_cadence", 1.0)), STEP, 60.0)
		var seed_value := int(data.stock_slug_seed) if data.has("stock_slug_seed") else randi_range(1, 2147483646)
		stock_slug = {"dens":stock_dens,"cadence":cadence,"remaining":cadence,
			"rng":clampi(seed_value, 1, 2147483646),"air_reference":oxygen_remaining}
	if collect_piles:
		for entry in data.get("initial_piles", []):
			var cell: Vector2i = entry.get("cell", NONE)
			if cells.get(cell, "") != "floor":
				continue
			var pile_ore := maxi(0, int(entry.get("ore", 0)))
			var pile_crystal := maxi(0, int(entry.get("crystal", 0)))
			if pile_ore + pile_crystal > 0:
				piles[cell] = {"ore": pile_ore, "crystal": pile_crystal}
	if battery_mode:
		for cell in data.get("recharge_cells", []):
			if cell is Vector2i and cells.get(cell, "") == "floor" and not _erosion_cells.has(cell) and not recharge_cells.has(cell):
				recharge_cells.append(cell)
	for entry in data.get("ceiling_hazards", []):
		var target: Vector2i = entry.get("target", NONE)
		var support: Vector2i = entry.get("support", NONE)
		if cells.get(target, "") != "floor":
			continue
		if support != NONE and ((support - target).length_squared() != 1 or not cells.get(support, "") in ["dirt","wall", "hard_rock", "ore", "crystal"]):
			continue
		var delay := maxf(STEP, float(entry.get("delay", 5.0)))
		ceiling_hazards[target] = {"remaining": delay, "warning": false,
			"warning_seconds": clampf(float(entry.get("warning", 1.0)), STEP, delay),
			"done": false, "support": support, "damage": clampi(int(entry.get("damage", 0)), 0, 100)}
	for entry in data.get("collapse_sources", []):
		var source: Vector2i = entry.get("source", NONE)
		var target: Vector2i = entry.get("target", NONE)
		if not cells.get(source, "") in ["dirt","wall", "hard_rock", "ore", "crystal"] or cells.get(target, "") != "floor" or (source - target).length_squared() > 2:
			continue
		var interval := maxf(1.05, float(entry.get("interval", 8.0)))
		collapse_sources[source] = {"target": target, "remaining": maxf(STEP, float(entry.get("delay", interval))),
			"interval": interval, "bursts": maxi(0, int(entry.get("bursts", 2))), "warning": false}
		if int(entry.get("damage", 0)) > 0:
			collapse_sources[source]["damage"] = clampi(int(entry.damage), 1, 100)
	assert(base != NONE and not workers.is_empty())
	if data.get("tool_belt_practice", false):
		for worker in workers:
			worker["belt_level"] = 0
	var carrier: Vector2i = data.get("cargo_carrier_cell", NONE)
	if cells.get(carrier, "") == "water":
		cargo_carrier_cell = carrier

	for entry in data.get("parked_vehicles", []):
		var cell: Vector2i = entry.get("cell", NONE)
		var kind: String = entry.get("kind", "")
		if (kind not in PARKABLE and not (has_meta(&"drill_relay") and kind == "chrome_crusher" and cell == (DrillRelay.CLASSIC_CRUSHER if classic_drill_relay() else DrillRelay.CRUSHER))) or cells.get(cell, "") != "floor" or _erosion_cells.has(cell) or recharge_cells.has(cell) or workers.any(func(w): return w.cell == cell):
			continue
		parked_vehicles[cell] = {"kind":kind,"upgraded":bool(entry.get("upgraded", false)) and kind in VEHICLE_DRILL_KIT_KINDS}
		vehicle_parking = true
	var starting: String = data.get("starting_vehicle", "")
	var starting_worker := int(data.get("starting_vehicle_worker", 0))
	if starting in PARKABLE and starting_worker >= 0 and starting_worker < workers.size():
		workers[starting_worker].vehicle = starting
		workers[starting_worker]["pilot" if starting == "tunnel_scout" else "driver"] = true
		vehicle_parking = true

	var spider_cell: Vector2i = data.get("spider_cell", NONE)
	if cells.get(spider_cell, "") in ["floor", "base"]:
		spiders.append(spider_cell)
	structures[base] = {"kind": "tool_store", "powered": true, "level": 1}
	if data.get("hq_tool_store", false) and hq_cell != base and cells.get(hq_cell, "") == "floor":
		structures[hq_cell] = {"kind": "tool_store", "powered": false, "level": 1}
	_load_initial_infrastructure(data)
	set_training_rider_dock(data.get("training_rider_dock", NONE))
	var lesson_flags:Dictionary={"water":false,"lava":false,"flight":false} if data.get("classic_vehicle_lesson",false) else {}
	if not lesson_flags.is_empty() and data.get("lesson_flight_pace",false): lesson_flags["flight_pace"]=true
	set_vehicle_lesson(lesson_flags)
	_update_power()
	message = "Отметьте породу или кристалл для бурения."
	if monsters.any(func(m): return m.kind != "bat"):
		message = "Укрытие монстра дрожит. Подготовьте запитанное ограждение."
	elif not monsters.is_empty():
		message = "В проходах слышны крылья летучих мышей."
	_recruit_reachable()
	_check_objective()

func _load_initial_infrastructure(data: Dictionary) -> void:
	for entry in data.get("initial_structures", []):
		if not entry is Dictionary or not entry.get("cell") is Vector2i or not entry.get("kind") is String:
			continue
		var cell: Vector2i = entry.cell
		var kind: String = entry.kind
		var level = entry.get("level", 1)
		var max_level: int = {"teleport_pad":2,"support_station":2,"ore_refinery":4,"geological_center":3,"mining_laser":2}.get(kind, 1)
		if not BUILDINGS.has(kind) or not level is int or level < 1 or level > max_level or not _initial_infrastructure_tile_free(cell):
			continue
		structures[cell] = {"kind":kind,"level":level,"powered":false}
	for entry in data.get("initial_rubble", []):
		if not entry is Dictionary or not entry.get("cell") is Vector2i:
			continue
		var cell: Vector2i = entry.cell
		var depth = entry.get("depth", 1)
		if not depth is int or depth < 1 or depth > 3 or not _initial_infrastructure_tile_free(cell):
			continue
		cells[cell] = "rubble"
		rubble_depth[cell] = depth

func _initial_infrastructure_tile_free(cell: Vector2i) -> bool:
	return cells.get(cell, "") == "floor" and not structures.has(cell) and not roads.has(cell) and not piles.has(cell) and not parked_vehicles.has(cell) and not recharge_cells.has(cell) and not stranded.has(cell) and not spiders.has(cell) and not _erosion_cells.has(cell) and not workers.any(func(w): return w.cell == cell) and not monsters.any(func(m): return m.den == cell)

func _add_worker(p: Vector2i) -> void:
	workers.append({"cell": p, "pos": Vector2(p), "target": NONE, "cargo": "",
		"cargo_units": [], "state": "idle", "path": [], "progress": 0.0, "vehicle": "", "boarding_vehicle": "", "boarding_cell": NONE, "boarding_cost": Vector2i.ZERO, "supply_site": NONE, "pile_cell": NONE, "pile_kind": "", "spider_seen": false, "stun": 0.0,
		"ferry_target": NONE, "ferry_home": NONE, "ferry_dock": NONE, "ferry_passenger": false})
	if not _starting_tools.is_empty():
		workers.back()["tools"] = _starting_tools.duplicate()
	if bool(resource_priority.get("field_belt",false)):
		workers.back()["belt_level"]=0

func _recruit_reachable() -> void:
	# Solve all rescues in reading order, repeating if a newly rescued miner can help.
	# BFS includes the base even when all existing miners are elsewhere.
	var found := true
	while found and not stranded.is_empty():
		found = false
		for p in stranded.duplicate():
			var reachable := _route(base, p, false) != null
			if not reachable:
				for w in workers:
					if w.state != "evacuated" and w.vehicle != "rapid_rider" and _route(w.cell, p, false) != null:
						reachable = true
						break
			if reachable:
				stranded.erase(p)
				_add_worker(p)
				rescued += 1
				found = true
				message = "Шахтёр спасён и присоединился к команде."
				worker_rescued.emit(workers.size()-1,p,false)

func action_at(cell: Vector2i, mode: String, placement_facing := Vector2i.ZERO) -> void:
	_apply_action_at(cell,mode,placement_facing)
	_commit_stored_reserve()

func _apply_action_at(cell: Vector2i, mode: String, placement_facing: Vector2i) -> void:
	if finished or failed:
		return
	if not allowed_modes.is_empty() and not allowed_modes.has(mode):
		message = "В этой миссии этот режим недоступен."
		return
	if mode in ["collect", "cancel_collect"]:
		_mark_collection(cell, mode == "cancel_collect")
		return
	if mode in ["fuel_station", "recharge_crystal"]:
		_request_battery(experimental_plant_body_owner(cell) if mode=="fuel_station" else cell, mode == "fuel_station")
		return
	if mode == "refine_ore":
		_request_refinery(refinery_back_owner(cell))
		return
	if mode == "upgrade_vehicle":
		var matches: Array[int] = []
		for i in range(workers.size()):
			if workers[i].cell == cell and _vehicle_upgrade_cost(workers[i]) > 0:
				matches.append(i)
		if matches.size() == 1:
			request_vehicle_upgrade(matches[0])
		else:
			message = "Выберите одну машину: Small Transport Truck или Small Digger."
		return
	if mode in ["train_driver", "train_sailor", "train_geologist", "train_pilot"]:
		_train_role(cell, mode.trim_prefix("train_"))
		return
	if mode == "train_engineer":
		_train_engineer(cell)
		return
	if mode == "repair":
		request_repair(cell)
		return
	if mode == "reinforce":
		_reinforce_wall(cell)
		return
	if mode == "request_reinforcement":
		request_reinforcement(cell)
		return
	if mode == "train_explosives":
		request_explosives_training(cell)
		return
	if mode == "dig":
		toggle_job(cell)
		return
	if mode == "dynamite":
		_toggle_blast(cell)
		return
	if mode in ["vehicle_rider", "vehicle_cargo_carrier"]:
		_order_rider(cell, mode == "vehicle_cargo_carrier")
		return
	if mode in ["vehicle_empty_rider","vehicle_empty_carrier"]:
		request_empty_water_vehicle(cell,"cargo_carrier" if mode=="vehicle_empty_carrier" else "rapid_rider")
		return
	if mode in ["vehicle_empty_scout","vehicle_empty_truck","vehicle_empty_digger","vehicle_empty_tunnel","vehicle_empty_dozer","vehicle_empty_grinder","vehicle_empty_chrome","vehicle_empty_large_cutter","vehicle_empty_small_cutter"]:
		request_empty_vehicle(cell,{"vehicle_empty_truck":"small_truck","vehicle_empty_scout":"hover_scout","vehicle_empty_digger":"small_digger","vehicle_empty_tunnel":"tunnel_scout","vehicle_empty_dozer":"loader_dozer","vehicle_empty_grinder":"granite_grinder","vehicle_empty_chrome":"chrome_crusher","vehicle_empty_large_cutter":"large_laser_cutter","vehicle_empty_small_cutter":"small_laser_cutter"}[mode])
		return
	if mode in ["vehicle", "vehicle_grinder", "vehicle_truck", "vehicle_scout", "vehicle_tunnel_scout", "vehicle_loader_dozer", "vehicle_chrome_crusher", "vehicle_small_laser_cutter", "vehicle_large_laser_cutter"]:
		var vehicle: String = {"vehicle": "small_digger", "vehicle_grinder": "granite_grinder", "vehicle_truck": "small_truck", "vehicle_scout": "hover_scout", "vehicle_tunnel_scout": "tunnel_scout", "vehicle_loader_dozer": "loader_dozer", "vehicle_chrome_crusher": "chrome_crusher", "vehicle_small_laser_cutter": "small_laser_cutter", "vehicle_large_laser_cutter": "large_laser_cutter"}[mode]
		_order_vehicle(cell, vehicle)
		return
	if mode == "upgrade":
		_upgrade(experimental_plant_body_owner(refinery_back_owner(geology_apron_owner(cell))))
		return
	if mode != "road" and not BUILDINGS.has(mode):
		message = "Неизвестный режим строительства."
		return
	if mode == "power_station":
		cell = experimental_plant_body_owner(cell)
	if mode in ["geological_center","super_teleport"]:
		cell = geology_apron_owner(cell)
	if mode == "ore_refinery":
		cell = refinery_back_owner(cell)
	if construction_sites.has(cell):
		if construction_sites[cell].kind == mode:
			_cancel_site(cell)
		else:
			message = "На клетке уже заложен фундамент."
		return
	var terms := _construction_terms(cell, mode, placement_facing)
	if terms.has("error"):
		message = terms.error
		return
	var ore_cost: int = terms.ore
	var crystal_cost: int = terms.crystals
	var stud_cost: int = terms.studs
	if not _pay(ore_cost, crystal_cost):
		return
	studs -= stud_cost
	if staged_build or stud_cost > 0:
		_invalidate_reclaim_preview()
		construction_sites[cell] = {"kind": mode, "delivered": 0, "total": ore_cost + crystal_cost + stud_cost,
			"ore": ore_cost, "crystals": crystal_cost}
		if has_meta(SITE_BARRIER_META) and mode in ["power_station","teleport_pad"]:
			construction_sites[cell]["barriers_placed"]=0
		if terms.has("pad_facing"):
			construction_sites[cell]["pad_facing"]=terms.pad_facing
		if terms.has("support_facing"):construction_sites[cell]["support_facing"]=terms.support_facing
		if terms.has("full_power_facing"):
			construction_sites[cell]["full_power_facing"]=terms.full_power_facing
		if terms.has("plant_facing"):
			construction_sites[cell]["plant_facing"] = terms.plant_facing
		if terms.has("geo_facing"):
			construction_sites[cell]["geo_facing"] = terms.geo_facing
		if terms.has("workshop_facing"):
			construction_sites[cell]["workshop_facing"]=terms.workshop_facing
		if terms.has("super_facing"):
			construction_sites[cell]["super_facing"] = terms.super_facing
		if terms.has("refinery_facing"):
			construction_sites[cell]["refinery_facing"] = terms.refinery_facing
		if stud_cost > 0:
			construction_sites[cell]["studs"] = stud_cost
		_dirty = true
		message = "Шахтёры сначала принесут ограждения со склада." if construction_sites[cell].has("barriers_placed") else ("Стройматериалы в пути: 3 блока и %d кр." % crystal_cost if stud_cost > 0 else "Фундамент заложен. Шахтёры доставят материалы со склада.")
	else:
		_complete_build(cell, mode, terms)

func preview_single_cell_placement(cell: Vector2i, mode: String) -> String:
	return str(single_cell_placement_preview(cell,mode).get("role",""))

func single_cell_placement_preview(cell: Vector2i, mode: String, placement_facing := Vector2i.ZERO) -> Dictionary:
	# Return no outline until the tile has actually been surveyed. Invalidate
	# a replacement atop a foundation without changing its click-to-cancel rule.
	if not mode in SINGLE_CELL_PLACEMENT or finished or failed \
		or not cells.has(cell) or (fog_enabled and not revealed.has(cell)) \
		or (not allowed_modes.is_empty() and not allowed_modes.has(mode)):
		return {}
	if construction_sites.has(cell):
		var same: bool = construction_sites[cell].kind == mode
		var reason := "Фундамент уже заложен. ЛКМ отменит стройку." if same else "Клетка занята другим фундаментом."
		return {"role":"invalid","reason":reason}
	var terms := _construction_terms(cell, mode, placement_facing)
	if terms.has("error"):
		return {"role":"invalid","reason":terms.error,"short_reason":terms.get("short_error",terms.error)}
	if ore < terms.ore or crystals < terms.crystals:
		var deficits: Array[String] = []
		if ore < terms.ore:
			deficits.append("руды: %d" % (terms.ore - ore))
		if crystals < terms.crystals:
			deficits.append("кристаллов: %d" % (terms.crystals - crystals))
		return {"role":"invalid","reason":_construction_cost_error(terms.ore,terms.crystals),
			"short_reason":"Не хватает " + " · ".join(deficits) + "."}
	return {"role":"valid"}

# Both HUD dependency cards and actual construction orders consume these
# same requirements. The card only exposes already surveyed buildings;
# site-specific terrain, cost and route checks stay in _construction_terms.
func _construction_dependency_specs(mode:String)->Array:
	match mode:
		"mining_laser":return [["power_station",0,"powered","Электростанция"],["teleport_pad",0,"powered","Телеплощадка"],["support_station",2,"powered","Станция воздуха II"]]
		"super_teleport":return [["teleport_pad",0,"powered","Телеплощадка"],["support_station",2,"powered","Станция воздуха II"]]
		"upgrade_station","ore_refinery","geological_center":return [["support_station",2,"powered","Станция воздуха II"]]
		"docks":return [["teleport_pad",0,"powered","Телеплощадка"]]
		"teleport_pad":
			if classic_power:return [["tool_store",2,"base","Склад II"],["road",0,"energypath","Энергопуть"]]
			return [["power_station",0,"powered","Электростанция"]]
		"power_station":
			return [["teleport_pad",2,"connected","Телеплощадка II"]] if classic_power else []
		"support_station","energy_fence":return [["power_station",0,"powered","Электростанция"]]
	return []

func _dependency_met(spec:Array,known_only:=false)->bool:
	var kind:String=spec[0]
	var level:int=spec[1]
	var relation:String=spec[2]
	if relation=="energypath":
		if not known_only:return roads.values().has(true)
		return roads.keys().any(func(c):return roads[c] and (not fog_enabled or revealed.has(c)))
	if relation=="base":return structures[base].level>=level and (not known_only or not fog_enabled or revealed.has(base))
	if relation=="powered_full":
		for cell in structures:
			if known_only and fog_enabled and not revealed.has(cell):continue
			var b:Dictionary=structures[cell]
			if b.kind==kind and b.get("level",0)>=level and b.get("powered",false) and _full_super_record(b):return true
		return false
	if not known_only:
		return _has_connected_upgrade(kind) if relation=="connected" else _has_powered_building(kind,level)
	for cell in structures:
		if fog_enabled and not revealed.has(cell):continue
		var b:Dictionary=structures[cell]
		if b.kind==kind and b.get("level",0)>=level and (_connected.has(cell) if relation=="connected" else b.get("powered",false)):
			return true
	return false

func _dependency_specs_met(specs:Array)->bool:
	return specs.all(func(spec):return _dependency_met(spec))

func _construction_dependencies_met(mode:String)->bool:
	return _dependency_specs_met(_construction_dependency_specs(mode))

func construction_dependencies(mode:String)->Array:
	return _dependency_rows(_construction_dependency_specs(mode))

func _dependency_rows(specs:Array)->Array:
	var rows:Array=[]
	for spec in specs:
		var met:=_dependency_met(spec,true)
		var status:="Готово" if met else "Нет на разведанной карте"
		if not met and spec[2]=="energypath":status="Нет активного энергопути"
		elif not met:
			var found:=false
			var upgraded:=false
			var full:=false
			for cell in structures:
				if fog_enabled and not revealed.has(cell):continue
				var b:Dictionary=structures[cell]
				if b.kind!=spec[0] or (spec[2]=="base" and cell!=base):continue
				found=true
				upgraded=upgraded or b.get("level",0)>=spec[1]
				full=full or (b.get("level",0)>=spec[1] and _full_super_record(b))
			if found:status="Нужно улучшение" if not upgraded else "Нужна полная площадка" if spec[2]=="powered_full" and not full else "Нет соединения" if spec[2]=="connected" else "Нет питания"
			elif construction_sites.keys().any(func(c):return construction_sites[c].kind==spec[0] and (not fog_enabled or revealed.has(c))):status="Строится"
		rows.append({"kind":spec[0],"name":spec[3],"ready":met,"status":status})
	return rows

# The independent (empty-hull) route is distinct from the existing combined
# shortcut. Match its real platform and global structure predicates; berth,
# visibility, funds and path are still checked for the chosen location.
func _empty_vehicle_requires_power(kind:String)->bool:
	return kind in ["small_digger","tunnel_scout","loader_dozer","granite_grinder","chrome_crusher","large_laser_cutter","small_laser_cutter"]

func _empty_vehicle_requires_classic_heavy(kind:String)->bool:
	return kind in ["granite_grinder","chrome_crusher","large_laser_cutter"]

func _empty_vehicle_launch_level(kind:String)->int:
	return 2 if kind in ["tunnel_scout","small_laser_cutter","chrome_crusher","large_laser_cutter"] else 0

func _full_super_record(record:Dictionary)->bool:
	return record.has("super_facing")

func _empty_water_base_specs()->Array:
	return [["power_station",0,"powered","Электростанция"],["teleport_pad",0,"powered","Телеплощадка"],["tool_store",0,"powered","Склад"]]

func _independent_vehicle_dependency_specs(kind:String)->Array:
	if kind in WATER_RETURNABLE:
		var water:Array=[["docks",0,"powered","Доки"]]
		if kind=="cargo_carrier":
			water.append_array(_classic_heavy_structure_specs())
			water.append(["super_teleport",2,"powered","Супертелепорт II"])
		else:water.append_array(_empty_water_base_specs())
		return water
	var heavy:=kind in INDEPENDENT_SUPER_KINDS
	var level:=_empty_vehicle_launch_level(kind)
	var label:="Полный супертелепорт" if heavy else "Телеплощадка"
	if level==2:label+=" II"
	var result:Array=[["super_teleport" if heavy else "teleport_pad",level,"powered_full" if heavy else "powered",label]]
	if _empty_vehicle_requires_classic_heavy(kind):
		result.append_array(_classic_heavy_structure_specs())
	else:
		result.append(["support_station",0,"powered","Станция воздуха"])
		if _empty_vehicle_requires_power(kind):result.append(["power_station",0,"powered","Электростанция"])
		if kind=="loader_dozer":result.append(["teleport_pad",2,"powered","Телеплощадка II"])
		if kind=="small_laser_cutter":result.append(["tool_store",1,"powered","Склад"])
	return result

func tool_dependencies(mode:String)->Array:
	if INDEPENDENT_VEHICLE_TOOL_KINDS.has(mode):return _dependency_rows(_independent_vehicle_dependency_specs(INDEPENDENT_VEHICLE_TOOL_KINDS[mode]))
	return construction_dependencies(mode)

func _construction_terms(cell: Vector2i, mode: String, placement_facing := Vector2i.ZERO) -> Dictionary:
	# Shared by the actual order and the non-mutating cursor check.
	if experimental_plant_body_owner(cell) != cell:
		return {"error":"Клетка занята корпусом электростанции."}
	if geology_apron_owner(cell) != cell:
		return {"error":"Клетка занята площадкой геологического центра."}
	if refinery_back_owner(cell) != cell:
		return {"error":"Клетка занята прессом переработчика."}
	if mode == "docks" and docks_footprint_enabled:
		return {"error": "Задайте направление доков к воде."}
	if (require_landslide_clear or (_landslide_source != NONE and delivered_crystals == 0)) and not _landslide_fired and cell == _landslide_cell:
		return {"error":"Не стройте здесь: над этой клеткой нестабильный свод.","short_error":"Нестабильный свод над клеткой."}
	if mode != "road" and _erosion_cells.has(cell):
		return {"error":"Здесь можно проложить только временную дорожку: пол размывает лава.","short_error":"Лава: возможна только временная дорожка."}
	if cells.get(cell)=="floor" and piles.has(cell) and not roads.has(cell) and not structures.has(cell) and (not fog_enabled or revealed.has(cell)):
		if collect_piles and (allowed_modes.is_empty() or allowed_modes.has("collect")):
			return {"error":"На полу лежит добыча. Соберите её (G), затем повторите строительство.","short_error":"Сначала соберите добычу (G)."}
		return {"error":"Клетка занята лежащей добычей.","short_error":"На полу лежит добыча."}
	if cells.get(cell, "") != "floor" or recharge_cells.has(cell) or parked_vehicles.has(cell) or roads.has(cell) or structures.has(cell) or stranded.has(cell) or piles.has(cell):
		return {"error": "Для строительства нужна свободная клетка пола."}
	for w in workers:
		if w.state!="evacuated" and w.cell == cell:
			return {"error": "Дождитесь, пока шахтёр освободит клетку."}
	if mode != "road" and workers.any(func(w): return w.state == "upgrading_vehicle" and not w.path.is_empty() and w.path.back() == cell):
		return {"error": "Эту клетку заняла машина для обслуживания."}
	if battery_mode and mode != "road":
		var plants: Array = structures.keys().filter(func(p): return structures[p].kind == "power_station")
		for p in construction_sites:
			if construction_sites[p].kind == "power_station":
				plants.append(p)
		if mode == "power_station":
			plants.append(cell)
		for p in plants:
			if (p == cell or (Vector2i(p) - cell).length_squared() == 1) and not _has_service_bay(p, cell):
				return {"error":"Оставьте свободную клетку рядом с электростанцией для доставки кристаллов.","short_error":"Оставьте проход к электростанции."}
	var full_support:=mode=="support_station" and placement_facing!=Vector2i.ZERO
	if full_support:
		var error:=_full_pad_error(cell,placement_facing,true)
		if not error.is_empty():return {"error":error}
	var full_pad:=mode=="teleport_pad" and placement_facing!=Vector2i.ZERO
	if full_pad:
		var error:=_full_pad_error(cell,placement_facing)
		if not error.is_empty(): return {"error":error}
	var full_power:=mode=="power_station" and placement_facing!=Vector2i.ZERO and not has_meta(&"experimental_plant_facing")
	if full_power:
		var error:=_full_power_error(cell,placement_facing)
		if not error.is_empty(): return {"error":error}
	var extended_workshop:=mode=="upgrade_station" and placement_facing!=Vector2i.ZERO
	if extended_workshop:
		var error:=_workshop_footprint_error(cell,placement_facing)
		if not error.is_empty(): return {"error":error}
	var extended_super := mode == "super_teleport" and placement_facing != Vector2i.ZERO
	if extended_super:
		var error := _super_footprint_error(cell,placement_facing)
		if not error.is_empty(): return {"error":error}
	var extended_geo := mode == "geological_center" and placement_facing != Vector2i.ZERO
	var extended_refinery := mode == "ore_refinery" and placement_facing != Vector2i.ZERO
	if extended_geo:
		var footprint_error := _geology_footprint_error(cell,placement_facing)
		if not footprint_error.is_empty():
			return {"error":footprint_error}
	if extended_refinery:
		var footprint_error := _refinery_footprint_error(cell,placement_facing)
		if not footprint_error.is_empty():
			return {"error":footprint_error}
	var connected := _touches_power_network(cell)
	if extended_geo:
		connected = connected or _touches_power_network(cell + placement_facing)
	if not connected:
		return {"error":"Стройте рядом с базой, запитанной дорожкой или зданием.","short_error":"Нужно соседство с базой или энергосетью."}
	var ore_cost := BUILD_ORE
	var crystal_cost := BUILD_CRYSTALS
	if mode == "road":
		ore_cost = 2 if classic_power else 1
		crystal_cost = 0
	elif mode == "mining_laser":
		if not _construction_dependencies_met(mode):
			return {"error":"Нужны запитанные электростанция, телеплощадка и станция жизнеобеспечения второго уровня.","short_error":"Электростанция, телеплощадка, воздух II."}
		ore_cost = 15
		crystal_cost = 1
	elif mode == "super_teleport":
		if not _construction_dependencies_met(mode):
			return {"error":"Нужны запитанная телеплощадка и станция жизнеобеспечения второго уровня.","short_error":"Телеплощадка и жизнеобеспечение II."}
		ore_cost = 20
		crystal_cost = 2
	elif mode in ["upgrade_station", "ore_refinery", "geological_center"]:
		if not _construction_dependencies_met(mode):
			return {"error":"Нужна запитанная станция жизнеобеспечения второго уровня.",
				"short_error":"Нужна запитанная станция жизнеобеспечения II."}
		ore_cost = 15 if mode == "geological_center" else 20
		crystal_cost = 3
	elif mode == "energy_fence":
		if not _construction_dependencies_met(mode):
			return {"error":"Ограждению нужна подключённая электростанция.","short_error":"Подключите электростанцию."}
		ore_cost = 2
		crystal_cost = 0
	elif mode == "docks":
		if _dock_water(cell) == NONE:
			return {"error": "Доки нужно строить на берегу, рядом с водой."}
		if not _construction_dependencies_met(mode):
			return {"error": "Для доков нужна запитанная телеплощадка."}
		ore_cost = 8
		crystal_cost = 1
	elif classic_power and mode in ["teleport_pad", "power_station"]:
		if mode == "teleport_pad":
			if not _construction_dependencies_met(mode):
				return {"error":"Для телеплощадки улучшите склад и соедините его с энергетической дорожкой.","short_error":"Нужны склад II и энергопуть."}
			ore_cost = 8
			crystal_cost = 0
		else:
			if not _construction_dependencies_met(mode):
				return {"error": "Сначала улучшите подключённую телеплощадку."}
			ore_cost = 12
			crystal_cost = 2
	elif mode != "power_station" and not _construction_dependencies_met(mode):
		return {"error": "Сначала постройте подключённую электростанцию."}
	if full_support:
		if not _construction_dependencies_met(mode):return {"error":"Сначала подключите электростанцию."}
		ore_cost=15
		crystal_cost=3
	var stud_cost := 0
	if (mode in ["geological_center", "mining_laser"] or full_support) and ore < ore_cost:
		if studs < 3 or crystals < crystal_cost:
			return {"error": "Нужно 15 руды или 3 блока; кристаллов: %d." % crystal_cost}
		ore_cost = 0
		stud_cost = 3
	var terms := {"ore": ore_cost, "crystals": crystal_cost, "studs": stud_cost}
	if full_pad: terms.pad_facing=placement_facing
	if full_support:terms.support_facing=placement_facing
	if full_power: terms.full_power_facing=placement_facing
	if extended_workshop: terms.workshop_facing=placement_facing
	if extended_super:
		terms.super_facing = placement_facing
	if extended_geo:
		terms.geo_facing = placement_facing
	if extended_refinery:
		terms.refinery_facing = placement_facing
	if mode == "power_station" and has_meta(&"experimental_plant_facing"):
		var facing: Vector2i = get_meta(&"experimental_plant_facing")
		var error := _experimental_plant_error(cell, facing)
		if not error.is_empty():
			return {"error":error}
		terms.plant_facing = facing
	return terms

# The retail survey center spans two blocks, a rear scanner and a clear
# forward apron. The slab is walkable, but reserves the second tile for building
# placement; a road touching either survey block joins the same network.
# The lateral Super Teleport deck uses this same walkable reservation, but
# only the roads in front are electrical sockets.
static func geology_apron_owners(built: Dictionary, staged: Dictionary) -> Dictionary:
	var owners := {}
	for records in [built, staged]:
		for anchor in records:
			var r: Dictionary = records[anchor]
			if r.has("geo_facing"):
				owners[anchor + r.geo_facing] = anchor
			if r.has("super_facing"):
				owners[anchor + super_side(r.super_facing)] = anchor
	return owners

static func super_side(facing:Vector2i) -> Vector2i:
	return Vector2i(-facing.y,facing.x)

func workshop_bay_owner(cell:Vector2i) -> Vector2i:
	for records in [structures,construction_sites]:
		for anchor in records:
			var r:Dictionary=records[anchor]
			if r.has("workshop_facing") and anchor+r.workshop_facing==cell: return anchor
	return cell

func _workshop_footprint_error(cell:Vector2i,facing:Vector2i) -> String:
	if not DIRECTIONS.has(facing): return "Выберите направление крана."
	var bay:=cell+facing
	if fog_enabled and (not revealed.has(cell) or not revealed.has(bay)): return "Сначала разведайте место и подход."
	if not roads.get(bay,false) or cells.get(bay)!="floor" or _erosion_cells.has(bay):
		return "Перед краном нужна запитанная дорожка."
	if workshop_bay_owner(bay)!=bay or _is_pad_approach(bay) or _is_dock_approach(bay) or parked_vehicles.has(bay) or piles.has(bay) or stranded.has(bay) or recharge_cells.has(bay) or ceiling_hazards.has(bay) or bay==_landslide_cell or collapse_sources.values().any(func(h):return h.target==bay):
		return "Освободите и обезопасьте место обслуживания."
	if _route(base,bay,false,false,false,fog_enabled)==null: return "Нет сухого пути к месту обслуживания."
	return ""

func _super_footprint_error(cell:Vector2i,facing:Vector2i) -> String:
	if not DIRECTIONS.has(facing): return "Выберите направление супертелепорта."
	var side:=cell+super_side(facing)
	var front:=cell+facing
	var second:=side+facing
	if fog_enabled and [cell,side,front,second].any(func(p): return not revealed.has(p)):
		return "Сначала разведайте площадку 2×2."
	if not roads.get(front,false) or not roads.get(second,false) or _erosion_cells.has(front) or _erosion_cells.has(second):
		return "Перед платформой нужны две запитанные дорожки."
	if cells.get(side)!="floor" or roads.has(side) or structures.has(side) or construction_sites.has(side) or piles.has(side) or parked_vehicles.has(side) or recharge_cells.has(side) or stranded.has(side) or geology_apron_owner(side)!=side or refinery_back_owner(side)!=side or experimental_plant_body_owner(side)!=side:
		return "Для платформы нужны две свободные соседние клетки."
	if [cell,side].any(func(p):return _erosion_cells.has(p) or ceiling_hazards.has(p) or p==_landslide_cell or collapse_sources.values().any(func(h):return h.target==p)):
		return "Платформе нужен устойчивый пол."
	if workers.any(func(w):return w.state!="evacuated" and (w.cell==side or (w.state=="upgrading_vehicle" and not w.path.is_empty() and w.path.back()==side))):
		return "Освободите площадку."
	if _route(base,cell,false,false,false,fog_enabled)==null or _route(base,side,false,false,false,fog_enabled)==null:
		return "Нет сухого пути от склада."
	return ""

func geology_apron_owner(cell: Vector2i) -> Vector2i:
	return geology_apron_owners(structures, construction_sites).get(cell,cell)

func _touches_power_network(cell: Vector2i) -> bool:
	var apron := geology_apron_owners(structures,{})
	for d in DIRECTIONS:
		var neighbor:Vector2i=apron.get(cell+d,cell+d)
		var super_heading:Vector2i=structures.get(neighbor,{}).get("super_facing",Vector2i.ZERO)
		if super_heading!=Vector2i.ZERO or structures.get(neighbor,{}).has("workshop_facing") or structures.get(neighbor,{}).has("full_power_facing") or structures.get(neighbor,{}).has("pad_facing") or structures.get(neighbor,{}).has("support_facing") or structures.get(neighbor,{}).has("dock_facing"): continue
		var heading:Vector2i=structures.get(neighbor,{}).get("refinery_facing",Vector2i.ZERO)
		if heading!=Vector2i.ZERO and cell!=neighbor+heading: continue
		if _connected.has(neighbor): return true
	return false

func _geology_footprint_error(cell: Vector2i, facing: Vector2i) -> String:
	if not DIRECTIONS.has(facing):
		return "Выберите направление площадки."
	var front := cell + facing
	if fog_enabled and (not revealed.has(cell) or not revealed.has(front)):
		return "Сначала разведайте обе клетки."
	if cells.get(front) != "floor" or roads.has(front) or structures.has(front) or construction_sites.has(front) or parked_vehicles.has(front) or recharge_cells.has(front) or piles.has(front) or stranded.has(front) or geology_apron_owner(front) != front or experimental_plant_body_owner(front) != front or refinery_back_owner(front) != front:
		return "Нужны две свободные клетки пола."
	if _erosion_cells.has(front) or ceiling_hazards.has(front) or front == _landslide_cell or collapse_sources.values().any(func(h): return h.target==front):
		return "Площадке нужен устойчивый пол."
	if workers.any(func(w): return w.state != "evacuated" and (w.cell == front or (w.state == "upgrading_vehicle" and not w.path.is_empty() and w.path.back() == front))):
		return "Дождитесь, пока освободится площадка."
	if _route(base,cell,false,false,false,fog_enabled)==null:
		return "Нет сухого пути от склада."
	return ""

# Rear casting press is a real occupied block, unlike the survey apron.
# The third tile is the connected approach road, not a second paid building.
static func refinery_back_owners(built: Dictionary, staged: Dictionary) -> Dictionary:
	var owners := {}
	for records in [built,staged]:
		for anchor in records:
			var r: Dictionary = records[anchor]
			if r.has("refinery_facing"):
				owners[anchor-r.refinery_facing] = anchor
	return owners

func refinery_back_owner(cell: Vector2i) -> Vector2i:
	return refinery_back_owners(structures,construction_sites).get(cell,cell)

func _refinery_footprint_error(cell: Vector2i, facing: Vector2i) -> String:
	if not DIRECTIONS.has(facing):
		return "Выберите направление переработчика."
	var front := cell+facing
	var rear := cell-facing
	if fog_enabled and [front,cell,rear].any(func(p): return not revealed.has(p)):
		return "Сначала разведайте три клетки."
	# Keep the preview and click refusal in sync, and tell the player
	# whether to rotate/build a path, restore its power, or clear access.
	if not roads.has(front):
		return "Поверните вход к дорожке или проложите её."
	if _erosion_cells.has(front):
		return "Входу нужна дорожка вне зоны размыва."
	if not roads.get(front,false):
		return "Подключите дорожку перед входом к сети."
	if _route(base,front,false,false,false,fog_enabled)==null:
		return "Освободите сухой проход к входу."
	if cells.get(rear)!="floor" or roads.has(rear) or structures.has(rear) or construction_sites.has(rear) or piles.has(rear) or parked_vehicles.has(rear) or recharge_cells.has(rear) or stranded.has(rear) or refinery_back_owner(rear)!=rear or geology_apron_owner(rear)!=rear or experimental_plant_body_owner(rear)!=rear:
		return "Нужны две свободные клетки для рудоприёмника и пресса."
	if _erosion_cells.has(rear) or ceiling_hazards.has(rear) or rear==_landslide_cell or collapse_sources.values().any(func(h): return h.target==rear):
		return "Прессу нужен устойчивый пол."
	for w in workers:
		if w.state!="evacuated" and (w.cell==rear or w.path.has(rear) or rear in [w.target,w.boarding_cell,w.pile_cell,w.supply_site]):
			return "Освободите место для пресса и проход рабочих."
	if battery_mode:
		for plant in structures:
			if structures[plant].kind!="power_station": continue
			if (plant-rear).length_squared()!=1 and (plant-cell).length_squared()!=1: continue
			var has_bay := false
			for d in DIRECTIONS:
				var bay:Vector2i=plant+d
				if bay not in [rear,cell] and cells.get(bay) in ["floor","rubble"] and not structures.has(bay) and not construction_sites.has(bay) and refinery_back_owner(bay)==bay:
					has_bay=true
					break
			if not has_bay: return "Оставьте подход к электростанции."
	var before := _experimental_plant_reachable([])
	var after := _experimental_plant_reachable([rear])
	for p in before:
		if p!=rear and not after.has(p):
			return "Пресс перекроет проход к базе."
	return "" if after.has(front) and after.has(cell) else "Нет прохода к переработчику."

# Opt-in is test metadata, never a campaign setting or a save property.
# The entrance remains the simulation key; these are the other two solid cells.
static func experimental_plant_body(entry: Vector2i, facing: Vector2i) -> Array[Vector2i]:
	var main := entry - facing
	return [main, main + Vector2i(-facing.y, facing.x)]

static func experimental_plant_body_owners(built: Dictionary, staged: Dictionary) -> Dictionary:
	var blocked := {}
	for records in [built, staged]:
		for entry in records:
			var r: Dictionary = records[entry]
			if r.has("full_power_facing"):
				blocked[entry+super_side(r.full_power_facing)]=entry
			if r.has("plant_facing"):
				for p in experimental_plant_body(entry, r.plant_facing):
					blocked[p] = entry
	return blocked

func experimental_plant_body_owner(cell: Vector2i) -> Vector2i:
	return experimental_plant_body_owners(structures, construction_sites).get(cell, cell)

func _full_pad_error(cell:Vector2i,facing:Vector2i,support:=false)->String:
	if not DIRECTIONS.has(facing): return "Выберите направление входа."
	var front:=cell+facing
	if fog_enabled and not revealed.has(front): return "Сначала разведайте вход."
	if not roads.has(front) or not _connected.has(front) or _route(base,front,false,false,false,fog_enabled)==null:
		return "Перед входом нужна подключённая дорожка."
	if parked_vehicles.has(front) or workshop_bay_owner(front)!=front or _is_pad_approach(front) or _is_dock_approach(front):
		return "Освободите вход к станции." if support else "Освободите дорожку перед телеплощадкой."
	if support and not roads.get(front,false):return "Перед входом нужен запитанный энергопуть."
	if [cell,front].any(func(p):return _erosion_cells.has(p) or ceiling_hazards.has(p) or p==_landslide_cell or collapse_sources.values().any(func(h):return h.target==p)):
		return "Площадке и входу нужен устойчивый пол."
	if workers.any(func(w):return w.state!="evacuated" and (w.path.has(cell) or cell in [w.target,w.boarding_cell,w.pile_cell,w.supply_site])):
		return "Дождитесь, пока рабочие освободят проход."
	var before:=_experimental_plant_reachable([])
	var after:=_experimental_plant_reachable([cell])
	for p in before:
		if p!=cell and not after.has(p): return "Площадка перекроет проход к базе."
	return "" if after.has(front) else "Нет прохода к входу."

static func pad_entrances(built:Dictionary,staged:Dictionary)->Dictionary:
	var fronts:Dictionary={}
	for records in [built,staged]:
		for cell in records:
			var r:Dictionary=records[cell]
			if r.has("pad_facing"):fronts[cell]=cell+r.pad_facing
			elif r.has("support_facing"):fronts[cell]=cell+r.support_facing
	return fronts

static func _pad_edge_allowed(fronts:Dictionary,a:Vector2i,b:Vector2i)->bool:
	return a==b or ((not fronts.has(a) or fronts[a]==b) and (not fronts.has(b) or fronts[b]==a))

func _is_pad_approach(cell:Vector2i)->bool:
	return pad_entrances(structures,construction_sites).values().has(cell)

static func dock_entrances(built:Dictionary,staged:Dictionary)->Dictionary:
	var fronts:Dictionary={}
	for records in [built,staged]:
		for cell in records:
			var r:Dictionary=records[cell]
			if r.has("dock_facing"):fronts[cell]=cell-r.dock_facing
	return fronts

func _is_dock_approach(cell:Vector2i)->bool:
	return dock_entrances(structures,construction_sites).values().has(cell)

func _land_entrances()->Dictionary:
	var fronts:Dictionary={}
	for records in [structures,construction_sites]:
		for cell in records:
			var r:Dictionary=records[cell]
			if r.has("pad_facing"):fronts[cell]=cell+r.pad_facing
			elif r.has("support_facing"):fronts[cell]=cell+r.support_facing
			elif r.has("dock_facing"):fronts[cell]=cell-r.dock_facing
	return fronts

func _dock_berth_owner(berth:Vector2i)->Vector2i:
	for records in [structures,construction_sites]:
		for cell in records:
			var r:Dictionary=records[cell]
			if r.has("dock_facing") and cell+r.dock_facing==berth:return cell
	return NONE

func _full_power_error(entry:Vector2i,facing:Vector2i)->String:
	if not DIRECTIONS.has(facing): return "Выберите направление электростанции."
	var approach:=entry+facing
	var side:=entry+super_side(facing)
	if fog_enabled and [entry,side,approach].any(func(p):return not revealed.has(p)): return "Сначала разведайте три клетки."
	# The road need only be connected, not yet energized: a battery plant
	# necessarily starts dark, and a classic plant is the first power source.
	if not roads.has(approach) or not _connected.has(approach) or _erosion_cells.has(approach) or _route(base,approach,false,false,false,fog_enabled)==null:
		return "Главный вход должен примыкать к подключённой дорожке."
	if parked_vehicles.has(approach) or workshop_bay_owner(approach)!=approach:
		return "Освободите вход для доставки кристаллов."
	if cells.get(side)!="floor" or roads.has(side) or structures.has(side) or construction_sites.has(side) or piles.has(side) or parked_vehicles.has(side) or recharge_cells.has(side) or stranded.has(side) or experimental_plant_body_owner(side)!=side or geology_apron_owner(side)!=side or refinery_back_owner(side)!=side:
		return "Нужна свободная соседняя клетка для блока кристаллов."
	if [entry,side,approach].any(func(p):return _erosion_cells.has(p) or ceiling_hazards.has(p) or p==_landslide_cell or collapse_sources.values().any(func(h):return h.target==p)):
		return "Корпусу и входу нужен устойчивый пол."
	for w in workers:
		if w.state!="evacuated" and (w.cell==side or w.path.has(side) or side in [w.target,w.boarding_cell,w.pile_cell,w.supply_site]): return "Дождитесь, пока рабочие освободят маршрут."
	var before:=_experimental_plant_reachable([])
	var after:=_experimental_plant_reachable([side])
	for p in before:
		if p!=side and not after.has(p): return "Блок кристаллов перекроет проход к базе."
	return "" if after.has(entry) and after.has(approach) else "Нет прохода к входу."

func _experimental_plant_error(entry: Vector2i, facing: Vector2i) -> String:
	if not classic_power or not staged_build or battery_mode or not DIRECTIONS.has(facing):
		return "Опытная электростанция недоступна."
	var approach := entry + facing
	var body := experimental_plant_body(entry, facing)
	if fog_enabled and ([entry, approach] + body).any(func(p): return not revealed.has(p)):
		return "Сначала разведайте площадку."
	if not roads.get(approach, false) or _route(base, approach, false, false, false, fog_enabled) == null:
		return "Направьте вход к подключённой дорожке."
	for p in body:
		if cells.get(p) != "floor" or roads.has(p) or construction_sites.has(p) or structures.has(p) or piles.has(p) or parked_vehicles.has(p) or stranded.has(p) or recharge_cells.has(p) or _erosion_cells.has(p) or ceiling_hazards.has(p) or p == _landslide_cell or experimental_plant_body_owner(p) != p or geology_apron_owner(p) != p or refinery_back_owner(p) != p:
			return "Для корпуса нужны две свободные клетки пола."
		for w in workers:
			if w.state != "evacuated" and (w.cell == p or w.path.has(p) or p in [w.target, w.boarding_cell, w.pile_cell, w.supply_site]):
				return "Дождитесь, пока рабочие освободят маршрут."
	var before := _experimental_plant_reachable([])
	var after := _experimental_plant_reachable(body)
	for p in before:
		if not body.has(p) and not after.has(p):
			return "Корпус перекроет проход к базе."
	return "" if after.has(entry) and after.has(approach) else "Нет прохода к входу."

func _experimental_plant_reachable(extra_body: Array) -> Dictionary:
	var blocked := experimental_plant_body_owners(structures, construction_sites)
	blocked.merge(refinery_back_owners(structures,construction_sites))
	var pad_fronts:=_land_entrances()
	var reached := {base:true}
	var queue: Array[Vector2i] = [base]
	var i := 0
	while i < queue.size():
		var p := queue[i]
		i += 1
		for d in DIRECTIONS:
			var n: Vector2i = p + d
			if reached.has(n) or blocked.has(n) or extra_body.has(n) or not _pad_edge_allowed(pad_fronts,p,n) or (fog_enabled and not revealed.has(n)) or not cells.get(n) in ["floor", "base", "rubble"]:
				continue
			reached[n] = true
			queue.append(n)
	return reached

func _complete_build(cell: Vector2i, mode: String, data: Dictionary = {}) -> void:
	if mode == "road":
		roads[cell] = false
		message = "Энергетическая дорожка проложена."
	else:
		structures[cell] = {"kind": mode, "powered": false, "level": 1}
		var actual_paid:=Vector2i(data.get("ore",0),data.get("crystals",0))
		var return_terms:=field_building_return_terms(mode,data) if field_building_return() else building_return_terms(mode,classic_power)
		if (classic_building_return() or field_building_return()) and actual_paid!=Vector2i.ZERO and int(data.get("studs",0))==0 and actual_paid==return_terms:
			structures[cell]["building_paid"]=actual_paid
		if data.has("dock_facing"):
			structures[cell]["dock_facing"] = data.dock_facing
		if data.has("pad_facing"):
			structures[cell]["pad_facing"]=data.pad_facing
		if data.has("support_facing"):structures[cell]["support_facing"]=data.support_facing
		if data.has("full_power_facing"):
			structures[cell]["full_power_facing"]=data.full_power_facing
		if data.has("plant_facing"):
			structures[cell]["plant_facing"] = data.plant_facing
		if data.has("geo_facing"):
			structures[cell]["geo_facing"] = data.geo_facing
		if data.has("workshop_facing"):
			structures[cell]["workshop_facing"]=data.workshop_facing
		if data.has("super_facing"):
			structures[cell]["super_facing"] = data.super_facing
		if data.has("refinery_facing"):
			structures[cell]["refinery_facing"] = data.refinery_facing
		message = "%s: строительство завершено." % BUILDINGS[mode]
		if mode=="docks" and data.has("dock_facing"):
			for w in workers:_clear_dock_worker(w,cell)
	_update_power()
	construction_audio_event.emit("construction_complete",cell)
	_check_objective()

func site_remaining_materials(cell: Vector2i) -> Vector3i:
	var site:Dictionary=construction_sites.get(cell,{})
	if site.is_empty():return Vector3i.ZERO
	var delivered:int=site.delivered
	var blocks:int=site.get("studs",0)
	return Vector3i(maxi(0,site.ore-delivered),maxi(0,blocks-maxi(0,delivered-site.ore)),maxi(0,site.crystals-maxi(0,delivered-site.ore-blocks)))

func cancel_construction(cell:Vector2i)->bool:
	if finished or failed or not construction_sites.has(cell) or (fog_enabled and not revealed.has(cell)):return false
	_cancel_site(cell)
	_commit_stored_reserve()
	return true

func _cancel_site(cell: Vector2i) -> void:
	var site: Dictionary = construction_sites[cell]
	ore += site.ore
	_change_stored_crystals(site.crystals)
	studs += int(site.get("studs",0))
	_invalidate_reclaim_preview()
	construction_sites.erase(cell)
	for w in workers:
		if w.supply_site == cell:
			w.cargo = ""
			w.supply_site = NONE
			_idle(w)
	_dirty = true
	message = "Стройка отменена. Материалы возвращены на склад."

func _has_connected_upgrade(kind: String) -> bool:
	for p in structures:
		if structures[p].kind == kind and structures[p].level >= 2 and _connected.has(p):
			return true
	return false

# Announce only a dependency transition, using the same surveyed structural
# requirements as the command cards. Funds, room and a trained crew remain
# independent requirements. Called on a successful paid upgrade, not per tick.
func _known_upgrade_options()->Dictionary:
	var eligible:Dictionary={}
	for mode in BUILDINGS:
		if not allowed_modes.is_empty() and not allowed_modes.has(mode):continue
		var specs:=_construction_dependency_specs(mode)
		if not specs.is_empty() and specs.all(func(spec):return _dependency_met(spec,true)):
			eligible[mode]=BUILDINGS[mode]
	var names:Dictionary={"hover_scout":"Hover Scout","small_digger":"Small Digger","small_truck":"Самосвал","tunnel_scout":"Tunnel Scout","loader_dozer":"Loader Dozer","granite_grinder":"Granite Grinder","chrome_crusher":"Chrome Crusher","large_laser_cutter":"Large Laser Cutter","small_laser_cutter":"Small Laser Cutter","rapid_rider":"Rapid Rider","cargo_carrier":"Cargo Carrier"}
	for mode in INDEPENDENT_VEHICLE_TOOL_KINDS:
		if not allowed_modes.is_empty() and not allowed_modes.has(mode):continue
		var kind:String=INDEPENDENT_VEHICLE_TOOL_KINDS[mode]
		if kind not in WATER_RETURNABLE and not vehicle_parking:continue
		if kind in WATER_RETURNABLE and not structures.keys().any(func(c):return c!=get_training_rider_dock() and (not fog_enabled or revealed.has(c)) and structures[c].kind=="docks" and structures[c].powered):continue
		if _independent_vehicle_dependency_specs(kind).all(func(spec):return _dependency_met(spec,true)):
			eligible[mode]=names[kind]
	if strict_explosives_training and (allowed_modes.is_empty() or allowed_modes.has("train_explosives")) and _dependency_met(["tool_store",2,"powered","Склад II"],true):
		eligible["train_explosives"]="Обучение взрывника"
	return eligible

func _upgrade(cell: Vector2i) -> void:
	var building: Dictionary = structures.get(cell, {})
	var kind: String = building.get("kind", "")
	var final_lesson_upgrade: bool = require_building == TRAINING_POWER_UPGRADE_GOAL and kind == "power_station" and building.get("powered", false)
	if not final_lesson_upgrade and not (kind in ["support_station", "ore_refinery", "geological_center", "teleport_pad", "super_teleport", "mining_laser", "upgrade_station"] and building.get("powered", false)) and not (classic_power and kind in ["tool_store", "teleport_pad"]) and not (strict_explosives_training and kind == "tool_store" and building.get("powered", false)):
		message = "Эту клетку нельзя улучшить."
		return
	if kind == "ore_refinery" and (int(building.get("auto_refine_ore", 0)) > 0 or _auto_refinery_jobs(cell).size() > 0):
		message = "Дождитесь завершения автоматической переработки."
		return
	var max_level: int = {"ore_refinery":4, "geological_center":3}.get(kind, 2)
	if building.level >= max_level:
		message = "Здание уже улучшено."
		return
	var before:=_known_upgrade_options()
	if studs > 0:
		studs -= 1
	elif not _pay(5, 0):
		return
	building.level += 1
	message = "Здание улучшено до уровня %d." % building.level
	var detail:=message
	_update_power()
	var after:=_known_upgrade_options()
	var unlocks:PackedStringArray=[]
	for mode in after:
		if not before.has(mode):unlocks.append(after[mode])
	if not unlocks.is_empty():detail+="\nНовые схемы по постройкам:\n"+", ".join(unlocks)
	unit_upgrade_completed.emit(cell,detail)
	_check_objective()

func geology_radius(cell: Vector2i) -> int:
	var building: Dictionary = structures.get(cell, {})
	if building.get("kind", "") != "geological_center" or not building.get("powered", false):
		return 0
	return 2 + 2 * clampi(building.level, 1, 3)

func geology_contacts(center: Vector2i = NONE) -> Dictionary:
	var contacts := {}
	var centers: Array = structures.keys() if center == NONE else [center]
	for cell in centers:
		var radius := geology_radius(cell)
		if radius > 0:
			_scan_geology(cell, radius, contacts)
	if center == NONE:
		for w in workers:
			if w.get("geologist", false) and w.vehicle == "" and w.state == "idle":
				_scan_geology(w.cell, 2, contacts)
			elif w.vehicle == "large_laser_cutter" and w.get("cutter_scanner",false) and w.state != "evacuated" and (not fog_enabled or revealed.has(w.cell)):
				_scan_geology(w.cell, LARGE_CUTTER_SCANNER_RADIUS, contacts)
			elif vehicle_scanner_cost(w)>0 and w.get("vehicle_scanner",false) and w.state not in ["evacuated","carrier_stowed"] and (not fog_enabled or revealed.has(w.cell)):
				_scan_geology(w.cell,5 if w.vehicle in ["granite_grinder","loader_dozer"] else 4,contacts)
	return contacts

func _scan_geology(center: Vector2i, radius: int, contacts: Dictionary) -> void:
	for y in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			if x * x + y * y > radius * radius:
				continue
			var p := center + Vector2i(x, y)
			var tile: String = cells.get(p, "")
			if tile in ["ore", "crystal"]:
				contacts[p] = tile
			elif recharge_cells.has(p):
				contacts[p] = "recharge"

func _has_powered_building(kind: String, minimum_level := 0) -> bool:
	for structure in structures.values():
		if structure.kind == kind and structure.powered and structure.get("level",0) >= minimum_level:
			return true
	return false

func can_toggle_structure_power(cell: Vector2i) -> bool:
	var building: Dictionary = structures.get(cell,{})
	return not finished and not failed and building.get("kind","") not in ["", "tool_store", "power_station"]

func toggle_structure_power(cell: Vector2i) -> bool:
	if not can_toggle_structure_power(cell):
		return false
	var building: Dictionary = structures[cell]
	if building.get("manual_off",false):
		building.erase("manual_off")
		message = "Потребитель снова включён."
	else:
		building["manual_off"] = true
		message = "Потребитель выключен вручную. Сеть не разорвана."
	_update_power()
	_check_objective()
	return true

# m02 starts without prebuilt paths. This recovery applies only to purchased
# completed sections; the frontend scopes it to that campaign mission.
func _invalidate_reclaim_preview() -> void:
	if has_meta(RECLAIM_PREVIEW_META):remove_meta(RECLAIM_PREVIEW_META)


func preview_training_road_reclaim(cell: Vector2i) -> bool:
	if finished or failed or not roads.has(cell):return false
	var cached:Array=get_meta(RECLAIM_PREVIEW_META,[])
	if cached.size()==2 and cached[0]==cell:return cached[1]
	var allowed:=can_reclaim_training_road(cell)
	set_meta(RECLAIM_PREVIEW_META,[cell,allowed])
	return allowed


func can_reclaim_training_road(cell: Vector2i) -> bool:
	if workshop_bay_owner(cell)!=cell or _is_pad_approach(cell) or _is_dock_approach(cell) or not classic_power or not staged_build or not roads.has(cell) or finished or failed or [structures,construction_sites].any(func(records): return records.keys().any(func(p): return (records[p].has("pad_facing") and p+records[p].pad_facing==cell) or (records[p].has("full_power_facing") and p+records[p].full_power_facing==cell) or (records[p].has("refinery_facing") and p+records[p].refinery_facing==cell) or (records[p].has("super_facing") and cell in [p+records[p].super_facing,p+records[p].super_facing+super_side(records[p].super_facing)]))):
		return false
	var kept := {base: true}
	var queue: Array[Vector2i] = [base]
	var cursor := 0
	while cursor < queue.size():
		var p := queue[cursor]
		cursor += 1
		if structures.get(p,{}).has("full_power_facing") or structures.get(p,{}).has("pad_facing") or structures.get(p,{}).has("support_facing") or structures.get(p,{}).has("dock_facing"): continue
		for d in DIRECTIONS:
			var n: Vector2i = p + d
			var heading:Vector2i=structures.get(n,{}).get("full_power_facing",structures.get(n,{}).get("pad_facing",-structures.get(n,{}).get("dock_facing",Vector2i.ZERO)))
			if heading!=Vector2i.ZERO and (p!=n+heading or not roads.has(p)):continue
			if n != cell and not kept.has(n) and not slug_drains.has(n) and (roads.has(n) or structures.has(n)):
				kept[n] = true
				queue.append(n)
	for p in structures:
		if _connected.has(p) and not kept.has(p):
			return false
	for p in construction_sites:
		var heading:Vector2i=construction_sites[p].get("full_power_facing",construction_sites[p].get("pad_facing",-construction_sites[p].get("dock_facing",Vector2i.ZERO)))
		if heading!=Vector2i.ZERO and _connected.has(p+heading) and not kept.has(p+heading):return false
		var old_access := false
		var new_access := false
		for d in DIRECTIONS:
			old_access = old_access or _connected.has(p + d)
			new_access = new_access or kept.has(p + d)
		if old_access and not new_access:
			return false
	return true

func reclaim_training_road(cell: Vector2i) -> bool:
	if not can_reclaim_training_road(cell):
		return false
	roads.erase(cell)
	ore += 2
	_dirty = true
	_update_power()
	_check_objective()
	message = "Лишняя дорожка разобрана. На склад вернулось 2 руды."
	return true
# Ordinary PC field removal leaves physical rubble, not a refund. Keep
# the bespoke early recovery and structural frontage rules separate.
func can_remove_field_road(cell:Vector2i)->bool:
	return not finished and not failed and (allowed_modes.is_empty() or allowed_modes.has("road")) and not parked_vehicles.has(cell) and not recharge_cells.has(cell) and _can_rock_stamp_road(cell)

func remove_field_road(cell:Vector2i)->bool:
	if not can_remove_field_road(cell):return false
	roads.erase(cell)
	_add_rubble(cell)
	_dirty=true
	_update_power()
	_check_objective()
	message="Энергопуть разобран. Расчистите щебень, чтобы проложить путь снова."
	return true

# Only an explicitly authored scenario enables this policy, after hydration.
# Metadata is intentionally not a serialized script property. The value is
# the *committed* positive-stock test, not a second store of crystals.
const STORED_RESERVE_META := &"stored_reserve_power"

func _set_stored_reserve_enabled(enabled: bool) -> void:
	if enabled and classic_power and not battery_mode:
		set_meta(STORED_RESERVE_META, crystals > 0)
	elif has_meta(STORED_RESERVE_META):
		remove_meta(STORED_RESERVE_META)

func rehydrate_stored_reserve_power(enabled: bool) -> void:
	_invalidate_reclaim_preview()
	_set_stored_reserve_enabled(enabled)
	if has_meta(STORED_RESERVE_META):
		_update_power()

func _change_stored_crystals(delta: int) -> void:
	# Reservations remove stock now; cargo joins stock only when deposited.
	# Do not update power while a multi-operation action is still assembling.
	crystals += delta

func _stored_reserve_dirty() -> bool:
	return has_meta(STORED_RESERVE_META) and bool(get_meta(STORED_RESERVE_META)) != (crystals > 0)

func _commit_stored_reserve() -> void:
	if not _stored_reserve_dirty():
		return
	set_meta(STORED_RESERVE_META, crystals > 0)
	_update_power()
	_dirty = true
	if not finished and not failed:
		_check_objective()

func _update_power() -> void:
	if not pending_repairs().is_empty() or parked_vehicles.values().any(func(rig):return rig.get("driver_requested",false)):_dirty=true
	_invalidate_reclaim_preview()
	# The Tool Store seeds network connectivity; in classic mode a connected
	# Teleport Pad does not receive power until a Power Station joins that network.
	_connected = {base: true}
	for p in roads:
		roads[p] = false
	for structure in structures.values():
		structure.powered = false
	var frontier: Array[Vector2i] = [base]
	var index := 0
	var station_connected := false
	var apron_owners := geology_apron_owners(structures,{})
	while index < frontier.size():
		var p := frontier[index]
		index += 1
		if roads.has(p):
			roads[p] = true
		elif structures[p].kind == "power_station":
			if not has_meta(STORED_RESERVE_META) or not structures[p].get("manual_off",false):
				station_connected = true
		var outgoing_refinery:Vector2i=structures.get(p,{}).get("refinery_facing",Vector2i.ZERO)
		if outgoing_refinery!=Vector2i.ZERO or structures.get(p,{}).has("super_facing") or structures.get(p,{}).has("workshop_facing") or structures.get(p,{}).has("full_power_facing") or structures.get(p,{}).has("pad_facing") or structures.get(p,{}).has("support_facing") or structures.get(p,{}).has("dock_facing"):
			# The connected front road has already entered the network; no rear/side socket.
			continue
		var ports: Array[Vector2i] = [p]
		var geo: Vector2i = structures.get(p,{}).get("geo_facing",Vector2i.ZERO)
		if geo != Vector2i.ZERO:
			ports.append(p+geo)
		for port in ports:
			for d in DIRECTIONS:
				var n: Vector2i = apron_owners.get(port+d,port+d)
				var plant: Vector2i = structures.get(n, {}).get("full_power_facing",structures.get(n, {}).get("plant_facing", Vector2i.ZERO))
				if plant != Vector2i.ZERO and (port != n + plant or not roads.has(p)):
					continue
				var pad_heading:Vector2i=structures.get(n,{}).get("pad_facing",structures.get(n,{}).get("support_facing",Vector2i.ZERO))
				if pad_heading!=Vector2i.ZERO and (port!=n+pad_heading or not roads.has(p)): continue
				var refinery: Vector2i = structures.get(n,{}).get("refinery_facing",Vector2i.ZERO)
				if refinery!=Vector2i.ZERO and (port!=n+refinery or not roads.has(p)):
					continue
				var workshop_heading:Vector2i=structures.get(n,{}).get("workshop_facing",Vector2i.ZERO)
				if workshop_heading!=Vector2i.ZERO and (not roads.has(p) or port!=n+workshop_heading): continue
				var super_heading:Vector2i=structures.get(n,{}).get("super_facing",Vector2i.ZERO)
				if super_heading!=Vector2i.ZERO and (not roads.has(p) or port not in [n+super_heading,n+super_heading+super_side(super_heading)]):
					continue
				var facing: Vector2i = structures.get(n, {}).get("dock_facing", Vector2i.ZERO)
				if facing != Vector2i.ZERO and (port != n - facing or not roads.has(p)):
					continue
				if not _connected.has(n) and not slug_drains.has(n) and (roads.has(n) or (structures.has(n) and int(structures[n].get("integrity", 100)) >= 50)):
					_connected[n] = true
					frontier.append(n)
	var energized := not battery_mode
	if classic_building_return() and not classic_power and not station_connected:energized=false
	if has_meta(STORED_RESERVE_META):
		energized = station_connected and bool(get_meta(STORED_RESERVE_META))
	elif battery_mode:
		energized = station_charge.keys().any(func(cell): return _connected.has(cell) and float(station_charge[cell]) > 0.0)
	if not energized:
		for road in roads:
			roads[road] = false
	for p in structures:
		var building: Dictionary = structures[p]
		building.powered = _connected.has(p) and (
			p == base or (energized and (not classic_power or building.kind != "teleport_pad" or station_connected)))
		if battery_mode and building.kind == "power_station":
			building.powered = _connected.has(p) and float(station_charge.get(p, 0.0)) > 0.0
		if building.get("manual_off", false):
			building.powered = false

func _construction_cost_error(ore_cost: int, crystal_cost: int) -> String:
	return "Не хватает ресурсов. Нужно руды: %d, кристаллов: %d." % [ore_cost, crystal_cost]

func _pay(ore_cost: int, crystal_cost: int) -> bool:
	if ore < ore_cost or crystals < crystal_cost:
		message = _construction_cost_error(ore_cost, crystal_cost)
		return false
	ore -= ore_cost
	_change_stored_crystals(-crystal_cost)
	return true

func _pay_construction() -> bool:
	return _pay(BUILD_ORE, BUILD_CRYSTALS)

func preview_dock_footprint(cell: Vector2i, facing: Vector2i) -> Dictionary:
	var land := cell - facing
	var berth := cell + facing
	var result := {"land":land,"berth":berth,"valid":false}
	if finished or failed or not DIRECTIONS.has(facing) or (not allowed_modes.is_empty() and not allowed_modes.has("docks")):
		return result
	if fog_enabled and (not revealed.has(land) or not revealed.has(cell) or not revealed.has(berth)):
		return result
	if not roads.get(land, false) or workshop_bay_owner(land)!=land or parked_vehicles.has(land) or not _construction_dependencies_met("docks") or cells.get(cell) != "floor" or cells.get(berth) != "water":
		return result
	if roads.has(cell) or structures.has(cell) or construction_sites.has(cell) or recharge_cells.has(cell) or stranded.has(cell) or piles.has(cell) or parked_vehicles.has(cell) or _erosion_cells.has(cell) or _erosion_cells.has(land) or ceiling_hazards.has(cell) or ceiling_hazards.has(land) or cell==_landslide_cell or land==_landslide_cell or collapse_sources.values().any(func(h):return h.target in [cell,land]) or geology_apron_owner(cell) != cell or refinery_back_owner(cell)!=cell or experimental_plant_body_owner(cell)!=cell:
		return result
	if workers.any(func(w): return w.state != "evacuated" and (w.cell == cell or w.path.has(cell) or cell in [w.target,w.boarding_cell,w.pile_cell,w.supply_site])):
		return result
	if not _dock_berth_free(berth):
		return result
	for records in [structures, construction_sites]:
		for anchor in records:
			var record: Dictionary = records[anchor]
			if record.has("dock_facing") and Vector2i(anchor) + Vector2i(record.dock_facing) == berth:
				return result
	var before:=_experimental_plant_reachable([])
	var after:=_experimental_plant_reachable([cell])
	for p in before:
		if p!=cell and not after.has(p):return result
	result.valid = after.has(land) and _route(base,land,false,false,false,fog_enabled)!=null
	return result

func request_oriented_dock(cell: Vector2i, facing: Vector2i) -> bool:
	var accepted := _apply_request_oriented_dock(cell,facing)
	_commit_stored_reserve()
	return accepted

func _apply_request_oriented_dock(cell: Vector2i, facing: Vector2i) -> bool:
	if not preview_dock_footprint(cell, facing).valid:
		message = "Нужны свободный центр на берегу, запитанный вход и разведанная свободная вода."
		return false
	if not _pay(8, 1):
		return false
	construction_sites[cell] = {"kind":"docks","delivered":0,"total":9,"ore":8,"crystals":1,"dock_facing":facing}
	_dirty = true
	message = "Фундамент доков заложен. Шахтёры доставят материалы со склада."
	return true

func _dock_berth_free(berth: Vector2i, owner: Dictionary = {}) -> bool:
	return cells.get(berth) == "water" and (not fog_enabled or revealed.has(berth)) and not _rapid_berth_taken(berth) and not (berth == cargo_carrier_cell and not cargo_carrier_recovered) and not workers.any(func(w): return not is_same(w, owner) and (w.cell == berth or (w.state == "launching" and w.ferry_home == berth)))

func _dock_water(dock: Vector2i) -> Vector2i:
	var facing: Vector2i = structures.get(dock, {}).get("dock_facing", Vector2i.ZERO)
	if facing != Vector2i.ZERO:
		var berth := dock + facing
		return berth if _dock_berth_free(berth) else NONE
	for d in DIRECTIONS:
		var cell: Vector2i = dock + d
		if cells.get(cell, "") == "water" and not _rapid_berth_taken(cell) and _dock_berth_owner(cell) in [NONE,dock]:
			return cell
	return NONE

# Authored runtime data, deliberately not a script property captured by MissionSave.
const TRAINING_RIDER_DOCK_META := &"training_rider_dock"
const VEHICLE_LESSON_META := &"classic_vehicle_lesson"
const LESSON_WATER_TARGET := Vector2i(4,9)
const LESSON_LAVA_TARGET := Vector2i(14,3)
const LESSON_FLIGHT_TARGET := Vector2i(15,3)

func vehicle_lesson()->Dictionary:
	return get_meta(VEHICLE_LESSON_META,{})

func set_vehicle_lesson(progress:Dictionary)->void:
	if progress.is_empty():
		if has_meta(VEHICLE_LESSON_META):remove_meta(VEHICLE_LESSON_META)
	else:
		set_meta(VEHICLE_LESSON_META,progress.duplicate(true))

func _mark_vehicle_lesson(key:String)->void:
	if not has_meta(VEHICLE_LESSON_META):return
	var progress:=vehicle_lesson()
	progress[key]=true
	set_meta(VEHICLE_LESSON_META,progress)

func _vehicle_lesson_met()->bool:
	var progress:=vehicle_lesson()
	return progress.is_empty() or (progress.water and progress.flight)


func get_training_rider_dock() -> Vector2i:
	return get_meta(TRAINING_RIDER_DOCK_META, NONE)

func set_training_rider_dock(cell: Vector2i) -> void:
	if cell != NONE and structures.get(cell, {}).get("kind", "") == "docks":
		set_meta(TRAINING_RIDER_DOCK_META, cell)
	elif has_meta(TRAINING_RIDER_DOCK_META):
		remove_meta(TRAINING_RIDER_DOCK_META)

func _order_rider(cell: Vector2i, cargo_carrier := false) -> void:
	var dock: Dictionary = structures.get(cell, {})
	var water := _dock_water(cell)
	if dock.get("kind", "") != "docks" or not dock.get("powered", false) or water == NONE:
		message = "Выберите запитанные доки у воды."
		return
	var practice := cell == get_training_rider_dock()
	if practice and cargo_carrier:
		message = "Учебные доки предназначены для Rapid Rider."
		return
	if practice and workers.any(func(w): return w.ferry_dock == cell and (w.state == "launching" or w.vehicle == "rapid_rider" or w.has("rapid_berth"))):
		message = "Учебный Rapid Rider уже используется."
		return
	if cargo_carrier:
		water = _cargo_launch_water(cell)
		if water == NONE or (fog_enabled and not revealed.has(cell)) or workers.any(func(w): return w.state == "launching" and w.ferry_dock == cell):
			message = "Нужны разведанные доки со свободным участком воды."
			return
	var nearest: Dictionary = {}
	var best = null
	for w in workers:
		if w.state != "idle" or w.vehicle != "" or w.has("rapid_berth") or ((strict_sailor or cargo_carrier or practice) and not w.get("sailor", false)):
			continue
		var path = _route(w.cell, cell, false, false, false, cargo_carrier and fog_enabled)
		if path != null and (best == null or path.size() < best.size()):
			nearest = w
			best = path
	if best == null:
		message = "Нужен свободный моряк, который может дойти до доков." if strict_sailor or cargo_carrier or practice else "Нужен свободный пеший шахтёр, который может дойти до доков."
		return
	var cost := 0 if practice else (4 if cargo_carrier else 2)
	if not _pay(0, cost):
		return
	nearest.boarding_cell = cell
	nearest.boarding_cost = Vector2i(0, cost)
	nearest.boarding_vehicle = "cargo_carrier" if cargo_carrier else ""
	nearest.state = "launching"
	nearest.path = best
	nearest.ferry_home = water
	nearest.ferry_dock = cell
	message = "Моряк идёт к учебному Rapid Rider." if practice else ("Моряк идёт к докам за Cargo Carrier." if cargo_carrier else "Шахтёр идёт к докам за Rapid Rider.")

func _cargo_launch_water(dock: Vector2i, owner: Dictionary = {}) -> Vector2i:
	var facing: Vector2i = structures.get(dock, {}).get("dock_facing", Vector2i.ZERO)
	if facing != Vector2i.ZERO:
		var berth := dock + facing
		return berth if _dock_berth_free(berth, owner) else NONE
	for d in DIRECTIONS:
		var cell: Vector2i = dock + d
		if cells.get(cell, "") != "water" or _rapid_berth_taken(cell) or not _dock_berth_owner(cell) in [NONE,dock] or (fog_enabled and not revealed.has(cell)) or (cell == cargo_carrier_cell and not cargo_carrier_recovered):
			continue
		if not workers.any(func(w): return not is_same(w, owner) and (w.cell == cell or (w.state == "launching" and w.ferry_home == cell))):
			return cell
	return NONE

func _dispatch_ferry() -> void:
	for w in workers:
		if w.vehicle != "rapid_rider" or w.state != "idle" or w.get("rider_manual", false):
			continue
		var best = null
		var target := NONE
		for crew in stranded:
			if workers.any(func(w2): return w2.ferry_target == crew):
				continue
			var path = _route(w.cell, crew, true, true)
			if path != null and (best == null or path.size() < best.size()):
				best = path
				target = crew
		if best != null:
			w.ferry_target = target
			w.path = best
			w.state = "ferry_pickup"

# Clear idle builders through the actual land entrance, not by jumping
# them out of the landing deck. A moored sailor retains their chosen berth.
func _clear_dock_worker(w:Dictionary,dock:Vector2i)->void:
	var facing:Vector2i=structures.get(dock,{}).get("dock_facing",Vector2i.ZERO)
	if facing==Vector2i.ZERO or w.cell!=dock or w.state!="idle" or w.has("rapid_berth") or not w.cargo.is_empty() or not w.cargo_units.is_empty():return
	var land:=dock-facing
	var route=_route(dock,land,false,false,false,fog_enabled)
	if route==null:return
	w.target=land
	w.path=route
	w.state="direct_move"

func _tick_ferry(w: Dictionary) -> void:
	if w.state == "launching":
		if not structures[w.boarding_cell].powered:
			_cancel_boarding(w)
			return
		if structures[w.ferry_dock].has("dock_facing"):
			for other in workers:
				if not is_same(other,w):_clear_dock_worker(other,w.ferry_dock)
			if workers.any(func(other):return not is_same(other,w) and other.cell==w.ferry_dock and other.state!="evacuated"):
				return
		var commissioned: bool = w.boarding_vehicle == "cargo_carrier"
		if commissioned:
			var water := _cargo_launch_water(w.ferry_dock, w)
			if water == NONE:
				message = "Cargo Carrier ждёт свободного выхода на воду."
				return
			w.ferry_home = water
		elif _rapid_berth_taken(w.ferry_home) or (structures[w.ferry_dock].has("dock_facing") and not _dock_berth_free(w.ferry_home, w)):
			_cancel_boarding(w)
			return
		var paid: int = w.boarding_cost.y
		w.boarding_cost = Vector2i.ZERO
		w.boarding_cell = NONE
		w.vehicle = "cargo_carrier" if commissioned else "rapid_rider"
		if paid > 0:
			w["water_paid_crystals"] = paid
		if not commissioned and w.ferry_dock == get_training_rider_dock():
			w["rider_manual"] = true
		w.boarding_vehicle = ""
		w.cell = w.ferry_home
		_idle(w)
		message = "Cargo Carrier спущен на воду." if commissioned else "Rapid Rider спущен на воду."
		vehicle_teleported.emit("teleport_vehicle",w.cell)
		_check_objective()
		return
	if w.state == "ferry_pickup":
		var target: Vector2i = w.ferry_target
		w.ferry_target = NONE
		if not stranded.has(target):
			_idle(w)
			return
		stranded.erase(target)
		w.ferry_passenger = true
		w.state = "ferry_return"
		var home = _route(w.cell, w.ferry_home, false, true)
		assert(home != null, "Ferry must be on its dock's water network.")
		w.path = home
		mechanism_audio_event.emit("dock_load",w.cell)
		message = "Шахтёр на борту Rapid Rider; катер возвращается к докам."
		return
	_add_worker(w.ferry_dock)
	_clear_dock_worker(workers.back(),w.ferry_dock)
	w.ferry_passenger = false
	rescued += 1
	water_rescued += 1
	mechanism_audio_event.emit("dock_unload",w.ferry_dock)
	_idle(w)
	message = "Rapid Rider доставил спасённого шахтёра к докам."
	worker_rescued.emit(workers.size()-1,w.ferry_dock,true)
	_check_objective()

# Ship a paid aquatic hull into a free berth without inventing a sailor.
func request_empty_rider(dock:Vector2i)->Vector2i:
	return request_empty_water_vehicle(dock,"rapid_rider")

func request_empty_water_vehicle(dock:Vector2i,kind:String)->Vector2i:
	if not WATER_RETURNABLE.has(kind):return NONE
	var mode:String="vehicle_empty_carrier" if kind=="cargo_carrier" else "vehicle_empty_rider"
	var model:String="Cargo Carrier" if kind=="cargo_carrier" else "Rapid Rider"
	if finished or failed or (not allowed_modes.is_empty() and not allowed_modes.has(mode)):return NONE
	var b:Dictionary=structures.get(dock,{})
	if b.get("kind")!="docks" or not b.get("powered",false) or (fog_enabled and not revealed.has(dock)) or not _dependency_specs_met(_empty_water_base_specs()):
		message="Для %s нужны запитанные доки, электростанция, телеплощадка и склад."%model
		return NONE
	# PC manual p77: a large water vehicle ships at the Docks after the
	# heavy base is available. The game's upgraded Super is level 2 here.
	if kind=="cargo_carrier" and (not _classic_heavy_dependencies() or not _has_powered_building("super_teleport",2)):
		message="Для Cargo Carrier нужны запитанные станция воздуха II и улучшенный супертелепорт."
		return NONE
	if dock==get_training_rider_dock():
		message="В учебных доках используйте учебный Rapid Rider."
		return NONE
	var water:=_cargo_launch_water(dock)
	if water==NONE or stranded.has(water) or workers.any(func(w):return w.state!="evacuated" and ((w.ferry_home==water and (w.vehicle in WATER_RETURNABLE or w.has("rapid_berth") or w.state=="launching")) or (w.vehicle in WATER_RETURNABLE and water in w.path))) or _route(base,dock,false,false,false,fog_enabled)==null:
		message="Нужны свободная разведанная вода и сухой проход к докам."
		return NONE
	var cost:int=WATER_RETURNABLE[kind]
	if not _pay(0,cost):return NONE
	parked_vehicles[water]={"kind":kind,"upgraded":false,"dock_origin":dock,"water_paid_crystals":cost}
	_dirty=true
	message="%s в доках без экипажа. Выберите судно и назначьте моряка."%model
	_commit_stored_reserve()
	vehicle_teleported.emit("teleport_vehicle",water)
	empty_vehicle_arrived.emit(water)
	return water

func parked_board_role(rig:Dictionary)->String:
	return "sailor" if rig.get("kind") in WATER_RETURNABLE else "pilot" if rig.get("kind")=="tunnel_scout" else "driver"

func parked_board_target(cell:Vector2i)->Vector2i:
	var rig:Dictionary=parked_vehicles.get(cell,{})
	return rig.get("dock_origin",cell)

func _rider_board_powered(rig:Dictionary)->bool:
	return rig.get("kind") not in WATER_RETURNABLE or structures.get(rig.get("dock_origin",NONE),{}).get("powered",false)

# Separate shipment: a real paid hull exists without a worker, using the
# already-supported persistent parking model. Keep the existing quick order.
func request_empty_vehicle(pad:Vector2i,kind:String)->Vector2i:
	if kind!="hover_scout" and not INDEPENDENT_VEHICLE_COSTS.has(kind):return NONE
	var tool: String={"small_truck":"vehicle_empty_truck","small_digger":"vehicle_empty_digger","hover_scout":"vehicle_empty_scout","tunnel_scout":"vehicle_empty_tunnel","loader_dozer":"vehicle_empty_dozer","granite_grinder":"vehicle_empty_grinder","chrome_crusher":"vehicle_empty_chrome","large_laser_cutter":"vehicle_empty_large_cutter","small_laser_cutter":"vehicle_empty_small_cutter"}[kind]
	var model: String={"small_truck":"Самосвал","small_digger":"Small Digger","hover_scout":"Hover Scout","tunnel_scout":"Tunnel Scout","loader_dozer":"Loader Dozer","granite_grinder":"Granite Grinder","chrome_crusher":"Chrome Crusher","large_laser_cutter":"Large Mobile Laser Cutter","small_laser_cutter":"Small Mobile Laser Cutter"}[kind]
	var cost: int=int(INDEPENDENT_VEHICLE_COSTS.get(kind,1))
	if finished or failed or not vehicle_parking or (not allowed_modes.is_empty() and not allowed_modes.has(tool)):return NONE
	var heavy:bool=kind in INDEPENDENT_SUPER_KINDS
	if heavy:pad=geology_apron_owner(pad)
	var station:Dictionary=structures.get(pad,{})
	if station.get("kind")!=("super_teleport" if heavy else "teleport_pad") or not station.get("powered",false) or (fog_enabled and not revealed.has(pad)) or not _has_powered_building("support_station"):
		message=("Для пустого %s нужны запитанный супертелепорт и станция воздуха." % model) if heavy else "Для пустой машины нужны запитанная телеплощадка и станция воздуха."
		return NONE
	if _empty_vehicle_requires_power(kind) and not _has_powered_building("power_station"):
		message="Для %s нужна действующая электростанция." % model
		return NONE
	if (not heavy and _empty_vehicle_launch_level(kind)>0 and station.level<_empty_vehicle_launch_level(kind)) or (kind=="loader_dozer" and not _has_powered_building("teleport_pad",2)):
		message="Для %s нужна запитанная телеплощадка II уровня." % model
		return NONE
	if kind=="small_laser_cutter" and not _has_powered_building("tool_store",1):
		message="Для малого резака нужен запитанный склад."
		return NONE
	if _empty_vehicle_requires_classic_heavy(kind) and not _classic_heavy_dependencies():
		message="Для %s нужны запитанные склад, телеплощадка I, электростанция и станция воздуха II." % model
		return NONE
	if heavy and _empty_vehicle_launch_level(kind)>0 and station.level<_empty_vehicle_launch_level(kind):
		message="Для %s нужен улучшенный супертелепорт." % model
		return NONE
	if workers.any(func(w):return w.state=="boarding" and w.boarding_cell==pad):
		message="Телеплощадка занята, дождитесь посадки."
		return NONE
	var bay:=NONE
	if heavy:
		# The two-block Super Teleport deck uses its existing visual center
		# and heading for an empty large vehicle, not an ordinary floor slot.
		if not _full_super_record(station):
			message="Для пустой тяжёлой машины нужна полноценная площадка супертелепорта."
			return NONE
		var second:Vector2i=pad+super_side(station.super_facing)
		var deck:Array=[pad,second]
		if deck.any(func(c):return cells.get(c)!="floor" or (fog_enabled and not revealed.has(c)) or parked_vehicles.has(c) or piles.has(c) or _erosion_cells.has(c)) or workers.any(func(w):return w.state!="evacuated" and (w.cell in deck or w.target in deck or w.path.any(func(c):return c in deck))):
			message="Освободите обе клетки платформы супертелепорта."
			return NONE
		if _route(base,pad,false,false,false,fog_enabled)==null:
			message="Нет разведанного сухого прохода к платформе."
			return NONE
		bay=pad
	else:
		for d in DIRECTIONS:
			var candidate:Vector2i=pad+d
			if cells.get(candidate,"") not in ["floor","rubble"] or (fog_enabled and not revealed.has(candidate)) or structures.has(candidate) or construction_sites.has(candidate) or parked_vehicles.has(candidate) or piles.has(candidate) or stranded.has(candidate) or recharge_cells.has(candidate) or _erosion_cells.has(candidate) or _is_pad_approach(candidate) or _is_dock_approach(candidate) or geology_apron_owner(candidate)!=candidate or refinery_back_owner(candidate)!=candidate or experimental_plant_body_owner(candidate)!=candidate or workshop_bay_owner(candidate)!=candidate:continue
			if workers.any(func(w):return w.cell==candidate or w.target==candidate or candidate in w.path):continue
			if _route(pad,candidate,false,false,false,fog_enabled)==null:continue
			bay=candidate;break
		if bay==NONE:
			message="Нет свободной разведанной клетки для пустой машины возле площадки."
			return NONE
	if not _pay(0,cost):return NONE
	parked_vehicles[bay]={"kind":kind,"upgraded":false,"vehicle_paid_crystals":cost}
	if INDEPENDENT_VEHICLE_COSTS.has(kind):parked_vehicles[bay]["independent_driver"]=true
	if MOBILE_MINING_RESISTANCE.has(kind):parked_vehicles[bay]["progressive_mining"]=true
	if heavy:parked_vehicles[bay]["on_super_pad"]=true
	_dirty=true
	message="%s доставлен без экипажа. Выберите машину и назначьте %s." % [model,"пилота" if kind=="tunnel_scout" else "водителя"]
	_commit_stored_reserve()
	vehicle_teleported.emit("teleport_vehicle",bay)
	empty_vehicle_arrived.emit(bay)
	return bay

func has_independent_driver_request(cell:Vector2i)->bool:
	var rig:Dictionary=parked_vehicles.get(cell,{})
	return rig.get("kind") in WATER_RETURNABLE or rig.get("kind")=="hover_scout" or (INDEPENDENT_VEHICLE_COSTS.has(rig.get("kind","")) and rig.get("independent_driver",false))

func request_empty_vehicle_driver(cell:Vector2i)->void:
	var rig:Dictionary=parked_vehicles.get(cell,{})
	if finished or failed or not has_independent_driver_request(cell) or (fog_enabled and not revealed.has(cell)):return
	if rig.get("driver_requested",false):
		rig.erase("driver_requested")
		_dirty=true
		message="Запрос моряка отменён." if rig.kind in WATER_RETURNABLE else "Запрос пилота отменён." if rig.kind=="tunnel_scout" else "Запрос водителя отменён."
		return
	if workers.any(func(w):return w.state=="boarding_parked" and w.target==cell):return
	rig["driver_requested"]=true
	if not service_jobs_enabled():_dispatch_empty_vehicle_drivers()
	_dirty=true
	if rig.get("driver_requested",false):message=("Моряк" if rig.kind in WATER_RETURNABLE else "Пилот" if rig.kind=="tunnel_scout" else "Водитель")+(" в очереди: на паузе в приоритетах." if service_jobs_enabled() and not job_enabled("driver") else " в очереди; при необходимости шахтёр пройдёт обучение.")

func _dispatch_empty_vehicle_drivers()->void:
	var pending:Dictionary={}
	for cell in parked_vehicles:
		var rig:Dictionary=parked_vehicles[cell]
		if not rig.get("driver_requested",false):continue
		if workers.any(func(w):return w.state=="boarding_parked" and w.target==cell):
			rig.erase("driver_requested")
			continue
		if not _rider_board_powered(rig):continue
		var role: String=parked_board_role(rig)
		var candidate:=-1
		var best=null
		for i in workers.size():
			var w:Dictionary=workers[i]
			if w.state!="idle" or w.vehicle!="" or not w.get(role,false) or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.has("rapid_berth"):continue
			var route=_route(w.cell,parked_board_target(cell),false,false,false,fog_enabled)
			if route!=null and (best==null or route.size()<best.size()):
				best=route;candidate=i
		if candidate>=0:
			request_parked_board(candidate,cell)
			if workers[candidate].state=="boarding_parked":rig.erase("driver_requested")
		else:
			if not pending.has(role):pending[role]=[]
			pending[role].append(parked_board_target(cell))
	for role:String in pending:
		# A qualified miner already driving or committed to a specific hull
		# is not part of the free specialist pool. Otherwise a single mounted
		# Driver/Pilot/Sailor prevents all later vehicles from being staffed.
		# Keep one trainee per role in transit and let genuinely free foot
		# specialists finish their ordinary work before training another.
		if workers.any(func(w):return _independent_training_reserved(w,role)):continue
		if not workers.any(func(w):return w.state=="idle" and w.vehicle=="" and not w.get(role,false)):continue
		var school: String="docks" if role=="sailor" else "teleport_pad" if role=="pilot" else "support_station"
		for station in structures:
			if structures[station].kind!=school or not structures[station].powered or (fog_enabled and not revealed.has(station)):continue
			# Don't train a replacement on a disconnected island. At least
			# one pending paid hull must have a known dry route from school.
			# This bounded check runs only on the dispatch path, after
			# ordinary idle qualified candidates have already been tried.
			if not pending[role].any(func(destination):return _route(station,destination,false,false,false,fog_enabled)!=null):continue
			var prior_message:=message
			_train_role(station,role)
			if workers.any(func(w):return w.state=="training_"+role):break
			message=prior_message

func _independent_training_reserved(w:Dictionary,role:String)->bool:
	if w.state=="training_"+role:return true
	if not (w.get(role,false) and w.vehicle=="" and w.state not in ["evacuated","carrier_stowed","boarding_parked","boarding","launching","recovering"] and not w.get("ferry_passenger",false) and not w.has("rapid_berth")):return false
	# All free, qualified idle workers were already tested against every
	# remaining pending hull. A foot specialist who cannot reach one is
	# not an available replacement; another reachable school may train.
	# Busy qualified miners can still complete their existing commitment.
	return w.state!="idle" or not w.cargo.is_empty() or not w.cargo_units.is_empty()

func parked_return_value(cell:Vector2i)->int:
	var rig:Dictionary=parked_vehicles.get(cell,{})
	return int(rig.get("water_paid_crystals",0)) if rig.get("kind") in WATER_RETURNABLE else int(rig.get("vehicle_paid_crystals",0)) if has_independent_driver_request(cell) else 0

func empty_vehicle_return_site(cell:Vector2i)->Vector2i:
	if parked_return_value(cell)<=0 or finished or failed or (fog_enabled and not revealed.has(cell)) or workers.any(func(w):return w.cell==cell or w.target==cell and w.state=="boarding_parked"):
		return NONE
	var rig:Dictionary=parked_vehicles[cell]
	if rig.kind in WATER_RETURNABLE:
		return _water_return_berth_site(cell).get("land",NONE)
	if rig.get("on_super_pad",false):
		var pad:Dictionary=structures.get(cell,{})
		if pad.get("kind")!="super_teleport" or not pad.has("super_facing"):return NONE
		var facing:Vector2i=pad.super_facing
		var side:=cell+super_side(facing)
		if workers.any(func(w):return w.cell==side):return NONE
		# Leave return crystals on one of the existing foreground ground roads,
		# not inside the two-cell building where loose piles are invalid.
		for tile in [cell+facing,side+facing]:
			if cells.get(tile) not in ["floor","rubble"] or (fog_enabled and not revealed.has(tile)) or not roads.has(tile) or _erosion_cells.has(tile) or structures.has(tile) or construction_sites.has(tile) or piles.has(tile) or parked_vehicles.has(tile) or recharge_cells.has(tile) or stranded.has(tile) or workers.any(func(w):return w.cell==tile):continue
			if geology_apron_owner(tile)!=tile or refinery_back_owner(tile)!=tile or experimental_plant_body_owner(tile)!=tile or workshop_bay_owner(tile)!=tile:continue
			return tile
		return NONE
	return cell if cells.get(cell,"") in ["floor","rubble"] and not _erosion_cells.has(cell) and not piles.has(cell) else NONE

func can_return_empty_vehicle(cell:Vector2i)->bool:
	return empty_vehicle_return_site(cell)!=NONE

func request_return_empty_vehicle(cell:Vector2i)->bool:
	var pile_cell:=empty_vehicle_return_site(cell)
	if pile_cell==NONE:return false
	var count:=parked_return_value(cell)
	parked_vehicles.erase(cell)
	piles[pile_cell]={"ore":0,"crystal":count,"return_crystal":count}
	_dirty=true
	message="Пустая машина возвращена. Кристаллы остаются на земле."
	vehicle_teleported.emit("teleport_depart",cell)
	return true

func _order_vehicle(cell: Vector2i, vehicle: String) -> void:
	var classic_grinder:=classic_grinder_delivery() and vehicle=="granite_grinder"
	var classic_heavy:bool=classic_grinder_delivery() and vehicle in ["granite_grinder","chrome_crusher","large_laser_cutter"]
	var heavy:=classic_grinder or vehicle in ["loader_dozer","chrome_crusher","large_laser_cutter"]
	if heavy:cell=geology_apron_owner(cell)
	if heavy and parked_vehicles.has(cell):
		message="Сначала освободите посадочную площадку."
		return
	var pad: Dictionary = structures.get(cell, {})
	var kind := "super_teleport" if heavy else "teleport_pad"
	if pad.get("kind", "") != kind or not pad.get("powered", false):
		message = "Выберите запитанный супертелепорт." if heavy else "Для доставки транспорта выберите запитанную телеплощадку."
		return
	if classic_heavy and not _classic_heavy_dependencies():
		message="Тяжёлой машине нужны запитанные склад, телеплощадка, электростанция и станция воздуха II."
		return
	if (pad.has("pad_facing") or (classic_grinder_delivery() and heavy)) and workers.any(func(w):return (w.vehicle!="" and (w.cell==cell or (heavy and geology_apron_owner(w.cell)==cell))) or (w.state=="boarding" and w.boarding_cell==cell)):
		message="Сначала освободите посадочную площадку."
		return
	if vehicle == "tunnel_scout" and (pad.level < 2 or not _has_powered_building("support_station")):
		message = "Для Tunnel Scout нужны запитанные улучшенная телеплощадка и станция жизнеобеспечения."
		return
	if vehicle == "chrome_crusher" and pad.level < 2:
		message = "Для Chrome Crusher нужен запитанный супертелепорт второго уровня."
		return
	if vehicle == "large_laser_cutter" and (pad.level < 2 or not structures.values().any(func(b): return b.kind == "support_station" and b.powered and b.level >= 2)):
		message = "Нужны запитанные супертелепорт и станция жизнеобеспечения второго уровня."
		return
	if vehicle == "small_laser_cutter" and (pad.level < 2 or not _has_powered_building("support_station")):
		message = "Нужны запитанные улучшенная телеплощадка и станция жизнеобеспечения."
		return
	var nearest: Dictionary = {}
	var best = null
	for w in workers:
		if w.state != "idle" or w.vehicle != "" or w.has("rapid_berth"):
			continue
		if vehicle == "tunnel_scout" and not w.get("pilot", false):
			continue
		if vehicle != "tunnel_scout" and (classic_grinder or strict_driver or vehicle in ["hover_scout", "loader_dozer", "chrome_crusher", "small_laser_cutter", "large_laser_cutter"]) and not w.get("driver", false):
			continue
		var path = _route(w.cell, cell, false)
		if path != null and (best == null or path.size() < best.size()):
			best = path
			nearest = w
	if best == null:
		if vehicle == "tunnel_scout":
			message = "Нужен свободный обученный пилот с проходом к телеплощадке."
			return
		message = "Нужен свободный водитель, который может дойти до площадки." if classic_grinder or strict_driver or vehicle in ["hover_scout", "loader_dozer", "chrome_crusher", "small_laser_cutter", "large_laser_cutter"] else "Нужен свободный шахтёр без транспорта, который может дойти до площадки."
		return
	var cost := Vector2i(BUILD_ORE, BUILD_CRYSTALS)
	if vehicle == "large_laser_cutter":
		cost = Vector2i(0, 4)
	elif vehicle == "small_laser_cutter":
		cost = Vector2i(0, 3)
	elif vehicle == "chrome_crusher":
		cost = Vector2i(0, 5)
	elif vehicle == "loader_dozer":
		cost = Vector2i(0, 4)
	elif vehicle == "tunnel_scout":
		cost = Vector2i(0, 3)
	elif vehicle == "hover_scout":
		if not _has_powered_building("support_station"):
			message = "Для Hover Scout нужна запитанная станция жизнеобеспечения."
			return
		cost = Vector2i(0, 1)
	elif vehicle == "small_truck":
		if not _has_powered_building("support_station"):
			message = "Для Small Transport Truck нужна запитанная станция жизнеобеспечения."
			return
		cost = Vector2i(0, 2)
	elif vehicle == "granite_grinder":
		if not _has_powered_building("power_station"):
			message = "Для этой машины нужна подключённая электростанция."
			return
		cost = Vector2i(0,3) if classic_grinder else Vector2i(4, 2)
	if not _pay(cost.x, cost.y):
		return
	nearest.boarding_cell = cell
	nearest.boarding_cost = cost
	nearest.state = "boarding"
	nearest.path = best
	nearest.boarding_vehicle = vehicle
	message = "Шахтёр идёт к телеплощадке за транспортом."

func _check_objective() -> void:
	if _stored_reserve_dirty():
		return # Evaluate against committed network state at the transaction boundary.
	var building_met := require_building.is_empty() or _has_powered_building(require_building)
	if require_building == TRAINING_POWER_UPGRADE_GOAL:
		# The original construction lesson has one final upgrade after the Pad lights up.
		building_met = _has_powered_building("teleport_pad") and _has_powered_building("power_station", 2)
	var vehicle_met := not require_vehicle or workers.any(func(w): return w.vehicle != "")
	if not required_vehicle_kind.is_empty():
		vehicle_met = workers.any(func(w): return w.vehicle == required_vehicle_kind)
	if not vehicle_lesson().is_empty(): vehicle_met=truck_delivered>=truck_delivery_goal and _vehicle_lesson_met()
	var road_met := not require_road or roads.values().has(true)
	var prevented: bool = collapse_sources.has(_landslide_source) and reinforced_walls.has(_landslide_source)
	var landslide_met: bool = not require_landslide_clear or ((_landslide_fired or prevented) and cells[_landslide_cell] != "rubble")
	var tools_met := required_tools.is_empty()
	if not tools_met:
		tools_met = workers.any(func(w): return required_tools.all(func(tool): return w.get("tools", []).has(tool)))
	var crystal_progress := crystals if stored_crystal_goal else delivered_crystals
	if crystal_progress >= goal and tools_met and (move_goal_cell == NONE or move_goal_reached) and truck_delivered >= truck_delivery_goal and building_met and vehicle_met and road_met and landslide_met and (not require_blast or blast_count > 0) and (recover_cell == NONE or recovered_vehicle) and (hq_cell == NONE or recovered_hq) and rescued >= rescue_goal and water_rescued >= water_rescue_goal and monsters_repelled >= monster_goal:
		finished = true
		message = "Миссия выполнена!"

func can_assign_drill_helper(cell: Vector2i) -> bool:
	return not _drill_helper_plan(cell).is_empty()

func request_drill_helper(cell: Vector2i) -> bool:
	var plan := _drill_helper_plan(cell)
	if plan.is_empty():
		return false
	if not assisted_drill_work.has(cell):
		assisted_drill_work[cell] = float(plan.primary.progress)
	var helper: Dictionary = plan.worker
	helper.target = cell
	helper.path = plan.path
	helper.state = "moving"
	message = "Шахтёр идёт помогать с другой стороны стены."
	return true

# Cheap contextual hint, deliberately without any pathfinding. The
# actual helper selection is attempted only on explicit player input.
func may_try_drill_helper(cell:Vector2i)->bool:
	return not finished and not failed and PcTempo.supports_assisted_hand_drilling(work_tempo,cells.get(cell,"")) and queued.has(cell) and not blast_cells.has(cell) and not reinforced_walls.has(cell) and staged_seam_remaining(cell)==0 and (not fog_enabled or revealed.has(cell))

func _drill_helper_plan(cell: Vector2i) -> Dictionary:
	if not may_try_drill_helper(cell):return {}
	var claimants := workers.filter(func(w): return w.target == cell)
	if claimants.size() != 1:
		return {}
	var primary: Dictionary = claimants[0]
	if not primary.state in ["moving","digging"] or primary.vehicle != "":
		return {}
	var primary_face: Vector2i = primary.cell if primary.path.is_empty() else primary.path.back()
	if (primary_face-cell).length_squared() != 1:
		return {}
	var plan := {}
	for w in workers:
		if w.state != "idle" or w.vehicle != "" or w.stun > 0.0 or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.has("rapid_berth") or (strict_tools and not w.get("tools",[]).has("drill")):
			continue
		for d in DIRECTIONS:
			var face: Vector2i = cell + d
			if face == primary_face or not cells.get(face,"") in ["floor","rubble","base"] or _erosion_cells.has(face) or (fog_enabled and not revealed.has(face)):
				continue
			var path = _route(w.cell,face,false,false,false,fog_enabled)
			if path != null and (plan.is_empty() or path.size() < plan.path.size()):
				plan = {"worker":w,"primary":primary,"path":path}
	return plan

func _relay_machine_matches(cell: Vector2i, vehicle: String) -> bool:
	if not has_meta(&"drill_relay") or cells.get(cell)!="dirt":return true
	if classic_drill_relay() and cell==DrillRelay.CLASSIC_HAND_FACE:return vehicle.is_empty()
	var faces:Array=DrillRelay.CLASSIC_FACES if classic_drill_relay() else DrillRelay.FACES
	var stage:int=faces.find(cell)
	return stage < 0 or vehicle == DrillRelay.VEHICLES[stage]

func toggle_job(cell: Vector2i) -> void:
	if finished or failed:
		return
	if has_meta(&"drill_relay") and (not revealed.has(cell) or not workers.any(func(w): return _relay_machine_matches(cell,w.vehicle))):
		message = "Для этой разведанной стены выберите машину текущего этапа."
		return
	var tile: String = cells.get(cell, "")
	if not tile in ["dirt","wall", "crystal", "ore", "hard_rock", "rubble"]:
		if tile == "solid_rock":
			message = "Непробиваемая порода."
		elif tile == "lava":
			message = "По лаве нельзя пройти."
		return
	if _wall_being_reinforced(cell) or cell in pending_wall_braces():
		message = "Сначала отмените укрепление стены (H)."
		return
	if workers.any(func(w): return w.state == "dozer_clearing" and w.target == cell):
		message = "Этот завал уже расчищает Loader Dozer."
		return
	if queued.has(cell):
		blast_cells.erase(cell)
		assisted_drill_work.erase(cell)
		queued.erase(cell)
		for w in workers:
			if w.target == cell:
				_idle(w)
		message = "Задание отменено."
	else:
		queued.append(cell)
		_acknowledge_drill_order("Задание добавлено.", "clear" if tile=="rubble" else "dig")
	_dirty = true

const RUBBLE_PAUSED := "В очереди: расчистка завалов на паузе."
const DIG_PAUSED := "В очереди: бурение выключено."

func _acknowledge_drill_order(normal: String, kind := "dig") -> void:
	if job_enabled(kind):
		message = normal
	# Keep urgent field reports in the main message strip; the paused
	# category remains readable independently on the priorities tab.
	elif not (message.to_lower().contains("обвал") or message.contains("спасён")):
		message = RUBBLE_PAUSED if kind=="clear" else DIG_PAUSED

func _toggle_blast(cell: Vector2i) -> void:
	if not cells.get(cell, "") in ["dirt","wall", "hard_rock"]:
		message = "Заряд можно назначить только на обычную или твёрдую стену."
		return
	if _wall_being_reinforced(cell) or cell in pending_wall_braces():
		message = "Сначала отмените укрепление стены (H)."
		return
	var cancel := blast_cells.has(cell)
	if strict_explosives_training and not cancel and not workers.any(func(w): return w.vehicle == "" and w.state == "idle" and w.get("explosives_expert", false)):
		message = "Сначала подготовьте свободного пешего специалиста в складе инструментов."
		return
	if queued.has(cell):
		toggle_job(cell)
	if cancel:
		return
	blast_cells[cell] = true
	queued.append(cell)
	_dirty = true
	_acknowledge_drill_order("Назначено задание с зарядом. Нужен пеший шахтёр.")

func site_barrier_priority_available()->bool:
	return has_meta(SITE_BARRIER_META)

func site_barrier_priority_enabled()->bool:
	return bool(resource_priority.get("barriers_enabled",true))

func toggle_site_barrier_priority()->void:
	if finished or failed or not site_barrier_priority_available():return
	if not site_barrier_priority_enabled():
		resource_priority.erase("barriers_enabled")
		message="Автоматическая доставка ограждений включена."
	else:
		resource_priority["barriers_enabled"]=false
		for w in workers:
			var site:Dictionary=construction_sites.get(w.supply_site,{})
			if w.state=="supply_pickup" and int(site.get("barriers_placed",CONSTRUCTION_BARRIER_COUNT))<CONSTRUCTION_BARRIER_COUNT:
				w.supply_site=NONE
				_idle(w)
		message="Ограждения на паузе. Несущие ограждение закончат доставку."
	_dirty=true

func resource_priority_info() -> Dictionary:
	return resource_priority.duplicate()

func set_resource_priority(kind: String) -> void:
	if finished or failed or kind not in ["map","crystal","ore"]:
		return
	resource_priority.first = kind
	_dirty = true

func toggle_resource_collection(kind: String) -> void:
	if finished or failed or kind not in ["crystal","ore"]:
		return
	var key := kind + "_enabled"
	resource_priority[key] = not resource_priority[key]
	_dirty = true

func reset_resource_priority() -> void:
	if finished or failed:
		return
	resource_priority.merge({"first":"map","crystal_enabled":true,"ore_enabled":true},true)
	_dirty = true

func _automatic_resource_passes() -> Array:
	if split_resource_jobs():
		# A truck finishing a load should use the current independent ranks
		# for its next automatic reservation, not the old combined preference.
		return job_order.filter(func(kind): return kind in ["crystal", "ore"])
	if resource_priority.first == "map":
		return [""]
	return [resource_priority.first, "ore" if resource_priority.first == "crystal" else "crystal"]

func _pile_pick_kind(stock: Dictionary, category: String, automatic: bool) -> String:
	var candidates: Array = ["crystal","ore"] if category.is_empty() else [category]
	for kind in candidates:
		if int(stock.get(kind, 0)) > 0 and (not automatic or resource_priority[kind + "_enabled"]):
			return kind
	return ""

func set_auto_collect(enabled: bool) -> void:
	if finished or failed or not collect_piles or auto_collect == enabled:
		return
	auto_collect = enabled
	if not enabled:
		for w in workers:
			if w.state == "collecting" and not priority_order.has(w.pile_cell) and not w.has("personal_pickup"):
				_release_pile_claim(w)
	_dirty = true
	message = "Автосбор включён." if enabled else "Автосбор выключен. Отмеченные ресурсы всё равно будут собраны."

func _release_pile_claim(w: Dictionary) -> void:
	w.erase("personal_pickup")
	w.pile_cell = NONE
	w.pile_kind = ""
	if not w.cargo_units.is_empty():
		w.pos = Vector2(w.cell)
		_send_pile_cargo_home(w)
	else:
		_idle(w)

func _mark_collection(cell: Vector2i, cancel: bool) -> void:
	if not piles.has(cell):
		message = "На этой клетке нет свободных ресурсов."
		return
	priority_order.erase(cell)
	if cancel:
		_paused_piles[cell] = true
		for w in workers:
			if w.state == "collecting" and w.pile_cell == cell:
				_release_pile_claim(w)
		message = "Сбор приостановлен. Уже поднятые ресурсы будут доставлены."
	else:
		_paused_piles.erase(cell)
		priority_order.push_front(cell)
		message = "Сбор ресурсов получил приоритет."
		# Explicit player order only. Keep the priority so it takes effect when the
		# gallery opens. Never run this search from a frame or cursor update.
		if _route(cell,base,false,false,false,fog_enabled)==null:
			message = "Сбор назначен. Нужен проход к складу."
	_dirty = true

func _idle(w: Dictionary) -> void:
	if w.vehicle.is_empty():w.erase("mounted_yaw_deg")
	w.erase("ice_escape")
	w.erase("personal_pickup")
	w.state = "rapid_cargo_wait" if w.has("rapid_cargo") else "idle"
	w.target = NONE
	w.pos = Vector2(w.cell)
	w.path = []
	w.progress = 0.0
	_dirty = true

# Shared by the pedestrian tick and planner: entering a tile determines speed.
func _foot_speed(terrain: int, carrying: bool) -> float:
	if work_tempo == PcTempo.STANDARD:
		return PcTempo.walking_sim_tiles_per_second(carrying,terrain == -1,maxi(0,terrain))
	return SPEED * (0.45 / (1.0 + 0.2 * (terrain - 1)) if terrain > 0 else 1.0)

func _foot_terrain(cell: Vector2i) -> int:
	return int(rubble_depth.get(cell,1)) if cells[cell] == "rubble" else -1 if roads.has(cell) else 0

# Empty route = already there; null = unreachable. Mining stops one tile short.
func _route(start: Vector2i, end: Vector2i, adjacent: bool, water_only := false, allow_lava := false, seen_only := false, allow_flight := false, foot: Dictionary = {}):
	var walkable := ["water"] if water_only else ["floor", "base", "rubble"]
	var blocked := experimental_plant_body_owners(structures, construction_sites) if not water_only and not allow_flight else {}
	if not water_only and not allow_flight:
		blocked.merge(refinery_back_owners(structures,construction_sites))
	if (allow_lava or allow_flight) and not water_only:
		walkable.append("lava")
	if allow_flight:
		walkable.append("water")
	if not cells.get(start, "") in walkable:
		return null
	var pad_fronts:=_land_entrances() if not water_only and not allow_flight else {}
	# Only actor-aware foot orders get time-weighted edges. The older BFS
	# still handles vehicles, emergency routes and pure connectivity queries.
	if not foot.is_empty() and foot.vehicle == "" and (not rubble_depth.is_empty() or (work_tempo == PcTempo.STANDARD and not roads.is_empty())):
		var times: Array[int] = [0]
		var buckets := {0:[start]}
		var arrival := {start:0}
		var came_from := {start:NONE}
		var step_cache := {}
		while not times.is_empty():
			var time: int = times.pop_back()
			var layer: Array = buckets[time]
			buckets.erase(time)
			for current: Vector2i in layer:
				if arrival[current] != time: continue
				if (current == end and not adjacent) or (adjacent and (current-end).length_squared() == 1):
					var result := []
					while current != start:
						result.append(current)
						current = came_from[current]
					result.reverse()
					return result
				for d in DIRECTIONS:
					var n: Vector2i = current+d
					if not cells.get(n,"") in walkable or blocked.has(n) or (seen_only and not revealed.has(n)) or (not pad_fronts.is_empty() and not _pad_edge_allowed(pad_fronts,current,n)): continue
					var terrain := _foot_terrain(n)
					if not step_cache.has(terrain):
						var speed := _foot_speed(terrain,not foot.cargo.is_empty())
						step_cache[terrain] = ceili(1./(speed*STEP))
					var next_time: int = time+int(step_cache[terrain])
					if next_time >= int(arrival.get(n,2147483647)): continue
					arrival[n] = next_time
					came_from[n] = current
					if not buckets.has(next_time):
						# Descending priorities let the minimum pop in O(1);
						# all cells with the same arrival tick retain FIFO order.
						buckets[next_time] = []
						times.insert(times.bsearch_custom(next_time,func(x:int,y:int):return x>y),next_time)
					buckets[next_time].append(n)
		return null
	var frontier := [start]
	var parent := {start: NONE}
	var cursor := 0
	while cursor < frontier.size():
		var p: Vector2i = frontier[cursor]
		cursor += 1
		if (p == end and not adjacent) or (adjacent and (p - end).length_squared() == 1):
			var result := []
			while p != start:
				result.push_front(p)
				p = parent[p]
			return result
		for d in DIRECTIONS:
			var n: Vector2i = p + d
			if not parent.has(n) and cells.get(n, "") in walkable and not blocked.has(n) and (pad_fronts.is_empty() or _pad_edge_allowed(pad_fronts,p,n)) and (not seen_only or revealed.has(n)) and (not water_only or not _rapid_berth_taken(n)):
				frontier.append(n)
				parent[n] = p
	return null

const JOB_BITS := {"dig":1,"build":2,"haul":4,"clear":8,"repair":16,"brace":32,"driver":64,"recharge":128}
const SERVICE_JOB_KINDS := ["repair","brace","driver"]

func service_jobs_enabled()->bool:
	return SERVICE_JOB_KINDS.all(func(kind):return kind in job_order)

func auto_recharge_available()->bool:
	return battery_mode and not recharge_cells.is_empty() and (allowed_modes.is_empty() or allowed_modes.has("recharge_crystal"))

func toggle_service_jobs()->void:
	if finished or failed:return
	resource_priority.erase("legacy_mixed_orders")
	if service_jobs_enabled():
		for kind in SERVICE_JOB_KINDS:job_order.erase(kind)
		job_order.erase("recharge")
		var mask:int=int(resource_priority.get("paused_jobs",0))&15
		if mask:resource_priority["paused_jobs"]=mask
		else:resource_priority.erase("paused_jobs")
	else:
		# Existing maintenance/driver dispatch precedence, now explicit and
		# movable only when the player opts into the additional categories.
		for i in SERVICE_JOB_KINDS.size():job_order.insert(i,SERVICE_JOB_KINDS[i])
		if auto_recharge_available():
			# Explicitly enable automatic charging separately. Existing manual
			# energy routes do not change just by opening the service desk.
			job_order.insert(SERVICE_JOB_KINDS.size(),"recharge")
			resource_priority["paused_jobs"]=int(resource_priority.get("paused_jobs",0))|int(JOB_BITS.recharge)
	_dirty=true


func split_resource_jobs() -> bool:
	return job_order.has("crystal") and job_order.has("ore")

func job_enabled(kind: String) -> bool:
	if kind in ["crystal","ore"]:
		return split_resource_jobs() and bool(resource_priority.get(kind+"_enabled",true))
	return JOB_BITS.has(kind) and (int(resource_priority.get("paused_jobs",0)) & int(JOB_BITS[kind])) == 0

# Opt-in expansion of the existing automatic Haul row. Manual marked piles
# remain explicit commands; construction supplies remain construction work.
# On merge, the earlier resource's rank becomes the combined collection rank.
func toggle_split_resource_jobs() -> void:
	if finished or failed or not collect_piles or (not allowed_modes.is_empty() and not allowed_modes.has("collect")):return
	resource_priority.erase("legacy_mixed_orders")
	if split_resource_jobs():
		var crystal_rank:=job_order.find("crystal")
		var ore_rank:=job_order.find("ore")
		resource_priority.first="crystal" if crystal_rank<ore_rank else "ore"
		job_order.erase("crystal")
		job_order.erase("ore")
		job_order.insert(mini(crystal_rank,ore_rank),"haul")
	else:
		var rank:=job_order.find("haul")
		if rank<0:return
		var preferred:String="ore" if resource_priority.first=="ore" else "crystal"
		if not job_enabled("haul"):
			resource_priority.crystal_enabled=false
			resource_priority.ore_enabled=false
		var mask:=int(resource_priority.get("paused_jobs",0)) & ~int(JOB_BITS.haul)
		if mask:resource_priority["paused_jobs"]=mask
		else:resource_priority.erase("paused_jobs")
		job_order.remove_at(rank)
		job_order.insert(rank,preferred)
		job_order.insert(rank+1,"ore" if preferred=="crystal" else "crystal")
	_dirty=true

func _first_auto_collection_rank() -> int:
	return mini(job_order.find("crystal"),job_order.find("ore")) if split_resource_jobs() else job_order.find("haul")

func adjust_job(action: String, kind: String = "") -> void:
	if finished or failed: return
	if action == "reset":
		if split_resource_jobs():reset_resource_priority()
		resource_priority.erase("legacy_mixed_orders")
		job_order.assign(["dig","clear","build","haul"])
		resource_priority.erase("paused_jobs")
	elif kind in job_order:
		if action == "toggle":
			if kind in ["crystal","ore"]:
				toggle_resource_collection(kind)
			elif kind in JOB_BITS:
				var mask := int(resource_priority.get("paused_jobs",0)) ^ int(JOB_BITS[kind])
				if mask: resource_priority["paused_jobs"] = mask
				else: resource_priority.erase("paused_jobs")
		elif action in ["up","down"]:
			var pos := job_order.find(kind)
			var next := clampi(pos + (-1 if action == "up" else 1),0,job_order.size()-1)
			if pos!=next:resource_priority.erase("legacy_mixed_orders")
			job_order[pos] = job_order[next]
			job_order[next] = kind
		else: return
	else: return
	_dirty = true

func prioritize_job(kind: String) -> void:
	if finished or failed or not job_order.has(kind):
		return
	if job_order.front()!=kind:resource_priority.erase("legacy_mixed_orders")
	job_order.erase(kind)
	job_order.push_front(kind)
	_dirty = true

func _dispatch() -> void:
	_dirty = false
	for w in workers:
		if w.state == "cargo_waiting":
			_send_pile_cargo_home(w)
	# A marked pile still claims the rest of the crew. On the introductory
	# construction mission one free builder may take an already-paid job first;
	# never interrupt collectors or reserve unavailable barrier work.
	if job_enabled("build") and share_builder_with_collection and not priority_order.is_empty() and not construction_sites.is_empty() and job_order.find("build")<_first_auto_collection_rank() and not workers.any(func(w): return w.supply_site!=NONE):
		_dispatch_construction(true)
	_dispatch_collection(priority_order)
	_dispatch_spent_crystals()
	_dispatch_recovery()
	_dispatch_ferry()
	if not service_jobs_enabled():
		_dispatch_repairs()
		_dispatch_braces()
		_dispatch_empty_vehicle_drivers()
	# Authentic neutral old desks intertwined wall and shovel orders FIFO.
	# Preserve that tie until the player explicitly changes the ranking.
	var mixed := bool(resource_priority.get("legacy_mixed_orders",false)) and job_enabled("dig") and job_enabled("clear")
	for kind in job_order:
		if not job_enabled(kind): continue
		match kind:
			"repair":_dispatch_repairs()
			"brace":_dispatch_braces()
			"driver":_dispatch_empty_vehicle_drivers()
			"recharge":_dispatch_recharge()
			"dig","clear":
				if not mixed or kind=="dig":_dispatch_digging("mixed" if mixed else kind)
			"build":
				_dispatch_construction()
			"haul":
				if auto_collect:
					for category in _automatic_resource_passes():
						_dispatch_collection(piles.keys(),category,true)
			"crystal","ore":
				if auto_collect:_dispatch_collection(piles.keys(),kind,true)

func _hand_drill_pc_time(w: Dictionary) -> float:
	var target: Vector2i = w.get("target",NONE)
	return PcTempo.hand_drill_real_seconds(work_tempo,cells.get(target,""),staged_seam_remaining(target) > 0)

func _dig_duration(w: Dictionary) -> float:
	var target: Vector2i = w.target
	var terrain: String = cells.get(target,"")
	var duration := VEHICLE_DIG_TIME if w.vehicle != "" else DIG_TIME
	if terrain == "hard_rock":
		duration = GRINDER_HARD_DIG_TIME if w.vehicle == "granite_grinder" else 0.9
	if w.vehicle == "chrome_crusher":
		duration = 0.20 if terrain in ["dirt","wall","hard_rock","rubble"] else 0.50
	if w.vehicle == "small_digger":
		var upgraded := bool(w.get("vehicle_upgraded",false))
		var measured := PcTempo.small_digger_real_seconds(PcTempo.STANDARD if classic_digger_upgrades() else work_tempo,terrain,upgraded)
		if measured > 0.0:
			duration = measured * PcTempo.CLOCK_RATE
		elif upgraded:
			duration *= 0.6
	var heavy:=PcTempo.heavy_drill_real_seconds(work_tempo,w.vehicle,terrain,bool(w.get("vehicle_upgraded",false)),staged_seam_remaining(target)>0)
	if heavy > 0.0:
		duration = heavy * PcTempo.CLOCK_RATE
	elif bool(w.get("vehicle_upgraded", false)) and w.vehicle in HEAVY_DRILL_KINDS:
		# Preserve authored campaign gate times, apply the PC drill-upgrade ratio.
		duration *= (150.0 / 180.0) if w.vehicle == "granite_grinder" and terrain == "hard_rock" and staged_seam_remaining(target) == 0 else 0.5
	if terrain == "rubble":
		duration *= 0.65
	if w.vehicle.is_empty():
		var calibrated := _hand_drill_pc_time(w)
		if calibrated > 0.0:
			duration = calibrated * PcTempo.CLOCK_RATE
		if food_enabled:
			duration /= 0.8 + 0.2 * float(w.get("nutrition",1.0))
	return duration

func hand_drill_stroke(w: Dictionary) -> float:
	var completion := float(w.get("progress",0.0))
	if str(w.get("vehicle","")).is_empty() and _hand_drill_pc_time(w) > 0.0:
		# The view decodes five strikes per unit. Give it a steady strike
		# rate, not five identical strokes stretched across any material.
		return completion * _dig_duration(w) / PcTempo.CLOCK_RATE * PcTempo.HAND_STROKES_PER_SECOND / 5.0
	return completion

func staged_seam_remaining(cell: Vector2i) -> int:
	return int(staged_seams.get(cell, 0))

func _seam_work_route(start: Vector2i, target: Vector2i):
	var best = null
	for d in DIRECTIONS:
		var tile: Vector2i = target + d
		if cells.get(tile, "") not in ["floor","rubble"] or structures.has(tile) or construction_sites.has(tile) or geology_apron_owner(tile) != tile or refinery_back_owner(tile)!=tile:
			continue
		var route = _route(start,tile,false)
		if route != null and (best == null or route.size() < best.size()):
			best = route
	return best

func _yield_staged_seam(w: Dictionary, target: Vector2i) -> void:
	var at: Vector2i = w.cell
	var remaining := staged_seam_remaining(target)
	if w.vehicle != "" or (at-target).length_squared() != 1 or cells.get(at, "") not in ["floor","rubble"] or structures.has(at) or construction_sites.has(at) or geology_apron_owner(at) != at or refinery_back_owner(at)!=at:
		_idle(w)
		return
	var stock: Dictionary = piles.get(at, {"ore":0,"crystal":0})
	stock.ore += 1
	piles[at] = stock
	remaining -= 1
	staged_seams[target] = remaining
	w.progress = 0.0
	_dirty = true
	if remaining == 0:
		_erase_pending_brace(target)
		reinforced_walls.erase(target)
		collapse_sources.erase(target)
		_add_rubble(target)
		queued.erase(target)
		_idle(w)
		_recruit_reachable()
		_check_objective()
	if not finished:
		message = "Откололась руда. В жиле осталось: %d." % remaining
	staged_seam_yielded.emit(target, at, remaining)

func _assign_drill(w: Dictionary, target: Vector2i, path: Array) -> void:
	w.target = target
	w.path = path
	w.state = "moving"

const DIG_WAIT := "Задание в очереди: подходящий шахтёр занят."

func _drill_qualified(w:Dictionary,target:Vector2i,check_tool:=true) -> bool:
	if not _relay_machine_matches(target,w.vehicle) or ((staged_seam_remaining(target)>0 or assisted_drill_work.has(target)) and w.vehicle!="") or w.vehicle in ["small_truck","hover_scout","tunnel_scout","loader_dozer","small_laser_cutter","large_laser_cutter"]: return false
	if blast_cells.has(target): return w.vehicle=="" and (not strict_explosives_training or w.get("explosives_expert",false))
	if cells[target]=="hard_rock" and w.vehicle=="": return false
	return not check_tool or not strict_tools or w.vehicle!="" or w.get("tools",[]).has("shovel" if cells[target]=="rubble" else "drill")

func _drill_order_hint(target:Vector2i) -> String:
	if fog_enabled and not revealed.has(target): return "Задание в очереди."
	var eligible := false
	var needs_tool := false
	for w in workers:
		if w.state == "evacuated": continue
		if not _drill_qualified(w,target):
			needs_tool = needs_tool or _drill_qualified(w,target,false)
			continue
		eligible = true
		# No promise of a future route; a current worker can be committed
		# to cargo, a personal order or another job. Never interrupt it.
		if w.state != "idle" and _route(w.cell,target,true,false,false,fog_enabled)!=null: return DIG_WAIT
	if eligible: return "Нет разведанного прохода. Пробурите соседние стены."
	if blast_cells.has(target): return "Для задания с зарядом нужен обученный пеший шахтёр." if strict_explosives_training else "Для задания с зарядом нужен пеший шахтёр."
	if cells[target]=="hard_rock": return "Для твёрдой породы нужен Small Digger."
	if needs_tool:
		var tool:="shovel" if cells[target]=="rubble" else "drill"
		if _all_field_belts_full(tool,target):return "Пояса заполнены: улучшите пояс, чтобы забрать лопату." if tool=="shovel" else "Пояса заполнены: улучшите пояс, чтобы забрать бур."
		return "Для расчистки нужна лопата." if tool=="shovel" else "Для бурения нужен бур."
	return "Нет подходящего исполнителя для этого задания."

# In field missions with authentic equipment, a queued team order may
# fetch a missing tool; explicit tool/belt tutorials stay manual.
func automatic_field_tools()->bool:
	return strict_tools and bool(resource_priority.get("auto_field_tools",false))

# Only used to explain an explicit queued order. Never run route search
# or replace an unrelated urgent notification from the status update loop.
func _all_field_belts_full(tool:String,target:Vector2i)->bool:
	if not resource_priority.get("field_belt",false):return false
	var seen:=false
	for w in workers:
		if w.vehicle!="" or w.state in ["evacuated","carrier_stowed"] or w.has("rapid_berth"):continue
		if tool!="hammer" and not _drill_qualified(w,target,false):continue
		if w.get("tools",[]).has(tool):return false
		seen=true
		if not w.has("belt_level") or w.get("tools",[]).size()<2+int(w.belt_level):return false
	return seen

# Returns true if this distinct unclaimed job represents reachable tool
# demand, whether or not a free worker could be dispatched right now.
func _request_field_tool(tool:String,target:Vector2i,earlier_demand:int)->bool:
	if not automatic_field_tools():return false
	if structures.get(base,{}).get("kind")!="tool_store" or (fog_enabled and not revealed.has(base)):return false
	# Don't count demand for an unreachable face. One genuine active
	# pickup covers one reachable job, not every job of that tool class.
	if _route(base,target,true,false,false,fog_enabled)==null:return false
	var fetching:=0
	for w in workers:
		if w.state=="fetching_tool" and w.get("tool_pending")==tool:fetching+=1
	if fetching>earlier_demand:return true
	var chosen:=-1
	var shortest:=2147483647
	for i in workers.size():
		var w:Dictionary=workers[i]
		if w.state!="idle" or _guard_on_duty(w) or w.vehicle!="" or w.stun>0.0 or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.has("rapid_berth") or w.get("tools",[]).has(tool):continue
		if w.has("belt_level") and w.get("tools",[]).size()>=2+int(w.belt_level):continue
		if tool=="spanner" and not w.get("engineer",false):continue
		if tool not in ["hammer","spanner"] and not _drill_qualified(w,target,false):continue
		var route=_route(w.cell,base,false,false,false,fog_enabled)
		if route!=null and route.size()<shortest:
			chosen=i
			shortest=route.size()
	if chosen<0:return true
	var previous:=message
	request_tool(chosen,tool)
	# Automatic dispatch must not hide a genuine collapse / rescue report.
	message=previous
	if tool!="spanner" and workers[chosen].state=="fetching_tool" and previous in [DIG_WAIT,DIG_PAUSED,RUBBLE_PAUSED,"Задание добавлено."]:
		message="Шахтёр идёт за лопатой." if tool=="shovel" else "Шахтёр идёт за буром." if tool=="drill" else "Шахтёр идёт за молотом."
	return true

func _dispatch_digging(kind:String) -> void:
	var claimed := {}
	var tool_demand:Dictionary={}
	for w in workers:
		if w.target != NONE:
			claimed[w.target] = true
	# Do not reorder or consume queued commands here. Only assign matching
	# unclaimed work to free, suitably equipped workers.
	for target in queued:
		if claimed.has(target) or (kind!="mixed" and (cells.get(target)=="rubble")!=(kind=="clear")):
			continue
		var nearest: Dictionary = {}
		var best = null
		# Keep existing arbitration with machines and special orders. Refine
		# only an ordinary pedestrian wall assignment, before anyone claims it.
		var compare_foot: bool = cells[target] in ["dirt", "wall", "ore", "crystal"] and not blast_cells.has(target) and not assisted_drill_work.has(target) and staged_seam_remaining(target) == 0 and (not rubble_depth.is_empty() or (work_tempo == PcTempo.STANDARD and not roads.is_empty()))
		var eligible_foot: Array[Dictionary] = []
		for w in workers:
			if w.state != "idle" or _guard_on_duty(w) or not _drill_qualified(w,target): continue
			var path = _seam_work_route(w.cell, target) if staged_seam_remaining(target) > 0 else _route(w.cell, target, true)
			if compare_foot and path != null and w.vehicle == "" and w.cargo.is_empty():
				eligible_foot.append(w)
			if path != null and (best == null or path.size() < best.size()):
				nearest = w
				best = path
		if best != null and nearest.vehicle == "" and not eligible_foot.is_empty():
			best = null  # No seen approach means no pedestrian claim this pass.
			var fastest := 2147483647
			for candidate in eligible_foot:
				var approach = _route(candidate.cell,target,true,false,false,fog_enabled,false,candidate)
				if approach == null: continue
				var ticks := 0
				for step_cell: Vector2i in approach:
					ticks += ceili(1.0 / (_foot_speed(_foot_terrain(step_cell),false) * STEP))
				if ticks < fastest:  # Stable crew order on identical arrival tick.
					fastest = ticks
					nearest = candidate
					best = approach
		if best != null:
			_assign_drill(nearest, target, best)
			claimed[target] = true
		elif not blast_cells.has(target) and cells[target]!="hard_rock":
			var tool:="shovel" if cells[target]=="rubble" else "drill"
			var earlier:int=tool_demand.get(tool,0)
			if _request_field_tool(tool,target,earlier):tool_demand[tool]=earlier+1
	# Respond to the newly issued order only. A later dispatch, survey or
	# landslide must not replace a more important notification.
	if not queued.is_empty():
		var requested: Vector2i = queued.back()
		if kind!="mixed" and (cells.get(requested)=="rubble")!=(kind=="clear"):return
		if message in [DIG_WAIT,DIG_PAUSED,RUBBLE_PAUSED] and workers.any(func(w): return w.target == requested and w.state in ["moving","digging"]):
			message = "Шахтёр приступил к заданию."
		elif not claimed.has(requested) and message in [DIG_PAUSED,RUBBLE_PAUSED,"Задание добавлено.","Назначено задание с зарядом. Нужен пеший шахтёр."]:
			message = _drill_order_hint(requested)


func _available_pile(cell: Vector2i) -> Dictionary:
	var stock: Dictionary = piles[cell].duplicate()
	for w in workers:
		if w.state == "collecting" and w.pile_cell == cell:
			stock[w.pile_kind] -= 1
	return stock

func can_order_pickup(w: Dictionary) -> bool:
	if finished or failed or not collect_piles or (not allowed_modes.is_empty() and not allowed_modes.has("collect")):
		return false
	if PcTempo.uses_vehicle_only_rules(work_tempo) and truck_delivered < truck_delivery_goal:
		return false
	return w.state == "idle" and w.vehicle == "" and not w.has("rapid_berth") and not w.ferry_passenger and w.stun <= 0.0 and w.cargo.is_empty() and w.cargo_units.is_empty()

func request_pickup(index: int, cell: Vector2i) -> bool:
	if index < 0 or index >= workers.size() or not can_order_pickup(workers[index]):
		return false
	if not piles.has(cell) or _paused_piles.has(cell) or (fog_enabled and not revealed.has(cell)):
		return false
	var w: Dictionary = workers[index]
	var kind := _pile_pick_kind(_available_pile(cell),"",false)
	if kind.is_empty() or _route(cell,base,false,false,false,fog_enabled) == null:
		return false
	var path = _route(w.cell,cell,false,false,false,fog_enabled,false,w)
	if path == null:
		return false
	# Reserve one unit, not the entire pile. Team priorities remain independent.
	_assign_pile(w,cell,kind,path)
	w["personal_pickup"] = true
	_dirty = true
	return true

# Manual drop in the original miner action menu (Windows manual p24).
# Only actual carried loose minerals: never prepaid construction supplies,
# refinery inputs, special tools, vehicles or a ferry passenger.
func can_drop_miner_cargo(index:int)->bool:
	if index<0 or index>=workers.size() or finished or failed or not collect_piles or (not allowed_modes.is_empty() and not allowed_modes.has("collect")):return false
	var w:Dictionary=workers[index]
	if w.vehicle!="" or w.has("rapid_berth") or w.ferry_passenger or w.state not in ["hauling","cargo_waiting"] or w.cargo_units.size()!=1 or w.cargo not in ["ore","crystal"] or w.cargo_units[0]!=w.cargo:return false
	return _miner_drop_cell(w)!=NONE

func _miner_drop_cell(w:Dictionary)->Vector2i:
	var point:Vector2i=w.cell
	if not w.path.is_empty() and Vector2(w.pos).distance_to(Vector2(w.path.front()))<Vector2(w.pos).distance_to(Vector2(point)):
		point=w.path.front()
	for p in [point,w.cell]:
		if cells.get(p) not in ["floor","rubble"] or structures.has(p) or construction_sites.has(p) or parked_vehicles.has(p) or stranded.has(p) or recharge_cells.has(p) or _is_pad_approach(p) or _is_dock_approach(p) or geology_apron_owner(p)!=p or experimental_plant_body_owner(p)!=p or refinery_back_owner(p)!=p or workshop_bay_owner(p)!=p or (fog_enabled and not revealed.has(p)):continue
		if int(piles.get(p,{}).get("return_crystal",0))+int(w.get("refund_crystals",0))>5:continue
		return p
	return NONE

func request_drop_miner_cargo(index:int)->bool:
	return _drop_miner_cargo(index,true)

func _drop_miner_cargo(index:int,manual:bool)->bool:
	if not can_drop_miner_cargo(index):return false
	var w:Dictionary=workers[index]
	var point:=_miner_drop_cell(w)
	var kind:String=w.cargo
	var stock:Dictionary=piles.get(point,{"ore":0,"crystal":0})
	stock[kind]+=1
	var returned:int=w.get("refund_crystals",0)
	if returned>0:stock["return_crystal"]=int(stock.get("return_crystal",0))+returned
	piles[point]=stock
	w.erase("refund_crystals")
	w.cargo=""
	w.cargo_units.clear()
	w.pile_cell=NONE
	w.pile_kind=""
	w.cell=point
	_idle(w)
	# Deliberate user cancellation: stop new claims on this cell until the
	# user orders collection again, just as the existing pile pause does.
	if manual:
		_mark_collection(point,true)
		message="Груз оставлен на полу. Отметьте его для повторного сбора."
	else:
		message="Шахтёр выронил груз от испуга. Добыча осталась на полу."
	resource_handled.emit("deposit_"+kind,point)
	return true

func _dispatch_collection(order: Array, category := "", automatic := false) -> void:
	# The truck lesson must still be completable at the retail-inspired
	# truck speed: don't let AI foot helpers consume its finite exercise cargo.
	var truck_exercise := PcTempo.uses_vehicle_only_rules(work_tempo) and truck_delivered < truck_delivery_goal
	for cell in order:
		if _paused_piles.has(cell) or not piles.has(cell):
			continue
		var stock := _available_pile(cell)
		if _pile_pick_kind(stock,category,automatic).is_empty() or _route(cell, base, false) == null:
			continue
		while true:
			var kind := _pile_pick_kind(stock,category,automatic)
			if kind.is_empty():
				break
			var nearest: Dictionary = {}
			var best = null
			for w in workers:
				if (truck_exercise and w.vehicle != "small_truck") or w.state != "idle" or _guard_on_duty(w) or (w.vehicle=="loader_dozer" and not dozer_has_cargo_kit(w)) or w.vehicle in ["hover_scout", "tunnel_scout", "chrome_crusher", "small_laser_cutter", "large_laser_cutter"]:
					continue
				var path = _route(w.cell, cell, false,false,false,fog_enabled and w.vehicle=="")
				if path != null and (best == null or path.size() < best.size()):
					nearest = w
					best = path
			if best == null:
				break
			if nearest.vehicle == "":
				best = _route(nearest.cell,cell,false,false,false,fog_enabled,false,nearest)
				if best == null: break
			stock[kind] -= 1
			_assign_pile(nearest,cell,kind,best)

func truck_loading_remaining(w: Dictionary) -> float:
	# Cargo orders have no other progress meter. Reuse its saved 0..1 field
	# so previous saves (zero) drive off normally; a mid-contact save resumes.
	if w.vehicle!="small_truck" or w.cargo_units.is_empty() or w.state not in ["collecting","hauling","cargo_waiting"]: return 0.0
	return clampf(float(w.progress),0.0,1.0)

func _pickup_pile(w: Dictionary) -> void:
	var cell: Vector2i = w.pile_cell
	var kind: String = w.pile_kind
	w.erase("personal_pickup")
	w.pile_cell = NONE
	w.pile_kind = ""
	var stock: Dictionary = piles.get(cell, {})
	if stock.get(kind, 0) <= 0:
		if not w.cargo_units.is_empty():
			_send_pile_cargo_home(w)
		else:
			_idle(w)
		return
	assert(w.cell == cell)
	if kind == "crystal" and int(stock.get("return_crystal",0)) > 0:
		w["refund_crystals"] = int(w.get("refund_crystals",0)) + 1
		stock["return_crystal"] -= 1
		if stock.return_crystal == 0:
			stock.erase("return_crystal")
	stock[kind] -= 1
	if stock.ore + stock.crystal == 0:
		piles.erase(cell)
		priority_order.erase(cell)
		_paused_piles.erase(cell)
	w.cargo_units.append(kind)
	w.cargo = w.cargo_units[0]
	if w.vehicle=="small_truck":w.progress=1.0
	# The resource has actually left the pile and entered this carrier.
	# Replace the hand contact, don't layer it beneath the metal bed sound.
	resource_handled.emit(("truck_load_" if w.vehicle=="small_truck" else "pickup_") + kind,cell)
	w.state = "hauling" # The old collection reservation no longer applies.
	var capacity:int=2 if dozer_has_cargo_kit(w) else (UPGRADED_TRUCK_CAPACITY if w.get("vehicle_upgraded",false) else TRUCK_CAPACITY) if w.vehicle=="small_truck" else 1
	if w.cargo_units.size()<capacity and _route_truck_to_next_pile(w):
		return
	if kind == "ore" and _offer_auto_refinery(w):
		return
	_send_pile_cargo_home(w)

func _route_truck_to_next_pile(w: Dictionary) -> bool:
	# User-marked cells outrank automatic rules and retain their previous order.
	for cell in priority_order:
		if _paused_piles.has(cell) or not piles.has(cell):
			continue
		var kind := _pile_pick_kind(_available_pile(cell),"",false)
		var path = _route(w.cell, cell, false) if not kind.is_empty() else null
		if path != null:
			_assign_pile(w,cell,kind,path)
			return true
	if not auto_collect:
		return false
	for category in _automatic_resource_passes():
		var best = null
		var best_kind := ""
		var best_cell := NONE
		for cell in piles:
			if _paused_piles.has(cell) or priority_order.has(cell):
				continue
			var kind := _pile_pick_kind(_available_pile(cell),category,true)
			if kind.is_empty():
				continue
			var path = _route(w.cell,cell,false)
			if path != null and (best == null or path.size() < best.size()):
				best = path
				best_cell = cell
				best_kind = kind
		if best != null:
			_assign_pile(w,best_cell,best_kind,best)
			return true
	return false

func _assign_pile(w: Dictionary, cell: Vector2i, kind: String, path: Array) -> void:
	w.pile_cell = cell
	w.pile_kind = kind
	w.path = path
	w.state = "collecting"

func _send_pile_cargo_home(w: Dictionary) -> void:
	var home = _route(w.cell,base,false,false,false,fog_enabled and w.vehicle=="",false,w)
	if home == null:
		w.state = "cargo_waiting"
		w.path = []
	else:
		w.state = "hauling"
		w.path = home

func _dispatch_construction(one_foot_only := false) -> void:
	for cell in construction_sites:
		var site: Dictionary = construction_sites[cell]
		var stud_end: int = site.ore + int(site.get("studs", 0))
		# Reserve only the current material's remaining units. This keeps the
		# existing saved delivery count valid even when carriers arrive out of order.
		var material_end: int = site.ore if site.delivered < site.ore else (stud_end if site.delivered < stud_end else site.total)
		var reserved := workers.filter(func(w): return w.supply_site == cell).size()
		var need_barriers:=CONSTRUCTION_BARRIER_COUNT-int(site.get("barriers_placed",CONSTRUCTION_BARRIER_COUNT))
		if need_barriers>0 and not site_barrier_priority_enabled():continue
		var available := (need_barriers if need_barriers>0 else mini(3,material_end-int(site.delivered))) - reserved
		if available <= 0 or _route(base, cell, false) == null:
			continue
		for _slot in range(available):
			var nearest: Dictionary = {}
			var best = null
			for w in workers:
				if w.state != "idle" or _guard_on_duty(w) or (one_foot_only and w.vehicle!="") or w.vehicle in ["hover_scout", "tunnel_scout", "loader_dozer", "chrome_crusher", "small_laser_cutter", "large_laser_cutter"]:
					continue
				if (site.has("studs") or need_barriers>0) and not w.vehicle.is_empty():
					continue
				var path = _route(w.cell, base, false)
				if path != null and (best == null or path.size() < best.size()):
					nearest = w
					best = path
			if best == null:
				break
			nearest.supply_site = cell
			nearest.state = "supply_pickup"
			nearest.path = best
			if one_foot_only:return

func _tick_construction(w: Dictionary) -> void:
	var cell: Vector2i = w.supply_site
	var site: Dictionary = construction_sites.get(cell, {})
	if site.is_empty():
		w.supply_site = NONE
		w.cargo = ""
		_idle(w)
		return
	if w.state == "supply_pickup":
		# Leave a short walking gap at the depot door, not a one-worker job lock.
		# Each already-reserved carrier can leave as soon as the preceding miner
		# clears the mouth; this also works when restoring several live trips.
		for outbound in workers:
			if outbound.state == "supply_deliver" and outbound.supply_site == cell and outbound.cell == base 					and Vector2(outbound.pos).distance_squared_to(Vector2(base)) < 0.39 * 0.39:
				return
		var material:String
		if int(site.get("barriers_placed",CONSTRUCTION_BARRIER_COUNT))<CONSTRUCTION_BARRIER_COUNT:
			material="barrier"
		elif site.delivered < site.ore:
			material = "ore"
		elif site.delivered < site.ore + int(site.get("studs",0)):
			material = "stud"
		else:
			material = "crystal"
		# Route the loaded walk with the same known terrain and cargo speeds
		# as physical movement. Do not mark the cargo as carried until a
		# path exists; vehicles keep their prior planner and traversal rules.
		var path
		if w.vehicle.is_empty():
			path=_route(base,cell,false,false,false,fog_enabled,false,{"vehicle":"","cargo":material})
		else:
			path=_route(base,cell,false)
		if path==null:
			w.supply_site=NONE
			_idle(w)
			return
		w.cargo=material
		w.state = "supply_deliver"
		w.path = path
		w.progress = 0.0
		return
	assert(w.cell == cell)
	if w.vehicle.is_empty():
		# Keep the resource in the miner's hands while it is being placed.
		# The existing normalized progress field survives save and load.
		w.progress = minf(1.0, float(w.progress) + STEP / CONSTRUCTION_SETDOWN_SECONDS)
		if w.progress < 1.0:
			return
	if w.cargo=="barrier":
		site["barriers_placed"]=mini(CONSTRUCTION_BARRIER_COUNT,int(site.barriers_placed)+1)
		w.supply_site=NONE
		w.cargo=""
		_idle(w)
		construction_audio_event.emit("construction_barrier",cell)
		message="Площадка ограждена. Теперь шахтёры принесут материалы." if site.barriers_placed==CONSTRUCTION_BARRIER_COUNT else "Установлено первое ограждение."
		return
	site.delivered += 1
	construction_audio_event.emit("construction_" + str(w.cargo),cell)
	w.supply_site = NONE
	w.cargo = ""
	_idle(w)
	if site.delivered == site.total:
		construction_sites.erase(cell)
		_complete_build(cell, site.kind, site)

func _can_board_recovery_rig(w: Dictionary) -> bool:
	return w.vehicle == "" and w.cargo.is_empty() and w.cargo_units.is_empty() and (not strict_driver or w.get("driver", false))


func _dispatch_recovery() -> void:
	if workers.any(func(w): return w.state == "recovering"):
		return
	var targets: Array[Vector2i] = []
	if hq_cell != NONE and not recovered_hq:
		targets.append(hq_cell)
	if recover_cell != NONE and not recovered_vehicle and not workers.any(func(w): return w.get("recovery_rig", false)):
		targets.append(recover_cell)
	for target in targets:
		var chosen: Dictionary = {}
		var best = null
		for w in workers:
			if w.state != "idle" or w.vehicle in ["hover_scout", "tunnel_scout", "loader_dozer", "chrome_crusher", "small_laser_cutter", "large_laser_cutter"] or (target == recover_cell and recover_to_base and not _can_board_recovery_rig(w)):
				continue
			var path = _route(w.cell, target, false)
			if path != null and (best == null or path.size() < best.size()):
				best = path
				chosen = w
		if best != null:
			chosen.state = "recovering"
			chosen.path = best
			return

func _recover_at(w: Dictionary) -> void:
	var p: Vector2i = w.cell
	var changed := false
	if p == recover_cell and not recovered_vehicle:
		if not recover_to_base:
			recovered_vehicle = true
			message = "Брошенный транспорт найден."
			changed = true
		elif _can_board_recovery_rig(w) and w.state in ["idle", "recovering", "direct_move"] and not workers.any(func(other): return other.get("recovery_rig", false)):
			w["recovery_rig"] = true
			w.vehicle = "small_digger"
			w.state = "recovery_return"
			w.target = base
			var path_home = _route(p, base, false)
			w.path = [] if path_home == null else path_home
			message = "Найденный Small Digger едет к штабу."
	if p == hq_cell and not recovered_hq:
		recovered_hq = true
		message = "Скрытый штаб найден: команда добралась до него."
		changed = true
	if changed:
		_dirty = true
		_check_objective()


func _tick_slug_drains() -> void:
	if slug_drains.is_empty():
		return
	var restored := false
	for cell in slug_drains.keys():
		var remaining: float = slug_drains[cell] - STEP
		if remaining <= 0.0000001:
			slug_drains.erase(cell)
			restored = true
		else:
			slug_drains[cell] = remaining
	if restored:
		_update_power()
		message = "Энергосеть восстановилась после атаки слизня."
		_check_objective()

func _tick_erosion() -> void:
	if _erosion_cells.is_empty():
		return
	var burn: Array[Vector2i] = []
	for cell in _erosion_cells:
		if not _erosion_age.has(cell):
			var exposed := false
			for d in DIRECTIONS:
				if cells.get(cell + d, "") == "lava":
					exposed = true
					break
			if not exposed:
				continue
		var age := float(_erosion_age.get(cell, 0.0)) + STEP
		_erosion_age[cell] = age
		if roads.get(cell, false):
			_erosion_bonus_cells[cell] = true
		var duration := _erosion_seconds + (_erosion_road_bonus if _erosion_bonus_cells.has(cell) else 0.0)
		erosion_cracks[cell] = clampf(age / duration, 0.0, 1.0)
		if age + 0.0000001 >= duration:
			burn.append(cell)
	if burn.is_empty():
		return
	# Apply this tick's entire batch before computing exposure or any new routes.
	for cell in burn:
		cells[cell] = "lava"
		rubble_depth.erase(cell)
		_erosion_cells.erase(cell)
		_erosion_age.erase(cell)
		_erosion_bonus_cells.erase(cell)
		erosion_cracks.erase(cell)
		roads.erase(cell)
		if construction_sites.has(cell):
			_cancel_site(cell)
	erosion_front_breached.emit(burn)
	_update_power()
	for w in workers:
		if w.state != "evacuated":
			_erosion_replan_worker(w, burn)
		if failed:
			return
	_dirty = true
	message = "Лава разрушила пол. Шахтёры перестраивают маршруты."

func _safe_erosion_exit(cell: Vector2i) -> Vector2i:
	var fallback := NONE
	for d in DIRECTIONS:
		var candidate: Vector2i = cell + d
		if not cells.get(candidate, "") in ["floor", "base", "rubble"]:
			continue
		if _route(candidate, base, false) != null:
			return candidate
		if fallback == NONE:
			fallback = candidate
	return fallback

func _erosion_replan_worker(w: Dictionary, burned: Array[Vector2i]) -> void:
	if w.vehicle == "tunnel_scout":
		return
	var displaced := burned.has(w.cell)
	var interrupted: bool = displaced or w.path.any(func(cell): return burned.has(cell))
	if not interrupted:
		return
	if displaced:
		var safe := _safe_erosion_exit(w.cell)
		if safe == NONE:
			failed = true
			message = "Лава отрезала шахтёру все выходы. Миссия провалена."
			return
		w.cell = safe
	w.pos = Vector2(w.cell)
	match w.state:
		"hauling", "cargo_waiting":
			_send_pile_cargo_home(w)
		"collecting":
			_release_pile_claim(w)
		"supply_pickup", "supply_deliver":
			w.supply_site = NONE
			w.cargo = ""
			_idle(w)
		"recovery_return":
			var route = _route(w.cell, base, false)
			w.path = [] if route == null else route
		"sonic_fetch", "sonic_place", "sonic_arming":
			w.path = []
		"dozer_clearing":
			var route = _route(w.cell, w.target, true, false, false, fog_enabled)
			if route == null or cells.get(w.target, "") != "rubble":
				_idle(w)
			else:
				w.path = route
		"direct_move", "fetching_tool", "upgrading_belt", "boarding_parked":
			var goal:Vector2i=parked_board_target(w.target) if w.state=="boarding_parked" else w.target
			var route = _route(w.cell, goal, false, false, false, fog_enabled)
			if route == null:
				w.erase("tool_pending")
				_idle(w)
			else:
				w.path = route
		"battery_pickup", "fuel_deliver", "recharge_deliver", "recharging", "recharge_return", "spent_pickup", "spent_return":
			if w.state in ["recharge_deliver", "recharging"] and burned.has(w.target):
				discharged_crystals += 1
				w.cargo = ""
				_idle(w)
			else:
				w.path = []
		"auto_refine_deliver", "auto_refine_cast", "auto_refine_return":
			w.path = []
		"refinery_pickup", "refinery_input", "refinery_processing", "refinery_output":
			w.path = []
		"upgrading_vehicle":
			var route = _workshop_bay_route(w, w.target)
			if route == null:
				_cancel_vehicle_upgrade(w)
			else:
				w.path = route
		"boarding", "launching":
			var route = _route(w.cell, w.boarding_cell, false, false, false, w.boarding_vehicle == "cargo_carrier" and fog_enabled)
			if route == null:
				_cancel_boarding(w)
			else:
				w.path = route
		_:
			_idle(w)

func _cancel_boarding(w: Dictionary) -> void:
	var practice: bool = w.state == "launching" and w.ferry_dock == get_training_rider_dock() and w.boarding_cost == Vector2i.ZERO
	ore += w.boarding_cost.x
	_change_stored_crystals(w.boarding_cost.y)
	w.boarding_cost = Vector2i.ZERO
	w.boarding_cell = NONE
	w.boarding_vehicle = ""
	_idle(w)
	message = "Учебный спуск отменён." if practice else "Доставка транспорта отменена. Ресурсы возвращены."

func elapsed_active_seconds() -> float:
	return -1.0 if elapsed_ticks < 0 else elapsed_ticks * STEP

func _uses_two_raider_emergency_air() -> bool:
	# Authored life-support objective: both existing save flags opt in.
	# Legacy slots lack the two-flag combination, so they keep their flat drain.
	return oxygen_economy and reinforcements_enabled and require_building == "support_station"


func oxygen_rate() -> float:
	if finished or failed or oxygen_remaining < 0.0:
		return 0.0
	if not oxygen_economy:
		return 0.0 if _has_powered_building("support_station") else -1.0
	var stations := 0
	for building in structures.values():
		if building.kind == "support_station" and building.powered:
			stations += 1
	# Living recruited workers only; stranded markers are not members of this crew.
	# Two starters still drain one reserve unit per simulation second; general economy stays /7.
	var baseline_crew := 2.0 if _uses_two_raider_emergency_air() else 7.0
	var rate := (10.0 * stations - active_worker_count()) / baseline_crew
	return 0.0 if oxygen_remaining >= oxygen_capacity and rate > 0.0 else rate

func advance(delta: float, after_step: Callable = Callable()) -> void:
	if finished or failed:
		return
	_clock += delta
	while _clock + 0.0000001 >= STEP and not finished and not failed:
		_clock -= STEP
		_advance_fixed_step()
		_commit_stored_reserve()
		if after_step.is_valid() and not finished and not failed:
			after_step.call()

func _advance_fixed_step() -> void:
	if elapsed_ticks >= 0 and elapsed_ticks < MAX_ELAPSED_TICKS:
		elapsed_ticks += 1
	var air_rate := oxygen_rate()
	if air_rate != 0.0:
		oxygen_remaining = maxf(0.0, oxygen_remaining + air_rate * STEP)
		if oxygen_economy:
			oxygen_remaining = minf(oxygen_capacity, oxygen_remaining)
		if oxygen_remaining <= 0.0000001:
			oxygen_remaining = 0.0
			failed = true
			message = "Кислород закончился. Миссия провалена."
			return
	_tick_slug_drains()
	if finished:
		return
	_tick_station_charge()
	_tick_reinforcement()
	_tick_collapses()
	_tick_ceiling_hazards()
	_tick_erosion()
	if failed:
		return
	_discover_cargo_carrier()
	_tick_population_slug()
	_tick_stock_slug()
	_tick_stock_lava_ambushes()
	_tick_rock_wall_emergence()
	for monster in monsters:
		_tick_monster(monster)
		if finished:
			return
	_check_shield_evacuations()
	if failed:
		return
	if _dirty:
		_dispatch()
	var worker_index:=0
	for w in workers:
		_tick(w,worker_index)
		worker_index+=1
		if finished:
			break

func _tick_population_slug() -> void:
	if population_slug.is_empty() or active_worker_count() <= 8 or monsters.any(func(m): return m.kind == "slug" and m.state != "gone"):
		return
	var den: Vector2i = population_slug.den
	if not cells.get(den, "") in ["floor", "rubble"] or structures.has(den) or construction_sites.has(den) or (fog_enabled and not revealed.has(den)):
		return
	population_slug.remaining = maxf(0.0, population_slug.remaining - STEP)
	if population_slug.remaining > 0.0000001:
		return
	population_slug.remaining = population_slug.cadence
	# Retail Rock Hard checks crew > 8, random 1/100, and no active slug.
	# This authored polling interval and portable PRNG are not retail timing.
	population_slug.rng = (int(population_slug.rng) * 48271) % 2147483647
	if int(population_slug.rng) % 100 != 0:
		return
	var actor := {"kind":"slug","den":den,"cell":den,"pos":Vector2(den),"state":"roaming",
		"warning":0.0,"repelled":false,"next":NONE}
	for i in range(monsters.size()):
		if monsters[i].kind == "slug" and monsters[i].den == den and monsters[i].state == "gone":
			monsters[i] = actor
			creature_audio_event.emit("slug_emerge",den)
			threat_dispatch.emit("slug",den,"slug",actor)
			message = "Из разведанного лаза выполз слизень."
			return
	monsters.append(actor)
	creature_audio_event.emit("slug_emerge",den)
	threat_dispatch.emit("slug",den,"slug",actor)
	message = "Из разведанного лаза выполз слизень."

func _tick_stock_slug() -> void:
	if stock_slug.is_empty() or (stock_slug.air_reference > 0.0 and oxygen_remaining / stock_slug.air_reference < 0.3):
		return
	# Retail Back To Basics derives its tier anew from current depot stock.
	var tier := 0
	for threshold in [10,20,25,30,35,37,40,41,42,43,44]:
		if crystals > threshold:
			tier += 1
	var active: Array = monsters.filter(func(m): return m.kind == "slug" and m.state != "gone")
	# Authored guard: limit live attackers to the current tier and available discovered holes.
	if active.size() >= tier:
		return
	var opens: Array[Vector2i] = []
	for den in stock_slug.dens:
		if cells.get(den, "") in ["floor", "rubble"] and not structures.has(den) and not construction_sites.has(den) and (not fog_enabled or revealed.has(den)) and not active.any(func(actor): return actor.den == den) and not workers.any(func(w): return w.cell == den):
			opens.append(den)
	if opens.is_empty():
		return
	stock_slug.remaining = maxf(0.0, stock_slug.remaining - STEP)
	if stock_slug.remaining > 0.0000001:
		return
	stock_slug.remaining = stock_slug.cadence
	for i in range(tier):
		if opens.is_empty() or active.size() >= tier:
			break
		stock_slug.rng = (int(stock_slug.rng) * 48271) % 2147483647
		if int(stock_slug.rng) % 100 >= 10:
			continue
		var den: Vector2i = opens.pop_front()
		var actor := {"kind":"slug","den":den,"cell":den,"pos":Vector2(den),"state":"roaming",
			"warning":0.0,"repelled":false,"next":NONE}
		var replaced := false
		for j in range(monsters.size()):
			if monsters[j].kind == "slug" and monsters[j].den == den and monsters[j].state == "gone":
				monsters[j] = actor
				replaced = true
				break
		if not replaced:
			monsters.append(actor)
		active.append(actor)
		creature_audio_event.emit("slug_emerge",den)
		threat_dispatch.emit("slug",den,"slug",actor)
		message = "Запасы кристаллов привлекли слизня."

func _tick_stock_lava_ambushes() -> void:
	for ambush in stock_lava_ambushes:
		var den: Vector2i = ambush.den
		if ambush.triggered or crystals < ambush.threshold or (fog_enabled and not revealed.has(den)):
			continue
		if not cells.get(den, "") in ["floor", "rubble", "lava"] or structures.has(den) or construction_sites.has(den) or workers.any(func(w): return w.cell == den) or monsters.any(func(m): return m.den == den and m.state != "gone"):
			continue
		ambush.triggered = true
		monsters.append({"kind":"lava","den":den,"cell":den,"pos":Vector2(den),"state":"warning",
			"warning":ambush.warning,"repelled":false,"next":NONE})
		message = "Запасы кристаллов привлекли лавового монстра. Он выходит из укрытия."

# No wall is replaced or made passable, and there is no extraction reward.
# The separate trigger needs a surveyed real wall and a real nearby worker.
func _rock_emerge_wall_available(wall:Vector2i)->bool:
	return cells.get(wall,"") in ["dirt","wall","hard_rock","crystal","ore"] and not reinforced_walls.has(wall)

func _tick_rock_wall_emergence()->void:
	if rock_wall_emergence()!="pending":return
	var wall:=ROCK_EMERGE_WALL
	var landing:=ROCK_EMERGE_LANDING
	if not _rock_emerge_wall_available(wall):
		set_rock_wall_emergence("blocked")
		return
	if fog_enabled and (not revealed.has(wall) or not revealed.has(landing)):return
	if not cells.get(landing,"") in ["floor","rubble"] or structures.has(landing) or construction_sites.has(landing):return
	# Allow a miner already assigned reinforcement to finish their existing job,
	# rather than spawning on top of them before the hammer has contacted rock.
	if _wall_being_reinforced(wall):return
	# Spawn out onto unoccupied floor, not through an approaching miner.
	if workers.any(func(w):return w.state!="evacuated" and (w.cell==landing or w.path.has(landing))):return
	if not workers.any(func(w):return w.state!="evacuated" and not w.get("ferry_passenger",false) and (Vector2i(w.cell)-landing).length_squared()<=1):return
	set_rock_wall_emergence("triggered")
	monsters.append({"kind":"rock","den":landing,"cell":landing,"pos":Vector2(landing),"state":"warning","warning":ROCK_EMERGE_SECONDS,"repelled":false,"next":NONE,"emerge_wall":wall})
	creature_audio_event.emit("rock_warning",wall)
	message="Из северной стены осыпается порода. Каменный монстр!"

# An equipped idle defender is reserved when the player sounds the alarm.
# Existing material commitments still finish normally; never discard cargo
# or cancel a paid construction. Explicit player movement remains available.
func _guard_on_duty(w:Dictionary)->bool:
	return defense_alert_active and bool(resource_priority.get("field_guard_duty",false)) and w.vehicle=="" and (w.get("tools",[]).has("freezer") or w.get("tools",[]).has("pusher"))

func toggle_defense_alert() -> bool:
	if not defense_alert_enabled or finished or failed:
		return false
	defense_alert_active = not defense_alert_active
	if resource_priority.get("field_guard_duty",false):_dirty=true
	defense_alarm_changed.emit(defense_alert_active)
	message = "Объявлена оборонная тревога." if defense_alert_active else "Оборонная тревога отменена."
	return defense_alert_active

func _tick_freeze_status(monster: Dictionary) -> bool:
	if monster.has("defense_cooldown"):
		monster.defense_cooldown -= STEP
		if monster.defense_cooldown <= 0.0000001:
			monster.erase("defense_cooldown")
	if monster.has("defense_frozen"):
		monster.defense_frozen -= STEP
		if monster.defense_frozen > 0.0000001:
			return true
		monster.erase("defense_frozen")
	if not defense_alert_active or not freezer_available() or monster.kind != "rock" or monster.state != "roaming" or monster.has("defense_cooldown") or (fog_enabled and not revealed.has(monster.cell)):
		return false
	for w in workers:
		if w.vehicle != "" or w.state not in ["idle","direct_move"] or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.stun > 0.0 or not w.get("tools",[]).has("freezer"):
			continue
		if (Vector2i(w.cell) - Vector2i(monster.cell)).length_squared() > 4 or _route(w.cell,monster.cell,false,false,false,fog_enabled) == null:
			continue
		monster["defense_frozen"] = 1.6
		monster["defense_cooldown"] = 8.0
		defense_freeze_started.emit(monster.cell)
		defense_freeze_contact.emit(workers.find(w),monsters.find(monster))
		message = "Каменный монстр временно замер."
		return true
	return false

# Original-inspired corridor shove; never moves a monster off its real
# two-cell path or through a wall. It buys time, not damage or fence credit.
func _try_pusher(monster:Dictionary)->bool:
	if not defense_alert_active or not pusher_available() or monster.kind!="rock" or monster.state!="roaming" or monster.has("defense_cooldown") or monster.next==NONE:return false
	if fog_enabled and (not revealed.has(monster.cell) or not revealed.has(monster.next)):return false
	var origin:=Vector2(monster.cell)
	var along:=Vector2(monster.next)-origin
	var at:=Vector2(monster.pos)
	var travelled:=at.distance_to(origin)
	if travelled<.50 or along.length_squared()!=1.:return false
	for i in workers.size():
		var w:Dictionary=workers[i]
		var ahead:=Vector2(w.pos)-at
		if w.vehicle!="" or w.state not in ["idle","direct_move"] or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.stun>0. or not w.get("tools",[]).has("pusher"):continue
		if absf(ahead.cross(along))>.24 or ahead.dot(along)<.35 or ahead.length_squared()>4.:continue
		var route=_route(w.cell,monster.cell,false,false,false,fog_enabled)
		var cardinal:Vector2i=w.cell-monster.cell
		if route==null or route.size()!=absi(cardinal.x)+absi(cardinal.y):continue
		var distance:=.50
		monster.pos=at.move_toward(origin,distance)
		monster["pusher_recovery"]=PUSHER_RECOVERY
		monster["defense_cooldown"]=8.
		defense_pusher_contact.emit(i,monsters.find(monster),distance)
		message="Импульс оттолкнул каменного монстра. Он скоро снова двинется."
		return true
	return false

func _tick_monster(monster: Dictionary) -> void:
	if monster.has("ice_loose_target") and (monster.state!="roaming" or not piles.has(monster.ice_loose_target) or int(piles[monster.ice_loose_target].get("crystal",0))<=0):
		monster.erase("ice_loose_target")
	if monster.state == "gone":
		return
	if monster.has("road_stamp_remaining"):
		_tick_rock_road_stamp(monster)
		return
	if monster.has("wall_return_remaining"):
		var remaining:=maxf(0.,float(monster.wall_return_remaining)-STEP)
		if remaining<=.000001 or not _rock_emerge_wall_available(monster.emerge_wall):
			monster.erase("wall_return_remaining")
			_end_wall_emergence(monster)
		else:monster.wall_return_remaining=remaining
		return
	if monster.has("store_strike_remaining"):
		var previous:float=monster.store_strike_remaining
		var remaining:=maxf(0.,previous-STEP)
		if previous>ROCK_STORE_CONTACT_AT and remaining<=ROCK_STORE_CONTACT_AT:
			_apply_store_hit(monster.cell)
		if remaining<=.000001:
			monster.erase("store_strike_remaining")
			monster.erase("store_strike_outward")
		else:monster.store_strike_remaining=remaining
		return
	if monster.has("ice_meal_remaining") or monster.has("rock_meal_remaining") or monster.has("lava_meal_remaining"):
		var key: String = str(monster.kind)+"_meal_remaining"
		var previous:float=monster[key]
		var remaining:=maxf(0.,previous-STEP)
		if previous>ICE_MEAL_CRUNCH_AT and remaining<=ICE_MEAL_CRUNCH_AT:
			creature_audio_event.emit("monster_crunch",monster.cell)
			message="%s съел кристалл." % _monster_name(monster)
		if remaining<=.000001:
			monster.erase(key)
			if key!="ice_meal_remaining":monster.erase(str(monster.kind)+"_meal_heading")
		else:monster[key]=remaining
		return
	if monster.has("toss_recovery"):
		var recovery:float=monster.toss_recovery-STEP
		if recovery>.000001:monster.toss_recovery=recovery
		else:monster.erase("toss_recovery")
		return
	if monster.has("pusher_recovery"):
		var stagger:float=monster.pusher_recovery-STEP
		if stagger>.000001:monster.pusher_recovery=stagger
		else:monster.erase("pusher_recovery")
		return
	if _tick_freeze_status(monster):
		return
	if _try_pusher(monster):return
	if monster.has("sonic_retreat"):
		_tick_sonic_retreat(monster)
		return
	if monster.kind == "bat":
		_tick_bat(monster)
		return
	if monster.state == "warning":
		var previous_warning:float=monster.warning
		if monster.has("emerge_wall") and not _rock_emerge_wall_available(monster.emerge_wall):
			monster.state="gone"
			message="Выход каменного монстра перекрыт."
			return
		monster.warning -= STEP
		if monster.has("emerge_wall") and previous_warning>ROCK_EMERGE_RELEASE_AT and monster.warning<=ROCK_EMERGE_RELEASE_AT:
			creature_audio_event.emit("wall_release",monster.emerge_wall)
		if monster.warning <= 0.0000001:
			monster.state = "roaming"
			creature_audio_event.emit("slug_emerge" if monster.kind=="slug" else "monster_roar",monster.cell)
			threat_dispatch.emit("slug" if monster.kind=="slug" else "monster",monster.cell,monster.kind,monster)
			message = "%s вышел из укрытия!" % _monster_name(monster)
		return
	if monster.kind != "lava" and cells.get(monster.cell, "") == "lava":
		# Erosion never moves the creature over lava nor awards a fence defence.
		var escape := _safe_erosion_exit(monster.cell)
		if escape == NONE:
			monster.erase("ice_loose_target")
			if monster.repelled:
				_finish_monster_retreat(monster)
			else:
				monster.state = "gone"
			return
		monster.cell = escape
		monster.pos = Vector2(escape)
		monster.next = NONE
	if monster.state == "roaming":
		var fence: Dictionary = structures.get(monster.cell, {})
		if fence.get("kind", "") == "energy_fence" and fence.get("powered", false):
			monster.erase("ice_loose_target")
			monster.state = "retreating"
			monster.repelled = true
			monster.next = NONE
			monster.pos = Vector2(monster.cell)
			fence_contact.emit(monsters.find(monster),monster.cell)
			creature_audio_event.emit("fence_shock",monster.cell)
			message = "Ограждение отогнало монстра. Он бежит в укрытие!"
			return
		if monster.kind == "ice" and _panic_nearby_miner(monster):
			return
		if monster.kind=="rock" and classic_store_strike() and _try_rock_miner_toss(monster):return
	var walkable := ["floor", "base", "rubble"]
	if monster.kind == "lava":
		walkable.append("lava")
	if monster.next != NONE and not cells.get(monster.next, "") in walkable:
		monster.next = NONE
		monster.pos = Vector2(monster.cell)
	if monster.next == NONE:
		var path = _route(monster.cell, monster.den, false, false, monster.kind == "lava") if monster.state == "retreating" else _monster_target_route(monster)
		if path == null:
			if monster.state == "retreating" and monster.repelled:
				_finish_monster_retreat(monster)
			return
		if path.is_empty():
			if monster.state == "retreating":
				_finish_monster_retreat(monster)
			else:
				_monster_raid(monster)
			return
		monster.next = path.front()
	var next: Vector2i = monster.next
	var speed := ICE_MONSTER_SPEED if monster.kind == "ice" else MONSTER_SPEED
	if monster.kind == "slug":
		speed = SLUG_SPEED
	monster.pos = monster.pos.move_toward(Vector2(next), speed * STEP)
	if monster.pos == Vector2(next):
		var heading:Vector2i=next-Vector2i(monster.cell)
		monster.cell = next
		monster.next = NONE
		if monster.kind in ["rock","ice","lava"]:
			creature_audio_event.emit(str(monster.kind)+"_monster_step",next)
		if classic_road_stamp() and monster.kind=="rock" and (monster.has("emerge_wall") or classic_all_rock_stamps()) and monster.state=="roaming" and not monster.repelled and _can_rock_stamp_road(next) and not monsters.any(func(m):return m.cell==next and m.has("road_stamp_remaining")):
			monster["road_stamp_remaining"]=ROCK_STAMP_SECONDS
			monster["road_stamp_heading"]=heading
			monster["road_stamp_hit"]=false
			message="Каменный монстр занёс ногу над энергопутём."

# Ordinary paths are destructible, but powered approaches forming part
# of an oriented building's footprint remain structural in this version.
func _can_rock_stamp_road(cell:Vector2i)->bool:
	if not roads.has(cell) or cells.get(cell)!="floor" or structures.has(cell) or construction_sites.has(cell) or (fog_enabled and not revealed.has(cell)):return false
	if _is_pad_approach(cell) or _is_dock_approach(cell):return false
	for records in [structures,construction_sites]:
		for anchor in records:
			var r:Dictionary=records[anchor]
			for key in ["full_power_facing","refinery_facing","workshop_facing"]:
				if r.has(key) and anchor+r[key]==cell:return false
			if r.has("super_facing") and cell in [anchor+r.super_facing,anchor+r.super_facing+super_side(r.super_facing)]:return false
	return true

func _tick_rock_road_stamp(monster:Dictionary)->void:
	var previous:float=monster.road_stamp_remaining
	var remaining:=maxf(0.,previous-STEP)
	if previous>ROCK_STAMP_CONTACT_AT and remaining<=ROCK_STAMP_CONTACT_AT and _can_rock_stamp_road(monster.cell):
		# The actual road disappears and becomes one layer of physical rubble
		# exactly at the foot contact. No ore refund, damage to miners, or
		# resource credit is invented. Recompute the power graph immediately.
		roads.erase(monster.cell)
		_add_rubble(monster.cell)
		monster.road_stamp_hit=true
		_update_power()
		_dirty=true
		creature_audio_event.emit("road_stamp",monster.cell)
		message="Каменный монстр разбил энергопуть. Расчистите щебень и восстановите сеть."
		_check_objective()
	if remaining<=.000001:
		monster.erase("road_stamp_remaining")
		monster.erase("road_stamp_heading")
		monster.erase("road_stamp_hit")
	else:monster.road_stamp_remaining=remaining

func _tick_sonic_retreat(monster: Dictionary) -> void:
	monster.sonic_retreat -= STEP
	if monster.sonic_retreat <= 0.0000001 or cells.get(monster.cell, "") == "lava":
		monster.erase("sonic_retreat")
		monster.state = "roaming"
		monster.next = NONE
		monster.pos = Vector2(monster.cell)
		return
	if monster.next != NONE and not cells.get(monster.next, "") in ["floor","base","rubble"]:
		monster.next = NONE
		monster.pos = Vector2(monster.cell)
	if monster.next == NONE:
		var route = _route(monster.cell, monster.den, false)
		if route == null or route.is_empty():
			return
		monster.next = route.front()
	var next: Vector2i = monster.next
	monster.pos = monster.pos.move_toward(Vector2(next), SLUG_SPEED * STEP)
	if monster.pos == Vector2(next):
		monster.cell = next
		monster.next = NONE
		sonic_slug_retreated.emit(next)

func _tick_bat(bat: Dictionary) -> void:
	if bat.state == "warning":
		bat.warning = maxf(0.0, bat.warning - STEP)
		if bat.warning <= 0.0000001:
			bat.state = "roaming"
		return
	if cells.get(bat.cell, "") == "lava":
		var escape := _safe_erosion_exit(bat.cell)
		if escape == NONE:
			bat.erase("follow_worker");bat.erase("follow_remaining")
			bat.state = "gone"
			return
		bat.cell = escape
		bat.pos = Vector2(escape)
		bat.next = NONE
	bat.warning = maxf(0.0, bat.warning - STEP)
	if bat.has("follow_worker"):
		var idx:int=bat.follow_worker
		bat.follow_remaining=maxf(0.,float(bat.follow_remaining)-STEP)
		if bat.follow_remaining<=0.000001 or idx<0 or idx>=workers.size() or workers[idx].vehicle!="" or workers[idx].state=="evacuated" or cells.get(workers[idx].cell) not in ["floor","base","rubble"]:
			bat.erase("follow_worker");bat.erase("follow_remaining")
			bat.state="retreating"
	if bat.warning <= 0.0000001:
		for index in workers.size():
			var w:Dictionary=workers[index]
			if w.state != "evacuated" and w.vehicle == "" and w.cell == bat.cell:
				var dropped:=classic_bat_drop() and _drop_miner_cargo(index,false)
				var escaped:=false
				if dropped:escaped=_bat_escape(index,bat)
				elif classic_bat_panic() and w.cargo.is_empty() and w.cargo_units.is_empty() and not w.has("rapid_berth") and not w.ferry_passenger:
					escaped=_panic_empty_miner(index,bat)
				if classic_bat_panic() and escaped:
					bat["follow_worker"]=index
					bat["follow_remaining"]=BAT_FOLLOW_SECONDS
				w.stun = maxf(w.stun, BAT_SCARE_SECONDS)
				bat.warning = BAT_CONTACT_COOLDOWN
				bat_contact.emit(monsters.find(bat),index,dropped or escaped)
				creature_audio_event.emit("bat_scare",bat.cell)
				message = "Летучая мышь напугала шахтёра: груз на полу, его можно собрать." if dropped else ("Шахтёр испугался летучих мышей и отступает." if escaped else "Летучая мышь испугала пешего шахтёра. Он скоро продолжит работу.")
				break
	if bat.next != NONE and not cells.get(bat.next, "") in ["floor", "base", "rubble"]:
		bat.next = NONE
		bat.pos = Vector2(bat.cell)
	if bat.next == NONE:
		var target := Vector2i(workers[int(bat.follow_worker)].cell) if bat.has("follow_worker") else (_bat_endpoint(bat.den) if bat.state == "roaming" else Vector2i(bat.den))
		var path = _route(bat.cell, target, false)
		if path == null:
			return
		if path.is_empty():
			if not bat.has("follow_worker"):bat.state = "retreating" if bat.state == "roaming" else "roaming"
			return
		bat.next = path.front()
	var next: Vector2i = bat.next
	bat.pos = bat.pos.move_toward(Vector2(next), BAT_SPEED * STEP)
	if bat.pos == Vector2(next):
		bat.cell = next
		bat.next = NONE

# Choose a single reachable surveyed dry step. Never order an escape into
# a hazard or a blocked tile; if none exists the miner stays stunned.
func _bat_escape_target(index:int,bat:Dictionary)->Vector2i:
	var w:Dictionary=workers[index]
	var home=_route(w.cell,base,false,false,false,fog_enabled)
	var choices:Array[Vector2i]=[]
	if home!=null and not home.is_empty():choices.append(home.front())
	for d in DIRECTIONS:
		var p:Vector2i=w.cell+d
		if not choices.has(p):choices.append(p)
	for p in choices:
		if [bat.cell,bat.next].has(p) or cells.get(p)!="floor" or _erosion_cells.has(p) or ceiling_hazards.has(p) or (fog_enabled and not revealed.has(p)) or structures.has(p) or construction_sites.has(p) or parked_vehicles.has(p) or _route(w.cell,p,false,false,false,fog_enabled)!=[p]:continue
		return p
	return NONE

func _bat_escape(index:int,bat:Dictionary)->bool:
	var target:=_bat_escape_target(index,bat)
	if target==NONE:return false
	request_move(index,target)
	return workers[index].state=="direct_move" and workers[index].target==target

func _panic_empty_miner(index:int,bat:Dictionary)->bool:
	var w:Dictionary=workers[index]
	var target:=_bat_escape_target(index,bat)
	if target==NONE:return false
	# Never cancel reserved construction, specialist jobs, boarding or prepaid resources.
	if w.state=="collecting":_release_pile_claim(w)
	elif w.state not in ["idle","direct_move"]:return false
	request_move(index,target)
	return w.state=="direct_move" and w.target==target

func _bat_endpoint(den: Vector2i) -> Vector2i:
	var queue: Array[Vector2i] = [den]
	var distance := {den: 0}
	var chosen := den
	var cursor := 0
	while cursor < queue.size():
		var p := queue[cursor]
		cursor += 1
		if distance[p] > distance[chosen]:
			chosen = p
		if distance[p] >= BAT_PATROL_RADIUS:
			continue
		for d in DIRECTIONS:
			var n: Vector2i = p + d
			if not distance.has(n) and cells.get(n, "") in ["floor", "base", "rubble"]:
				distance[n] = distance[p] + 1
				queue.append(n)
	return chosen

func _monster_name(monster: Dictionary) -> String:
	match monster.kind:
		"ice": return "Ледяной монстр"
		"lava": return "Лавовый монстр"
		"slug": return "Слизень"
		_: return "Каменный монстр"

# Narrow tutorial encounter: a direct walking order may cross the rock
# monster. Never take cargo, reserved work, vehicle occupants or a freezer.
func _try_rock_miner_toss(monster:Dictionary)->bool:
	var at:Vector2=monster.pos
	if fog_enabled and not revealed.has(monster.cell):return false
	for i in workers.size():
		var w:Dictionary=workers[i]
		var origin:Vector2=w.pos
		if w.state!="direct_move" or not w.vehicle.is_empty() or w.stun>0. or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.get("tools",[]).any(func(k):return k in ["freezer","pusher"]) or w.has("rapid_berth") or origin.distance_squared_to(at)>.42*.42:continue
		var cell:Vector2i=w.cell
		var target:=NONE
		var score:=.35
		for d in DIRECTIONS:
			if absf((origin-Vector2(cell)).cross(Vector2(d)))>.22:continue
			var p:Vector2i=cell+d
			if p in [monster.cell,monster.next] or cells.get(p)!="floor" or structures.has(p) or construction_sites.has(p) or parked_vehicles.has(p) or ceiling_hazards.has(p) or _erosion_cells.has(p) or (fog_enabled and not revealed.has(p)):continue
			if workers.any(func(other):return other.cell==p) or _route(cell,p,false,false,false,fog_enabled)!=[p]:continue
			var distance:=Vector2(p).distance_squared_to(at)
			if distance>score:
				score=distance
				target=p
		if target==NONE:continue
		w.cell=target
		_idle(w)
		w.stun=1.05
		monster["toss_recovery"]=ROCK_TOSS_RECOVERY
		rock_miner_tossed.emit(monsters.find(monster),i,origin,target)
		message="Каменный монстр отбросил шахтёра. Он скоро встанет."
		return true
	return false

func _panic_nearby_miner(monster: Dictionary) -> bool:
	# After a true dropped crystal, seek the physical mineral rather than
	# repeatedly stunning the same carrier while it is still nearby.
	if monster.has("ice_loose_target"):return false
	for index in workers.size():
		var w:Dictionary=workers[index]
		if w.state == "evacuated" or w.vehicle != "" or w.cell != monster.cell:
			continue
		var point:=_miner_drop_cell(w) if classic_ice_drop() and w.cargo=="crystal" and can_drop_miner_cargo(index) else NONE
		var dropped:=point!=NONE and _drop_miner_cargo(index,false)
		if dropped:
			var escaped:=_bat_escape(index,monster)
			if escaped and classic_ice_meal():w["ice_escape"]=true
			monster["ice_loose_target"]=point
			ice_frightened.emit(index)
		w.stun = maxf(w.stun, .12 if w.get("ice_escape",false) else ICE_PANIC_SECONDS)
		monster.state = "roaming" if dropped else "retreating"
		monster.next = NONE
		monster.pos = Vector2(monster.cell)
		creature_audio_event.emit("monster_roar",monster.cell)
		message = "Ледяной монстр напугал шахтёра и тянется к уроненному кристаллу." if dropped else "Ледяной монстр напугал пешего шахтёра. Он скоро продолжит работу."
		return true
	return false

func _monster_target_route(monster: Dictionary):
	var start: Vector2i = monster.cell
	var allow_lava: bool = monster.kind == "lava"
	var best = null
	if monster.kind=="ice" and monster.has("ice_loose_target"):
		var point:Vector2i=monster.ice_loose_target
		if piles.has(point) and piles[point].crystal>0:
			var dropped_path=_route(start,point,false)
			if dropped_path!=null:return dropped_path
		monster.erase("ice_loose_target")
	if monster.kind == "ice":
		for w in workers:
			if w.vehicle != "" or w.cargo.is_empty():
				continue
			var path = _route(start, w.cell, false)
			if path != null and (best == null or path.size() < best.size()):
				best = path
		if best != null:
			return best
	if monster.kind != "slug":
		for cell in piles:
			if piles[cell].crystal < 1:
				continue
			var path = _route(start, cell, false, false, allow_lava)
			if path != null and (best == null or path.size() < best.size()):
				best = path
		if best != null:
			return best
	for cell in structures:
		if not structures[cell].powered or structures[cell].kind == "energy_fence" or (monster.kind == "slug" and cell == base):
			continue
		var path = _route(start, cell, false, false, allow_lava)
		if path != null and (best == null or path.size() < best.size()):
			best = path
	return best

func _monster_raid(monster: Dictionary) -> void:
	var cell: Vector2i = monster.cell
	var ice_meal:bool=classic_ice_meal() and monster.kind=="ice" and monster.get("ice_loose_target",NONE)==cell
	var meal:bool=ice_meal or (classic_rock_meal() and monster.kind=="rock") or (classic_lava_meal() and monster.kind=="lava")
	monster.erase("ice_loose_target")
	if monster.kind == "slug":
		slug_drains[cell] = _slug_drain_seconds
		creature_audio_event.emit("slug_drain",cell)
		_update_power()
		threat_dispatch.emit("drain",cell,"slug",monster)
		message = "Слизень временно обесточил здание и питающуюся от него ветку."
		monster.state = "retreating"
		_dirty = true
		return
	if piles.has(cell) and piles[cell].crystal > 0:
		piles[cell].crystal -= 1
		if meal:
			monster[str(monster.kind)+"_meal_remaining"]=ICE_MEAL_SECONDS
			if not ice_meal:
				# Face into the meal, away from the first retreat step. This
				# deterministic cardinal heading persists through Continue.
				var retreat=_route(cell,monster.den,false,false,monster.kind=="lava")
				monster[str(monster.kind)+"_meal_heading"]=cell-retreat.front() if retreat!=null and not retreat.is_empty() else Vector2i(0,-1)
			resource_handled.emit("pickup_crystal",cell)
		else:creature_audio_event.emit("monster_crunch",cell)
		if int(piles[cell].get("return_crystal",0)) > piles[cell].crystal:
			if piles[cell].crystal == 0:
				piles[cell].erase("return_crystal")
			else:
				piles[cell]["return_crystal"] = piles[cell].crystal

		if piles[cell].crystal == 0 and piles[cell].ore == 0:
			piles.erase(cell)
			priority_order.erase(cell)
			_paused_piles.erase(cell)
		message = "%s поднял кристалл." % _monster_name(monster) if meal else "%s съел лежавший кристалл!" % _monster_name(monster)
	elif defense_alert_enabled and not resource_priority.get("field_defense",false) and not resource_priority.get("field_alarm_only",false) and monster.kind == "rock" and cell == base and structures.get(cell, {}).get("kind") == "tool_store":
		if classic_store_strike():
			# The authored strike begins at the real contact tile. The store
			# loses integrity at the animation's contact, not at windup.
			var retreat=_route(cell,monster.den,false)
			monster["store_strike_outward"]=retreat.front()-cell if retreat!=null and not retreat.is_empty() else Vector2i.RIGHT
			monster["store_strike_remaining"]=ROCK_STORE_STRIKE_SECONDS
			message="Каменный монстр замахнулся на склад."
		else:_apply_store_hit(cell)
	elif crystals > 0:
		_change_stored_crystals(-1)
		creature_audio_event.emit("monster_crunch",cell)
		message = "%s унёс кристалл из запасов." % _monster_name(monster)
	else:
		message = "%s добрался до базы и ушёл ни с чем." % _monster_name(monster)
	monster.state = "retreating"
	_dirty = true

func _apply_store_hit(cell:Vector2i)->void:
	if structures.get(cell,{}).get("kind","")!="tool_store":return
	# Preserve the existing teaching protection: never consume its only
	# construction crystal or remove the powered base root.
	var integrity:=int(structures[cell].get("integrity",100))
	var remaining:=maxi(50,integrity-10)
	message="Склад выдержал удар каменного монстра."
	if remaining<integrity:
		structures[cell]["integrity"]=remaining
		message="Удар по складу. Прочность: %d%%." % remaining
		if not defense_alert_active:
			defense_alert_active=true
			defense_alarm_changed.emit(true)
			message+=" Тревога!"
		defense_store_struck.emit(cell)
	_dirty=true

func _end_wall_emergence(monster:Dictionary)->void:
	monster.state="gone"
	if monster.repelled:
		monsters_repelled+=1
		_check_objective()

func _finish_monster_retreat(monster: Dictionary) -> void:
	if monster.has("emerge_wall"):
		# Only an intact unreinforced source supports the reverse entry.
		# Do not replay an attack or award an extra fence defence on Continue.
		if monster.cell==monster.den and _rock_emerge_wall_available(monster.emerge_wall):
			monster["wall_return_remaining"]=ROCK_WALL_RETURN_SECONDS
			monster.next=NONE
			monster.pos=Vector2(monster.den)
		else:
			_end_wall_emergence(monster)
		return
	if monster.repelled:
		monster.state = "gone"
		monsters_repelled += 1
		_check_objective()
	elif monster.kind == "slug" and (monster.den == population_slug.get("den", NONE) or stock_slug.get("dens", []).has(monster.den)):
		monster.state = "gone"
	else:
		monster.state = "warning"
		monster.warning = MONSTER_RETRY_DELAY
		message = "%s снова затаился. Подготовьте ограждение." % _monster_name(monster)

func _wall_being_reinforced(cell: Vector2i) -> bool:
	for w in workers:
		if w.target == cell and w.state == "reinforcing":
			return true
	return false

func refinery_recipe(cell: Vector2i) -> int:
	var building: Dictionary = structures.get(cell, {})
	return maxi(2, 6 - int(building.get("level", 1))) if building.get("kind", "") == "ore_refinery" else 0

func stationary_mining_range(station: Vector2i) -> int:
	var building: Dictionary = structures.get(station, {})
	return 5 if building.get("kind", "") == "mining_laser" and building.get("powered", false) else 0

func stationary_mining_capacity(station: Vector2i) -> int:
	var building: Dictionary = structures.get(station, {})
	if building.get("kind", "") != "mining_laser":
		return 0
	return 4 if building.level >= 2 else 2

func stationary_mining_pulses(station: Vector2i) -> int:
	return int(structures.get(station, {}).get("mining_pulses",0))

func request_stationary_mining_pulse(station: Vector2i, target: Vector2i) -> bool:
	var accepted := _apply_request_stationary_mining_pulse(station,target)
	_commit_stored_reserve()
	return accepted

func _apply_request_stationary_mining_pulse(station: Vector2i, target: Vector2i) -> bool:
	if finished or failed:
		return false
	var reach := stationary_mining_range(station)
	if reach == 0:
		message = "Горный лазер не запитан."
		return false
	var tile: String = cells.get(target, "")
	if staged_seam_remaining(target) > 0 or tile not in ["dirt","wall", "hard_rock", "ore", "crystal"] or queued.has(target) or workers.any(func(w): return w.target == target or w.cell == target):
		message = "Выберите свободную стену или жилу для разработки."
		return false
	var delta := target - station
	var length := absi(delta.x) + absi(delta.y)
	if length < 1 or length > reach or (delta.x != 0 and delta.y != 0) or (fog_enabled and not revealed.has(station)):
		message = "Горный лазер работает по прямой в пределах пяти разведанных клеток."
		return false
	var direction := Vector2i(signi(delta.x),signi(delta.y))
	for step in range(1, length + 1):
		var point := station + direction * step
		if (fog_enabled and not revealed.has(point)) or (step < length and (cells.get(point, "") not in ["floor","base","rubble"] or structures.has(point) or construction_sites.has(point))):
			message = "Между лазером и стеной нет открытого разведанного прохода."
			return false
	var charge := stationary_mining_pulses(station)
	if charge == 0:
		if not _pay(0, 1):
			return false
		charge = stationary_mining_capacity(station)
	structures[station]["mining_pulses"] = charge - 1
	# A full paid firing cycle produces exactly one exhausted crystal at the Tool Store.
	if charge == 1:discharged_crystals += 1
	_erase_pending_brace(target)
	reinforced_walls.erase(target)
	collapse_sources.erase(target)
	mobile_mining_work.erase(target)
	cells[target] = "floor"
	if _leaves_rubble(target):
		_add_rubble(target)
	if tile in ["ore", "crystal"]:
		piles[target] = {"ore":int(tile == "ore"), "crystal":int(tile == "crystal")}
		if tile == "crystal":
			crystal_excavated.emit(target)
	mechanism_audio_event.emit("mining_pulse_station",station)
	message = _loose_mineral_message(tile) if tile in ["ore", "crystal"] else "Горный лазер обработал породу."
	_dirty = true
	_recruit_reachable()
	_check_objective()
	return true

# The PC cutter can rotate its emitter in a full circle. Preserve the
# established three-cell reach and charge, but don't restrict it to axes.
func mobile_mining_in_range(origin:Vector2i,target:Vector2i)->bool:
	var distance:=origin.distance_squared_to(target)
	return distance>0 and distance<=9

func _mobile_beam_transit_clear(cell:Vector2i)->bool:
	return (not fog_enabled or revealed.has(cell)) and cells.get(cell,"") in ["floor","base","rubble"] and not structures.has(cell) and not construction_sites.has(cell) and geology_apron_owner(cell)==cell and refinery_back_owner(cell)==cell and experimental_plant_body_owner(cell)==cell

func mobile_mining_line_clear(origin:Vector2i,target:Vector2i)->bool:
	if not mobile_mining_in_range(origin,target) or (fog_enabled and (not revealed.has(origin) or not revealed.has(target))):return false
	# Integer supercover traversal. At a grid corner both side cells
	# need a surveyed opening; never fire through touching rock corners.
	var delta:=target-origin
	var dx:=absi(delta.x);var dy:=absi(delta.y)
	var sx:=signi(delta.x);var sy:=signi(delta.y)
	var nx:=0;var ny:=0
	var point:=origin
	while point!=target:
		var cross_x:=(2*nx+1)*dy
		var cross_y:=(2*ny+1)*dx
		if cross_x==cross_y:
			if not _mobile_beam_transit_clear(point+Vector2i(sx,0)) or not _mobile_beam_transit_clear(point+Vector2i(0,sy)):return false
			point+=Vector2i(sx,sy);nx+=1;ny+=1
		elif cross_x<cross_y:
			point.x+=sx;nx+=1
		else:
			point.y+=sy;ny+=1
		if point!=target and not _mobile_beam_transit_clear(point):return false
	return true

func request_crusher_beam(worker_index: int, cell: Vector2i) -> bool:
	var accepted := _apply_request_crusher_beam(worker_index,cell)
	_commit_stored_reserve()
	return accepted

func _apply_request_crusher_beam(worker_index: int, cell: Vector2i) -> bool:
	if has_meta(&"drill_relay"):
		message = "Здесь упражнение на контактный бур, без горного импульса."
		return false
	if finished or failed or worker_index < 0 or worker_index >= workers.size():
		return false
	var w: Dictionary = workers[worker_index]
	if w.vehicle not in ["chrome_crusher","small_laser_cutter","large_laser_cutter"] or w.state != "idle" or cells.get(cell, "") not in ["dirt","wall", "hard_rock"] or queued.has(cell) or workers.any(func(other): return other.target == cell or other.cell == cell):
		message = "Выберите свободную машину с горным излучателем и необрабатываемую стену."
		return false
	if not mobile_mining_in_range(w.cell,cell):
		message = "Горный импульс действует в радиусе трёх клеток."
		return false
	if not mobile_mining_line_clear(w.cell,cell):
		message = "Между машиной и стеной нет открытого разведанного прохода."
		return false
	var pulses: int = w.get("crusher_pulses", 0)
	if pulses == 0:
		if not _pay(0, 1):
			return false
		pulses = 2 if w.vehicle == "small_laser_cutter" else 4
	w["crusher_pulses"] = pulses - 1
	# Keep the existing upfront stock debit and partial charge; only the last
	# accepted pulse makes the crystal available for a recharge.
	if pulses == 1:discharged_crystals += 1
	if w.get("progressive_mining",false):
		var resistance:float=MOBILE_MINING_RESISTANCE[w.vehicle][cells[cell]]
		# The installed second Large Cutter emitter doubles the work of
		# the same paid mining pulse. Chrome's mechanical drill kit does
		# not change its mining emitter.
		var strength:float=MOBILE_MINING_PULSE_WORK*(2.0 if w.vehicle=="large_laser_cutter" and w.get("vehicle_upgraded",false) else 1.0)
		var work:float=mobile_mining_work.get(cell,0.0)+strength/resistance
		if work+0.000001<1.0:
			mobile_mining_work[cell]=work
			mechanism_audio_event.emit("mining_pulse_mobile",w.cell)
			message="Порода обработана: %d%%. Нужен следующий импульс." % mini(99,roundi(work*100.0))
			_dirty=true
			_check_objective()
			return true
	mobile_mining_work.erase(cell)
	_erase_pending_brace(cell)
	reinforced_walls.erase(cell)
	collapse_sources.erase(cell)
	cells[cell] = "floor"
	if _leaves_rubble(cell):
		_add_rubble(cell)
	mechanism_audio_event.emit("mining_pulse_mobile",w.cell)
	message = "Горный импульс открыл проход."
	_dirty = true
	_recruit_reachable()
	_check_objective()
	return true

func request_dozer_clear(worker_index: int, cell: Vector2i) -> void:
	if finished or failed or worker_index < 0 or worker_index >= workers.size():
		return
	var w: Dictionary = workers[worker_index]
	if w.vehicle != "loader_dozer" or w.state != "idle" or cells.get(cell, "") != "rubble":
		message = "Выберите свободный Loader Dozer и клетку завала."
		return
	if (fog_enabled and not revealed.has(cell)) or queued.has(cell) or workers.any(func(other): return other.target == cell):
		message = "Завал не разведан или уже назначен другому шахтёру."
		return
	var route = _route(w.cell, cell, true, false, false, fog_enabled)
	if route == null:
		message = "Loader Dozer не может подъехать к завалу."
		return
	w.state = "dozer_clearing"
	w.target = cell
	w.path = route
	message = "Loader Dozer направляется к завалу."

func reinforcement_capacity() -> int:
	var support := 0
	for building in structures.values():
		if building.kind == "support_station" and building.powered:
			support += 1
	return maxi(9, support * 10) if oxygen_remaining >= 0.0 else 9 + support * 10

func _reinforcement_port_powered(cell: Vector2i) -> bool:
	var building: Dictionary = structures.get(cell, {})
	return building.get("kind", "") in ["tool_store", "teleport_pad"] and building.get("powered", false) and _connected.has(cell) and _route(base, cell, false, false, false, fog_enabled) != null

func _reinforcement_bay(cell: Vector2i) -> Vector2i:
	var facing:Vector2i=structures.get(cell,{}).get("pad_facing",Vector2i.ZERO)
	for d in (DIRECTIONS if facing==Vector2i.ZERO else [facing]):
		var bay: Vector2i = cell + d
		if not cells.get(bay, "") in ["floor", "rubble"] or structures.has(bay) or construction_sites.has(bay) or stranded.has(bay):
			continue
		if fog_enabled and not revealed.has(bay):
			continue
		if not workers.any(func(w): return w.state!="evacuated" and w.cell == bay):
			return bay
	return NONE

func request_reinforcement(cell: Vector2i) -> void:
	if finished or failed or not reinforcements_enabled or (not allowed_modes.is_empty() and not allowed_modes.has("request_reinforcement")):
		return
	if not pending_reinforcement.is_empty():
		message = "Шахтёр уже готовится к телепортации."
		return
	if active_worker_count() >= reinforcement_capacity():
		message = "Достигнут предел отряда. Нужна запитанная станция жизнеобеспечения."
		return
	if (fog_enabled and not revealed.has(cell)) or not _reinforcement_port_powered(cell) or _reinforcement_bay(cell) == NONE:
		message = "Нужен разведанный запитанный склад или телеплощадка со свободным выходом."
		return
	pending_reinforcement = {"cell": cell, "remaining": 1.2}
	message = "Запрошено подкрепление: один шахтёр."

func _tick_reinforcement() -> void:
	if pending_reinforcement.is_empty():
		return
	var cell: Vector2i = pending_reinforcement.cell
	if not structures.get(cell, {}).get("kind", "") in ["tool_store", "teleport_pad"]:
		pending_reinforcement.clear()
		message = "Место телепортации потеряно. Запросите подкрепление заново."
		return
	if not _reinforcement_port_powered(cell) or active_worker_count() >= reinforcement_capacity():
		return
	pending_reinforcement.remaining = maxf(0.0, pending_reinforcement.remaining - STEP)
	if pending_reinforcement.remaining > 0.0000001:
		return
	var bay := _reinforcement_bay(cell)
	if bay == NONE:
		return
	pending_reinforcement.clear()
	_add_worker(bay)
	_dirty = true
	message = "Подкрепление прибыло: новый шахтёр в отряде."
	reinforcement_arrived.emit(cell,bay,workers.size() - 1)

func request_parked_board(worker_index: int, cell: Vector2i) -> void:
	if finished or failed or worker_index < 0 or worker_index >= workers.size():
		return
	var w: Dictionary = workers[worker_index]
	var rig: Dictionary = parked_vehicles.get(cell, {})
	if not vehicle_parking and rig.get("kind") not in WATER_RETURNABLE:return
	if rig.is_empty() or (fog_enabled and not revealed.has(cell)) or w.state != "idle" or w.vehicle != "" or w.has("rapid_berth") or not w.cargo.is_empty() or not w.cargo_units.is_empty():
		message = "Нужен свободный пеший шахтёр и разведанная машина."
		return
	if rig.kind in WATER_RETURNABLE and (not w.get("sailor",false) or not _rider_board_powered(rig)):
		message="Для посадки на судно нужны обученный моряк и запитанные доки."
		return
	if rig.kind == "tunnel_scout" and not w.get("pilot", false):
		message = "Для Tunnel Scout нужен обученный пилот."
		return
	if rig.kind not in ["tunnel_scout","rapid_rider","cargo_carrier"] and (strict_driver or rig.get("independent_driver",false) or rig.kind in ["hover_scout", "loader_dozer"] or (classic_grinder_delivery() and rig.kind=="granite_grinder")) and not w.get("driver", false):
		message = "Для этой машины нужен водитель."
		return
	if workers.any(func(other): return other.state == "boarding_parked" and other.target == cell):
		message = "К этой машине уже идёт шахтёр."
		return
	var path = _route(w.cell, parked_board_target(cell), false, false, false, fog_enabled)
	if path == null:
		message = "К машине нет разведанного сухого прохода."
		return
	rig.erase("driver_requested")
	w.state = "boarding_parked"
	w.target = cell
	w.path = path
	message = "Шахтёр идёт к припаркованной машине."

func vehicle_return_value(worker_index: int) -> int:
	if worker_index < 0 or worker_index >= workers.size():
		return 0
	var w: Dictionary = workers[worker_index]
	if water_vehicle_return_kind(worker_index):
		return int(w.get("water_paid_crystals",0))
	if w.get("recovery_rig",false) or (not RETURNABLE.has(w.vehicle) and not (w.vehicle=="tunnel_scout" and w.get("independent_driver",false))):
		return 0
	return int(w.get("vehicle_paid_crystals",0))

# Only actual paid aquatic commissions carry a receipt. Older saves,
# exercise boats and the recovered mission carrier are not credited.
func water_vehicle_return_kind(worker_index:int)->bool:
	if worker_index < 0 or worker_index >= workers.size():
		return false
	var w:Dictionary=workers[worker_index]
	return w.vehicle in WATER_RETURNABLE or (w.vehicle=="" and w.has("rapid_berth"))

# A completed powered quay owns its one wet tile; a compact legacy dock
# may use an adjacent, unclaimed water tile. Never teleport from open water.
func _water_return_site(w:Dictionary)->Dictionary:
	var water:Vector2i=w.get("rapid_berth",w.cell)
	if w.state!="idle" or w.stun>0.0 or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.has("rapid_cargo") or w.ferry_passenger or w.has("carrier_passenger") or w.has("carrier_foot_passenger"):
		return {}
	return _water_return_berth_site(water,w,w.cell if w.has("rapid_berth") else NONE)

func _water_return_berth_site(water:Vector2i,w:Dictionary={},shore:=NONE)->Dictionary:
	if cells.get(water)!="water" or (fog_enabled and not revealed.has(water)):
		return {}
	if workers.any(func(other):return not is_same(other,w) and other.state!="evacuated" and (other.cell==water or other.get("rapid_berth",NONE)==water or (other.state=="launching" and other.ferry_home==water))):
		return {}
	var owner:=_dock_berth_owner(water)
	for d in DIRECTIONS:
		var dock:Vector2i=water+d
		var b:Dictionary=structures.get(dock,{})
		if b.get("kind")!="docks" or not b.get("powered",false) or owner not in [NONE,dock] or (fog_enabled and not revealed.has(dock)):
			continue
		var facing:Vector2i=b.get("dock_facing",Vector2i.ZERO)
		if facing!=Vector2i.ZERO and water!=dock+facing:
			continue
		if shore!=NONE and shore!=dock and (facing==Vector2i.ZERO or shore!=dock-facing):
			continue
		if cells.get(dock)!="floor" or _erosion_cells.has(dock) or workers.any(func(other):return not is_same(other,w) and other.state!="evacuated" and other.cell==dock):
			continue
		var land_candidates:Array=[dock-facing] if facing!=Vector2i.ZERO else DIRECTIONS.map(func(side):return dock+side)
		for land in land_candidates:
			if cells.get(land) not in ["floor","rubble"] or structures.has(land) or construction_sites.has(land) or piles.has(land) or recharge_cells.has(land) or parked_vehicles.has(land) or stranded.has(land) or _erosion_cells.has(land) or (fog_enabled and not revealed.has(land)):
				continue
			if geology_apron_owner(land)!=land or refinery_back_owner(land)!=land or experimental_plant_body_owner(land)!=land or workshop_bay_owner(land)!=land:
				continue
			if _route(dock,land,false,false,false,fog_enabled)==null or _route(land,base,false,false,false,fog_enabled)==null:
				continue
			return {"dock":dock,"land":land,"water":water}
	return {}

func can_return_vehicle(worker_index: int) -> bool:
	if finished or failed or vehicle_return_value(worker_index) <= 0:
		return false
	var w: Dictionary = workers[worker_index]
	if water_vehicle_return_kind(worker_index):
		return not _water_return_site(w).is_empty()
	var cell: Vector2i = w.cell
	return w.state == "idle" and w.cargo.is_empty() and w.cargo_units.is_empty() and cells.get(cell,"") in ["floor","rubble"] and not _erosion_cells.has(cell) and (not fog_enabled or revealed.has(cell)) and not structures.has(cell) and not construction_sites.has(cell) and geology_apron_owner(cell) == cell and refinery_back_owner(cell)==cell and experimental_plant_body_owner(cell)==cell and workshop_bay_owner(cell)==cell and not _is_pad_approach(cell) and not _is_dock_approach(cell) and not parked_vehicles.has(cell) and not recharge_cells.has(cell) and not piles.has(cell) and not stranded.has(cell) and not workers.any(func(other): return not is_same(other,w) and other.cell == cell)

func request_return_vehicle(worker_index: int) -> bool:
	if not can_return_vehicle(worker_index):
		message = "Подведите оплаченный катер без груза и пассажиров к свободным запитанным докам." if water_vehicle_return_kind(worker_index) else "Можно вернуть только оплаченную свободную машину без груза на открытой сухой клетке."
		return false
	var w: Dictionary = workers[worker_index]
	var count := vehicle_return_value(worker_index)
	if water_vehicle_return_kind(worker_index):
		var site:=_water_return_site(w)
		piles[site.land]={"ore":0,"crystal":count,"return_crystal":count}
		if not w.has("rapid_berth"):
			w.cell=site.dock
		w.vehicle=""
		w.erase("water_paid_crystals")
		w.erase("rapid_berth")
		w.erase("rider_manual")
		w.ferry_home=NONE
		w.ferry_dock=NONE
		w.ferry_target=NONE
		_idle(w)
		_clear_dock_worker(w,site.dock)
		message="Катер отправлен на корабль. Моряк на берегу, кристаллы у доков."
		vehicle_teleported.emit("teleport_depart",site.water)
		return true
	piles[w.cell] = {"ore":0,"crystal":count,"return_crystal":count}
	w.vehicle = ""
	w.erase("vehicle_paid_crystals")
	w.erase("independent_driver")
	w.erase("vehicle_upgraded")
	w.erase("cutter_scanner")
	w.erase("engine_upgraded")
	w.erase("vehicle_scanner")
	w.erase("crusher_pulses")
	w.erase("progressive_mining")
	_idle(w)
	message = "Машина отправлена наверх. Кристаллы нужно доставить на склад."
	vehicle_teleported.emit("teleport_depart",w.cell)
	return true

func can_inspect_dismount(w: Dictionary) -> bool:
	return w.vehicle in PARKABLE or (w.vehicle in ["chrome_crusher","large_laser_cutter","small_laser_cutter"] and w.get("independent_driver",false)) or (has_meta(&"drill_relay") and w.vehicle == "chrome_crusher"
		and w.cell == (DrillRelay.CLASSIC_EXIT if classic_drill_relay() else DrillRelay.EXIT) and DrillRelay.chrome_parked_cell(w.cell,cells,classic_drill_relay()))

const PARK_HEADING_KINDS := ["small_digger","granite_grinder","chrome_crusher","large_laser_cutter","small_laser_cutter"]
func request_dismount(worker_index: int, yaw_deg: int = -1) -> void:
	if not vehicle_parking or finished or failed or worker_index < 0 or worker_index >= workers.size():
		return
	var w: Dictionary = workers[worker_index]
	var cell: Vector2i = w.cell
	if w.state != "idle" or not can_inspect_dismount(w) or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.get("recovery_rig", false):
		message = "Можно покинуть только свободную сухопутную машину без груза."
		return
	if cells.get(cell, "") not in ["floor", "rubble"] or _erosion_cells.has(cell) or (fog_enabled and not revealed.has(cell)) or structures.has(cell) or construction_sites.has(cell) or geology_apron_owner(cell) != cell or refinery_back_owner(cell)!=cell or experimental_plant_body_owner(cell)!=cell or workshop_bay_owner(cell)!=cell or _is_pad_approach(cell) or _is_dock_approach(cell) or parked_vehicles.has(cell) or recharge_cells.has(cell) or workers.any(func(other): return not is_same(other,w) and other.cell == cell and other.vehicle != ""):
		message = "Здесь нельзя припарковать машину."
		return
	parked_vehicles[cell] = {"kind":w.vehicle,"upgraded":w.get("vehicle_upgraded", false)}
	if w.vehicle in PARK_HEADING_KINDS and yaw_deg>=0 and yaw_deg<360:
		parked_vehicles[cell]["yaw_deg"]=yaw_deg
	if w.has("engine_upgraded"):
		parked_vehicles[cell]["engine_upgraded"]=true
		w.erase("engine_upgraded")
	if w.has("vehicle_scanner"):
		parked_vehicles[cell]["vehicle_scanner"]=true
		w.erase("vehicle_scanner")
	if w.has("vehicle_paid_crystals"):
		parked_vehicles[cell]["vehicle_paid_crystals"] = w.vehicle_paid_crystals
		w.erase("vehicle_paid_crystals")
	if w.vehicle in ["chrome_crusher","large_laser_cutter","small_laser_cutter"] and w.get("independent_driver",false) and w.has("crusher_pulses"):
		parked_vehicles[cell]["crusher_pulses"]=w.crusher_pulses
		w.erase("crusher_pulses")
	if w.vehicle=="large_laser_cutter" and w.get("independent_driver",false) and w.get("cutter_scanner",false):
		parked_vehicles[cell]["cutter_scanner"]=true
		w.erase("cutter_scanner")
	if w.get("progressive_mining",false):
		parked_vehicles[cell]["progressive_mining"]=true
		w.erase("progressive_mining")
	if w.get("independent_driver",false):
		parked_vehicles[cell]["independent_driver"]=true
		w.erase("independent_driver")
	w.vehicle = ""
	w.erase("vehicle_upgraded")
	_idle(w)
	message = "Шахтёр покинул машину."

func _carrier_dry_shore(shore: Vector2i, water_cell: Vector2i) -> bool:
	return (shore - water_cell).length_squared() == 1 and cells.get(shore, "") in ["floor", "rubble"] and not structures.has(shore) and not construction_sites.has(shore) and (not fog_enabled or (revealed.has(shore) and revealed.has(water_cell)))

func _discover_cargo_carrier() -> void:
	if cargo_carrier_cell == NONE or cargo_carrier_recovered:
		return
	for w in workers:
		if w.vehicle in ["rapid_rider","tunnel_scout","cargo_carrier"] or w.state == "carrier_stowed" or not _carrier_dry_shore(w.cell, cargo_carrier_cell):
			continue
		cargo_carrier_recovered = true
		_add_worker(cargo_carrier_cell)
		var sailor: Dictionary = workers.back()
		sailor.vehicle = "cargo_carrier"
		sailor["sailor"] = true
		_dirty = true
		message = "Обнаружен Cargo Carrier с моряком на борту."
		return

func can_carrier_load(sailor_index: int, passenger_index: int) -> bool:
	if finished or failed or sailor_index < 0 or sailor_index >= workers.size() or passenger_index < 0 or passenger_index >= workers.size() or sailor_index == passenger_index:
		return false
	var sailor: Dictionary = workers[sailor_index]
	var passenger: Dictionary = workers[passenger_index]
	var slot := "carrier_foot_passenger" if passenger.vehicle == "" else "carrier_passenger"
	return (sailor.vehicle == "cargo_carrier" and sailor.get("sailor", false) and sailor.state == "idle"
		and not sailor.has(slot) and (passenger.vehicle == "" or passenger.vehicle in CARRIER_PAYLOADS)
		and not passenger.has("rapid_berth") and passenger.state == "idle" and passenger.cargo.is_empty() and passenger.cargo_units.is_empty()
		and _carrier_dry_shore(passenger.cell,sailor.cell))

func request_carrier_load(sailor_index: int, passenger_index: int) -> void:
	if not can_carrier_load(sailor_index, passenger_index):
		message = "Подведите к грузовому катеру свободного пешего шахтёра или малую машину без груза."
		return
	var sailor: Dictionary = workers[sailor_index]
	var passenger: Dictionary = workers[passenger_index]
	var slot := "carrier_foot_passenger" if passenger.vehicle == "" else "carrier_passenger"
	var transfer_shore:Vector2i=passenger.cell
	sailor[slot] = passenger_index
	passenger.state = "carrier_stowed"
	passenger.cell = sailor.cell
	passenger.pos = sailor.pos
	mechanism_audio_event.emit("dock_load",sailor.cell)
	carrier_transferred.emit(sailor_index,transfer_shore,sailor.cell)
	message = "Пеший шахтёр на борту." if passenger.vehicle == "" else "Малая машина с водителем на борту."

func request_carrier_unload(sailor_index: int, shore: Vector2i) -> void:
	_unload_carrier_slot(sailor_index, shore, "carrier_passenger")

func request_carrier_unload_foot(sailor_index: int, shore: Vector2i) -> void:
	_unload_carrier_slot(sailor_index, shore, "carrier_foot_passenger")

func _unload_carrier_slot(sailor_index: int, shore: Vector2i, slot: String) -> void:
	if finished or failed or sailor_index < 0 or sailor_index >= workers.size():
		return
	var sailor: Dictionary = workers[sailor_index]
	var passenger_index: int = sailor.get(slot, -1)
	if sailor.vehicle != "cargo_carrier" or sailor.state != "idle" or passenger_index < 0 or passenger_index >= workers.size() or not _carrier_dry_shore(shore,sailor.cell) or parked_vehicles.has(shore) or recharge_cells.has(shore) or workers.any(func(w): return w.cell == shore):
		message = "Для выгрузки подойдите к свободной разведанной сухой клетке."
		return
	var passenger: Dictionary = workers[passenger_index]
	if passenger.state != "carrier_stowed":
		return
	sailor.erase(slot)
	passenger.cell = shore
	_idle(passenger)
	_recover_at(passenger)
	mechanism_audio_event.emit("dock_unload",shore)
	carrier_transferred.emit(sailor_index,shore,sailor.cell)
	message = "Пеший шахтёр высадился." if slot == "carrier_foot_passenger" else "Малая машина с водителем выгружена на берег."

func _sync_carrier_passenger(sailor: Dictionary) -> void:
	for slot in ["carrier_passenger", "carrier_foot_passenger"]:
		if sailor.has(slot):
			var passenger: Dictionary = workers[sailor[slot]]
			passenger.cell = sailor.cell
			passenger.pos = sailor.pos

# Cheap availability for the selected miner. Route-finding is reserved for an
# actual request; the inspection cannot discover terrain or change jobs.
func food_service_state(worker_index:int)->String:
	if not food_enabled or finished or failed or worker_index<0 or worker_index>=workers.size():return "unavailable"
	var w:Dictionary=workers[worker_index]
	if w.state=="feeding":return "eating" if w.progress>0 else "walking"
	if float(w.get("nutrition",1.0))>=.98:return "full"
	if not _feed_eligible(w):return "busy"
	var has_station:=false
	for station in structures.values():
		if station.kind=="support_station":
			has_station=true
			if station.powered:return "ready"
	return "no_power" if has_station else "no_station"

func may_offer_food(worker_index: int) -> bool:
	return food_service_state(worker_index)=="ready"

func can_feed_worker(worker_index: int) -> bool:
	return may_offer_food(worker_index) and not _feeding_route(workers[worker_index]).is_empty()

func _feed_eligible(w: Dictionary) -> bool:
	return w.vehicle == "" and w.state in ["idle","digging","direct_move"] and w.cargo.is_empty() and w.cargo_units.is_empty() and w.stun <= 0.0 and float(w.get("nutrition",1.0)) < 0.98

# Original Support Station has a front power path. Compact legacy stations
# can still serve from any safe adjacent bay if there is no usable front.
func support_service_facing(station:Vector2i)->Vector2i:
	var fixed:Vector2i=structures.get(station,{}).get("support_facing",Vector2i.ZERO)
	if fixed!=Vector2i.ZERO:return fixed
	for heading in DIRECTIONS:
		var bay:Vector2i=station+heading
		if roads.get(bay,false) and (not fog_enabled or revealed.has(bay)) and _is_refinery_work_tile(bay,station):
			return heading
	return Vector2i.ZERO

func _feeding_route(w: Dictionary) -> Dictionary:
	var best := {}
	for station in structures:
		if structures[station].kind != "support_station" or not structures[station].powered or (fog_enabled and not revealed.has(station)):
			continue
		var route = _workshop_bay_route(w, station, fog_enabled,support_service_facing(station))
		if route != null and (best.is_empty() or route.size() < best.path.size()):
			best = {"station":station,"path":route}
	return best

func request_feed_worker(worker_index: int) -> void:
	if not may_offer_food(worker_index) or not _begin_feeding(workers[worker_index]):
		message = "Нужны свободный пеший шахтёр и доступная запитанная станция жизнеобеспечения."

func _begin_feeding(w: Dictionary) -> bool:
	var destination := _feeding_route(w)
	if destination.is_empty():
		return false
	w.pos = Vector2(w.cell)
	w.state = "feeding"
	w.target = destination.station
	w.path = destination.path
	w.progress = 0.0
	_dirty = true
	message = "Шахтёр идёт за едой."
	return true

# At complete exhaustion, a stationary empty-handed worker briefly rests
# without abandoning the work order. Cadence/duration are authored, not
# a measured retail value. Existing food eligibility and cargo keep priority.
const BREATHER_PERIOD_TICKS:=120
const BREATHER_TICKS:=18
func exhaustion_breather_phase(w:Dictionary,worker_index:int)->float:
	if not food_enabled or elapsed_ticks<0 or worker_index<0 or w.vehicle!="" or float(w.get("nutrition",1.))>.00001 or w.state!="digging" or not w.path.is_empty() or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.stun>0.0 or blast_cells.has(w.target):return -1.
	if cells.get(w.target,"") not in ["wall","dirt","ore","crystal","rubble"]:return -1.
	var phase:=posmod(elapsed_ticks+worker_index*37,BREATHER_PERIOD_TICKS)
	return float(phase)/float(BREATHER_TICKS-1) if phase<BREATHER_TICKS else -1.

func _tick_nutrition(w: Dictionary) -> void:
	if not food_enabled or w.vehicle != "" or w.state == "carrier_stowed":
		return
	w["nutrition"] = maxf(0.0, float(w.get("nutrition",1.0)) - STEP / food_seconds)
	if float(w.nutrition) <= 0.18 and elapsed_ticks % 30 == 0 and _feed_eligible(w) and _has_powered_building("support_station"):
		_begin_feeding(w)

func _tick_feeding(w: Dictionary) -> void:
	if not _is_refinery_work_tile(w.cell,w.target):
		var route = _workshop_bay_route(w,w.target,fog_enabled)
		if route == null:
			_idle(w)
		else:
			w.path = route
		return
	var previous:float=w.progress
	w.progress += STEP / 1.25
	if previous<=0.0:
		# Do not leave a stale "walking" cue on screen once the miner is eating,
		# or overwrite a newer field notice that is unrelated to this order.
		if message=="Шахтёр идёт за едой.":message="Шахтёр ест на станции."
		creature_audio_event.emit("miner_bite",w.cell)
	elif previous<.5 and w.progress>=.5:
		creature_audio_event.emit("miner_chew",w.cell)
	if w.progress >= 1.0:
		w["nutrition"] = 1.0
		_idle(w)
		message = "Шахтёр поел и снова работает в полную силу."

func rapid_rider_berth(worker_index: int) -> Vector2i:
	if worker_index < 0 or worker_index >= workers.size():
		return NONE
	return workers[worker_index].get("rapid_berth",NONE)

func _rapid_berth_taken(cell: Vector2i) -> bool:
	return parked_vehicles.get(cell,{}).get("kind") in WATER_RETURNABLE or workers.any(func(w): return w.get("rapid_berth",NONE) == cell)

func rapid_cargo_kind(worker_index: int) -> String:
	if worker_index < 0 or worker_index >= workers.size():
		return ""
	return workers[worker_index].get("rapid_cargo","")

func _rapid_pick_kind(w: Dictionary) -> String:
	if not piles.has(w.cell) or _paused_piles.has(w.cell):
		return ""
	var stock := _available_pile(w.cell)
	if stock.crystal > int(piles[w.cell].get("return_crystal",0)):
		return "crystal"
	return "ore" if stock.ore > 0 else ""

func can_take_rapid_cargo(worker_index: int) -> bool:
	if finished or failed or rapid_rider_berth(worker_index) == NONE:
		return false
	var w: Dictionary = workers[worker_index]
	return w.vehicle == "" and w.state == "idle" and w.cargo.is_empty() and w.cargo_units.is_empty() and cells.get(w.cell,"") in ["floor","rubble"] and (not fog_enabled or revealed.has(w.cell)) and not _rapid_pick_kind(w).is_empty()

func request_take_rapid_cargo(worker_index: int) -> bool:
	if not can_take_rapid_cargo(worker_index):
		return false
	var w: Dictionary = workers[worker_index]
	var kind := _rapid_pick_kind(w)
	var stock: Dictionary = piles[w.cell]
	stock[kind] -= 1
	if stock.ore + stock.crystal == 0:
		piles.erase(w.cell)
		priority_order.erase(w.cell)
		_paused_piles.erase(w.cell)
	w["rapid_cargo"] = kind
	w.cargo = kind
	resource_handled.emit("pickup_" + kind,w.cell)
	_idle(w)
	message = "Моряк взял один груз."
	return true

func can_deliver_rapid_cargo(worker_index: int) -> bool:
	if finished or failed or rapid_rider_berth(worker_index) == NONE or rapid_cargo_kind(worker_index).is_empty():
		return false
	var w: Dictionary = workers[worker_index]
	return w.vehicle == "" and w.state == "rapid_cargo_wait" and (not fog_enabled or revealed.has(base)) and _route(w.cell,base,false,false,false,fog_enabled) != null

func request_deliver_rapid_cargo(worker_index: int) -> bool:
	if not can_deliver_rapid_cargo(worker_index):
		message = "Сойдите на берег и разведайте сухой путь до склада."
		return false
	var w: Dictionary = workers[worker_index]
	w.erase("rapid_cargo")
	w.path = _route(w.cell,base,false,false,false,fog_enabled)
	w.state = "hauling"
	message = "Моряк несёт груз на склад."
	return true

# An oriented quay has a real passenger deck at its exact wet berth.
# Ordinary shores and carrier cargo operations retain their existing rules.
func _rapid_dry_shore(shore:Vector2i,water:Vector2i)->bool:
	var dock:Dictionary=structures.get(shore,{})
	if dock.has("dock_facing"):
		return dock.kind=="docks" and water==shore+dock.dock_facing and cells.get(shore)=="floor" and cells.get(water)=="water" and (not fog_enabled or (revealed.has(shore) and revealed.has(water)))
	return _carrier_dry_shore(shore,water)

func request_rapid_rider_exit(worker_index: int, shore: Vector2i) -> bool:
	if finished or failed or not rapid_rider_manual(worker_index):
		return false
	var w: Dictionary = workers[worker_index]
	var water: Vector2i = w.cell
	if w.state not in ["idle","rapid_cargo_wait"] or w.ferry_passenger or (not w.cargo.is_empty() and w.get("rapid_cargo","") != w.cargo) or not w.cargo_units.is_empty() or cells.get(water,"") != "water" or (water == cargo_carrier_cell and not cargo_carrier_recovered) or _rapid_berth_taken(water) or not _rapid_dry_shore(shore,water) or parked_vehicles.has(shore) or recharge_cells.has(shore) or workers.any(func(other): return not is_same(other,w) and (other.cell == shore or (other.cell == water and other.vehicle in ["rapid_rider","cargo_carrier"]))):
		message = "Причальте к свободному разведанному берегу без пассажиров."
		return false
	w["rapid_berth"] = water
	w.vehicle = ""
	w.cell = shore
	_idle(w)
	_recover_at(w)
	mechanism_audio_event.emit("dock_unload",shore)
	message = "Моряк вышел на берег. Rapid Rider остался у берега."
	return true

func can_reboard_rapid_rider(worker_index: int) -> bool:
	var water := rapid_rider_berth(worker_index)
	if finished or failed or water == NONE:
		return false
	var w: Dictionary = workers[worker_index]
	return w.vehicle == "" and w.state in ["idle","rapid_cargo_wait"] and (w.cargo.is_empty() or w.get("rapid_cargo","") == w.cargo) and w.cargo_units.is_empty() and cells.get(water,"") == "water" and _rapid_dry_shore(w.cell,water) and not workers.any(func(other): return other.cell == water and other.vehicle in ["rapid_rider","cargo_carrier"])

func request_reboard_rapid_rider(worker_index: int) -> bool:
	if not can_reboard_rapid_rider(worker_index):
		message = "Подойдите к своему катеру по разведанному берегу."
		return false
	var w: Dictionary = workers[worker_index]
	w.cell = w.rapid_berth
	w.erase("rapid_berth")
	w.vehicle = "rapid_rider"
	w["rider_manual"] = true
	_idle(w)
	mechanism_audio_event.emit("dock_load",w.cell)
	message = "Моряк вернулся на свой Rapid Rider."
	return true

func rapid_rider_manual(worker_index: int) -> bool:
	return worker_index >= 0 and worker_index < workers.size() and workers[worker_index].vehicle == "rapid_rider" and workers[worker_index].get("rider_manual",false)

func set_rapid_rider_manual(worker_index: int, enabled: bool) -> bool:
	if finished or failed or worker_index < 0 or worker_index >= workers.size():
		return false
	var w: Dictionary = workers[worker_index]
	if w.vehicle != "rapid_rider" or w.ferry_passenger or (not enabled and w.has("rapid_cargo")):
		return false
	if enabled == rapid_rider_manual(worker_index):
		return true
	if enabled:
		if w.state not in ["idle","ferry_pickup"]:
			return false
		w.ferry_target = NONE
		w["rider_manual"] = true
	else:
		if w.state not in ["idle","rider_manual_move"]:
			return false
		w.erase("rider_manual")
	_idle(w)
	message = "Rapid Rider: ручное управление." if enabled else "Rapid Rider: автоматическое спасение."
	return true

func request_rapid_rider_move(worker_index: int, cell: Vector2i) -> bool:
	if finished or failed or not rapid_rider_manual(worker_index):
		return false
	var w: Dictionary = workers[worker_index]
	if w.state not in ["idle","rider_manual_move","rapid_cargo_wait"] or w.ferry_passenger or cells.get(cell,"") != "water" or (fog_enabled and not revealed.has(cell)) or workers.any(func(other): return not is_same(other,w) and other.cell == cell):
		message = "Rapid Rider нужен свободный разведанный водный участок."
		return false
	var route = _route(w.cell,cell,false,true,false,fog_enabled)
	if route == null:
		message = "До этой клетки нет разведанного водного пути."
		return false
	w.pos = Vector2(w.cell)
	w.state = "rider_manual_move"
	w.target = cell
	w.path = route
	message = "Rapid Rider идёт в указанную клетку."
	return true

func can_follow_drive(index: int) -> bool:
	if finished or failed or index < 0 or index >= workers.size():
		return false
	var w: Dictionary = workers[index]
	return (w.vehicle in ["", "small_truck", "small_digger", "granite_grinder", "loader_dozer",
			"chrome_crusher", "small_laser_cutter", "large_laser_cutter", "hover_scout", "tunnel_scout"]
		and w.state == "idle" and w.path.is_empty() and w.stun <= 0.0
		and w.cargo.is_empty() and w.cargo_units.is_empty()
		and (cells.get(w.cell, "") in ["floor", "base", "rubble"] or (w.vehicle=="tunnel_scout" and cells.get(w.cell,"") in ["water","lava"]))
		and (not fog_enabled or revealed.has(w.cell)))

func can_follow_strafe(index:int)->bool:
	return can_follow_drive(index) and workers[index].vehicle in ["","hover_scout","granite_grinder","tunnel_scout"]

func request_follow_step(index: int, direction: Vector2i) -> bool:
	if direction.length_squared() != 1 or not can_follow_drive(index):
		return false
	var cell: Vector2i = workers[index].cell + direction
	# Stepping never clears rubble, diverts priority cargo, or moves
	# through unknown terrain. A forward wall order is separate.
	var flight:bool=workers[index].vehicle=="tunnel_scout"
	if (fog_enabled and not revealed.has(cell)) or (cells.get(cell, "") not in ["floor", "base", "rubble"] and not (flight and cells.get(cell,"") in ["water","lava"])):
		return false
	request_move(index, cell)
	return workers[index].state == "direct_move"

func request_follow_drill(index: int, direction: Vector2i) -> bool:
	if direction.length_squared() != 1 or not can_follow_drive(index) or (not allowed_modes.is_empty() and not allowed_modes.has("dig")):
		return false
	var w: Dictionary = workers[index]
	if w.vehicle not in ["", "small_digger", "granite_grinder", "chrome_crusher"]:
		return false
	if w.vehicle.is_empty() and strict_tools and not w.get("tools", []).has("drill"):
		return false
	if _erosion_cells.has(w.cell) or not Vector2(w.pos).is_equal_approx(Vector2(w.cell)):
		return false
	var target: Vector2i = w.cell + direction
	if (fog_enabled and not revealed.has(target)) or cells.get(target,"") not in ["dirt","wall","ore","crystal"]:
		return false
	if not _relay_machine_matches(target,w.vehicle) or blast_cells.has(target) or reinforced_walls.has(target) or assisted_drill_work.has(target) or staged_seam_remaining(target) > 0:
		return false
	if workers.any(func(other): return other.target == target):
		return false
	# Already at the surveyed dry face. Reserve before the next generic
	# dispatch; re-use an unclaimed queue entry rather than toggling it.
	if not queued.has(target):
		queued.append(target)
	_assign_drill(w, target, [])
	_dirty = true
	message = "Бурение стены прямо перед вами."
	return true

func request_move(worker_index: int, cell: Vector2i) -> void:
	if finished or failed or worker_index < 0 or worker_index >= workers.size():
		return
	var w: Dictionary = workers[worker_index]
	var wall: Vector2i = w.target
	var leave_drill: bool = (w.vehicle.is_empty() and w.cargo.is_empty() and w.cargo_units.is_empty()
		and w.state in ["moving","digging"] and queued.has(wall) and cells.get(wall,"") in ["dirt","wall"]
		and not blast_cells.has(wall) and not reinforced_walls.has(wall) and staged_seam_remaining(wall) == 0)
	if (not leave_drill and not w.state in ["idle", "direct_move", "rapid_cargo_wait"]) or (not w.cargo.is_empty() and not (w.has("rapid_berth") and w.get("rapid_cargo","") == w.cargo)) or w.vehicle == "rapid_rider":
		message = "Шахтёр занят или не может идти по суше."
		return
	if fog_enabled and not revealed.has(cell):
		message = "Эта клетка ещё не разведана."
		return
	if w.vehicle == "hover_scout" and cells.get(cell,"") in ["water","lava"]:
		message = "Hover Scout ездит только по суше."
		return
	var route = _route(w.cell, cell, false, w.vehicle == "cargo_carrier", false, fog_enabled, w.vehicle == "tunnel_scout",w)
	if route == null:
		message = "К клетке нет разведанного прохода."
		return
	# A fresh foot order must not teleport the miner to the last cell
	# centre. Finish the current cardinal edge (then replan) or step back
	# along it. Do not cut diagonally through a corner in the rock.
	if w.vehicle.is_empty() and (w.state == "direct_move" or leave_drill) and not w.path.is_empty() and not Vector2(w.pos).is_equal_approx(Vector2(w.cell)):
		var next: Vector2i = w.path.front()
		if cell == w.cell:
			route = [w.cell]
		elif route.is_empty() or route.front() != next:
			var continuation = _route(next,cell,false,false,false,fog_enabled,false,w) if not fog_enabled or revealed.has(next) else null
			if continuation == null:
				route.push_front(w.cell)
			else:
				continuation.push_front(next)
				route = continuation
	else:
		w.pos = Vector2(w.cell)
	w.erase("ice_escape")
	if leave_drill:
		# Saveable wall-owned work already backs co-operative drill orders.
		# Reuse it for partial soft-wall work; don't touch the other claimant.
		if work_tempo == PcTempo.STANDARD and w.progress > 0.0 and not assisted_drill_work.has(wall):
			assisted_drill_work[wall] = float(w.progress)
		w.progress = 0.0
		_dirty = true
	_sync_carrier_passenger(w)
	w.state = "direct_move"
	w.target = cell
	w.path = route
	if leave_drill:
		message = "Шахтёр уходит. Бурение осталось в очереди."
		return
	match w.vehicle:
		"tunnel_scout": message = "Tunnel Scout летит к указанной точке."
		"hover_scout": message = "Hover Scout едет к указанной точке."
		"cargo_carrier": message = "Паром идёт к указанной точке."
		"small_truck": message = "Самосвал едет к указанной точке."
		"": message = "Шахтёр идёт в указанную клетку."
		_: message = "Машина едет к указанной точке."

func request_sonic_repellent(worker_index: int, cell: Vector2i) -> bool:
	if finished or failed or worker_index < 0 or worker_index >= workers.size():
		return false
	var w: Dictionary = workers[worker_index]
	if w.vehicle != "" or w.state != "idle" or not w.cargo.is_empty() or not w.cargo_units.is_empty() or not _sonic_site_valid(cell):
		message = "Нужен свободный пеший шахтёр и разведанная свободная сухая клетка."
		return false
	if workers.any(func(other): return other.target == cell and other.state.begins_with("sonic_")):
		message = "На эту клетку устройство уже назначено."
		return false
	var pickup = _route(w.cell, base, false, false, false, fog_enabled)
	if pickup == null or _route(base, cell, false, false, false, fog_enabled) == null:
		message = "Сначала разведайте проход через склад инструментов."
		return false
	w.state = "sonic_fetch"
	w.target = cell
	w.path = pickup
	message = "Шахтёр идёт за отпугивателем на склад."
	return true

func _sonic_site_valid(cell: Vector2i) -> bool:
	return cells.get(cell, "") == "floor" and not structures.has(cell) and not roads.has(cell) and not construction_sites.has(cell) and not parked_vehicles.has(cell) and not recharge_cells.has(cell) and (not fog_enabled or (revealed.has(base) and revealed.has(cell)))

func _tick_sonic_worker(w: Dictionary) -> void:
	if not _sonic_site_valid(w.target):
		_idle(w)
		return
	var destination: Vector2i = base if w.state == "sonic_fetch" else Vector2i(w.target)
	if w.cell != destination:
		var route = _route(w.cell, destination, false, false, false, fog_enabled)
		if route != null:
			w.path = route
		return
	match w.state:
		"sonic_fetch":
			w.state = "sonic_place"
			message = "Шахтёр несёт отпугиватель к указанной клетке."
		"sonic_place":
			w.state = "sonic_arming"
			message = "Отпугиватель установлен."
		"sonic_arming":
			w.progress += STEP / 1.0
			if w.progress < 1.0:
				return
			var target: Vector2i = w.target
			_idle(w)
			for monster in monsters:
				if monster.kind == "slug" and monster.state == "roaming" and (Vector2i(monster.cell) - target).length_squared() <= 4 and (not fog_enabled or revealed.has(monster.cell)):
					monster["sonic_retreat"] = 2.0
					monster.state = "retreating"
					monster.next = NONE
					monster.pos = Vector2(monster.cell)
			sonic_repellent_activated.emit(target)
			message = "Отпугиватель сработал."

func can_upgrade_belt(index: int) -> bool:
	if finished or failed or index < 0 or index >= workers.size():
		return false
	var w: Dictionary = workers[index]
	return w.has("belt_level") and w.belt_level < 3 and w.state == "idle" and w.vehicle == "" and w.stun <= 0.0 and w.cargo.is_empty() and w.cargo_units.is_empty() and (not fog_enabled or revealed.has(base))


func request_belt_upgrade(index: int) -> bool:
	if not can_upgrade_belt(index):
		return false
	var w: Dictionary = workers[index]
	var route = _route(w.cell, base, false, false, false, fog_enabled)
	if route == null:
		message = "До склада инструментов нет прохода."
		return false
	w.state = "upgrading_belt"
	w.target = base
	w.path = route
	message = "Шахтёр идёт на склад тренироваться."
	return true


func request_tool(worker_index: int, tool: String) -> void:
	if finished or failed or worker_index < 0 or worker_index >= workers.size() or not tool in ["drill", "shovel", "hammer", "freezer", "pusher", "spanner"]:
		return
	if tool=="spanner" and not strict_repair:return
	if (tool=="freezer" and not freezer_available()) or (tool=="pusher" and not pusher_available()):
		message = "Учебный инструмент в этой миссии недоступен."
		return
	var w: Dictionary = workers[worker_index]
	if w.state != "idle" or not w.cargo.is_empty() or w.vehicle != "":
		message = "За инструментом может пойти только свободный пеший шахтёр."
		return
	if w.get("tools", []).has(tool):
		message = "У шахтёра уже есть этот инструмент."
		return
	if w.has("belt_level") and w.get("tools", []).size() >= 2 + w.belt_level:
		message = "На поясе нет места. Сначала улучшите пояс на складе."
		return
	if fog_enabled and not revealed.has(base):
		message = "Склад инструментов ещё не разведан."
		return
	var route = _route(w.cell, base, false, false, false, fog_enabled)
	if route == null:
		message = "К складу инструментов нет прохода."
		return
	w.state = "fetching_tool"
	w.target = base
	w["tool_pending"] = tool
	w.path = route
	message = "Шахтёр идёт за инструментом."

func _request_battery(cell: Vector2i, fuel: bool) -> void:
	if not battery_mode:
		return
	if fog_enabled and (not revealed.has(cell) or not revealed.has(base)):
		message = "Сначала разведайте путь к складу и месту доставки."
		return
	if fuel:
		if structures.get(cell, {}).get("kind", "") != "power_station" or not _connected.has(cell):
			message = "Выберите электростанцию, подключённую к складу."
			return
		if station_charge.has(cell):
			message = "В электростанции уже есть заряд."
			return
	elif not recharge_cells.has(cell) or not cells.get(cell, "") in ["floor", "rubble"]:
		message = "Выберите доступную зарядную жилу."
		return
	if fuel and crystals < 1:
		message = "На складе нет заряженного кристалла."
		return
	if not fuel and discharged_crystals < 1:
		message = "На складе нет разряженного кристалла."
		return
	if workers.any(func(w): return w.target == cell and w.state in ["battery_pickup", "fuel_deliver", "recharge_deliver", "recharging"]):
		message = "Шахтёр уже выполняет это задание."
		return
	if not _assign_battery_job(cell,fuel):
		message = "Нужен свободный пеший шахтёр с проходом к складу и месту доставки."

# Shared physical reservation for the explicit seam button and automatic desk.
# Unavailable automatic work must not overwrite live action messages.
func _assign_battery_job(cell:Vector2i,fuel:bool,announce:=true)->bool:
	var chosen: Dictionary = {}
	var best = null
	for w in workers:
		if w.state != "idle" or w.vehicle != "":
			continue
		var route = _route(w.cell, base, false, false, false, fog_enabled)
		if route != null and (best == null or route.size() < best.size()) and _workshop_bay_route(w,cell,fog_enabled)!=null:
			best = route
			chosen = w
	if best == null:return false
	if fuel:
		_change_stored_crystals(-1)
	else:
		discharged_crystals -= 1
	chosen.state = "battery_pickup"
	chosen.target = cell
	chosen.path = best
	if announce:message = "Шахтёр идёт за кристаллом на склад."
	_dirty=true
	return true

func _dispatch_recharge()->void:
	if not auto_recharge_available() or discharged_crystals<1 or (fog_enabled and not revealed.has(base)):return
	if not workers.any(func(w):return w.state=="idle" and w.vehicle==""):return
	# Each discovered recharge seam serves one physical carrier at a time,
	# including ordinary explicit orders. An unseen seam is never routed.
	for cell in recharge_cells:
		if discharged_crystals<1:break
		if (fog_enabled and not revealed.has(cell)) or cells.get(cell,"") not in ["floor","rubble"]:continue
		if workers.any(func(w):return w.target==cell and w.state in ["battery_pickup","recharge_deliver","recharging"]):continue
		_assign_battery_job(cell,false,false)

func _tick_battery_worker(w: Dictionary) -> void:
	var fuel: bool = structures.get(w.target, {}).get("kind", "") == "power_station"
	var at_base: bool = w.state in ["battery_pickup", "recharge_return", "spent_return"]
	var destination: Vector2i = base if at_base else Vector2i(w.target)
	var adjacent: bool = not at_base
	var ready: bool = _is_refinery_work_tile(w.cell, destination) if adjacent else w.cell == destination
	if not ready:
		var route = _workshop_bay_route(w, destination, fog_enabled) if adjacent else _route(w.cell, destination, false, false, false, fog_enabled)
		if route != null:
			w.path = route
		return
	match w.state:
		"spent_pickup":
			var count := int(spent_at_station.get(w.target, 0))
			if count <= 0:
				_idle(w)
				return
			if count == 1:
				spent_at_station.erase(w.target)
			else:
				spent_at_station[w.target] = count - 1
			w.cargo = "discharged"
			w.state = "spent_return"
			message = "Шахтёр несёт разряженный кристалл на склад."
		"spent_return":
			discharged_crystals += 1
			w.cargo = ""
			_idle(w)
			message = "Разряженный кристалл доставлен на склад."
		"battery_pickup":
			w.cargo = "crystal" if fuel else "discharged"
			w.state = "fuel_deliver" if fuel else "recharge_deliver"
		"fuel_deliver":
			if not _connected.has(w.target):
				return
			station_charge[w.target] = charge_seconds
			mechanism_audio_event.emit("fuel_insert",w.target)
			w.cargo = ""
			_idle(w)
			_update_power()
			_check_objective()
			if not finished:
				message = "Заряженный кристалл питает электростанцию."
		"recharge_deliver":
			w.state = "recharging"
			message = "Кристалл заряжается у жилы."
		"recharging":
			w.progress += STEP / recharge_seconds
			if w.progress >= 1.0:
				w.progress = 0.0
				w.cargo = "crystal"
				w.state = "recharge_return"
				mechanism_audio_event.emit("recharge_ready",w.target)
				message = "Шахтёр несёт заряженный кристалл обратно на склад."
		"recharge_return":
			_change_stored_crystals(1)
			w.cargo = ""
			_idle(w)
			message = "Перезаряженный кристалл возвращён на склад."
			_check_objective()

func _dispatch_spent_crystals() -> void:
	if not battery_mode:
		return
	for station in spent_at_station:
		if workers.any(func(w): return w.state == "spent_pickup" and w.target == station):
			continue
		var chosen: Dictionary = {}
		var best = null
		for w in workers:
			if w.state != "idle" or w.vehicle != "" or _route(w.cell, base, false, false, false, fog_enabled) == null:
				continue
			var route = _workshop_bay_route(w, station, fog_enabled)
			if route != null and (best == null or route.size() < best.size()):
				best = route
				chosen = w
		if best != null:
			chosen.target = station
			chosen.state = "spent_pickup"
			chosen.path = best

func _tick_station_charge() -> void:
	if not battery_mode:
		return
	var depleted := false
	for cell in station_charge.keys():
		if not structures.get(cell, {}).get("powered", false):
			continue
		var remaining: float = station_charge[cell] - STEP
		if remaining <= 0.0000001:
			station_charge.erase(cell)
			spent_at_station[cell] = int(spent_at_station.get(cell, 0)) + 1
			mechanism_audio_event.emit("crystal_depleted",cell)
			depleted = true
		else:
			station_charge[cell] = remaining
	if depleted:
		_update_power()
		_dirty = true
		message = "Кристалл разряжен. Шахтёр заберёт его с электростанции."

func toggle_refinery_auto(cell: Vector2i) -> bool:
	var building: Dictionary = structures.get(cell,{})
	if finished or failed or building.get("kind","") != "ore_refinery":
		return false
	building["auto_refine"] = not building.get("auto_refine",false)
	message = "Автоприём новой руды включён." if building.auto_refine else "Автоприём руды выключен."
	return building.auto_refine

func _auto_refinery_jobs(cell: Vector2i) -> Array:
	return workers.filter(func(w): return w.target == cell and w.state in ["auto_refine_deliver","auto_refine_cast"])

func refinery_auto_info(cell: Vector2i) -> Dictionary:
	var building: Dictionary = structures.get(cell,{})
	var jobs := _auto_refinery_jobs(cell)
	return {"enabled":bool(building.get("auto_refine",false)), "input":int(building.get("auto_refine_ore",0)),
		"recipe":refinery_recipe(cell), "reserved":jobs.filter(func(w): return w.state == "auto_refine_deliver").size(),
		"casting":jobs.any(func(w): return w.state == "auto_refine_cast")}

func _offer_auto_refinery(w: Dictionary) -> bool:
	if w.vehicle != "" or w.cargo != "ore" or w.cargo_units.size() > 1:
		return false
	var chosen := NONE
	var best = null
	for cell in structures:
		var building: Dictionary = structures[cell]
		if building.kind != "ore_refinery" or not building.powered or not building.get("auto_refine",false) or (fog_enabled and not revealed.has(cell)):
			continue
		if workers.any(func(other): return other.target == cell and other.state.begins_with("refinery_")):
			continue
		var info := refinery_auto_info(cell)
		if info.casting or info.input + info.reserved >= info.recipe:
			continue
		var path = _workshop_bay_route(w,cell,fog_enabled)
		if path != null and (best == null or path.size() < best.size()):
			best = path
			chosen = cell
	if best == null:
		return false
	w.target = chosen
	w.state = "auto_refine_deliver"
	w.path = best
	return true

func _auto_refinery_fallback(w: Dictionary) -> void:
	w.target = NONE
	w.pos = Vector2(w.cell)
	_send_pile_cargo_home(w)

func _tick_auto_refinery(w: Dictionary) -> void:
	var building: Dictionary = structures[w.target]
	if w.state == "auto_refine_return":
		if w.cell != base:
			var home = _route(w.cell,base,false)
			if home != null:
				w.path = home
			return
		studs += 1
		w.cargo = ""
		_idle(w)
		message = "Строительный блок доставлен на склад."
		return
	if not _is_refinery_work_tile(w.cell,w.target):
		var route = _workshop_bay_route(w,w.target,fog_enabled)
		if route != null:
			w.path = route
		elif w.state == "auto_refine_deliver":
			_auto_refinery_fallback(w)
		return
	if w.state == "auto_refine_deliver":
		building["auto_refine_ore"] = int(building.get("auto_refine_ore",0)) + 1
		w.cargo = ""
		w.cargo_units = []
		if building.auto_refine_ore == refinery_recipe(w.target):
			w.state = "auto_refine_cast"
			w.progress = 0.0
		else:
			_idle(w)
		return
	if not building.powered:
		return
	w.progress += STEP / 2.0
	if w.progress >= 1.0:
		building.erase("auto_refine_ore")
		w.progress = 0.0
		w.cargo = "stud"
		w.state = "auto_refine_return"

func _request_refinery(cell: Vector2i) -> void:
	var building: Dictionary = structures.get(cell, {})
	if building.get("kind", "") != "ore_refinery":
		message = "Выберите переработчик руды."
		return
	for w in workers:
		if w.target == cell and w.state.begins_with("refinery_"):
			if w.state == "refinery_output":
				message = "Блок уже изготовлен. Шахтёр несёт его на склад."
				return
			ore += w.refinery_cost
			w.erase("refinery_cost")
			w.erase("refinery_inputs")
			w.cargo = ""
			_idle(w)
			message = "Переработка отменена. Руда возвращена."
			return
	if not _auto_refinery_jobs(cell).is_empty():
		message = "Переработчик уже принимает или перерабатывает новую руду."
		return
	if not building.powered or _route(base, cell, false) == null:
		message = "Нужен запитанный переработчик с проходом к складу."
		return
	var chosen: Dictionary = {}
	var best = null
	for w in workers:
		if w.state != "idle" or w.vehicle != "":
			continue
		var route = _route(w.cell, base, false)
		if route != null and (best == null or route.size() < best.size()):
			best = route
			chosen = w
	if best == null or _workshop_bay_route(chosen, cell) == null:
		message = "Нужен свободный пеший шахтёр и доступное место у переработчика."
		return
	var cost := refinery_recipe(cell)
	if not _pay(cost, 0):
		return
	chosen["refinery_cost"] = cost
	chosen["refinery_inputs"] = 0
	chosen.target = cell
	chosen.state = "refinery_pickup"
	chosen.path = best
	message = "Шахтёр доставит руду в переработчик: %d." % cost

func _tick_refinery(w: Dictionary) -> void:
	var at_base: bool = w.state in ["refinery_pickup", "refinery_output"]
	var ready: bool = w.cell == base if at_base else _is_refinery_work_tile(w.cell, w.target)
	if not ready:
		var route = _route(w.cell, base, false) if at_base else _workshop_bay_route(w, w.target)
		if route != null:
			w.path = route
		return
	match w.state:
		"refinery_pickup":
			w.cargo = "ore"
			w.state = "refinery_input"
		"refinery_input":
			w.cargo = ""
			w.refinery_inputs += 1
			w.state = "refinery_processing" if w.refinery_inputs == w.refinery_cost else "refinery_pickup"
		"refinery_processing":
			if not structures[w.target].powered:
				return
			w.progress += STEP / 2.0
			if w.progress >= 1.0:
				w.progress = 0.0
				w.cargo = "stud"
				w.state = "refinery_output"
		"refinery_output":
			studs += 1
			w.cargo = ""
			w.erase("refinery_cost")
			w.erase("refinery_inputs")
			_idle(w)
			message = "Строительный блок доставлен на склад."

func _is_refinery_work_tile(cell: Vector2i, refinery: Vector2i) -> bool:
	var facing: Vector2i = structures.get(refinery,{}).get("full_power_facing",structures.get(refinery,{}).get("refinery_facing",Vector2i.ZERO))
	if facing != Vector2i.ZERO and cell != refinery+facing:
		return false
	if refinery_back_owner(cell)!=cell:
		return false
	return (cell - refinery).length_squared() == 1 and not structures.has(cell) and not construction_sites.has(cell) and cells.get(cell, "") in ["floor", "rubble"]

func _vehicle_upgrade_cost(w: Dictionary) -> int:
	match w.vehicle:
		"small_truck": return 5
		"loader_dozer": return 5 if classic_dozer_cargo() else 0
		"small_digger": return 10
		"granite_grinder", "chrome_crusher": return HEAVY_DRILL_COST
		"large_laser_cutter": return 25 if w.get("progressive_mining",false) else LARGE_CUTTER_SCANNER_COST
		_: return 0

func vehicle_upgrade_completed(w: Dictionary) -> bool:
	return w.get("cutter_scanner", false) if w.vehicle == "large_laser_cutter" and not w.get("progressive_mining",false) else w.get("vehicle_upgraded", false)

func can_upgrade_chrome_engine(w: Dictionary) -> bool:
	return work_tempo == PcTempo.HOT_STUFF_HEAVY and w.vehicle == "chrome_crusher"

func vehicle_engine_cost(w: Dictionary) -> int:
	if can_upgrade_chrome_engine(w): return 15
	if classic_digger_upgrades() and w.vehicle=="small_digger": return 10
	if classic_truck_upgrades() and w.vehicle=="small_truck":return 10
	if classic_hover_upgrades() and w.vehicle=="hover_scout":return 10
	if classic_dozer_engine() and w.vehicle=="loader_dozer":return 20
	return 0

func vehicle_scanner_cost(w:Dictionary)->int:
	if w.vehicle=="large_laser_cutter" and w.get("progressive_mining",false):return LARGE_CUTTER_SCANNER_COST
	return 5 if (classic_digger_upgrades() and w.vehicle=="small_digger") or (classic_truck_upgrades() and w.vehicle in ["small_truck","granite_grinder"]) or (classic_hover_upgrades() and w.vehicle=="hover_scout") or (classic_dozer_upgrades() and w.vehicle=="loader_dozer") else 0

func request_vehicle_scanner_upgrade(worker_index:int)->void:
	request_vehicle_upgrade(worker_index,false,true)

func request_vehicle_engine_upgrade(worker_index: int) -> void:
	request_vehicle_upgrade(worker_index, true)

func request_vehicle_upgrade(worker_index: int, engine := false, scanner := false) -> void:
	if finished or failed or (not allowed_modes.is_empty() and not allowed_modes.has("upgrade_vehicle")):
		return
	if worker_index < 0 or worker_index >= workers.size():
		return
	var w: Dictionary = workers[worker_index]
	if (engine and vehicle_engine_cost(w)==0) or (scanner and vehicle_scanner_cost(w)==0) or (engine and scanner):
		return
	var cost := vehicle_engine_cost(w) if engine else vehicle_scanner_cost(w) if scanner else _vehicle_upgrade_cost(w)
	if w.state == "upgrading_vehicle":
		if engine == bool(w.get("engine_upgrade_pending",false)) and scanner == bool(w.get("scanner_upgrade_pending",false)):
			_cancel_vehicle_upgrade(w)
		return
	var installed: bool = w.get("engine_upgraded",false) if engine else w.get("cutter_scanner" if w.vehicle=="large_laser_cutter" else "vehicle_scanner",false) if scanner else vehicle_upgrade_completed(w)
	if cost == 0 or installed or w.state != "idle":
		message = "Нужна свободная машина без этого улучшения."
		return
	var station := NONE
	var best = null
	for point in structures:
		if structures[point].kind != "upgrade_station" or not structures[point].powered:
			continue
		var route = _workshop_bay_route(w, point)
		if route != null and (best == null or route.size() < best.size()):
			best = route
			station = point
	if best == null:
		message = "Нет проезда к запитанной станции улучшений."
		return
	if not _pay(cost, 0):
		return
	w.state = "upgrading_vehicle"
	if engine:
		w["engine_upgrade_pending"] = true
	if scanner:
		w["scanner_upgrade_pending"] = true
	elif not engine and w.vehicle=="large_laser_cutter" and w.get("progressive_mining",false):
		w["dual_emitter_pending"]=true
	w.target = station
	w.path = best
	message = "Машина едет на станцию улучшений."

func _has_service_bay(station: Vector2i, excluded: Vector2i) -> bool:
	for d in DIRECTIONS:
		var bay: Vector2i = station + d
		if bay != excluded and cells.get(bay, "") in ["floor", "rubble"] and not structures.has(bay) and not construction_sites.has(bay) and refinery_back_owner(bay)==bay:
			return true
	return false

func _workshop_bay_route(w: Dictionary, station: Vector2i, seen_only := false, preferred:=Vector2i.ZERO):
	var best = null
	var facing:Vector2i = structures.get(station,{}).get("full_power_facing",structures.get(station,{}).get("workshop_facing",structures.get(station,{}).get("refinery_facing",structures.get(station,{}).get("pad_facing",-structures.get(station,{}).get("dock_facing",Vector2i.ZERO)))))
	facing=structures.get(station,{}).get("support_facing",facing)
	var directions: Array = DIRECTIONS if facing==Vector2i.ZERO else [facing]
	for d in directions:
		var bay: Vector2i = station + d
		if structures.has(bay) or construction_sites.has(bay) or refinery_back_owner(bay)!=bay or parked_vehicles.has(bay) or not cells.get(bay, "") in ["floor", "rubble"]:
			continue
		if workshop_bay_owner(bay)!=bay and workshop_bay_owner(bay)!=station:
			continue
		var occupied := false
		for other in workers:
			if is_same(other, w) or other.vehicle == "":
				continue
			if other.cell == bay or (other.state == "upgrading_vehicle" and not other.path.is_empty() and other.path.back() == bay):
				occupied = true
				break
		if occupied:
			continue
		var route = _route(w.cell, bay, false, false, false, seen_only)
		if route!=null and d==preferred:return route
		if route != null and (best == null or route.size() < best.size()):
			best = route
	return best

func _cancel_vehicle_upgrade(w: Dictionary) -> void:
	var prior_cutter_scanner:bool=w.vehicle=="large_laser_cutter" and w.get("progressive_mining",false) and not w.get("dual_emitter_pending",false)
	ore += vehicle_engine_cost(w) if w.get("engine_upgrade_pending",false) else vehicle_scanner_cost(w) if w.get("scanner_upgrade_pending",false) or prior_cutter_scanner else _vehicle_upgrade_cost(w)
	w.erase("engine_upgrade_pending")
	w.erase("scanner_upgrade_pending")
	w.erase("dual_emitter_pending")
	_idle(w)
	message = "Улучшение отменено. Руда возвращена."

func can_train_explosives(cell: Vector2i) -> bool:
	var building: Dictionary = structures.get(cell, {})
	return strict_explosives_training and not finished and not failed and building.get("kind", "") == "tool_store" and building.get("powered", false) and building.get("level", 0) >= 2

func request_explosives_training(cell: Vector2i) -> void:
	if not can_train_explosives(cell):
		message = "Для обучения нужен запитанный склад инструментов второго уровня."
		return
	_train_role(cell, "explosives")

func _train_role(cell: Vector2i, role: String) -> void:
	var building: Dictionary = structures.get(cell, {})
	var kind: String = {"driver": "support_station", "sailor": "docks", "geologist": "geological_center", "pilot": "teleport_pad", "explosives": "tool_store"}[role]
	var state := "training_" + role
	for w in workers:
		if w.state == state and w.target == cell:
			_idle(w)
			message = "Обучение отменено."
			return
	if building.get("kind", "") != kind or not building.get("powered", false):
		message = "Выберите запитанное здание для обучения."
		return
	var chosen: Dictionary = {}
	var best = null
	for w in workers:
		if w.state != "idle" or w.vehicle != "" or w.get("explosives_expert" if role == "explosives" else role, false):
			continue
		var route = _workshop_bay_route(w, cell)
		if route != null and (best == null or route.size() < best.size()):
			best = route
			chosen = w
	if best == null:
		message = "Нужен свободный пеший шахтёр с проходом к месту обучения."
		return
	chosen.state = state
	chosen.target = cell
	chosen.path = best
	message = "Шахтёр идёт на обучение."

func _train_engineer(cell: Vector2i) -> void:
	var station: Dictionary = structures.get(cell, {})
	if station.get("kind", "") != "upgrade_station" or not station.get("powered", false):
		message = "Выберите запитанную станцию улучшений."
		return
	var chosen: Dictionary = {}
	var best = null
	for w in workers:
		if w.state == "training_engineer" and w.target == cell:
			_idle(w)
			message = "Обучение отменено."
			return
		if w.state != "idle" or w.vehicle != "" or w.get("engineer", false):
			continue
		var route = _route(w.cell, cell, false)
		if route != null and (best == null or route.size() < best.size()):
			best = route
			chosen = w
	if best == null:
		message = "Нужен свободный пеший шахтёр без навыка инженера."
		return
	chosen.state = "training_engineer"
	chosen.target = cell
	chosen.path = best
	message = "Шахтёр идёт на обучение инженера."

func pending_repairs() -> Array:
	return resource_priority.get("pending_repairs",[])

func _erase_pending_repair(cell: Vector2i) -> void:
	var orders:=pending_repairs()
	orders.erase(cell)
	if orders.is_empty():resource_priority.erase("pending_repairs")

func _repair_valid(cell: Vector2i) -> bool:
	return structures.has(cell) and int(structures[cell].get("integrity",100))<100 and (not fog_enabled or revealed.has(cell))

# Repair needs the physical spanner AND the learned profession.
# Explain blocked capacity only for the opted-in real-equipment fields.
func _repair_tool_slots_full()->bool:
	if not strict_repair or not resource_priority.get("field_belt",false):return false
	var candidates:Array=[]
	var engineers:Array=[]
	for w in workers:
		if w.vehicle!="" or w.state in ["evacuated","carrier_stowed"] or w.has("rapid_berth"):continue
		candidates.append(w)
		if w.get("engineer",false):engineers.append(w)
	if not engineers.is_empty():candidates=engineers
	for w in candidates:
		if w.get("tools",[]).has("spanner") or not w.has("belt_level") or w.get("tools",[]).size()<2+int(w.belt_level):return false
	return not candidates.is_empty()

func request_repair(cell: Vector2i) -> void:
	if finished or failed or (not allowed_modes.is_empty() and not allowed_modes.has("repair")):return
	if cell in pending_repairs():
		_erase_pending_repair(cell)
		message="Ремонт отменён."
		_dirty=true
		return
	if not _repair_valid(cell):
		message="Здесь нет здания, которому нужен ремонт."
		return
	for w in workers:
		if w.state=="repairing" and w.target==cell:
			_idle(w)
			message="Ремонт отменён."
			return
	var orders:=pending_repairs()
	orders.append(cell)
	resource_priority["pending_repairs"]=orders
	if not service_jobs_enabled():_dispatch_repairs()
	if cell in pending_repairs():
		if service_jobs_enabled() and not job_enabled("repair"):message="Ремонт в очереди: на паузе в приоритетах."
		elif _repair_tool_slots_full():message="Пояс заполнен: улучшите пояс инженера, чтобы забрать ключ."
		else:message="Ремонт в очереди: ожидает инженера или обучения." if strict_repair else "Ремонт в очереди: ожидает свободного шахтёра."
	else:message="Шахтёр идёт ремонтировать здание."
	_dirty=true

func _dispatch_repairs() -> void:
	if pending_repairs().is_empty():return
	for cell:Vector2i in pending_repairs().duplicate():
		if not _repair_valid(cell):
			_erase_pending_repair(cell)
			continue
		var chosen:Dictionary={}
		var best=null
		for w in workers:
			if w.state!="idle" or _guard_on_duty(w) or w.vehicle!="" or (strict_repair and (not w.get("engineer",false) or not w.get("tools",[]).has("spanner"))):continue
			var route=_route(w.cell,cell,true)
			if route!=null and (best==null or route.size()<best.size()):
				best=route
				chosen=w
		if best==null:continue
		chosen.state="repairing"
		chosen.target=cell
		chosen.path=best
		_erase_pending_repair(cell)
	# A qualified engineer still needs to walk to the Tool Store and finish
	# the normal tool-collection action before a *new* strict repair begins.
	if strict_repair and automatic_field_tools():
		# Each distinct reachable repair can call one already-qualified
		# engineer to the Tool Store. Do not serialize unrelated repairs,
		# train additional specialists, or fetch for an unreachable order.
		var spanner_demand:=0
		for cell:Vector2i in pending_repairs():
			if _request_field_tool("spanner",cell,spanner_demand):spanner_demand+=1
	elif strict_repair and not pending_repairs().is_empty() and not workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="spanner"):
		for i in workers.size():
			var w:Dictionary=workers[i]
			if w.state!="idle" or _guard_on_duty(w) or w.vehicle!="" or not w.get("engineer",false) or w.get("tools",[]).has("spanner"):continue
			if w.has("belt_level") and w.get("tools",[]).size()>=2+int(w.belt_level):continue
			request_tool(i,"spanner")
			if w.state=="fetching_tool":break
	# The original maintenance command starts training when none is already
	# qualified. Never invent an engineer or train many for one pending job.
	if strict_repair and not pending_repairs().is_empty() and not workers.any(func(w):return w.state!="evacuated" and (w.get("engineer",false) or w.state=="training_engineer")):
		var chosen:Dictionary={}
		var training_cell:=NONE
		var best=null
		for station in structures:
			if structures[station].kind!="upgrade_station" or not structures[station].powered or (fog_enabled and not revealed.has(station)):continue
			for w in workers:
				if w.state!="idle" or _guard_on_duty(w) or w.vehicle!="":continue
				# Do not train a fresh worker who has nowhere to put the
				# needed spanner if another suitable learner is available.
				if w.has("belt_level") and not w.get("tools",[]).has("spanner") and w.get("tools",[]).size()>=2+int(w.belt_level):continue
				var route=_route(w.cell,station,false)
				if route!=null and (best==null or route.size()<best.size()):
					best=route
					chosen=w
					training_cell=station
		if best!=null:
			chosen.state="training_engineer"
			chosen.target=training_cell
			chosen.path=best

func pending_wall_braces() -> Array:
	return resource_priority.get("pending_braces",[])

func _erase_pending_brace(cell: Vector2i) -> void:
	var orders:=pending_wall_braces()
	orders.erase(cell)
	if orders.is_empty():resource_priority.erase("pending_braces")

func _brace_valid(cell: Vector2i) -> bool:
	return cells.get(cell,"") in ["dirt","wall","hard_rock","crystal","ore"] and (not fog_enabled or revealed.has(cell)) and not reinforced_walls.has(cell) and not queued.has(cell)

func _reinforce_wall(cell: Vector2i) -> void:
	if cell in pending_wall_braces():
		_erase_pending_brace(cell)
		message="Укрепление отменено."
		_dirty=true
		return
	for w in workers:
		if w.target == cell and w.state == "reinforcing":
			_idle(w)
			message = "Укрепление отменено."
			return
	if not _brace_valid(cell):
		message = "Выберите доступную неукреплённую стену без задания на бурение."
		return
	# Preserve previously issued tasks and their FIFO order. As with queued
	# drilling, no busy worker is diverted merely because a new mark appears.
	var orders:=pending_wall_braces()
	orders.append(cell)
	resource_priority["pending_braces"]=orders
	if not service_jobs_enabled():_dispatch_braces()
	if cell in pending_wall_braces():
		if service_jobs_enabled() and not job_enabled("brace"):message="Укрепление в очереди: на паузе в приоритетах."
		elif automatic_field_tools() and workers.any(func(w):return w.state=="fetching_tool" and w.get("tool_pending")=="hammer"):message="Укрепление в очереди: шахтёр идёт за молотом."
		elif _all_field_belts_full("hammer",cell):message="Пояса заполнены: улучшите пояс, чтобы забрать молот."
		else:message="Укрепление в очереди: нужен свободный шахтёр с молотом и проходом."
	else:message="Шахтёр идёт укреплять стену."
	_dirty=true

func _dispatch_braces() -> void:
	if pending_wall_braces().is_empty():return
	var hammer_demand:=0
	for cell:Vector2i in pending_wall_braces().duplicate():
		if not _brace_valid(cell):
			_erase_pending_brace(cell)
			continue
		var chosen: Dictionary = {}
		var best = null
		for w in workers:
			if w.state!="idle" or _guard_on_duty(w) or w.vehicle!="" or (strict_tools and not w.get("tools",[]).has("hammer")):continue
			var route = _route(w.cell,cell,true)
			if route!=null and (best==null or route.size()<best.size()):
				best=route
				chosen=w
		if best==null:
			if _request_field_tool("hammer",cell,hammer_demand):hammer_demand+=1
			continue
		chosen.state="reinforcing"
		chosen.target=cell
		chosen.path=best
		_erase_pending_brace(cell)

func _tick(w: Dictionary, worker_index:int) -> void:
	if w.state == "evacuated":
		return
	_tick_nutrition(w)
	if w.state == "feeding" and not structures.get(w.target, {}).get("powered", false):
		_idle(w)
		return
	if w.stun > 0.0:
		w.stun = maxf(0.0, w.stun - STEP)
		return
	if exhaustion_breather_phase(w,worker_index)>=0.:
		return
	var loading := truck_loading_remaining(w)
	if loading>0.0:
		# Keep both the committed load and the planned next route. Never
		# accept a second piece or move to the next tile during this action.
		w.progress=float(maxi(0,roundi(loading*TRUCK_COLLECT_TICKS)-1))/TRUCK_COLLECT_TICKS
		return
	if w.state in ["idle", "carrier_stowed", "rapid_cargo_wait"]:
		return
	if w.state == "cargo_waiting":
		return
	if w.state == "auto_refine_deliver":
		var refinery: Dictionary = structures.get(w.target,{})
		if not refinery.get("powered",false) or not refinery.get("auto_refine",false):
			_auto_refinery_fallback(w)
			return
	if w.state == "rider_manual_move" and (_rapid_berth_taken(w.target) or workers.any(func(other): return not is_same(other,w) and other.cell == w.target)):
		_idle(w)
		return
	if not w.path.is_empty():
		var next: Vector2i = w.path.front()
		if w.vehicle in ["rapid_rider","cargo_carrier"] and _rapid_berth_taken(next):
			w.pos = Vector2(w.cell)
			if w.state in ["rider_manual_move","direct_move"]:
				_idle(w)
			elif w.state == "ferry_pickup":
				var route = _route(w.cell,w.ferry_target,true,true)
				if route == null:
					w.ferry_target = NONE
					_idle(w)
				else:
					w.path = route
			elif w.state == "ferry_return":
				var route = _route(w.cell,w.ferry_home,false,true)
				if route != null:
					w.path = route
			return
		var speed := VEHICLE_SPEED if w.vehicle == "small_digger" else SPEED
		if w.vehicle == "granite_grinder":
			speed = GRINDER_SPEED
		elif w.vehicle == "small_truck":
			speed = TRUCK_SPEED
		elif w.vehicle == "hover_scout":
			speed = SCOUT_SPEED
		elif w.vehicle == "tunnel_scout":
			speed = TUNNEL_SCOUT_SPEED
		elif w.vehicle == "loader_dozer":
			speed = 3.1
		elif w.vehicle == "cargo_carrier":
			speed = 2.4
		elif w.vehicle == "chrome_crusher":
			speed = 1.65
		elif w.vehicle == "small_laser_cutter":
			speed = 3.2
		elif w.vehicle == "large_laser_cutter":
			speed = 2.3
		var calibrated_vehicle := PcTempo.vehicle_sim_tiles_per_second(work_tempo,w.vehicle)
		if calibrated_vehicle > 0.0:
			speed = calibrated_vehicle
		if classic_digger_upgrades() and w.vehicle=="small_digger":
			# Preserve the tested configured 2 world units per 25 Hz tick
			# (40 units per tile) rather than the old overspeed authored gate.
			speed = PcTempo.vehicle_sim_tiles_per_second(PcTempo.STANDARD,"small_digger")
		if classic_truck_upgrades() and w.vehicle=="small_truck":
			speed=PcTempo.vehicle_sim_tiles_per_second(PcTempo.STANDARD,"small_truck")
		if classic_hover_upgrades() and w.vehicle=="hover_scout":
			speed=3.0*PcTempo.TICKS_PER_SECOND/PcTempo.WORLD_UNITS_PER_TILE/PcTempo.CLOCK_RATE
		if classic_dozer_engine() and w.vehicle=="loader_dozer":
			speed=.5/PcTempo.CLOCK_RATE
		if w.vehicle=="tunnel_scout" and vehicle_lesson().get("flight_pace",false):
			speed=2.5*PcTempo.TICKS_PER_SECOND/PcTempo.WORLD_UNITS_PER_TILE/PcTempo.CLOCK_RATE
		if vehicle_engine_cost(w)>0 and w.get("engine_upgraded",false):
			speed *= 1.6 if w.vehicle=="loader_dozer" else (5.0/3.0) if w.vehicle=="hover_scout" else 1.5 if w.vehicle=="small_truck" else 2.0
		if w.vehicle.is_empty():
			speed = _foot_speed(_foot_terrain(next),not w.cargo.is_empty())
		elif cells[next] == "rubble" and w.vehicle != "tunnel_scout":
			speed *= 0.45 / (1.0 + 0.2 * (int(rubble_depth.get(next, 1)) - 1))
		if w.get("ice_escape",false) and w.state=="direct_move" and w.vehicle=="":speed*=2.2
		if w.has("mounted_yaw_deg") and not w.pos.is_equal_approx(Vector2(next)):w.erase("mounted_yaw_deg")
		var before:Vector2=w.pos
		w.pos = w.pos.move_toward(Vector2(next), speed * STEP)
		if before.distance_squared_to(w.pos)>.00000001:
			# Only actual simulation route motion. Teleports, carrier
			# relocation and art-only deck offsets never create a contact.
			if w.vehicle!="":
				vehicle_route_motion.emit(worker_index,w.vehicle)
				vehicle_route_segment.emit(worker_index,w.vehicle,before,w.pos)
			else:pedestrian_route_motion.emit(worker_index,before,w.pos)
		if w.pos == Vector2(next):
			w.cell = w.path.pop_front()
			if not vehicle_lesson().is_empty() and w.vehicle=="tunnel_scout" and w.get("pilot",false) and cells.get(w.cell,"")=="lava":
				_mark_vehicle_lesson("lava")
			_recover_at(w)
			if w.vehicle == "" and (classic_spider_slip() or not w.spider_seen) and spiders.has(w.cell):
				var slipped_cell:Vector2i=w.cell
				var index:int=workers.find_custom(func(candidate):return is_same(candidate,w))
				w.spider_seen = true
				var dropped:=false
				if classic_spider_slip():
					spiders.erase(slipped_cell)
					if index>=0:dropped=_drop_miner_cargo(index,false)
					spider_slipped.emit(index,slipped_cell)
				w.stun = SPIDER_STUN_SECONDS
				creature_audio_event.emit("spider_slip",slipped_cell)
				message = "Шахтёр поскользнулся на пауке и выронил добычу." if dropped else "Шахтёр поскользнулся на пауке. Он скоро продолжит работу."
		_sync_carrier_passenger(w)
		return
	if w.state in ["launching", "ferry_pickup", "ferry_return"]:
		_tick_ferry(w)
		return
	if w.state == "collecting":
		_pickup_pile(w)
		return
	if w.state in ["supply_pickup", "supply_deliver"]:
		_tick_construction(w)
		return
	if w.state == "recovery_return":
		if w.cell == base:
			recovered_vehicle = true
			_idle(w)
			message = "Найденный Small Digger доставлен к штабу."
			_check_objective()
		else:
			var route = _route(w.cell, base, false)
			if route != null:
				w.path = route
		return
	if w.state == "recovering":
		_recover_at(w)
		if w.state == "recovering":
			_idle(w)
		return
	if w.state == "boarding":
		var pad:Dictionary=structures.get(w.boarding_cell,{})
		var classic_heavy:bool=classic_grinder_delivery() and w.boarding_vehicle in ["granite_grinder","chrome_crusher","large_laser_cutter"]
		var unavailable:bool=classic_heavy and (pad.get("kind")!="super_teleport" or not _classic_heavy_dependencies() or (w.boarding_vehicle!="granite_grinder" and pad.get("level",0)<2))
		if not pad.get("powered",false) or unavailable:
			_cancel_boarding(w)
			return
		if RETURNABLE.has(w.boarding_vehicle) and w.boarding_cost.y > 0:
			w["vehicle_paid_crystals"] = w.boarding_cost.y
		w.boarding_cost = Vector2i.ZERO
		w.boarding_cell = NONE
		w.vehicle = w.boarding_vehicle
		w.boarding_vehicle = ""
		_idle(w)
		var name: String = {"small_digger": "Small Digger", "granite_grinder": "Granite Grinder",
			"small_truck": "Small Transport Truck", "hover_scout": "Hover Scout", "tunnel_scout": "Tunnel Scout", "loader_dozer": "Loader Dozer", "chrome_crusher": "Chrome Crusher", "small_laser_cutter": "Small Mobile Laser Cutter", "large_laser_cutter": "Large Mobile Laser Cutter"}[w.vehicle]
		message = "%s готов к работе." % name
		vehicle_teleported.emit("teleport_vehicle",w.cell)
		land_vehicle_arrived.emit(workers.find_custom(func(candidate):return is_same(candidate,w)),w.cell)
		_check_objective()
		return
	if w.state == "hauling":
		var units: Array = w.cargo_units if not w.cargo_units.is_empty() else [w.cargo]
		var refunds := int(w.get("refund_crystals",0))
		var foot_receipt := false
		var handled_kinds: Dictionary = {}
		for kind in units:
			if kind in ["ore","crystal"]: handled_kinds[kind]=true
			if kind == "crystal":
				_change_stored_crystals(1)
				if refunds > 0:
					refunds -= 1
					message = "Возвратный кристалл доставлен на склад."
				else:
					delivered_crystals += 1
					foot_receipt = w.vehicle.is_empty() and w.cell == base
					message = "Кристалл доставлен на базу."
					if delivered_crystals == 1:
						_trigger_landslide()
			else:
				ore += 1
				if units.size() == 1:
					message = "Руда доставлена на базу."
		if w.vehicle == "small_truck":
			truck_delivered += units.size() - int(w.get("refund_crystals",0))
			if not handled_kinds.is_empty():
				mechanism_audio_event.emit("truck_dump",w.cell)
				truck_unloaded.emit(workers.find_custom(func(candidate): return is_same(candidate,w)),units,elapsed_active_seconds())
		if units.size() > 1:
			message = ("Бульдозер доставил ресурсов: %d." if w.vehicle=="loader_dozer" else "Грузовик доставил ресурсов: %d.") % units.size()
		if w.vehicle=="loader_dozer" and not handled_kinds.is_empty():
			mechanism_audio_event.emit("truck_dump",w.cell)
		w.erase("refund_crystals")
		w.cargo_units = []
		w.cargo = ""
		_idle(w)
		if foot_receipt: depot_crystal_delivered.emit(base)
		for kind in handled_kinds:
			# One committed handling cue. A miner lowering a crystal onto the
			# Tool Store differs from dropping it in dirt or tipping a truck.
			var seat: bool = kind == "crystal" and w.vehicle.is_empty() and w.cell == base
			resource_handled.emit("store_crystal_seat" if seat else "deposit_" + kind,base)
		_check_objective()
		return
	if w.state.begins_with("sonic_"):
		_tick_sonic_worker(w)
		return
	if w.state == "feeding":
		_tick_feeding(w)
		return
	if w.state == "dozer_clearing":
		if cells.get(w.target, "") != "rubble":
			_idle(w)
			return
		w.progress += STEP / 0.3
		if w.progress >= 1.0:
			w.progress = 0.0
			var target: Vector2i = w.target
			var depth := int(rubble_depth.get(target, 1))
			if depth > 1:
				rubble_depth[target] = depth - 1
			else:
				rubble_depth.erase(target)
				cells[target] = "floor"
				_idle(w)
				message = "Loader Dozer расчистил завал."
				_recruit_reachable()
				_check_objective()
			mechanism_audio_event.emit("dozer_settle",target)
		return
	if w.state == "boarding_parked":
		var rig: Dictionary = parked_vehicles.get(w.target, {})
		if rig.get("kind") in WATER_RETURNABLE:
			var dock:Vector2i=rig.dock_origin
			if not _rider_board_powered(rig):
				rig["driver_requested"]=true
				_idle(w)
				return
			if w.get("sailor",false) and w.cell==dock:
				var water:Vector2i=w.target
				parked_vehicles.erase(water)
				w.vehicle=rig.kind
				w["water_paid_crystals"]=rig.water_paid_crystals
				w.ferry_home=water
				w.ferry_dock=dock
				w.ferry_target=NONE
				w.cell=water
				if rig.kind=="rapid_rider":w["rider_manual"]=true
				_idle(w)
				mechanism_audio_event.emit("dock_load",water)
				message="Моряк поднялся на %s."%("Cargo Carrier" if rig.kind=="cargo_carrier" else "Rapid Rider")
				_check_objective()
				return
		if not rig.is_empty() and w.cell == w.target:
			parked_vehicles.erase(w.target)
			w.vehicle = rig.kind
			if rig.get("independent_driver",false):w["independent_driver"]=true
			if rig.get("progressive_mining",false):w["progressive_mining"]=true
			if rig.has("yaw_deg"):w["mounted_yaw_deg"]=rig.yaw_deg
			var learned:bool=classic_drill_relay() and rig.kind=="small_digger" and not w.get("driver",false)
			if learned:
				# This lesson supplies the first driver qualification on boarding.
				w["driver"]=true
			if rig.has("vehicle_paid_crystals"):
				w["vehicle_paid_crystals"] = rig.vehicle_paid_crystals
			if rig.upgraded:
				w["vehicle_upgraded"] = true
			if rig.get("engine_upgraded",false):
				w["engine_upgraded"]=true
			if rig.get("vehicle_scanner",false):
				w["vehicle_scanner"]=true
			if rig.has("crusher_pulses"):w["crusher_pulses"]=rig.crusher_pulses
			if rig.get("cutter_scanner",false):w["cutter_scanner"]=true
			message = "Шахтёр освоил управление Small Digger." if learned else "Шахтёр сел в машину."
		_idle(w)
		_check_objective()
		return
	if w.state == "rider_manual_move":
		if not vehicle_lesson().is_empty() and w.vehicle=="rapid_rider" and w.get("sailor",false) and w.cell==LESSON_WATER_TARGET:
			_mark_vehicle_lesson("water")
		_idle(w)
		if not vehicle_lesson().is_empty():_check_objective()
		return
	if w.state == "direct_move":
		if w.vehicle.is_empty() and w.cell == move_goal_cell:
			move_goal_reached = true
			_check_objective()
		if w.vehicle == "hover_scout":
			message = "Hover Scout на месте."
		elif w.vehicle == "tunnel_scout":
			message = "Tunnel Scout достиг точки."
			if w.get("pilot",false) and w.cell==LESSON_FLIGHT_TARGET and vehicle_lesson().get("lava",false):
				_mark_vehicle_lesson("flight")
		_idle(w)
		if not vehicle_lesson().is_empty():_check_objective()
		return
	if w.state == "upgrading_belt":
		# Authored short exercise; no claimed retail duration.
		w.progress += STEP / (3.0 + float(w.belt_level) * 2.0)
		if w.progress >= 1.0:
			w.belt_level += 1
			_idle(w)
			if bool(resource_priority.get("field_belt",false)):belt_course_completed.emit(worker_index,int(w.belt_level))
			message = "На поясе появилось свободное место."
			unit_upgrade_completed.emit(w.cell,"Шахтёр %d: пояс улучшен до уровня %d."%[worker_index+1,w.belt_level])
		return
	if w.state == "fetching_tool":
		w.progress += STEP / 0.4
		if w.progress >= 1.0:
			if not w.has("tools"):
				w["tools"] = []
			w.tools.append(w.tool_pending)
			w.erase("tool_pending")
			_idle(w)
			message = "Шахтёр получил инструмент."
			_check_objective()
		return
	if w.state in ["battery_pickup", "fuel_deliver", "recharge_deliver", "recharging", "recharge_return", "spent_pickup", "spent_return"]:
		_tick_battery_worker(w)
		return
	if w.state.begins_with("auto_refine_"):
		_tick_auto_refinery(w)
		return
	if w.state.begins_with("refinery_"):
		_tick_refinery(w)
		return
	if w.state == "upgrading_vehicle":
		if not structures[w.target].powered:
			return
		w.progress += STEP / VEHICLE_UPGRADE_TIME * (2.0 if structures[w.target].level>=2 else 1.0)
		if w.progress >= 1.0:
			var engine: bool = w.get("engine_upgrade_pending",false)
			var mobile_scanner:bool=w.get("scanner_upgrade_pending",false)
			var cutter_scanner:bool=w.vehicle=="large_laser_cutter" and (mobile_scanner or not w.get("dual_emitter_pending",false))
			var second_emitter:bool=w.vehicle=="large_laser_cutter" and not cutter_scanner
			w["engine_upgraded" if engine else "cutter_scanner" if cutter_scanner else "vehicle_scanner" if mobile_scanner else "vehicle_upgraded"] = true
			w.erase("engine_upgrade_pending")
			w.erase("scanner_upgrade_pending")
			w.erase("dual_emitter_pending")
			var station:Vector2i=w.target
			mechanism_audio_event.emit("workshop_lock",station)
			_idle(w)
			# Clear the shared service lane once the new part is installed.
			# If all exits are occupied the player can still drive out manually.
			if structures[station].has("workshop_facing"):
				for d in DIRECTIONS:
					var exit:Vector2i=w.cell+d
					if cells.get(exit)!="floor" or (fog_enabled and not revealed.has(exit)) or structures.has(exit) or construction_sites.has(exit) or workshop_bay_owner(exit)!=exit or _is_pad_approach(exit) or _is_dock_approach(exit) or geology_apron_owner(exit)!=exit or refinery_back_owner(exit)!=exit or parked_vehicles.has(exit) or _erosion_cells.has(exit) or workers.any(func(other):return not is_same(other,w) and other.cell==exit): continue
					w.target=exit
					w.path=[exit]
					w.state="direct_move"
					break
			message = ("Двигатель установлен: скорость движения +50%." if w.vehicle=="small_truck" else "Двигатель установлен: скорость движения удвоена.") if engine else "Сканер установлен: контакты в радиусе 5 клеток." if cutter_scanner else ("Сканер установлен: контакты в радиусе 5 клеток." if w.vehicle=="granite_grinder" else "Сканер установлен: контакты в радиусе 4 клеток.") if mobile_scanner else "Второй излучатель установлен: обработка ×2 без дополнительного расхода." if second_emitter else "Второй бур установлен." if w.vehicle in HEAVY_DRILL_KINDS else "Машина улучшена."
			unit_upgrade_completed.emit(w.cell,message)
		return
	if w.state in ["training_driver", "training_sailor", "training_geologist", "training_pilot", "training_explosives"]:
		if not _is_refinery_work_tile(w.cell, w.target):
			var route = _workshop_bay_route(w, w.target)
			if route != null:
				w.path = route
			return
		if not structures[w.target].powered:
			return
		w.progress += STEP / 2.0
		if w.progress >= 1.0:
			var role: String = w.state.trim_prefix("training_")
			var skill:String="explosives_expert" if role=="explosives" else role
			w[skill] = true
			course_completed.emit(workers.find_custom(func(other):return is_same(other,w)),skill)
			_idle(w)
			message = {"driver": "Шахтёр получил навык водителя.", "sailor": "Шахтёр получил навык моряка.", "geologist": "Шахтёр получил навык геолога.", "pilot": "Шахтёр получил навык пилота.", "explosives": "Шахтёр получил сертификат специалиста."}[role]
		return
	if w.state == "training_engineer":
		if not structures[w.target].powered:
			return
		w.progress += STEP / 2.0
		if w.progress >= 1.0:
			w["engineer"] = true
			course_completed.emit(workers.find_custom(func(other):return is_same(other,w)),"engineer")
			_idle(w)
			message = "Шахтёр получил навык инженера."
		return
	if w.state == "repairing":
		w.progress += STEP / 1.5
		if w.progress >= 1.0:
			structures[w.target].erase("integrity")
			_idle(w)
			_update_power()
			message = "Здание отремонтировано."
			_check_objective()
		return
	if w.state == "reinforcing":
		w.progress += STEP / 1.0
		if w.progress >= 1.0:
			reinforced_walls[w.target] = true
			_idle(w)
			message = "Стена укреплена."
		return
	if blast_cells.has(w.target):
		_tick_blast(w)
		return
	var target: Vector2i = w.target
	if w.state == "moving" and assisted_drill_work.has(target) and workers.any(func(other):
		return not is_same(other,w) and other.target == target and other.state == "digging" and other.path.is_empty() and other.stun <= 0.0):
		message = "Два шахтёра бурят одну стену."
	w.state = "digging"
	w.erase("mounted_yaw_deg")
	var contribution := STEP / _dig_duration(w)
	w.progress += contribution
	if assisted_drill_work.has(target):
		assisted_drill_work[target] += contribution
		if assisted_drill_work[target] + float(mobile_mining_work.get(target,0.0)) < 1.0:
			return
		assisted_drill_work.erase(target)
		for other in workers:
			if not is_same(other,w) and other.target == target:
				_idle(other)
	elif w.progress + float(mobile_mining_work.get(target,0.0)) < 1.0:
		return
	var tile: String = cells[target]
	if staged_seam_remaining(target) > 0:
		# Each accepted yield has its own located material cue; do not also restart
		# the generic excavation impact on the same voice in this tick.
		_yield_staged_seam(w,target)
		return
	excavation_sound.emit("shovel_release" if tile == "rubble" else ("dig" if w.vehicle.is_empty() else "drill"),target)
	if tile == "rubble" and int(rubble_depth.get(target, 1)) > 1:
		rubble_depth[target] -= 1
		w.progress = 0.0
		message = "Слой щебня убран. Шахтёр расчищает остальное."
		return
	rubble_depth.erase(target)
	_erase_pending_brace(target)
	reinforced_walls.erase(target)
	if require_landslide_clear and target == _landslide_source and collapse_sources.has(target):
		# Removing the authored unstable source also secures the passage.
		_landslide_fired = true
	collapse_sources.erase(target)
	mobile_mining_work.erase(target)
	cells[target] = "floor"
	if tile != "rubble" and _leaves_rubble(target):
		_add_rubble(target)
	queued.erase(target)
	_idle(w)
	if tile in ["dirt","wall", "hard_rock", "rubble"]:
		message = "Проход открыт."
	elif collect_piles:
		piles[target] = {"ore": int(tile == "ore"), "crystal": int(tile == "crystal")}
		if tile == "crystal":
			crystal_excavated.emit(target)
		message = _loose_mineral_message(tile)
	else:
		w.cargo = tile
		w.state = "hauling"
		if tile == "ore" and _offer_auto_refinery(w):
			_recruit_reachable()
			_check_objective()
			return
		var home = _route(w.cell, base, false)
		if home == null:
			w.state = "cargo_waiting"
		else:
			w.path = home
	_recruit_reachable()
	_check_objective()

func _tick_blast(w: Dictionary) -> void:
	if w.state != "blasting":
		w.state = "blasting"
		message = "Шахтёр активировал игровой заряд."
	w.progress += STEP / 0.8
	if w.progress < 1.0:
		return
	var target: Vector2i = w.target
	excavation_sound.emit("excavation_charge_release",target)
	_erase_pending_brace(target)
	reinforced_walls.erase(target)
	if require_landslide_clear and target == _landslide_source and collapse_sources.has(target):
		# Removing the authored unstable source also secures the passage.
		_landslide_fired = true
	collapse_sources.erase(target)
	mobile_mining_work.erase(target)
	cells[target] = "rubble"
	queued.erase(target)
	blast_cells.erase(target)
	blast_count += 1
	_idle(w)
	message = "Стена разрушена. Проход через завал открыт."
	_recruit_reachable()
	_check_objective()

func _trigger_landslide() -> void:
	if _landslide_fired:
		return
	if (not require_landslide_clear or collapse_sources.has(_landslide_source)) and _landslide_source != NONE and (reinforced_walls.has(_landslide_source) or cells.get(_landslide_source, "") in ["floor", "rubble"]):
		message = "Укреплённая стена предотвратила обвал."
		return
	# Leave existing buildings and tracks intact if the designated floor was built on.
	if cells.get(_landslide_cell, "") == "floor" and not structures.has(_landslide_cell) and not roads.has(_landslide_cell) and not construction_sites.has(_landslide_cell):
		cells[_landslide_cell] = "rubble"
		_landslide_fired = true
		if collapse_sources.has(_landslide_source) and (not fog_enabled or revealed.has(_landslide_cell)):
			visible_landslide_impact.emit(_landslide_cell)
		excavation_sound.emit("cave_in",_landslide_cell)
		message = "Обвал! Завал замедляет шахтёров. Отметьте его для расчистки."
		_dirty = true

func _add_rubble(cell: Vector2i) -> void:
	mobile_mining_work.erase(cell)
	var depth := int(rubble_depth.get(cell, 1 if cells[cell] == "rubble" else 0))
	cells[cell] = "rubble"
	rubble_depth[cell] = mini(3, depth + 1)

func _tick_collapses() -> void:
	for source in collapse_sources:
		var hazard: Dictionary = collapse_sources[source]
		if hazard.bursts <= 0 or reinforced_walls.has(source) or (fog_enabled and not revealed.has(source)):
			hazard.warning = false
			continue
		hazard.remaining = maxf(0.0, hazard.remaining - STEP)
		if hazard.remaining <= 1.0 and not hazard.warning:
			hazard.warning = true
			rockfall_warning_started.emit(source)
			message = "Стена трещит: возможен обвал."
		if hazard.remaining > 0.0000001:
			continue
		hazard.remaining = hazard.interval
		hazard.bursts -= 1
		hazard.warning = false
		var target: Vector2i = hazard.target
		var damaged := _damage_buildings_near(target, int(hazard.get("damage", 0)))
		if not cells.get(target, "") in ["floor", "rubble"] or structures.has(target) or roads.has(target) or construction_sites.has(target):
			continue
		_add_rubble(target)
		if not fog_enabled or revealed.has(target):
			visible_landslide_impact.emit(target)
		excavation_sound.emit("cave_in",target)
		if target == _landslide_cell:
			_landslide_fired = true
		for w in workers:
			if (Vector2i(w.cell) - target).length_squared() <= 1 and w.vehicle == "":
				w.stun = maxf(w.stun, 0.5)
		message = "Обвал повредил здание. Назначьте ремонт." if damaged else "Обвал оставил новый слой завала."
		_dirty = true

func _tick_ceiling_hazards() -> void:
	for cell in ceiling_hazards:
		var hazard: Dictionary = ceiling_hazards[cell]
		if hazard.done or (fog_enabled and not revealed.has(cell)):
			continue
		if hazard.support != NONE and reinforced_walls.has(hazard.support):
			hazard.warning = false
			hazard.done = true
			message = "Укреплённая опора удержала потолок."
			continue
		hazard.remaining = maxf(0.0, hazard.remaining - STEP)
		if hazard.remaining <= hazard.warning_seconds and not hazard.warning:
			hazard.warning = true
			rockfall_warning_started.emit(cell)
			message = "С потолка сыплется пыль. Отойдите из-под свода."
		if hazard.remaining > 0.0000001:
			continue
		hazard.remaining = 0.0
		hazard.warning = false
		hazard.done = true
		if not cells.get(cell, "") in ["floor", "rubble"]:
			continue
		var damaged := _damage_buildings_near(cell, hazard.damage)
		var debris: bool = not structures.has(cell) and not roads.has(cell) and not construction_sites.has(cell)
		if debris:
			_add_rubble(cell)
			_add_rubble(cell)
		for w in workers:
			if w.cell == cell and w.vehicle == "" and w.state != "evacuated":
				w.stun = maxf(w.stun, 0.65)
				if shield_enabled and hazard.damage > 0:
					_set_worker_shield(w,maxi(0, int(w.get("shield", 100)) - hazard.damage))
		ceiling_collapse.emit(cell)
		message = "Обрушение потолка повредило здание." if damaged else "Потолок обрушился. Проход не перекрыт."
		_dirty = true

func _set_worker_shield(worker: Dictionary, value: int, voluntary := false) -> void:
	if value == 0 and int(worker.get("shield",100)) > 0:
		shield_exit_for_service.emit(workers.find_custom(func(other):return is_same(other,worker)),voluntary)
	# Dynamic String prevents a StringName key from entering the save state
	# when Godot specializes a constant Dictionary subscript.
	var key := String(&"shield")
	worker.erase(key)
	worker.set(key,value)

func worker_shield(index: int) -> int:
	if index < 0 or index >= workers.size():
		return 0
	return int(workers[index].get("shield", 100))

func voluntary_evacuation_enabled()->bool:
	return bool(resource_priority.get("voluntary_evacuation",false))

func active_worker_count() -> int:
	if not shield_enabled and not voluntary_evacuation_enabled():
		return workers.size()
	return workers.size() - workers.filter(func(w): return w.state == "evacuated").size()

func can_evacuate_worker(index: int) -> bool:
	if (not shield_enabled and not voluntary_evacuation_enabled()) or finished or failed or index < 0 or index >= workers.size() or active_worker_count() <= 1:
		return false
	var w := workers[index]
	# M04 is a voluntary crew/air decision, not a way to interrupt a job.
	# Keep the already-authored M05 shield emergency interaction unchanged.
	if voluntary_evacuation_enabled() and not shield_enabled and (w.state!="idle" or w.stun>0.0 or w.get("ferry_passenger",false)):
		return false
	if w.state in ["moving", "digging"] and (blast_cells.has(w.target) or staged_seam_remaining(w.target) > 0):
		return false
	return w.state in ["idle", "moving", "digging", "direct_move"] and w.vehicle.is_empty() and w.cargo.is_empty() and w.cargo_units.is_empty() and not w.has("rapid_berth") and (not fog_enabled or revealed.has(w.cell))

func request_evacuate_worker(index: int) -> bool:
	if not can_evacuate_worker(index):
		return false
	# Stable worker indices and career safety are shared, but an air-mission
	# voluntary departure must never write damage or a depleted shield.
	if shield_enabled:
		_set_worker_shield(workers[index],0,true)
	else:
		shield_exit_for_service.emit(index,true)
	_evacuate_worker(index)
	message = "Шахтёр телепортирован на корабль."
	return true

func _evacuate_worker(index: int) -> void:
	var w := workers[index]
	_idle(w)
	w.state = "evacuated"
	w.stun = 0.0
	worker_evacuated.emit(index, w.cell)

func _check_shield_evacuations() -> void:
	if not shield_enabled:
		return
	var changed := false
	for i in range(workers.size()):
		var w := workers[i]
		if worker_shield(i) != 0 or not w.state in ["idle", "moving", "digging", "direct_move"]:
			continue
		if w.vehicle != "" or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.has("rapid_berth"):
			continue
		_evacuate_worker(i)
		changed = true
	if changed:
		failed = active_worker_count() == 0
		message = "Вся команда эвакуирована. Миссия провалена." if failed else "Защитное поле исчерпано. Шахтёр эвакуирован."

func _damage_buildings_near(target: Vector2i, damage: int) -> bool:
	if damage <= 0:
		return false
	var changed := false
	for cell in structures:
		if cell == base or (Vector2i(cell) - target).length_squared() > 1:
			continue
		var integrity := int(structures[cell].get("integrity", 100))
		var remaining := maxi(20, integrity - damage)
		if remaining < integrity:
			structures[cell]["integrity"] = remaining
			changed = true
	if changed:
		_update_power()
		# PC Action Stations: one automatic alert for a genuine damaged
		# building batch. Acknowledging it permits a later damage event to
		# re-arm the alert; mere rubble/fog never does. Existing T08 store
		# contact remains separate and already triggers its own warning.
		if defense_alert_enabled and not defense_alert_active and (resource_priority.get("field_alarm_only",false) or resource_priority.get("field_defense",false)):
			defense_alert_active=true
			defense_alarm_changed.emit(true)
		message = "Обвал повредил здание. Назначьте ремонт."
	return changed
