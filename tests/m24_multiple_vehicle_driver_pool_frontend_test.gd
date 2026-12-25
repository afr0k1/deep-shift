extends "res://tests/m24_empty_truck.gd"
var completed_courses:Array=[]
func focus_tile(c:Vector2i):
	g.world.focus_cell(c,8.0);g.world.render(g.sim,0.)
func request_staff(bay:Vector2i):
	focus_tile(bay);assert(select_empty(bay))
	assert(g.hud._parking_action.is_visible_in_tree() and not g.hud._parking_action.disabled)
	input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame
func buy()->Vector2i:
	var stock:int=g.sim.crystals
	key(KEY_1)
	input_click(g.hud._page_buttons.vehicles.get_global_rect().get_center());await process_frame
	var b:Button=g.hud._tools["vehicle_empty_truck"][0]
	assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame
	focus_tile(PAD);input_click(screen_cell(PAD));g._process(0.);await process_frame
	assert(g.sim.crystals==stock-2)
	var bays:Array=g.sim.parked_vehicles.keys()
	assert(not bays.is_empty())
	return bays.back()
func toggle_support():
	focus_tile(SUPPORT);cell(SUPPORT,KEY_1);await process_frame
	assert(g.hud._power_action.visible and not g.hud._power_action.disabled)
	input_click(g.hud._power_action.get_global_rect().get_center());await process_frame
func move_truck(i:int,c:Vector2i):
	focus_tile(g.sim.workers[i].cell);assert(select_truck(i))
	g.world.ground_command.emit(c)
	clock_until("actual mounted truck drives away from pad",func():return g.sim.workers[i].cell==c and g.sim.workers[i].state=="idle",30.)
func mounted()->Array:
	return g.sim.workers.filter(func(w):return w.vehicle=="small_truck")
func go():
	root.size=Vector2i(1280,720)
	g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var args:=OS.get_cmdline_user_args()
	g.sim.course_completed.connect(func(i,role):if role=="driver":completed_courses.append(i))
	if "read" in args:
		input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
		assert(g.current_id=="m24" and mounted().size()==1 and g.sim.parked_vehicles.size()==1)
		var first:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_truck")
		var bay:Vector2i=g.sim.parked_vehicles.keys()[0];var stock:int=g.sim.crystals
		assert(g.sim.parked_vehicles[bay].get("driver_requested",false) and not g.sim.structures[SUPPORT].powered and g.sim.workers.filter(func(w):return w.state=="training_driver").is_empty())
		for n in 90:g._process(1./30.)
		assert(completed_courses.is_empty() and mounted().size()==1 and g.sim.crystals==stock)
		await toggle_support()
		assert(g.sim.structures[SUPPORT].powered)
		clock_until("real second driver training starts after power returns",func():return g.sim.workers.any(func(w):return w.state=="training_driver"),12.)
		var trainee:int=g.sim.workers.find_custom(func(w):return w.state=="training_driver")
		assert(trainee>=0 and trainee!=first and g.sim.workers[trainee].vehicle=="" and not g.sim.workers[trainee].get("driver",false))
		clock_until("real second separately trained driver seats",func():return mounted().size()==2,35.)
		assert(completed_courses==[trainee] and g.sim.workers[trainee].driver and g.sim.workers[first].driver and g.sim.workers[first].vehicle=="small_truck" and g.sim.crystals==stock and g.sim.parked_vehicles.is_empty())
		assert(mounted().all(func(w):return w.get("independent_driver",false) and w.vehicle_paid_crystals==2))
		print("MULTI_DRIVER_COLD_SECOND_OK driver=",trainee," first=",first," exactly one new course, zero duplicate charge")
		# A qualified miner already on foot should be reused, not retrained.
		move_truck(first,Vector2i(1,6))
		focus_tile(Vector2i(1,6));assert(select_truck(first))
		assert(g.hud._parking_action.text=="Выйти")
		input_click(g.hud._parking_action.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(g.sim.workers[first].vehicle=="" and g.sim.workers[first].driver and g.sim.parked_vehicles.has(Vector2i(1,6)))
		var old_bay:=Vector2i(1,6)
		var payment:int=g.sim.crystals
		var third:=await buy()
		assert(third!=old_bay and g.sim.parked_vehicles.size()==2)
		await request_staff(third)
		clock_until("qualified dismounted driver boards third paid truck",func():return mounted().size()==2,25.)
		assert(g.sim.workers[first].vehicle=="small_truck" and g.sim.parked_vehicles.has(old_bay) and completed_courses==[trainee] and g.sim.crystals==payment-2)
		assert(g.sim.workers.filter(func(w):return w.get("driver",false)).size()==2)
		key(KEY_F5);assert(Save.read_slot().state.parked_vehicles.has(old_bay))
		print("MULTI_DRIVER_REUSE_OK two mounted drivers and one empty paid old hull; no unnecessary third course")
		quit();return
	g.completed=Campaign.PLAYABLE.keys();g._show_menu();await process_frame;await launch_row(23);g.set_process(false);g._process(0.)
	cell(Vector2i(3,7),KEY_3);cell(SUPPORT,KEY_5);cell(PAD,KEY_4)
	g.hud.select_mode("energy_fence");g.world.tile_pressed.emit(Vector2i(4,8));g._process(0.)
	assert(g.sim.structures.get(Vector2i(4,8),{}).get("powered",false))
	for c in [Vector2i(2,2),Vector2i(4,2),Vector2i(6,2),Vector2i(8,2),Vector2i(10,2),Vector2i(12,2),Vector2i(3,4),Vector2i(5,4)]:
		focus_tile(c);cell(c,KEY_1)
	clock_until("physical energy for three independent orders",func():return g.sim.crystals>=8 and g.sim.workers.all(func(w):return w.state=="idle"),75.)
	if g.sim.auto_collect:g.hud.priority_requested.emit("toggle_auto_collect")
	var stock:int=g.sim.crystals;var crew:int=g.sim.workers.size()
	if "parallel" in args:
		var first:=await buy();var second:=await buy()
		assert(first!=second and g.sim.parked_vehicles.size()==2 and g.sim.crystals==stock-4)
		await request_staff(first);await request_staff(second)
		assert(g.sim.workers.filter(func(w):return w.state=="training_driver").size()==1)
		var simultaneous_reservation:=false
		for n in 1800:
			g._process(1./30.)
			assert(g.sim.workers.filter(func(w):return w.state=="training_driver").size()<=1)
			simultaneous_reservation=simultaneous_reservation or (g.sim.workers.any(func(w):return w.state=="boarding_parked") and g.sim.workers.any(func(w):return w.state=="training_driver"))
			if mounted().size()==2:break
		assert(mounted().size()==2 and g.sim.parked_vehicles.is_empty() and g.sim.crystals==stock-4 and g.sim.workers.size()==crew)
		assert(completed_courses.size()==2 and completed_courses[0]!=completed_courses[1] and mounted().all(func(w):return w.driver and w.vehicle_paid_crystals==2))
		print("MULTI_DRIVER_PARALLEL_REQUESTS_OK two simultaneously pending paid hulls, exactly two distinct courses, no concurrent duplicate training, overlap=",simultaneous_reservation)
		quit();return
	var first_bay:=await buy();await request_staff(first_bay)
	clock_until("real first trained mounted driver",func():return mounted().size()==1,30.)
	var first:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_truck")
	assert(completed_courses==[first] and g.sim.crystals==stock-2,"first course="+str(completed_courses)+" index="+str(first)+" stock="+str(g.sim.crystals)+" old="+str(stock))
	move_truck(first,Vector2i(1,6))
	var second_bay:=await buy()
	assert(g.sim.crystals==stock-4 and g.sim.parked_vehicles.size()==1 and g.sim.workers.size()==crew)
	await toggle_support();assert(not g.sim.structures[SUPPORT].powered)
	await request_staff(second_bay);assert(g.sim.parked_vehicles[second_bay].driver_requested)
	await request_staff(second_bay);assert(not g.sim.parked_vehicles[second_bay].has("driver_requested"))
	for n in 90:g._process(1./30.)
	assert(completed_courses==[first] and mounted().size()==1 and g.sim.workers.filter(func(w):return w.state=="training_driver").is_empty())
	await request_staff(second_bay);assert(g.sim.parked_vehicles[second_bay].driver_requested)
	key(KEY_F5);assert(Save.read_slot().state.parked_vehicles[second_bay].driver_requested)
	print("MULTI_DRIVER_DARK_SECOND_SAVED actual first mounted; second paid/cancel/requeue with support dark, no duplicate training")
	quit()
