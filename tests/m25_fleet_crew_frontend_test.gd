extends "res://tests/m25_finale_freight_frontend_test.gd"
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;assert(g.current_id=="m25" and s.resource_priority.get("finale_truck_fleet")==true and s.structures[School].powered and s.workers.filter(func(w):return w.vehicle=="small_truck").size()==5)
	if "old" in a:
		assert(s.active_worker_count()==6 and not s.reinforcements_enabled and s.pending_reinforcement.is_empty() and not g.hud._main_recruit_button.is_visible_in_tree() and s.oxygen_remaining<0.)
		await point_lake(s.base,KEY_1);assert(not g.hud._reinforcement_button.is_visible_in_tree())
		key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Дальние залежи") and not g.pause_menu._brief_text.text.contains("Отряд сопровождения"));key(KEY_F4)
		print("M25_OLD_CONVOY_ONE_FOOT_MINER_NO_REINFORCEMENT");quit();return
	assert(s.reinforcements_enabled and s.resource_priority.get("finale_crew_port")==true and s.oxygen_remaining<0. and not s.oxygen_economy)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("Отряд сопровождения"));key(KEY_F4)
	var arrivals:Array=[];s.reinforcement_arrived.connect(func(port,at,i):arrivals.append([port,at,i]))
	var b:Button=g.hud._main_recruit_button
	if "stage" in a:
		assert(s.active_worker_count()==6 and s.reinforcement_capacity()==10 and not s.auto_collect)
		for n in range(7,11):
			var stock:=[s.crystals,s.ore,s.delivered_crystals];await hire_crew()
			clock_until("escort arrival "+str(n),func():return s.active_worker_count()==n,5.)
			assert(arrivals.size()==n-6 and arrivals.back()[2]==n-1 and s.workers[n-1].cell==arrivals.back()[1] and arrivals.back()[0].distance_squared_to(arrivals.back()[1])==1 and stock==[s.crystals,s.ore,s.delivered_crystals],str([n,arrivals,stock,s.crystals,s.ore,s.delivered_crystals]))
			await rally(n-1)
		assert(b.disabled and b.tooltip_text.contains("предел") and s.active_worker_count()==10)
		input_click(b.get_global_rect().get_center());assert(s.pending_reinforcement.is_empty())
		for attempt in 4:
			if s.crystals>0:break
			var piles:Array=s.piles.keys().filter(func(k):return s.piles[k].crystal>0 and s._route(s.base,k,false)!=null)
			if piles.is_empty():
				var ore:Array=s.revealed.keys().filter(func(k):return s.cells[k]=="crystal" and s._route(s.base,k,true)!=null)
				ore.sort_custom(func(x,y):return s.base.distance_squared_to(x)<s.base.distance_squared_to(y));assert(not ore.is_empty())
				var k:Vector2i=ore[0];await point_lake(k,KEY_1);clock_until("new crystal to finance second school",func():return s.piles.get(k,{}).get("crystal",0)>0,50.);piles=[k]
			var i:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and w.state=="idle")
			assert(i>=0);await load_one(i,piles[0]);clock_until("earned second station payment",func():return s.crystals>0,100.)
		await point_lake(SECOND_SCHOOL,KEY_5);assert(s.structures.get(SECOND_SCHOOL,{}).get("powered",false) and s.reinforcement_capacity()==20,str([s.message,s.ore,s.crystals]))
		await hire_crew();await power_school(false)
		var pending:Dictionary=s.pending_reinforcement.duplicate(true);var stock:=[s.crystals,s.ore,s.delivered_crystals]
		for step in 90:g._process(1./30.)
		assert(not pending.is_empty() and pending==s.pending_reinforcement and s.active_worker_count()==10 and s.reinforcement_capacity()==10 and stock==[s.crystals,s.ore,s.delivered_crystals])
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.pending_reinforcement==pending and slot.state.workers==s.workers)
		for fault in ["missing","port","shape","crew"]:
			var edit:Dictionary=slot.duplicate(true)
			match fault:
				"missing":edit.state.resource_priority.erase("finale_crew_port")
				"port":edit.state.pending_reinforcement.cell=School
				"shape":edit.state.resource_priority.finale_crew_port=1
				"crew":edit.state.reinforcements_enabled=false
			assert(Save._prepare(edit).is_empty())
		print("M25_FIVE_DRIVERS_FIVE_FOOT_PENDING_ELEVENTH ",arrivals," stock=",stock," tick=",s.elapsed_ticks);quit();return
	var drivers:Array=[];for i in s.workers.size():
		if s.workers[i].vehicle=="small_truck":drivers.append(i)
	assert(drivers.size()==5)
	var guards:=[6,7,8,9,10]
	if "escort" in a:
		assert(s.active_worker_count()==10 and not s.pending_reinforcement.is_empty() and not s.structures[SECOND_SCHOOL].powered)
		await power_school(true);clock_until("exactly one new arrival after cold resupply",func():return s.active_worker_count()==11,7.)
		assert(arrivals.size()==1 and arrivals[0][2]==10 and s.workers[10].cell==arrivals[0][1] and s.pending_reinforcement.is_empty())
		for j in 5:
			var i:int=guards[j];foot(i)
			var b0:Button=g.hud._miner_buttons["pusher"][0]
			assert(b0.is_visible_in_tree() and not b0.disabled,str([i,b0.visible,b0.disabled,s.workers[i]]))
			input_click(b0.get_global_rect().get_center());await process_frame
			assert(s.workers[i].state=="fetching_tool" and not s.workers[i].tools.has("pusher"))
			clock_until("recalled crew physically collect their escort tools",func():return s.workers[i].tools.has("pusher"),60.)
			await walk_to(i,POSTS[j])
		assert(s.active_worker_count()==11 and not s.defense_alert_active and s.crystals==0 and s.rescued==0 and s.oxygen_remaining<0.)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M25_COLD_ELEVENTH_AND_FIVE_EQUIPPED_ESCORTS ",arrivals," guards=",guards," drivers=",drivers," t=",s.elapsed_ticks);quit();return
	var expected:Array=ROUTE_POSTS if "receipts" in a or "finish" in a else POSTS
	assert(s.active_worker_count()==11 and guards.all(func(i):return s.workers[i].tools.has("pusher") and s.workers[i].cell==expected[i-6]))
	if "haul" in a or "wait-at-base" in a:
		var strikes:Array=[];s.defense_pusher_contact.connect(func(i,m,dist):strikes.append([i,m,dist]))
		var siren:Button=g.hud._defense_button;assert(siren.is_visible_in_tree())
		input_click(siren.get_global_rect().get_center());g._process(0.);await process_frame
		assert(s.defense_alert_active and guards.all(func(i):return s._guard_on_duty(s.workers[i])))
		if "wait-at-base" in a:
			await load_eastern_convoy(drivers,Callable(),true);assert(not strikes.is_empty())
			if "radio" in a:
				var lost:Dictionary=g._threat_notices["crystal_loss"]
				assert(lost.count==3 and lost.places.map(func(v):return v.site)==[Vector2i(25,14),Vector2i(16,4),Vector2i(13,4)] and lost.places.all(func(v):return v.detail.contains("с пола") and v.detail.contains("не изменился: 0")) and s.crystals==4,str(lost))
				var t:int=s.elapsed_ticks;var known:Dictionary=s.revealed.duplicate();var people:Array=s.workers.duplicate(true)
				input_click(g.hud._rescue_notice_badge.get_global_rect().get_center());await process_frame
				for z in 12:
					if g._rescue_notice_kind=="crystal_loss":break
					input_click(g.hud._rescue_notice_next.get_global_rect().get_center());await process_frame
				assert(g._rescue_notice_kind=="crystal_loss")
				for place in lost.places:
					input_click(g.hud._rescue_notice_focus.get_global_rect().get_center());await process_frame
					assert((g.world.center+g.world.pan).distance_to(Vector3(place.site.x,.45,place.site.y))<.01 and g.hud._rescue_notice_detail.text==place.detail)
				assert(t==s.elapsed_ticks and s.workers==people and known==s.revealed)
				print("M25_THREE_ROCK_LOSS_LOCATIONS_NAVIGATE_REPORT_STOCK_AT_LOSS ",[lost.places,s.crystals,s.delivered_crystals])
			quit();return
		await load_eastern_convoy(drivers,stage_escort)
		assert(not strikes.is_empty() and strikes.all(func(hit):return hit[0] in guards and is_equal_approx(hit[2],.5)) and guards.all(func(i):return s.workers[i].cell==ROUTE_POSTS[i-6] and s._guard_on_duty(s.workers[i]) and s.workers[i].state=="idle"))
		print("M25_FIVE_GUARDS_FIVE_LOADED_TRUCKS_ONE_DRILLER ",strikes," ticks=",s.elapsed_ticks);quit();return
	if "finish" in a:
		assert(s.crystals==5 and s.ore==2 and s.defense_alert_active and s.active_worker_count()==11)
		await finish_escorted(drivers,guards);quit();return
	assert("receipts" in a and s.crystals==0 and drivers.all(func(i):return s.workers[i].cargo_units==["crystal"]) and guards.all(func(i):return s._guard_on_duty(s.workers[i])))
	var before:int=s.delivered_crystals;clock_until("escorted convoy actually deposits all five loads",func():return s.delivered_crystals==before+5 and drivers.all(func(i):return s.workers[i].cargo_units.is_empty()),110.)
	assert(s.crystals==5 and not s.finished and guards.all(func(i):return s.workers[i].cell==ROUTE_POSTS[i-6]));key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
	print("M25_ARMED_ESCORT_COLD_FIVE_RECEIPTS stock=",s.crystals," mined=",s.delivered_crystals," crew=",s.active_worker_count()," t=",s.elapsed_ticks);quit()
const POSTS:=[Vector2i(4,5),Vector2i(4,6),Vector2i(4,7),Vector2i(5,7),Vector2i(6,8)]
const ROUTE_POSTS:=[Vector2i(4,5),Vector2i(4,6),Vector2i(4,7),Vector2i(21,13),Vector2i(23,14)]
func stage_escort(drivers:Array):
	await walk_to(9,ROUTE_POSTS[3]);await walk_to(10,ROUTE_POSTS[4])
	for j in 5:await drive(drivers[j],[Vector2i(20,14),Vector2i(20,13),Vector2i(19,14),Vector2i(19,13),Vector2i(18,14)][j])
	assert(g.sim.workers[9].cell==ROUTE_POSTS[3] and g.sim.workers[10].cell==ROUTE_POSTS[4])
const SECOND_SCHOOL:=Vector2i(2,9)
func hire_crew():
	key(KEY_1);g._process(0.);await process_frame
	var b:Button=g.hud._main_recruit_button;assert(b.is_visible_in_tree() and not b.disabled,str([b.visible,b.disabled,b.tooltip_text,g._known_reinforcement_ports()]))
	input_click(b.get_global_rect().get_center());g._process(0.);await process_frame
	assert(not g.sim.pending_reinforcement.is_empty() and b.disabled)
	input_click(b.get_global_rect().get_center());assert(g.sim.pending_reinforcement.size()==2)
func foot(i:int):
	key(KEY_F1);key(KEY_1)
	var ok:=false;var s=g.sim
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8]:
		g.world.focus_cell(s.workers[i].cell,7.,yaw);g.world.render(s,0.)
		if click_worker_pixel(i):ok=true;break
	assert(ok,str([i,s.workers[i].cell,s.workers[i].state]));g._process(0.)
func rally(i:int):
	var s=g.sim;var w:Dictionary=s.workers[i]
	var tiles:Array=s.revealed.keys().filter(func(k):return s.cells[k]=="floor" and k.distance_squared_to(s.base)>=9 and not s.structures.has(k) and not s.piles.has(k) and not s.workers.any(func(u):return u.cell==k or u.target==k) and s._route(w.cell,k,false)!=null)
	tiles.sort_custom(func(x,y):return s.base.distance_squared_to(x)<s.base.distance_squared_to(y))
	assert(not tiles.is_empty());await walk_to(i,tiles[0])
func walk_to(i:int,p:Vector2i):
	foot(i);var ok:=false;var w:Dictionary=g.sim.workers[i]
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(p)
		if at.is_finite() and not g.world._is_crew_pointer_blocked(at):right_click(at);ok=true;break
	assert(ok);await process_frame;assert(w.state=="direct_move",str([i,p,w.state,g.sim.message]))
	clock_until("escort physically frees portal for the next arrival",func():return w.state=="idle" and w.cell==p,65.)
func power_school(on:bool):
	await point_lake(SECOND_SCHOOL,KEY_1)
	var b:Button=g.hud._power_action;assert(b.is_visible_in_tree() and not b.disabled and g.sim.structures[SECOND_SCHOOL].powered!=on)
	input_click(b.get_global_rect().get_center());g._process(0.);await process_frame;assert(g.sim.structures[SECOND_SCHOOL].powered==on)
func finish_escorted(drivers:Array,guards:Array):
	var s=g.sim
	await walk_to(7,Vector2i(5,6));await point_lake(Vector2i(4,6),KEY_F)
	clock_until("sole unarmed miner physically installs north crossing",func():return s.structures.get(Vector2i(4,6),{}).get("powered",false),85.)
	await auto(true)
	for attempt in 6:
		if s.ore>=2:break
		var seams:Array=s.revealed.keys().filter(func(p):return s.cells[p]=="ore" and s._route(s.base,p,true)!=null)
		seams.sort_custom(func(x,y):return s.base.distance_squared_to(x)<s.base.distance_squared_to(y));assert(not seams.is_empty())
		var p:Vector2i=seams[0];var bank:int=s.ore;await point_lake(p,KEY_1)
		clock_until("fleet supplies real ore for the second defensive post",func():return s.ore>bank,85.)
	await point_lake(Vector2i(6,8),KEY_F)
	clock_until("second physically supplied fence powers up",func():return s.structures.get(Vector2i(6,8),{}).get("powered",false),85.)
	var returned:=0
	for wave in 160:
		if s.finished or s.failed:break
		var seams:Array=s.revealed.keys().filter(func(p):return s.cells[p]=="crystal" and not s.queued.has(p) and s._route(s.base,p,true)!=null)
		if seams.is_empty() and s.cells.values().count("crystal")==0 and s.piles.is_empty() and s.workers.all(func(w):return w.state=="idle") and s.crystals<50:
			var farm:int=-1
			for i in drivers:
				if s.workers[i].vehicle=="small_truck" and s.can_return_vehicle(i):farm=i;break
			if farm<0:
				farm=s.workers.find_custom(func(w):return w.vehicle=="small_truck");assert(farm>=0)
				await drive(farm,Vector2i(7,9) if s.workers.all(func(w):return w.cell!=Vector2i(7,9)) else Vector2i(7,8))
			var mined:int=s.delivered_crystals;var bank:int=s.crystals
			pick(farm);var button:Button=g.hud._return_action;assert(button.is_visible_in_tree() and not button.disabled)
			input_click(button.get_global_rect().get_center());await process_frame
			assert(s.crystals==bank and s.workers[farm].vehicle=="");returned+=1
			clock_until("one paid chassis is recovered by physical haulage",func():return s.finished or s.crystals>=bank+2,130.)
			assert(s.delivered_crystals==mined);continue
		seams.sort_custom(func(x,y):return s.base.distance_squared_to(x)<s.base.distance_squared_to(y))
		for p in seams.slice(0,maxi(0,8-s.queued.size())):await point_lake(p,KEY_1)
		for j in 160:g._process(1./30.);frame+=1
	assert(s.finished and not s.failed and s.crystals>=50 and s.active_worker_count()==11 and guards.all(func(i):return s._guard_on_duty(s.workers[i])) and g.hud._finale_epilogue.is_visible_in_tree(),str([s.crystals,s.delivered_crystals,s.monsters_repelled,s.piles,s.message]))
	input_click(g.hud._report_scene.get_global_rect().get_center());await process_frame
	assert(is_instance_valid(g.hud._homecoming));print("M25_FIVE_ESCORTS_HOME_WITH_CONVOY stock=",s.crystals," mined=",s.delivered_crystals," crew=",s.active_worker_count()," returned hulls=",returned," contacts=",s.monsters_repelled," t=",s.elapsed_ticks)
