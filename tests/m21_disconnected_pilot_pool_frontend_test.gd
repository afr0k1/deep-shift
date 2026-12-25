extends "res://tests/m21_empty_tunnel.gd"
const ISLAND:=Vector2i(5,11)
var courses:Array=[]
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var args:=OS.get_cmdline_user_args()
	assert(g.current_id=="m21" and g.sim.parked_vehicles.size()==2 and g.sim.parked_vehicles.has(ISLAND) and g.sim.structures[PAD].level==2)
	var first:int=g.sim.workers.find_custom(func(w):return w.cell==ISLAND and w.get("pilot",false) and w.vehicle=="")
	assert(first>=0 and g.sim.workers[first].state=="idle")
	var bay:Vector2i=g.sim.parked_vehicles.keys().filter(func(c):return c!=ISLAND)[0]
	assert(g.sim.parked_vehicles[bay].get("driver_requested",false) and g.sim.parked_vehicles[bay].vehicle_paid_crystals==3 and g.sim._route(ISLAND,bay,false,false,false,true)==null)
	g.sim.course_completed.connect(func(i,role):if role=="pilot":courses.append(i))
	if "finish" in args:
		assert(g.sim.structures[PAD].powered and g.sim.workers.any(func(w):return w.state=="training_pilot"))
		var trainee:int=g.sim.workers.find_custom(func(w):return w.state=="training_pilot")
		assert(trainee!=first and g.sim.workers[trainee].vehicle=="" and not g.sim.workers[trainee].get("pilot",false))
		var stock:int=g.sim.crystals
		clock_until("real replacement pilot completes school and boards the second aircraft",func():return g.sim.workers[trainee].vehicle=="tunnel_scout",35.)
		assert(courses==[trainee] and g.sim.workers[trainee].get("pilot",false) and not g.sim.workers[trainee].get("driver",false) and g.sim.workers[trainee].vehicle_paid_crystals==3)
		assert(g.sim.parked_vehicles.has(ISLAND) and not g.sim.parked_vehicles.has(bay) and g.sim.workers[first].cell==ISLAND and g.sim.workers[first].get("pilot",false) and g.sim.workers[first].vehicle=="" and g.sim._route(ISLAND,bay,false,false,false,true)==null)
		assert(g.sim.crystals<=stock and g.sim.crystals>=0)
		key(KEY_F5)
		print("ISOLATED_PILOT_REPLACEMENT_COLD_OK first remains isolated, one reachable trainee=",trainee," actual paid aircraft boarded without refund or extra course")
		quit();return
	if g.sim.structures[PAD].powered:
		radar_focus(PAD);await toggle_pad()
	assert(not g.sim.structures[PAD].powered)
	for n in 90:g._process(1./30.)
	assert(courses.is_empty() and not g.sim.workers.any(func(w):return w.state=="training_pilot") and g.sim.parked_vehicles[bay].get("driver_requested",false))
	if "reconnect" in args:
		# The original qualified foot pilot is now reachable only because an
		# actual wall is drilled. Keep the school unpowered to prove no new
		# training was used; existing trained people do not need a lesson.
		radar_focus(Vector2i(4,11));cell(Vector2i(4,11),KEY_1)
		clock_until("physical excavation reconnects isolated pilot",func():return g.sim._route(g.sim.workers[first].cell,bay,false,false,false,true)!=null,45.)
		clock_until("existing reconnected trained pilot boards",func():return g.sim.workers[first].vehicle=="tunnel_scout",30.)
		assert(courses.is_empty() and not g.sim.workers.any(func(w):return w.state=="training_pilot") and g.sim.parked_vehicles.has(ISLAND) and not g.sim.parked_vehicles.has(bay) and g.sim.workers[first].vehicle_paid_crystals==3)
		print("ISOLATED_PILOT_RECONNECT_REUSE_OK ordinary wall opened, existing specialist physically walks, no additional lesson")
		quit();return
	radar_focus(PAD);await toggle_pad();assert(g.sim.structures[PAD].powered)
	clock_until("reachable school dispatches actual new pilot",func():return g.sim.workers.any(func(w):return w.state=="training_pilot"),12.)
	var trainee:int=g.sim.workers.find_custom(func(w):return w.state=="training_pilot")
	assert(trainee>=0 and trainee!=first and g.sim.workers[first].cell==ISLAND and g.sim._route(ISLAND,bay,false,false,false,true)==null)
	key(KEY_F5)
	assert(Save.read_slot().state.workers[trainee].state=="training_pilot")
	print("ISOLATED_PILOT_REPLACEMENT_COURSE_SAVED actual old first blocked, one real reachable course after restoring school power")
	quit()
