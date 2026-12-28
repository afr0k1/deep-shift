extends "res://tests/m18_light_freight_frontend_test.gd"
const DETOUR:=Vector2i(21,16)
const LOOP:=Vector2i(21,12)
const ORE_SITE:=Vector2i(23,8)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim;var a:=OS.get_cmdline_user_args()
	assert(g.current_id=="m18" and s.structures[ORE_AIR].powered and s.resource_priority.get("oresome_light_fleet")==true and not s.auto_collect)
	var old:bool="old" in a
	assert(s.resource_priority.has("oresome_freight_loop")!=old)
	key(KEY_F4);assert(g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("вокруг монолита")!=old);key(KEY_F4)
	var d:=ix("small_digger");var t:=ix("small_truck");assert(d>=0 and t>=0)
	var w:Dictionary=s.workers[t]
	if "prepare" in a:
		assert(s.cells[LOOP]=="wall" and s.cells[DETOUR]=="wall" and s.cells[Vector2i(10,7)] in ["rubble","floor"])
		clock_until("both previous loads are completely delivered",func():return s.workers.filter(func(u):return u.vehicle=="small_truck").all(func(u):return u.state=="idle" and u.cargo_units.is_empty()),85.)
		await drive(d,Vector2i(20,16));face(d,Vector2i.RIGHT);key(KEY_UP)
		clock_until("paid Digger opens longer southern side of solid formation",func():return s.cells[DETOUR] in ["rubble","floor"],50.)
		await drive(d,Vector2i(22,8));face(d,Vector2i.RIGHT);key(KEY_UP)
		clock_until("virgin crystal broken in the east bank",func():return s.piles.get(ORE_SITE,{}).get("crystal",0)==1,45.)
		await drive(d,Vector2i(22,12));assert(s.revealed.has(LOOP) and s.cells[LOOP]=="wall")
		await load_one(t,ORE_SITE)
		clock_until("paid truck's cargo returning on existing long route",func():return w.state=="hauling" and w.cargo_units==["crystal"] and w.path.has(DETOUR) and w.pos.distance_to(Vector2(w.cell))>.12,75.)
		assert(w.cell.distance_to(ORE_SITE)<2. and not w.path.has(LOOP) and s.workers[d].cell==Vector2i(22,12));key(KEY_F5)
		var data:=Save.read_slot();assert(data.state.workers[t]==w)
		print("M18_LOOP_IN_FLIGHT_F5 cell=",w.cell," pos=",w.pos," route=",w.path.size()," bank=",s.crystals," count=",s.delivered_crystals," t=",s.elapsed_ticks);quit();return
	var resumed:bool="receipt" in a
	assert(w.state=="hauling" and w.cargo_units==["crystal"] and w.path.has(LOOP if resumed else DETOUR) and s.workers[d].cell==Vector2i(22,12))
	if "partial" in a:
		face(d,Vector2i.LEFT);key(KEY_UP)
		clock_until("incomplete second cut",func():return s.workers[d].state=="digging" and s.workers[d].progress>.24,5.)
		assert(s.cells[LOOP]=="wall" and not w.path.has(LOOP) and w.path.has(DETOUR))
		key(KEY_SPACE);var paused_state:=[w.duplicate(true),s.workers[d].duplicate(true),s.elapsed_ticks]
		for j in 35:g._process(1./30.)
		assert(paused_state==[w,s.workers[d],s.elapsed_ticks]);key(KEY_SPACE);key(KEY_F5)
		var data:=Save.read_slot();assert(data.state.workers[t]==w and data.state.workers[d]==s.workers[d])
		for fault in ["fleet","type","mission"]:
			var bad:Dictionary=data.duplicate(true)
			match fault:
				"fleet":bad.state.resource_priority.erase("oresome_light_fleet")
				"type":bad.state.resource_priority.oresome_freight_loop=1
				"mission":bad.mission_id="m22"
			assert(Save._prepare(bad).is_empty(),fault)
		print("M18_LOOP_PARTIAL_F5 progress=",s.workers[d].progress," old_leg=",w.path.front()," t=",s.elapsed_ticks);quit();return
	var begin:int=s.elapsed_ticks;var count:int=s.delivered_crystals;var stock:int=s.crystals
	var seen:Dictionary={};var previous:Vector2=w.pos;var bites:Array=[];var receipts:Array=[]
	s.creature_audio_event.connect(func(c,p):if c=="monster_crunch":bites.append([g.sim.elapsed_ticks,p]))
	s.truck_unloaded.connect(func(i,units,_when):if i==t:receipts.append(units.duplicate()))
	if "cut" in a or "replan" in a:
		if "replan" not in a:face(d,Vector2i.LEFT);key(KEY_UP)
		else:assert(s.workers[d].state=="digging" and s.workers[d].progress>.24)
		while s.elapsed_ticks-begin<100 and s.cells[LOOP]=="wall":
			var on_edge:bool=not w.pos.is_equal_approx(Vector2(w.cell));var next:Vector2i=w.path.front()
			previous=w.pos;g._process(1./30.);frame+=1
			assert(w.pos.distance_to(previous)<.30 and w.cargo_units==["crystal"])
			if s.cells[LOOP]!="wall" and on_edge and w.cell!=next:assert(w.path.front()==next)
		assert(s.cells[LOOP] in ["rubble","floor"] and w.path.has(LOOP)!=old and w.path.has(DETOUR)==old and receipts.is_empty() and s.delivered_crystals==count)
		print("M18_ROUTE_AT_ACTUAL_CUT t=",s.elapsed_ticks," cell=",w.cell," pos=",w.pos," steps=",w.path.size()," bank=",s.crystals)
		previous=w.pos
		if "replan" in a:
			key(KEY_F5);assert(Save.read_slot().state.workers[t]==w)
			print("M18_SHORTER_ROUTE_IN_FLIGHT_F5 ",w.cell," -> ",w.path.front()," t=",s.elapsed_ticks);quit();return
	while s.elapsed_ticks-begin<1700 and s.delivered_crystals==count:
		g._process(1./30.);frame+=1
		assert(w.pos.distance_to(previous)<.30);previous=w.pos;seen[w.cell]=true
	assert(s.delivered_crystals==count+1 and s.crystals==stock+1-bites.size() and w.cargo_units.is_empty() and receipts==[["crystal"]],str([s.delivered_crystals,count,s.crystals,stock,bites,w.cell,w.state,w.cargo_units,receipts]))
	assert(seen.has(LOOP)==(("cut" in a or resumed) and not old) and seen.has(DETOUR)==(("cut" not in a and not resumed) or old))
	print("M18_LOOP_RECEIPT cut=",("cut" in a)," actual_short=",seen.has(LOOP)," actual_long=",seen.has(DETOUR)," elapsed=",s.elapsed_ticks-begin," tick=",s.elapsed_ticks," bank=",s.crystals)
	if "win" in a:
		await auto(true)
		for wave in 100:
			if s.finished or s.failed:break
			var choices:Array=[]
			for c in s.revealed:
				if s.cells[c]=="crystal" and not s.queued.has(c) and s._route(s.base,c,true)!=null:choices.append(c)
			choices.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
			for c in choices.slice(0,maxi(0,10-s.queued.size())):await point_lake(c,KEY_1)
			for j in 155:g._process(1./30.);frame+=1
		assert(s.finished and not s.failed and s.crystals>=35 and s.workers.filter(func(u):return u.vehicle=="small_truck").size()==2 and ix("small_digger")==d)
		print("M18_SHORTENED_FREIGHT_WIN stock=",s.crystals," count=",s.delivered_crystals," air=",s.oxygen_remaining," t=",s.elapsed_ticks)
	quit()
