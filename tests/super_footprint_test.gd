extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim:=Sim.new()
	sim.load_mission({"rows":["SSSSSSSS","SB.....S","SW.....S","S......S","S......S","SSSSSSSS"],"goal":99,"ore":120,"crystals":20})
	var plant:=Vector2i(2,1)
	var pad:=Vector2i(3,1)
	var support:=Vector2i(3,2)
	var anchor:=Vector2i(5,2)
	var side:=Vector2i(5,1)
	var front:=Vector2i(4,2)
	var front2:=Vector2i(4,1)
	var facing:=Vector2i.LEFT
	for item in [[plant,"power_station"],[pad,"teleport_pad"],[support,"support_station"],[support,"upgrade"],[front,"road"]]:
		sim.action_at(item[0],item[1])
	assert(sim.structures[support].powered and sim.roads[front])
	assert(sim.single_cell_placement_preview(anchor,"super_teleport",facing).role=="invalid")
	sim.action_at(front2,"road")
	assert(sim.roads[front2] and sim.single_cell_placement_preview(anchor,"super_teleport",facing).role=="valid")
	sim.staged_build=true
	var ore:=sim.ore
	var crystals:=sim.crystals
	sim.action_at(anchor,"super_teleport",facing)
	assert(sim.construction_sites[anchor].super_facing==facing and sim.geology_apron_owner(side)==anchor)
	assert(sim._route(sim.base,anchor,false)!=null and sim._route(sim.base,side,false)!=null)
	sim.action_at(side,"road")
	assert(not sim.construction_sites.has(side) and sim.ore==ore-20)
	var checkpoint:=Save.capture("super-geometry",sim)
	assert(checkpoint.version==Save.SUPER_FOOTPRINT_VERSION and Save.restore(sim,checkpoint))
	var bad:=checkpoint.duplicate(true)
	bad.state.construction_sites[anchor].super_facing=Vector2i.DOWN
	assert(not Save.restore(sim,bad))
	bad=checkpoint.duplicate(true)
	bad.state.roads.erase(front2)
	assert(not Save.restore(sim,bad))
	sim.action_at(side,"super_teleport",facing)
	assert(not sim.construction_sites.has(anchor) and sim.geology_apron_owner(side)==side and sim.ore==ore and sim.crystals==crystals)
	sim.action_at(anchor,"super_teleport",facing)
	for i in 2000:
		sim.advance(.05)
		if sim.structures.has(anchor): break
	assert(sim.structures.get(anchor,{}).get("powered",false))
	assert(Save.restore(sim,Save.capture("super-geometry",sim)))
	sim.action_at(side,"upgrade")
	assert(sim.structures[anchor].level==2)
	assert(sim.toggle_structure_power(anchor))
	assert(not sim.structures[anchor].powered)
	assert(Save.restore(sim,Save.capture("super-geometry",sim)))
	assert(sim.toggle_structure_power(anchor))
	assert(sim.structures[anchor].powered)
	print("SUPER_FOOTPRINT_OK: required approach roads, staged reservation, invalid layout, cancel/refund, actual delivery, power and save")
	quit(0)
