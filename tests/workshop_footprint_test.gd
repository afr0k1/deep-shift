extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const WORKSHOP:=Vector2i(5,2)
const BAY:=Vector2i(4,2)
const PAD:=Vector2i(3,1)
func _initialize()->void:
	var rates:Array[float]=[]
	for tier in [1,2]:
		var sim:=Sim.new()
		sim.load_mission({"rows":["SSSSSSSS","SB.....S","SW.....S","SW.....S","S......S","SSSSSSSS"],"goal":99,"ore":120,"crystals":20,"vehicle_parking":true})
		for order in [[Vector2i(2,1),"power_station"],[PAD,"teleport_pad"],[Vector2i(3,2),"support_station"],[Vector2i(3,2),"upgrade"]]:
			sim.action_at(order[0],order[1])
		assert(sim.single_cell_placement_preview(WORKSHOP,"upgrade_station",Vector2i.LEFT).role=="invalid")
		sim.action_at(BAY,"road")
		assert(sim.roads[BAY])
		sim.staged_build=true
		var stock:=sim.ore
		sim.action_at(WORKSHOP,"upgrade_station",Vector2i.LEFT)
		assert(sim.construction_sites[WORKSHOP].workshop_facing==Vector2i.LEFT and sim.workshop_bay_owner(BAY)==WORKSHOP)
		assert(sim.ore==stock-20)
		var checkpoint:=Save.capture("workshop-fixture",sim)
		assert(checkpoint.version==Save.WORKSHOP_FOOTPRINT_VERSION and Save.restore(sim,checkpoint))
		var invalid:=checkpoint.duplicate(true)
		invalid.state.construction_sites[WORKSHOP].workshop_facing=Vector2i.RIGHT
		assert(not Save.restore(sim,invalid))
		sim.action_at(WORKSHOP,"upgrade_station",Vector2i.LEFT)
		assert(sim.ore==stock and sim.workshop_bay_owner(BAY)==BAY)
		sim.action_at(WORKSHOP,"upgrade_station",Vector2i.LEFT)
		for _i in 2000:
			sim.advance(.05)
			if sim.structures.has(WORKSHOP):break
		assert(sim.structures.get(WORKSHOP,{}).get("powered",false))
		if tier==2:sim.action_at(WORKSHOP,"upgrade")
		assert(sim.structures[WORKSHOP].level==tier)
		sim.action_at(PAD,"vehicle_truck")
		for _i in 200:
			sim.advance(.05)
			if sim.workers.any(func(w):return w.vehicle=="small_truck"):break
		var ix:=sim.workers.find_custom(func(w):return w.vehicle=="small_truck")
		assert(ix>=0)
		sim.request_vehicle_upgrade(ix)
		for _i in 200:
			sim.advance(.05)
			if sim.workers[ix].state=="upgrading_vehicle" and sim.workers[ix].path.is_empty():break
		assert(sim.workers[ix].cell==BAY and sim.workers[ix].state=="upgrading_vehicle")
		var before:float=sim.workers[ix].progress
		sim.advance(.3)
		rates.append(sim.workers[ix].progress-before)
		assert(sim.toggle_structure_power(WORKSHOP))
		var paused:float=sim.workers[ix].progress
		sim.advance(1.0)
		assert(sim.workers[ix].progress==paused)
		checkpoint=Save.capture("workshop-fixture",sim)
		assert(Save.restore(sim,checkpoint))
		invalid=checkpoint.duplicate(true)
		invalid.state.workers[ix].cell=Vector2i(5,3)
		invalid.state.workers[ix].pos=Vector2(5,3)
		assert(not Save.restore(sim,invalid))
		assert(sim.toggle_structure_power(WORKSHOP))
		sim.advance(4.0)
		assert(sim.workers[ix].get("vehicle_upgraded",false) and sim.workers[ix].cell!=BAY)
	assert(is_equal_approx(rates[1],rates[0]*2))
	print("WORKSHOP_FOOTPRINT_OK: oriented service lane, v36 staged/cancel/resume and corrupt save rejection, exact 2x upgrade speed, cleared bay")
	quit()
