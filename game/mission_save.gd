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

static func _capture_with_view(mission_id: String, sim, manual_zoom: float, service := {}, score_sec := -1.0, manual_orbit := INF, liquid_flow:Dictionary = {}, industrial_motion:Dictionary = {}, worker_names:Dictionary = {}, manual_focus:Dictionary = {}, pending_contacts:Array = []) -> Dictionary:
	var data := capture(mission_id,sim)
	if manual_orbit != INF:data["manual_orbit"]=manual_orbit
	if manual_zoom != 0.0:
		data["manual_zoom"] = manual_zoom
	if score_sec != -1.0:data["score_sec"] = score_sec
	if not service.is_empty():data["service"] = service.duplicate(true)
	if not liquid_flow.is_empty():data["liquid_flow"]=liquid_flow.duplicate(true)
	if not industrial_motion.is_empty():data["industrial_motion"]=industrial_motion.duplicate(true)
	if not manual_focus.is_empty():data["manual_focus"]=manual_focus.duplicate()
	if not pending_contacts.is_empty():data["pending_contacts"]=pending_contacts.duplicate()
	if not worker_names.is_empty():data["worker_names"]=worker_names.duplicate(true)
	return data

static func write_slot(mission_id: String, sim, path: String = SLOT, manual_zoom := 0.0, score_sec := -1.0, manual_orbit := INF, liquid_flow:Dictionary = {}, industrial_motion:Dictionary = {}, worker_names:Dictionary = {}, manual_focus:Dictionary = {}, pending_contacts:Array = []) -> Error:
	return _write_data(_capture_with_view(mission_id,sim,manual_zoom,{},score_sec,manual_orbit,liquid_flow,industrial_motion,worker_names,manual_focus,pending_contacts), path)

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

static func _checkpoint_path(mission_id: String, folder: String = CHECKPOINT_DIR) -> String:
	return folder.path_join(mission_id + ".rrs")

static func save_checkpoint(mission_id: String, sim, manual_zoom := 0.0, service := {}, score_sec := -1.0, manual_orbit := INF, liquid_flow:Dictionary = {}, industrial_motion:Dictionary = {}, worker_names:Dictionary = {}, manual_focus:Dictionary = {}, pending_contacts:Array = [], latest_path: String = SLOT, checkpoint_folder: String = CHECKPOINT_DIR) -> Dictionary:
	var result := {"checkpoint_error": ERR_INVALID_PARAMETER, "latest_error": ERR_SKIP}
	if not _valid_checkpoint_id(mission_id):
		return result
	var folder := ProjectSettings.globalize_path(checkpoint_folder)
	if not DirAccess.dir_exists_absolute(folder):
		var created := DirAccess.make_dir_recursive_absolute(folder)
		if created != OK:
			result.checkpoint_error = created
			return result
	var data := _capture_with_view(mission_id,sim,manual_zoom,service,score_sec,manual_orbit,liquid_flow,industrial_motion,worker_names,manual_focus,pending_contacts)
	result.checkpoint_error = _write_data(data, _checkpoint_path(mission_id, checkpoint_folder))
	if result.checkpoint_error != OK:
		return result
	var previous := read_slot(latest_path)
	if not previous.is_empty() and previous.mission_id != mission_id:
		var old_id: String = previous.mission_id
		if not _valid_checkpoint_id(old_id):
			result.latest_error = ERR_INVALID_DATA
			return result
		var archived := read_slot(_checkpoint_path(old_id, checkpoint_folder))
		if archived.get("mission_id", "") != old_id:
			var archive_error := _write_data(previous, _checkpoint_path(old_id, checkpoint_folder))
			if archive_error != OK:
				result.latest_error = archive_error
				return result
	result.latest_error = _write_data(data, latest_path)
	return result

static func read_checkpoint(mission_id: String, latest_path: String = SLOT, checkpoint_folder: String = CHECKPOINT_DIR) -> Dictionary:
	if not _valid_checkpoint_id(mission_id):
		return {}
	var data := read_slot(_checkpoint_path(mission_id, checkpoint_folder))
	if data.get("mission_id", "") == mission_id:
		return data
	var latest := read_slot(latest_path)
	return latest if latest.get("mission_id", "") == mission_id else {}

static func checkpoint_ids(candidate_ids: Array, latest_path: String = SLOT, checkpoint_folder: String = CHECKPOINT_DIR) -> Array[String]:
	var result: Array[String] = []
	var latest_id: String = read_slot(latest_path).get("mission_id", "")
	for id in candidate_ids:
		if not id is String or not _valid_checkpoint_id(id) or result.has(id):
			continue
		if id == latest_id or read_slot(_checkpoint_path(id, checkpoint_folder)).get("mission_id", "") == id:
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
	# UI selection is not simulation history, even when restoring into the same instance.
	sim.release_classic_worker()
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
	if sim.resource_priority.has("frozen_grid_reserve") or sim.has_meta(Simulation.STORED_RESERVE_META):sim.rehydrate_stored_reserve_power(checked.mission_id==Campaign.POWER_RESERVE_PRACTICE_ID)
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
	# Old slots cannot reconstruct which walls were intentionally excavated.
	if data.get("state") is Dictionary and not data.state.has("expedition_history"):
		data=data.duplicate()
		data.state=data.state.duplicate()
		data.state["expedition_history"]={}
	# A current wall-history slot can predate authored-region bookkeeping.
	if data.get("state") is Dictionary and not data.state.has("expedition_area_history"):
		data=data.duplicate()
		data.state=data.state.duplicate()
		data.state["expedition_area_history"]={}
	# Independent from older wall and initial-region history. Never infer
	# lifetime receipts or completed buildings from a mid-mission bank.
	if data.get("state") is Dictionary and not data.state.has("expedition_economy_history"):
		data=data.duplicate()
		data.state=data.state.duplicate()
		data.state["expedition_economy_history"]={}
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

static func _valid_expedition_economy_history(state:Dictionary)->bool:
	var history:Dictionary=state.expedition_economy_history
	if history.is_empty():return true
	if history.size()!=4 or not history.get("ore") is int or history.ore<0 or history.ore>Simulation.MAX_ELAPSED_TICKS:
		return false
	if not history.get("builds") is Dictionary or not history.get("return_piles") is Dictionary or not history.get("return_cargo") is Dictionary:
		return false
	var total:=0
	for kind in history.builds:
		var count:Variant=history.builds[kind]
		if kind not in Simulation.BUILDINGS or not count is int or count<=0 or count>Simulation.MAX_ELAPSED_TICKS:return false
		total+=count
	if total>Simulation.MAX_ELAPSED_TICKS or not state.get("piles") is Dictionary or not state.get("workers") is Array:return false
	for point in history.return_piles:
		if not point is Vector2i:return false
		var count:Variant=history.return_piles[point]
		var pile:Variant=state.piles.get(point,{})
		if not count is int or count<=0 or not pile is Dictionary or not pile.get("ore") is int or count>pile.ore:return false
	for key in history.return_cargo:
		if not key is String or not key.is_valid_int():return false
		var index:int=int(key)
		if index<0 or index>=state.workers.size() or key!=str(index):return false
		var worker:Variant=state.workers[index]
		var count:Variant=history.return_cargo[key]
		if not worker is Dictionary or not worker.get("cargo_units") is Array or not count is int or count<=0:return false
		var units:int=worker.cargo_units.count("ore") if not worker.cargo_units.is_empty() else int(worker.get("cargo")=="ore")
		if count>units:return false
	return true

static func _valid_expedition_area_history(state:Dictionary)->bool:
	var history:Dictionary=state.expedition_area_history
	if history.is_empty():return true
	if not state.fog_enabled or history.size()!=3 or not history.get("membership") is Dictionary or not history.get("seen") is Dictionary or not history.get("primed") is bool:
		return false
	var membership:Dictionary=history.membership
	if membership.is_empty() or membership.size()>state.width*state.height or history.seen.size()>membership.size() or not state.get("cells") is Dictionary or not state.get("revealed") is Dictionary:return false
	var original:Dictionary={}
	for point in membership:
		if not point is Vector2i or not membership[point] is Vector2i:return false
		if point.x<0 or point.x>=state.width or point.y<0 or point.y>=state.height:return false
		# Initially dry terrain may have succumbed to erosion, but cannot be
		# a wall or water now. Stored anchors retain the pre-excavation map.
		if state.cells.get(point) not in ["floor","base","rubble","lava"] or state.expedition_history.get("walls",{}).has(point):return false
		original[point]="floor"
	if Simulation.expedition_area_membership(original,state.width,state.height)!=membership:return false
	if not history.primed and not history.seen.is_empty():return false
	var observable:Dictionary={}
	for point in membership:
		if state.revealed.has(point):observable[membership[point]]=true
	for anchor in history.seen:
		if not anchor is Vector2i or not history.seen[anchor] is bool or membership.get(anchor)!=anchor or not observable.has(anchor):return false
	return true

static func _valid_expedition_history(state:Dictionary)->bool:
	var history:Dictionary=state.expedition_history
	if history.is_empty():
		return true
	if history.size()!=1 or not history.get("walls") is Dictionary or not state.get("cells") is Dictionary:
		return false
	var walls:Dictionary=history.walls
	if walls.size()>state.width*state.height:
		return false
	for point in walls:
		if not point is Vector2i:
			return false
		if point.x<0 or point.y<0 or point.x>=state.width or point.y>=state.height:
			return false
		if walls[point] not in Simulation.EXCAVATABLE_WALL_TYPES:
			return false
		# Erosion may subsequently turn an excavated passage to lava.
		if state.cells.get(point) not in ["floor","base","rubble","lava"]:
			return false
	return true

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
	if data.size() != 3+int(data.has("pending_contacts"))+int(data.has("manual_focus"))+int(data.has("manual_orbit"))+int(data.has("manual_zoom"))+int(data.has("service"))+int(data.has("score_sec"))+int(data.has("liquid_flow"))+int(data.has("industrial_motion"))+int(data.has("worker_names")) or not data.get("version") is int or not data.get("version") in [VERSION, EXPERIMENTAL_PLANT_VERSION, GEOLOGY_FOOTPRINT_VERSION, REFINERY_FOOTPRINT_VERSION, SUPER_FOOTPRINT_VERSION, WORKSHOP_FOOTPRINT_VERSION, FULL_POWER_VERSION, FULL_PAD_VERSION, OPTIONAL_DOCK_VERSION, WATER_RETURN_VERSION, CLASSIC_GRINDER_VERSION, CHROME_ENGINE_VERSION, DIGGER_UPGRADES_VERSION, DIGGER_SCANNER_VERSION, TRUCK_UPGRADES_VERSION, GRINDER_SCANNER_VERSION, HOVER_UPGRADES_VERSION, DOZER_UPGRADES_VERSION, DOZER_ENGINE_VERSION, DOZER_CARGO_VERSION, VEHICLE_LESSON_VERSION, VEHICLE_LESSON_PACE_VERSION, BUILDING_RETURN_VERSION, STAGED_RETURN_VERSION, LESSON_AIR_RETURN_VERSION, BAT_DROP_VERSION, BAT_PANIC_VERSION, SPIDER_SLIP_VERSION, ICE_DROP_VERSION, ICE_MEAL_VERSION, ICE_SPY_MEAL_VERSION, AIR_RAIDERS_MEAL_VERSION, ROCK_MEAL_VERSION, LAVA_MEAL_VERSION, LAVA_LAUGHTER_MEAL_VERSION, STORE_STRIKE_VERSION, ROCK_WALL_EMERGE_VERSION, ROCK_ROAD_STAMP_VERSION, ALL_ROCK_STAMPS_VERSION] or not data.get("mission_id") is String or not data.get("state") is Dictionary:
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
	if not _valid_expedition_history(state) or not _valid_expedition_area_history(state) or not _valid_expedition_economy_history(state):
		return false
	if data.has("pending_contacts"):
		var ids=data.pending_contacts
		if not state.fog_enabled or not ids is Array or ids.is_empty() or ids.size()>state.monsters.size():return false
		var used:Dictionary={}
		for ix in ids:
			if not ix is int or ix<0 or ix>=state.monsters.size() or used.has(ix):return false
			var actor=state.monsters[ix]
			if not actor is Dictionary or actor.get("kind") not in ["rock","ice","lava","slug"] or actor.get("state") not in ["roaming","retreating"] or not actor.get("pos") is Vector2 or not actor.pos.is_finite() or state.revealed.has(Vector2i(actor.pos.round())):return false
			used[ix]=true
	if data.has("manual_focus"):
		var spot=data.manual_focus
		if not data.has("manual_zoom") or not data.has("manual_orbit") or not spot is Dictionary or spot.size()!=2 or not spot.get("at") is Vector3 or not spot.get("extent") is Vector2:return false
		var aim:Vector3=spot.at;var extent:Vector2=spot.extent
		if not aim.is_finite() or not extent.is_finite() or aim.x<-.5 or aim.x>state.width-.5 or aim.z<-.5 or aim.z>state.height-.5 or aim.y<-.01 or aim.y>8. or minf(extent.x,extent.y)<.25 or maxf(extent.x,extent.y)>256.:return false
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
	# Historical ore ledgers retain their existing contract. A new crystal
	# ledger is possible only at the authored M02 cell, M17 pair or M24 pocket.
	var crystal_seams:Array[Vector2i]=[]
	if state.resource_priority.has("staged_crystal_cell"):
		var marker=state.resource_priority.staged_crystal_cell
		if not marker is Vector2i or marker!=Vector2i(12,7) or id!="m02":return false
		if state.width!=19 or state.height!=9 or state.base!=Vector2i(2,4) or state.work_tempo!=Simulation.PcTempo.STANDARD or not state.fog_enabled or not state.collect_piles or not state.strict_tools or not state.staged_build or not state.classic_power or not is_same(state.get("classic_building_return"),true) or not state.reinforcements_enabled or state.require_building!="power_station" or not state.require_road or state.goal!=0 or state.allowed_modes!=Campaign.PLAYABLE.m02.allowed_modes:return false
		if state.staged_seams.size()!=1 or not state.staged_seams.has(marker):return false
		crystal_seams.append(marker)
	if state.resource_priority.has("staged_crystal_pair"):
		var pair=state.resource_priority.staged_crystal_pair
		if id!="m17" or state.resource_priority.has("staged_crystal_cell") or not pair is Array or pair!=[Vector2i(7,4),Vector2i(7,12)]:return false
		if pair.any(func(at):return not at is Vector2i):return false
		if state.width!=29 or state.height!=18 or state.base!=Vector2i(3,8) or state.work_tempo!=Simulation.PcTempo.AUTHORED_DRILLING_ONLY or not state.fog_enabled or not state.collect_piles or not state.strict_tools or not state.stored_crystal_goal or state.goal!=30 or state.oxygen_economy or state.oxygen_remaining<0.0 or state.oxygen_remaining>200.0 or not state.allowed_modes.is_empty() or not is_same(state.get("classic_lava_meal"),true):return false
		if not is_same(state.resource_priority.get("field_fence_kit"),true) or not is_same(state.resource_priority.get("field_crystal_intake"),true) or not is_same(state.resource_priority.get("auto_field_tools"),true) or not is_same(state.resource_priority.get("field_belt"),true):return false
		if state.staged_seams.size()!=2 or pair.any(func(at):return not state.staged_seams.has(at)):return false
		# The six exchanged host walls cannot turn back into original crystal
		# deposits, but dug/cleared floors and later buildings stay legitimate.
		for at in [Vector2i(9,4),Vector2i(11,4),Vector2i(12,2),Vector2i(9,12),Vector2i(11,12),Vector2i(8,14)]:
			if state.cells.get(at) not in ["wall","floor","rubble"]:return false
		# The original stock-triggered waves remain the same authored schedule.
		if state.stock_lava_ambushes.size()!=2:return false
		for i in 2:
			var ambush=state.stock_lava_ambushes[i]
			if not ambush is Dictionary or ambush.get("threshold")!=10*(i+1) or ambush.get("den")!=[Vector2i(6,8),Vector2i(17,8)][i] or not is_same(ambush.get("warning"),2.5):return false
		crystal_seams.assign(pair)
	if state.resource_priority.has("lava_pocket_seam"):
		var marker=state.resource_priority.lava_pocket_seam
		if id!="m24" or not marker is Vector2i or marker!=Vector2i(24,15) or not crystal_seams.is_empty() or not _valid_lava_pocket_seam(state,marker):return false
		crystal_seams.append(marker)
	elif id=="m24" and state.staged_seams.has(Vector2i(24,15)):
		# A markerless Hot Stuff at this authored position was always an
		# ordinary deposit, never a partial or exhausted staged ore host.
		return false
	if state.resource_priority.has("northwest_salvage"):
		if id!="m24" or not state.resource_priority.has("lava_pocket_seam") or not is_same(state.resource_priority.northwest_salvage,true) or not _valid_northwest_salvage(state):return false
		crystal_seams.append(Simulation.NW_SALVAGE_HOST)
	elif id=="m24" and state.staged_seams.has(Simulation.NW_SALVAGE_HOST):return false
	for cell in state.staged_seams:
		var remaining: int = state.staged_seams[cell]
		var material:String="crystal" if cell in crystal_seams else "ore"
		var exhausted:=["floor","rubble","lava"] if is_same(state.resource_priority.get("lava_pocket_seam"),cell) else ["floor","rubble"]
		if remaining < 0 or remaining > 4 or (remaining > 0 and state.cells[cell] != material) or (remaining == 0 and state.cells[cell] not in exhausted):
			return false
		if cell in crystal_seams and (remaining<4 or state.queued.has(cell)) and not state.revealed.has(cell):return false
	var priority_sample:Dictionary={"first":"","crystal_enabled":true,"ore_enabled":true}
	if state.resource_priority.has("graded_hot_seams"):
		if id!="m24" or not is_same(state.resource_priority.graded_hot_seams,true) or not is_same(state.resource_priority.get("northwest_salvage"),true) or state.resource_priority.get("lava_pocket_seam")!=Simulation.LAVA_POCKET_CAP:return false
		priority_sample["graded_hot_seams"]=true
	if state.resource_priority.has("specimen_pickup"):
		if id not in ["m01","m02","m03","m24"] or not is_same(state.resource_priority.specimen_pickup,true) or not state.collect_piles:return false
		if id in ["m02","m24"] and (not state.fog_enabled or not is_same(state.get("classic_building_return"),true)):return false
		if id in ["m01","m03"] and (not is_same(state.resource_priority.get("selection_hold"),true) or not is_same(state.resource_priority.get("personal_pick_menu"),true) or state.goal!=5):return false
		if id=="m01" and not state.fog_enabled:return false
		if id=="m03" and not is_same(state.resource_priority.get("northern_cache"),true):return false
		if id=="m02" and (not state.staged_build or not state.classic_power or state.goal!=0):return false
		if id=="m24" and (not state.stored_crystal_goal or state.goal!=45 or not state.vehicle_parking):return false
		priority_sample["specimen_pickup"]=true
	if state.resource_priority.has("personal_pick_menu"):
		if not priority_sample.has("specimen_pickup") or not is_same(state.resource_priority.personal_pick_menu,true):return false
		priority_sample["personal_pick_menu"]=true
	if state.resource_priority.has("air_ice_braces"):
		if id!="m21" or not is_same(state.resource_priority.air_ice_braces,true) or not is_same(state.resource_priority.get("fence_spans"),true) or not _valid_air_ice_braces(state):return false
		priority_sample["air_ice_braces"]=true
	elif id=="m21" and state.resource_priority.has("fence_spans"):
		if not state.collapse_sources is Dictionary or not state.collapse_sources.is_empty():return false
		for h in Campaign.M21_ICE_SUPPORTS:
			if state.cells.get(h.source)!="solid_rock":return false
	if state.resource_priority.has("ice_pickup_watch"):
		if not is_same(state.resource_priority.ice_pickup_watch,true) or not state.collect_piles or not state.fog_enabled or not is_same(state.get("classic_ice_meal"),true):return false
		if id=="m09":
			if not is_same(state.resource_priority.get("fence_spans"),true) or not is_same(state.resource_priority.get("ice_field_pusher"),true):return false
		elif id=="m21":
			if not is_same(state.resource_priority.get("air_raiders_port"),true) or not is_same(state.resource_priority.get("paid_air_salvage"),true):return false
		else:return false
		priority_sample["ice_pickup_watch"]=true
	if state.resource_priority.has("fence_spans"):
		if not is_same(state.resource_priority.fence_spans,true) or (id!="m21" and not state.defense_alert_enabled):return false
		if id=="t08":
			if not is_same(state.get("classic_store_strike"),true) or state.width!=18 or state.height!=12 or state.base!=Vector2i(3,7):return false
		elif id=="m09":
			# The ice recovery schema below validates the den, map and physical goal.
			if not is_same(state.resource_priority.get("field_fence_kit"),true) or not is_same(state.resource_priority.get("ice_field_pusher"),true):return false
		elif id=="m21":
			# The powered perimeter acts on physical contact; Air Raiders has no combat alarm.
			if state.defense_alert_enabled or not priority_sample.has("ice_pickup_watch") or not is_same(state.resource_priority.get("field_fence_kit"),true) or state.goal!=40 or state.base!=Vector2i(3,8) or state.monster_kind!="ice":return false
		elif id=="m25":
			if not is_same(state.resource_priority.get("field_fence_kit"),true) or state.goal!=50 or not state.fog_enabled or state.width!=35 or state.height!=20 or state.base!=Vector2i(4,9):return false
		else:return false
		priority_sample["fence_spans"]=true
	if state.resource_priority.has("dozer_field_bins"):
		if id!="m24" or not is_same(state.resource_priority.dozer_field_bins,true) or not state.get("classic_dozer_cargo",false) or not state.collect_piles:return false
		priority_sample["dozer_field_bins"]=true
	if state.resource_priority.has("dozer_cargo_recall"):
		if not priority_sample.has("dozer_field_bins") or not is_same(state.resource_priority.dozer_cargo_recall,true):return false
		priority_sample["dozer_cargo_recall"]=true
	if state.resource_priority.has("lava_pocket_seam"):priority_sample["lava_pocket_seam"]=crystal_seams[0]
	elif crystal_seams.size()==1:priority_sample["staged_crystal_cell"]=crystal_seams[0]
	elif crystal_seams.size()==2:priority_sample["staged_crystal_pair"]=crystal_seams
	if state.resource_priority.has("northwest_salvage"):priority_sample["northwest_salvage"]=true
	if state.resource_priority.has("staged_digger"):
		if not is_same(state.resource_priority.staged_digger,true) or id!="m17" or crystal_seams.size()!=2:return false
		priority_sample["staged_digger"]=true
	# M07's authored discovered Scout has no purchase receipt.  The
	# optional one-use marker exists only while that original hull is
	# still parked.  Physical boarding consumes it, not requesting.
	if state.resource_priority.has("found_scout_pilot"):
		var marker=state.resource_priority.found_scout_pilot
		var authored:Dictionary=Campaign.PLAYABLE.get(id,{})
		if id!="m07" or not marker is Vector2i or marker!=Vector2i(20,6) or not is_same(authored.get("found_scout_pilot"),marker):return false
		if not authored.get("parked_vehicles",[]).any(func(r):return is_same(r.get("cell"),marker) and r.get("kind")=="tunnel_scout"):return false
		if state.width!=25 or state.height!=17 or state.base!=Vector2i(3,12) or state.work_tempo!=Simulation.PcTempo.STANDARD or not state.vehicle_parking or not state.fog_enabled or not state.collect_piles or not state.strict_tools or state.goal!=0 or state.rescue_goal!=1 or state.water_rescue_goal!=0 or state.oxygen_economy or state.recover_cell!=NO_CELL or state.recover_to_base or state.cells.get(marker) not in ["floor","rubble"]:return false
		var rig=state.parked_vehicles.get(marker)
		if not rig is Dictionary or rig.get("kind")!="tunnel_scout" or not is_same(rig.get("upgraded"),false) or rig.has("vehicle_paid_crystals") or rig.has("independent_driver") or rig.has("water_paid_crystals"):return false
		priority_sample["found_scout_pilot"]=marker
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
	if state.resource_priority.has("station_survey"):
		if not _valid_station_survey(id,state):return false
		priority_sample["station_survey"]={}
	if state.resource_priority.has("primary_relocation"):
		if not _valid_primary_relocation(id,state):return false
		priority_sample["primary_relocation"]={}
	if state.resource_priority.has("selection_hold"):
		if not is_same(state.resource_priority.selection_hold,true) or id not in ["m01","m03"] or state.goal!=5 or not state.stored_crystal_goal or not state.strict_tools or not state.reinforcements_enabled or state.work_tempo!=Simulation.PcTempo.STANDARD or state.oxygen_economy or state.oxygen_remaining>=0.0 or state.shield_enabled or state.workers.size()<3 or state.workers.size()>9 or not is_same(state.resource_priority.get("auto_field_tools"),true) or not is_same(state.resource_priority.get("field_belt"),true):return false
		match id:
			"m01":
				if state.width!=22 or state.height!=13 or state.base!=Vector2i(4,1) or not state.fog_enabled or not state.collect_piles or not is_same(state.get("classic_spider_slip"),true) or state.allowed_modes!=["dig","collect","request_reinforcement"]:return false
			"m03":
				var cache:bool=state.resource_priority.has("northern_cache")
				var modes:=["dig","reinforce","collect","request_reinforcement"] if cache else ["dig","reinforce","request_reinforcement"]
				if state.width!=15 or state.height!=9 or state.base!=Vector2i(2,3) or state.fog_enabled or state.collect_piles!=cache or not state.excavation_rubble or state._landslide_source!=Vector2i(6,3) or state._landslide_cell!=Vector2i(6,4) or state.allowed_modes!=modes:return false
		priority_sample["selection_hold"]=true
	if state.resource_priority.has("frozen_truck_fleet"):
		if id!="m09" or not is_same(state.resource_priority.frozen_truck_fleet,true) or not state.vehicle_parking or not state.collect_piles or not state.oxygen_economy or not is_same(state.resource_priority.get("ice_pickup_watch"),true) or state.recover_cell!=Vector2i(24,14):return false
		priority_sample["frozen_truck_fleet"]=true
	elif id=="m09" and state.vehicle_parking:return false
	if state.resource_priority.has("frozen_digger_partner"):
		if not priority_sample.has("frozen_truck_fleet") or not is_same(state.resource_priority.frozen_digger_partner,true):return false
		priority_sample["frozen_digger_partner"]=true
	if state.resource_priority.has("frozen_grid_reserve"):
		if id!="m09" or not priority_sample.has("frozen_digger_partner") or not is_same(state.resource_priority.frozen_grid_reserve,true) or state.battery_mode or state.classic_power:return false
		if state.crystals==0:
			if state.roads.values().has(true):return false
			for c in state.structures:
				if c!=state.base and state.structures[c] is Dictionary and is_same(state.structures[c].get("powered"),true):return false
		priority_sample["frozen_grid_reserve"]=true
	if id=="m17":
		var has_chamber:bool=state.resource_priority.has("eastern_lava_chamber")
		var eastern_actors:Array=state.monsters.filter(func(m):return m is Dictionary and m.get("den") in Simulation.EAST_LAVA_SLEEPERS)
		if has_chamber:
			var opened=state.resource_priority.eastern_lava_chamber
			if not opened is bool or not is_same(state.resource_priority.get("lava_truck_fleet"),true) or not is_same(state.get("classic_lava_meal"),true):return false
			if opened!=Simulation.EAST_LAVA_GATES.any(func(p):return state.cells.get(p) in ["floor","rubble"]) or eastern_actors.size()!=(2 if opened else 0):return false
			for den in Simulation.EAST_LAVA_SLEEPERS:
				if opened and eastern_actors.filter(func(m):return m.get("den")==den and m.get("kind")=="lava").size()!=1:return false
			priority_sample["eastern_lava_chamber"]=opened
		elif not eastern_actors.is_empty():return false
	if state.resource_priority.has("lava_truck_contact"):
		if id!="m17" or not is_same(state.resource_priority.lava_truck_contact,true) or not is_same(state.resource_priority.get("lava_truck_fleet"),true) or not state.resource_priority.has("eastern_lava_chamber"):return false
		priority_sample["lava_truck_contact"]=true
	if state.resource_priority.has("lava_truck_fleet"):
		if id!="m17" or not is_same(state.resource_priority.lava_truck_fleet,true) or not state.vehicle_parking or not state.resource_priority.has("staged_crystal_pair") or not is_same(state.resource_priority.get("staged_digger"),true):return false
		priority_sample["lava_truck_fleet"]=true
	elif id=="m17" and state.vehicle_parking:return false
	if state.resource_priority.has("finale_truck_fleet"):
		if id!="m25" or not is_same(state.resource_priority.finale_truck_fleet,true) or not state.vehicle_parking or not priority_sample.has("fence_spans") or not is_same(state.get("classic_all_rock_stamps"),true) or not state.stored_crystal_goal or state.work_tempo!=Simulation.PcTempo.LOOSE_WALL_ONLY or not state.allowed_modes.is_empty():return false
		priority_sample["finale_truck_fleet"]=true
	elif id=="m25" and state.vehicle_parking:return false
	if state.resource_priority.has("finale_crew_port"):
		if not priority_sample.has("finale_truck_fleet") or not is_same(state.resource_priority.finale_crew_port,true) or not state.reinforcements_enabled or state.workers.size()<6 or state.oxygen_economy or state.oxygen_remaining>=0.:return false
		if not state.pending_reinforcement.is_empty():
			var port=state.pending_reinforcement.get("cell")
			if not port is Vector2i or not state.revealed.has(port) or state.structures.get(port,{}).get("kind","") not in ["tool_store","teleport_pad"]:return false
		for ix in data.get("service",{}).get("assigned",{}):
			if int(ix)<6:return false
		priority_sample["finale_crew_port"]=true
	elif id=="m25" and (state.reinforcements_enabled or (state.vehicle_parking and state.workers.size()!=6)):return false
	if id=="m25":
		if not Simulation.FinaleCavern.valid_patrol(state):return false
		if state.resource_priority.has("finale_cavern_patrol"):priority_sample["finale_cavern_patrol"]=state.resource_priority.finale_cavern_patrol
	if state.resource_priority.has("basics_light_fleet"):
		if id!="m23" or not is_same(state.resource_priority.basics_light_fleet,true) or not state.vehicle_parking or not state.oxygen_economy or not state.stored_crystal_goal or state.goal!=45 or not state.resource_priority.has("basics_five_holes"):return false
		priority_sample["basics_light_fleet"]=true
	elif id=="m23" and state.vehicle_parking:return false
	if state.resource_priority.has("lake_light_fleet"):
		if id!="m22" or not is_same(state.resource_priority.lake_light_fleet,true) or not state.vehicle_parking or not state.collect_piles or not state.stored_crystal_goal or state.goal!=40 or state.width!=33 or state.height!=19 or state.base!=Vector2i(4,9) or not state.strict_tools or not state.fog_enabled or state.work_tempo!=Simulation.PcTempo.LOOSE_WALL_ONLY or not state.allowed_modes.is_empty():return false
		priority_sample["lake_light_fleet"]=true
	elif id=="m22" and state.vehicle_parking:return false
	if state.resource_priority.has("oresome_light_fleet"):
		var scenario:Dictionary=Campaign.PLAYABLE.m18
		if id!="m18" or not is_same(state.resource_priority.oresome_light_fleet,true) or not state.vehicle_parking or state.width!=scenario.rows[0].length() or state.height!=scenario.rows.size() or state.base!=Vector2i(3,8) or state.work_tempo!=Simulation.PcTempo.SEAMS_AND_LOOSE_ROCK or not state.allowed_modes.is_empty() or not is_same(state.resource_priority.get("field_stud_super"),true):return false
		priority_sample["oresome_light_fleet"]=true
	elif id=="m18" and state.vehicle_parking:return false
	if state.resource_priority.has("oresome_freight_loop"):
		if id!="m18" or not is_same(state.resource_priority.oresome_freight_loop,true) or not priority_sample.has("oresome_light_fleet"):return false
		priority_sample["oresome_freight_loop"]=true
	if state.resource_priority.has("northern_cache"):
		var cell:=Simulation.NORTHERN_CACHE
		if id!="m03" or not is_same(state.resource_priority.northern_cache,true) or not priority_sample.has("selection_hold") or state.cells.get(cell) not in ["wall","rubble","floor"]:return false
		if state.piles.has(cell):
			var pile=state.piles[cell]
			if state.cells[cell]=="wall" or not pile is Dictionary or pile.get("ore")!=0 or not pile.get("crystal") is int or int(pile.crystal)>3 or pile.has("return_crystal"):return false
		priority_sample["northern_cache"]=true
	if state.resource_priority.has("personal_wall_order"):
		if not is_same(state.resource_priority.personal_wall_order,true) or not priority_sample.has("selection_hold"):return false
		priority_sample["personal_wall_order"]=true
	if state.resource_priority.has("field_site_supply"):
		if not is_same(state.resource_priority.field_site_supply,true) or not state.collect_piles:return false
		if id in ["m04","m06"] and (not state.staged_build or state.goal!=0 or state.base!=Vector2i(2,3)):return false
		match id:
			"m06":
				if not state.fog_enabled or not state.strict_driver or not state.strict_explosives_training or not state.require_blast or not state.recover_to_base or not state.resource_priority.get("depot_quarry_kit",false) or not state.allowed_modes.has("support_station") or state.recover_cell!=Vector2i(10,3):return false
			"m04":
				for p in Campaign.M04_POOL:
					if (state.cells.get(p)=="water")!=state.fog_enabled:return false
				if state.fog_enabled:
					for p in Campaign.M04_SHORE_VEINS:
						if state.cells.get(p) not in ["crystal","floor","rubble"]:return false
				if state.width!=14 or state.height!=8 or state.get("classic_power",false) or not is_same(state.get("classic_building_return"),true) or not state.strict_tools or not state.oxygen_economy or not state.reinforcements_enabled or state.require_building!="support_station" or state.shield_enabled or state.battery_mode or not is_same(state.resource_priority.get("voluntary_evacuation"),true) or not is_same(state.resource_priority.get("emergency_pad_barriers"),true):return false
			"m19":
				if state.width!=32 or state.height!=18 or (state.base!=Vector2i(3,8) and not _relocated_primary(state)) or state.goal!=35 or not state.stored_crystal_goal or state.staged_build or not state.fog_enabled or not state.strict_tools or not state.docks_footprint_enabled or not state.allowed_modes.is_empty() or not state.oxygen_economy or not state.reinforcements_enabled or not state.resource_priority.get("shore_port_crew") is Array or not state.resource_priority.has("erosion_patch_locks") or not is_same(state.resource_priority.get("shore_road_material"),true) or not is_same(state.resource_priority.get("shore_patch_supply"),true) or not is_same(state.resource_priority.get("shore_field_store"),true):return false
			_:return false
		priority_sample["field_site_supply"]=true
	if state.resource_priority.has("depot_quarry_kit"):
		if not is_same(state.resource_priority.depot_quarry_kit,true) or not state.strict_explosives_training:return false
		if id=="m06":
			if not state.require_blast or not state.recover_to_base or not state.strict_driver:return false
		elif id=="m08":
			if state.width!=25 or state.height!=17 or state.base!=Vector2i(3,8) or not state.staged_build or not state.strict_tools or not state.fog_enabled or not state.reinforcements_enabled or not state.oxygen_economy or state.resource_priority.get("air_reference_crew")!=3 or not state.resource_priority.has("rescue_port_crew") or state.oxygen_capacity!=82.0 or state.rescue_goal!=3 or state.goal!=0 or state.require_blast or state.recover_to_base or state.strict_driver:return false
		elif id=="m11":
			if state.width!=26 or state.height!=17 or state.base!=Vector2i(3,8) or not state.stored_crystal_goal or state.goal!=15 or not state.strict_sailor or not state.strict_tools or not state.collect_piles or not state.fog_enabled or state.require_blast or state.reinforcements_enabled or state.oxygen_economy:return false
			for c in Campaign.WATER_LOT_HARD_FACES:
				if state.cells.get(c) not in ["hard_rock","rubble","floor"] or state.cells.get(c+Vector2i.UP) not in ["crystal","rubble","floor"] or (state.cells[c]=="hard_rock" and state.cells[c+Vector2i.UP]!="crystal"):return false
			for c in [Vector2i(2,1),Vector2i(4,1),Vector2i(6,1),Vector2i(8,1),Vector2i(1,2),Vector2i(3,2),Vector2i(5,2),Vector2i(7,2),Vector2i(9,2),Vector2i(1,11),Vector2i(2,11),Vector2i(3,11)]:
				if state.cells.get(c)!="solid_rock":return false
		else:return false
		priority_sample["depot_quarry_kit"]=true
	if state.resource_priority.has("three_quarry_faces"):
		if id!="m06" or not is_same(state.resource_priority.three_quarry_faces,true) or not priority_sample.has("depot_quarry_kit") or not state.fog_enabled or state.width!=13 or state.height!=7 or state.base!=Vector2i(2,3) or state.recover_cell!=Vector2i(10,3):return false
		if state.cells.get(Vector2i(7,1))!="solid_rock" or state.cells.get(Vector2i(7,5))!="solid_rock":return false
		var opened:=0
		for face:Vector2i in Campaign.M06_QUARRY_FACES:
			if state.cells.get(face) not in ["hard_rock","rubble","floor"]:return false
			if state.cells[face]!="hard_rock":
				if not state.revealed.has(face):return false
				opened+=1
		if opened>state.blast_count:return false
		priority_sample["three_quarry_faces"]=true
	elif id=="m06" and priority_sample.has("depot_quarry_kit") and (state.cells.get(Vector2i(7,2))!="solid_rock" or state.cells.get(Vector2i(7,4))!="solid_rock"):return false
	if id in ["m08","m11"] and state.strict_explosives_training and not state.resource_priority.has("depot_quarry_kit"):return false
	if id=="m11" and not state.strict_explosives_training and (Campaign.WATER_LOT_HARD_FACES.any(func(c):return state.cells.get(c)=="hard_rock") or [Vector2i(1,11),Vector2i(2,11),Vector2i(3,11),Vector2i(2,1),Vector2i(4,1)].all(func(p):return state.cells.get(p)=="solid_rock")):return false
	if state.resource_priority.has("erosion_patch_locks"):
		var locks=state.resource_priority.erosion_patch_locks
		if not locks is Dictionary or not state.collect_piles:return false
		if id=="m10":
			if state._erosion_seconds!=5. or not state.allowed_modes.has("tool_store") or state.resource_priority.has("shore_patch_supply"):return false
		elif id=="m19":
			if state._erosion_seconds!=6. or not state.resource_priority.has("shore_port_crew") or not is_same(state.resource_priority.get("shore_patch_supply"),true):return false
			priority_sample["shore_patch_supply"]=true
		else:return false
		for p in locks:
			if not p is Vector2i or not p in state._erosion_cells or state.cells.get(p)!="floor" or not state.revealed.has(p) or state._erosion_age.has(p) or state.erosion_cracks.has(p) or not locks[p] is int or locks[p]<=0 or locks[p]>ceili(state._erosion_seconds/Simulation.STEP):return false
		priority_sample["erosion_patch_locks"]={}
	if state.resource_priority.has("shore_port_crew"):
		var arrivals=state.resource_priority.shore_port_crew
		if id!="m19" or not state.reinforcements_enabled or not state.oxygen_economy or state.resource_priority.get("air_reference_crew")!=6 or not state.resource_priority.get("shore_road_material",false) or not arrivals is Array:return false
		if state.rescued<0 or state.rescued>1 or state.water_rescued<0 or state.water_rescued>state.rescued or state.workers.size()!=6+state.rescued+arrivals.size():return false
		var previous:int=5
		for ix in arrivals:
			if not ix is int or ix<=previous or ix>=state.workers.size():return false
			previous=ix
		for ix in data.get("service",{}).get("assigned",{}):
			if not ix in arrivals:return false
		if not state.pending_reinforcement.is_empty():
			var port=state.pending_reinforcement.get("cell")
			if not port is Vector2i or not state.revealed.has(port) or state.structures.get(port,{}).get("kind","") not in ["tool_store","teleport_pad"]:return false
		priority_sample["shore_port_crew"]=arrivals
	elif id=="m19" and (state.reinforcements_enabled or state.oxygen_economy):return false
	if state.resource_priority.has("shore_road_material"):
		if id!="m19" or not is_same(state.resource_priority.shore_road_material,true) or not is_same(state.resource_priority.get("shore_field_store"),true):return false
		priority_sample["shore_road_material"]=true
	if state.resource_priority.has("shore_field_store"):
		if id!="m19" or not is_same(state.resource_priority.shore_field_store,true) or not state.allowed_modes.is_empty() or not state.docks_footprint_enabled or not state.collect_piles or not state.stored_crystal_goal or state.goal!=35:return false
		priority_sample["shore_field_store"]=true
	if state.resource_priority.has("field_fence_kit"):
		if not is_same(state.resource_priority.field_fence_kit,true) or not state.collect_piles:return false
		if id in ["m09","m21"]:
			if not priority_sample.has("fence_spans"):return false
		elif id not in ["m17","m25"] or not state.stored_crystal_goal or state.goal!=Campaign.PLAYABLE[id].goal:return false
		priority_sample["field_fence_kit"]=true
	if state.resource_priority.has("field_rubble_shovel"):
		if not is_same(state.resource_priority.field_rubble_shovel,true) or id not in ["m05","m09"] or state.strict_tools or state._starting_tools!=["drill"] or not state.required_tools.is_empty():return false
		if (id=="m05" and (not state.shield_enabled or state.goal!=5)) or (id=="m09" and (state.recover_cell!=Campaign.PLAYABLE.m09.recover_cell or state.recover_to_base or not state.oxygen_economy)):return false
		priority_sample["field_rubble_shovel"]=true
	if state.resource_priority.has("personal_rubble_order"):
		if id not in ["m05","m09"] or not is_same(state.resource_priority.personal_rubble_order,true) or not priority_sample.has("field_rubble_shovel") or not state.fog_enabled or state.work_tempo!=Simulation.PcTempo.STANDARD:return false
		var authored_rows:Array=Campaign.PLAYABLE[id].rows
		if state.width!=authored_rows[0].length() or state.height!=authored_rows.size():return false
		match id:
			"m05":
				if state.base!=Vector2i(2,8) or state.collect_piles or state.allowed_modes!=["dig","reinforce"] or state.oxygen_economy:return false
			"m09":
				if state.base!=Vector2i(3,13) or not state.collect_piles or not state.allowed_modes.is_empty() or not is_same(state.get("classic_ice_drop"),true) or not is_same(state.get("classic_ice_meal"),true):return false
		priority_sample["personal_rubble_order"]=true
	if state.resource_priority.has("observed_brace_route"):
		if id not in ["m05","m09"] or not is_same(state.resource_priority.observed_brace_route,true) or not priority_sample.has("personal_rubble_order") or not priority_sample.has("field_rubble_shovel"):return false
		priority_sample["observed_brace_route"]=true
	if state.resource_priority.has("natural_shield_falls"):
		if id!="m05" or not is_same(state.resource_priority.natural_shield_falls,true) or not priority_sample.has("observed_brace_route") or state.reinforcements_enabled or not state.shield_enabled or state.goal!=5 or state.workers.size()!=3:return false
		if not _valid_m05_natural_falls(state):return false
		priority_sample["natural_shield_falls"]=true
	if state.resource_priority.has("auto_field_tools"):
		if not state.resource_priority.auto_field_tools is bool or not state.resource_priority.auto_field_tools or not state.strict_tools or not state.required_tools.is_empty() or not Campaign.PLAYABLE.get(id,{}).get("auto_field_tools",false):return false
		priority_sample["auto_field_tools"]=true
	if state.resource_priority.has("field_crystal_intake"):
		if not state.resource_priority.field_crystal_intake is bool or not state.resource_priority.field_crystal_intake or not Campaign.PLAYABLE.get(id,{}).get("field_crystal_intake",false) or not state.collect_piles or state.battery_mode or not state.stored_crystal_goal or state.goal!=Campaign.PLAYABLE[id].goal:return false
		priority_sample["field_crystal_intake"]=true
	if state.resource_priority.has("field_stud_super"):
		if not is_same(state.resource_priority.field_stud_super,true) or not state.resource_priority.get("field_stud_workshop",false) or id!="m18":return false
		priority_sample["field_stud_super"]=true
	if state.resource_priority.has("field_stud_refinery"):
		if not state.resource_priority.field_stud_refinery is bool or not state.resource_priority.field_stud_refinery or not state.resource_priority.get("field_stud_workshop",false) or id!="m18":return false
		priority_sample["field_stud_refinery"]=true
	if state.resource_priority.has("field_stud_workshop"):
		if not state.resource_priority.field_stud_workshop is bool or not state.resource_priority.field_stud_workshop or id!="m18" or not state.collect_piles or not state.stored_crystal_goal or state.goal!=35:return false
		priority_sample["field_stud_workshop"]=true
	if state.resource_priority.has("uneven_shore"):
		if id!="m19" or not is_same(state.resource_priority.uneven_shore,true) or not is_same(state.resource_priority.get("shore_field_store"),true):return false
		for c:Vector2i in Simulation.SHORE_GROUND.CELLS:
			if state.cells.get(c)!="floor" or state.cells.get(c+Vector2i.LEFT)!="water":return false
			for table in [state.structures,state.construction_sites]:
				if table.has(c) and (not table[c] is Dictionary or table[c].get("kind") not in ["road","docks"]):return false
		priority_sample["uneven_shore"]=true
	if state.resource_priority.has("shore_dock_return"):
		if id!="m19" or not is_same(state.resource_priority.shore_dock_return,true) or not state.docks_footprint_enabled or not is_same(state.resource_priority.get("paid_air_salvage"),true) or not is_same(state.resource_priority.get("voluntary_evacuation"),true):return false
		priority_sample["shore_dock_return"]=true
	if state.resource_priority.has("paid_air_salvage"):
		if not is_same(state.resource_priority.paid_air_salvage,true) or not state.oxygen_economy or state.get("classic_building_return",false):return false
		match id:
			"m21":
				if not is_same(state.resource_priority.get("air_raiders_port"),true) or not is_same(state.resource_priority.get("field_crystal_intake"),true):return false
				# This scenario starts with a free station; no purchase can be inferred for it.
				var initial=state.structures.get(Vector2i(1,8))
				if not initial is Dictionary or initial.get("kind")!="support_station" or initial.has("building_paid"):return false
			"m19":
				if not is_same(state.resource_priority.get("field_site_supply"),true) or not state.resource_priority.has("shore_port_crew") or not state.stored_crystal_goal or state.goal!=35 or (state.base!=Vector2i(3,8) and not _relocated_primary(state)):return false
			_:return false
		priority_sample["paid_air_salvage"]=true
	if state.resource_priority.has("field_building_return"):
		if not is_same(state.resource_priority.field_building_return,true) or not state.collect_piles or state.get("classic_building_return",false) or not Campaign.PLAYABLE.get(id,{}).get("field_building_return",false):return false
		if id=="m23":
			if state.battery_mode or not state.resource_priority.has("basics_crew_port") or not state.oxygen_economy or not state.stored_crystal_goal or state.goal!=45 or state.base!=Vector2i(3,8):return false
		elif id in ["m13","m15","m17","m18","m22"]:
			# Explicit fresh expedition capability, never synthesized for older slots.
			var scenario:Dictionary=Campaign.PLAYABLE[id]
			if state.battery_mode or not state.strict_tools or not state.fog_enabled or not state.stored_crystal_goal or state.goal!=scenario.goal or state.width!=scenario.rows[0].length() or state.height!=scenario.rows.size():return false
			if id in ["m13","m15","m22"] and (not state.oxygen_economy or state.resource_priority.get("air_reference_crew")!=scenario.air_reference_crew or not state.reinforcements_enabled):return false
			if id=="m13" and not state.food_enabled:return false
			if id=="m17" and not is_same(state.resource_priority.get("lava_truck_fleet"),true):return false
			if id=="m18" and not is_same(state.resource_priority.get("oresome_freight_loop"),true):return false
			if id=="m22" and not is_same(state.resource_priority.get("lake_light_fleet"),true):return false
		elif id in ["m07","m09","m11","m12","m14","m25"]:
			var scenario:Dictionary=Campaign.PLAYABLE[id]
			var anchors:Dictionary={"m07":Vector2i(3,12),"m09":Vector2i(3,13),"m11":Vector2i(3,8),"m12":Vector2i(3,8),"m14":Vector2i(24,11),"m25":Vector2i(4,9)}
			# All six are ordinary physical bank receipts, with two recovery
			# objectives (no crystal quota) and one special zero-stock grid.
			if state.battery_mode or state.classic_power or not state.fog_enabled or state.width!=scenario.rows[0].length() or state.height!=scenario.rows.size() or state.base!=anchors[id] or state.goal!=scenario.goal or state.stored_crystal_goal!=bool(scenario.get("stored_crystal_goal",false)) or state.strict_tools!=bool(scenario.get("strict_tools",false)) or state.work_tempo!=Campaign.tempo_for_mission(id) or not state.allowed_modes.is_empty():return false
			if state.rescue_goal!=int(scenario.get("rescue_goal",0)) or state.recover_cell!=scenario.get("recover_cell",Simulation.NONE) or state.recover_to_base!=bool(scenario.get("recover_to_base",false)):return false
			if state.oxygen_economy!=bool(scenario.get("oxygen_economy",false)) or state.reinforcements_enabled!=bool(scenario.get("reinforcements_enabled",false)):return false
			if id in ["m09","m12","m14"] and state.resource_priority.get("air_reference_crew")!=scenario.air_reference_crew:return false
			if id=="m09" and not is_same(state.resource_priority.get("frozen_grid_reserve"),true):return false
			if id=="m11" and not (state.strict_sailor and state.strict_explosives_training and is_same(state.resource_priority.get("depot_quarry_kit"),true)):return false
			if id=="m12" and not (state.vehicle_parking and state.resource_priority.has("rescue_port_crew") and is_same(state.resource_priority.get("voluntary_evacuation"),true)):return false
			if id=="m14" and not (state.resource_priority.has("passage_lava") and is_same(state.resource_priority.get("voluntary_evacuation"),true)):return false
			if id=="m25" and not (is_same(state.resource_priority.get("finale_truck_fleet"),true) and is_same(state.resource_priority.get("finale_crew_port"),true) and state.resource_priority.has("finale_cavern_patrol")):return false
		elif id in ["m06","m19","m21"]:
			var scenario:Dictionary=Campaign.PLAYABLE[id]
			if state.battery_mode or state.classic_power or not state.fog_enabled or not state.strict_tools or state.width!=scenario.rows[0].length() or state.height!=scenario.rows.size() or state.goal!=scenario.goal or state.work_tempo!=Campaign.tempo_for_mission(id) or state.allowed_modes!=scenario.get("allowed_modes",[]) or state.staged_build!=bool(scenario.get("staged_build",false)) or state.stored_crystal_goal!=bool(scenario.get("stored_crystal_goal",false)):return false
			if id=="m06":
				if state.base!=Vector2i(2,3) or state.oxygen_economy or state.recover_cell!=Vector2i(10,3) or not state.recover_to_base or not state.require_blast or not state.strict_driver or not state.strict_explosives_training or not state.reinforcements_enabled or not is_same(state.resource_priority.get("three_quarry_faces"),true) or not is_same(state.resource_priority.get("field_site_supply"),true):return false
			else:
				if not state.oxygen_economy or not state.reinforcements_enabled or not is_same(state.resource_priority.get("paid_air_salvage"),true) or not is_same(state.resource_priority.get("voluntary_evacuation"),true):return false
				if id=="m19" and (not state.resource_priority.has("shore_port_crew") or not is_same(state.resource_priority.get("shore_dock_return"),true) or not is_same(state.resource_priority.get("field_site_supply"),true) or (state.base!=Vector2i(3,8) and not _relocated_primary(state))):return false
				if id=="m21" and (state.base!=Vector2i(3,8) or not is_same(state.resource_priority.get("air_raiders_port"),true) or not is_same(state.resource_priority.get("field_crystal_intake"),true)):return false
		elif id!="m16" or not state.battery_mode:return false
		priority_sample["field_building_return"]=true
	# A historical M13 can restore its original food-free rules. A fresh
	# canteen only belongs to the actual crew-air, 20-stock expedition.
	if id=="m13" and state.food_enabled:
		if state.food_seconds!=Campaign.PLAYABLE.m13.food_seconds or not state.oxygen_economy or state.resource_priority.get("air_reference_crew")!=5 or state.goal!=20 or not state.stored_crystal_goal:return false
	if id=="m12" and state.collect_piles and (not state.oxygen_economy or not state.reinforcements_enabled or state.resource_priority.get("air_reference_crew")!=3):return false
	if id=="m15" and state.reinforcements_enabled!=state.oxygen_economy:return false
	if id=="m22" and (state.reinforcements_enabled!=state.oxygen_economy or (state.resource_priority.has("lake_light_fleet") and not state.oxygen_economy and state.workers.size()!=6)):return false
	if state.resource_priority.has("air_reference_crew"):
		var air_ref=state.resource_priority.air_reference_crew
		var scenario:Dictionary=Campaign.PLAYABLE.get(id,{})
		if not air_ref is int or air_ref<=0 or air_ref!=scenario.get("air_reference_crew",-1) or not state.oxygen_economy or state.staged_build!=bool(scenario.get("staged_build",false)) or state.oxygen_capacity!=float(scenario.get("oxygen_seconds",-1.)):return false
		if id in ["m08","m12"]:
			# Rescue signals and optional arrivals are separate. A pending
			# teleport has no roster entry until a miner physically appears.
			var arrivals=state.resource_priority.get("rescue_port_crew",[])
			if state.reinforcements_enabled!=state.resource_priority.has("rescue_port_crew") or not arrivals is Array:return false
			var previous:int=air_ref-1
			for ix in arrivals:
				if not ix is int or ix<=previous or ix>=state.workers.size():return false
				previous=ix
			for ix in data.get("service",{}).get("assigned",{}):
				if not ix in arrivals:return false
			if state.reinforcements_enabled:priority_sample["rescue_port_crew"]=arrivals
		if id=="m08":
			var arrivals=state.resource_priority.get("rescue_port_crew",[])
			if state.rescue_goal!=scenario.rescue_goal or state.goal!=0 or state.shield_enabled or state.water_rescue_goal!=0:return false
			if state.rescued<0 or state.rescued>state.rescue_goal or state.workers.size()!=air_ref+state.rescued+arrivals.size() or state.stranded.size()!=state.rescue_goal-state.rescued:return false
			if state.finished!=(state.rescued==state.rescue_goal):return false
			var unseen:Dictionary={}
			for site in state.stranded:
				if unseen.has(site) or site.y<0 or site.y>=scenario.rows.size() or site.x<0 or site.x>=scenario.rows[site.y].length() or scenario.rows[site.y][site.x]!="N":return false
				unseen[site]=true
		if id=="m12":
			# Optional finds never form a victory quota or a pending teleport.
			if state.width!=27 or state.height!=17 or state.base!=Vector2i(3,8) or not state.fog_enabled or not state.vehicle_parking or not state.strict_tools or not state.stored_crystal_goal or state.goal!=20 or state.reinforcements_enabled!=is_same(state.resource_priority.get("voluntary_evacuation"),true) or state.rescue_goal!=0 or state.water_rescue_goal!=0 or state.water_rescued!=0:return false
			if state.rescued<0 or state.rescued>4 or state.workers.size()!=air_ref+state.rescued+state.resource_priority.get("rescue_port_crew",[]).size() or state.stranded.size()!=4-state.rescued:return false
			var unseen:Dictionary={}
			for site in state.stranded:
				if unseen.has(site) or site.y<0 or site.y>=scenario.rows.size() or site.x<0 or site.x>=scenario.rows[site.y].length() or scenario.rows[site.y][site.x]!="N":return false
				unseen[site]=true
		if id=="m15":
			if not state.reinforcements_enabled or state.width!=scenario.rows[0].length() or state.height!=scenario.rows.size() or state.base!=Vector2i(3,7) or state.workers.size()<air_ref or state.goal!=25 or not state.stored_crystal_goal or state.monster_kind!="ice" or not is_same(state.get("classic_ice_meal"),true) or not state.fog_enabled or not state.collect_piles or not state.strict_tools or not state.stranded.is_empty() or state.rescued!=0:return false
			if not state.pending_reinforcement.is_empty():
				var port=state.pending_reinforcement.get("cell")
				if not port is Vector2i or not state.revealed.has(port) or state.structures.get(port,{}).get("kind","") not in ["tool_store","teleport_pad"]:return false
			for ix in data.get("service",{}).get("assigned",{}):
				if int(ix)<air_ref:return false
		if id=="m22":
			if not state.resource_priority.has("lake_light_fleet") or not state.reinforcements_enabled or state.workers.size()<air_ref or not state.stranded.is_empty() or state.rescued!=0 or state.rescue_goal!=0 or state.water_rescue_goal!=0:return false
			if not state.pending_reinforcement.is_empty():
				var port=state.pending_reinforcement.get("cell")
				if not port is Vector2i or not state.revealed.has(port) or state.structures.get(port,{}).get("kind","") not in ["tool_store","teleport_pad"]:return false
			for ix in data.get("service",{}).get("assigned",{}):
				if int(ix)<air_ref:return false
		if id=="m23":
			if state.base!=Vector2i(3,8) or state.width!=31 or state.height!=20 or state.goal!=45 or not state.stored_crystal_goal or state.work_tempo!=Simulation.PcTempo.LOOSE_WALL_ONLY or state.monster_kind!="rock" or not state.fog_enabled or not state.collect_piles or state.workers.size()<air_ref or not state.stranded.is_empty() or state.rescued!=0:return false
			var holes:Array=Campaign.M23_FIVE_HOLES if state.resource_priority.has("basics_five_holes") else Campaign.M23_LEGACY_HOLES
			if state.stock_slug.get("air_reference")!=state.oxygen_capacity or state.stock_slug.get("dens")!=holes:return false
		priority_sample["air_reference_crew"]=air_ref
	elif Campaign.PLAYABLE.get(id,{}).has("air_reference_crew") and state.oxygen_economy:
		return false # Do not infer a new crew baseline from an older slot.
	if state.resource_priority.has("basics_five_holes"):
		if id!="m23" or not is_same(state.resource_priority.basics_five_holes,true) or not state.oxygen_economy or not state.resource_priority.has("basics_rock_chamber") or not is_same(state.resource_priority.get("field_building_return"),true):return false
		var claimed:Dictionary={}
		for m in state.monsters:
			if not m is Dictionary:return false
			if m.get("kind")!="slug":continue
			var den=m.get("den")
			if den not in Campaign.M23_FIVE_HOLES or claimed.has(den):return false
			claimed[den]=true
		priority_sample["basics_five_holes"]=true
	if state.resource_priority.has("basics_exposed_holes"):
		if not priority_sample.has("basics_five_holes") or not is_same(state.resource_priority.basics_exposed_holes,true):return false
		for c in Campaign.M23_FIVE_HOLES:
			if state.roads.has(c):return false
		for records in [state.structures,state.construction_sites]:
			for c in records:
				var record=records[c]
				if not c is Vector2i or not record is Dictionary or not record.get("kind") is String:return false
				for p in Simulation.slug_footprint(c,record.kind,Simulation.slug_record_facing(record)):
					if p in Campaign.M23_FIVE_HOLES:return false
		priority_sample["basics_exposed_holes"]=true
	if state.resource_priority.has("basics_crew_port"):
		if id!="m23" or not is_same(state.resource_priority.basics_crew_port,true) or not state.reinforcements_enabled or state.resource_priority.get("air_reference_crew")!=9:return false
		if not state.pending_reinforcement.is_empty():
			var port=state.pending_reinforcement.get("cell")
			if not port is Vector2i or not state.revealed.has(port) or state.structures.get(port,{}).get("kind","") not in ["tool_store","teleport_pad"]:return false
		for ix in data.get("service",{}).get("assigned",{}):
			if int(ix)<9:return false
		priority_sample["basics_crew_port"]=true
	elif id=="m23" and (state.reinforcements_enabled or (state.oxygen_economy and state.workers.size()!=9)):return false
	if id=="m20" and state.hq_cell==Campaign.M20_SHORE_HQ:
		if state.base!=state.hq_cell or not is_same(state.resource_priority.get("gauntlet_foot_contact"),true):return false
		for p in [Vector2i(26,14),Vector2i(27,14),Vector2i(25,16),Vector2i(26,16)]:
			if state.cells.get(p)!="solid_rock":return false
		for p in Campaign.M20_SHORE_FACES:
			if state.cells.get(p) not in ["wall","rubble","floor"]:return false
	if state.resource_priority.has("gauntlet_rock_chassis"):
		if id!="m20" or not is_same(state.resource_priority.gauntlet_rock_chassis,true) or not is_same(state.resource_priority.get("gauntlet_foot_contact"),true) or state.hq_cell!=Campaign.M20_SHORE_HQ:return false
		var lost:bool=is_same(state.resource_priority.get("gauntlet_digger_lost"),true)
		if state.resource_priority.has("gauntlet_digger_lost") and (not lost or not is_same(state.resource_priority.get("gauntlet_east_contact"),true)):return false
		var mounted_diggers:Array=state.workers.filter(func(w):return w is Dictionary and w.get("vehicle")=="small_digger")
		var parked_diggers:Array=state.parked_vehicles.values().filter(func(r):return r is Dictionary and r.get("kind")=="small_digger")
		if mounted_diggers.size()+parked_diggers.size()!=(0 if lost else 1) or mounted_diggers.any(func(w):return not Simulation.GauntletDiggerContact.eligible(w,false)) or parked_diggers.any(func(r):return not Simulation.GauntletDiggerContact.eligible(r,true)):return false
		priority_sample["gauntlet_rock_chassis"]=true
		if lost:priority_sample["gauntlet_digger_lost"]=true
	elif state.resource_priority.has("gauntlet_digger_lost"):return false
	if state.resource_priority.has("gauntlet_foot_contact"):
		if id!="m20" or not state.resource_priority.has("gauntlet_east_contact") or not is_same(state.resource_priority.gauntlet_foot_contact,true):return false
		priority_sample["gauntlet_foot_contact"]=true
	if state.resource_priority.has("gauntlet_east_contact"):
		var opened=state.resource_priority.gauntlet_east_contact
		var rows:Array=Campaign.PLAYABLE.m20.rows
		if id!="m20" or not opened is bool or state.width!=rows[0].length() or state.height!=rows.size() or state.base not in [Vector2i(26,14),Campaign.M20_SHORE_HQ] or state.hq_cell!=state.base or state.goal!=0 or not state.fog_enabled or not state.vehicle_parking or state.oxygen_economy or state.work_tempo!=Simulation.PcTempo.LOOSE_WALL_ONLY or state.cargo_carrier_cell!=Vector2i(23,14) or not state.resource_priority.get("field_belt",false):return false
		if state.cells.get(Simulation.GAUNTLET_ROCK_DEN)!="floor" or opened!=Simulation.GAUNTLET_EAST_GATES.any(func(p):return state.cells.get(p) in ["rubble","floor"]):return false
		for p in Simulation.GAUNTLET_EAST_GATES:
			if state.cells.get(p) not in [("wall" if p==Simulation.GAUNTLET_EAST_GATES[0] else "hard_rock"),"floor","rubble"]:return false
		if state.monsters.size()!=(1 if opened else 0) or (opened and (not state.monsters[0] is Dictionary or state.monsters[0].get("kind")!="rock" or state.monsters[0].get("den")!=Simulation.GAUNTLET_ROCK_DEN)):return false
		priority_sample["gauntlet_east_contact"]=opened
	elif id=="m20" and state.work_tempo==Simulation.PcTempo.LOOSE_WALL_ONLY and is_same(state.resource_priority.get("field_belt"),true) and state.monsters.is_empty():return false
	if state.resource_priority.has("basics_belt_exchange"):
		if id!="m23" or not is_same(state.resource_priority.basics_belt_exchange,true) or not is_same(state.resource_priority.get("basics_sonic_belt"),true):return false
		priority_sample["basics_belt_exchange"]=true
	if state.resource_priority.has("basics_sonic_belt"):
		if id!="m23" or not is_same(state.resource_priority.basics_sonic_belt,true) or not state.resource_priority.has("basics_rock_chamber") or not is_same(state.resource_priority.get("field_belt"),true):return false
		priority_sample["basics_sonic_belt"]=true
	if state.resource_priority.has("basics_rock_chamber"):
		var opened=state.resource_priority.basics_rock_chamber
		var face=state.cells.get(Simulation.BASICS_ROCK_GATE)
		if id!="m23" or not opened is bool or not is_same(state.resource_priority.get("basics_crew_port"),true) or face not in ["wall","floor","rubble"] or opened!=(face!="wall"):return false
		var rocks:Array=state.monsters.filter(func(m):return m is Dictionary and m.get("kind")=="rock")
		if rocks.size()!=(2 if opened else 0):return false
		for den in Simulation.BASICS_ROCK_DENS:
			if opened and not rocks.any(func(m):return m.get("den")==den):return false
		priority_sample["basics_rock_chamber"]=opened
	elif id=="m23" and state.resource_priority.has("basics_crew_port") and state.cells.get(Simulation.BASICS_ROCK_GATE)=="wall":return false
	# Fresh Air Raiders uses the existing seven-person reserve denominator
	# and the generic recruitment queue; the separate literal marker must
	# never grant a port to a historical fixed-roster expedition.
	if state.resource_priority.has("air_raiders_port"):
		var scenario:Dictionary=Campaign.PLAYABLE.m21
		if id!="m21" or not is_same(state.resource_priority.air_raiders_port,true) or not state.reinforcements_enabled or not is_same(state.resource_priority.get("voluntary_evacuation"),true):return false
		if state.width!=scenario.rows[0].length() or state.height!=scenario.rows.size() or state.base!=Vector2i(3,8) or state.work_tempo!=Simulation.PcTempo.LOOSE_WALL_ONLY or not state.fog_enabled or not state.strict_tools or not state.collect_piles or not state.vehicle_parking or not state.allowed_modes.is_empty() or not is_same(state.resource_priority.get("auto_field_tools"),true) or not is_same(state.resource_priority.get("field_belt"),true):return false
		if not state.oxygen_economy or state.oxygen_capacity!=80.0 or state.shield_enabled or state.staged_build or not state.stored_crystal_goal or state.goal!=40 or not is_same(state.get("classic_ice_drop"),true) or not is_same(state.get("classic_ice_meal"),true):return false
		if state.workers.size()<7 or state.rescue_goal!=0 or state.rescued!=0 or state.water_rescue_goal!=0 or state.water_rescued!=0 or not state.stranded.is_empty():return false
		if state.recover_cell!=NO_CELL or state.hq_cell!=NO_CELL or state.require_road or state.require_vehicle or state.require_blast or state.require_landslide_clear or not state.require_building.is_empty() or not state.required_vehicle_kind.is_empty() or not state.required_tools.is_empty() or state.truck_delivery_goal!=0 or state.monster_goal!=0 or state.move_goal_cell!=NO_CELL:return false
		if state.finished!=(state.crystals>=40) or (state.finished and state.failed):return false
		# A valid pending order may WAIT for power, capacity or a clear bay.
		# Its port, however, must still be a known legitimate teleport origin.
		if not state.pending_reinforcement.is_empty():
			var port=state.pending_reinforcement.get("cell")
			if not port is Vector2i or not state.revealed.has(port) or state.structures.get(port,{}).get("kind","") not in ["tool_store","teleport_pad"]:return false
		priority_sample["air_raiders_port"]=true
	elif id=="m21" and state.reinforcements_enabled:return false
	if state.resource_priority.has("support_outcrop"):
		if id!="t02" or not is_same(state.resource_priority.support_outcrop,true) or state.width!=11 or state.height!=11 or state.base!=Vector2i(2,3) or state.goal!=1 or not state.fog_enabled or not state.excavation_rubble or not state.strict_tools or not state.collect_piles or state.required_tools!=["drill","shovel","hammer"]:return false
		var support:=Simulation.supported_outcrop_tiles(state.cells)
		for row in range(7,9):
			for col in range(4,7):
				var expected:String="hard_rock" if col==6 else ("dirt" if row==7 else "wall")
				var pos:=Vector2i(col,row)
				if state.cells.get(pos) not in [expected,"rubble","floor"] or (state.cells[pos]==expected and not support.has(pos)):return false
		priority_sample["support_outcrop"]=true
	elif id=="t02" and state.width==11 and state.height==11 and state.required_tools==["drill","shovel","hammer"]:return false
	if state.resource_priority.has("passage_lava"):
		var reached=state.resource_priority.passage_lava
		if id!="m14" or not reached is int or reached<0 or reached>Simulation.PASSAGE_GATES.size() or state.base!=Vector2i(24,11) or state.width!=28 or state.height!=18 or not state.fog_enabled or state.monster_kind!="lava" or state._monster_delay!=18. or not state.resource_priority.get("voluntary_evacuation",false):return false
		var used:Dictionary={}
		for i in reached:
			if not Simulation.PASSAGE_GATES[i].any(func(p):return state.revealed.has(p) and state.cells.get(p) in ["floor","rubble","lava"]):return false
		for m in state.monsters:
			if not m is Dictionary or m.get("kind")!="lava" or m.get("den") not in Simulation.PASSAGE_DENS.slice(0,reached) or used.has(m.den):return false
			used[m.den]=true
		priority_sample["passage_lava"]=reached
	elif id=="m14" and state.resource_priority.has("voluntary_evacuation") and state.monsters.size()!=2:return false
	if state.resource_priority.has("voluntary_evacuation"):
		if not state.resource_priority.voluntary_evacuation is bool or not state.resource_priority.voluntary_evacuation or state.shield_enabled or not state.oxygen_economy or not Campaign.PLAYABLE.get(id,{}).get("voluntary_evacuation",false):return false
		match id:
			"m04":
				if not state.reinforcements_enabled or state.require_building!="support_station":return false
			"m12":
				if not state.reinforcements_enabled or not state.resource_priority.has("rescue_port_crew") or state.resource_priority.get("air_reference_crew")!=3:return false
			"m14":
				if state.reinforcements_enabled or not state.stored_crystal_goal or state.goal!=20 or state.resource_priority.get("air_reference_crew")!=5:return false
			"m19":
				if not state.reinforcements_enabled or not state.resource_priority.has("shore_port_crew") or not is_same(state.resource_priority.get("paid_air_salvage"),true) or state.resource_priority.get("air_reference_crew")!=6:return false
			"m21":
				if state.reinforcements_enabled!=is_same(state.resource_priority.get("air_raiders_port"),true) or not state.stored_crystal_goal or state.goal!=40 or not state.vehicle_parking or state.oxygen_capacity!=80.:return false
				if not state.reinforcements_enabled and state.workers.size()!=7:return false
			_:return false
		priority_sample["voluntary_evacuation"]=true
	if state.resource_priority.has("field_belt"):
		if not state.resource_priority.field_belt is bool or not state.resource_priority.field_belt or not state.resource_priority.get("auto_field_tools",false) or not Campaign.PLAYABLE.get(id,{}).get("field_belt",false):return false
		priority_sample["field_belt"]=true
	# Frozen Frenzy has its own optional Pusher-only field capability.
	# Do not route a rescue/transport mission through the stock-defense
	# schema or grant Freezer and other historical rock-only actions.
	if state.resource_priority.has("ice_field_pusher"):
		if id!="m09" or not is_same(state.resource_priority.ice_field_pusher,true) or not state.defense_alert_enabled or state.get("classic_store_strike",false):return false
		if state.width!=27 or state.height!=18 or state.base!=Vector2i(3,13) or state.work_tempo!=Simulation.PcTempo.STANDARD or state.goal!=0 or state.stored_crystal_goal or state.recover_cell!=Vector2i(24,14) or state.recover_to_base or not state.allowed_modes.is_empty():return false
		if not state.fog_enabled or not state.collect_piles or state.strict_tools or state.shield_enabled or not state.oxygen_economy or state.oxygen_capacity!=100.0 or state.resource_priority.get("air_reference_crew")!=3 or not is_same(state.get("classic_ice_drop"),true) or not is_same(state.get("classic_ice_meal"),true):return false
		for key in ["field_rubble_shovel","personal_rubble_order","observed_brace_route"]:
			if not is_same(state.resource_priority.get(key),true):return false
		for key in ["field_defense","field_alarm_only","field_pusher","field_guard_duty"]:
			if state.resource_priority.has(key):return false
		if state.monster_kind!="ice" or state._monster_delay!=5.0 or state.monsters.size()!=1 or not state.monsters[0] is Dictionary or state.monsters[0].get("kind")!="ice" or state.monsters[0].get("den")!=Vector2i(10,10):return false
		priority_sample["ice_field_pusher"]=true
	if state.resource_priority.has("transport_guard_post"):
		if not priority_sample.has("ice_field_pusher") or not is_same(state.resource_priority.transport_guard_post,true):return false
		priority_sample["transport_guard_post"]=true
	# Hot Stuff keeps its existing damage alarm, but only a separately
	# marked expedition with the authored pocket may field a Lava Pusher.
	if state.resource_priority.has("lava_field_pusher"):
		if not ((id=="m24" and priority_sample.has("lava_pocket_seam")) or (id=="m17" and priority_sample.has("lava_truck_fleet"))):return false
		if not is_same(state.resource_priority.lava_field_pusher,true) or not is_same(state.resource_priority.get("field_alarm_only"),true) or not state.defense_alert_enabled or not is_same(state.get("classic_lava_meal"),true) or state.monster_kind!="lava":return false
		for key in ["field_defense","field_pusher","field_guard_duty","ice_field_pusher"]:
			if state.resource_priority.has(key):return false
		priority_sample["lava_field_pusher"]=true
	elif id=="m17" and state.defense_alert_enabled:return false
	if state.resource_priority.has("field_defense"):
		if not state.resource_priority.field_defense is bool or not state.resource_priority.field_defense or not state.defense_alert_enabled or not state.stored_crystal_goal or state.get("classic_store_strike",false) or not Campaign.PLAYABLE.get(id,{}).get("field_defense",false):return false
		priority_sample["field_defense"]=true
	elif state.resource_priority.has("field_alarm_only"):
		if not state.resource_priority.field_alarm_only is bool or not state.resource_priority.field_alarm_only or not state.defense_alert_enabled or not state.stored_crystal_goal or state.get("classic_store_strike",false) or not Campaign.PLAYABLE.get(id,{}).get("field_alarm_only",false):return false
		priority_sample["field_alarm_only"]=true
	elif id!="t08" and state.defense_alert_enabled and not is_same(state.resource_priority.get("ice_field_pusher"),true):return false
	if state.resource_priority.has("field_pusher"):
		if not state.resource_priority.field_pusher is bool or not state.resource_priority.field_pusher or not state.resource_priority.get("field_defense",false) or not Campaign.PLAYABLE.get(id,{}).get("field_pusher",false):return false
		priority_sample["field_pusher"]=true
	if state.resource_priority.has("field_guard_duty"):
		if not state.resource_priority.field_guard_duty is bool or not state.resource_priority.field_guard_duty or not state.resource_priority.get("field_defense",false) or not Campaign.PLAYABLE.get(id,{}).get("field_guard_duty",false):return false
		priority_sample["field_guard_duty"]=true
	if state.resource_priority.has("field_light_guard"):
		if id!="m25" or not is_same(state.resource_priority.field_light_guard,true) or not priority_sample.has("field_guard_duty") or not Campaign.PLAYABLE.get(id,{}).get("field_light_guard",false):return false
		priority_sample["field_light_guard"]=true
	if state.resource_priority.has("crew_respects_post"):
		if not is_same(state.resource_priority.crew_respects_post,true) or not (priority_sample.has("field_guard_duty") or priority_sample.has("lava_field_pusher") or priority_sample.has("ice_field_pusher")):return false
		priority_sample["crew_respects_post"]=true
	if state.resource_priority.has("emergency_pad_barriers"):
		if id!="m04" or not is_same(state.resource_priority.emergency_pad_barriers,true) or not state.staged_build or not state.oxygen_economy or state.require_building!="support_station" or not state.resource_priority.get("voluntary_evacuation",false):return false
		priority_sample["emergency_pad_barriers"]=true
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
	if not _valid_stock_ambushes(state) or not _valid_stock_slug(state) or not _valid_carrier(state) or not _valid_parked(state, id) or not _valid_population_slug(state) or not _valid_reinforcement(state) or not _valid_ceiling_hazards(state) or not _valid_batteries(state) or not _valid_records(state,id) or not _valid_workers(defaults, state, id, data.get("service",{}), id == "t11" or bool(state.resource_priority.get("field_belt",false))) or not _valid_new_state(state) or not _valid_collapse_state(state) or not _valid_assisted_drilling(state):
		return false
	if not _valid_field_site_supply(id,state) or not _valid_personal_rubble_fetch(id,state):return false
	for crystal_seam in crystal_seams:
		if not _valid_staged_crystal_claim(state,crystal_seam):return false
	return state.food_seconds >= 2.0 and state.food_seconds <= 3600.0 and state.elapsed_ticks >= -1 and state.elapsed_ticks <= Simulation.MAX_ELAPSED_TICKS and state.crystals >= 0 and state.ore >= 0 and state.studs >= 0 and state.oxygen_remaining >= -1.0 and state._clock >= -0.000001

# An independent and initially exposed front, unlike the sealed eastern pocket.
static func _valid_northwest_salvage(state:Dictionary)->bool:
	if not state.staged_seams.has(Simulation.NW_SALVAGE_HOST) or state.cells.get(Vector2i(7,3))!="lava":return false
	for p in [Vector2i(0,3),Vector2i(1,2),Vector2i(1,4)]:
		if state.cells.get(p)!="solid_rock":return false
	for p in [Vector2i(24,2),Vector2i(26,2),Vector2i(28,2),Vector2i(26,6)]:
		if state.cells.get(p) not in ["wall","floor","rubble"]:return false
	var exposed:=true
	for p:Vector2i in Simulation.NW_SALVAGE_LANE:
		if state.structures.has(p) or state.construction_sites.has(p) or state.parked_vehicles.has(p):return false
		var active:int=state._erosion_cells.count(p)
		var aged:bool=state._erosion_age.has(p)
		var cracked:bool=state.erosion_cracks.has(p)
		var bonus:bool=state._erosion_bonus_cells.has(p)
		if state.cells[p]=="lava":
			if not exposed or active!=0 or aged or cracked or bonus or state.piles.has(p) or state.roads.has(p):return false
			continue
		if state.cells[p] not in ["floor","rubble"] or active!=1 or aged!=cracked or (bonus and not aged):return false
		if aged:
			var duration:=5.0+(3.0 if bonus else 0.0)
			var age:float=state._erosion_age[p]
			if not exposed or age<=0.0 or age>=duration or not is_equal_approx(state.erosion_cracks[p],age/duration):return false
		exposed=false
	if state.cells[Simulation.NW_SALVAGE_LANE.back()]=="lava" and state.queued.has(Simulation.NW_SALVAGE_HOST):return false
	return true

# M24's optional four-drop seam seals an authored pocket. Survey knowledge
# does not start erosion; depletion is the only activation. The existing
# five/three-second erosion clock remains the sole timer.
static func _valid_lava_pocket_seam(state:Dictionary,host:Vector2i)->bool:
	if state.width!=31 or state.height!=20 or state.base!=Vector2i(3,8) or state.work_tempo!=Simulation.PcTempo.HOT_STUFF_HEAVY or state.goal!=45 or not state.stored_crystal_goal or state.oxygen_economy or state.oxygen_remaining<0.0 or state.oxygen_remaining>235.0 or not state.fog_enabled or not state.collect_piles or not state.strict_tools or not state.strict_repair or not state.vehicle_parking or state.staged_build or not state.allowed_modes.is_empty():return false
	if state._erosion_seconds!=5.0 or state._erosion_road_bonus!=3.0 or not state.defense_alert_enabled:return false
	for key in ["classic_grinder_delivery","classic_digger_upgrades","classic_truck_upgrades","classic_hover_upgrades","classic_dozer_upgrades","classic_dozer_engine","classic_dozer_cargo","classic_building_return","classic_bat_drop","classic_bat_panic","classic_lava_meal"]:
		if not is_same(state.get(key),true):return false
	for key in ["auto_field_tools","field_belt","field_alarm_only"]:
		if not is_same(state.resource_priority.get(key),true):return false
	var survey=state.resource_priority.get("station_survey")
	if not survey is Dictionary or not survey.has("mobile") or not is_same(survey.get("parked"),true):return false
	for solid in [Vector2i(23,13),Vector2i(23,14),Vector2i(25,14),Vector2i(24,12)]:
		if state.cells.get(solid)!="solid_rock":return false
	if state.cells.get(Vector2i(24,13))!="lava":return false
	for exchanged in [Vector2i(24,17),Vector2i(27,17),Vector2i(28,15)]:
		if state.cells.get(exchanged) not in ["wall","floor","rubble"]:return false
	if state.staged_seams.size()!=(2 if state.resource_priority.has("northwest_salvage") else 1) or not state.staged_seams.has(host):return false
	var remaining:int=state.staged_seams[host]
	var lane:=[Vector2i(24,14),host,Vector2i(24,16)]
	var previous_lava:=true
	for at:Vector2i in lane:
		# This lane can hold a road and loose material, never a permanent
		# building. Outer predisposition prevents such a payment at runtime.
		if state.structures.has(at) or state.construction_sites.has(at) or state.parked_vehicles.has(at):return false
		var count:int=state._erosion_cells.count(at)
		var aged:bool=state._erosion_age.has(at)
		var cracked:bool=state.erosion_cracks.has(at)
		var bonus:bool=state._erosion_bonus_cells.has(at)
		if remaining>0:
			# The outer dry approach is already authored as at-risk terrain
			# (roads may precede the breach, permanent buildings may not).
			var expected:=1 if at==lane[2] else 0
			if count!=expected or aged or cracked or bonus:return false
			if at==host:
				if state.cells[at]!="crystal":return false
			elif at==lane[0]:
				if state.cells[at]!="floor":return false
			elif state.cells[at] not in ["floor","rubble"]:return false
			continue
		if state.cells[at]=="lava":
			if not previous_lava or count!=0 or aged or cracked or bonus or state.roads.has(at) or state.piles.has(at):return false
			continue
		if state.cells[at] not in ["floor","rubble"] or count!=1 or aged!=cracked or (bonus and not aged):return false
		if aged:
			var duration:=5.0+(3.0 if bonus else 0.0)
			var age:float=state._erosion_age[at]
			if not previous_lava or age<=0.0 or age>=duration or not is_equal_approx(state.erosion_cracks[at],age/duration) or (bonus and not state._erosion_bonus_cells[at]):return false
		previous_lava=false
	return true

# Restrict only active intact crystal seams; at zero ordinary rubble clearing,
# floor occupation and subsequent legal construction use the existing rules.
static func _valid_staged_crystal_claim(state:Dictionary,cell:Vector2i)->bool:
	if state.staged_seams[cell]==0:return true
	if state.assisted_drill_work.has(cell) or state.mobile_mining_work.has(cell) or state.blast_cells.has(cell) or state.reinforced_walls.has(cell) or state.structures.has(cell) or state.construction_sites.has(cell):return false
	for w in state.workers:
		if w.target!=cell:continue
		if w.state not in ["moving","digging"] or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.progress<0.0 or w.progress>=1.0 or not state.queued.has(cell) or not state.revealed.has(cell):return false
		if w.vehicle.is_empty():
			if not w.get("tools",[]).has("drill"):return false
		else:
			# Narrow authored M17/M24 opt-in. The real mounted hull,
			# unlike a pedestrian, uses its own drill.
			var approved:=is_same(state.resource_priority.get("staged_digger"),true) or is_same(state.resource_priority.get("lava_pocket_seam"),cell)
			if not approved or w.vehicle!="small_digger" or not is_same(w.get("driver"),true) or not is_same(w.get("vehicle_paid_crystals"),1) or w.has("recovery_rig") or w.ferry_passenger or not w.boarding_vehicle.is_empty() or w.boarding_cost!=Vector2i.ZERO or w.boarding_cell!=NO_CELL:return false
			if not Vector2(w.pos).is_finite() or not is_finite(w.progress) or (w.state=="moving" and w.progress!=0.0) or (w.state=="digging" and not w.path.is_empty()):return false
			if w.path.is_empty():
				if not Vector2(w.pos).is_equal_approx(Vector2(w.cell)):return false
			else:
				var edge:=Vector2(w.path.front()-w.cell);var offset:=Vector2(w.pos)-Vector2(w.cell)
				if absf(edge.cross(offset))>.0001 or offset.dot(edge)<-.0001 or offset.dot(edge)>1.0001:return false
		var prev:Vector2i=w.cell
		if not state.revealed.has(prev) or state.cells.get(prev) not in ["base","floor","rubble"]:return false
		for point in w.path:
			if not Simulation.DIRECTIONS.has(point-prev) or not state.revealed.has(point) or state.cells.get(point) not in ["base","floor","rubble"]:return false
			prev=point
		if prev.distance_squared_to(cell)!=1 or state.cells.get(prev) not in ["floor","rubble"]:return false
		# A later building order can occupy the planned destination while the
		# miner is still walking. No yield can occur until a free face is
		# reached; a live drilling contact must still be physically free.
		if w.path.is_empty() and (state.structures.has(prev) or state.construction_sites.has(prev)):return false
	return true

# Only a named, in-flight shovel fetch may carry a personal rubble reservation.
# Once the actual tool is issued, ordinary moving/digging owns the same queue
# target, so no additional permanent worker state or save schema is needed.
static func _valid_personal_rubble_fetch(id:String,state:Dictionary)->bool:
	var reserved:Dictionary={}
	for w:Dictionary in state.workers:
		if not w.has("personal_rubble_target"):continue
		if id not in ["m05","m09"] or not is_same(state.resource_priority.get("personal_rubble_order"),true) or not is_same(state.resource_priority.get("field_rubble_shovel"),true):return false
		var cell:Vector2i=w.personal_rubble_target
		if reserved.has(cell) or state.cells.get(cell)!="rubble" or not state.queued.has(cell) or not state.revealed.has(cell) or int(state.rubble_depth.get(cell,0))<=0 or state.blast_cells.has(cell) or state.assisted_drill_work.has(cell):return false
		if w.state!="fetching_tool" or w.get("tool_pending")!="shovel" or w.target!=state.base or w.vehicle!="" or w.ferry_passenger or w.has("rapid_berth") or w.cargo!="" or not w.cargo_units.is_empty() or w.supply_site!=NO_CELL or w.pile_cell!=NO_CELL or w.pile_kind!="" or w.boarding_cell!=NO_CELL or w.boarding_cost!=Vector2i.ZERO:return false
		if w.progress<0.0 or w.progress>=1.0 or (not w.path.is_empty() and w.progress!=0.) or state.cells.get(w.cell) not in ["floor","rubble","base"] or not state.revealed.has(w.cell):return false
		var previous:Vector2i=w.cell
		for step:Vector2i in w.path:
			if not Simulation.DIRECTIONS.has(step-previous) or state.cells.get(step) not in ["floor","rubble","base"] or not state.revealed.has(step):return false
			previous=step
		if previous!=state.base:return false
		# The pending claimant's present walk is to a genuine depot entrance,
		# never a spell that grants a tool or switches workers at a distance.
		if w.path.is_empty():
			if not Vector2(w.pos).is_equal_approx(Vector2(w.cell)):return false
		else:
			var t:Vector2=Vector2(w.pos)-Vector2(w.cell);var edge:=Vector2(w.path.front()-w.cell)
			if absf(t.cross(edge))>.0001 or t.dot(edge)<-.0001 or t.dot(edge)>1.0001:return false
		reserved[cell]=true
	# Older and unrelated saves never instantiate a pathfinder or walk the map.
	if reserved.is_empty():return true
	for w:Dictionary in state.workers:
		if reserved.has(w.target) and w.state in ["moving","digging","dozer_clearing","blasting"]:return false
	# Use the same authored route graph (real structures, doors and reveals)
	# as the simulation instead of inventing a geometric Manhattan shortcut.
	var routing=Simulation.new()
	for key:String in ["base","cells","revealed","structures","construction_sites","roads","resource_priority","fog_enabled","rubble_depth","work_tempo"]:routing.set(key,state[key])
	var allowed:Array= routing.allowed_modes;allowed.assign(state.allowed_modes);routing.allowed_modes=allowed
	for cell:Vector2i in reserved:
		if routing._route(state.base,cell,true,false,false,true)==null:return false
	return true

# Field bills are reserved physical units in M04/M06/M19 only. Pending pickups are
# reservations within the still-present bank/ground units, never additional
# units of material. An outbound carrier owns one real unit until placement.
static func _valid_field_site_supply(id:String,state:Dictionary)->bool:
	var enabled:bool=id in ["m04","m06","m19"] and is_same(state.resource_priority.get("field_site_supply"),true)
	var total_ground:Dictionary={}
	var claims:Dictionary={}
	var bills:Dictionary={}
	for cell:Vector2i in state.construction_sites:
		var site:Dictionary=state.construction_sites[cell]
		if not site.has("field_bill"):continue
		if not enabled:return false
		# M19 records the actual local field-store anchor. Its door—not the
		# original Tool Store—is the historical source of every paid bank unit.
		# Connectivity can subsequently change without changing this lineage.
		var bank_source:=_field_bill_bank_source(id,state,site)
		if bank_source==NO_CELL or bank_source==cell:return false
		var bill:Dictionary=site.field_bill
		if not _valid_record(bill,{"bank":Vector2i.ZERO,"ground":{},"placed":Vector2i.ZERO,"stored_crystal":false}):return false
		if not bill.stored_crystal and bill.bank.y!=0:return false
		var cost:=Vector2i(2,1)
		if not _valid_field_bill_amount(bill.bank,cost) or not _valid_field_bill_amount(bill.placed,cost) or site.delivered!=bill.placed.x+bill.placed.y:return false
		var total:Vector2i=bill.bank+bill.placed
		for source in bill.ground:
			var amount=bill.ground[source]
			if not source is Vector2i or source in [state.base,bank_source,cell] or (id=="m19" and source in state._erosion_cells) or not state.piles.has(source) or (state.fog_enabled and not state.revealed.has(source)) or state.cells.get(source) not in ["floor","rubble"] or not amount is Vector2i or amount==Vector2i.ZERO or not _valid_field_bill_amount(amount,cost):return false
			if bill.stored_crystal and amount.y!=0:return false
			total+=amount
			total_ground[source]=Vector2i(total_ground.get(source,Vector2i.ZERO))+amount
		if not _valid_field_bill_amount(total,cost):return false
		bills[cell]={"total":total,"pickup":{},"outbound":Vector2i.ZERO,"bank_source":bank_source}
	for w:Dictionary in state.workers:
		if w.state=="collecting" and w.pile_kind in ["ore","crystal"]:
			claims[w.pile_cell]=Vector2i(claims.get(w.pile_cell,Vector2i.ZERO))+_field_bill_unit(w.pile_kind)
		var marked:bool=w.has("field_bill_source") or w.has("field_bill_kind")
		var assigned:bool=bills.has(w.supply_site)
		if marked!=assigned:return false
		if not marked:continue
		if not enabled or w.state not in ["supply_pickup","supply_deliver"] or w.vehicle!="" or w.ferry_passenger or (w.has("rapid_berth") and (id!="m19" or not w.has("water_paid_crystals") or w.has("rapid_cargo"))) or not w.cargo_units.is_empty() or w.pile_cell!=NO_CELL or w.pile_kind!="" or w.has("refund_crystals"):return false
		var bank_source:Vector2i=bills[w.supply_site].bank_source
		var source:Vector2i=w.field_bill_source
		if (state.fog_enabled and not state.revealed.has(source)) or (source!=state.base and state.cells.get(source) not in ["floor","rubble"]) or source==w.supply_site or (id=="m19" and source==state.base):return false
		if state.cells.get(w.cell) not in ["floor","rubble","base"] or (state.fog_enabled and not state.revealed.has(w.cell)):return false
		if w.field_bill_kind=="crystal" and (source==bank_source)!=state.construction_sites[w.supply_site].field_bill.stored_crystal:return false
		var unit:=_field_bill_unit(w.field_bill_kind)
		var endpoint:Vector2i=w.cell if w.path.is_empty() else w.path.back()
		var previous:Vector2i=w.cell
		for step:Vector2i in w.path:
			if not Simulation.DIRECTIONS.has(step-previous) or state.cells.get(step) not in ["floor","rubble","base"] or (state.fog_enabled and not state.revealed.has(step)) or (id=="m19" and state.structures.get(step,{}).has("field_store_front")):return false
			previous=step
		var counted:Dictionary=bills[w.supply_site]
		if w.state=="supply_pickup":
			if w.target!=source or endpoint!=source or w.cargo!="" or w.progress!=0.:return false
			counted.pickup[source]=Vector2i(counted.pickup.get(source,Vector2i.ZERO))+unit
		else:
			if w.target!=w.supply_site or endpoint!=w.supply_site or w.cargo!=w.field_bill_kind or (not w.path.is_empty() and w.progress!=0.) or w.progress<0. or w.progress>=1.:return false
			counted.outbound+=unit
	for cell:Vector2i in bills:
		var actual:Dictionary=bills[cell]
		var bill:Dictionary=state.construction_sites[cell].field_bill
		if actual.total+actual.outbound!=Vector2i(2,1):return false
		for source:Vector2i in actual.pickup:
			var reserved:Vector2i=bill.bank if source==actual.bank_source else bill.ground.get(source,Vector2i.ZERO)
			if not _valid_field_bill_amount(actual.pickup[source],reserved):return false
	for source:Vector2i in total_ground:
		var pile:Dictionary=state.piles[source]
		var available:=Vector2i(pile.ore,pile.crystal-int(pile.get("return_crystal",0)))-Vector2i(claims.get(source,Vector2i.ZERO))
		if not _valid_field_bill_amount(total_ground[source],available):return false
	return true

static func _field_bill_bank_source(id:String,state:Dictionary,site:Dictionary)->Vector2i:
	if id!="m19":return NO_CELL if site.has("field_bill_depot") else state.base
	var anchor=site.get("field_bill_depot")
	if not anchor is Vector2i or anchor==state.hq_cell or (anchor==state.base and not _relocated_primary(state)) or not state.revealed.has(anchor) or state.cells.get(anchor)!=("base" if anchor==state.base else "floor"):return NO_CELL
	var depot:Dictionary=state.structures.get(anchor,{})
	if depot.get("kind")!="tool_store" or not depot.get("field_store_front") is Vector2i or not Simulation.DIRECTIONS.has(depot.field_store_front):return NO_CELL
	var door:Vector2i=anchor+depot.field_store_front
	if state.cells.get(door) not in ["floor","rubble"] or not state.revealed.has(door) or state.structures.has(door) or state.construction_sites.has(door) or state.parked_vehicles.has(door) or door in state._erosion_cells:return NO_CELL
	return door

static func _valid_field_bill_amount(amount:Vector2i,limit:Vector2i)->bool:
	return amount.x>=0 and amount.y>=0 and amount.x<=limit.x and amount.y<=limit.y

static func _field_bill_unit(kind:String)->Vector2i:
	return Vector2i(1,0) if kind=="ore" else Vector2i(0,1)

# The original map anchor is immutable historical evidence; a new primary
# is an actual built, oriented field depot, not the discovery-only HQ.
static func _relocated_primary(state:Dictionary)->bool:
	var record=state.resource_priority.get("primary_relocation")
	return record is Dictionary and not record.is_empty()

static func _primary_depot_door(state:Dictionary)->Vector2i:
	return state.base+Vector2i(state.structures.get(state.base,{}).get("field_store_front",Vector2i.ZERO)) if _relocated_primary(state) else state.base

static func _valid_primary_relocation(id:String,state:Dictionary)->bool:
	var record=state.resource_priority.primary_relocation
	var rows:Array=Campaign.PLAYABLE.get(id,{}).get("rows",[])
	var original:=Vector2i(3,8) if id=="m19" else Vector2i(3,9)
	if not record is Dictionary or rows.is_empty() or state.width!=rows[0].length() or state.height!=rows.size() or not state.stored_crystal_goal or not state.fog_enabled or not state.collect_piles or not state.resource_priority.has("erosion_patch_locks"):return false
	match id:
		"m10":
			if state.hq_cell!=Vector2i(25,14) or state.goal!=15 or not state.strict_explosives_training or not state.allowed_modes.has("tool_store"):return false
		"m19":
			if state.hq_cell!=NO_CELL or state.goal!=35 or not state.allowed_modes.is_empty() or not is_same(state.resource_priority.get("shore_dock_return"),true):return false
		_:return false
	if state.cells.values().count("base")!=1:return false
	if record.is_empty():return state.base==original
	if not _valid_record(record,{"from":Vector2i.ZERO,"to":Vector2i.ZERO}) or record.from!=original or record.to!=state.base or state.base in [original,state.hq_cell] or state.cells.get(original)!="floor" or not state.revealed.has(original) or not state.revealed.has(state.base):return false
	var store=state.structures.get(state.base,{})
	if not store is Dictionary or store.get("kind")!="tool_store" or not is_same(store.get("powered"),true) or not store.get("field_store_front") is Vector2i or not Simulation.DIRECTIONS.has(store.field_store_front) or state.roads.has(state.base) or state.construction_sites.has(state.base) or state.piles.has(state.base) or state.parked_vehicles.has(state.base):return false
	var door:Vector2i=state.base+store.field_store_front
	if state.cells.get(door) not in ["floor","rubble"] or not state.revealed.has(door) or state.structures.has(door) or state.construction_sites.has(door) or state.parked_vehicles.has(door) or door in state._erosion_cells:return false
	# Previously drilled/cleared ordinary or resource rock is legitimate ground;
	# the authored water, solid rock, lava and eroding floor never host a depot.
	for at:Vector2i in [state.base,door]:
		if String(rows[at.y])[at.x] not in [".","W","#","D","H","O","C","B","R"]:return false
	var old=state.structures.get(original,{})
	if not old is Dictionary:return false
	if not old.is_empty() and (id=="m10" or old.get("kind")=="tool_store") and (old.get("kind")!="tool_store" or not old.has("field_store_front")):return false
	return true

static func _valid_station_survey(id:String,state:Dictionary)->bool:
	if id not in ["m16","m24"] or not state.fog_enabled or not state.stored_crystal_goal or state.goal!=Campaign.PLAYABLE[id].goal:return false
	var survey=state.resource_priority.station_survey
	if not survey is Dictionary:return false
	var fields:Dictionary={"centers":{},"tiles":{}}
	if survey.has("mobile"):fields["mobile"]={}
	if survey.has("parked"):
		if id!="m24" or not survey.has("mobile") or not is_same(survey.parked,true):return false
		fields["parked"]=true
	if not _valid_record(survey,fields) or survey.centers.size()>state.cells.size() or survey.tiles.size()>state.cells.size():return false
	var mobile:Dictionary=survey.get("mobile",{})
	if mobile.size()>state.cells.size():return false
	for origin in mobile:
		if not origin is Vector2i or not state.cells.has(origin) or not state.revealed.has(origin) or state.cells[origin] not in ["floor","rubble","base","lava"] or not mobile[origin] is int or mobile[origin] not in [2,4,5]:return false
	for center in survey.centers:
		if not center is Vector2i or not state.cells.has(center) or not state.revealed.has(center) or not survey.centers[center] is int or survey.centers[center] not in [1,2,3] or state.cells[center] not in ["floor","rubble","lava"]:return false
	for p in survey.tiles:
		var kind=survey.tiles[p]
		if not p is Vector2i or not state.cells.has(p) or not kind is String or kind not in ["cavern","wall","dirt","hard_rock","solid_rock","ore","crystal"]:return false
		if not state.revealed.has(p) and Simulation.chart_kind(state.cells[p])!=kind:return false
		var in_range:=false
		for center:Vector2i in survey.centers:
			var r:int=2+2*survey.centers[center]
			if p.distance_squared_to(center)<=r*r:in_range=true;break
		if not in_range:
			for origin:Vector2i in mobile:
				var r:int=mobile[origin]
				if p.distance_squared_to(origin)<=r*r:in_range=true;break
		if not in_range:return false
	for center in state.structures:
		var b=state.structures[center]
		if b is Dictionary and b.get("kind")=="geological_center" and b.get("powered",false):
			if not b.get("level") is int or survey.centers.get(center,0)<b.level:return false
	return true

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
		if worker.state in ["moving","digging","blasting","collect_quarry_kit","carry_quarry_kit"]:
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
		for step in w.path.size():
			var point=w.path[step]
			if not point is Vector2i or state.cells.get(point,"")!="water":return false
			if step==0 and point==w.cell and w.state=="direct_move":
				# The only valid zero-cell leg is a partial, surveyed reversal.
				if not w.get("pos") is Vector2:return false
				var ahead:=Simulation.water_edge_neighbor(w.cell,w.pos)
				if state.cells.get(ahead)!="water" or (state.fog_enabled and (not state.revealed.has(ahead) or not state.revealed.has(point))):return false
			elif (Vector2i(point)-previous).length_squared()!=1:return false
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
	if independent and Simulation.truck_only_fleet(state.resource_priority) and kind!="small_truck":return false
	if independent and Simulation.paired_light_fleet(state.resource_priority) and kind not in ["small_digger","small_truck"]:return false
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
		if (state.resource_priority.has("frozen_digger_partner") or state.resource_priority.has("basics_light_fleet")) and (rig.get("kind") not in ["small_digger","small_truck"] or not is_same(rig.get("independent_driver"),true)):return false
		if Simulation.truck_only_fleet(state.resource_priority) and rig.get("kind") not in Simulation.WATER_RETURNABLE and (rig.get("kind")!="small_truck" or not is_same(rig.get("independent_driver"),true)):return false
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
		if not Simulation.LavaTruckContact.valid(state,rig,true) or not Simulation.GauntletDiggerContact.valid(state,rig,true,point):return false
		if rig.has("chassis_integrity"):template["chassis_integrity"]=75
		if rig.has("lava_contact"):template["lava_contact"]={}
		if rig.has("gauntlet_hull_integrity"):template["gauntlet_hull_integrity"]=90
		if rig.has("gauntlet_strike_ticks"):template["gauntlet_strike_ticks"]=1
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
			var found:bool=mission_id=="m07" and is_same(state.resource_priority.get("found_scout_pilot"),point) and rig.get("kind")=="tunnel_scout" and not rig.has("vehicle_paid_crystals") and not rig.has("independent_driver") and not rig.get("upgraded",false)
			if not (rig.get("kind")=="hover_scout" or rig.get("independent_driver",false) or found) or not is_same(rig.driver_requested,true) or (state.fog_enabled and not state.revealed.has(point)):return false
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

# New M05 rule is not a general switch for historical/custom hazard geometry.
# The original authored support cannot be hand drilled on this mission; both
# records remain, including after reinforcement or the last falling rock.
static func _valid_m05_natural_falls(state:Dictionary)->bool:
	var support:=Vector2i(6,6)
	var landing:=Vector2i(5,6)
	var roof:=Vector2i(6,7)
	if not state.collapse_sources is Dictionary or state.collapse_sources.size()!=1 or not state.ceiling_hazards is Dictionary or state.ceiling_hazards.size()!=1:return false
	if state.cells.get(support)!="hard_rock" or state.cells.get(landing) not in ["floor","rubble"] or state.cells.get(roof) not in ["floor","rubble"]:return false
	var fall=state.collapse_sources.get(support)
	var ceiling=state.ceiling_hazards.get(roof)
	if not fall is Dictionary or not _valid_record(fall,{"target":NO_CELL,"remaining":0.0,"interval":0.0,"bursts":0,"warning":false}):return false
	if fall.target!=landing or not is_same(fall.interval,9.0) or fall.bursts<0 or fall.bursts>3 or fall.remaining<0.0 or fall.remaining>(12.0 if fall.bursts==3 else 9.0):return false
	if not ceiling is Dictionary or not _valid_record(ceiling,{"remaining":0.0,"warning":false,"warning_seconds":1.0,"done":false,"support":NO_CELL,"damage":0}):return false
	if ceiling.support!=support or not is_same(ceiling.damage,25) or not is_same(ceiling.warning_seconds,4.0) or ceiling.remaining<0.0 or ceiling.remaining>7.0:return false
	return true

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

static func _valid_air_ice_braces(state:Dictionary)->bool:
	if state._landslide_cell!=Vector2i(9,6) or not state.collapse_sources is Dictionary:return false
	var expected:=0
	for entry in Campaign.M21_ICE_SUPPORTS:
		var tile=state.cells.get(entry.source)
		if tile!="hard_rock":
			if tile not in ["floor","rubble"] or state.collapse_sources.has(entry.source):return false
			continue
		var hazard=state.collapse_sources.get(entry.source)
		if not hazard is Dictionary or hazard.get("target")!=entry.target or hazard.get("interval")!=entry.interval or hazard.has("damage"):return false
		if not hazard.get("remaining") is float or not hazard.get("bursts") is int or hazard.bursts>entry.bursts:return false
		if hazard.remaining>(entry.delay if hazard.bursts==entry.bursts else entry.interval)+.0001:return false
		expected+=1
	return state.collapse_sources.size()==expected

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
			if records==state.construction_sites:
				if state.structures.has(anchor):return false
				if r.has("studs"):
					if not state.resource_priority.get("field_stud_refinery",false) or r.studs!=4 or r.ore!=0 or r.crystals!=3 or r.total!=7:return false
				elif r.ore!=20 or r.crystals!=3 or r.total!=23:return false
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
			if records==state.construction_sites:
				if state.structures.has(anchor) or r.crystals!=2:return false
				if r.has("studs"):
					if not state.resource_priority.get("field_stud_super",false) or r.studs!=4 or r.ore!=0 or r.total!=6:return false
				elif r.ore!=20 or r.total!=22:return false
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
			if records==state.construction_sites:
				if r.has("studs"):
					if not state.resource_priority.get("field_stud_workshop",false) or r.studs!=4 or r.ore!=0 or r.crystals!=3 or r.total!=7:return false
				elif r.ore!=20 or r.crystals!=3 or r.total!=23:return false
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
	if id=="m04":return is_same(state.resource_priority.get("emergency_pad_barriers"),true)
	return (id=="t03" and state.require_building==Simulation.TRAINING_POWER_UPGRADE_GOAL) or (id=="m02" and state.classic_power and state.staged_build and state.require_building=="power_station")

static func _field_stores_allowed(id:String,state:Dictionary)->bool:
	return (id=="m10" and state.allowed_modes.has("tool_store")) or (id=="m19" and is_same(state.resource_priority.get("shore_field_store"),true))

static func _valid_records(state: Dictionary, mission_id: String) -> bool:
	var cells: Dictionary = state.cells
	if state.allowed_modes.has("tool_store") and mission_id!="m10":return false
	for table in [state.get("structures",{}),state.get("construction_sites",{})]:
		if not table is Dictionary:return false
		for anchor in table:
			var r=table[anchor]
			if not r is Dictionary or not r.has("field_store_front"):continue
			var primary:bool=_relocated_primary(state) and anchor==state.base
			if not _field_stores_allowed(mission_id,state) or r.get("kind")!="tool_store" or not anchor is Vector2i or not Simulation.DIRECTIONS.has(r.field_store_front) or anchor==state.hq_cell or (anchor==state.base and not primary) or cells.get(anchor)!=("base" if primary else "floor") or state.roads.has(anchor) or not state.revealed.has(anchor) or (primary and table==state.construction_sites):return false
			var door:Vector2i=anchor+r.field_store_front
			if cells.get(door) not in ["floor","rubble"] or not state.revealed.has(door) or state.structures.has(door) or state.construction_sites.has(door):return false
	if not _mapped_points(state.structures, cells, TYPE_DICTIONARY) or not state.structures.has(state.base):
		return false
	var structure_template := {"kind": "", "powered": false, "level": 1}
	for structure_cell in state.structures:
		var entry:Dictionary=state.structures[structure_cell]
		var expected := structure_template
		if entry.has("field_store_front"):expected=expected.duplicate();expected["field_store_front"]=Vector2i.ZERO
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
			var air:bool=state.resource_priority.has("paid_air_salvage")
			var general:bool=state.resource_priority.get("field_building_return",false)
			if general and mission_id in ["m06","m19","m21"]:
				# These authored preplaced anchors cannot have a paid receipt.
				# They are never demolished by the existing mission rules.
				if Campaign.PLAYABLE[mission_id].get("initial_structures",[]).any(func(record):return record.cell==structure_cell):return false
				if mission_id=="m06" and entry.get("kind")!="support_station":return false
			if air and not general and entry.get("kind")!="support_station" and not (state.resource_priority.has("shore_dock_return") and entry.get("kind")=="docks" and entry.has("dock_facing")):return false
			var field:bool=general or air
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
		if entry.has("field_bill"):
			if mission_id not in ["m04","m06","m19"] or not is_same(state.resource_priority.get("field_site_supply"),true) or entry.size()!=(7 if mission_id=="m19" else 6) or entry.get("kind")!="support_station" or entry.get("ore")!=2 or entry.get("crystals")!=1 or entry.get("total")!=3 or not entry.field_bill is Dictionary:return false
			if mission_id=="m19":
				if not entry.get("field_bill_depot") is Vector2i:return false
				expected["field_bill_depot"]=Vector2i.ZERO
			elif entry.has("field_bill_depot"):return false
			if cells.get(site_cell)!="floor" or (mission_id=="m19" and site_cell in state._erosion_cells) or (state.fog_enabled and not state.revealed.has(site_cell)) or state.structures.has(site_cell) or state.roads.has(site_cell) or state.piles.has(site_cell):return false
			expected["field_bill"]={}
		if entry.has("surface_patch"):
			if mission_id not in ["m10","m19"] or not state.resource_priority.has("erosion_patch_locks") or not is_same(entry.surface_patch,true) or entry.size()!=6 or entry.get("kind")!="road" or entry.get("ore")!=2 or entry.get("total")!=2 or entry.get("crystals")!=0 or not state._erosion_cells.has(site_cell) or not state.erosion_cracks.has(site_cell) or not state.revealed.has(site_cell) or cells.get(site_cell)!="floor":return false
			var assigned:Array=state.workers.filter(func(w):return w is Dictionary and w.get("supply_site")==site_cell)
			if entry.delivered==2:
				if assigned.size()!=1 or assigned[0].get("state")!="patching_erosion":return false
			elif assigned.size()>2-entry.delivered:return false
			expected["surface_patch"]=true
		if entry.has("shore_road"):
			if not is_same(entry.shore_road,true) or not state.resource_priority.get("shore_road_material",false) or mission_id!="m19" or entry.get("kind")!="road" or entry.get("ore")!=2 or entry.get("crystals")!=0 or entry.get("total")!=2 or entry.size()!=6 or not state.revealed.has(site_cell) or cells.get(site_cell)!="floor" or state.roads.has(site_cell) or state.structures.has(site_cell):return false
			if state.workers.filter(func(w):return w is Dictionary and w.get("supply_site")==site_cell).size()>2-int(entry.get("delivered",0)):return false
			expected["shore_road"]=true
		if entry.has("field_store_front"):
			if entry.get("ore")!=0 or entry.get("crystals")!=0 or entry.get("total")!=1 or entry.get("delivered")!=0:return false
			expected["field_store_front"]=Vector2i.ZERO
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
		if state.resource_priority.get("emergency_pad_barriers",false) and entry.get("kind")=="teleport_pad" and not entry.has("barriers_placed"):return false
		var portable:bool=state.resource_priority.get("field_fence_kit",false) and entry.get("kind")=="energy_fence"
		if portable!=entry.has("portable_fence"):return false
		if portable:
			if not is_same(entry.portable_fence,true) or entry.get("total")!=1 or entry.get("ore")!=2 or entry.get("crystals")!=0 or entry.get("delivered")!=0 or entry.size()!=6:return false
			if state.workers.filter(func(w):return w is Dictionary and w.get("supply_site")==site_cell).size()>1:return false
			expected["portable_fence"]=true
		if entry.has("barriers_placed"):
			var placed:Variant=entry.barriers_placed
			if not _allows_site_barriers(mission_id,state) or (not entry.get("kind") in ["teleport_pad","power_station"] or (mission_id=="m04" and entry.get("kind")!="teleport_pad")) 					or not placed is int or placed<0 or placed>Simulation.CONSTRUCTION_BARRIER_COUNT 					or (placed<Simulation.CONSTRUCTION_BARRIER_COUNT and entry.get("delivered")!=0):
				return false
			if placed<Simulation.CONSTRUCTION_BARRIER_COUNT:
				var assigned:int=state.workers.filter(func(w):return w is Dictionary and w.get("supply_site")==site_cell).size()
				if assigned>Simulation.CONSTRUCTION_BARRIER_COUNT-int(placed):return false
			expected["barriers_placed"]=0
		if not _valid_record_optional(entry, expected, "studs", 3, 4):
			return false
		if entry.has("studs"):
			if entry.ore!=0 or entry.crystals!=int({"mining_laser":1,"super_teleport":2}.get(entry.kind,3)):return false
			if entry.studs==4:
				if mission_id!="m18":return false
				match entry.kind:
					"super_teleport":
						if not state.resource_priority.get("field_stud_super",false) or not entry.has("super_facing"):return false
					"upgrade_station":
						if not state.resource_priority.get("field_stud_workshop",false) or not entry.has("workshop_facing"):return false
					"ore_refinery":
						if not state.resource_priority.get("field_stud_refinery",false) or not entry.has("refinery_facing"):return false
					_:return false
			elif entry.kind not in ["geological_center","mining_laser"] and not (entry.kind=="support_station" and entry.has("support_facing")):return false
		if not (entry.kind == "road" or Simulation.BUILDINGS.has(entry.kind)) or entry.ore < 0 or entry.crystals < 0 \
				or (not portable and not entry.has("field_store_front") and entry.total != entry.ore + entry.crystals + int(entry.get("studs",0))) or entry.delivered < 0 or entry.delivered > entry.total or (entry.delivered==entry.total and not entry.get("surface_patch",false)):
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
			var ice_push:bool=is_same(state.resource_priority.get("ice_field_pusher"),true) and monster.get("kind")=="ice"
			var rock_push:bool=(state.get("classic_store_strike",false) or state.resource_priority.get("field_pusher",false)) and monster.get("kind")=="rock"
			var lava_push:bool=is_same(state.resource_priority.get("lava_field_pusher"),true) and monster.get("kind")=="lava"
			if not (ice_push or rock_push or lava_push) or monster.get("state")!="roaming" or monster.get("repelled",false) or monster.has("defense_frozen") or monster.has("store_strike_remaining") or monster.has("toss_recovery") or not monster.has("defense_cooldown") or not monster.pusher_recovery is float or not is_finite(monster.pusher_recovery) or monster.pusher_recovery<=0. or monster.pusher_recovery>Simulation.PUSHER_RECOVERY:return false
			if not monster.get("pos") is Vector2 or not monster.get("cell") is Vector2i or not monster.get("next") is Vector2i:return false
			var axis:=Vector2(monster.next-monster.cell)
			var delta:=Vector2(monster.pos)-Vector2(monster.cell)
			if axis.length_squared()!=1. or absf(delta.cross(axis))>.0001 or delta.dot(axis)<-.0001 or delta.dot(axis)>1.0001:return false
			if ice_push or lava_push:
				if monster.has("ice_meal_remaining") or monster.has("lava_meal_remaining") or monster.has("lava_meal_heading") or delta.dot(axis)>.5001 or not is_same(monster.get("defense_cooldown"),8.0):return false
				for at in [monster.cell,monster.next]:
					if cells.get(at) not in ["floor","rubble","base"] or not state.revealed.has(at):return false
			expected=expected.duplicate()
			expected["pusher_recovery"]=0.
		if monster.has("toss_recovery"):
			if not (state.get("classic_store_strike",false) or state.resource_priority.get("gauntlet_foot_contact",false)) or monster.get("kind")!="rock" or monster.get("state")!="roaming" or monster.get("repelled",false) or monster.has("defense_frozen") or monster.has("store_strike_remaining") or not monster.toss_recovery is float or not is_finite(monster.toss_recovery) or monster.toss_recovery<=0. or monster.toss_recovery>Simulation.ROCK_TOSS_RECOVERY:return false
			expected=expected.duplicate()
			expected["toss_recovery"]=0.
		if monster.has("light_guard_dispersed_by"):
			var index:Variant=monster.light_guard_dispersed_by
			if not state.resource_priority.has("field_light_guard") or not index is int or index<0 or index>=state.workers.size():return false
			var guard:Variant=state.workers[index]
			if not guard is Dictionary or not is_same(guard.get("light_guard_spent"),true) or monster.get("kind")!="rock" or monster.get("state")!="gone" or not is_same(monster.get("repelled"),false) or not monster.get("cell") is Vector2i or monster.get("pos")!=Vector2(monster.cell) or monster.get("next")!=NO_CELL or monster.has("defense_frozen") or monster.has("defense_cooldown"):return false
			expected=expected.duplicate()
			expected["light_guard_dispersed_by"]=0
		if not _valid_record(monster, expected) or not cells.has(monster.cell) or not cells.has(monster.den):
			return false
		if monster.has("defense_cooldown"):
			var ice_push:bool=is_same(state.resource_priority.get("ice_field_pusher"),true) and monster.kind=="ice"
			var lava_push:bool=is_same(state.resource_priority.get("lava_field_pusher"),true) and monster.kind=="lava"
			# Cooldown is not an active recoil. A previously shoved ice/lava
			# creature may eat/retreat/re-enter its den before this expires.
			if not state.defense_alert_enabled or (state.resource_priority.get("field_alarm_only",false) and not lava_push) or (monster.kind!="rock" and not ice_push and not lava_push) or monster.defense_cooldown<=0.0 or monster.defense_cooldown>8.0:return false
		if monster.has("defense_frozen") and (monster.kind in ["ice","lava"] or not monster.has("defense_cooldown") or monster.state != "roaming" or monster.defense_frozen <= 0.0 or monster.defense_frozen > 1.6):
			return false
		if monster.has("sonic_retreat") and (monster.kind != "slug" or monster.state != "retreating" or monster.repelled or monster.sonic_retreat <= 0.0 or monster.sonic_retreat > 2.0):
			return false
		if monster.state=="sleeping":
			if not state.resource_priority.get("eastern_lava_chamber",false) or monster.kind!="lava" or monster.den not in Simulation.EAST_LAVA_SLEEPERS or monster.cell!=monster.den or monster.pos!=Vector2(monster.den) or monster.warning!=0.0 or monster.next!=NO_CELL or monster.repelled or monster.size()!=monster_template.size():return false
		elif not monster.kind in ["ice", "rock", "lava", "slug", "bat"] or not monster.state in ["warning", "roaming", "retreating", "gone"]:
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

static func _valid_tools(tools: Array,allow_sonic:=false,allow_light:=false) -> bool:
	var seen := {}
	for tool in tools:
		if (tool not in ["drill", "shovel", "hammer", "freezer", "pusher", "spanner"] and not (allow_sonic and tool=="sonic") and not (allow_light and tool=="light_guard")) or seen.has(tool):
			return false
		seen[tool] = true
	return true

# Retaining a qualification and offering local training are distinct. A
# visiting veteran can arrive from an earlier course. Detached replays have
# no live campaign ID binding, but still retain the actual extra worker.
static func _recalled_crew_slot(id:String,state:Dictionary,service:Dictionary,index:int)->bool:
	if not state.reinforcements_enabled or not Crew.main_id(id):return false
	if id in ["m08","m12"] and not index in state.resource_priority.get("rescue_port_crew",[]):return false
	if id=="m19" and not index in state.resource_priority.get("shore_port_crew",[]):return false
	if not service.get("assigned",{}).has(index) and not service.get("archived",false):return false
	var scenario:Dictionary=Campaign.PLAYABLE.get(id,{})
	if scenario.is_empty():return false
	var starters:=0
	for row:String in scenario.rows:starters+=row.count("W")
	return index>=starters

static func _valid_workers(defaults, state: Dictionary, id:String, service:Dictionary, belt_practice: bool) -> bool:
	if state.workers.is_empty() or state.workers.size() > state.cells.size():
		return false
	var occupied_intakes:Dictionary={}
	var voluntary:bool=state.resource_priority.get("voluntary_evacuation",false)
	if voluntary and state.workers.all(func(w):return w is Dictionary and w.get("state","")=="evacuated"):return false
	if state.workers.filter(func(w): return w.get("recovery_rig", false)).size() > 1:
		return false
	defaults._add_worker(state.base)
	var template: Dictionary = defaults.workers[0]
	var states := ["patching_erosion","collect_quarry_kit","carry_quarry_kit","return_quarry_kit","building_field_store","truck_loaded_departure","truck_pickup_stop","truck_field_tipping","truck_field_unload","idle", "moving", "digging", "hauling", "boarding", "boarding_parked", "carrier_stowed", "blasting", "launching",
		"collecting", "supply_pickup", "supply_deliver", "recovering", "recovery_return", "cargo_waiting", "ferry_pickup", "ferry_return", "rider_manual_move", "rapid_cargo_wait", "reinforcing", "repairing", "training_engineer", "training_driver", "training_sailor", "training_geologist", "training_pilot", "training_explosives", "upgrading_vehicle", "dozer_clearing", "refinery_pickup", "refinery_input", "refinery_processing", "refinery_output", "auto_refine_deliver", "auto_refine_cast", "auto_refine_return", "direct_move", "fetching_tool", "upgrading_belt", "battery_pickup", "fuel_deliver", "recharge_deliver", "recharging", "recharge_return", "spent_pickup", "spent_return", "sonic_fetch", "sonic_place", "sonic_arming", "feeding", "evacuated"]
	for worker_ix in state.workers.size():
		if not state.workers[worker_ix] is Dictionary:return false
		var w:Dictionary=state.workers[worker_ix]
		var worker_template := template
		if not Simulation.LavaTruckContact.valid(state,w,false) or not Simulation.GauntletDiggerContact.valid(state,w,false):return false
		if w.has("gauntlet_hull_integrity") or w.has("gauntlet_strike_ticks") or w.has("shield") or w.has("engineer") or w.has("vehicle_upgraded") or w.has("refinery_inputs") or w.has("refinery_cost") or w.has("driver") or w.has("sailor") or w.has("geologist") or w.has("pilot") or w.has("tools") or w.has("tool_pending") or w.has("recovery_rig") or w.has("carrier_passenger") or w.has("carrier_foot_passenger") or w.has("crusher_pulses") or w.has("nutrition") or w.has("explosives_expert") or w.has("vehicle_paid_crystals") or w.has("water_paid_crystals") or w.has("refund_crystals") or w.has("rider_manual") or w.has("rapid_berth") or w.has("rapid_cargo") or w.has("cutter_scanner"):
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
			if w.has("chassis_integrity"):worker_template["chassis_integrity"]=75
			if w.has("lava_contact"):worker_template["lava_contact"]={}
			if w.has("gauntlet_hull_integrity"):worker_template["gauntlet_hull_integrity"]=90
			if w.has("gauntlet_strike_ticks"):worker_template["gauntlet_strike_ticks"]=1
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
			if w.has("exchange_out"):worker_template["exchange_out"]=""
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
		if w.has("intake_landing"):
			if not state.resource_priority.get("field_crystal_intake",false) or not w.intake_landing is Vector2i or w.intake_landing.x<0 or w.intake_landing.x>=4 or w.intake_landing.y<0 or w.intake_landing.y>=state.workers.size() or w.get("vehicle")!="":return false
			worker_template=worker_template.duplicate()
			worker_template["intake_landing"]=Vector2i.ZERO
		if w.has("mounted_yaw_deg"):
			if w.get("vehicle") not in Simulation.PARK_HEADING_KINDS or not w.mounted_yaw_deg is int or w.mounted_yaw_deg<0 or w.mounted_yaw_deg>=360:return false
			worker_template=worker_template.duplicate()
			worker_template["mounted_yaw_deg"]=0
		if w.has("truck_pickup_order"):
			worker_template=worker_template.duplicate();worker_template["truck_pickup_order"]=true
		if w.has("personal_rubble_target"):
			if not w.personal_rubble_target is Vector2i:return false
			worker_template=worker_template.duplicate();worker_template["personal_rubble_target"]=NO_CELL
		if w.has("field_bill_kind") or w.has("field_bill_source"):
			if not w.get("field_bill_kind") is String or w.field_bill_kind not in ["ore","crystal"] or not w.get("field_bill_source") is Vector2i:return false
			worker_template=worker_template.duplicate();worker_template["field_bill_kind"]="";worker_template["field_bill_source"]=NO_CELL
		if w.has("patch_depot"):
			if not w.patch_depot is Vector2i:return false
			worker_template=worker_template.duplicate();worker_template["patch_depot"]=NO_CELL
		if w.has("field_store_receipt"):
			if not w.field_store_receipt is Vector2i:return false
			worker_template=worker_template.duplicate();worker_template["field_store_receipt"]=Vector2i.ZERO
		if w.has("field_dump_contents"):
			worker_template=worker_template.duplicate();worker_template["field_dump_contents"]=[]
		if w.has("personal_pickup"):
			worker_template = worker_template.duplicate()
			worker_template["personal_pickup"] = true
		if w.has("ice_escape"):
			if not state.get("classic_ice_meal",false) or not w.ice_escape is bool or not w.ice_escape or w.get("state")!="direct_move" or w.get("vehicle")!="" or w.get("cargo")!="" or not w.get("cargo_units",[]) is Array or not w.cargo_units.is_empty():return false
			worker_template=worker_template.duplicate()
			worker_template["ice_escape"]=true
		if w.has("course_bay"):
			if not w.course_bay is Vector2i or w.get("state")!="training_engineer" or not w.get("path") is Array or not w.get("target") is Vector2i or not w.get("cell") is Vector2i:return false
			var school:Dictionary=state.structures.get(w.target,{})
			if school.get("kind")!="upgrade_station" or not Simulation.DIRECTIONS.has(school.get("workshop_facing",Vector2i.ZERO)):return false
			if w.course_bay!=w.target+school.workshop_facing or not state.roads.has(w.course_bay):return false
			if w.path.is_empty():
				if w.cell!=w.course_bay:return false
			elif w.path.back()!=w.course_bay or w.get("progress",-1.)!=0.:return false
			if state.workers.filter(func(o):return o is Dictionary and o.get("course_bay",NO_CELL)==w.course_bay).size()!=1:return false
			if state.workers.any(func(o):return o is Dictionary and o.get("state")=="upgrading_vehicle" and o.get("target")==w.target):return false
			worker_template=worker_template.duplicate()
			worker_template["course_bay"]=NO_CELL
		if w.has("light_guard_spent"):
			if not state.resource_priority.has("field_light_guard") or not is_same(w.light_guard_spent,true) or not w.get("tools",[]) is Array or not w.get("tools",[]).has("light_guard"):return false
			if state.monsters.filter(func(m):return m is Dictionary and m.get("light_guard_dispersed_by",-1)==worker_ix).size()!=1:return false
			worker_template=worker_template.duplicate()
			worker_template["light_guard_spent"]=true
		if not _valid_record_optional(w, worker_template, "belt_level", 0, 3) or not state.cells.has(w.cell) or not w.state in states 				or not _valid_points(w.path, state.cells):
			return false
		if w.has("intake_landing"):
			var at:Vector2i=w.path.back() if w.state=="hauling" and not w.path.is_empty() else w.cell
			if state.structures.get(at,{}).get("kind","")!="power_station" or state.structures[at].has("full_power_facing") or state.structures[at].has("plant_facing") or (state.fog_enabled and not state.revealed.has(at)):return false
			if w.state=="hauling" and (w.cargo!="crystal" or w.cargo_units!=["crystal"] or w.get("refund_crystals",0)):return false
			if w.state=="hauling" and not w.path.is_empty():
				var from:Vector2i=w.path[-2] if w.path.size()>1 else w.cell
				if from-at!=Simulation.DIRECTIONS[w.intake_landing.x]:return false
			var occupied:=Vector4i(at.x,at.y,w.intake_landing.x,w.intake_landing.y)
			if occupied_intakes.has(occupied):return false
			occupied_intakes[occupied]=true
		if Campaign.PLAYABLE.get(id,{}).get("field_crystal_intake",false) and w.state=="hauling" and w.vehicle.is_empty():
			var end:Vector2i=w.cell if w.path.is_empty() else w.path.back()
			if end!=state.base:
				if not state.resource_priority.get("field_crystal_intake",false) or w.cargo!="crystal" or w.cargo_units!=["crystal"] or w.get("refund_crystals",0) or state.structures.get(end,{}).get("kind","")!="power_station" or (state.fog_enabled and not state.revealed.has(end)):return false
				var previous:Vector2i=w.cell
				for p:Vector2i in w.path:
					if (p-previous).length_squared()!=1 or state.cells[p] not in ["floor","base","rubble"] or (state.fog_enabled and not state.revealed.has(p)):return false
					previous=p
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
		# The marked M17 combined purchase is crewed, not an empty
		# catalogue hull. A pending paid order may lose power before its
		# runtime refund, but the trained owner, cost and pad type are fixed.
		if id=="m17" and is_same(state.resource_priority.get("staged_digger"),true):
			if w.boarding_vehicle=="small_digger":
				if not is_same(w.get("driver"),true) or w.state!="boarding" or not w.vehicle.is_empty() or w.boarding_cost!=Vector2i(2,1) or state.structures.get(w.boarding_cell,{}).get("kind")!="teleport_pad" or w.has("vehicle_paid_crystals"):return false
			if w.vehicle=="small_digger" and (not is_same(w.get("driver"),true) or not is_same(w.get("vehicle_paid_crystals"),1)):return false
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
		var field_dozer:bool=w.vehicle=="loader_dozer" and state.resource_priority.get("dozer_field_bins",false) and w.get("vehicle_upgraded",false)
		if w.vehicle=="loader_dozer":
			var carry_kit:bool=state.get("classic_dozer_cargo",false) and w.get("vehicle_upgraded",false)
			var collecting:bool=(carry_kit and w.state in ["collecting","hauling","cargo_waiting"]) or (field_dozer and w.state in ["truck_field_unload","truck_pickup_stop","truck_loaded_departure"])
			var servicing:bool=w.state=="upgrading_vehicle" and ((state.get("classic_dozer_upgrades",false) and w.get("scanner_upgrade_pending",false)) or (state.get("classic_dozer_engine",false) and w.get("engine_upgrade_pending",false)) or (state.get("classic_dozer_cargo",false) and not w.get("vehicle_upgraded",false)))
			if not w.state in ["idle","direct_move","dozer_clearing"] and not collecting and not servicing:return false
			if not collecting and (not w.cargo.is_empty() or not w.cargo_units.is_empty()):return false
			if collecting and (w.cargo_units.size()>2 or (w.cargo_units.is_empty() and not w.cargo.is_empty()) or (not w.cargo_units.is_empty() and w.cargo!=w.cargo_units[0])):return false
			if collecting and w.state in ["hauling","cargo_waiting"] and w.cargo_units.is_empty():return false
		if w.state == "dozer_clearing" and (w.vehicle != "loader_dozer" or state.cells.get(w.target) != "rubble" or w.progress < 0.0 or w.progress >= 1.0):
			return false
		# A manual reversal may first travel back to its logical anchor
		# without entering a new cell.  Only the genuine fractional edge
		# authorizes that zero-cell leg; the rest is an ordinary route.
		var dry_manual:bool=w.vehicle in ["small_digger","granite_grinder","small_truck","hover_scout","loader_dozer","chrome_crusher","small_laser_cutter","large_laser_cutter"] and w.state=="direct_move"
		var flight:bool=w.vehicle=="tunnel_scout"
		var reversing:bool=(dry_manual or flight) and not w.path.is_empty() and w.path.front()==w.cell
		var route_tiles: Array = ["floor","base","rubble","water","lava"] if flight else ["floor","base","rubble"]
		if reversing:
			if w.state!="direct_move":return false
			var ahead:=Simulation.partial_edge_neighbor(w.cell,w.pos)
			if not state.cells.get(w.cell) in route_tiles or not state.cells.get(ahead) in route_tiles or (state.fog_enabled and (not state.revealed.has(w.cell) or not state.revealed.has(ahead))):return false
		if flight or reversing:
			if not state.cells[w.cell] in route_tiles:return false
			var prev:Vector2i=w.cell
			for step in w.path.size():
				var point:Vector2i=w.path[step]
				if not state.cells[point] in route_tiles or (not (reversing and step==0) and (point-prev).length_squared()!=1):return false
				prev=point
			if w.state=="direct_move" and prev!=w.target:return false
		elif dry_manual:
			# Historical ordinary orders were permissive; do not silently
			# impose a new geometry on all prior save/job states.  A second
			# zero-cell leg, however, has no native manual-route meaning.
			var prev:Vector2i=w.cell
			for point:Vector2i in w.path:
				if point==prev:return false
				prev=point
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
		if w.has("refund_crystals") and (w.refund_crystals < 1 or w.refund_crystals > w.cargo_units.count("crystal") or w.state not in ["hauling","collecting","cargo_waiting","truck_field_unload","truck_pickup_stop","truck_loaded_departure"]):
			return false
		if not w.cargo in ["", "ore", "crystal", "stud", "discharged","barrier","fence_kit","quarry_kit"] or not w.pile_kind in ["", "ore", "crystal"] or w.cargo_units.size() > (6 if w.vehicle == "small_truck" and w.get("vehicle_upgraded", false) else 3):
			return false
		if w.state in ["collect_quarry_kit","carry_quarry_kit","return_quarry_kit"] or w.cargo=="quarry_kit":
			if not state.resource_priority.get("depot_quarry_kit",false) or not w.get("explosives_expert",false) or w.vehicle!="" or w.ferry_passenger or not w.cargo_units.is_empty() or w.progress!=0.0:return false
			if w.state not in ["collect_quarry_kit","carry_quarry_kit","return_quarry_kit"] or w.cargo!=("" if w.state=="collect_quarry_kit" else "quarry_kit"):return false
			var prev:Vector2i=w.cell
			for c in w.path:
				if not Simulation.DIRECTIONS.has(c-prev) or state.cells.get(c) not in ["floor","rubble","base"] or not state.revealed.has(c):return false
				prev=c
			if w.state=="return_quarry_kit":
				if w.target!=state.base or prev!=state.base:return false
			else:
				if not state.queued.has(w.target) or not state.blast_cells.has(w.target) or not state.revealed.has(w.target) or state.cells.get(w.target) not in ["dirt","wall","hard_rock"]:return false
				if (w.state=="collect_quarry_kit" and prev!=state.base) or (w.state=="carry_quarry_kit" and prev.distance_squared_to(w.target)!=1):return false
		if state.resource_priority.get("depot_quarry_kit",false) and state.blast_cells.has(w.target) and w.state in ["moving","digging"]:return false
		if w.has("field_dump_contents")!=(w.state=="truck_field_tipping"):return false
		if w.state=="truck_field_tipping":
			if w.vehicle!="small_truck" or not state.collect_piles or not w.cargo_units.is_empty() or w.cargo!="" or w.pos!=Vector2(w.cell) or not w.path.is_empty() or w.target!=NO_CELL or w.pile_cell!=NO_CELL or w.pile_kind!="" or w.progress<0. or w.progress>=1. or w.ferry_passenger:return false
			if not w.field_dump_contents is Array or w.field_dump_contents.is_empty() or w.field_dump_contents.size()>(6 if w.get("vehicle_upgraded",false) else 3):return false
			for x in w.field_dump_contents:
				if x not in ["ore","crystal"]:return false
		if w.state=="truck_loaded_departure":
			if w.vehicle!="small_truck" and not (field_dozer and state.resource_priority.get("dozer_cargo_recall",false)):return false
			if w.get("vehicle_paid_crystals",0)!=(4 if field_dozer else 2) or w.has("truck_pickup_order") or w.get("recovery_rig",false) or not w.get("driver",false):return false
		if w.state in ["truck_field_unload","truck_loaded_departure"]:
			if not state.collect_piles or (not state.allowed_modes.is_empty() and not state.allowed_modes.has("collect")) or (w.vehicle!="small_truck" and not field_dozer) or w.cargo_units.is_empty() or w.cargo_units[0]!=w.cargo or w.pile_cell!=NO_CELL or w.pile_kind!="" or w.progress!=0.0 or w.ferry_passenger:return false
			if not state.cells.has(w.target) or (state.fog_enabled and not state.revealed.has(w.target)):return false
			if w.path.is_empty():
				if w.cell!=w.target or w.pos!=Vector2(w.cell):return false
			elif w.path.size()!=1 or w.path.front()!=w.target or not Simulation.DIRECTIONS.has(w.target-w.cell):return false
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
		if w.state == "upgrading_belt" and (not belt_practice or w.belt_level >= 3 or w.target != state.base or w.vehicle != "" or not w.cargo.is_empty() or not w.cargo_units.is_empty() or w.progress < 0.0 or w.progress >= 1.0 or (w.path.is_empty() and w.cell != _primary_depot_door(state)) or (_relocated_primary(state) and not w.path.is_empty() and w.path.back()!=_primary_depot_door(state))):
			return false
		if state.resource_priority.get("field_rubble_shovel",false):
			if not w.get("tools",[]).has("drill"):return false
			if w.vehicle=="" and w.state in ["moving","digging"] and state.cells.get(w.target)=="rubble" and not w.tools.has("shovel"):return false
		if w.has("exchange_out") and (not state.resource_priority.has("basics_belt_exchange") or w.state!="fetching_tool" or w.target!=state.base or w.get("tool_pending","") not in ["drill","sonic"] or Simulation.replacement_for_full_belt(w)!=w.tool_pending or w.exchange_out!=("drill" if w.tool_pending=="sonic" else "sonic") or w.get("personal_rubble_target",NO_CELL)!=NO_CELL):return false
		if w.has("tools") and not _valid_tools(w.tools,state.resource_priority.has("basics_sonic_belt"),state.resource_priority.has("field_light_guard")):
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
			if id=="m07" and is_same(state.resource_priority.get("found_scout_pilot"),w.target):
				# The one-time discovered aircraft can be reached only by a
				# real trained pedestrian following a dry surveyed route.
				# The markerless manual/paid formats retain their older rules.
				if w.progress!=0.0 or state.cells.get(w.cell) not in ["base","floor","rubble"] or not state.revealed.has(w.cell):return false
				var prev:Vector2i=w.cell
				var visited:Dictionary={prev:true}
				for at:Vector2i in w.path:
					if visited.has(at) or (at-prev).length_squared()!=1 or state.cells.get(at) not in ["base","floor","rubble"] or not state.revealed.has(at):return false
					visited[at]=true;prev=at
				if prev!=w.target:return false
				if w.pos!=Vector2(w.cell) and (w.path.is_empty() or Simulation.partial_edge_neighbor(w.cell,w.pos)!=w.path.front()):return false
			if state.workers.filter(func(other): return other.state == "boarding_parked" and other.target == w.target).size() > 1:
				return false
		var ice_push:bool=is_same(state.resource_priority.get("ice_field_pusher"),true)
		var lava_push:bool=is_same(state.resource_priority.get("lava_field_pusher"),true)
		if (state.resource_priority.get("field_alarm_only",false) or ice_push) and (w.get("tools",[]).has("freezer") or w.get("tool_pending","")=="freezer"):return false
		if (w.get("tools",[]).has("pusher") or w.get("tool_pending","")=="pusher") and (not state.defense_alert_enabled or not (state.get("classic_store_strike",false) or state.resource_priority.get("field_pusher",false) or ice_push or lava_push)):return false
		if (ice_push or lava_push) and w.get("tool_pending","")=="pusher":
			if w.state!="fetching_tool" or (ice_push and w.target!=state.base) or w.vehicle!="" or w.cargo!="" or not w.cargo_units.is_empty() or w.progress<0.0 or w.progress>=1.0 or (not w.path.is_empty() and w.progress!=0.0):return false
			var depot:Dictionary=state.structures.get(w.target,{})
			if depot.get("kind")!="tool_store" or not state.revealed.has(w.target):return false
			var door:Vector2i=w.target+Vector2i(depot.get("field_store_front",Vector2i.ZERO))
			var prev:Vector2i=w.cell
			if state.cells.get(prev) not in ["floor","rubble","base"] or not state.revealed.has(prev):return false
			for at in w.path:
				if not Simulation.DIRECTIONS.has(at-prev) or state.cells.get(at) not in ["floor","rubble","base"] or not state.revealed.has(at):return false
				prev=at
			if prev!=door:return false
			if w.path.is_empty():
				if not Vector2(w.pos).is_equal_approx(Vector2(w.cell)):return false
			else:
				var axis:=Vector2(w.path.front()-w.cell);var delta:=Vector2(w.pos)-Vector2(w.cell)
				if absf(delta.cross(axis))>.0001 or delta.dot(axis)<-.0001 or delta.dot(axis)>1.0001:return false
		if (w.get("tools",[]).has("spanner") or w.get("tool_pending","")=="spanner") and not state.strict_repair:return false
		if w.state=="training_explosives" and state.structures.get(w.target,{}).has("field_store_front"):
			if (w.cell if w.path.is_empty() else w.path.back())!=w.target+state.structures[w.target].field_store_front:return false
		if w.state=="building_field_store":
			var site:Dictionary=state.construction_sites.get(w.target,{})
			if not _field_stores_allowed(id,state) or not site.has("field_store_front") or w.vehicle!="" or w.cargo!="" or w.ferry_passenger or w.progress<0. or w.progress>=1. or (not w.path.is_empty() and w.progress!=0.):return false
			if (w.cell if w.path.is_empty() else w.path.back())!=w.target+site.field_store_front:return false
			if state.workers.filter(func(v):return v.get("state")=="building_field_store" and v.get("target")==w.target).size()!=1:return false
		if w.has("field_store_receipt"):
			var depot:Dictionary=state.structures.get(w.field_store_receipt,{})
			if not _field_stores_allowed(id,state) or not depot.has("field_store_front") or w.state!="hauling" or w.vehicle!="" or w.cargo not in ["ore","crystal"] or w.cargo_units!=[w.cargo] or (w.cell if w.path.is_empty() else w.path.back())!=w.field_store_receipt+depot.field_store_front:return false
		if w.state == "fetching_tool":
			# Marked Hot Stuff Pusher fetch already validates its actual
			# Tool Store and cardinal physical door above, not a base-only
			# fiction. Preserve the existing generic rule for other tools.
			if (w.target!=state.base or _relocated_primary(state)) and not (lava_push and w.get("tool_pending","")=="pusher"):
				var station:Dictionary=state.structures.get(w.target,{})
				if not _field_stores_allowed(id,state) or not station.has("field_store_front") or (w.cell if w.path.is_empty() else w.path.back())!=w.target+station.field_store_front:return false
			if (belt_practice and w.get("tools", []).size() >= 2 + w.belt_level and not w.has("exchange_out")) or not _valid_tools([w.get("tool_pending","")],state.resource_priority.has("basics_sonic_belt"),state.resource_priority.has("field_light_guard")) or w.get("tools", []).has(w.tool_pending) or w.vehicle != "" or not w.cargo.is_empty():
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
		elif w.cargo=="fence_kit":
			if w.state!="supply_deliver" or w.vehicle!="" or not w.cargo_units.is_empty() or not state.construction_sites.get(w.supply_site,{}).get("portable_fence",false):return false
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
			if block_site.get("portable_fence",false):return false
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
		if w.has("explosives_expert") and (not w.explosives_expert or (not state.strict_explosives_training and not _recalled_crew_slot(id,state,service,worker_ix))):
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
		if w.state=="training_engineer" and not w.has("course_bay") and state.structures[w.target].has("workshop_facing"):
			# Historical courses used the crane's actual center. An active lane
			# reservation cannot be erased to masquerade as an older course.
			if w.target!=(w.cell if w.path.is_empty() else w.path.back()):return false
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
			for step in w.path.size():
				var point:Vector2i=w.path[step]
				var returning:bool=step==0 and point==w.cell
				if returning:
					var ahead:=Simulation.water_edge_neighbor(w.cell,w.pos)
					if state.cells.get(ahead)!="water" or (state.fog_enabled and not state.revealed.has(ahead)):return false
				if state.cells[point] != "water" or (not returning and (point-last).length_squared() != 1) or (state.fog_enabled and not state.revealed.has(point)):
					return false
				last = point
			if last != w.target:
				return false
		if w.state in ["ferry_pickup", "ferry_return"] and (state.cells.get(w.ferry_home) != "water" or not state.cells.has(w.ferry_dock)):
			return false
		if w.has("patch_depot"):
			if id!="m19" or not state.resource_priority.has("shore_patch_supply") or not state.construction_sites.get(w.supply_site,{}).get("surface_patch",false) or w.state not in ["supply_pickup","supply_deliver"] or w.vehicle!="" or w.ferry_passenger or not w.cargo_units.is_empty():return false
			var depot=state.structures.get(w.patch_depot,{})
			if depot.get("kind")!="tool_store" or not state.revealed.has(w.patch_depot) or (w.patch_depot!=state.base and not depot.has("field_store_front")):return false
			var door:Vector2i=w.patch_depot+Vector2i(depot.get("field_store_front",Vector2i.ZERO))
			var end:Vector2i=w.cell if w.path.is_empty() else w.path.back()
			if w.state=="supply_pickup":
				if w.target!=door or end!=door or w.cargo!="" or w.progress!=0.:return false
			elif w.target!=w.supply_site or end!=w.supply_site or w.cargo!="ore":return false
		elif id=="m19" and state.construction_sites.get(w.supply_site,{}).get("surface_patch",false) and w.state in ["supply_pickup","supply_deliver"]:return false
		if w.state=="patching_erosion":
			if not state.construction_sites.get(w.supply_site,{}).get("surface_patch",false) or state.construction_sites[w.supply_site].delivered!=2 or w.vehicle!="" or w.cargo!="" or not w.cargo_units.is_empty() or not w.path.is_empty() or w.target!=w.cell or w.cell!=w.supply_site or w.progress<0. or w.progress>=1.:return false
		if state.construction_sites.get(w.supply_site,{}).get("surface_patch",false) and w.state not in ["supply_pickup","supply_deliver","patching_erosion"]:return false
		if state.construction_sites.get(w.supply_site,{}).get("shore_road",false):
			if w.state not in ["supply_pickup","supply_deliver"] or w.vehicle!="" or w.ferry_passenger or not w.cargo_units.is_empty() or w.pile_cell!=NO_CELL:return false
			var want:Vector2i=w.target;var prev:Vector2i=w.cell
			for c in w.path:
				if not Simulation.DIRECTIONS.has(c-prev) or state.cells.get(c) not in ["floor","rubble","base"] or not state.revealed.has(c):return false
				prev=c
			if prev!=want or not state.revealed.has(want):return false
			if w.state=="supply_pickup":
				if w.progress!=0. or w.cargo!="" or state.piles.get(want,{}).get("ore",0)<state.workers.filter(func(k):return k is Dictionary and k.get("state")=="supply_pickup" and k.get("target")==want and state.construction_sites.get(k.get("supply_site"),{}).get("shore_road",false)).size():return false
			elif w.target!=w.supply_site or w.cargo!="ore" or (not w.path.is_empty() and w.progress!=0.):return false
		if _relocated_primary(state):
			# The primary anchor is now a solid field building. Every carried
			# unit has a physical live destination, never the vanished store.
			if w.cell==state.base or w.path.has(state.base):return false
			var endpoint:Vector2i=w.cell if w.path.is_empty() else w.path.back()
			if w.state=="hauling" and not w.has("field_store_receipt"):
				if id!="m19" or w.vehicle not in ["small_truck","loader_dozer"] or w.cargo_units.is_empty() or endpoint!=_primary_depot_door(state):return false
			if id=="m10" and w.state in ["supply_pickup","supply_deliver"]:
				if not state.construction_sites.has(w.supply_site) or w.vehicle!="" or not w.cargo_units.is_empty():return false
				if w.state=="supply_pickup" and (w.target!=_primary_depot_door(state) or endpoint!=_primary_depot_door(state) or w.cargo!="" or w.progress!=0.):return false
				if w.state=="supply_deliver" and (w.target!=w.supply_site or endpoint!=w.supply_site or w.cargo!="ore"):return false
			if w.state in ["hauling","fetching_tool","upgrading_belt","training_explosives","supply_pickup","supply_deliver"]:
				var previous:Vector2i=w.cell
				for c:Vector2i in w.path:
					if not Simulation.DIRECTIONS.has(c-previous) or state.cells.get(c) not in ["floor","rubble","base"] or not state.revealed.has(c) or state.structures.get(c,{}).has("field_store_front"):return false
					previous=c
		if w.state == "supply_deliver" and w.path.is_empty() and w.cell != w.supply_site:
			return false
		if w.state=="truck_pickup_stop":
			if (w.vehicle!="small_truck" and not field_dozer) or w.cargo_units.is_empty() or w.pile_cell!=NO_CELL or w.pile_kind!="" or w.path.size()>1 or not state.collect_piles:return false
			if not w.path.is_empty() and not Simulation.DIRECTIONS.has(w.path.front()-w.cell):return false
		if w.has("truck_pickup_order"):
			if not w.truck_pickup_order or (w.vehicle!="small_truck" and not field_dozer) or w.state!="collecting" or w.ferry_passenger or w.has("personal_pickup") or w.progress!=0.0 or not state.collect_piles or (not state.allowed_modes.is_empty() and not state.allowed_modes.has("collect")):return false
			if w.pile_kind not in ["ore","crystal"] or w.cargo_units.size()>=(2 if field_dozer else 6 if w.get("vehicle_upgraded",false) else 3) or w.target!=NO_CELL or not state.cells.has(w.pile_cell):return false
			if (w.cargo!="" and (w.cargo_units.is_empty() or w.cargo_units[0]!=w.cargo)) or (w.cargo=="" and not w.cargo_units.is_empty()) or (state.fog_enabled and not state.revealed.has(w.pile_cell)):return false
			var prev:Vector2i=w.cell
			for p in w.path:
				if not Simulation.DIRECTIONS.has(p-prev) or state.cells.get(p) not in ["floor","base","rubble"] or (state.fog_enabled and not state.revealed.has(p)):return false
				prev=p
			if prev!=w.pile_cell:return false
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
