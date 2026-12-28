extends RefCounted
## Observable Windows pacing, kept separate from the simulation clock and
## the normalized progress stored in mission checkpoints.
const LEGACY := 0
const STANDARD := 1
const SEAMS_ONLY := 2
const VEHICLES_ONLY := 3
# Verified machine timing with legacy foot movement and measured hand drilling
# only on ordinary rock. Mineral hosts and staged seams keep their old cadence.
const VEHICLES_AND_SOFT_ROCK := 4
# Legacy movement for miners and vehicles; only ordinary hand-drilled rock.
const SOFT_ROCK_ONLY := 5
# Normal movement for the respective mission, with authored mineral hosts
# included in measured hand-drilling time (not the retail staged-seam rules).
const VEHICLES_AND_AUTHORED_DRILLING := 6
const AUTHORED_DRILLING_ONLY := 7
# Oresome only: preserve the staged seam and legacy movement/mineral hosts.
const SEAMS_AND_LOOSE_ROCK := 8
# Fire n Water: calibrated vehicles, but only ordinary loose hand walls.
const VEHICLES_AND_LOOSE_WALL := 9
# Legacy movement, vehicles and resource hosts; only ordinary loose hand walls.
const LOOSE_WALL_ONLY := 10
# Original-style vehicle relay and Chrome Crusher range only. Keep the saved
# main campaign profiles unchanged until each authored mission is rebalanced.
const VEHICLE_TRAINING := 11
# Fresh Hot Stuff only; retains authored feet, light vehicles and ordinary ore hosts.
const HOT_STUFF_HEAVY:=12
const CLOCK_RATE := 0.80
const DIRT_SECONDS := 4.0
const LOOSE_SECONDS := 8.0
const SEAM_BATCH_SECONDS := 10.0
# A four-release true seam, unlike a single ordinary crystal host.
# Secondary PC reference: approximate 32s bare / 16s drill-upgraded total.
const DIGGER_SEAM_BATCH_SECONDS := 8.0
# Authored non-seam ore/crystal hosts do not use the four-drop seam recipe.
const MINERAL_HOST_SECONDS := 4.0
# Art cadence only; does not decide when a wall breaks or resources drop.
const HAND_STROKES_PER_SECOND := 2.15
# Calibrated against the observed video range, not a proven retail base
# constant. The loaded ×0.5 is recovered from the original motion logic.
const WALK_TILES_PER_SECOND := 0.65
const CARRY_MULTIPLIER := 0.50
const PATH_MULTIPLIER := 2.0
const RUBBLE_MULTIPLIER := 0.50

static func walking_sim_tiles_per_second(carrying: bool, path: bool, rubble_layers: int = 0) -> float:
	var speed := WALK_TILES_PER_SECOND / CLOCK_RATE
	if carrying: speed *= CARRY_MULTIPLIER
	if rubble_layers > 0:
		speed *= RUBBLE_MULTIPLIER / (1.0 + 0.2 * (rubble_layers - 1))
	elif path:
		speed *= PATH_MULTIPLIER
	return speed


# Configured movement units per 25 Hz standard frame; map tiles are 40 units.
# Truck's current upgrade is Cargo Hold, not an engine upgrade.
const TICKS_PER_SECOND := 25.0
const WORLD_UNITS_PER_TILE := 40.0
const VERIFIED_VEHICLE_ROUTE := {"small_digger":2.0,"small_truck":2.0,"rapid_rider":2.0}

static func uses_vehicle_only_rules(profile: int) -> bool:
	return profile in [VEHICLES_ONLY, VEHICLES_AND_SOFT_ROCK, VEHICLES_AND_AUTHORED_DRILLING, VEHICLES_AND_LOOSE_WALL]

static func vehicle_sim_tiles_per_second(profile: int, vehicle: String) -> float:
	if profile==HOT_STUFF_HEAVY:
		match vehicle:
			"granite_grinder":return .5/CLOCK_RATE
			"chrome_crusher":return .3/CLOCK_RATE
	if profile == VEHICLE_TRAINING:
		match vehicle:
			"small_digger": return 1.25 / CLOCK_RATE
			"granite_grinder": return .5 / CLOCK_RATE
			"chrome_crusher": return .3 / CLOCK_RATE
	if (profile != STANDARD and not uses_vehicle_only_rules(profile)) or not VERIFIED_VEHICLE_ROUTE.has(vehicle):
		return -1.0
	return float(VERIFIED_VEHICLE_ROUTE[vehicle]) * TICKS_PER_SECOND / WORLD_UNITS_PER_TILE / CLOCK_RATE

static func small_digger_real_seconds(profile: int, terrain: String, drill_upgrade: bool) -> float:
	if profile not in [STANDARD,VEHICLE_TRAINING] and not uses_vehicle_only_rules(profile):
		return -1.0
	match terrain:
		"dirt", "crystal", "ore": return 1.0 if drill_upgrade else 2.0
		"wall": return 2.0 if drill_upgrade else 4.0
		"hard_rock": return 150.0 if drill_upgrade else 180.0
	return -1.0

# Published Windows values, separate from the authored campaign's fast gates.
# Mineral hosts outside the retail staged-seam recipe stay authored.
static func heavy_drill_real_seconds(profile:int, vehicle:String, terrain:String, upgraded:bool, staged:bool)->float:
	if profile not in [VEHICLE_TRAINING,HOT_STUFF_HEAVY]:return -1.
	if vehicle=="granite_grinder":
		if staged:return 2. if upgraded else 4. # Four batches = 8/16 s.
		match terrain:
			"dirt":return .4 if upgraded else .8
			"wall":return 1. if upgraded else 2.
			"hard_rock":return 150. if upgraded else 180.
	elif vehicle=="chrome_crusher":
		if staged:return .5 if upgraded else 1. # Four batches = 2/4 s.
		match terrain:
			"dirt":return .2 if upgraded else .4
			"wall":return .4 if upgraded else .8
			"hard_rock":return .5 if upgraded else 1.
	return -1.

static func uses_selective_hand_drilling(profile: int) -> bool:
	return profile in [VEHICLES_AND_SOFT_ROCK, SOFT_ROCK_ONLY, VEHICLES_AND_AUTHORED_DRILLING, AUTHORED_DRILLING_ONLY, SEAMS_AND_LOOSE_ROCK, VEHICLES_AND_LOOSE_WALL, LOOSE_WALL_ONLY,HOT_STUFF_HEAVY]

# A shared explicit hand job can use only an already calibrated ordinary
# wall. Do not assign new timings to legacy/mineral/staged/special targets.
static func supports_assisted_hand_drilling(profile:int,terrain:String="wall")->bool:
	return terrain in ["dirt","wall"] and (profile==STANDARD or uses_selective_hand_drilling(profile)) and hand_drill_real_seconds(profile,terrain,false)>0.

static func hand_drill_real_seconds(profile: int, terrain: String, staged: bool) -> float:
	if profile==VEHICLE_TRAINING and terrain=="dirt":return DIRT_SECONDS
	if staged and profile in [STANDARD, SEAMS_ONLY, SEAMS_AND_LOOSE_ROCK]:
		return SEAM_BATCH_SECONDS
	if uses_selective_hand_drilling(profile) and not staged:
		match terrain:
			"dirt": return -1.0 if profile in [SEAMS_AND_LOOSE_ROCK, VEHICLES_AND_LOOSE_WALL, LOOSE_WALL_ONLY,HOT_STUFF_HEAVY] else DIRT_SECONDS
			"wall": return LOOSE_SECONDS
			"ore", "crystal":
				if profile in [VEHICLES_AND_AUTHORED_DRILLING, AUTHORED_DRILLING_ONLY]:
					return MINERAL_HOST_SECONDS
		return -1.0
	if profile != STANDARD:
		return -1.0
	match terrain:
		"dirt": return DIRT_SECONDS
		"wall": return LOOSE_SECONDS
		"ore", "crystal": return MINERAL_HOST_SECONDS
	return -1.0
