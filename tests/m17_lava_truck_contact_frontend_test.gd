extends "res://tests/m17_dormant_chamber_frontend_test.gd"
const STATIONARY_TRUCK:=Vector2i(19,11)
const SAFE_TRUCK:=Vector2i(16,11)
const HOME_PARK:=Vector2i(7,10)
const ALT_PARK:=Vector2i(6,10)

func start_move(i:int,target:Vector2i):
	pick_actor(i)
	var clicked:=false
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(target,8.,yaw);g.world.render(g.sim,0.)
		var at:=screen_cell(target)
		if not at.is_finite() or g.world._is_crew_pointer_blocked(at):continue
		for pressed in [true,false]:
			var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_RIGHT;e.position=at;e.pressed=pressed;root.push_input(e,true)
		clicked=true;break
	assert(clicked);await process_frame
	assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==target)

func park_actor(i:int,hp:int):
	var s=g.sim;var w:Dictionary=s.workers[i];var place:Vector2i=w.cell
	pick_actor(i);g._process(0.);await process_frame
	var label:Label=g.hud._parking_label;var b:Button=g.hud._parking_action
	assert(label.text=="Самосвал %d%%"%hp and label.tooltip_text.contains("Прочность корпуса: %d%%"%hp))
	assert(b.is_visible_in_tree() and not b.disabled and b.text=="Выйти")
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(w.vehicle=="" and not w.has("chassis_integrity") and not w.has("lava_contact") and s.parked_vehicles[place].get("chassis_integrity",100)==hp and s.parked_vehicles[place].vehicle_paid_crystals==2)

func board_as(i:int,c:Vector2i,hp:int):
	var s=g.sim
	pick_actor(i);assert(g._selected_miner==i)
	g.world.focus_cell(c,8.,-.7);g.world.render(s,0.)
	var rig:Node3D=g.world.parked.get(c);assert(rig!=null)
	var hit:=false
	for yaw in 8:
		g.world.render(s,0.)
		for y in [.34,.52,.7,1.,.1]:
			for x in [0.,.2,-.2,.38,-.38]:
				var at:Vector2=g.world.cam.unproject_position(rig.global_position+Vector3(x,y,0.))
				var tile:Vector2i=g.world._pick(at)
				if g.world._pick_parked_vehicle(at,g.world._pick_distance_sq,tile)==c and not g.world._is_crew_pointer_blocked(at):
					input_click(at)
					if g._selected_parked==c:hit=true;break
			if hit:break
		if hit:break
		key(KEY_Q)
	assert(hit and g._selected_miner==i);g._process(0.);await process_frame
	var b:Button=g.hud._parking_action
	assert(g.hud._parking_label.text=="Самосвал %d%%"%hp and b.is_visible_in_tree() and not b.disabled and b.text=="Сесть")
	input_click(b.get_global_rect().get_center());await process_frame
	clock_until("different selected qualified miner physically boards parked hull",func():return s.workers[i].vehicle=="small_truck" and not s.parked_vehicles.has(c),30.)
	assert(s.workers[i].vehicle_paid_crystals==2 and s.workers[i].get("chassis_integrity",100)==hp and not s.workers[i].has("lava_contact"))
func contact_record(w:Dictionary,m:Dictionary)->Array:
	return [g.sim.elapsed_ticks,w.pos,m.pos,Vector2(w.pos).distance_to(Vector2(m.pos)),m.state]

func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m17" and s.resource_priority.get("eastern_lava_chamber",false) and s.resource_priority.get("lava_truck_fleet",false) and s.active_worker_count()==7 and s.crystals==0 and not s.finished and not s.failed)
	var ids:Array=[]
	for i in s.workers.size():
		if s.workers[i].vehicle=="small_truck":
			assert(s.workers[i].driver and s.workers[i].vehicle_paid_crystals==2 and s.workers[i].independent_driver);ids.append(i)
	if "swap" in a:
		assert(s.resource_priority.get("lava_truck_contact",false) and ids.size()==2 and s.parked_vehicles[HOME_PARK].chassis_integrity==75 and not s.parked_vehicles[HOME_PARK].has("lava_contact"))
		var original:int=s.workers.find_custom(func(w):return w.cell==HOME_PARK and w.vehicle=="" and w.get("driver",false))
		var alternate:int=s.workers.find_custom(func(w):return w.cell==ALT_PARK and w.vehicle=="small_truck" and w.driver)
		assert(original>=0 and alternate>=0 and original!=alternate)
		await park_actor(alternate,100)
		await board_as(alternate,HOME_PARK,75)
		await visit(alternate,Vector2i(8,10)) # clear the old driver physically, not just camera selection
		await board_as(original,ALT_PARK,100)
		assert(s.parked_vehicles.is_empty() and s.workers.filter(func(w):return w.vehicle=="small_truck" and w.driver and w.vehicle_paid_crystals==2).size()==3)
		assert(s.workers[alternate].chassis_integrity==75 and not s.workers[original].has("chassis_integrity") and s.crystals==0 and s.active_worker_count()==7)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M17_REAL_HULL_DRIVER_SWAP_F5 damaged 75% now driver=",alternate," former driver=",original," healthy 100%; stock untouched")
		g.queue_free();await process_frame;await process_frame;quit();return
	assert(ids.size()==3)
	var driver:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and w.cell in [Vector2i(18,11),STATIONARY_TRUCK])
	assert(driver>=0)
	var w:Dictionary=s.workers[driver]
	var first:Dictionary=s.monsters.filter(func(m):return m.den==FIRST_SLEEPER)[0]
	var second:Dictionary=s.monsters.filter(func(m):return m.den==SECOND_SLEEPER)[0]
	assert(second.state=="sleeping" and w.state=="idle" and w.cargo_units.is_empty())
	if "windup" in a:
		assert(s.resource_priority.get("lava_truck_contact",false) and w.cell==Vector2i(18,11) and first.state=="warning" and not w.has("chassis_integrity") and not w.has("lava_contact") and not s.defense_alert_active)
		clock_until("same natural monster rises before any contact can count",func():return first.state=="roaming",15.)
		assert(not w.has("chassis_integrity") and not s.defense_alert_active)
		clock_until("six actual consecutive stationary contact ticks",func():return w.get("lava_contact",{}).get("ticks",0)==6,15.)
		assert(w.lava_contact.den==FIRST_SLEEPER and first.state=="roaming" and Vector2(w.pos).distance_to(Vector2(first.pos))<=.85 and not w.has("chassis_integrity") and not s.defense_alert_active and w.pos==Vector2(w.cell))
		key(KEY_F5);assert(Save.read_slot().state.workers[driver]==w)
		print("M17_REAL_TRUCK_CONTACT_PARTIAL_F5 t=",s.elapsed_ticks," contact=",w.lava_contact," driver=",driver," monster=",first.pos," truck=",w.pos)
		quit();return
	if "moving" in a:
		assert(s.resource_priority.get("lava_truck_contact",false) and w.get("lava_contact",{}).get("ticks",0)==6 and first.state=="roaming" and not w.has("chassis_integrity"))
		var now:Vector2=w.pos
		await start_move(driver,SAFE_TRUCK)
		clock_until("one actual moving tick clears partial contact counter",func():return w.pos!=now,4.)
		assert(not w.has("lava_contact") and not w.has("chassis_integrity") and not s.defense_alert_active)
		clock_until("actual timely withdrawal remains undamaged",func():return w.cell==SAFE_TRUCK and w.state=="idle",15.)
		clock_until("first danger passes without artificial damage",func():return first.state!="roaming",15.)
		assert(not w.has("chassis_integrity") and not w.has("lava_contact") and not s.defense_alert_active and s.crystals==0)
		print("M17_REAL_TRUCK_CONTACT_MOVE_RESET_OK six partial ticks then genuine movement, intact hull")
		quit();return
	if "hit" in a:
		assert(s.resource_priority.get("lava_truck_contact",false) and w.lava_contact.den==FIRST_SLEEPER and w.lava_contact.ticks==6 and not w.has("chassis_integrity") and not s.defense_alert_active)
		var t:int=s.elapsed_ticks;var alarm:Array=[];var listen:=func(active):alarm.append(active)
		s.defense_alarm_changed.connect(listen)
		clock_until("exact remaining six stationary ticks deliver first real blow",func():return w.get("chassis_integrity",100)==75,8.)
		s.defense_alarm_changed.disconnect(listen)
		assert(s.elapsed_ticks-t==6 and alarm==[true] and s.defense_alert_active and not w.has("lava_contact") and first.state=="roaming" and Vector2(w.pos).distance_to(Vector2(first.pos))<=.85)
		assert(ids.filter(func(i):return s.workers[i].get("chassis_integrity",100)!=100)==[driver] and s.crystals==0 and w.cargo_units.is_empty())
		pick_actor(driver);g._process(0.);await process_frame
		assert(g.hud._parking_label.text=="Самосвал 75%" and g.hud._parking_label.tooltip_text.contains("Прочность корпуса: 75%"))
		key(KEY_F5);assert(Save.read_slot().state.workers[driver]==w)
		print("M17_REAL_TRUCK_CONTACT_HIT_F5 remaining ticks=",s.elapsed_ticks-t," hull=",w.chassis_integrity," alarm=",alarm," truck=",w.pos," monster=",first.pos)
		quit();return
	if "escape" in a:
		assert(s.resource_priority.get("lava_truck_contact",false) and w.chassis_integrity==75 and s.defense_alert_active)
		await visit(driver,HOME_PARK)
		assert(w.get("chassis_integrity",100)==75 and not w.has("lava_contact") and s.crystals==0)
		await park_actor(driver,75)
		assert(s.parked_vehicles[HOME_PARK].chassis_integrity==75 and not s.parked_vehicles[HOME_PARK].has("lava_contact"))
		key(KEY_F5);assert(Save.read_slot().state.parked_vehicles[HOME_PARK]==s.parked_vehicles[HOME_PARK])
		print("M17_REAL_DAMAGED_HULL_PARK_F5 chassis75 retained, no field carried by miner #",driver," safe cell=",HOME_PARK)
		quit();return
	assert(first.state=="warning")
	if "stage" in a:
		assert(w.cell==Vector2i(18,11))
		await visit(driver,STATIONARY_TRUCK)
		assert(first.state=="warning" and w.cell==STATIONARY_TRUCK and w.pos==Vector2(STATIONARY_TRUCK))
		key(KEY_F5);assert(Save.read_slot().state.workers[driver]==w and Save.read_slot().state.monsters==s.monsters)
		print("M17_TRUCK_CONTACT_COMMON_F5 driver=",driver," actual=",w.pos," warning left=",first.warning," monster=",first.pos," t=",s.elapsed_ticks)
		quit();return
	assert(w.cell in [STATIONARY_TRUCK,Vector2i(18,11)] and not s.resource_priority.has("lava_truck_contact"))
	if "safe" in a:
		await visit(driver,SAFE_TRUCK)
		assert(w.cell==SAFE_TRUCK and w.state=="idle")
	clock_until("natural sleeper gets up and actually roams",func():return first.state=="roaming",15.)
	var entered:=contact_record(w,first)
	var previous:int=-1
	var counts:=[0,0,0,0]
	var minimum:=INF
	var closest:Array=[]
	var last_near:Array=[]
	var stop:int=s.elapsed_ticks+150
	while s.elapsed_ticks<stop and first.state=="roaming":
		if s.elapsed_ticks!=previous:
			var current:=contact_record(w,first)
			var dist:float=current[3]
			if dist<minimum:minimum=dist;closest=current
			if dist<=1.00001:counts[0]+=1;last_near=current
			if dist<=.75001:counts[1]+=1
			if dist<=.50001:counts[2]+=1
			if dist<=.25001:counts[3]+=1
			previous=s.elapsed_ticks
		g._process(1./30.)
	assert(w.state=="idle" and w.vehicle=="small_truck" and w.vehicle_paid_crystals==2 and w.cargo_units.is_empty() and not w.has("chassis_integrity") and ids.all(func(i):return s.workers[i].vehicle=="small_truck"))
	if "safe" in a:assert(minimum>1.0 and counts[0]==0,str([minimum,closest,entered,first]))
	else:assert(minimum<.1 and counts[1]>5,str([minimum,counts,closest,first]))
	print("M17_OLD_LAVA_TRUCK_CONTACT_MEASURE ",a," entering=",entered," closest=",closest," last within1=",last_near," distinct sim ticks <=1/.75/.5/.25=",counts," step=",s.STEP," actual final actor=",first," truck=",w.pos," bank=",s.crystals)
	g.queue_free();await process_frame;await process_frame;quit()
