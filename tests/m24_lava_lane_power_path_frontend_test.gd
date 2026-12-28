extends "res://tests/m24_hold_hazard_seam_frontend_test.gd"
# Actual paid power route from HQ through the two northern gates to the
# at-risk exterior face. Uses a genuine safe three-crystal collection F5.
const G1:=Vector2i(13,5)
const G2:=Vector2i(22,5)
func allowed_path_cell(p:Vector2i)->bool:
	var s=g.sim
	return s.cells.get(p)=="floor" and s.revealed.has(p) and not s.structures.has(p) and not s.construction_sites.has(p) and not s.piles.has(p) and not s.parked_vehicles.has(p) and not s.recharge_cells.has(p) and not s.workers.any(func(w):return w.state!="evacuated" and w.cell==p)
func plan_road()->Array:
	var s=g.sim
	var q:Array=s._connected.keys()
	var prior:Dictionary={}
	for p in q:prior[p]=Vector2i(-1,-1)
	var j:=0
	while j<q.size():
		var p:Vector2i=q[j];j+=1
		if p==FACE:
			var route:Array=[]
			while prior[p]!=Vector2i(-1,-1):
				route.push_front(p);p=prior[p]
			return route
		for d:Vector2i in [Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]:
			var n:=p+d
			if prior.has(n) or not allowed_path_cell(n):continue
			prior[n]=p;q.append(n)
	return []
func relocate(i:int,p:Vector2i):
	await hold_click(i);await click_right(p)
	assert(g.sim.workers[i].state=="direct_move" and g.sim.workers[i].target==p)
	clock_until("real path to clear road/prepare face "+str(p),func():return g.sim.workers[i].state=="idle" and g.sim.workers[i].cell==p,65.)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame;g.set_process(false)
	var a:=OS.get_cmdline_user_args()
	var initial:=Save.read_slot();input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;listen()
	assert(g.current_id=="m24" and s.workers==initial.state.workers and s.elapsed_ticks==initial.state.elapsed_ticks and s.piles==initial.state.piles and s.roads==initial.state.roads and s.oxygen_remaining==initial.state.oxygen_remaining)
	if "midcold" in a:
		assert(s.staged_seam_remaining(CAP)==0 and s.cells[INNER]=="lava" and s.cells[CAP]=="lava" and s.cells[FACE]=="floor" and s.roads[FACE] and s._erosion_bonus_cells.has(FACE) and is_equal_approx(s.erosion_cracks[FACE],.75) and is_equal_approx(s._erosion_age[FACE],6.) and s.piles[FACE].crystal==1)
		var tick:int=s.elapsed_ticks;var bank:Array=[s.ore,s.crystals,s.delivered_crystals]
		clock_until("cold actual last two seconds of paid road protection",func():return s.cells[FACE]=="lava",10.)
		assert(burns==[[tick+60,FACE]] and not s.roads.has(FACE) and not s.piles.has(FACE) and not s.erosion_cracks.has(FACE) and [s.ore,s.crystals,s.delivered_crystals]==bank and not s.failed)
		print("M24_HAZARD_SEAM_POWER_PATH_COLD_2S_OK tick=",tick,"→",s.elapsed_ticks," actual delayed burn only once, no receipt");quit();return
	sealed(1);assert(s.delivered_crystals==3 and s.crystals==6 and s.structures[AIR].powered and not s.auto_collect and loose()==0)
	if "road" in a:
		assert(not s.roads.has(FACE))
		var prev_ore:int=s.ore
		# No ores are fabricated: paid roads will use ordinary hauled loose
		# material from these four authored untouched stockpiles.
		var sources:Array=[Vector2i(1,9),Vector2i(2,10),Vector2i(16,5),Vector2i(24,5)]
		for p in sources:
			if s.piles.get(p,{}).get("ore",0)>0:await use_mode(p,KEY_G)
		clock_until("real ore receipts provide road construction stock",func():return s.ore>=prev_ore+30 and s.workers.all(func(w):return w.state=="idle"),150.)
		assert(s.ore>prev_ore and s.crystals==6 and s.delivered_crystals==3)
		for p in [G1,G2,FACE]:
			if s.cells[p]=="rubble":
				await use_mode(p,KEY_1)
				clock_until("actual rubble clearing for connected road "+str(p),func():return s.cells[p]=="floor",40.)
			var occupied:Array=[]
			for i in s.workers.size():
				if s.workers[i].cell==p:occupied.append(i)
			for i:int in occupied:
				assert(s.workers[i].state=="idle")
				var side:=Vector2i(-1,-1)
				for d:Vector2i in [Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP]:
					var at:Vector2i=p+d
					if allowed_path_cell(at) and at not in [G1,G2,FACE]:side=at;break
				assert(side!=Vector2i(-1,-1));await relocate(i,side)
		var route:Array=plan_road()
		assert(route.size()>25 and route.has(G1) and route.has(G2) and route.back()==FACE and s.ore>=route.size(),str(route))
		var starting:int=s.ore;var built:Array=[]
		for p:Vector2i in route:
			var terms:Dictionary=s._construction_terms(p,"road")
			assert(not terms.has("error") and int(terms.ore)==1 and int(terms.crystals)==0,"legal connected purchase "+str(p)+" "+str(terms))
			var ore:int=s.ore
			await use_mode(p,KEY_2)
			assert(s.roads.get(p,false) and s._connected.has(p) and s.ore==ore-1 and s.crystals==6 and s.delivered_crystals==3)
			built.append(p)
		assert(s.ore==starting-route.size() and s.roads.get(FACE,false) and s._connected.has(FACE))
		sealed(1);assert(not s.erosion_cracks.has(FACE))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m24" and slot.state.roads[FACE] and slot.state.ore==s.ore and slot.state.staged_seams[CAP]==1 and not slot.state.revealed.has(INNER))
		print("M24_HAZARD_SEAM_POWER_PATH_F5_OK paid ",route.size()," real roads ",starting,"→",s.ore," earned ore from ",prev_ore," actual bank after collection ",starting," route=",built," tick=",s.elapsed_ticks);quit();return
	assert("burn" in a and s.roads.get(FACE,false) and s._connected.has(FACE))
	var ore:int=s.ore;var bank:int=s.crystals;var delivered:int=s.delivered_crystals
	var actor:=-1;var shortest:=9999
	for i in s.workers.size():
		var w:Dictionary=s.workers[i];var r=s._route(w.cell,FACE,false,false,false,true,false,w)
		if w.state=="idle" and w.vehicle=="" and w.stun<=0. and r!=null and r.size()<shortest:
			actor=i;shortest=r.size()
	assert(actor>=0);await relocate(actor,FACE)
	await use_mode(CAP,KEY_1)
	clock_until("last section physically removed on actual powered road",func():return s.staged_seam_remaining(CAP)==0,40.)
	assert(chunks.size()==1 and chunks[0][1]==FACE and chunks[0][2]==0 and s.revealed.has(INNER) and s.revealed.has(LIQUID) and s.piles[FACE].crystal==1 and s.roads.get(FACE,false) and s.ore==ore and s.crystals==bank and s.delivered_crystals==delivered)
	var breach:int=s.elapsed_ticks;assert(s.cells[INNER]=="floor" and s.cells[CAP]=="rubble" and s.cells[FACE]=="floor")
	# Pull the same actual miner to safety; the real last crystal remains
	# uncollected on the paved lane so loss is physically observable.
	assert(s.workers[actor].state=="idle" and s.cells[Vector2i(25,16)]=="floor")
	await relocate(actor,Vector2i(25,16))
	clock_until("inner ordinary 5-second front",func():return s.cells[INNER]=="lava",20.)
	var inner_tick:int=burns.filter(func(k):return k[1]==INNER)[0][0]
	assert(inner_tick-breach==150 and s.cells[CAP]!="lava" and s.cells[FACE]=="floor" and s.roads.get(FACE,false))
	clock_until("cap ordinary 5-second front",func():return s.cells[CAP]=="lava",20.)
	var cap_tick:int=burns.filter(func(k):return k[1]==CAP)[0][0]
	assert(cap_tick-inner_tick==150 and s.cells[FACE]=="floor" and s.roads.get(FACE,false) and s.piles[FACE].crystal==1)
	clock_until("outer paid road crack reaches six seconds of exposure",func():return s.elapsed_ticks-cap_tick>=180,20.)
	assert(s.cells[FACE]=="floor" and s.roads.get(FACE,false) and s._erosion_bonus_cells.has(FACE) and is_equal_approx(s.erosion_cracks[FACE],.75) and s.piles[FACE].crystal==1)
	var at:int=s.elapsed_ticks
	key(KEY_SPACE);steps(90);assert(s.elapsed_ticks==at and is_equal_approx(s.erosion_cracks[FACE],.75));key(KEY_SPACE)
	key(KEY_F5);var mid:=Save.read_slot();assert(mid.state.roads[FACE] and mid.state._erosion_bonus_cells.has(FACE) and is_equal_approx(mid.state.erosion_cracks[FACE],.75))
	clock_until("road buys exactly three seconds before real final flood",func():return s.cells[FACE]=="lava",15.)
	var face_tick:int=burns.filter(func(k):return k[1]==FACE)[0][0]
	assert(face_tick-cap_tick==240 and not s.roads.has(FACE) and not s.piles.has(FACE) and not s._erosion_age.has(FACE) and not s._erosion_bonus_cells.has(FACE))
	assert(s.crystals==bank and s.ore==ore and s.delivered_crystals==delivered and s.workers[actor].cell==Vector2i(25,16) and not s.failed and s.oxygen_remaining>0.)
	print("M24_HAZARD_SEAM_POWER_PATH_8S_OK breach=",breach," inner=",inner_tick," cap=",cap_tick," outer=",face_tick," 150+150+240 fixed ticks, real paid road grants 8 instead of 5 sec, no phantom crystal/ore; air=",s.oxygen_remaining)
	quit()
