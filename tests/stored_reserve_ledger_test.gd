extends SceneTree
# Fixed-step stock/power ordering and legacy compatibility at the simulator's normal action entry point.
const Simulation := preload("res://game/mine_sim.gd")
const Save := preload("res://game/mission_save.gd")
const Campaign := preload("res://missions/campaign.gd")
const STATION := Vector2i(5,3)
const ROAD := Vector2i(3,3)
const PAD := Vector2i(4,3)
const LOOSE := Vector2i(6,4)
const SUPPORT := Vector2i(6,3)

class MeteredSimulation extends "res://game/mine_sim.gd":
	var power_updates := 0
	func _update_power() -> void:
		power_updates += 1
		super._update_power()

func _initialize() -> void:
	call_deferred("_test")

func _fixture(reserve: int, opt_in: bool, prebuilt := false):
	var sim = MeteredSimulation.new()
	var data := Campaign.mission(Campaign.POWER_RESERVE_PRACTICE_ID)
	data.goal = 99
	data.crystals = (0 if prebuilt else 2) + reserve
	data.ore = 14
	data.allowed_modes = ["power_station","support_station","vehicle","collect"]
	if prebuilt:
		data.initial_structures.append({"cell":STATION,"kind":"power_station"})
	sim.load_mission(data)
	sim.rehydrate_stored_reserve_power(opt_in)
	return sim

func _test() -> void:
	var sim = _fixture(0,true)
	assert(sim.structures[sim.base].powered and not sim.roads[ROAD])
	sim.action_at(STATION,"power_station")
	assert(sim.construction_sites[STATION].total == 14 and sim.crystals == 0)
	assert(_to(sim,func(): return sim.structures.has(STATION),110.0))
	assert(sim._connected.has(STATION) and not sim.structures[STATION].powered and not sim.structures[PAD].powered)
	assert(sim.delivered_crystals == 0 and sim.piles[LOOSE].crystal == 1 and sim.station_charge.is_empty())

	sim.action_at(LOOSE,"collect")
	assert(_to(sim,func(): return sim.workers.any(func(w): return w.state == "hauling" and w.cargo == "crystal"),30.0))
	assert(not sim.structures[STATION].powered and sim.crystals == 0)
	assert(_to(sim,func(): return sim.delivered_crystals == 1 and sim.structures[STATION].powered,45.0))
	assert(sim.crystals == 1 and sim.structures[PAD].powered and sim.roads[ROAD])
	sim.advance(70.0)
	assert(sim.crystals == 1 and sim.structures[STATION].powered and sim.station_charge.is_empty() and sim.spent_at_station.is_empty())

	sim.action_at(SUPPORT,"support_station")
	assert(sim.construction_sites[SUPPORT].crystals == 1 and sim.crystals == 0)
	assert(sim._connected.has(STATION) and sim.structures[sim.base].powered and not sim.structures[STATION].powered and not sim.structures[PAD].powered)
	sim.action_at(SUPPORT,"support_station")
	assert(sim.crystals == 1 and sim.structures[STATION].powered and not sim.construction_sites.has(SUPPORT))

	var preexisting = _fixture(1,true)
	preexisting.action_at(STATION,"power_station")
	assert(_to(preexisting,func(): return preexisting.structures.has(STATION),110.0))
	assert(preexisting.crystals == 1 and preexisting.structures[STATION].powered and preexisting.delivered_crystals == 0 and preexisting.piles.has(LOOSE))

	var refund = _fixture(1,true,true)
	refund.action_at(PAD,"vehicle")
	assert(refund.crystals == 0 and not refund.structures[PAD].powered and refund.workers.any(func(w): return w.state == "boarding" and w.boarding_cost.y == 1))
	assert(_to(refund,func(): return refund.crystals == 1,70.0))
	assert(refund.structures[PAD].powered and not refund.workers.any(func(w): return not w.vehicle.is_empty() or w.boarding_cost.y > 0))

	# Start the creature at the depot so the real raid executes on this fixed tick.
	# There are no loose piles left when asking it to take stored stock.
	var raid = _fixture(1,true,true)
	raid.piles.clear()
	_add_raider(raid)
	var before: int = raid.power_updates
	raid.advance(Simulation.STEP)
	assert(raid.crystals == 0 and not raid.structures[STATION].powered and raid.power_updates == before + 1)
	assert(raid.structures[raid.base].powered and raid._connected.has(STATION))

	# Same-tick theft and real arriving cargo net out before commit; no transient dark state.
	var exchange = _fixture(1,true,true)
	exchange.action_at(LOOSE,"collect")
	assert(_to(exchange,func(): return exchange.workers.any(func(w): return w.state == "hauling" and w.cell == exchange.base and w.cargo == "crystal" and w.path.is_empty()),45.0))
	assert(exchange.piles.is_empty())
	_add_raider(exchange)
	before = exchange.power_updates
	exchange.advance(Simulation.STEP)
	assert(exchange.crystals == 1 and exchange.delivered_crystals == 1 and exchange.structures[STATION].powered)
	assert(exchange.monsters[0].state == "retreating" and exchange.power_updates == before)

	var battery = Simulation.new()
	battery.load_mission(Campaign.mission("m16"))
	battery.rehydrate_stored_reserve_power(true)
	assert(battery.battery_mode and not battery.has_meta(Simulation.STORED_RESERVE_META))
	var legacy = Simulation.new()
	legacy.load_mission(Campaign.mission(Campaign.POWER_PRACTICE_ID))
	legacy.set_meta(&"experimental_plant_facing",Vector2i.DOWN)
	legacy.action_at(STATION,"power_station")
	var v32 := Save.capture(Campaign.POWER_PRACTICE_ID,legacy)
	var restored = Simulation.new()
	assert(v32.version == 32 and Save.restore(restored,v32))
	assert(Save.capture(Campaign.POWER_PRACTICE_ID,restored) == v32 and not restored.has_meta(Simulation.STORED_RESERVE_META))
	assert(_to(restored,func(): return restored.finished,120.0))
	assert(restored.crystals == 0 and restored.structures[STATION].powered)
	print("STORED_RESERVE_LEDGER_OK: actual collect, existing stock, construction cancel, boarding refund, theft, atomic tick, battery and old v32")
	quit(0)

func _add_raider(sim) -> void:
	var p: Vector2i = sim.base
	sim.monsters.append({"kind":"rock","cell":p,"den":Vector2i(1,2),"pos":Vector2(p),"next":Simulation.NONE,"state":"roaming","warning":0.0,"repelled":false})

func _to(sim, condition: Callable, seconds: float) -> bool:
	for i in ceili(seconds / Simulation.STEP):
		if condition.call(): return true
		sim.advance(Simulation.STEP)
	return condition.call()
