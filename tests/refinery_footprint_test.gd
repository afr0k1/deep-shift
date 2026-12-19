extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const Save=preload("res://game/mission_save.gd")

func _initialize() -> void:
	var sim:=Sim.new()
	sim.load_mission({"rows":["B.....S","W.....S","......S","SSSSSSS"],"goal":99,"ore":100,"crystals":10})
	var plant:=Vector2i(1,0)
	var support:=Vector2i(2,0)
	var entry:=Vector2i(3,0)
	var center:=Vector2i(4,0)
	var rear:=Vector2i(5,0)
	sim.action_at(plant,"power_station")
	sim.action_at(support,"support_station")
	sim.action_at(support,"upgrade")
	assert(sim.structures[support].powered)
	assert(sim.single_cell_placement_preview(center,"ore_refinery",Vector2i.LEFT).role=="invalid")
	sim.action_at(entry,"road")
	assert(sim.roads[entry])
	assert(sim.single_cell_placement_preview(center,"ore_refinery",Vector2i.LEFT).role=="valid")
	# Test staged reservation on the exact same public simulation action.
	sim.staged_build=true
	var ore:=sim.ore
	var crystals:=sim.crystals
	sim.action_at(center,"ore_refinery",Vector2i.LEFT)
	assert(sim.construction_sites[center].refinery_facing==Vector2i.LEFT and sim.refinery_back_owner(rear)==center)
	assert(sim._route(sim.base,rear,false)==null and sim._route(sim.base,entry,false)!=null)
	var saved:=Save.capture("refinery-test",sim)
	assert(saved.version==Save.REFINERY_FOOTPRINT_VERSION and Save.restore(sim,saved))
	var bad:=saved.duplicate(true)
	bad.state.construction_sites[center].refinery_facing=Vector2i.UP
	assert(not Save.restore(sim,bad))
	bad=saved.duplicate(true)
	bad.state.roads.erase(entry)
	assert(not Save.restore(sim,bad))
	sim.action_at(rear,"ore_refinery",Vector2i.LEFT)
	assert(not sim.construction_sites.has(center) and sim.refinery_back_owner(rear)==rear and sim.ore==ore and sim.crystals==crystals)
	# Rebuild with normal actual delivery and verify front work tile.
	sim.action_at(center,"ore_refinery",Vector2i.LEFT)
	for i in 2000:
		sim.advance(.05)
		if sim.structures.has(center): break
	assert(sim.structures.get(center,{}).get("powered",false))
	assert(sim._is_refinery_work_tile(entry,center) and not sim._is_refinery_work_tile(rear,center))
	assert(Save.restore(sim,Save.capture("refinery-test",sim)))
	var corridor:=Sim.new()
	corridor.load_mission({"rows":["B......","WSSSSSS"],"goal":99,"ore":100,"crystals":10})
	corridor.action_at(plant,"power_station")
	corridor.action_at(support,"support_station")
	corridor.action_at(support,"upgrade")
	corridor.action_at(entry,"road")
	assert(corridor._route(corridor.base,Vector2i(6,0),false)!=null)
	var preview:=corridor.single_cell_placement_preview(center,"ore_refinery",Vector2i.LEFT)
	assert(preview.role=="invalid" and preview.reason.contains("перекроет проход"))
	# A surveyed pre-existing road may be physically reachable yet disconnected.
	# Its reason is different from the absent road, and the click spends nothing.
	var disconnected:=Sim.new()
	disconnected.load_mission({"rows":["B...R..","W......","......."],"goal":99,"ore":100,"crystals":10})
	var approach:=Vector2i(4,0)
	var anchor:=Vector2i(5,0)
	assert(disconnected.roads.has(approach) and not disconnected.roads[approach])
	assert(disconnected._route(disconnected.base,approach,false)!=null)
	var denial:=disconnected.single_cell_placement_preview(anchor,"ore_refinery",Vector2i.LEFT)
	assert(denial.role=="invalid" and denial.reason=="Подключите дорожку перед входом к сети.")
	disconnected.action_at(anchor,"ore_refinery",Vector2i.LEFT)
	assert(disconnected.message==denial.reason and disconnected.ore==100 and disconnected.crystals==10 and not disconnected.structures.has(anchor))
	print("REFINERY_FOOTPRINT_OK: powered/unpowered entry, staged rear reservation, cancel/refund, delivery and version validation")
	quit(0)
