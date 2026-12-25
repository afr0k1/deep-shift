extends RefCounted

## One portable mid-mission save. Never instantiate objects from disk.
const Crew = preload("res://game/campaign_crew.gd")
const Campaign = preload("res://missions/campaign.gd")
const Simulation = preload("res://game/mine_sim.gd")
const LiquidCurrents = preload("res://game/visual/liquid_currents.gd")
const SLOT := "user://mission_save.rrs"
const CHECKPOINT_DIR := "user://mission_checkpoints"
const SCORE_CYCLE_SEC := 128.0 # Current looping A Light Below suite, seconds.
const VERSION := 31
const EXPERIMENTAL_PLANT_VERSION := 32
const GEOLOGY_FOOTPRINT_VERSION := 33
const REFINERY_FOOTPRINT_VERSION := 34
const SUPER_FOOTPRINT_VERSION := 35
const WORKSHOP_FOOTPRINT_VERSION := 36
const FULL_POWER_VERSION := 37
const FULL_PAD_VERSION := 38
const OPTIONAL_DOCK_VERSION := 39
const WATER_RETURN_VERSION := 40
const CLASSIC_GRINDER_VERSION := 41
const CHROME_ENGINE_VERSION := 42
const DIGGER_UPGRADES_VERSION := 43
const DIGGER_SCANNER_VERSION := 44
const TRUCK_UPGRADES_VERSION := 45
const GRINDER_SCANNER_VERSION := 46
const HOVER_UPGRADES_VERSION := 47
const DOZER_UPGRADES_VERSION := 48
const DOZER_ENGINE_VERSION := 49
const DOZER_CARGO_VERSION := 50
const VEHICLE_LESSON_VERSION := 51
const VEHICLE_LESSON_PACE_VERSION := 52
const BUILDING_RETURN_VERSION := 53
const STAGED_RETURN_VERSION := 54
const LESSON_AIR_RETURN_VERSION := 55
const BAT_DROP_VERSION := 56
const BAT_PANIC_VERSION := 57
const SPIDER_SLIP_VERSION := 58
const ICE_DROP_VERSION := 59
const ICE_MEAL_VERSION := 60
const ICE_SPY_MEAL_VERSION := 61
const AIR_RAIDERS_MEAL_VERSION := 62
const ROCK_MEAL_VERSION := 63
const LAVA_MEAL_VERSION := 64
const LAVA_LAUGHTER_MEAL_VERSION := 65
const STORE_STRIKE_VERSION := 66
const ROCK_WALL_EMERGE_VERSION := 67
const ROCK_ROAD_STAMP_VERSION := 68
const ALL_ROCK_STAMPS_VERSION := 69
# Magic describes the binary envelope shared across payload schemas.
const MAGIC := "RRMSAVE1"
const MAX_BYTES := 2 * 1024 * 1024
const HEADER_BYTES := 40 # 8 byte magic, 32 byte SHA-256 payload digest.
const NO_CELL := Vector2i(-1, -1)
const V2_DEFAULTS := {
	"hq_cell": NO_CELL,
	"recovered_hq": false,
	"slug_drains": {},
	"_slug_drain_seconds": 5.0
}

const V3_DEFAULTS := {"reinforced_walls": {}, "_landslide_source": NO_CELL}
const V4_DEFAULTS := {"collapse_sources": {}, "rubble_depth": {}, "excavation_rubble": false}

static func capture(mission_id: String, sim) -> Dictionary:
	var state := {}
	for p in sim.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var value = sim.get(p.name)
			state[String(p.name)] = value.duplicate(true) if value is Array or value is Dictionary else value
	var version := VERSION
	if _uses_plant_footprint(state): version=EXPERIMENTAL_PLANT_VERSION
	if _uses_geo_footprint(state): version=GEOLOGY_FOOTPRINT_VERSION
	if _uses_refinery_footprint(state): version=REFINERY_FOOTPRINT_VERSION
	if _uses_super_footprint(state): version=SUPER_FOOTPRINT_VERSION
	if _uses_workshop_footprint(state): version=WORKSHOP_FOOTPRINT_VERSION
	if _uses_full_power(state): version=FULL_POWER_VERSION
	if _uses_full_pad(state): version=FULL_PAD_VERSION
	if _uses_optional_dock(state):version=OPTIONAL_DOCK_VERSION
	if _uses_water_receipt(state):version=WATER_RETURN_VERSION
	if sim.classic_grinder_delivery():
		state["classic_grinder_delivery"]=true
		version=CLASSIC_GRINDER_VERSION
	if _uses_chrome_engine(state): version=CHROME_ENGINE_VERSION
	if sim.classic_digger_upgrades():
		state["classic_digger_upgrades"]=true
		version=DIGGER_UPGRADES_VERSION
	if _uses_digger_scanner(state):version=DIGGER_SCANNER_VERSION
	if sim.classic_truck_upgrades():
		state["classic_truck_upgrades"]=true
		version=TRUCK_UPGRADES_VERSION
	if _uses_grinder_scanner(state):version=GRINDER_SCANNER_VERSION
	if sim.classic_hover_upgrades():
		state["classic_hover_upgrades"]=true
		version=HOVER_UPGRADES_VERSION
	if sim.classic_dozer_upgrades():
		state["classic_dozer_upgrades"]=true
		version=DOZER_UPGRADES_VERSION
	if sim.classic_dozer_engine():
		state["classic_dozer_engine"]=true
		version=DOZER_ENGINE_VERSION
	if sim.classic_dozer_cargo():
		state["classic_dozer_cargo"]=true
		version=DOZER_CARGO_VERSION
	if sim.classic_building_return():
		state["classic_building_return"]=true
		version=LESSON_AIR_RETURN_VERSION if mission_id in ["m04","t03"] else (STAGED_RETURN_VERSION if mission_id=="m02" else BUILDING_RETURN_VERSION)
	if sim.classic_bat_drop():
		state["classic_bat_drop"]=true
		version=BAT_DROP_VERSION
	if sim.classic_bat_panic():
		state["classic_bat_panic"]=true
		version=BAT_PANIC_VERSION
	if sim.classic_spider_slip():
		state["classic_spider_slip"]=true
		version=SPIDER_SLIP_VERSION
	if sim.classic_ice_drop():
		state["classic_ice_drop"]=true
		version=ICE_DROP_VERSION
	if sim.classic_ice_meal():
		state["classic_ice_meal"]=true
		version=_ice_meal_version(mission_id)
	if sim.classic_rock_meal():
		state["classic_rock_meal"]=true
		version=ROCK_MEAL_VERSION
	if sim.classic_lava_meal():
		state["classic_lava_meal"]=true
		version=LAVA_LAUGHTER_MEAL_VERSION if mission_id=="m17" else LAVA_MEAL_VERSION
	if sim.classic_store_strike():
		state["classic_store_strike"]=true
		version=STORE_STRIKE_VERSION
	if not sim.rock_wall_emergence().is_empty():
		state["rock_wall_emergence"]=sim.rock_wall_emergence()
		version=ROCK_WALL_EMERGE_VERSION
	if sim.classic_road_stamp():
		state["classic_road_stamp"]=true
		version=ROCK_ROAD_STAMP_VERSION
	if sim.classic_all_rock_stamps():
		state["classic_all_rock_stamps"]=true
		version=ALL_ROCK_STAMPS_VERSION
	if not sim.vehicle_lesson().is_empty():
		state["classic_vehicle_lesson"]=sim.vehicle_lesson().duplicate(true)
		version=VEHICLE_LESSON_PACE_VERSION if sim.vehicle_lesson().get("flight_pace",false) else VEHICLE_LESSON_VERSION
	return {"version":version,"mission_id":mission_id,"state":state}

static func _ice_meal_version(id:String)->int:
	match id:
		"m15":return ICE_SPY_MEAL_VERSION
		"m21":return AIR_RAIDERS_MEAL_VERSION
	return ICE_MEAL_VERSION

static func _uses_chrome_engine(state: Dictionary) -> bool:
	var list = state.get("workers",[])
	var parking=state.get("parked_vehicles",{})
	return (list is Array and list.any(func(w): return w is Dictionary and (w.has("engine_upgraded") or w.has("engine_upgrade_pending")))) or (parking is Dictionary and parking.values().any(func(v):return v is Dictionary and v.get("kind")=="chrome_crusher" and v.has("engine_upgraded")))

static func _uses_digger_scanner(state:Dictionary)->bool:
	var crew=state.get("workers",[])
	var parking=state.get("parked_vehicles",{})
	return (crew is Array and crew.any(func(w):return w is Dictionary and (w.has("vehicle_scanner") or w.has("scanner_upgrade_pending")))) or (parking is Dictionary and parking.values().any(func(v):return v is Dictionary and v.has("vehicle_scanner")))

static func _uses_grinder_scanner(state:Dictionary)->bool:
	var crew=state.get("workers",[])
	var parking=state.get("parked_vehicles",{})
	return (crew is Array and crew.any(func(w):return w is Dictionary and w.get("vehicle")=="granite_grinder" and (w.has("vehicle_scanner") or w.has("scanner_upgrade_pending")))) or (parking is Dictionary and parking.values().any(func(v):return v is Dictionary and v.get("kind")=="granite_grinder" and v.has("vehicle_scanner")))

static func _capture_with_view(mission_id: String, sim, manual_zoom: float, service := {}, score_sec := -1.0, manual_orbit := INF, liquid_flow:Dictionary = {}, industrial_motion:Dictionary = {}, worker_names:Dictionary = {}) -> Dictionary:
	var data := capture(mission_id,sim)
	if manual_orbit != INF:data["manual_orbit"]=manual_orbit
	if manual_zoom != 0.0:
		data["manual_zoom"] = manual_zoom
	if score_sec != -1.0:data["score_sec"] = score_sec
	if not service.is_empty():data["service"] = service.duplicate(true)
	if not liquid_flow.is_empty():data["liquid_flow"]=liquid_flow.duplicate(true)
	if not industrial_motion.is_empty():data["industrial_motion"]=industrial_motion.duplicate(true)
	if not worker_names.is_empty():data["worker_names"]=worker_names.duplicate(true)
	return data

static func write_slot(mission_id: String, sim, path: String = SLOT, manual_zoom := 0.0, score_sec := -1.0, manual_orbit := INF, liquid_flow:Dictionary = {}, industrial_motion:Dictionary = {}, worker_names:Dictionary = {}) -> Error:
	return _write_data(_capture_with_view(mission_id,sim,manual_zoom,{},score_sec,manual_orbit,liquid_flow,industrial_motion,worker_names), path)

static func _write_data(data: Dictionary, path: String) -> Error:
	if not _validate(data):
		return ERR_INVALID_DATA
	var payload := var_to_bytes(data)
	if payload.is_empty() or payload.size() > MAX_BYTES - HEADER_BYTES:
		return ERR_OUT_OF_MEMORY
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_buffer(MAGIC.to_ascii_buffer())
	file.store_buffer(_digest(payload))
	file.store_buffer(payload)
	file.flush()
	var error := file.get_error()
	file.close()
	if error == OK:
		error = _publish(temporary, path)
	if error != OK:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary))
	return error

static func _valid_checkpoint_id(mission_id: String) -> bool:
	return mission_id.length() == 3 and mission_id[0] in ["m","t"] and mission_id.unicode_at(1) >= 48 and mission_id.unicode_at(1) <= 57 and mission_id.unicode_at(2) >= 48 and mission_id.unicode_at(2) <= 57

static func _checkpoint_path(mission_id: String) -> String:
	return CHECKPOINT_DIR.path_join(mission_id + ".rrs")

static func save_checkpoint(mission_id: String, sim, manual_zoom := 0.0, service := {}, score_sec := -1.0, manual_orbit := INF, liquid_flow:Dictionary = {}, industrial_motion:Dictionary = {}, worker_names:Dictionary = {}) -> Dictionary:
	var result := {"checkpoint_error": ERR_INVALID_PARAMETER, "latest_error": ERR_SKIP}
	if not _valid_checkpoint_id(mission_id):
		return result
	var folder := ProjectSettings.globalize_path(CHECKPOINT_DIR)
	if not DirAccess.dir_exists_absolute(folder):
		var created := DirAccess.make_dir_recursive_absolute(folder)
		if created != OK:
			result.checkpoint_error = created
			return result
	var data := _capture_with_view(mission_id,sim,manual_zoom,service,score_sec,manual_orbit,liquid_flow,industrial_motion,worker_names)
	result.checkpoint_error = _write_data(data, _checkpoint_path(mission_id))
	if result.checkpoint_error != OK:
		return result
	var previous := read_slot()
	if not previous.is_empty() and previous.mission_id != mission_id:
		var old_id: String = previous.mission_id
		if not _valid_checkpoint_id(old_id):
			result.latest_error = ERR_INVALID_DATA
			return result
		var archived := read_slot(_checkpoint_path(old_id))
		if archived.get("mission_id", "") != old_id:
			var archive_error := _write_data(previous, _checkpoint_path(old_id))
			if archive_error != OK:
				result.latest_error = archive_error
				return result
	result.latest_error = _write_data(data, SLOT)
	return result

static func read_checkpoint(mission_id: String) -> Dictionary:
	if not _valid_checkpoint_id(mission_id):
		return {}
	var data := read_slot(_checkpoint_path(mission_id))
	if data.get("mission_id", "") == mission_id:
		return data
	var latest := read_slot()
	return latest if latest.get("mission_id", "") == mission_id else {}

static func checkpoint_ids(candidate_ids: Array) -> Array[String]:
	var result: Array[String] = []
	var latest_id: String = read_slot().get("mission_id", "")
	for id in candidate_ids:
		if not id is String or not _valid_checkpoint_id(id) or result.has(id):
			continue
		if id == latest_id or read_slot(_checkpoint_path(id)).get("mission_id", "") == id:
			result.append(id)
	return result

static func _publish(temporary: String, path: String) -> Error:
	var backup := path + ".bak"
	var target := ProjectSettings.globalize_path(path)
	var previous := ProjectSettings.globalize_path(backup)
	var error := OK
	# Windows Godot may delete a pre-existing rename destination first.
	# Each move below has a vacant destination, while one complete file survives
	# any interruption. A missing primary means read the previous checkpoint.
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(backup):
			error = DirAccess.remove_absolute(previous)
			if error != OK:
				return error
		error = DirAccess.rename_absolute(target, previous)
		if error != OK:
			return error
	error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary), target)
	if error != OK:
		if not FileAccess.file_exists(path) and FileAccess.file_exists(backup):
			DirAccess.rename_absolute(previous, target)
		return error
	if FileAccess.file_exists(backup):
		DirAccess.remove_absolute(previous)
	return OK

static func read_slot(path: String = SLOT) -> Dictionary:
	var file := FileAccess.open(path if FileAccess.file_exists(path) else path + ".bak", FileAccess.READ)
	if file == null:
		return {}
	var length := file.get_length()
	if length <= HEADER_BYTES or length > MAX_BYTES:
		return {}
	if file.get_buffer(8).get_string_from_ascii() != MAGIC:
		return {}
	var checksum := file.get_buffer(32)
	var payload := file.get_buffer(length - HEADER_BYTES)
	if payload.size() != length - HEADER_BYTES or _digest(payload) != checksum:
		return {}
	var data = bytes_to_var(payload)
	return _prepare(data) if data is Dictionary else {}

static func restore(sim, data: Dictionary) -> bool:
	var checked := _prepare(data)
	if checked.is_empty():
		return false
	for key in checked.state:
		if key in ["classic_grinder_delivery","classic_digger_upgrades","classic_truck_upgrades","classic_hover_upgrades","classic_dozer_upgrades","classic_dozer_engine","classic_dozer_cargo","classic_vehicle_lesson","classic_building_return","classic_bat_drop","classic_bat_panic","classic_spider_slip","classic_ice_drop","classic_ice_meal","classic_rock_meal","classic_lava_meal","classic_store_strike","rock_wall_emergence","classic_road_stamp","classic_all_rock_stamps"]:continue
		var value = checked.state[key]
		var current = sim.get(key)
		if current is Array:
			# Assign element values into native typed arrays, even if a platform
			# serializes the incoming array without its declared element type.
			var replacement: Array = current.duplicate()
			replacement.assign(value.duplicate(true))
			sim.set(key, replacement)
		else:
			sim.set(key, value.duplicate(true) if value is Dictionary else value)
	var classic:bool=checked.mission_id=="t07" and checked.state.work_tempo==Simulation.PcTempo.VEHICLE_TRAINING
	sim.set_drill_relay(classic or checked.mission_id == Simulation.DrillRelay.ID,classic)
	sim.set_site_barriers(_allows_site_barriers(checked.mission_id,checked.state))
	var authored:=Campaign.mission(checked.mission_id)
	var rows:Array=authored.get("rows",[])
	var matching_layout:bool=rows.size()==sim.height and not rows.is_empty() and rows[0].length()==sim.width
	sim.share_builder_with_collection = matching_layout and authored.get("share_builder_with_collection",false)
	sim.set_excavation_deposits(authored.get("excavation_deposits",[]) if matching_layout else [])
	sim.set_classic_grinder_delivery(checked.state.get("classic_grinder_delivery",false))
	sim.set_classic_digger_upgrades(checked.state.get("classic_digger_upgrades",false))
	sim.set_classic_truck_upgrades(checked.state.get("classic_truck_upgrades",false))
	sim.set_classic_hover_upgrades(checked.state.get("classic_hover_upgrades",false))
	sim.set_classic_dozer_upgrades(checked.state.get("classic_dozer_upgrades",false))
	sim.set_classic_dozer_engine(checked.state.get("classic_dozer_engine",false))
	sim.set_classic_dozer_cargo(checked.state.get("classic_dozer_cargo",false))
	sim.set_classic_building_return(checked.state.get("classic_building_return",false))
	sim.set_classic_bat_drop(checked.state.get("classic_bat_drop",false))
	sim.set_classic_bat_panic(checked.state.get("classic_bat_panic",false))
	sim.set_classic_spider_slip(checked.state.get("classic_spider_slip",false))
	sim.set_classic_ice_drop(checked.state.get("classic_ice_drop",false))
	sim.set_classic_ice_meal(checked.state.get("classic_ice_meal",false))
	sim.set_classic_rock_meal(checked.state.get("classic_rock_meal",false))
	sim.set_classic_lava_meal(checked.state.get("classic_lava_meal",false))
	sim.set_classic_store_strike(checked.state.get("classic_store_strike",false))
	sim.set_rock_wall_emergence(checked.state.get("rock_wall_emergence",""))
	sim.set_classic_road_stamp(checked.state.get("classic_road_stamp",false))
	sim.set_classic_all_rock_stamps(checked.state.get("classic_all_rock_stamps",false))
	sim.set_vehicle_lesson(checked.state.get("classic_vehicle_lesson",{}))
	sim.set_training_rider_dock(Simulation.NONE)
	return true

# Only an authentic older field set can acquire defaults. Current saves
# must pass full validation without repairs or implicit mission changes.
static func _prepare(data: Dictionary) -> Dictionary:
	if not data.get("version") is int:
		return {}
	# This authored dispatch flag was added without a save-version bump. Older
	# slots in every envelope lack it; restore() reapplies the mission rule
	# after checking the layout. All other fields retain strict validation.
	if data.get("state") is Dictionary and not data.state.has("share_builder_with_collection"):
		data = data.duplicate()
		data.state = data.state.duplicate()
		data.state["share_builder_with_collection"] = false
	if data.get("state") is Dictionary and not data.state.has("mobile_mining_work"):
		data=data.duplicate()
		data.state=data.state.duplicate()
		data.state["mobile_mining_work"]={}
	# Before the second emitter existed, the sole Large Cutter upgrade was
	# its 5-ore scanner even on a progressive chassis. A legacy live order
	# must finish/refund that scanner, never become a paid 25-ore emitter.
	if data.get("state") is Dictionary and data.state.get("workers") is Array and data.state.workers.any(func(w):return w is Dictionary and w.get("vehicle")=="large_laser_cutter" and w.get("progressive_mining",false)==true and w.get("state")=="upgrading_vehicle" and not w.has("dual_emitter_pending") and not w.has("scanner_upgrade_pending") and not w.has("engine_upgrade_pending")):
		data=data.duplicate(true)
		for w in data.state.workers:
			if w is Dictionary and w.get("vehicle")=="large_laser_cutter" and w.get("progressive_mining",false)==true and w.get("state")=="upgrading_vehicle" and not w.has("dual_emitter_pending") and not w.has("scanner_upgrade_pending") and not w.has("engine_upgrade_pending"):
				w["scanner_upgrade_pending"]=true
	if data.version in [VERSION, EXPERIMENTAL_PLANT_VERSION, GEOLOGY_FOOTPRINT_VERSION, REFINERY_FOOTPRINT_VERSION, SUPER_FOOTPRINT_VERSION, WORKSHOP_FOOTPRINT_VERSION, FULL_POWER_VERSION, FULL_PAD_VERSION, OPTIONAL_DOCK_VERSION, WATER_RETURN_VERSION, CLASSIC_GRINDER_VERSION, CHROME_ENGINE_VERSION, DIGGER_UPGRADES_VERSION, DIGGER_SCANNER_VERSION, TRUCK_UPGRADES_VERSION, GRINDER_SCANNER_VERSION, HOVER_UPGRADES_VERSION, DOZER_UPGRADES_VERSION, DOZER_ENGINE_VERSION, DOZER_CARGO_VERSION, VEHICLE_LESSON_VERSION, VEHICLE_LESSON_PACE_VERSION, BUILDING_RETURN_VERSION, STAGED_RETURN_VERSION, LESSON_AIR_RETURN_VERSION, BAT_DROP_VERSION, BAT_PANIC_VERSION, SPIDER_SLIP_VERSION, ICE_DROP_VERSION, ICE_MEAL_VERSION, ICE_SPY_MEAL_VERSION, AIR_RAIDERS_MEAL_VERSION, ROCK_MEAL_VERSION, LAVA_MEAL_VERSION, LAVA_LAUGHTER_MEAL_VERSION, STORE_STRIKE_VERSION, ROCK_WALL_EMERGE_VERSION, ROCK_ROAD_STAMP_VERSION, ALL_ROCK_STAMPS_VERSION]:
		return _normalized_jobs(data) if _validate(data) else {}
	if not data.version in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30] or data.size() != 3 or not data.get("mission_id") is String or not data.get("state") is Dictionary:
		return {}
	var prior: Dictionary = data.state
	if prior.get("work_tempo") == Simulation.PcTempo.LOOSE_WALL_ONLY:
		return {}
	if data.version < 30 and prior.get("work_tempo") == Simulation.PcTempo.VEHICLES_AND_LOOSE_WALL:
		return {}
	if data.version < 29 and prior.get("work_tempo") == Simulation.PcTempo.SEAMS_AND_LOOSE_ROCK:
		return {}
	for w in prior.get("workers", []) if prior.get("workers") is Array else []:
		if w is Dictionary and (w.has("cutter_scanner") or (w.get("vehicle") == "large_laser_cutter" and w.get("state") == "upgrading_vehicle")):
			return {}
	# V28–V30 have the same shape, but older tempo vocabularies.
	if data.version in [28, 29, 30]:
		var previous := data.duplicate(true)
		previous.version = VERSION
		return _normalized_jobs(previous) if _validate(previous) else {}
	if prior.get("work_tempo") in [Simulation.PcTempo.VEHICLES_AND_AUTHORED_DRILLING, Simulation.PcTempo.AUTHORED_DRILLING_ONLY]:
		return {}
	if data.version < 27 and prior.get("work_tempo") in [Simulation.PcTempo.VEHICLES_AND_SOFT_ROCK, Simulation.PcTempo.SOFT_ROCK_ONLY]:
		return {}
	if (data.version < 26 and prior.has("assisted_drill_work")) or (data.version < 25 and prior.has("work_tempo")) or (data.version < 24 and prior.has("docks_footprint_enabled")) or (data.version < 23 and prior.has("shield_enabled")) or (data.version < 22 and (prior.has("defense_alert_enabled") or prior.has("defense_alert_active"))) or (data.version < 21 and (prior.has("oxygen_economy") or prior.has("oxygen_capacity"))) or (data.version < 20 and prior.has("resource_priority")) or (data.version < 19 and prior.has("staged_seams")) or (data.version < 18 and prior.has("strict_explosives_training")) or (data.version < 17 and (prior.has("food_enabled") or prior.has("food_seconds"))) or (data.version < 16 and prior.has("elapsed_ticks")) or (data.version < 15 and prior.has("stock_lava_ambushes")) or (data.version < 14 and prior.has("stock_slug")) or (data.version < 13 and (prior.has("cargo_carrier_cell") or prior.has("cargo_carrier_recovered"))) or (data.version < 12 and (prior.has("parked_vehicles") or prior.has("vehicle_parking"))) or (data.version < 11 and (prior.has("population_slug") or prior.has("reinforcements_enabled") or prior.has("pending_reinforcement"))) or (data.version < 10 and (prior.has("ceiling_hazards") or prior.has("recover_to_base") or prior.has("stored_crystal_goal"))):
		return {}
	if data.version < 9:
		for key in ["battery_mode","station_charge","spent_at_station","discharged_crystals","recharge_cells","charge_seconds","recharge_seconds"]:
			if prior.has(key):
				return {}
	if data.version < 8:
		for key in ["strict_tools","_starting_tools","required_tools","move_goal_cell","move_goal_reached"]:
			if prior.has(key):
				return {}
	if (data.version < 7 and (prior.has("strict_driver") or prior.has("strict_sailor"))) or (data.version < 6 and prior.has("studs")) or (data.version < 5 and prior.has("strict_repair")):
		return {}
	if data.version < 4:
		for key in V4_DEFAULTS:
			if prior.has(key):
				return {}
	for worker in prior.get("workers", []) if prior.get("workers") is Array else []:
		if data.version < 27 and worker is Dictionary and worker.has("personal_pickup"):
			return {}
		if worker is Dictionary and ((data.version < 8 and (worker.has("tools") or worker.has("tool_pending") or worker.get("state") in ["direct_move", "fetching_tool"])) or (data.version < 7 and (worker.has("driver") or worker.has("sailor") or worker.get("state") in ["training_driver", "training_sailor"])) or (data.version < 6 and (worker.has("refinery_inputs") or worker.has("refinery_cost"))) or (data.version < 5 and (worker.has("engineer") or worker.has("vehicle_upgraded") or worker.get("state") in ["training_engineer", "upgrading_vehicle"]))):
			return {}
	if not _valid_plain(prior):
		return {}
	if data.version < 3:
		for key in V3_DEFAULTS:
			if prior.has(key):
				return {}
		for worker in prior.get("workers", []) if prior.get("workers") is Array else []:
			if worker is Dictionary and worker.get("state") == "reinforcing":
				return {}
	if data.version == 1:
		for key in V2_DEFAULTS:
			if prior.has(key):
				return {}
		if not prior.get("monster_kind") in ["ice", "rock", "lava"]:
			return {}
		var old_monsters = prior.get("monsters")
		if not old_monsters is Array:
			return {}
		for monster in old_monsters:
			if not monster is Dictionary or not monster.get("kind") in ["ice", "rock", "lava"]:
				return {}
	var upgraded := data.duplicate(true)
	upgraded.version = VERSION
	if data.version == 1:
		upgraded.state.merge(V2_DEFAULTS.duplicate(true))
	if data.version < 3:
		upgraded.state.merge(V3_DEFAULTS.duplicate(true))
	upgraded.state.merge(V4_DEFAULTS.duplicate(true))
	if data.version < 5:
		upgraded.state["strict_repair"] = false
	if data.version < 6:
		upgraded.state["studs"] = 0
	if data.version < 7:
		upgraded.state["strict_driver"] = false
		upgraded.state["strict_sailor"] = false
	if data.version < 8:
		upgraded.state["strict_tools"] = false
		upgraded.state["_starting_tools"] = []
		upgraded.state["required_tools"] = []
		upgraded.state["move_goal_cell"] = NO_CELL
		upgraded.state["move_goal_reached"] = false
	if data.version < 9:
		upgraded.state.merge({"battery_mode":false,"station_charge":{},"spent_at_station":{},"discharged_crystals":0,"recharge_cells":[],"charge_seconds":20.0,"recharge_seconds":1.5})
	if data.version < 10:
		upgraded.state["ceiling_hazards"] = {}
	if not upgraded.state.has("stored_crystal_goal"):
		upgraded.state["stored_crystal_goal"] = false
	if not upgraded.state.has("recover_to_base"):
		_migrate_recovery(upgraded)
	if data.version < 11:
		upgraded.state["reinforcements_enabled"] = false
		upgraded.state["pending_reinforcement"] = {}
		upgraded.state["population_slug"] = {}
	if data.version < 12:
		upgraded.state["parked_vehicles"] = {}
		upgraded.state["vehicle_parking"] = false
	if data.version < 13:
		upgraded.state["cargo_carrier_cell"] = NO_CELL
		upgraded.state["cargo_carrier_recovered"] = false
	if data.version < 14:
		upgraded.state["stock_slug"] = {}
	if data.version < 15:
		upgraded.state["stock_lava_ambushes"] = []
	if data.version < 16:
		upgraded.state["elapsed_ticks"] = -1
	if data.version < 17:
		upgraded.state["food_enabled"] = false
		upgraded.state["food_seconds"] = 120.0
	if data.version < 18:
		upgraded.state["strict_explosives_training"] = false
	if data.version < 19:
		upgraded.state["staged_seams"] = {}
	if data.version < 20:
		upgraded.state["resource_priority"] = {"first":"map","crystal_enabled":true,"ore_enabled":true}
	if data.version < 21:
		upgraded.state["oxygen_economy"] = false
		upgraded.state["oxygen_capacity"] = -1.0
	if data.version < 22:
		upgraded.state["defense_alert_enabled"] = false
		upgraded.state["defense_alert_active"] = false
	if data.version < 23:
		upgraded.state["shield_enabled"] = false
	if data.version < 24:
		upgraded.state["docks_footprint_enabled"] = false
	if data.version < 25:
		upgraded.state["work_tempo"] = Simulation.PcTempo.LEGACY
	if data.version < 26:
		upgraded.state["assisted_drill_work"] = {}
	return _normalized_jobs(upgraded) if _validate(upgraded) else {}

static func _migrate_recovery(data: Dictionary) -> void:
	var state: Dictionary = data.state
	var matching: bool = data.get("mission_id") == "m06" and state.get("recover_cell") == Vector2i(10,3) and state.get("require_blast") == true
	state["recover_to_base"] = matching
	if matching and not state.get("finished", false):
		state["recovered_vehicle"] = false

static func delete_slot(path: String = SLOT) -> Error:
	for candidate in [path + ".tmp", path + ".bak", path]:
		if FileAccess.file_exists(candidate):
			var error := DirAccess.remove_absolute(ProjectSettings.globalize_path(candidate))
			if error != OK:
				return error
	return OK

static func _digest(bytes: PackedByteArray) -> PackedByteArray:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(bytes)
	return hashing.finish()

static func _valid_plain(value, depth := 0) -> bool:
	if depth > 12:
		return false
	match typeof(value):
		TYPE_BOOL, TYPE_INT, TYPE_VECTOR2I:
			return true
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_VECTOR2:
			return is_finite(value.x) and is_finite(value.y)
		TYPE_STRING:
			return value.length() <= 2048
		TYPE_ARRAY:
			if value.size() > 32768:
				return false
			for member in value:
				if not _valid_plain(member, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			if value.size() > 32768:
				return false
			for key in value:
				if not (key is String or key is Vector2i) or not _valid_plain(value[key], depth + 1):
					return false
			return true
	return false

static func _valid_record_optional(d: Dictionary, sample: Dictionary, key: String, low: int, high: int) -> bool:
	if not d.has(key):
		return _valid_record(d, sample)
	if not d[key] is int or d[key] < low or d[key] > high:
		return false
	var extended := sample.duplicate()
	extended[key] = low
	return _valid_record(d, extended)

static func _valid_record(d: Dictionary, sample: Dictionary) -> bool:
	if d.size() != sample.size():
		return false
	for key in sample:
		if typeof(d.get(key)) != typeof(sample[key]):
			return false
	return true

static func _mapped_points(d: Dictionary, cells: Dictionary, value_type: int) -> bool:
	for p in d:
		if not p is Vector2i or not cells.has(p) or typeof(d[p]) != value_type:
			return false
	return true

static func _valid_points(points: Array, cells: Dictionary) -> bool:
	for point in points:
		if not point is Vector2i or not cells.has(point):
			return false
	return true

# Only after full validation of the original record. Never rewrite a slot.
static func _normalized_jobs(data:Dictionary)->Dictionary:
	if data.state.job_order.size() in [4,5,7,8,9]:
		# Older advanced desks on recharge maps have no recharge row.
		# Add it paused, preserving every old rank and explicit/manual route.
		var state:Dictionary=data.state
		if not "repair" in state.job_order or "recharge" in state.job_order or not state.battery_mode or state.recharge_cells.is_empty() or (not state.allowed_modes.is_empty() and not state.allowed_modes.has("recharge_crystal")):return data
		var migrated:=data.duplicate(true)
		migrated.state.job_order.insert(migrated.state.job_order.find("driver")+1,"recharge")
		var pref:Dictionary=migrated.state.resource_priority
		pref["paused_jobs"]=int(pref.get("paused_jobs",0))|int(Simulation.JOB_BITS.recharge)
		return migrated
	var copy:=data.duplicate(true)
	var order:Array=copy.state.job_order
	var prefs:Dictionary=copy.state.resource_priority
	var mode:int=prefs.get("rubble_mode",0)
	var mask:int=prefs.get("paused_jobs",0)
	order.insert(order.find("dig")+(0 if mode==1 else 1),"clear")
	if mode==0:prefs["legacy_mixed_orders"]=true
	if mode==2 or (mask & 1)!=0:prefs["paused_jobs"]=mask|8
	prefs.erase("rubble_mode")
	return copy

static func _validate(data: Dictionary) -> bool:
	if data.has("score_sec"):
		var t = data.score_sec
		if not t is float or not is_finite(t) or t < 0.0 or t >= SCORE_CYCLE_SEC:return false
	if data.has("manual_orbit"):
		var yaw=data.manual_orbit
		if not yaw is float or not is_finite(yaw) or yaw < -PI or yaw > PI:return false
	if data.has("manual_zoom"):
		var z = data.manual_zoom
		var minimum := 0.45 if data.get("mission_id") == "m11" else 0.7
		if not z is float or not is_finite(z) or z < minimum or z > 3.0: return false
	if data.has("service") and (not Crew.main_id(data.get("mission_id")) or not data.get("state") is Dictionary or not Crew.valid_checkpoint(data.service,data.state.get("workers"))):return false
	if data.size() != 3+int(data.has("manual_orbit"))+int(data.has("manual_zoom"))+int(data.has("service"))+int(data.has("score_sec"))+int(data.has("liquid_flow"))+int(data.has("industrial_motion"))+int(data.has("worker_names")) or not data.get("version") is int or not data.get("version") in [VERSION, EXPERIMENTAL_PLANT_VERSION, GEOLOGY_FOOTPRINT_VERSION, REFINERY_FOOTPRINT_VERSION, SUPER_FOOTPRINT_VERSION, WORKSHOP_FOOTPRINT_VERSION, FULL_POWER_VERSION, FULL_PAD_VERSION, OPTIONAL_DOCK_VERSION, WATER_RETURN_VERSION, CLASSIC_GRINDER_VERSION, CHROME_ENGINE_VERSION, DIGGER_UPGRADES_VERSION, DIGGER_SCANNER_VERSION, TRUCK_UPGRADES_VERSION, GRINDER_SCANNER_VERSION, HOVER_UPGRADES_VERSION, DOZER_UPGRADES_VERSION, DOZER_ENGINE_VERSION, DOZER_CARGO_VERSION, VEHICLE_LESSON_VERSION, VEHICLE_LESSON_PACE_VERSION, BUILDING_RETURN_VERSION, STAGED_RETURN_VERSION, LESSON_AIR_RETURN_VERSION, BAT_DROP_VERSION, BAT_PANIC_VERSION, SPIDER_SLIP_VERSION, ICE_DROP_VERSION, ICE_MEAL_VERSION, ICE_SPY_MEAL_VERSION, AIR_RAIDERS_MEAL_VERSION, ROCK_MEAL_VERSION, LAVA_MEAL_VERSION, LAVA_LAUGHTER_MEAL_VERSION, STORE_STRIKE_VERSION, ROCK_WALL_EMERGE_VERSION, ROCK_ROAD_STAMP_VERSION, ALL_ROCK_STAMPS_VERSION] or not data.get("mission_id") is String or not data.get("state") is Dictionary:
		return false
	var id: String = data.mission_id
	if id.is_empty() or id.length() > 80:
		return false
	for symbol in id:
		if not (symbol.is_valid_identifier() or symbol.is_valid_int() or symbol == "-"):
			return false
	var state: Dictionary = data.state
	var expected_version := VERSION
	if _uses_plant_footprint(state):
		if data.mission_id!="power-bay": return false
		expected_version=EXPERIMENTAL_PLANT_VERSION
	if _uses_geo_footprint(state): expected_version=GEOLOGY_FOOTPRINT_VERSION
	if _uses_refinery_footprint(state): expected_version=REFINERY_FOOTPRINT_VERSION
	if _uses_super_footprint(state): expected_version=SUPER_FOOTPRINT_VERSION
	if _uses_workshop_footprint(state): expected_version=WORKSHOP_FOOTPRINT_VERSION
	if _uses_full_power(state): expected_version=FULL_POWER_VERSION
	if _uses_full_pad(state): expected_version=FULL_PAD_VERSION
	if _uses_optional_dock(state):expected_version=OPTIONAL_DOCK_VERSION
	if _uses_water_receipt(state):expected_version=WATER_RETURN_VERSION
	if state.has("classic_grinder_delivery"):
		if id!="m24" or not state.classic_grinder_delivery is bool or not state.classic_grinder_delivery:return false
		expected_version=CLASSIC_GRINDER_VERSION
	if _uses_chrome_engine(state):
		if id!="m24" or state.get("work_tempo")!=Simulation.PcTempo.HOT_STUFF_HEAVY or not state.get("classic_grinder_delivery",false): return false
		expected_version=CHROME_ENGINE_VERSION
	if state.has("classic_digger_upgrades"):
		if id!="m24" or state.get("work_tempo")!=Simulation.PcTempo.HOT_STUFF_HEAVY or not state.get("classic_grinder_delivery",false) or not state.classic_digger_upgrades is bool or not state.classic_digger_upgrades:return false
		expected_version=DIGGER_UPGRADES_VERSION
	if _uses_digger_scanner(state):
		if not state.get("classic_digger_upgrades",false):return false
		expected_version=DIGGER_SCANNER_VERSION
	if state.has("classic_truck_upgrades"):
		if id!="m24" or not state.get("classic_digger_upgrades",false) or not state.classic_truck_upgrades is bool or not state.classic_truck_upgrades:return false
		expected_version=TRUCK_UPGRADES_VERSION
	if _uses_grinder_scanner(state):
		if not state.get("classic_truck_upgrades",false):return false
		expected_version=GRINDER_SCANNER_VERSION
	if state.has("classic_hover_upgrades"):
		if id!="m24" or not state.get("classic_truck_upgrades",false) or not state.classic_hover_upgrades is bool or not state.classic_hover_upgrades:return false
		expected_version=HOVER_UPGRADES_VERSION
	if state.has("classic_dozer_upgrades"):
		if id!="m24" or not state.get("classic_hover_upgrades",false) or not state.classic_dozer_upgrades is bool or not state.classic_dozer_upgrades:return false
		expected_version=DOZER_UPGRADES_VERSION
	if state.has("classic_dozer_engine"):
		if id!="m24" or not state.get("classic_dozer_upgrades",false) or not state.classic_dozer_engine is bool or not state.classic_dozer_engine:return false
		expected_version=DOZER_ENGINE_VERSION
	if state.has("classic_dozer_cargo"):
		if id!="m24" or not state.get("classic_dozer_engine",false) or not state.classic_dozer_cargo is bool or not state.classic_dozer_cargo:return false
		expected_version=DOZER_CARGO_VERSION
	if state.has("classic_building_return"):
		if not state.classic_building_return is bool or not state.classic_building_return:return false
		if id=="m24":
			if not state.get("classic_dozer_cargo",false) or state.get("classic_power",false):return false
			expected_version=BUILDING_RETURN_VERSION
		elif id=="m02":
			if not state.get("classic_power",false) or not state.get("staged_build",false) or state.get("require_building")!="power_station" or not state.get("require_road",false) or state.get("battery_mode",false):return false
			expected_version=STAGED_RETURN_VERSION
		elif id=="t03":
			if not state.get("classic_power",false) or not state.get("staged_build",false) or not state.get("collect_piles",false) or state.get("require_building")!="upgraded_power_station" or not state.get("require_road",false) or state.get("battery_mode",false):return false
			expected_version=LESSON_AIR_RETURN_VERSION
		elif id=="m04":
			if state.get("classic_power",false) or not state.get("staged_build",false) or not state.get("collect_piles",false) or not state.get("oxygen_economy",false) or not state.get("reinforcements_enabled",false) or state.get("require_building")!="support_station" or state.get("battery_mode",false):return false
			expected_version=LESSON_AIR_RETURN_VERSION
		else:return false
	if state.has("classic_bat_drop"):
		if id!="m24" or not state.get("classic_building_return",false) or not state.classic_bat_drop is bool or not state.classic_bat_drop or not state.get("collect_piles",false):return false
		expected_version=BAT_DROP_VERSION
	if state.has("classic_bat_panic"):
		if id!="m24" or not state.get("classic_bat_drop",false) or not state.classic_bat_panic is bool or not state.classic_bat_panic:return false
		expected_version=BAT_PANIC_VERSION
	if state.has("classic_spider_slip"):
		if id!="m01" or not state.get("collect_piles",false) or not state.classic_spider_slip is bool or not state.classic_spider_slip or state.get("goal")!=5 or not state.get("stored_crystal_goal",false) or not state.get("spiders") is Array or state.spiders.any(func(c):return c!=Vector2i(4,3)) or state.spiders.size()>1:return false
		expected_version=SPIDER_SLIP_VERSION
	if state.has("classic_ice_drop"):
		if not state.get("collect_piles",false) or not state.classic_ice_drop is bool or not state.classic_ice_drop:return false
		if id=="m09":
			if state.get("goal")!=0 or state.get("recover_cell")!=Vector2i(24,14):return false
		elif id=="m15":
			if state.get("goal")!=25 or not state.get("stored_crystal_goal",false) or not state.get("classic_ice_meal",false):return false
		elif id=="m21":
			if state.get("goal")!=40 or not state.get("stored_crystal_goal",false) or not state.get("oxygen_economy",false) or not state.get("classic_ice_meal",false):return false
		else:return false
		expected_version=ICE_DROP_VERSION
	if state.has("classic_ice_meal"):
		if id not in ["m09","m15","m21"] or not state.get("classic_ice_drop",false) or not state.classic_ice_meal is bool or not state.classic_ice_meal:return false
		expected_version=_ice_meal_version(id)
	if state.has("classic_rock_meal"):
		if id!="m25" or not state.classic_rock_meal is bool or not state.classic_rock_meal or state.get("goal")!=50 or not state.get("stored_crystal_goal",false) or not state.get("collect_piles",false):return false
		expected_version=ROCK_MEAL_VERSION
	if state.has("classic_lava_meal"):
		if not state.classic_lava_meal is bool or not state.classic_lava_meal or not state.get("stored_crystal_goal",false) or not state.get("collect_piles",false):return false
		if id=="m24" and state.get("classic_bat_panic",false) and state.get("goal")==45:
			expected_version=LAVA_MEAL_VERSION
		elif id=="m17" and state.get("goal")==30 and not state.get("classic_bat_panic",false):
			var ambushes=state.get("stock_lava_ambushes")
			if not ambushes is Array or ambushes.size()!=2:return false
			# Bound this option to the two already authored distinct waves.
			for i in 2:
				var entry=ambushes[i]
				if not entry is Dictionary or entry.get("threshold")!=10*(i+1) or entry.get("den")!=[Vector2i(6,8),Vector2i(17,8)][i]:return false
			expected_version=LAVA_LAUGHTER_MEAL_VERSION
		else:return false
	if state.has("classic_store_strike"):
		if id!="t08" or not state.classic_store_strike is bool or not state.classic_store_strike or not state.get("defense_alert_enabled",false) or state.get("goal")!=0 or state.get("monster_goal")!=1:return false
		expected_version=STORE_STRIKE_VERSION
	if state.has("rock_wall_emergence"):
		if id!="m25" or not state.get("classic_rock_meal",false) or not state.rock_wall_emergence is String or state.rock_wall_emergence not in ["pending","blocked","triggered"] or not state.get("monsters") is Array:return false
		var wall_actors: Array=state.monsters.filter(func(m):return m is Dictionary and m.has("emerge_wall"))
		if wall_actors.size()!=(1 if state.rock_wall_emergence=="triggered" else 0):return false
		expected_version=ROCK_WALL_EMERGE_VERSION
	if state.has("classic_road_stamp"):
		if id!="m25" or not state.has("rock_wall_emergence") or not state.classic_road_stamp is bool or not state.classic_road_stamp:return false
		expected_version=ROCK_ROAD_STAMP_VERSION
	if state.has("classic_all_rock_stamps"):
		if id!="m25" or not state.get("classic_road_stamp",false) or not state.classic_all_rock_stamps is bool or not state.classic_all_rock_stamps:return false
		expected_version=ALL_ROCK_STAMPS_VERSION
	if state.has("classic_vehicle_lesson"):
		var lesson=state.classic_vehicle_lesson
		if id!="t04" or not lesson is Dictionary or lesson.size() not in [3,4]: return false
		if lesson.size()==4 and (not lesson.get("flight_pace") is bool or not lesson.flight_pace):return false
		for flag in ["water","lava","flight"]:
			if not lesson.get(flag) is bool:return false
		if lesson.flight and not lesson.lava:return false
		if state.get("truck_delivery_goal")!=2 or state.get("required_vehicle_kind")!="small_truck" or not state.get("strict_driver",false):return false
		if not state.get("cells") is Dictionary or state.cells.get(Simulation.LESSON_WATER_TARGET)!="water" or state.cells.get(Simulation.LESSON_LAVA_TARGET)!="lava" or state.cells.get(Simulation.LESSON_FLIGHT_TARGET)!="floor":return false
		if state.get("finished",false) and (not lesson.water or not lesson.flight or state.get("truck_delivered",0)<2):return false
		expected_version=VEHICLE_LESSON_PACE_VERSION if lesson.get("flight_pace",false) else VEHICLE_LESSON_VERSION
	if data.version!=expected_version:
		return false
	var defaults = Simulation.new()
	var known := int(state.has("classic_grinder_delivery"))+int(state.has("classic_digger_upgrades"))+int(state.has("classic_truck_upgrades"))+int(state.has("classic_hover_upgrades"))+int(state.has("classic_dozer_upgrades"))+int(state.has("classic_dozer_engine"))+int(state.has("classic_dozer_cargo"))+int(state.has("classic_vehicle_lesson"))+int(state.has("classic_building_return"))+int(state.has("classic_bat_drop"))+int(state.has("classic_bat_panic"))+int(state.has("classic_spider_slip"))+int(state.has("classic_ice_drop"))+int(state.has("classic_ice_meal"))+int(state.has("classic_rock_meal"))+int(state.has("classic_lava_meal"))+int(state.has("classic_store_strike"))+int(state.has("rock_wall_emergence"))+int(state.has("classic_road_stamp"))+int(state.has("classic_all_rock_stamps"))
	for p in defaults.get_property_list():
		if not p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		known += 1
		var key := String(p.name)
		if not state.has(key) or typeof(state[key]) != p.type:
			return false
		if state[key] is Array:
			var expected: int = defaults.get(key).get_typed_builtin()
			if expected != TYPE_NIL:
				for element in state[key]:
					if typeof(element) != expected:
						return false
	if state.size() != known or not _valid_plain(state) or not _valid_tools(state._starting_tools) or not _valid_tools(state.required_tools):
		return false
	if state.width < 1 or state.height < 1 or state.width > 128 or state.height > 128:
		return false
	if not state.work_tempo in [Simulation.PcTempo.LEGACY,Simulation.PcTempo.STANDARD,Simulation.PcTempo.SEAMS_ONLY,Simulation.PcTempo.VEHICLES_ONLY,Simulation.PcTempo.VEHICLES_AND_SOFT_ROCK,Simulation.PcTempo.SOFT_ROCK_ONLY,Simulation.PcTempo.VEHICLES_AND_AUTHORED_DRILLING,Simulation.PcTempo.AUTHORED_DRILLING_ONLY,Simulation.PcTempo.SEAMS_AND_LOOSE_ROCK,Simulation.PcTempo.VEHICLES_AND_LOOSE_WALL,Simulation.PcTempo.LOOSE_WALL_ONLY,Simulation.PcTempo.VEHICLE_TRAINING,Simulation.PcTempo.HOT_STUFF_HEAVY]:
		return false
	if state.work_tempo==Simulation.PcTempo.HOT_STUFF_HEAVY and (id!="m24" or not state.get("classic_grinder_delivery",false)):return false
	if state.work_tempo == Simulation.PcTempo.VEHICLE_TRAINING and data.mission_id not in [Simulation.DrillRelay.ID,"t12","t07"]:
		return false
	if state.work_tempo == Simulation.PcTempo.LOOSE_WALL_ONLY and data.mission_id not in ["m20", "m21", "m22", "m23", "m24", "m25"]:
		return false
	if state.work_tempo == Simulation.PcTempo.VEHICLES_AND_LOOSE_WALL and data.mission_id != "m19":
		return false
	if state.work_tempo == Simulation.PcTempo.SEAMS_AND_LOOSE_ROCK and data.mission_id != "m18":
		return false
	if state.work_tempo in [Simulation.PcTempo.VEHICLES_AND_SOFT_ROCK, Simulation.PcTempo.VEHICLES_AND_AUTHORED_DRILLING] and data.mission_id != "m11":
		return false
	if state.work_tempo == Simulation.PcTempo.SOFT_ROCK_ONLY and data.mission_id not in ["m10", "m12"]:
		return false
	if state.work_tempo == Simulation.PcTempo.AUTHORED_DRILLING_ONLY and data.mission_id not in ["m10", "m12", "m13", "m15", "m16", "m17"]:
		return false
	if state.cells.size() != state.width * state.height or state.cells.get(state.base) != "base":
		return false
	for key in state.cells:
		if not key is Vector2i or key.x < 0 or key.y < 0 or key.x >= state.width or key.y >= state.height 				or not state.cells[key] in Simulation.TILES.values() and state.cells[key] != "rubble":
			return false
	for key in ["roads", "_connected", "revealed", "_erosion_bonus_cells", "blast_cells", "_paused_piles"]:
		if not _mapped_points(state[key], state.cells, TYPE_BOOL):
			return false
	if data.has("liquid_flow") and not _valid_liquid_flow(data.liquid_flow,state):return false
	if data.has("industrial_motion") and not _valid_industrial_motion(data.industrial_motion,state):return false
	if data.has("worker_names") and not Crew.valid_worker_names(data.worker_names,state.workers):return false
	if data.has("service") and data.service.has("name_edits"):
		var local_names:Dictionary=data.get("worker_names",{})
		for ix in data.service.name_edits:
			if data.service.name_edits[ix].text!=local_names.get(ix,""):return false
	for key in ["erosion_cracks", "_erosion_age"]:
		if not _mapped_points(state[key], state.cells, TYPE_FLOAT):
			return false
	for key in ["queued", "priority_order", "_erosion_cells", "stranded", "spiders"]:
		if not _valid_points(state[key], state.cells):
			return false
	for key in ["recover_cell", "_landslide_cell", "_landslide_source", "hq_cell", "move_goal_cell"]:
		if state[key] != NO_CELL and not state.cells.has(state[key]):
			return false
	if not _mapped_points(state.assisted_drill_work,state.cells,TYPE_FLOAT):
		return false
	if not _mapped_points(state.mobile_mining_work,state.cells,TYPE_FLOAT):return false
	for cell in state.mobile_mining_work:
		var work:float=state.mobile_mining_work[cell]
		if not is_finite(work) or work<=0.0 or work>=1.0 or state.cells[cell] not in ["dirt","wall","hard_rock"] or (state.fog_enabled and not state.revealed.has(cell)):return false
	# Validate after the worker records have been validated below.
	if not _mapped_points(state.staged_seams, state.cells, TYPE_INT):
		return false
	for cell in state.staged_seams:
		var remaining: int = state.staged_seams[cell]
		if remaining < 0 or remaining > 4 or (remaining > 0 and state.cells[cell] != "ore") or (remaining == 0 and state.cells[cell] not in ["floor","rubble"]):
			return false
	var priority_sample:Dictionary={"first":"","crystal_enabled":true,"ore_enabled":true}
	var old_jobs:bool=state.job_order.size()==3
	var split_jobs:bool="crystal" in state.job_order or "ore" in state.job_order
	var service_jobs:bool=Simulation.SERVICE_JOB_KINDS.any(func(kind):return kind in state.job_order)
	var expected_jobs:Array=["dig","build","haul"] if old_jobs else ["dig","clear","build","crystal","ore"] if split_jobs else ["dig","clear","build","haul"]
	if service_jobs:expected_jobs.append_array(Simulation.SERVICE_JOB_KINDS)
	var recharge_job:bool="recharge" in state.job_order
	if recharge_job:
		if not service_jobs or not state.battery_mode or state.recharge_cells.is_empty() or (not state.allowed_modes.is_empty() and not state.allowed_modes.has("recharge_crystal")):return false
		expected_jobs.append("recharge")
	if state.job_order.size()!=expected_jobs.size() or not expected_jobs.all(func(j):return j in state.job_order):return false
	if split_jobs and (not state.collect_piles or (not state.allowed_modes.is_empty() and not state.allowed_modes.has("collect"))):return false
	if state.resource_priority.has("legacy_mixed_orders"):
		if old_jobs or split_jobs or not state.resource_priority.legacy_mixed_orders is bool or not state.resource_priority.legacy_mixed_orders or state.job_order.find("clear")!=state.job_order.find("dig")+1:return false
		priority_sample["legacy_mixed_orders"]=true
	if state.resource_priority.has("rubble_mode"):
		if not old_jobs:return false
		if not state.resource_priority.rubble_mode is int or state.resource_priority.rubble_mode not in [1,2]:return false
		priority_sample["rubble_mode"]=1
	if state.resource_priority.has("auto_field_tools"):
		if not state.resource_priority.auto_field_tools is bool or not state.resource_priority.auto_field_tools or not state.strict_tools or not state.required_tools.is_empty() or not Campaign.PLAYABLE.get(id,{}).get("auto_field_tools",false):return false
		priority_sample["auto_field_tools"]=true
	if state.resource_priority.has("field_building_return"):
		if not state.resource_priority.field_building_return is bool or not state.resource_priority.field_building_return or not state.battery_mode or not state.collect_piles or state.get("classic_building_return",false) or not Campaign.PLAYABLE.get(id,{}).get("field_building_return",false):return false
		priority_sample["field_building_return"]=true
	if state.resource_priority.has("voluntary_evacuation"):
		if not state.resource_priority.voluntary_evacuation is bool or not state.resource_priority.voluntary_evacuation or state.shield_enabled or id!="m04" or not Campaign.PLAYABLE.get(id,{}).get("voluntary_evacuation",false) or not state.oxygen_economy or not state.reinforcements_enabled or state.require_building!="support_station":return false
		priority_sample["voluntary_evacuation"]=true
	if state.resource_priority.has("field_belt"):
		if not state.resource_priority.field_belt is bool or not state.resource_priority.field_belt or not state.resource_priority.get("auto_field_tools",false) or not Campaign.PLAYABLE.get(id,{}).get("field_belt",false):return false
		priority_sample["field_belt"]=true
	if state.resource_priority.has("field_defense"):
		if not state.resource_priority.field_defense is bool or not state.resource_priority.field_defense or not state.defense_alert_enabled or not state.stored_crystal_goal or state.get("classic_store_strike",false) or not Campaign.PLAYABLE.get(id,{}).get("field_defense",false):return false
		priority_sample["field_defense"]=true
	elif state.resource_priority.has("field_alarm_only"):
		if not state.resource_priority.field_alarm_only is bool or not state.resource_priority.field_alarm_only or not state.defense_alert_enabled or not state.stored_crystal_goal or state.get("classic_store_strike",false) or not Campaign.PLAYABLE.get(id,{}).get("field_alarm_only",false):return false
		priority_sample["field_alarm_only"]=true
	elif id!="t08" and state.defense_alert_enabled:return false
	if state.resource_priority.has("field_pusher"):
		if not state.resource_priority.field_pusher is bool or not state.resource_priority.field_pusher or not state.resource_priority.get("field_defense",false) or not Campaign.PLAYABLE.get(id,{}).get("field_pusher",false):return false
		priority_sample["field_pusher"]=true
	if state.resource_priority.has("field_guard_duty"):
		if not state.resource_priority.field_guard_duty is bool or not state.resource_priority.field_guard_duty or not state.resource_priority.get("field_defense",false) or not Campaign.PLAYABLE.get(id,{}).get("field_guard_duty",false):return false
		priority_sample["field_guard_duty"]=true
	if state.resource_priority.has("barriers_enabled"):
		if not _allows_site_barriers(id,state):return false
		priority_sample["barriers_enabled"]=true
	if state.resource_priority.has("pending_braces"):
		var orders=state.resource_priority.pending_braces
		if not orders is Array or orders.is_empty() or orders.size()>state.cells.size():return false
		var seen:Dictionary={}
		for cell in orders:
			if not cell is Vector2i or seen.has(cell) or not state.cells.get(cell,"") in ["dirt","wall","hard_rock","crystal","ore"] or state.reinforced_walls.has(cell) or cell in state.queued or (state.fog_enabled and not state.revealed.has(cell)):return false
			if state.workers.any(func(w):return w is Dictionary and w.get("state")=="reinforcing" and w.get("target")==cell):return false
			seen[cell]=true
		priority_sample["pending_braces"]=[]
	if state.resource_priority.has("pending_repairs"):
		var orders=state.resource_priority.pending_repairs
		if not orders is Array or orders.is_empty() or orders.size()>state.structures.size():return false
		var seen:Dictionary={}
		for cell in orders:
			if not cell is Vector2i or seen.has(cell) or not state.structures.has(cell) or not state.structures[cell] is Dictionary or not state.structures[cell].get("integrity",100) is int or state.structures[cell].get("integrity",100)>=100 or (state.fog_enabled and not state.revealed.has(cell)):return false
			if state.workers.any(func(w):return w is Dictionary and w.get("state")=="repairing" and w.get("target")==cell):return false
			seen[cell]=true
		priority_sample["pending_repairs"]=[]
	if not _valid_record_optional(state.resource_priority,priority_sample,"paused_jobs",1,7 if old_jobs else 255 if recharge_job else 127 if service_jobs else 15) or state.resource_priority.first not in ["map","crystal","ore"]:
		return false
	if split_jobs and (int(state.resource_priority.get("paused_jobs",0)) & 4)!=0:return false
	if state.oxygen_economy:
		if state.oxygen_capacity <= 0.0 or state.oxygen_remaining < 0.0 or state.oxygen_remaining > state.oxygen_capacity or (state.oxygen_remaining == 0.0 and not state.failed):
			return false
	elif state.oxygen_capacity != -1.0:
		return false
	if state.defense_alert_active and not state.defense_alert_enabled:
		return false
	# Live terrain and nested action records must be safe to access on the first tick.
	if not _valid_stock_ambushes(state) or not _valid_stock_slug(state) or not _valid_carrier(state) or not _valid_parked(state, id) or not _valid_population_slug(state) or not _valid_reinforcement(state) or not _valid_ceiling_hazards(state) or not _valid_batteries(state) or not _valid_records(state,id) or not _valid_workers(defaults, state, id == "t11" or bool(state.resource_priority.get("field_belt",false))) or not _valid_new_state(state) or not _valid_collapse_state(state) or not _valid_assisted_drilling(state):
		return false
	return state.food_seconds >= 2.0 and state.food_seconds <= 3600.0 and state.elapsed_ticks >= -1 and state.elapsed_ticks <= Simulation.MAX_ELAPSED_TICKS and state.crystals >= 0 and state.ore >= 0 and state.studs >= 0 and state.oxygen_remaining >= -1.0 and state._clock >= -0.000001

static func _valid_stock_ambushes(state: Dictionary) -> bool:
	if state.stock_lava_ambushes.size() > 32:
		return false
	var seen := {}
	for entry in state.stock_lava_ambushes:
		if not _valid_record(entry, {"den":NO_CELL,"threshold":1,"warning":1.5,"triggered":false}) or not state.cells.has(entry.den) or seen.has(entry.den) or entry.threshold < 1 or entry.threshold > 10000 or entry.warning < 0.0 or entry.warning > 60.0:
			return false
		seen[entry.den] = true
	return true

static func _valid_assisted_drilling(state: Dictionary) -> bool:
	var claims := {}
	for worker in state.workers:
		if worker.state in ["moving","digging","blasting"]:
			claims[worker.target] = int(claims.get(worker.target,0)) + 1
			if claims[worker.target] > 1 and not state.assisted_drill_work.has(worker.target):
				return false
	for cell in state.assisted_drill_work:
		var ratio: float = state.assisted_drill_work[cell]
		if not Simulation.PcTempo.supports_assisted_hand_drilling(state.work_tempo,state.cells.get(cell,"")) or not state.queued.has(cell) or state.blast_cells.has(cell) or state.reinforced_walls.has(cell) or state.staged_seams.has(cell) or not is_finite(ratio) or ratio < 0.0 or ratio >= 1.0 or (state.fog_enabled and not state.revealed.has(cell)):
			return false
		var faces := {}
		for worker in state.workers:
			if worker.target != cell:
				continue
			var face: Vector2i = worker.cell if worker.path.is_empty() else worker.path.back()
			if worker.vehicle != "" or not worker.state in ["moving","digging"] or (state.strict_tools and not worker.get("tools",[]).has("drill")) or worker.cargo != "" or not worker.cargo_units.is_empty() or (face - Vector2i(cell)).length_squared() != 1 or not state.cells.get(face,"") in ["floor","rubble","base"] or (state.fog_enabled and not state.revealed.has(face)) or faces.has(face) or faces.size() >= 2:
				return false
			faces[face] = true

	return true

static func _valid_stock_slug(state: Dictionary) -> bool:
	var schedule: Dictionary = state.stock_slug
	if schedule.is_empty():
		return true
	if not _valid_record(schedule, {"dens":[],"rng":1,"remaining":0.0,"cadence":1.0,"air_reference":-1.0}) or schedule.dens.is_empty() or schedule.dens.size() > 32:
		return false
	if not _valid_points(schedule.dens, state.cells) or schedule.rng < 1 or schedule.rng >= 2147483647 or schedule.cadence < Simulation.STEP or schedule.cadence > 60.0 or schedule.remaining < 0.0 or schedule.remaining > schedule.cadence or schedule.air_reference < -1.0:
		return false
	var seen := {}
	for den in schedule.dens:
		if seen.has(den) or den == state.population_slug.get("den", NO_CELL):
			return false
		seen[den] = true
	return true

static func _valid_carrier(state: Dictionary) -> bool:
	var start: Vector2i = state.cargo_carrier_cell
	if start != NO_CELL and state.cells.get(start, "") != "water":
		return false
	var found_count := 0
	var launching_docks := {}
	var stowed := {}
	var referenced := {}
	for i in range(state.workers.size()):
		var w: Dictionary = state.workers[i]
		if w.get("state") == "carrier_stowed":
			stowed[i] = true
		if w.get("boarding_vehicle") == "cargo_carrier":
			var dock = w.get("ferry_dock")
			if w.get("state") != "launching" or w.get("vehicle") != "" or not w.get("sailor", false) or w.get("boarding_cell") != dock or w.get("boarding_cost") != Vector2i(0,4) or launching_docks.has(dock) or not _valid_cargo_launch(state,dock,w.get("ferry_home")):
				return false
			launching_docks[dock] = true
		if w.get("vehicle") != "cargo_carrier":
			if w.has("carrier_passenger") or w.has("carrier_foot_passenger"):
				return false
			continue
		if w.get("ferry_dock") == NO_CELL:
			found_count += 1
			if start == NO_CELL or not state.cargo_carrier_recovered or w.get("ferry_home") != NO_CELL:
				return false
		elif not _valid_cargo_launch(state,w.get("ferry_dock"),w.get("ferry_home")):
			return false
		if not w.get("sailor", false) or w.get("state") not in ["idle","direct_move"] or state.cells.get(w.get("cell"),"") != "water":
			return false
		if not w.get("path", null) is Array:
			return false
		var previous: Vector2i = w.cell
		for point in w.path:
			if not point is Vector2i or (Vector2i(point)-previous).length_squared() != 1 or state.cells.get(point,"") != "water":
				return false
			previous = point
		if w.state == "direct_move" and previous != w.get("target"):
			return false
		for slot in ["carrier_passenger", "carrier_foot_passenger"]:
			if not w.has(slot):
				continue
			var ix = w[slot]
			if not ix is int or ix == i or ix < 0 or ix >= state.workers.size() or referenced.has(ix):
				return false
			var passenger: Dictionary = state.workers[ix]
			var vehicle_ok: bool = passenger.get("vehicle") == "" if slot == "carrier_foot_passenger" else passenger.get("vehicle") in Simulation.CARRIER_PAYLOADS
			if not vehicle_ok or passenger.get("cell") != w.cell or passenger.get("pos") != w.get("pos") or passenger.get("cargo") != "" or passenger.get("cargo_units", [null]) != []:
				return false
			referenced[ix] = true
	return found_count == (1 if state.cargo_carrier_recovered else 0) and stowed == referenced

static func _valid_cargo_launch(state: Dictionary, dock, water) -> bool:
	return dock is Vector2i and water is Vector2i and (Vector2i(dock)-Vector2i(water)).length_squared() == 1 and state.structures.get(dock,{}).get("kind","") == "docks" and state.cells.get(water,"") == "water"

static func _valid_vehicle_receipt(state:Dictionary,kind:String,count:int,independent:=false)->bool:
	if independent:return Simulation.INDEPENDENT_VEHICLE_COSTS.has(kind) and count==int(Simulation.INDEPENDENT_VEHICLE_COSTS[kind])
	if state.get("classic_grinder_delivery",false) and kind in ["granite_grinder","chrome_crusher","large_laser_cutter"]:
		return count==int({"granite_grinder":3,"chrome_crusher":5,"large_laser_cutter":4}[kind])
	return count>0 and count<=int(Simulation.RETURNABLE.get(kind,0))

static func stage_mode_valid(kind:String,independent:bool)->bool:
	return independent and Simulation.MOBILE_MINING_RESISTANCE.has(kind)

static func _valid_parked(state: Dictionary, mission_id: String) -> bool:
	if not state.vehicle_parking and state.parked_vehicles.values().any(func(rig):return not rig is Dictionary or rig.get("kind") not in Simulation.WATER_RETURNABLE):
		return false
	if not _mapped_points(state.parked_vehicles, state.cells, TYPE_DICTIONARY):
		return false
	var classic:bool=mission_id=="t07" and state.work_tempo==Simulation.PcTempo.VEHICLE_TRAINING
	var relay:bool=classic or mission_id==Simulation.DrillRelay.ID
	if relay and not Simulation.DrillRelay.valid_state(state,classic):
		return false
	for point in state.parked_vehicles:
		var rig: Dictionary = state.parked_vehicles[point]
		if rig.get("kind") in Simulation.WATER_RETURNABLE:
			var boat_template:Dictionary={"kind":"","upgraded":false,"dock_origin":NO_CELL,"water_paid_crystals":2}
			if rig.has("driver_requested"):
				if rig.driver_requested!=true or state.workers.any(func(w):return w is Dictionary and w.get("state")=="boarding_parked" and w.get("target")==point):return false
				boat_template["driver_requested"]=true
			if not _valid_record(rig,boat_template) or rig.upgraded or rig.water_paid_crystals!=int(Simulation.WATER_RETURNABLE[rig.kind]) or not _valid_cargo_launch(state,rig.dock_origin,point) or (state.fog_enabled and [point,rig.dock_origin].any(func(c):return not state.revealed.has(c))):return false
			var dock:Dictionary=state.structures[rig.dock_origin]
			if dock.has("dock_facing") and rig.dock_origin+dock.dock_facing!=point:return false
			if state.cells.get(rig.dock_origin)!="floor" or state.structures.has(point) or state.construction_sites.has(point) or state.stranded.has(point) or (point==state.cargo_carrier_cell and not state.cargo_carrier_recovered):return false
			for records in [state.structures,state.construction_sites]:
				for other_dock in records:
					var other:Dictionary=records[other_dock]
					if other_dock!=rig.dock_origin and other.has("dock_facing") and other_dock+other.dock_facing==point:return false
			if state.workers.any(func(w):return w is Dictionary and w.get("state")!="evacuated" and (w.get("cell")==point and w.get("vehicle")!="tunnel_scout" or w.get("rapid_berth",NO_CELL)==point or (w.get("ferry_home")==point and (w.get("vehicle") in Simulation.WATER_RETURNABLE or w.has("rapid_berth") or w.get("state")=="launching")) or (w.get("vehicle") in Simulation.WATER_RETURNABLE and w.get("path") is Array and point in w.path))):return false
			continue
		var relay_chrome: bool = relay and rig.get("kind") == "chrome_crusher" and Simulation.DrillRelay.chrome_parked_cell(point,state.cells,classic)
		var template:Dictionary={"kind":"","upgraded":false}
		if rig.has("independent_driver"):
			if not Simulation.INDEPENDENT_VEHICLE_COSTS.has(rig.get("kind","")) or rig.independent_driver!=true or rig.get("vehicle_paid_crystals")!=int(Simulation.INDEPENDENT_VEHICLE_COSTS[rig.kind]):return false
			template["independent_driver"]=true
		if rig.has("progressive_mining"):
			if rig.progressive_mining!=true or not stage_mode_valid(rig.get("kind",""),rig.get("independent_driver",false)):return false
			template["progressive_mining"]=true
		if rig.has("on_super_pad"):
			var pad:Dictionary=state.structures.get(point,{})
			if rig.on_super_pad!=true or not rig.get("independent_driver",false) or rig.get("kind") not in Simulation.INDEPENDENT_SUPER_KINDS or pad.get("kind")!="super_teleport" or not pad.has("super_facing") or (rig.kind in ["chrome_crusher","large_laser_cutter"] and pad.get("level",0)<2):return false
			template["on_super_pad"]=true
		if rig.has("driver_requested"):
			if not (rig.get("kind")=="hover_scout" or rig.get("independent_driver",false)) or rig.driver_requested!=true or (state.fog_enabled and not state.revealed.has(point)):return false
			if state.workers.any(func(w):return w is Dictionary and w.get("state")=="boarding_parked" and w.get("target")==point):return false
			template["driver_requested"]=true
		if rig.has("yaw_deg"):
			if rig.get("kind") not in Simulation.PARK_HEADING_KINDS or not rig.yaw_deg is int or rig.yaw_deg<0 or rig.yaw_deg>=360:return false
			template["yaw_deg"]=0
		var small_engine:bool=(state.get("classic_digger_upgrades",false) and rig.get("kind")=="small_digger") or (state.get("classic_truck_upgrades",false) and rig.get("kind")=="small_truck") or (state.get("classic_hover_upgrades",false) and rig.get("kind")=="hover_scout") or (state.get("classic_dozer_engine",false) and rig.get("kind")=="loader_dozer")
		if rig.has("engine_upgraded"):
			if not (small_engine or (state.get("classic_grinder_delivery",false) and rig.get("kind")=="chrome_crusher" and rig.get("independent_driver",false))) or rig.engine_upgraded!=true:return false
			template["engine_upgraded"]=true
		if rig.has("vehicle_scanner"):
			if not (small_engine or (state.get("classic_truck_upgrades",false) and rig.get("kind")=="granite_grinder") or (state.get("classic_dozer_upgrades",false) and rig.get("kind")=="loader_dozer")) or rig.vehicle_scanner!=true:return false
			template["vehicle_scanner"]=true
		if rig.has("crusher_pulses"):
			if rig.get("kind") not in ["chrome_crusher","large_laser_cutter","small_laser_cutter"] or not rig.get("independent_driver",false) or not rig.crusher_pulses is int or rig.crusher_pulses<0 or rig.crusher_pulses>(1 if rig.get("kind")=="small_laser_cutter" else 3) or rig.get("on_super_pad",false):return false
			template["crusher_pulses"]=0
		if rig.has("cutter_scanner"):
			if rig.get("kind")!="large_laser_cutter" or not rig.get("independent_driver",false) or rig.cutter_scanner!=true or rig.get("on_super_pad",false):return false
			template["cutter_scanner"]=true
		var independent_laser:bool=rig.get("kind") in ["chrome_crusher","large_laser_cutter","small_laser_cutter"] and rig.get("independent_driver",false)
		if not _valid_record_optional(rig, template, "vehicle_paid_crystals", 1, 5) or (rig.kind not in Simulation.PARKABLE and not relay_chrome and not independent_laser) or state.cells[point] not in ["floor","rubble"] or (state.structures.has(point) and not rig.get("on_super_pad",false)) or state.construction_sites.has(point):
			return false
		if rig.has("vehicle_paid_crystals") and not _valid_vehicle_receipt(state,rig.kind,rig.vehicle_paid_crystals,rig.get("independent_driver",false)):
			return false
		if rig.upgraded and rig.kind not in Simulation.VEHICLE_DRILL_KIT_KINDS and not (state.get("classic_dozer_cargo",false) and rig.kind=="loader_dozer") and not (rig.kind=="large_laser_cutter" and rig.get("progressive_mining",false)):
			return false
	return true

static func _valid_population_slug(state: Dictionary) -> bool:
	var scheduler: Dictionary = state.population_slug
	if scheduler.is_empty():
		return true
	return _valid_record(scheduler, {"den":NO_CELL,"rng":1,"remaining":0.0,"cadence":1.0}) and state.cells.has(scheduler.den) and scheduler.rng >= 1 and scheduler.rng < 2147483647 and scheduler.cadence >= Simulation.STEP and scheduler.remaining >= 0.0 and scheduler.remaining <= scheduler.cadence

static func _valid_reinforcement(state: Dictionary) -> bool:
	var order: Dictionary = state.pending_reinforcement
	if order.is_empty():
		return true
	return state.reinforcements_enabled and _valid_record(order, {"cell": NO_CELL, "remaining": 0.0}) and order.remaining >= 0.0 and order.remaining <= 1.2 and state.cells.has(order.cell)

static func _valid_ceiling_hazards(state: Dictionary) -> bool:
	if not _mapped_points(state.ceiling_hazards, state.cells, TYPE_DICTIONARY):
		return false
	var record := {"remaining":0.0,"warning":false,"warning_seconds":1.0,"done":false,"support":NO_CELL,"damage":0}
	for cell in state.ceiling_hazards:
		var hazard: Dictionary = state.ceiling_hazards[cell]
		if not _valid_record(hazard, record) or hazard.remaining < 0.0 or hazard.warning_seconds < Simulation.STEP or hazard.damage < 0 or hazard.damage > 100:
			return false
		if hazard.support != NO_CELL and (not state.cells.has(hazard.support) or (Vector2i(cell) - Vector2i(hazard.support)).length_squared() != 1):
			return false
		if hazard.warning and (hazard.done or hazard.remaining > hazard.warning_seconds):
			return false
	return true

# Saved presentation history cannot disclose unrevealed terrain or claim
# a liquid on a land tile. A connected basin must still be coherent.
static func _valid_liquid_flow(flow,state:Dictionary)->bool:
	if not flow is Dictionary or flow.is_empty() or flow.size()>state.cells.size():return false
	var visible:Dictionary={}
	for cell in state.cells:
		if state.cells[cell] in LiquidCurrents.LIQUIDS and (not state.fog_enabled or bool(state.revealed.get(cell,false))):visible[cell]=state.cells[cell]
	if visible.size()!=flow.size():return false
	for cell in flow:
		var record=flow[cell]
		if not cell is Vector2i or not visible.has(cell) or not record is Dictionary or record.size()!=3:return false
		if record.get("kind")!=visible[cell] or not record.get("heading") is int or record.heading<0 or record.heading>=LiquidCurrents.BEARINGS or not record.get("stable") is bool:return false
	return LiquidCurrents.solve(visible,flow)==flow

# Optional bounded visual metadata. It cannot change a mission's state,
# supply power, invent a machine on an unrevealed tile, or carry objects.
static func _valid_industrial_motion(history,state:Dictionary)->bool:
	if not history is Dictionary or history.is_empty() or history.size()>state.structures.size():return false
	var speeds:={"tool_store":4.6,"power_station":2.45,"support_station":7.7}
	for c in history:
		if not c is Vector2i or not state.structures.has(c) or (state.fog_enabled and not state.revealed.get(c,false)):return false
		var record=history[c];var actual=state.structures[c]
		if not record is Dictionary or record.size()!=5 or not actual is Dictionary:return false
		if not record.get("kind") is String or not speeds.has(record.kind) or actual.get("kind")!=record.kind or actual.has("full_power_facing"):return false
		if not record.get("powered") is bool or record.powered!=actual.get("powered",false):return false
		for field in ["radians","velocity","vapor_time"]:
			if not record.get(field) is float or not is_finite(record[field]) or record[field]<0.:return false
		if record.radians>=TAU or record.velocity>speeds[record.kind] or record.vapor_time>=2.4:return false
		if record.kind!="support_station" and record.vapor_time!=0.:return false
	return true

static func _valid_batteries(state: Dictionary) -> bool:
	if state.discharged_crystals < 0 or state.charge_seconds < Simulation.STEP or state.recharge_seconds < Simulation.STEP:
		return false
	if not state.battery_mode and (not state.station_charge.is_empty() or not state.spent_at_station.is_empty() or not state.recharge_cells.is_empty()):
		return false
	if not _valid_points(state.recharge_cells, state.cells) or not _mapped_points(state.station_charge, state.cells, TYPE_FLOAT):
		return false
	for cell in state.recharge_cells:
		if not state.cells[cell] in ["floor", "rubble"] or state.structures.has(cell):
			return false
	if not _mapped_points(state.spent_at_station, state.cells, TYPE_INT):
		return false
	for cell in state.spent_at_station:
		if state.structures.get(cell, {}).get("kind", "") != "power_station" or state.spent_at_station[cell] < 1:
			return false
	for cell in state.station_charge:
		if state.structures.get(cell, {}).get("kind", "") != "power_station" or state.station_charge[cell] <= 0.0 or state.station_charge[cell] > state.charge_seconds:
			return false
	return true

static func _valid_new_state(state: Dictionary) -> bool:
	if not _mapped_points(state.reinforced_walls, state.cells, TYPE_BOOL):
		return false
	for p in state.reinforced_walls:
		if not state.reinforced_walls[p] or not state.cells[p] in ["dirt","wall", "hard_rock", "crystal", "ore"]:
			return false
	if state._slug_drain_seconds < Simulation.STEP:
		return false
	if state.recovered_hq and state.hq_cell == NO_CELL:
		return false
	if not _mapped_points(state.slug_drains, state.structures, TYPE_FLOAT):
		return false
	for p in state.slug_drains:
		if state.slug_drains[p] <= 0.0 or state.structures[p].kind in ["tool_store", "energy_fence"]:
			return false
	return true

static func _valid_collapse_state(state: Dictionary) -> bool:
	var terrain: Dictionary = state.cells
	if not _mapped_points(state.rubble_depth, terrain, TYPE_INT) or not _mapped_points(state.collapse_sources, terrain, TYPE_DICTIONARY):
		return false
	for cell in state.rubble_depth:
		var depth: int = state.rubble_depth[cell]
		if terrain[cell] != "rubble" or depth < 1 or depth > 3:
			return false
	var record := {"target": NO_CELL, "remaining": 0.0, "interval": 0.0, "bursts": 0, "warning": false}
	for cell in state.collapse_sources:
		var hazard: Dictionary = state.collapse_sources[cell]
		if not _valid_record_optional(hazard, record, "damage", 1, 100) or not terrain[cell] in ["dirt","wall", "hard_rock", "crystal", "ore"]:
			return false
		if not terrain.has(hazard.target) or cell == hazard.target or (cell - hazard.target).length_squared() > 2:
			return false
		if hazard.interval < 1.05 or hazard.remaining < 0.0 or hazard.bursts < 0:
			return false
		if hazard.warning and (hazard.remaining > 1.0 or hazard.bursts < 1):
			return false
	return true

static func _uses_plant_footprint(state: Dictionary) -> bool:
	for key in ["structures", "construction_sites"]:
		var records = state.get(key)
		if records is Dictionary and records.values().any(func(record): return record is Dictionary and record.has("plant_facing")):
			return true
	return false

static func _valid_plant_footprints(state: Dictionary) -> bool:
	var blocked := {}
	for records in [state.structures, state.construction_sites]:
		for entry in records:
			var r: Dictionary = records[entry]
			if not r.has("plant_facing"):
				continue
			var facing: Vector2i = r.plant_facing
			if not state.classic_power or not state.staged_build or state.battery_mode or r.kind != "power_station" or not Simulation.DIRECTIONS.has(facing):
				return false
			if state.cells.get(entry) != "floor" or state.roads.has(entry):
				return false
			if records == state.construction_sites and (state.structures.has(entry) or r.ore != 12 or r.crystals != 2 or r.total != 14):
				return false
			for p in Simulation.experimental_plant_body(entry, facing):
				if blocked.has(p) or state.cells.get(p) != "floor" or state.roads.has(p) or state.structures.has(p) or state.construction_sites.has(p) or state.piles.has(p) or state.parked_vehicles.has(p) or state.recharge_cells.has(p) or (state.fog_enabled and not state.revealed.has(p)):
					return false
				blocked[p] = true
	if not blocked.is_empty():
		for w in state.workers:
			if not w is Dictionary or not w.get("path") is Array:
				return false
			if w.get("state") != "evacuated" and w.get("vehicle") != "tunnel_scout" and (blocked.has(w.get("cell")) or w.path.any(func(p): return blocked.has(p))):
				return false
	return true

static func _uses_geo_footprint(state: Dictionary) -> bool:
	for key in ["structures", "construction_sites"]:
		var records = state.get(key)
		if records is Dictionary and records.values().any(func(record): return record is Dictionary and record.has("geo_facing")):
			return true
	return false

static func _valid_geo_footprints(state: Dictionary) -> bool:
	var claimed := {}
	var plant := Simulation.experimental_plant_body_owners(state.structures,state.construction_sites)
	for records in [state.structures, state.construction_sites]:
		for anchor in records:
			var r: Dictionary = records[anchor]
			if not r.has("geo_facing"):
				continue
			if r.kind != "geological_center" or not Simulation.DIRECTIONS.has(r.geo_facing):
				return false
			var front: Vector2i = anchor + r.geo_facing
			if state.cells.get(anchor) != "floor" or state.cells.get(front) != "floor" or claimed.has(front) or plant.has(front) or plant.has(anchor) or state.roads.has(anchor) or state.roads.has(front) or state.structures.has(front) or state.construction_sites.has(front) or state.parked_vehicles.has(front) or state.recharge_cells.has(front) or state.stranded.has(front) or state.piles.has(front) or state._erosion_cells.has(front) or state.ceiling_hazards.has(front) or (state.fog_enabled and (not state.revealed.has(anchor) or not state.revealed.has(front))):
				return false
			if records == state.construction_sites and (state.structures.has(anchor) or r.crystals != 3 or (r.ore != 15 and not (r.ore == 0 and r.get("studs",0) == 3))):
				return false
			claimed[front] = anchor
	return true

static func _uses_refinery_footprint(state: Dictionary) -> bool:
	for key in ["structures","construction_sites"]:
		var records = state.get(key)
		if records is Dictionary and records.values().any(func(record): return record is Dictionary and record.has("refinery_facing")):
			return true
	return false

static func _valid_refinery_footprints(state: Dictionary) -> bool:
	var claimed := {}
	var plant := Simulation.experimental_plant_body_owners(state.structures,state.construction_sites)
	var geo := Simulation.geology_apron_owners(state.structures,state.construction_sites)
	for records in [state.structures,state.construction_sites]:
		for anchor in records:
			var r: Dictionary = records[anchor]
			if not r.has("refinery_facing"): continue
			if r.kind!="ore_refinery" or not Simulation.DIRECTIONS.has(r.refinery_facing):
				return false
			var front:Vector2i=anchor+r.refinery_facing
			var rear:Vector2i=anchor-r.refinery_facing
			if state.cells.get(anchor)!="floor" or state.cells.get(rear)!="floor" or not state.roads.has(front) or state.roads.has(anchor) or state.roads.has(rear) or claimed.has(rear) or plant.has(rear) or plant.has(anchor) or geo.has(rear) or geo.has(anchor) or state.structures.has(rear) or state.construction_sites.has(rear) or state.piles.has(rear) or state.recharge_cells.has(rear) or state.parked_vehicles.has(rear) or state.stranded.has(rear) or state._erosion_cells.has(rear) or state._erosion_cells.has(front) or state.ceiling_hazards.has(rear) or rear==state._landslide_cell or state.collapse_sources.values().any(func(h): return h is Dictionary and h.get("target")==rear) or (state.fog_enabled and [front,anchor,rear].any(func(p): return not state.revealed.has(p))):
				return false
			if records==state.construction_sites and (state.structures.has(anchor) or r.ore!=20 or r.crystals!=3 or r.total!=23):
				return false
			claimed[rear]=anchor
	for w in state.workers:
		if not w is Dictionary or not w.get("path") is Array: return false
		if w.get("state")!="evacuated" and w.get("vehicle")!="tunnel_scout" and (claimed.has(w.get("cell")) or w.path.any(func(p): return claimed.has(p))):
			return false
	return true

static func _uses_super_footprint(state:Dictionary) -> bool:
	for key in ["structures","construction_sites"]:
		var records=state.get(key)
		if records is Dictionary and records.values().any(func(r):return r is Dictionary and r.has("super_facing")): return true
	return false

static func _valid_super_footprints(state:Dictionary) -> bool:
	var claimed:Dictionary={}
	var plant:=Simulation.experimental_plant_body_owners(state.structures,state.construction_sites)
	var refinery:=Simulation.refinery_back_owners(state.structures,state.construction_sites)
	for records in [state.structures,state.construction_sites]:
		for anchor in records:
			var r:Dictionary=records[anchor]
			if r.has("geo_facing"): claimed[anchor+r.geo_facing]=anchor
	for records in [state.structures,state.construction_sites]:
		for anchor in records:
			var r:Dictionary=records[anchor]
			if not r.has("super_facing"): continue
			if r.kind!="super_teleport" or not Simulation.DIRECTIONS.has(r.super_facing): return false
			var side:Vector2i=anchor+Simulation.super_side(r.super_facing)
			var front:Vector2i=anchor+r.super_facing
			var second:Vector2i=side+r.super_facing
			if [anchor,side].any(func(p):return state.cells.get(p)!="floor" or state.roads.has(p) or state.piles.has(p) or plant.has(p) or refinery.has(p) or claimed.has(p) or state._erosion_cells.has(p)): return false
			if not state.roads.has(front) or not state.roads.has(second) or state.structures.has(side) or state.construction_sites.has(side) or state.parked_vehicles.has(side) or state.recharge_cells.has(side) or state.stranded.has(side) or state.ceiling_hazards.has(side) or side==state._landslide_cell: return false
			if state.fog_enabled and [anchor,side,front,second].any(func(p):return not state.revealed.has(p)): return false
			if records==state.construction_sites and (state.structures.has(anchor) or r.ore!=20 or r.crystals!=2 or r.total!=22): return false
			claimed[side]=anchor
	return true

static func _uses_workshop_footprint(state:Dictionary) -> bool:
	for key in ["structures","construction_sites"]:
		var records=state.get(key)
		if records is Dictionary and records.values().any(func(r):return r is Dictionary and r.has("workshop_facing")): return true
	return false

static func _valid_workshop_footprints(state:Dictionary) -> bool:
	var bays:Dictionary={}
	for records in [state.structures,state.construction_sites]:
		for anchor in records:
			var r:Dictionary=records[anchor]
			if not r.has("workshop_facing"): continue
			if r.kind!="upgrade_station" or not Simulation.DIRECTIONS.has(r.workshop_facing): return false
			var bay:Vector2i=anchor+r.workshop_facing
			if state.cells.get(anchor)!="floor" or state.cells.get(bay)!="floor" or not state.roads.has(bay) or bays.has(bay) or state.parked_vehicles.has(bay) or state._erosion_cells.has(bay) or state.structures.has(bay) or state.construction_sites.has(bay): return false
			if state.fog_enabled and [anchor,bay].any(func(p):return not state.revealed.has(p)): return false
			if records==state.construction_sites and (r.ore!=20 or r.crystals!=3 or r.total!=23): return false
			bays[bay]=anchor
	return true

static func _uses_water_receipt(state:Dictionary)->bool:
	var crew=state.get("workers")
	return crew is Array and crew.any(func(w):return w is Dictionary and w.has("water_paid_crystals"))

static func _uses_optional_dock(state:Dictionary)->bool:
	if state.get("docks_footprint_enabled",false):return false
	for key in ["structures","construction_sites"]:
		var records=state.get(key)
		if records is Dictionary and records.values().any(func(r):return r is Dictionary and r.has("dock_facing")):return true
	return false

static func _uses_full_pad(state:Dictionary)->bool:
	for key in ["structures","construction_sites"]:
		var records=state.get(key)
		if records is Dictionary and records.values().any(func(r):return r is Dictionary and (r.has("pad_facing") or r.has("support_facing"))): return true
	return false

static func _valid_full_pad(state:Dictionary)->bool:
	var seen_fronts:Dictionary={}
	var pad_fronts:=Simulation.pad_entrances(state.structures,state.construction_sites)
	for records in [state.structures,state.construction_sites]:
		for cell in records:
			var r:Dictionary=records[cell]
			if not r.has("pad_facing") and not r.has("support_facing"):continue
			var support:bool=r.has("support_facing")
			var facing=r.get("support_facing",r.get("pad_facing"))
			if r.kind!=("support_station" if support else "teleport_pad") or (support and r.has("pad_facing")) or not Simulation.DIRECTIONS.has(facing):return false
			var front:Vector2i=cell+facing
			if state.cells.get(cell)!="floor" or state.cells.get(front)!="floor" or state.roads.has(cell) or not state.roads.has(front) or seen_fronts.has(front) or state.parked_vehicles.has(front): return false
			seen_fronts[front]=true
			for others in [state.structures,state.construction_sites]:
				for p in others:
					if p+others[p].get("workshop_facing",Vector2i.ZERO)==front and others[p].has("workshop_facing"):return false
			if state.fog_enabled and [cell,front].any(func(p):return not state.revealed.has(p)):return false
			if [cell,front].any(func(p):return state._erosion_cells.has(p)):return false
			if records==state.construction_sites:
				var ore:=15 if support else 8 if state.classic_power else Simulation.BUILD_ORE
				var crystals:=3 if support else 0 if state.classic_power else Simulation.BUILD_CRYSTALS
				var studs:=int(r.get("studs",0))
				if r.crystals!=crystals:return false
				if support and studs==3:
					if r.ore!=0 or r.total!=3+crystals:return false
				elif r.ore!=ore or r.total!=ore+crystals or studs!=0:return false
	for w in state.workers:
		if not w is Dictionary or not w.get("cell") is Vector2i or not w.get("path") is Array:return false
		if w.get("vehicle","") in ["tunnel_scout","rapid_rider","cargo_carrier"] or w.get("state","")=="evacuated":continue
		var previous:Vector2i=w.cell
		for point in w.path:
			if not point is Vector2i or not Simulation._pad_edge_allowed(pad_fronts,previous,point):return false
			previous=point
	return true

static func _uses_full_power(state:Dictionary)->bool:
	for key in ["structures","construction_sites"]:
		var records=state.get(key)
		if records is Dictionary and records.values().any(func(r):return r is Dictionary and r.has("full_power_facing")): return true
	return false

static func _valid_full_power(state:Dictionary)->bool:
	var blocked:Dictionary={}
	var refinery:=Simulation.refinery_back_owners(state.structures,state.construction_sites)
	var geo:=Simulation.geology_apron_owners(state.structures,state.construction_sites)
	for records in [state.structures,state.construction_sites]:
		for anchor in records:
			var r:Dictionary=records[anchor]
			if r.has("plant_facing"):
				for p in Simulation.experimental_plant_body(anchor,r.plant_facing): blocked[p]=anchor
	for records in [state.structures,state.construction_sites]:
		for anchor in records:
			var r:Dictionary=records[anchor]
			if not r.has("full_power_facing"): continue
			if r.kind!="power_station" or not Simulation.DIRECTIONS.has(r.full_power_facing):return false
			var front:Vector2i=anchor+r.full_power_facing
			var side:Vector2i=anchor+Simulation.super_side(r.full_power_facing)
			if [anchor,side].any(func(p):return state.cells.get(p)!="floor" or state.roads.has(p) or geo.has(p) or refinery.has(p) or blocked.has(p) or state._erosion_cells.has(p)):return false
			if not state.roads.has(front) or state.structures.has(side) or state.construction_sites.has(side) or state.piles.has(side) or state.parked_vehicles.has(side) or state.recharge_cells.has(side) or state.stranded.has(side):return false
			if state.fog_enabled and [anchor,side,front].any(func(p):return not state.revealed.has(p)):return false
			if records==state.construction_sites:
				var cost:=12 if state.classic_power else Simulation.BUILD_ORE
				var crystals:=2 if state.classic_power else Simulation.BUILD_CRYSTALS
				if r.ore!=cost or r.crystals!=crystals or r.total!=cost+crystals:return false
			blocked[side]=anchor
	for w in state.workers:
		if not w is Dictionary or not w.get("path") is Array:return false
		if w.get("state")!="evacuated" and w.get("vehicle")!="tunnel_scout" and (blocked.has(w.get("cell")) or w.path.any(func(p):return blocked.has(p))):return false
	return true

static func _allows_site_barriers(id:String,state:Dictionary)->bool:
	return (id=="t03" and state.require_building==Simulation.TRAINING_POWER_UPGRADE_GOAL) or (id=="m02" and state.classic_power and state.staged_build and state.require_building=="power_station")

static func _valid_records(state: Dictionary, mission_id: String) -> bool:
	var cells: Dictionary = state.cells
	if not _mapped_points(state.structures, cells, TYPE_DICTIONARY) or not state.structures.has(state.base):
		return false
	var structure_template := {"kind": "", "powered": false, "level": 1}
	for entry in state.structures.values():
		var expected := structure_template
		if entry.has("auto_refine") or entry.has("auto_refine_ore"):
			expected = structure_template.duplicate()
			if entry.has("auto_refine"):
				expected["auto_refine"] = false
			if entry.has("auto_refine_ore"):
				expected["auto_refine_ore"] = 0
		if entry.has("mining_pulses"):
			if not entry.mining_pulses is int or entry.mining_pulses < 0:
				return false
			expected = structure_template.duplicate()
			expected["mining_pulses"] = 0
		if entry.has("manual_off"):
			expected = expected.duplicate()
			expected["manual_off"] = false
		if entry.has("dock_facing"):
			expected = expected.duplicate()
			expected["dock_facing"] = Vector2i.ZERO
		if entry.has("pad_facing"):
			expected=expected.duplicate()
			expected["pad_facing"]=Vector2i.ZERO
		if entry.has("support_facing"):
			expected=expected.duplicate()
			expected["support_facing"]=Vector2i.ZERO
		if entry.has("full_power_facing"):
			expected=expected.duplicate()
			expected["full_power_facing"]=Vector2i.ZERO
		if entry.has("plant_facing"):
			expected = expected.duplicate()
			expected["plant_facing"] = Vector2i.ZERO
		if entry.has("geo_facing"):
			expected = expected.duplicate()
			expected["geo_facing"] = Vector2i.ZERO
		if entry.has("workshop_facing"):
			expected=expected.duplicate()
			expected["workshop_facing"]=Vector2i.ZERO
		if entry.has("super_facing"):
			expected = expected.duplicate()
			expected["super_facing"] = Vector2i.ZERO
		if entry.has("refinery_facing"):
			expected = expected.duplicate()
			expected["refinery_facing"] = Vector2i.ZERO
		if entry.has("building_paid"):
			var field:bool=state.resource_priority.get("field_building_return",false)
			var terms:Vector2i=Simulation.field_building_return_terms(entry.get("kind",""),entry) if field else Simulation.building_return_terms(entry.get("kind",""),state.get("classic_power",false))
			if not (state.get("classic_building_return",false) or field) or not entry.building_paid is Vector2i or entry.building_paid==Vector2i.ZERO or entry.building_paid!=terms:return false
			expected=expected.duplicate()
			expected["building_paid"]=Vector2i.ZERO
		if not _valid_record_optional(entry, expected, "integrity", 20, 100) or entry.level < 1 or not (entry.kind == "tool_store" or Simulation.BUILDINGS.has(entry.kind)):
			return false
		if entry.has("manual_off") and (entry.kind in ["tool_store","power_station"] or (entry.manual_off and entry.powered)):
			return false
		if entry.has("auto_refine") or entry.has("auto_refine_ore"):
			var buffered: int = entry.get("auto_refine_ore",0)
			if entry.kind != "ore_refinery" or buffered < 0 or buffered > maxi(2, 6-entry.level):
				return false
		if entry.kind == "mining_laser" and entry.level > 2:
			return false
		if entry.has("mining_pulses") and (entry.kind != "mining_laser" or entry.mining_pulses > (3 if entry.level >= 2 else 1)):
			return false
	if state.structures[state.base].kind != "tool_store":
		return false
	for cell in state.structures:
		var refinery: Dictionary = state.structures[cell]
		if refinery.kind != "ore_refinery":
			continue
		var buffered := int(refinery.get("auto_refine_ore",0))
		var inbound: int = state.workers.filter(func(w): return w.get("target") == cell and w.get("state") == "auto_refine_deliver").size()
		var casting: int = state.workers.filter(func(w): return w.get("target") == cell and w.get("state") == "auto_refine_cast").size()
		var recipe := maxi(2, 6-int(refinery.level))
		if buffered + inbound > recipe or casting > 1 or (buffered == recipe) != (casting == 1):
			return false
	if not _mapped_points(state.construction_sites, cells, TYPE_DICTIONARY) or not _mapped_points(state.piles, cells, TYPE_DICTIONARY):
		return false
	for site_cell in state.construction_sites:
		var entry:Dictionary=state.construction_sites[site_cell]
		var expected := {"kind": "", "delivered": 0, "total": 0, "ore": 0, "crystals": 0}
		if entry.has("pad_facing"):
			expected=expected.duplicate()
			expected["pad_facing"]=Vector2i.ZERO
		if entry.has("support_facing"):
			expected=expected.duplicate()
			expected["support_facing"]=Vector2i.ZERO
		if entry.has("full_power_facing"):
			expected=expected.duplicate()
			expected["full_power_facing"]=Vector2i.ZERO
		if entry.has("plant_facing"):
			expected["plant_facing"] = Vector2i.ZERO
		if entry.has("dock_facing"):
			expected["dock_facing"] = Vector2i.ZERO
		if entry.has("geo_facing"):
			expected["geo_facing"] = Vector2i.ZERO
		if entry.has("workshop_facing"):
			expected=expected.duplicate()
			expected["workshop_facing"]=Vector2i.ZERO
		if entry.has("super_facing"):
			expected = expected.duplicate()
			expected["super_facing"] = Vector2i.ZERO
		if entry.has("refinery_facing"):
			expected["refinery_facing"] = Vector2i.ZERO
		if entry.has("barriers_placed"):
			var placed:Variant=entry.barriers_placed
			if not _allows_site_barriers(mission_id,state) or not entry.get("kind") in ["teleport_pad","power_station"] 					or not placed is int or placed<0 or placed>Simulation.CONSTRUCTION_BARRIER_COUNT 					or (placed<Simulation.CONSTRUCTION_BARRIER_COUNT and entry.get("delivered")!=0):
				return false
			if placed<Simulation.CONSTRUCTION_BARRIER_COUNT:
				var assigned:int=state.workers.filter(func(w):return w is Dictionary and w.get("supply_site")==site_cell).size()
				if assigned>Simulation.CONSTRUCTION_BARRIER_COUNT-int(placed):return false
			expected["barriers_placed"]=0
		if not _valid_record_optional(entry, expected, "studs", 3, 3):
			return false
		if entry.has("studs") and ((entry.kind not in ["geological_center","mining_laser"] and not (entry.kind=="support_station" and entry.has("support_facing"))) or entry.ore != 0 or entry.crystals != (1 if entry.kind == "mining_laser" else 3)):
			return false
		if not (entry.kind == "road" or Simulation.BUILDINGS.has(entry.kind)) or entry.ore < 0 or entry.crystals < 0 \
				or entry.total != entry.ore + entry.crystals + int(entry.get("studs",0)) or entry.delivered < 0 or entry.delivered >= entry.total:
			return false
	if _uses_plant_footprint(state) and not _valid_plant_footprints(state):
		return false
	if _uses_geo_footprint(state) and not _valid_geo_footprints(state):
		return false
	if _uses_refinery_footprint(state) and not _valid_refinery_footprints(state):
		return false
	if _uses_super_footprint(state) and not _valid_super_footprints(state): return false
	if _uses_workshop_footprint(state) and not _valid_workshop_footprints(state): return false
	if _uses_full_power(state) and not _valid_full_power(state):return false
	if _uses_full_pad(state) and not _valid_full_pad(state):return false
	var dock_berths := {}
	for records in [state.structures, state.construction_sites]:
		for cell in records:
			var entry: Dictionary = records[cell]
			if not entry.has("dock_facing"):
				continue
			if entry.kind != "docks" or not Simulation.DIRECTIONS.has(entry.dock_facing):
				return false
			var land: Vector2i = cell - entry.dock_facing
			var berth: Vector2i = cell + entry.dock_facing
			if not state.roads.has(land) or state.cells.get(cell) != "floor" or state.cells.get(berth) != "water" or dock_berths.has(berth) or state.roads.has(cell):
				return false
			if not state.docks_footprint_enabled:
				if state.parked_vehicles.has(land) or state._erosion_cells.has(land) or state._erosion_cells.has(cell) or (state.fog_enabled and [cell,land,berth].any(func(p):return not state.revealed.has(p))):return false
			if records == state.construction_sites and (state.structures.has(cell) or entry.ore != 8 or entry.crystals != 1):
				return false
			dock_berths[berth] = true
	if _uses_optional_dock(state):
		var dock_fronts:=Simulation.dock_entrances(state.structures,state.construction_sites)
		for w in state.workers:
			if not w is Dictionary or not w.get("cell") is Vector2i or not w.get("path") is Array:return false
			if w.get("vehicle","") in ["tunnel_scout","rapid_rider","cargo_carrier"] or w.get("state","") in ["evacuated","carrier_stowed"]:continue
			var previous:Vector2i=w.cell
			for point in w.path:
				if not point is Vector2i or not Simulation._pad_edge_allowed(dock_fronts,previous,point):return false
				previous=point
			if w.get("state","")=="training_sailor" and dock_fronts.has(w.get("target")) and previous!=dock_fronts[w.target]:return false
	for entry in state.piles.values():
		if not _valid_record_optional(entry, {"ore": 0, "crystal": 0}, "return_crystal", 1, 5) or entry.ore < 0 or entry.crystal < 0 or int(entry.get("return_crystal",0)) > entry.crystal:
			return false
	var monster_template := {"kind": "", "den": NO_CELL, "cell": NO_CELL, "pos": Vector2.ZERO,
		"state": "", "warning": 0.0, "repelled": false, "next": NO_CELL}
	var stamping_cells:Dictionary={}
	for monster in state.monsters:
		var expected := monster_template
		if monster.has("sonic_retreat"):
			expected = monster_template.duplicate()
			expected["sonic_retreat"] = 0.0
		if monster.has("defense_frozen") or monster.has("defense_cooldown"):
			expected = expected.duplicate()
			if monster.has("defense_frozen"):
				expected["defense_frozen"] = 0.0
			if monster.has("defense_cooldown"):
				expected["defense_cooldown"] = 0.0
		if monster.has("follow_worker") or monster.has("follow_remaining"):
			if not state.get("classic_bat_panic",false) or monster.get("kind")!="bat" or monster.get("state") not in ["roaming","retreating"] or not monster.get("follow_worker") is int or not monster.get("follow_remaining") is float or monster.follow_worker<0 or monster.follow_worker>=state.workers.size() or monster.follow_remaining<=0.0 or monster.follow_remaining>Simulation.BAT_FOLLOW_SECONDS:return false
			expected=expected.duplicate()
			expected["follow_worker"]=0
			expected["follow_remaining"]=0.0
		if monster.has("ice_loose_target"):
			if not state.get("classic_ice_drop",false) or monster.get("kind")!="ice" or monster.get("state")!="roaming" or not monster.ice_loose_target is Vector2i or not cells.has(monster.ice_loose_target) or not state.piles.has(monster.ice_loose_target) or int(state.piles[monster.ice_loose_target].get("crystal",0))<1:return false
			expected=expected.duplicate()
			expected["ice_loose_target"]=NO_CELL
		if monster.has("ice_meal_remaining"):
			if not state.get("classic_ice_meal",false) or monster.get("kind")!="ice" or monster.get("state")!="retreating" or monster.has("ice_loose_target") or not monster.ice_meal_remaining is float or monster.ice_meal_remaining<=0.0 or monster.ice_meal_remaining>Simulation.ICE_MEAL_SECONDS or monster.get("next")!=NO_CELL:return false
			expected=expected.duplicate()
			expected["ice_meal_remaining"]=0.0
		if monster.has("rock_meal_remaining") or monster.has("rock_meal_heading"):
			if not state.get("classic_rock_meal",false) or monster.get("kind")!="rock" or monster.get("state")!="retreating" or monster.get("repelled",false) or not monster.get("rock_meal_remaining") is float or not monster.get("rock_meal_heading") is Vector2i or absi(monster.rock_meal_heading.x)+absi(monster.rock_meal_heading.y)!=1 or monster.rock_meal_remaining<=0.0 or monster.rock_meal_remaining>Simulation.ICE_MEAL_SECONDS or monster.get("next")!=NO_CELL:return false
			expected=expected.duplicate()
			expected["rock_meal_remaining"]=0.0
			expected["rock_meal_heading"]=Vector2i.ZERO
		if monster.has("lava_meal_remaining") or monster.has("lava_meal_heading"):
			if not state.get("classic_lava_meal",false) or monster.get("kind")!="lava" or monster.get("state")!="retreating" or monster.get("repelled",false) or not monster.get("lava_meal_remaining") is float or not monster.get("lava_meal_heading") is Vector2i or absi(monster.lava_meal_heading.x)+absi(monster.lava_meal_heading.y)!=1 or monster.lava_meal_remaining<=0.0 or monster.lava_meal_remaining>Simulation.ICE_MEAL_SECONDS or monster.get("next")!=NO_CELL:return false
			expected=expected.duplicate()
			expected["lava_meal_remaining"]=0.0
			expected["lava_meal_heading"]=Vector2i.ZERO
		if monster.has("store_strike_remaining") or monster.has("store_strike_outward"):
			if not state.get("classic_store_strike",false) or monster.get("kind")!="rock" or monster.get("state")!="retreating" or monster.get("repelled",false) or not monster.get("store_strike_remaining") is float or not is_finite(monster.store_strike_remaining) or monster.store_strike_remaining<=0. or monster.store_strike_remaining>Simulation.ROCK_STORE_STRIKE_SECONDS or not monster.get("store_strike_outward") is Vector2i or absi(monster.store_strike_outward.x)+absi(monster.store_strike_outward.y)!=1 or monster.get("cell")!=state.base or monster.get("pos")!=Vector2(state.base) or monster.get("next")!=NO_CELL:return false
			if state.structures.get(state.base,{}).get("kind","")!="tool_store" or not cells.get(state.base+monster.store_strike_outward,"") in ["floor","rubble","base"]:return false
			expected=expected.duplicate()
			expected["store_strike_remaining"]=0.
			expected["store_strike_outward"]=Vector2i.ZERO
		if monster.has("emerge_wall"):
			if state.get("rock_wall_emergence")!="triggered" or monster.get("kind")!="rock" or monster.get("emerge_wall")!=Simulation.ROCK_EMERGE_WALL or monster.get("den")!=Simulation.ROCK_EMERGE_LANDING:return false
			if monster.get("state")=="warning":
				if not monster.get("warning") is float or not is_finite(monster.warning) or monster.warning<=0. or monster.warning>Simulation.ROCK_EMERGE_SECONDS or monster.get("pos")!=Vector2(Simulation.ROCK_EMERGE_LANDING) or monster.get("cell")!=Simulation.ROCK_EMERGE_LANDING or monster.get("next")!=NO_CELL:return false
			expected=expected.duplicate()
			expected["emerge_wall"]=NO_CELL
		if monster.has("wall_return_remaining"):
			if not monster.has("emerge_wall") or monster.get("state")!="retreating" or monster.has("rock_meal_remaining") or not monster.wall_return_remaining is float or not is_finite(monster.wall_return_remaining) or monster.wall_return_remaining<=0. or monster.wall_return_remaining>Simulation.ROCK_WALL_RETURN_SECONDS or monster.get("cell")!=Simulation.ROCK_EMERGE_LANDING or monster.get("pos")!=Vector2(Simulation.ROCK_EMERGE_LANDING) or monster.get("next")!=NO_CELL:return false
			expected=expected.duplicate()
			expected["wall_return_remaining"]=0.
		if monster.has("road_stamp_remaining") or monster.has("road_stamp_heading") or monster.has("road_stamp_hit"):
			if not state.get("classic_road_stamp",false) or monster.get("kind")!="rock" or (not monster.has("emerge_wall") and not state.get("classic_all_rock_stamps",false)) or monster.get("state")!="roaming" or monster.get("repelled",false) or monster.has("rock_meal_remaining") or monster.has("wall_return_remaining") or monster.has("store_strike_remaining") or not monster.get("road_stamp_remaining") is float or not is_finite(monster.road_stamp_remaining) or monster.road_stamp_remaining<=0. or monster.road_stamp_remaining>Simulation.ROCK_STAMP_SECONDS or not monster.get("road_stamp_heading") is Vector2i or absi(monster.road_stamp_heading.x)+absi(monster.road_stamp_heading.y)!=1 or not monster.get("road_stamp_hit") is bool or not monster.get("cell") is Vector2i or monster.get("pos")!=Vector2(monster.cell) or monster.get("next")!=NO_CELL:return false
			if monster.road_stamp_hit and (monster.road_stamp_remaining>Simulation.ROCK_STAMP_CONTACT_AT or cells.get(monster.cell) not in ["floor","rubble"]):return false
			expected=expected.duplicate()
			expected["road_stamp_remaining"]=0.
			expected["road_stamp_heading"]=Vector2i.ZERO
			expected["road_stamp_hit"]=false
			if state.get("classic_all_rock_stamps",false):
				if stamping_cells.has(monster.cell):return false
				stamping_cells[monster.cell]=true
		if monster.has("pusher_recovery"):
			if not (state.get("classic_store_strike",false) or state.resource_priority.get("field_pusher",false)) or monster.get("kind")!="rock" or monster.get("state")!="roaming" or monster.get("repelled",false) or monster.has("defense_frozen") or monster.has("store_strike_remaining") or monster.has("toss_recovery") or not monster.has("defense_cooldown") or not monster.pusher_recovery is float or not is_finite(monster.pusher_recovery) or monster.pusher_recovery<=0. or monster.pusher_recovery>Simulation.PUSHER_RECOVERY:return false
			if not monster.get("pos") is Vector2 or not monster.get("cell") is Vector2i or not monster.get("next") is Vector2i:return false
			var axis:=Vector2(monster.next-monster.cell)
			var delta:=Vector2(monster.pos)-Vector2(monster.cell)
			if axis.length_squared()!=1. or absf(delta.cross(axis))>.0001 or delta.dot(axis)<-.0001 or delta.dot(axis)>1.0001:return false
			expected=expected.duplicate()
			expected["pusher_recovery"]=0.
		if monster.has("toss_recovery"):
			if not state.get("classic_store_strike",false) or monster.get("kind")!="rock" or monster.get("state")!="roaming" or monster.get("repelled",false) or monster.has("defense_frozen") or monster.has("store_strike_remaining") or not monster.toss_recovery is float or not is_finite(monster.toss_recovery) or monster.toss_recovery<=0. or monster.toss_recovery>Simulation.ROCK_TOSS_RECOVERY:return false
			expected=expected.duplicate()
			expected["toss_recovery"]=0.
		if not _valid_record(monster, expected) or not cells.has(monster.cell) or not cells.has(monster.den):
			return false
		if monster.has("defense_cooldown") and (not state.defense_alert_enabled or state.resource_priority.get("field_alarm_only",false) or monster.kind != "rock" or monster.defense_cooldown <= 0.0 or monster.defense_cooldown > 8.0):
			return false
		if monster.has("defense_frozen") and (not monster.has("defense_cooldown") or monster.state != "roaming" or monster.defense_frozen <= 0.0 or monster.defense_frozen > 1.6):
			return false
		if monster.has("sonic_retreat") and (monster.kind != "slug" or monster.state != "retreating" or monster.repelled or monster.sonic_retreat <= 0.0 or monster.sonic_retreat > 2.0):
			return false
		if not monster.kind in ["ice", "rock", "lava", "slug", "bat"] or not monster.state in ["warning", "roaming", "retreating", "gone"]:
			return false
		if monster.next != NO_CELL and not cells.has(monster.next):
			return false
		if monster.kind == "bat" and not _valid_bat_motion(monster):
			return false
	return true

# The saved pose is either centered on the last completed cell or partway
# through a single flight step. Keep interpolation within that segment.
static func _valid_bat_motion(bat: Dictionary) -> bool:
	if bat.warning < 0.0 or bat.repelled:
		return false
	var start := Vector2(bat.cell)
	if bat.next == NO_CELL:
		return Vector2(bat.pos).is_equal_approx(start)
	var step: Vector2i = bat.next - bat.cell
	if absi(step.x) + absi(step.y) != 1 or bat.state not in ["roaming", "retreating", "gone"]:
		return false
	var along := (Vector2(bat.pos) - start).dot(Vector2(step))
	return along >= 0.0 and along <= 1.0 and Vector2(bat.pos).is_equal_approx(start + Vector2(step) * along)

static func _valid_tools(tools: Array) -> bool:
	var seen := {}
	for tool in tools:
		if not tool in ["drill", "shovel", "hammer", "freezer", "pusher", "spanner"] or seen.has(tool):
			return false
		seen[tool] = true
	return true

static func _valid_workers(defaults, state: Dictionary, belt_practice: bool) -> bool:
	if state.workers.is_empty() or state.workers.size() > state.cells.size():
		return false
	var voluntary:bool=state.resource_priority.get("voluntary_evacuation",false)
	if voluntary and state.workers.all(func(w):return w is Dictionary and w.get("state","")=="evacuated"):return false
	if state.workers.filter(func(w): return w.get("recovery_rig", false)).size() > 1:
		return false
	defaults._add_worker(state.base)
	var template: Dictionary = defaults.workers[0]
	var states := ["idle", "moving", "digging", "hauling", "boarding", "boarding_parked", "carrier_stowed", "blasting", "launching",
		"collecting", "supply_pickup", "supply_deliver", "recovering", "recovery_return", "cargo_waiting", "ferry_pickup", "ferry_return", "rider_manual_move", "rapid_cargo_wait", "reinforcing", "repairing", "training_engineer", "training_driver", "training_sailor", "training_geologist", "training_pilot", "training_explosives", "upgrading_vehicle", "dozer_clearing", "refinery_pickup", "refinery_input", "refinery_processing", "refinery_output", "auto_refine_deliver", "auto_refine_cast", "auto_refine_return", "direct_move", "fetching_tool", "upgrading_belt", "battery_pickup", "fuel_deliver", "recharge_deliver", "recharging", "recharge_return", "spent_pickup", "spent_return", "sonic_fetch", "sonic_place", "sonic_arming", "feeding", "evacuated"]
	for w in state.workers:
		var worker_template := template
		if w.has("shield") or w.has("engineer") or w.has("vehicle_upgraded") or w.has("refinery_inputs") or w.has("refinery_cost") or w.has("driver") or w.has("sailor") or w.has("geologist") or w.has("pilot") or w.has("tools") or w.has("tool_pending") or w.has("recovery_rig") or w.has("carrier_passenger") or w.has("carrier_foot_passenger") or w.has("crusher_pulses") or w.has("nutrition") or w.has("explosives_expert") or w.has("vehicle_paid_crystals") or w.has("water_paid_crystals") or w.has("refund_crystals") or w.has("rider_manual") or w.has("rapid_berth") or w.has("rapid_cargo") or w.has("cutter_scanner"):
			worker_template = template.duplicate()
			if w.has("cutter_scanner"):
				worker_template["cutter_scanner"] = true
			if w.has("shield"):
				worker_template["shield"] = 100
			if w.has("rapid_cargo"):
				worker_template["rapid_cargo"] = ""
			if w.has("rapid_berth"):
				worker_template["rapid_berth"] = NO_CELL
			if w.has("rider_manual"):
				worker_template["rider_manual"] = true
			if w.has("vehicle_paid_crystals"):
				worker_template["vehicle_paid_crystals"] = 0
			if w.has("independent_driver"):
				worker_template["independent_driver"]=true
			if w.has("water_paid_crystals"):
				worker_template["water_paid_crystals"] = 0
			if w.has("refund_crystals"):
				worker_template["refund_crystals"] = 0
			if w.has("explosives_expert"):
				worker_template["explosives_expert"] = true
			if w.has("nutrition"):
				worker_template["nutrition"] = 1.0
			if w.has("crusher_pulses"):
				worker_template["crusher_pulses"] = 0
			if w.has("carrier_passenger"):
				worker_template["carrier_passenger"] = 0
			if w.has("carrier_foot_passenger"):
				worker_template["carrier_foot_passenger"] = 0
			if w.has("recovery_rig"):
				worker_template["recovery_rig"] = true
			if w.has("tools"):
				worker_template["tools"] = []
			if w.has("tool_pending"):
				worker_template["tool_pending"] = ""
			for role in ["driver", "sailor", "geologist", "pilot"]:
				if w.has(role):
					worker_template[role] = true
			if w.has("engineer"):
				worker_template["engineer"] = true
			if w.has("vehicle_upgraded"):
				worker_template["vehicle_upgraded"] = true
			if w.has("refinery_inputs"):
				worker_template["refinery_inputs"] = 0
			if w.has("refinery_cost"):
				worker_template["refinery_cost"] = 0
		if w.has("progressive_mining"):
			if w.progressive_mining!=true or not stage_mode_valid(w.get("vehicle",""),w.get("independent_driver",false)):return false
			worker_template=worker_template.duplicate()
			worker_template["progressive_mining"]=true
		if w.has("dual_emitter_pending"):
			worker_template=worker_template.duplicate()
			worker_template["dual_emitter_pending"]=true
		if w.has("engine_upgraded") or w.has("engine_upgrade_pending") or w.has("vehicle_scanner") or w.has("scanner_upgrade_pending"):
			worker_template = worker_template.duplicate()
			for field in ["engine_upgraded","engine_upgrade_pending","vehicle_scanner","scanner_upgrade_pending"]:
				if w.has(field):
					worker_template[field] = true
		if w.has("mounted_yaw_deg"):
			if w.get("vehicle") not in Simulation.PARK_HEADING_KINDS or not w.mounted_yaw_deg is int or w.mounted_yaw_deg<0 or w.mounted_yaw_deg>=360:return false
			worker_template=worker_template.duplicate()
			worker_template["mounted_yaw_deg"]=0
		if w.has("personal_pickup"):
			worker_template = worker_template.duplicate()
			worker_template["personal_pickup"] = true
		if w.has("ice_escape"):
			if not state.get("classic_ice_meal",false) or not w.ice_escape is bool or not w.ice_escape or w.get("state")!="direct_move" or w.get("vehicle")!="" or w.get("cargo")!="" or not w.get("cargo_units",[]) is Array or not w.cargo_units.is_empty():return false
			worker_template=worker_template.duplicate()
			worker_template["ice_escape"]=true
		if not _valid_record_optional(w, worker_template, "belt_level", 0, 3) or not state.cells.has(w.cell) or not w.state in states 				or not _valid_points(w.path, state.cells):
			return false
		if w.has("shield") and (not state.shield_enabled or w.shield < 0 or w.shield > 100):
			return false
		if w.state == "evacuated":
			var valid_departure:bool=(state.shield_enabled and w.get("shield",100)==0) or (voluntary and not state.shield_enabled and not w.has("shield") and w.stun==0.0)
			if not valid_departure or not w.vehicle.is_empty() or not w.cargo.is_empty() or not w.cargo_units.is_empty() or not w.path.is_empty() or w.target != NO_CELL or w.has("rapid_berth"):
				return false
		for key in ["target", "boarding_cell", "supply_site", "pile_cell", "ferry_target", "ferry_home", "ferry_dock"]:
			if w[key] != NO_CELL and not state.cells.has(w[key]):
				return false
		for key in ["vehicle", "boarding_vehicle"]:
			if not w[key] in ["", "small_digger", "granite_grinder", "small_truck", "rapid_rider", "hover_scout", "tunnel_scout", "loader_dozer", "cargo_carrier", "chrome_crusher", "small_laser_cutter", "large_laser_cutter"]:
				return false
		if (w.vehicle == "hover_scout" or w.boarding_vehicle == "hover_scout") and not w.get("driver", false):
			return false
		if w.vehicle in ["hover_scout", "tunnel_scout"] and ((not w.state in ["idle", "direct_move"] and not (state.get("classic_hover_upgrades",false) and w.vehicle=="hover_scout" and w.state=="upgrading_vehicle" and (w.get("engine_upgrade_pending",false) or w.get("scanner_upgrade_pending",false)))) or not w.cargo.is_empty() or not w.cargo_units.is_empty()):
			return false
		if (w.vehicle == "tunnel_scout" or w.boarding_vehicle == "tunnel_scout") and not w.get("pilot", false):
			return false
		if (w.vehicle in ["chrome_crusher","small_laser_cutter","large_laser_cutter"] or w.boarding_vehicle in ["chrome_crusher","small_laser_cutter","large_laser_cutter"]) and not w.get("driver", false):
			return false
		if w.boarding_vehicle in ["chrome_crusher","large_laser_cutter"]:
			var super_pad: Dictionary = state.structures.get(w.boarding_cell, {})
			if super_pad.get("kind", "") != "super_teleport" or super_pad.get("level", 0) < 2:
				return false
		if w.boarding_vehicle == "small_laser_cutter":
			var pad: Dictionary = state.structures.get(w.boarding_cell, {})
			if pad.get("kind", "") != "teleport_pad" or pad.get("level", 0) < 2:
				return false
		if w.vehicle in ["small_laser_cutter","large_laser_cutter"]:
			var servicing: bool = w.vehicle == "large_laser_cutter" and w.state == "upgrading_vehicle"
			if (w.state not in ["idle","direct_move"] and not servicing) or w.cargo != "" or not w.cargo_units.is_empty():
				return false
		if w.has("cutter_scanner") and (w.vehicle != "large_laser_cutter" or w.cutter_scanner != true):
			return false
		if w.has("crusher_pulses") and (w.vehicle not in ["chrome_crusher","small_laser_cutter","large_laser_cutter"] or w.crusher_pulses < 0 or w.crusher_pulses > (1 if w.vehicle == "small_laser_cutter" else 3)):
			return false
		if (w.vehicle == "loader_dozer" or w.boarding_vehicle == "loader_dozer") and not w.get("driver", false):
			return false
		if w.boarding_vehicle == "loader_dozer" and state.structures.get(w.boarding_cell, {}).get("kind", "") != "super_teleport":
			return false
		if w.vehicle=="loader_dozer":
			var carry_kit:bool=state.get("classic_dozer_cargo",false) and w.get("vehicle_upgraded",false)
			var collecting:bool=carry_kit and w.state in ["collecting","hauling","cargo_waiting"]
			var servicing:bool=w.state=="upgrading_vehicle" and ((state.get("classic_dozer_upgrades",false) and w.get("scanner_upgrade_pending",false)) or (state.get("classic_dozer_engine",false) and w.get("engine_upgrade_pending",false)) or (state.get("classic_dozer_cargo",false) and not w.get("vehicle_upgraded",false)))
			if not w.state in ["idle","direct_move","dozer_clearing"] and not collecting and not servicing:return false
			if not collecting and (not w.cargo.is_empty() or not w.cargo_units.is_empty()):return false
			if collecting and (w.cargo_units.size()>2 or (w.cargo_units.is_empty() and not w.cargo.is_empty()) or (not w.cargo_units.is_empty() and w.cargo!=w.cargo_units[0])):return false
			if collecting and w.state in ["hauling","cargo_waiting"] and w.cargo_units.is_empty():return false
		if w.state == "dozer_clearing" and (w.vehicle != "loader_dozer" or state.cells.get(w.target) != "rubble" or w.progress < 0.0 or w.progress >= 1.0):
			return false
		if w.vehicle == "tunnel_scout":
			var flight_tiles := ["floor", "base", "rubble", "water", "lava"]
			if not state.cells[w.cell] in flight_tiles:
				return false
			var prev: Vector2i = w.cell
			for point in w.path:
				if not state.cells[point] in flight_tiles or (Vector2i(point) - prev).length_squared() != 1:
					return false
				prev = point
			if w.state == "direct_move" and prev != w.target:
				return false
		if w.has("recovery_rig") and (not w.recovery_rig or not state.recover_to_base or w.vehicle != "small_digger" or (state.strict_driver and not w.get("driver", false))):
			return false
		if w.state == "recovery_return" and (not w.get("recovery_rig", false) or w.target != state.base or state.recovered_vehicle):
			return false
		if w.has("independent_driver") and (w.independent_driver!=true or not Simulation.INDEPENDENT_VEHICLE_COSTS.has(w.vehicle) or w.get("vehicle_paid_crystals")!=int(Simulation.INDEPENDENT_VEHICLE_COSTS[w.vehicle]) or not w.get("pilot" if w.vehicle=="tunnel_scout" else "driver",false)):return false
		if w.has("vehicle_paid_crystals") and (not _valid_vehicle_receipt(state,w.vehicle,w.vehicle_paid_crystals,w.get("independent_driver",false)) or w.get("recovery_rig",false)):
			return false
		if state.get("classic_grinder_delivery",false):
			if w.boarding_vehicle in ["granite_grinder","chrome_crusher","large_laser_cutter"]:
				var cost:int={"granite_grinder":3,"chrome_crusher":5,"large_laser_cutter":4}[w.boarding_vehicle]
				var pad:Dictionary=state.structures.get(w.boarding_cell,{})
				if w.state!="boarding" or w.boarding_cost!=Vector2i(0,cost) or pad.get("kind")!="super_teleport" or (w.boarding_vehicle!="granite_grinder" and pad.get("level",0)<2) or not w.get("driver",false):
					return false
			if w.vehicle=="granite_grinder" and not w.get("driver",false):
				return false
		if w.has("water_paid_crystals"):
			var kind:String=w.vehicle if not w.has("rapid_berth") else "rapid_rider"
			if w.water_paid_crystals!=int(Simulation.WATER_RETURNABLE.get(kind,0)) or w.water_paid_crystals<=0 or w.has("vehicle_paid_crystals") or w.ferry_dock==NO_CELL or not _valid_cargo_launch(state,w.ferry_dock,w.ferry_home) or w.state=="evacuated" or w.get("recovery_rig",false):
				return false
		if w.has("refund_crystals") and (w.refund_crystals < 1 or w.refund_crystals > w.cargo_units.count("crystal") or w.state not in ["hauling","collecting","cargo_waiting"]):
			return false
		if not w.cargo in ["", "ore", "crystal", "stud", "discharged","barrier"] or not w.pile_kind in ["", "ore", "crystal"] or w.cargo_units.size() > (6 if w.vehicle == "small_truck" and w.get("vehicle_upgraded", false) else 3):
			return false
		if w.vehicle=="small_truck" and w.state in ["collecting","hauling","cargo_waiting"]:
			# Positive progress in these states belongs to an already-loaded
			# stationary bed; zero is the old and normal in-transit case.
			if w.progress<0.0 or w.progress>1.0: return false
			if w.progress>0.0 and (w.cargo_units.is_empty() or w.pos!=Vector2(w.cell)):return false
		for unit in w.cargo_units:
			if not unit in ["ore", "crystal"]:
				return false
		if w.state in ["moving", "digging", "blasting"] and not state.queued.has(w.target):
			return false
		if w.has("belt_level") != belt_practice:
			return false
		if belt_practice and (not state.strict_tools or w.get("tools", []).size() > 2 + w.belt_level):
			return false
		if w.state == "upgrading_belt" and (not belt_practice or w.belt_level >= 3 or w.target != state.base or w.vehicle != "" or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.progress < 0.0 or w.progress >= 1.0 or (w.path.is_empty() and w.cell != state.base)):
			return false
		if w.has("tools") and not _valid_tools(w.tools):
			return false
		if w.has("nutrition") and (not state.food_enabled or w.nutrition < 0.0 or w.nutrition > 1.0):
			return false
		if w.state == "feeding" and (not state.food_enabled or not w.has("nutrition") or w.vehicle != "" or not w.cargo.is_empty() or not w.cargo_units.is_empty() or state.structures.get(w.target,{}).get("kind","") != "support_station" or w.progress < 0.0 or w.progress >= 1.0):
			return false
		if w.state == "feeding" and state.fog_enabled and (not state.revealed.has(w.target) or w.path.any(func(cell): return not state.revealed.has(cell))):
			return false
		if w.state in ["sonic_fetch", "sonic_place", "sonic_arming"]:
			if w.vehicle != "" or not w.cargo.is_empty() or not w.cargo_units.is_empty() or not state.cells.has(w.target) or w.progress < 0.0 or w.progress >= 1.0:
				return false
			if state.fog_enabled and (not state.revealed.has(w.target) or not state.revealed.has(state.base) or w.path.any(func(cell): return not state.revealed.has(cell))):
				return false
		if state.fog_enabled and w.state in ["direct_move", "fetching_tool", "upgrading_belt", "boarding_parked"]:
			if not state.revealed.has(w.target) or w.path.any(func(cell): return not state.revealed.has(cell)):
				return false
		if w.state == "boarding_parked":
			var rig: Dictionary = state.parked_vehicles.get(w.target,{})
			if (not state.vehicle_parking and rig.get("kind") not in Simulation.WATER_RETURNABLE) or rig.is_empty() or w.vehicle != "" or not w.cargo.is_empty() or not w.cargo_units.is_empty():
				return false
			if rig.kind in Simulation.WATER_RETURNABLE:
				if not w.get("sailor",false) or w.has("rapid_berth") or (w.cell if w.path.is_empty() else w.path.back())!=rig.dock_origin or w.path.any(func(c):return state.cells.get(c) not in ["floor","base","rubble"]):return false
			if rig.kind == "tunnel_scout" and not w.get("pilot",false):
				return false
			if rig.kind not in ["tunnel_scout","rapid_rider","cargo_carrier"] and (state.strict_driver or rig.get("independent_driver",false) or rig.kind in ["hover_scout","loader_dozer"] or (state.get("classic_grinder_delivery",false) and rig.kind=="granite_grinder")) and not w.get("driver",false):
				return false
			if state.workers.filter(func(other): return other.state == "boarding_parked" and other.target == w.target).size() > 1:
				return false
		if state.resource_priority.get("field_alarm_only",false) and (w.get("tools",[]).has("freezer") or w.get("tool_pending","")=="freezer"):return false
		if (w.get("tools",[]).has("pusher") or w.get("tool_pending","")=="pusher") and (not state.defense_alert_enabled or not (state.get("classic_store_strike",false) or state.resource_priority.get("field_pusher",false))):return false
		if (w.get("tools",[]).has("spanner") or w.get("tool_pending","")=="spanner") and not state.strict_repair:return false
		if w.state == "fetching_tool":
			if (belt_practice and w.get("tools", []).size() >= 2 + w.belt_level) or not w.get("tool_pending", "") in ["drill", "shovel", "hammer", "freezer", "pusher", "spanner"] or w.get("tools", []).has(w.tool_pending) or w.target != state.base or w.vehicle != "" or not w.cargo.is_empty():
				return false
		elif w.has("tool_pending"):
			return false
		if w.state == "direct_move" and (w.vehicle == "rapid_rider" or (not w.cargo.is_empty() and not w.has("rapid_cargo")) or not state.cells.has(w.target)):
			return false
		var battery_states := {"battery_pickup":"", "fuel_deliver":"crystal", "recharge_deliver":"discharged", "recharging":"discharged", "recharge_return":"crystal", "spent_pickup":"", "spent_return":"discharged"}
		if battery_states.has(w.state):
			var is_plant: bool = state.structures.get(w.target, {}).get("kind", "") == "power_station"
			var is_seam: bool = state.recharge_cells.has(w.target)
			if not state.battery_mode or not w.vehicle.is_empty() or w.cargo != battery_states[w.state] or (not is_plant and not is_seam):
				return false
			if (w.state in ["fuel_deliver", "spent_pickup", "spent_return"] and not is_plant) or (w.state.begins_with("recharg") and not is_seam):
				return false
		elif w.cargo == "discharged":
			return false
		if w.state.begins_with("auto_refine_"):
			var refinery: Dictionary = state.structures.get(w.target,{})
			if refinery.get("kind","") != "ore_refinery" or w.vehicle != "" or w.cargo != {"auto_refine_deliver":"ore","auto_refine_cast":"","auto_refine_return":"stud"}[w.state]:
				return false
			if w.state == "auto_refine_deliver" and w.cargo_units not in [[], ["ore"]]:
				return false
			if w.state != "auto_refine_deliver" and not w.cargo_units.is_empty():
				return false
		if w.state.begins_with("refinery_"):
			var input_count: int = w.get("refinery_inputs", -1)
			var cost: int = w.get("refinery_cost", 0)
			if not w.vehicle.is_empty() or cost < 2 or cost > 5 or input_count < 0 or input_count > cost or state.structures.get(w.target, {}).get("kind", "") != "ore_refinery":
				return false
			if w.state in ["refinery_pickup", "refinery_input"] and input_count >= cost:
				return false
			if w.state in ["refinery_processing", "refinery_output"] and input_count != cost:
				return false
			if w.cargo != {"refinery_pickup":"", "refinery_input":"ore", "refinery_processing":"", "refinery_output":"stud"}[w.state]:
				return false
		elif w.has("refinery_inputs") or w.has("refinery_cost"):
			return false
		elif w.cargo=="barrier":
			var barrier_site:Dictionary=state.construction_sites.get(w.supply_site,{})
			if w.state!="supply_deliver" or not w.vehicle.is_empty() or int(barrier_site.get("barriers_placed",Simulation.CONSTRUCTION_BARRIER_COUNT))>=Simulation.CONSTRUCTION_BARRIER_COUNT:
				return false
		elif w.cargo == "stud" and w.state != "auto_refine_return":
			var site: Dictionary = state.construction_sites.get(w.supply_site,{})
			if w.state != "supply_deliver" or not w.vehicle.is_empty() or not site.has("studs") or site.delivered >= site.studs:
				return false
		elif w.state == "supply_deliver":
			var block_site: Dictionary = state.construction_sites.get(w.supply_site,{})
			if int(block_site.get("barriers_placed",Simulation.CONSTRUCTION_BARRIER_COUNT))<Simulation.CONSTRUCTION_BARRIER_COUNT:return false
			if block_site.has("studs") and (block_site.delivered < block_site.studs or w.cargo != "crystal" or not w.vehicle.is_empty()):
				return false
		var progressive_large:bool=w.vehicle=="large_laser_cutter" and w.get("progressive_mining",false)
		if w.has("vehicle_upgraded") and (not w.vehicle_upgraded or (not w.vehicle in Simulation.VEHICLE_DRILL_KIT_KINDS and not (state.get("classic_dozer_cargo",false) and w.vehicle=="loader_dozer") and not progressive_large)):
			return false
		var truck_kit:bool=state.get("classic_truck_upgrades",false) and w.vehicle=="small_truck"
		var hover_kit:bool=state.get("classic_hover_upgrades",false) and w.vehicle=="hover_scout"
		var dozer_engine:bool=state.get("classic_dozer_engine",false) and w.vehicle=="loader_dozer"
		var engine_kind:bool=dozer_engine or hover_kit or w.vehicle=="chrome_crusher" or (state.get("classic_digger_upgrades",false) and w.vehicle=="small_digger") or truck_kit
		if w.has("engine_upgraded") and (not w.engine_upgraded or not engine_kind):
			return false
		var engine_pending: bool = w.get("engine_upgrade_pending",false)
		if w.has("engine_upgrade_pending") and (not engine_pending or w.state!="upgrading_vehicle" or not engine_kind or w.get("engine_upgraded",false)):
			return false
		var dozer_kit:bool=state.get("classic_dozer_upgrades",false) and w.vehicle=="loader_dozer"
		var scanner_kind:bool=dozer_kit or hover_kit or (state.get("classic_digger_upgrades",false) and w.vehicle=="small_digger") or truck_kit or (state.get("classic_truck_upgrades",false) and w.vehicle=="granite_grinder")
		var scanner_pending:bool=w.get("scanner_upgrade_pending",false)
		if w.has("vehicle_scanner") and (not w.vehicle_scanner or not scanner_kind):
			return false
		if w.has("scanner_upgrade_pending") and (not scanner_pending or not (scanner_kind or progressive_large) or engine_pending or w.state!="upgrading_vehicle" or w.get("vehicle_scanner",false) or (progressive_large and w.get("cutter_scanner",false))):
			return false
		var dual_pending:bool=w.get("dual_emitter_pending",false)
		if w.has("dual_emitter_pending") and (not dual_pending or not progressive_large or w.state!="upgrading_vehicle" or engine_pending or scanner_pending or w.get("vehicle_upgraded",false)):return false
		if progressive_large and w.state=="upgrading_vehicle" and not (dual_pending or scanner_pending):return false
		if w.state == "upgrading_vehicle" and ((w.vehicle not in Simulation.VEHICLE_DRILL_KIT_KINDS and w.vehicle != "large_laser_cutter" and not (hover_kit and (engine_pending or scanner_pending)) and not (dozer_kit and scanner_pending) and not (dozer_engine and engine_pending) and not (state.get("classic_dozer_cargo",false) and w.vehicle=="loader_dozer" and not engine_pending and not scanner_pending and not w.get("vehicle_upgraded",false))) or (not engine_pending and not scanner_pending and (w.get("vehicle_upgraded", false) or (not progressive_large and w.get("cutter_scanner", false)))) or state.structures.get(w.target, {}).get("kind", "") != "upgrade_station" or w.progress < 0.0 or w.progress >= 1.0):
			return false
		if w.state == "upgrading_vehicle":
			var bay: Vector2i = w.cell if w.path.is_empty() else w.path.back()
			var facing:Vector2i=state.structures[w.target].get("workshop_facing",Vector2i.ZERO)
			if facing!=Vector2i.ZERO and bay!=w.target+facing: return false
			# Early v5 upgrade orders parked directly at the station.
			if bay != w.target and ((bay - Vector2i(w.target)).length_squared() != 1 or state.structures.has(bay) or not state.cells[bay] in ["floor", "base", "rubble"]):
				return false
		if w.has("explosives_expert") and (not state.strict_explosives_training or not w.explosives_expert):
			return false
		if w.state == "training_explosives" and (not state.strict_explosives_training or state.structures.get(w.target, {}).get("level", 0) < 2):
			return false
		if state.strict_explosives_training and state.blast_cells.has(w.target) and not w.get("explosives_expert", false):
			return false
		if w.state in ["training_driver", "training_sailor", "training_geologist", "training_pilot", "training_explosives"]:
			var role: String = w.state.trim_prefix("training_")
			var kind: String = {"driver": "support_station", "sailor": "docks", "geologist": "geological_center", "pilot": "teleport_pad", "explosives": "tool_store"}[role]
			if not w.vehicle.is_empty() or w.get("explosives_expert" if role == "explosives" else role, false) or state.structures.get(w.target, {}).get("kind", "") != kind or w.progress < 0.0 or w.progress >= 1.0:
				return false
		if (w.state == "boarding" and w.boarding_vehicle != "tunnel_scout" and state.strict_driver and not w.get("driver", false)) or (w.state == "launching" and state.strict_sailor and not w.get("sailor", false)):
			return false
		if w.state == "training_engineer" and (not w.vehicle.is_empty() or w.get("engineer", false) or state.structures.get(w.target, {}).get("kind", "") != "upgrade_station" or w.progress < 0.0 or w.progress >= 1.0):
			return false
		if w.state == "repairing" and ((state.strict_repair and not w.get("engineer", false)) or not w.vehicle.is_empty() or not state.structures.has(w.target) or int(state.structures[w.target].get("integrity", 100)) >= 100 or w.progress < 0.0 or w.progress >= 1.0):
			return false
		if w.state == "reinforcing" and (not w.vehicle.is_empty() or not state.cells.get(w.target) in ["dirt","wall", "hard_rock", "crystal", "ore"] or state.reinforced_walls.has(w.target) or w.progress < 0.0 or w.progress >= 1.0):
			return false
		if w.state in ["boarding", "launching"] and (not state.structures.has(w.boarding_cell) 				or (w.state == "boarding" and w.boarding_vehicle.is_empty())):
			return false
		if w.state == "launching" and (state.cells.get(w.ferry_home) != "water" or not state.cells.has(w.ferry_dock)):
			return false
		var dock: Dictionary = state.structures.get(w.ferry_dock, {})
		if dock.has("dock_facing") and w.ferry_home != w.ferry_dock + dock.dock_facing:
			return false
		if w.has("rapid_cargo"):
			if w.rapid_cargo not in ["ore","crystal"] or w.rapid_cargo != w.cargo or not w.cargo_units.is_empty() or not w.get("rider_manual",false) or w.ferry_passenger:
				return false
			if w.vehicle == "rapid_rider":
				if w.state not in ["rapid_cargo_wait","rider_manual_move"]:
					return false
			elif w.vehicle != "" or not w.has("rapid_berth") or w.state not in ["rapid_cargo_wait","direct_move"]:
				return false
		elif w.state == "rapid_cargo_wait":
			return false
		if w.has("rapid_berth"):
			var berth: Vector2i = w.rapid_berth
			if w.vehicle != "" or not w.get("rider_manual",false) or w.ferry_passenger or state.cells.get(berth,"") != "water" or state.cells.get(w.ferry_home,"") != "water" or state.structures.get(w.ferry_dock,{}).get("kind","") != "docks" or (state.fog_enabled and not state.revealed.has(berth)):
				return false
			if state.workers.filter(func(other): return other.get("rapid_berth", NO_CELL) == berth).size() != 1 or state.workers.any(func(other): return other.get("cell") == berth and other.get("vehicle") in ["rapid_rider","cargo_carrier"]):
				return false
		elif w.has("rider_manual") and (not w.rider_manual or w.vehicle != "rapid_rider" or w.state not in ["idle","rider_manual_move","rapid_cargo_wait"] or w.ferry_passenger or state.cells.get(w.cell,"") != "water" or w.ferry_target != NO_CELL):
			return false
		if w.state == "rider_manual_move":
			if not w.get("rider_manual",false) or (state.fog_enabled and not state.revealed.has(w.target)):
				return false
			var last: Vector2i = w.cell
			for point in w.path:
				if state.cells[point] != "water" or (Vector2i(point)-last).length_squared() != 1 or (state.fog_enabled and not state.revealed.has(point)):
					return false
				last = point
			if last != w.target:
				return false
		if w.state in ["ferry_pickup", "ferry_return"] and (state.cells.get(w.ferry_home) != "water" or not state.cells.has(w.ferry_dock)):
			return false
		if w.state == "supply_deliver" and w.path.is_empty() and w.cell != w.supply_site:
			return false
		if w.has("personal_pickup"):
			if not w.personal_pickup or not state.collect_piles or (not state.allowed_modes.is_empty() and not state.allowed_modes.has("collect")) or (Simulation.PcTempo.uses_vehicle_only_rules(state.work_tempo) and state.truck_delivered < state.truck_delivery_goal):
				return false
			if w.state != "collecting" or w.vehicle != "" or w.has("rapid_berth") or w.ferry_passenger or w.cargo != "" or not w.cargo_units.is_empty() or w.pile_kind not in ["ore","crystal"]:
				return false
			# A monster can consume the actual stock en route. Pickup checks it again.
			if not state.cells.has(w.pile_cell) or state._paused_piles.has(w.pile_cell) or (state.fog_enabled and not state.revealed.has(w.pile_cell)):
				return false
			var previous: Vector2i = w.cell
			for point in w.path:
				if (point - previous).length_squared() != 1 or state.cells[point] not in ["floor","base","rubble"] or (state.fog_enabled and not state.revealed.has(point)):
					return false
				previous = point
			if previous != w.pile_cell:
				return false
		if w.state == "collecting" and w.path.is_empty() and w.cell != w.pile_cell:
			return false
	return true
