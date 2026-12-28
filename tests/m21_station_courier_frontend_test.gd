extends "res://tests/m17_generator_intake_frontend_test.gd"
const GAP:=Vector2i(2,8)
const AIR:=Vector2i(1,8)
const PLANT:=Vector2i(1,7)
const FIRST:=Vector2i(5,8)
const SECOND:=Vector2i(7,8)
func mine_and_collect(p:Vector2i,k:String)->int:
	if not g.sim.piles.has(p):
		point(p);clock_until("real mined "+k+" at "+str(p),func():return g.sim.piles.get(p,{}).get(k,0)>0,35.)
	point(p,KEY_G)
	clock_until("true physical pickup of "+k,func():return carrier(k)>=0,25.)
	return carrier(k)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(20,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame
	g.set_process(false);g._process(0.);listen()
	var s=g.sim;var legacy:bool="baseline" in a
	assert(g.current_id=="m21" and s.structures.has(AIR) and station()==PLANT and s.active_worker_count()==7)
	var dest:Vector2i=s.base if legacy else PLANT
	assert(s.resource_priority.get("field_crystal_intake",false)==not legacy)
	inspect_brief(not legacy)
	if "win" in a:
		assert(s.crystals==39 and s.roads[GAP] and not s.finished and s.structures[AIR].powered)
		assert(s.oxygen_remaining>0. and g.hud._objective.text.begins_with("На складе" if legacy else "Запас штаба"))
		var before:int=s.delivered_crystals
		clock_until("last real crystal reaches the shared reserve",func():return s.finished,70.)
		assert(not s.failed and s.crystals==40 and s.delivered_crystals==before+1 and s.active_worker_count()==7 and s.oxygen_remaining>0.)
		assert(receipts.any(func(ev):return ev==["store_crystal_seat" if legacy else "deposit_crystal",dest]))
		print("M21_INTAKE_WIN_AT_FORTY ",a," receipts=",receipts," 39→40 despite no aircraft; oxygen=",s.oxygen_remaining," t=",s.elapsed_ticks);quit();return
	if "fresh" in a:
		assert(s.crystals==6 and s.delivered_crystals==0 and s.oxygen_remaining==80. and s.auto_collect)
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		assert(not s.auto_collect and s.rubble_depth[GAP]==2 and not s.structures[AIR].powered)
		var j:=mine_and_collect(FIRST,"crystal");var w:Dictionary=s.workers[j]
		assert(w.path.back()==dest and receipts.is_empty() and s.crystals==6 and s.delivered_crystals==0 and s.oxygen_remaining<80.)
		key(KEY_F5);assert(w==Save.read_slot().state.workers[j])
		print("M21_DARK_COURIER_F5 ",a," j=",j," goal=",dest," t=",s.elapsed_ticks," oxygen=",s.oxygen_remaining);quit();return
	var j:=carrier("crystal");assert(j>=0 and s.workers[j].path.back()==dest)
	var w:Dictionary=s.workers[j];var air:float=s.oxygen_remaining;var start:int=s.elapsed_ticks;var bank:int=s.crystals
	var before_credit:int=s.delivered_crystals
	clock_until("physical receipt of first post-Continue crystal",func():return s.crystals>bank,30.)
	var cue:="store_crystal_seat" if legacy else "deposit_crystal"
	assert(w.cell==dest and receipts==[[cue,dest]] and s.delivered_crystals==before_credit+1 and s.crystals==bank+1)
	if "connected" in a:
		assert(s.roads[GAP] and s.structures[AIR].powered and s.oxygen_remaining>=air and s.oxygen_rate()>0. and bank==7)
		var ore:int=s.ore;var k:=mine_and_collect(Vector2i(5,10),"ore")
		assert(s.workers[k].path.back()==s.base);clock_until("actual ordinary ore delivery",func():return s.ore>ore,25.)
		assert(receipts.back()==["deposit_ore",s.base] and s.ore==ore+1 and s.crystals==8 and s.delivered_crystals==2)
		print("M21_POWERED_INTAKE_ORE_OK ",a," actual plant/ore locations ",dest,"/",s.base," oxygen=",s.oxygen_remaining)
		if "full" not in a:quit();return
		if not g.hud._auto_button.is_visible_in_tree():input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
		input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame;assert(s.auto_collect)
		var raids:Array=[]
		var bite:=func(cue0,p):
			if cue0=="monster_crunch" and g.sim.structures.has(p) and 6+g.sim.delivered_crystals-g.sim.crystals==raids.size()+1:raids.append([g.sim.elapsed_ticks,p,g.sim.crystals])
		s.creature_audio_event.connect(bite)
		for p in [Vector2i(10,6),Vector2i(21,3)]:
			point(p);clock_until("actual gate "+str(p),func():return s.cells[p] in ["floor","rubble"],50.)
		for wave in 140:
			if s.crystals>=39 or s.failed:break
			var opts:Array=[]
			for p in s.revealed:
				if s.cells[p]=="crystal" and p not in s.queued and s._route(s.base,p,true)!=null:opts.append(p)
			opts.sort_custom(func(x,y):return x.distance_squared_to(s.base)<y.distance_squared_to(s.base))
			for p in opts.slice(0,maxi(0,10-s.queued.size())):point(p)
			for k0 in 110:
				if s.crystals>=39 or s.failed:break
				g._process(1./30.);frame+=1
		print("M21_END_OF_HAUL ",a," stock=",s.crystals," delivered=",s.delivered_crystals," finished=",s.finished," failed=",s.failed," t=",s.elapsed_ticks," hold=",s.workers.map(func(k0):return [k0.state,k0.cargo]))
		s.creature_audio_event.disconnect(bite)
		print("M21_EXACT_RAIDS ",a," ",raids)
		assert(s.crystals==39 and not s.finished and s.delivered_crystals==33+raids.size() and s.workers.all(func(k0):return k0.vehicle==""))
		key(KEY_F5);assert(Save.read_slot().state.crystals==39)
		print("M21_INTAKE_39_F5 ",a," t=",s.elapsed_ticks," oxygen=",s.oxygen_remaining);quit();return
	assert(not s.structures[AIR].powered and not s.roads.has(GAP) and s.rubble_depth[GAP]==2 and s.oxygen_remaining<air and s.oxygen_rate()==-1.)
	print("M21_DARK_INTAKE_COLD_RECEIPT ",a," t=",s.elapsed_ticks," duration ticks=",s.elapsed_ticks-start," air=",air,"→",s.oxygen_remaining," credit ",s.delivered_crystals)
	point(GAP);clock_until("actual two-layer gap cleared",func():return s.cells[GAP]=="floor",40.)
	assert(not s.structures[AIR].powered)
	point(GAP,KEY_2);assert(s.roads[GAP] and s.structures[AIR].powered and s.oxygen_rate()>0.)
	var k:=mine_and_collect(SECOND,"crystal")
	assert(s.workers[k].path.back()==dest and s.crystals==7 and s.delivered_crystals==1)
	key(KEY_F5);assert(Save.read_slot().state.workers[k]==s.workers[k])
	print("M21_REPAIRED_INTAKE_F5 ",a," air=",s.oxygen_remaining," goal=",dest);quit()
