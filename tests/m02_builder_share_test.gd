extends SceneTree
const Sim=preload("res://game/mine_sim.gd")
const C=preload("res://missions/campaign.gd")
func _initialize():
	for option in ["build","haul","barriers_off","other"]:
		var s=Sim.new();s.load_mission(C.mission("m02"));assert(s.share_builder_with_collection)
		if option=="other":s.share_builder_with_collection=false
		if option=="haul":s.prioritize_job("haul")
		if option=="barriers_off":s.toggle_site_barrier_priority()
		for c in s.cells:s.revealed[c]=true
		var cell:=Vector2i(1,3);var pool=Vector2i(4,3)
		s.construction_sites[cell]={"kind":"teleport_pad","delivered":0,"ore":8,"total":8,"crystals":0,"barriers_placed":0}
		s._mark_collection(pool,false);s._dispatch()
		var builders=s.workers.filter(func(w):return w.state=="supply_pickup").size()
		var pickers=s.workers.filter(func(w):return w.state=="collecting" and w.pile_cell==pool).size()
		assert(builders==int(option=="build") and pickers==3-builders,option)
		var before=s.workers.duplicate(true);s._dispatch()
		assert(s.workers==before,"no claim or cargo is preempted")
	print("M02_BUILDER_SHARE_OK: paid construction, haul-first, barriers off, old rules, no existing claim interrupted")
	quit()
