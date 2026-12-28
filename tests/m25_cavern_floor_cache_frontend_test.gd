extends "res://tests/m25_finale_freight_frontend_test.gd"
const MOUTH:=Vector2i(23,7)
const CENTRAL:=Vector2i(11,6)
const FLOOR:=[Vector2i(26,6),Vector2i(28,7),Vector2i(30,8),Vector2i(32,6)]
const VEINS:=[Vector2i(25,2),Vector2i(27,3),Vector2i(29,3),Vector2i(26,5),Vector2i(28,5),Vector2i(30,6),Vector2i(25,7),Vector2i(28,8),Vector2i(30,9),Vector2i(26,10)]
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;var a:=OS.get_cmdline_user_args()
	assert(g.current_id=="m25" and s.resource_priority.get("finale_crew_port")==true and not s.auto_collect and s.goal==50 and s.workers.filter(func(w):return w.vehicle=="small_truck").size()==5)
	if "approach" in a:
		assert(s.cells[MOUTH]=="hard_rock" and s.cells[CENTRAL]=="wall" and s.crystals==0 and s.blast_count==0)
		assert(FLOOR.all(func(c):return not s.revealed.has(c) and s._route(s.base,c,false)==null and not g.loose_resources._nodes.has(c)))
		key(KEY_F4);assert(g.pause_menu.reading_brief and not g.pause_menu._brief_text.text.contains("на открытом полу"));key(KEY_F4)
		if "guard" in a:
			for post in [Vector2i(4,6),Vector2i(6,8)]:
				await point_lake(post,KEY_F);assert(s.construction_sites.has(post))
				clock_until("protect the convoy approach",func():return s.structures.get(post,{}).get("powered",false),60.)
		await point_lake(CENTRAL,KEY_1);clock_until("sole pedestrian opens the central pass",func():return s.cells[CENTRAL] in ["floor","rubble"],90.)
		assert(s.revealed.has(MOUTH) and FLOOR.all(func(c):return not s.revealed.has(c)))
		await point_lake(MOUTH,KEY_1)
		for frame0 in 120:g._process(1./30.)
		assert(s.blast_count==0 and s.cells[MOUTH]=="hard_rock" and FLOOR.all(func(c):return not s.revealed.has(c)))
		await point_lake(MOUTH,KEY_9)
		clock_until("physical hard-wall order in progress",func():return s.workers.any(func(w):return w.state=="blasting" and w.target==MOUTH and w.progress>0.),75.)
		assert(s.cells[MOUTH]=="hard_rock" and not s.finished and s.crystals==0)
		key(KEY_F5);assert(Save.read_slot().state.cells[MOUTH]=="hard_rock")
		print("M25_FLOOR_CACHE_REAL_HARD_BARRIER_F5 old=","old" in a," t=",s.elapsed_ticks," bank=",s.crystals);quit();return
	var drivers:Array=[];for i in s.workers.size():
		if s.workers[i].vehicle=="small_truck":drivers.append(i)
	if "campaign" in a:
		assert(s.crystals==10 and counts()==[0,0,0,0] and s.elapsed_ticks>0 and not s.finished and s.cells[Vector2i(23,14)]=="wall")
		await auto(true)
		# The loose cache alone is not the goal: independently open the southern
		# mineral field and deliver the remaining stock through regular orders.
		for tile in [Vector2i(11,14),Vector2i(23,14)]:
			if s.cells[tile]=="wall":
				await point_lake(tile,KEY_1);clock_until("open southern extraction route",func():return s.cells[tile] in ["rubble","floor"],90.)
		var returns:=0
		for wave in 160:
			if s.finished or s.failed:break
			var seams:Array=s.revealed.keys().filter(func(c):return s.cells[c]=="crystal" and not s.queued.has(c) and s._route(s.base,c,true)!=null)
			if seams.is_empty() and s.cells.values().count("crystal")==0 and s.piles.is_empty() and s.workers.all(func(w):return w.state=="idle") and s.crystals<50:
				var k:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and s.can_return_vehicle(s.workers.find(w)))
				assert(k>=0,str(s.workers.map(func(w):return [w.cell,w.vehicle])))
				var bank:int=s.crystals;var mined:int=s.delivered_crystals;pick(k)
				assert(not g.hud._return_action.disabled)
				input_click(g.hud._return_action.get_global_rect().get_center());await process_frame
				assert(s.crystals==bank and s.workers[k].vehicle=="");returns+=1
				clock_until("physical recovery of paid chassis",func():return s.finished or s.crystals>=bank+2,130.)
				assert(s.delivered_crystals==mined);continue
			seams.sort_custom(func(x,y):return s.base.distance_squared_to(x)<s.base.distance_squared_to(y))
			for c in seams.slice(0,maxi(0,8-s.queued.size())):await point_lake(c,KEY_1)
			for j in 160:g._process(1./30.);frame+=1
		assert(s.finished and not s.failed and s.crystals==50 and s.active_worker_count()==6 and g.hud._finale_epilogue.visible,str([s.crystals,s.delivered_crystals,s.piles,s.cells.values().count("crystal"),s.message]))
		input_click(g.hud._report_scene.get_global_rect().get_center());await process_frame
		assert(is_instance_valid(g.hud._homecoming));print("M25_FLOOR_CACHE_TO_FULL_EPILOGUE bank=",s.crystals," mined=",s.delivered_crystals," crew=",s.active_worker_count()," returned=",returns," t=",s.elapsed_ticks);quit();return
	if "second" in a or "finish" in a:
		assert(s.blast_count==1 and s.cells[Vector2i(23,14)]=="wall" and VEINS.all(func(c):return s.cells[c]=="wall"))
		var before:int=s.delivered_crystals;var bank:int=s.crystals
		assert(drivers.all(func(i):return s.workers[i].cargo_units==["crystal"]) and ((bank==0 and counts()==[0,2,1,2]) if "second" in a else (bank==5 and counts()==[0,0,0,0])))
		clock_until("five previously loaded floor specimens reach stock",func():return s.delivered_crystals==before+5 and drivers.all(func(i):return s.workers[i].cargo_units.is_empty()),110.)
		assert(s.crystals==bank+5)
		if "finish" in a:
			assert(s.crystals==10 and counts()==[0,0,0,0] and not s.finished and s.queued.is_empty());await brief_count(0)
			print("M25_TEN_CACHE_RECEIPTS_WITHOUT_DRILLING_SEAMS stock=",s.crystals," mined=",s.delivered_crystals," walls untouched=",VEINS.size()," t=",s.elapsed_ticks)
			key(KEY_F5);assert(Save.read_slot().state.crystals==10);quit();return
		await brief_count(5)
		if "stack-seed" in a:
			assert(drivers.all(func(i):return s.workers[i].cell==s.base and s.workers[i].state=="idle"))
			key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
			print("M25_FIVE_RETURNED_TRUCKS_SHARE_BASE cell=",s.base," t=",s.elapsed_ticks);quit();return
		await pickup_batch(drivers,[FLOOR[1],FLOOR[1],FLOOR[2],FLOOR[3],FLOOR[3]])
		assert(counts()==[0,0,0,0] and s.crystals==5 and s.delivered_crystals==before+5);await brief_count(0)
		key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
		print("M25_SECOND_CACHE_CONVOY_COLD stock=5 five still aboard t=",s.elapsed_ticks);quit();return
	assert(s.cells[MOUTH]=="hard_rock" and s.blast_count==0 and s.workers.any(func(w):return w.state=="blasting" and w.target==MOUTH))
	var before:=[s.crystals,s.delivered_crystals]
	clock_until("cold Continue actually opens the hard-rock cavern",func():return s.blast_count==1 and FLOOR.all(func(c):return s.revealed.has(c)),15.)
	assert(before==[s.crystals,s.delivered_crystals] and s.cells[MOUTH]=="rubble" and not s.finished and s.cells[Vector2i(23,14)]=="wall")
	if "old" in a:
		assert(FLOOR.all(func(c):return s.cells[c]=="floor" and not s.piles.has(c)) and VEINS.all(func(c):return s.cells[c]=="crystal"))
		print("M25_OLD_NORTHERN_FLOOR_EMPTY_AFTER_BREACH ten separate wall minerals unmined t=",s.elapsed_ticks);quit();return
	assert(counts()==[2,3,2,3] and VEINS.all(func(c):return s.cells[c]=="wall") and s.crystals==0 and not s.finished)
	assert(FLOOR.all(func(c):return g.loose_resources._nodes.has(c) and g.loose_resources._amounts[c]==Vector2i(0,s.piles[c].crystal)))
	await brief_count(10)
	await pickup_batch(drivers,[FLOOR[0],FLOOR[0],FLOOR[1],FLOOR[2],FLOOR[3]])
	assert(counts()==[0,2,1,2] and s.crystals==0 and s.delivered_crystals==before[1] and not g.loose_resources._nodes.has(FLOOR[0]),str([counts(),s.crystals,s.delivered_crystals]))
	await brief_count(5)
	key(KEY_F5);assert(Save.read_slot().state.workers==s.workers)
	print("M25_FIRST_CACHE_CONVOY_COLD stock=0 five still on floor, five aboard t=",s.elapsed_ticks);quit()
func counts()->Array:
	return FLOOR.map(func(c):return g.sim.piles.get(c,{}).get("crystal",0))
func brief_count(n:int):
	var s=g.sim;var snapshot:=[s.crystals,s.elapsed_ticks,counts()]
	key(KEY_F4);var note:String=g.pause_menu._brief_text.text
	assert(g.pause_menu.reading_brief and (note.contains("на открытом полу видно %d ЭК"%n) if n>0 else not note.contains("на открытом полу")),note)
	key(KEY_F4);assert(snapshot==[s.crystals,s.elapsed_ticks,counts()])
func pickup_batch(drivers:Array,targets:Array):
	var s=g.sim
	for i in 5:
		await load_one(drivers[i],targets[i]);var w:Dictionary=s.workers[drivers[i]]
		assert(w.state=="collecting" and w.pile_cell==targets[i] and w.get("truck_pickup_order",false),str([i,w.cell,w.state,w.pile_cell,targets[i],s.message]))
		# Without a fleet selector, send the front hull clear before clicking
		# another truck standing at the very same depot delivery position.
		if i<4 and w.cell==s.workers[drivers[i+1]].cell:
			var start:Vector2i=w.cell
			clock_until("front of the stack clears the depot",func():return w.cell!=start,8.)
	clock_until("five chosen trucks each physically take one from the marked floor cache",func():return drivers.all(func(i):return s.workers[i].cargo_units==["crystal"]),120.)
	assert(drivers.all(func(i):return s.workers[i].cargo_units==["crystal"]),str([counts(),s.workers.map(func(w):return [w.cell,w.state,w.cargo_units]),s.crystals,s.message]))
