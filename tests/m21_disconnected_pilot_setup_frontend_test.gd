extends "res://tests/m21_empty_tunnel.gd"
var courses:Array=[]
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	assert(g.current_id=="m21" and g.sim.structures[PAD].powered and g.sim.structures[PAD].level==2)
	g.sim.course_completed.connect(func(i,role):if role=="pilot":courses.append(i))
	var first:int=g.sim.workers.find_custom(func(w):return w.vehicle=="tunnel_scout")
	assert(first>=0 and g.sim.workers[first].get("pilot",false))
	var island:Vector2i=g.sim.workers[first].cell
	var isolated:Array=[]
	for c in g.sim.revealed:
		if g.sim.cells[c] not in ["floor","rubble"] or g.sim.structures.has(c) or g.sim.piles.has(c) or g.sim.workers.any(func(w):return w.cell==c):continue
		if g.sim._route(c,PAD,false,false,false,true)==null:isolated.append(c)
	isolated.sort_custom(func(a,b):return a.distance_squared_to(island)<b.distance_squared_to(island))
	print("Actually surveyed isolated dry tiles ",isolated)
	assert(not isolated.is_empty())
	var bank:Vector2i=isolated.front()
	assert(issue_move(first,bank))
	clock_until("actual aircraft lands on surveyed isolated bank",func():return g.sim.workers[first].cell==bank and g.sim.workers[first].state=="idle",30.)
	island=bank
	for n in 30:g._process(1./30.)
	print("First actual pilot aircraft at ",island," floor=",g.sim.cells[island])
	radar_focus(island);assert(select_tunnel(first) and g.hud._parking_action.text=="Выйти" and not g.hud._parking_action.disabled)
	input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(g.sim.workers[first].vehicle=="" and g.sim.workers[first].get("pilot",false) and g.sim.parked_vehicles.has(island))
	var dry=g.sim._route(g.sim.workers[first].cell,PAD,false,false,false,true)
	print("First pilot is now physically on remote bank ",g.sim.workers[first].cell," dry route to near school=",dry)
	assert(dry==null)
	var choices:Array=[]
	for c in g.sim.revealed:
		if g.sim.cells[c]=="crystal" and c.distance_squared_to(island)>4 and g.sim._route(g.sim.base,c,true)!=null:choices.append(c)
	choices.sort_custom(func(a,b):return a.distance_squared_to(g.sim.base)<b.distance_squared_to(g.sim.base))
	for c in choices.slice(0,4):radar_focus(c);cell(c,KEY_1)
	clock_until("real near-bank energy seams",func():return choices.slice(0,4).all(func(c):return g.sim.cells[c]!="crystal"),45.)
	for c in choices.slice(0,4):
		if g.sim.piles.has(c):g.hud.select_mode("collect");g.world.tile_pressed.emit(c)
	clock_until("real near-bank crystals delivered",func():return g.sim.crystals>=3 and g.sim.workers.all(func(w):return w.state=="idle"),60.)
	var stock:int=g.sim.crystals
	radar_focus(PAD);await order_tunnel()
	assert(g.sim.parked_vehicles.size()==2 and g.sim.parked_vehicles.has(island) and g.sim.crystals==stock-3)
	var bay:Vector2i=g.sim.parked_vehicles.keys().filter(func(c):return c!=island)[0]
	assert(g.sim._route(g.sim.workers[first].cell,bay,false,false,false,true)==null)
	var baseline:bool="baseline" in OS.get_cmdline_user_args()
	if not baseline:
		radar_focus(PAD);await toggle_pad();assert(not g.sim.structures[PAD].powered)
	radar_focus(bay);assert(select_empty(bay) and g.hud._parking_action.text=="Пилот")
	input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
	for n in (600 if baseline else 90):g._process(1./30.)
	assert(g.sim.parked_vehicles.has(bay) and g.sim.parked_vehicles[bay].get("driver_requested",false) and courses.is_empty() and not g.sim.workers.any(func(w):return w.state=="training_pilot"))
	print("Actual after waiting pilot=",g.sim.workers[first].cell," state=",g.sim.workers[first].state," role=",g.sim.workers[first].get("pilot",false)," stock=",g.sim.crystals," purchase stock=",stock-3)
	assert(g.sim.workers[first].state=="idle" and g.sim.workers[first].vehicle=="" and g.sim.workers[first].get("pilot",false) and g.sim.parked_vehicles[bay].vehicle_paid_crystals==3 and g.sim._route(g.sim.workers[first].cell,bay,false,false,false,true)==null)
	key(KEY_F5)
	print("ISOLATED_PILOT_BASELINE_REAL_STUCK" if baseline else "ISOLATED_PILOT_DARK_QUEUE_READY"," second paid craft ",bay," first isolated qualified foot Pilot ",first," at ",g.sim.workers[first].cell)
	quit()
