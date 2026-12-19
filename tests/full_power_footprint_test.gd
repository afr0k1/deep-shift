extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const PLANT:=Vector2i(3,3)
const ROAD:=Vector2i(3,2)
const SIDE:=Vector2i(4,3)
func _initialize()->void:
	var sim:=Sim.new()
	sim.load_mission({"rows":["SSSSSSSS","SB.....S","SW.....S","SW.....S","S......S","SSSSSSSS"],"goal":99,"ore":40,"crystals":6,"battery_mode":true,"charge_seconds":8.0})
	for tile in [Vector2i(2,1),Vector2i(3,1),ROAD]:
		sim.action_at(tile,"road")
		assert(sim.roads.has(tile) and not sim.roads[tile] and sim._connected.has(tile))
	assert(sim.single_cell_placement_preview(PLANT,"power_station",Vector2i.LEFT).role=="invalid")
	assert(sim.single_cell_placement_preview(PLANT,"power_station",Vector2i.UP).role=="valid")
	sim.staged_build=true
	var stock:=sim.ore
	sim.action_at(PLANT,"power_station",Vector2i.UP)
	assert(sim.construction_sites[PLANT].full_power_facing==Vector2i.UP and sim.experimental_plant_body_owner(SIDE)==PLANT)
	assert(sim._route(sim.base,SIDE,false)==null and sim._route(sim.base,ROAD,false)!=null)
	var checkpoint:=Save.capture("full-power-fixture",sim)
	assert(checkpoint.version==Save.FULL_POWER_VERSION and Save.restore(sim,checkpoint))
	var bad:=checkpoint.duplicate(true)
	bad.state.construction_sites[PLANT].full_power_facing=Vector2i.DOWN
	assert(not Save.restore(sim,bad))
	bad=checkpoint.duplicate(true)
	bad.state.roads.erase(ROAD)
	assert(not Save.restore(sim,bad))
	sim.action_at(SIDE,"power_station",Vector2i.UP)
	assert(sim.ore==stock and sim.experimental_plant_body_owner(SIDE)==SIDE)
	sim.action_at(PLANT,"power_station",Vector2i.UP)
	for i in 2000:
		sim.advance(.05)
		if sim.structures.has(PLANT):break
	assert(sim.structures.has(PLANT) and sim._connected.has(PLANT) and not sim.structures[PLANT].powered)
	assert(Save.restore(sim,Save.capture("full-power-fixture",sim)))
	sim.action_at(SIDE,"fuel_station")
	for i in 300:
		sim.advance(.05)
		if sim.workers.any(func(w): return w.state=="fuel_deliver" and w.target==PLANT and not w.path.is_empty()):break
	assert(sim.workers.any(func(w):return w.state=="fuel_deliver" and w.target==PLANT and w.path.back()==ROAD))
	assert(Save.restore(sim,Save.capture("full-power-fixture",sim)))
	for i in 300:
		sim.advance(.05)
		if sim.structures[PLANT].powered:break
	assert(sim.structures[PLANT].powered and sim.roads[ROAD])
	assert(Save.restore(sim,Save.capture("full-power-fixture",sim)))
	sim.advance(10.0)
	assert(not sim.structures[PLANT].powered and not sim.roads[ROAD])
	for i in 300:
		sim.advance(.05)
		if sim.discharged_crystals==1:break
	assert(sim.discharged_crystals==1)
	assert(Save.restore(sim,Save.capture("full-power-fixture",sim)))
	print("FULL_POWER_FOOTPRINT_OK: dark connected front, side ownership/routing, staged cancel and physical build, fuel via front, depletion and spent return, scoped v37 saves")
	quit()
