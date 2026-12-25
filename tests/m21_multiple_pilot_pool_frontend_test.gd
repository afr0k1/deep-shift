extends "res://tests/m21_empty_tunnel.gd"
var courses:Array=[]
func aircraft()->Array:
	return g.sim.workers.filter(func(w):return w.vehicle=="tunnel_scout")
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m21" and g.sim.structures[PAD].powered and g.sim.structures[PAD].level==2)
	g.sim.course_completed.connect(func(i,role):if role=="pilot":courses.append(i))
	if "read" in OS.get_cmdline_user_args():
		assert(aircraft().size()==2 and aircraft().all(func(w):return w.get("pilot",false) and not w.get("driver",false) and w.vehicle_paid_crystals==3 and w.get("independent_driver",false)))
		assert(courses.is_empty())
		print("MULTI_PILOT_COLD_OK two physically trained licensed aircraft survive separate Continue")
		quit();return
	assert(aircraft().size()==1)
	var first:int=g.sim.workers.find_custom(func(w):return w.vehicle=="tunnel_scout")
	var first_position:Vector2i=g.sim.workers[first].cell
	assert(g.sim.workers[first].get("pilot",false) and not g.sim.workers[first].get("driver",false))
	# Existing actual cold air-route slot may have only one energy crystal.
	# Earn the missing energy using surveyed normal excavations/collection.
	var choices:Array=[]
	for c in g.sim.revealed:
		if g.sim.cells[c]=="crystal" and g.sim._route(g.sim.base,c,true)!=null:choices.append(c)
	choices.sort_custom(func(a,b):return a.distance_squared_to(g.sim.base)<b.distance_squared_to(g.sim.base))
	if g.sim.crystals<3:
		for c in choices.slice(0,4):
			radar_focus(c);cell(c,KEY_1)
		clock_until("actual second-aircraft resource seams opened",func():return choices.slice(0,4).all(func(c):return g.sim.cells[c]!="crystal"),45.)
		for c in choices.slice(0,4):
			if g.sim.piles.has(c):g.hud.select_mode("collect");g.world.tile_pressed.emit(c)
		clock_until("physical crystals for second aircraft",func():return g.sim.crystals>=3 and g.sim.workers.all(func(w):return w.state=="idle"),60.)
	var stock:int=g.sim.crystals
	radar_focus(PAD);await order_tunnel()
	assert(g.sim.parked_vehicles.size()==1 and g.sim.crystals==stock-3)
	var bay:Vector2i=g.sim.parked_vehicles.keys()[0]
	radar_focus(bay);assert(select_empty(bay) and g.hud._parking_action.text=="Пилот")
	input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
	clock_until("second actual pilot trained and mounted while first remains occupied",func():return aircraft().size()==2,45.)
	assert(courses.size()==1 and courses[0]!=first and g.sim.workers[first].cell==first_position and g.sim.workers[first].vehicle=="tunnel_scout" and g.sim.crystals==stock-3)
	assert(aircraft().all(func(w):return w.get("pilot",false) and not w.get("driver",false) and w.vehicle_paid_crystals==3 and w.get("independent_driver",false)))
	key(KEY_F5)
	print("MULTI_PILOT_ACTUAL_SECOND_OK first=",first," second=",courses[0]," stock=",g.sim.crystals," first remains at ",first_position)
	quit()
