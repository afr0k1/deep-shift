extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")
const PAD:=Vector2i(3,1)
const ROAD:=Vector2i(2,1)
func _initialize()->void:
	var sim:=Sim.new()
	sim.load_mission({"rows":["SSSSSSS","SB....S","SW....S","S.....S","SSSSSSS"],"goal":99,"ore":100,"crystals":10,"classic_power":true,"vehicle_parking":true,"reinforcements_enabled":true})
	sim.action_at(sim.base,"upgrade")
	assert(sim.single_cell_placement_preview(PAD,"teleport_pad",Vector2i.LEFT).role=="invalid")
	sim.action_at(ROAD,"road")
	assert(sim.roads.has(ROAD) and sim._connected.has(ROAD))
	assert(sim.single_cell_placement_preview(PAD,"teleport_pad",Vector2i.RIGHT).role=="invalid")
	assert(sim.single_cell_placement_preview(PAD,"teleport_pad",Vector2i.LEFT).role=="valid")
	sim.staged_build=true
	var stock:=sim.ore
	sim.action_at(PAD,"teleport_pad",Vector2i.LEFT)
	assert(sim.construction_sites[PAD].pad_facing==Vector2i.LEFT and sim.ore==stock-8)
	assert(not sim.can_reclaim_training_road(ROAD))
	assert(sim._route(sim.base,PAD,false)==[ROAD,PAD])
	assert(sim._route(PAD,Vector2i(4,1),false).front()==ROAD)
	var checkpoint:=Save.capture("full-pad-fixture",sim)
	assert(checkpoint.version==Save.FULL_PAD_VERSION and Save.restore(sim,checkpoint))
	var bad:=checkpoint.duplicate(true)
	bad.state.construction_sites[PAD].pad_facing=Vector2i.RIGHT
	assert(not Save.restore(sim,bad))
	bad=checkpoint.duplicate(true)
	bad.state.roads.erase(ROAD)
	assert(not Save.restore(sim,bad))
	bad=checkpoint.duplicate(true)
	bad.state.workers[0].cell=Vector2i(4,1)
	bad.state.workers[0].pos=Vector2(4,1)
	bad.state.workers[0].path=[PAD]
	assert(not Save.restore(sim,bad))
	sim.action_at(PAD,"teleport_pad",Vector2i.LEFT)
	assert(sim.ore==stock and sim.can_reclaim_training_road(ROAD))
	sim.action_at(PAD,"teleport_pad",Vector2i.LEFT)
	for _i in 2000:
		sim.advance(.05)
		if sim.structures.has(PAD):break
	assert(sim.structures.has(PAD) and sim._connected.has(PAD) and not sim.structures[PAD].powered)
	sim.action_at(PAD,"upgrade")
	assert(sim.structures[PAD].level==2)
	var plant:=Vector2i(2,2)
	sim.action_at(plant,"power_station")
	assert(sim.construction_sites.has(plant),sim.message)
	for _i in 2000:
		sim.advance(.05)
		if sim.structures.has(plant):break
	assert(sim.structures[PAD].powered)
	assert(Save.restore(sim,Save.capture("full-pad-fixture",sim)))
	var prior_crew:=sim.active_worker_count()
	assert(sim._reinforcement_bay(PAD)==ROAD)
	sim.request_reinforcement(PAD)
	for _i in 100:
		sim.advance(.05)
		if sim.active_worker_count()>prior_crew:break
	assert(sim.active_worker_count()==prior_crew+1 and sim.workers.back().cell==ROAD)
	assert(Save.restore(sim,Save.capture("full-pad-fixture",sim)))
	# True narrow passage cannot be silently turned into a one-ended pad.
	var tunnel:=Sim.new()
	tunnel.load_mission({"rows":["SSSSSSS","SB...WS","SSSSSSS"],"goal":99,"ore":50,"crystals":10})
	tunnel.action_at(ROAD,"road")
	assert(tunnel.single_cell_placement_preview(PAD,"teleport_pad",Vector2i.LEFT).reason.contains("перекроет"))
	print("FULL_PAD_FOOTPRINT_OK: classic unpowered pad, staged cancellation/refund, protected entrance, corrupt orientation/road/path rejects, upgrade before plant and corridor guard")
	quit()
