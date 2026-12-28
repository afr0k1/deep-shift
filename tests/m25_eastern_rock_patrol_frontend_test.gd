extends "res://tests/m25_cavern_floor_cache_frontend_test.gd"
# From an actually delivered five-truck fleet and a currently active hard-wall job.
const HOME_DENS:=[Vector2i(3,2),Vector2i(4,2),Vector2i(5,2)]
const EAST_DENS:=[Vector2i(25,4),Vector2i(27,9),Vector2i(30,2),Vector2i(31,5),Vector2i(32,10)]
const WAIT_TRUCKS:=[Vector2i(22,7),Vector2i(22,6),Vector2i(22,8),Vector2i(22,5),Vector2i(22,9)]
const WAIT_GUARDS:=[Vector2i(21,7),Vector2i(21,8),Vector2i(21,5),Vector2i(22,10)]
const GUARD_DEST:=[Vector2i(26,6),Vector2i(28,7),Vector2i(30,8),Vector2i(32,6)]
func people_153()->Array:
	return g.sim.workers.filter(func(w):return w.vehicle=="small_truck")
func drivers_153()->Array:
	var ids:Array=[]
	for i in g.sim.workers.size():
		if g.sim.workers[i].vehicle=="small_truck":ids.append(i)
	return ids
func foot_pick_153(i:int):
	key(KEY_F1);key(KEY_1);var s=g.sim
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(s.workers[i].cell,8.,yaw);g.world.render(s,0.)
		if click_worker_pixel(i):g._process(0.);return
	assert(false,str([i,s.workers[i].cell]))
func foot_order_153(i:int,p:Vector2i):
	foot_pick_153(i);var w:Dictionary=g.sim.workers[i]
	for yaw in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,yaw);g.world.render(g.sim,0.);var at:=screen_cell(p)
		if not at.is_finite() or g.world._is_crew_pointer_blocked(at):continue
		right_click(at);await process_frame
		if w.state=="direct_move" and w.target==p:return
	assert(false,str([i,p,w.state,w.target,g.sim.message]))
func foot_walk_153(i:int,p:Vector2i):
	await foot_order_153(i,p);var w:Dictionary=g.sim.workers[i]
	clock_until("actual escort moves to "+str(p),func():return w.cell==p and w.state=="idle",70.)
	assert(w.cell==p and w.state=="idle")
func recruit_153(n:int):
	var s=g.sim;var bank:=[s.crystals,s.ore,s.delivered_crystals];key(KEY_1);g._process(0.);await process_frame
	var b:Button=g.hud._main_recruit_button;assert(b.is_visible_in_tree() and not b.disabled,str(b.tooltip_text))
	input_click(b.get_global_rect().get_center());await process_frame;assert(not s.pending_reinforcement.is_empty())
	clock_until("native reinforcement arrives "+str(n),func():return s.active_worker_count()==n,8.)
	assert(s.active_worker_count()==n and bank==[s.crystals,s.ore,s.delivered_crystals])
	var i:=n-1;foot_pick_153(i);var tool:Button=g.hud._miner_buttons["freezer"][0];assert(tool.is_visible_in_tree() and not tool.disabled)
	input_click(tool.get_global_rect().get_center());await process_frame
	assert(s.workers[i].state=="fetching_tool" and not s.workers[i].tools.has("freezer"))
	clock_until("genuine new escort fetches freezer",func():return s.workers[i].tools.has("freezer") and s.workers[i].state=="idle",35.)
	assert(s.workers[i].tools.has("freezer"));var choices:Array=s.revealed.keys().filter(func(c):return s.cells[c]=="floor" and c.distance_squared_to(s.base)>=9 and not s.structures.has(c) and not s.piles.has(c) and not s.workers.any(func(w):return w.cell==c or w.target==c) and s._route(s.workers[i].cell,c,false)!=null)
	choices.sort_custom(func(x,y):return s.base.distance_squared_to(x)<s.base.distance_squared_to(y));assert(not choices.is_empty());await foot_walk_153(i,choices[0])
func alert_153(on:bool):
	if g.sim.defense_alert_active==on:return
	var b:Button=g.hud._defense_button;assert(b.is_visible_in_tree() and not b.disabled)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.);assert(g.sim.defense_alert_active==on)
func save_153():
	key(KEY_F5);var slot:=Save.read_slot();var s=g.sim
	assert(slot.mission_id=="m25" and slot.state.elapsed_ticks==s.elapsed_ticks and slot.state.workers==s.workers and slot.state.monsters==s.monsters and slot.state.piles==s.piles)
func local_153()->Array:return g.sim.monsters.filter(func(m):return m.kind=="rock" and m.den in EAST_DENS)
func reach_campaign_153():
	var s=g.sim;await auto(true)
	for tile in [Vector2i(11,14),Vector2i(23,14)]:
		if s.cells[tile]=="wall":await point_lake(tile,KEY_1);clock_until("open ordinary southern route",func():return s.cells[tile] in ["rubble","floor"],90.)
	var returns:=0
	for wave in 160:
		if s.finished or s.failed:break
		var seams:Array=s.revealed.keys().filter(func(c):return s.cells[c]=="crystal" and not s.queued.has(c) and s._route(s.base,c,true)!=null)
		if wave%20==0:print("M25_PATROL_CAMPAIGN_PROGRESS ",[wave,s.elapsed_ticks,s.crystals,s.delivered_crystals,s.cells.values().count("crystal"),s.piles.size(),s.monsters_repelled])
		if seams.is_empty() and s.cells.values().count("crystal")==0 and s.piles.is_empty() and s.workers.all(func(w):return w.state=="idle") and s.crystals<50:
			var k:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck" and s.can_return_vehicle(s.workers.find(w)))
			if k<0:
				k=s.workers.find_custom(func(w):return w.vehicle=="small_truck");assert(k>=0)
				var candidates:Array=s.revealed.keys().filter(func(c):return s.cells[c] in ["floor","rubble"] and not s.structures.has(c) and not s.construction_sites.has(c) and not s.piles.has(c) and not s.roads.has(c) and not s._is_pad_approach(c) and not s._is_dock_approach(c) and not s.workers.any(func(w):return w.cell==c) and s._route(s.workers[k].cell,c,false)!=null and s._route(c,s.base,false)!=null)
				candidates.sort_custom(func(x,y):return s.base.distance_squared_to(x)<s.base.distance_squared_to(y));assert(not candidates.is_empty());await drive(k,candidates[0]);assert(s.can_return_vehicle(k))
			if returns==0:save_153();print("M25_PATROL_REAL_EXHAUSTED_COLD_SEED ",[s.crystals,s.delivered_crystals,s.elapsed_ticks,s.workers[k].cell])
			var bank:int=s.crystals;var mined:int=s.delivered_crystals;pick(k);assert(not g.hud._return_action.disabled)
			input_click(g.hud._return_action.get_global_rect().get_center());await process_frame;assert(s.crystals==bank and s.workers[k].vehicle=="");returns+=1
			clock_until("physical return of paid hull recovers stored stock",func():return s.finished or s.crystals>=bank+2,130.);assert(s.delivered_crystals==mined);continue
		seams.sort_custom(func(x,y):return s.base.distance_squared_to(x)<s.base.distance_squared_to(y))
		for c in seams.slice(0,maxi(0,8-s.queued.size())):await point_lake(c,KEY_1)
		for j in 160:g._process(1./30.);frame+=1
	assert(s.finished and not s.failed and s.crystals>=50 and s.active_worker_count()==10 and g.hud._finale_epilogue.visible,str([s.crystals,s.delivered_crystals,s.piles,s.cells.values().count("crystal"),s.message]))
	input_click(g.hud._report_scene.get_global_rect().get_center());await process_frame;assert(is_instance_valid(g.hud._homecoming));print("M25_PATROL_FULL_EPILOGUE bank=",s.crystals," mined=",s.delivered_crystals," crew=",s.active_worker_count()," returned=",returns," t=",s.elapsed_ticks)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args();var slot:=Save.read_slot()
	g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim
	assert(g.current_id=="m25" and slot.state.workers==s.workers and slot.state.monsters==s.monsters and slot.state.elapsed_ticks==s.elapsed_ticks and s.goal==50 and not s.failed and not s.finished and s.auto_collect==("salvage" in a))
	if "old" not in a:
		assert(s.resource_priority.has("finale_cavern_patrol"))
		var ids:=drivers_153();assert(ids.size()==5 and people_153().all(func(w):return w.vehicle_paid_crystals==2 and w.driver and w.independent_driver))
		if "prepare" in a:
			assert(not s.resource_priority.finale_cavern_patrol and s.active_worker_count()==6 and s.crystals==0 and s.cells[MOUTH]=="hard_rock" and s.cells[CENTRAL]=="wall")
			for post in [Vector2i(4,6),Vector2i(6,8)]:
				await point_lake(post,KEY_F);assert(s.construction_sites.has(post))
				clock_until("real base-protecting fence kit",func():return s.structures.get(post,{}).get("powered",false),60.)
			for n in range(7,11):await recruit_153(n)
			await point_lake(CENTRAL,KEY_1);clock_until("central physical passage opens",func():return s.cells[CENTRAL] in ["floor","rubble"],90.)
			assert(s.revealed.has(MOUTH) and not s.resource_priority.finale_cavern_patrol and local_153().is_empty())
			for j in 5:await drive(ids[j],WAIT_TRUCKS[j])
			for j in 4:await foot_walk_153(j+6,WAIT_GUARDS[j])
			await alert_153(true);assert(s.workers.slice(6).all(func(w):return s._guard_on_duty(w)))
			await point_lake(MOUTH,KEY_9)
			clock_until("sole available miner really works marked hard face",func():return s.workers.any(func(w):return w.state=="blasting" and w.target==MOUTH and w.progress>0.),75.)
			assert(s.blast_count==0 and s.cells[MOUTH]=="hard_rock" and local_153().is_empty() and counts()==[2,3,2,3] and s.crystals==0)
			save_153();print("M25_PATROL_STAGED_FLEET_ESCORTS_F5 t=",s.elapsed_ticks," five trucks, four guards, no local rocks");quit();return
		if "breach" in a:
			assert(not s.resource_priority.finale_cavern_patrol and s.blast_count==0 and s.workers.any(func(w):return w.state=="blasting" and w.target==MOUTH))
			clock_until("actual blast opens the cavern containing the five local rocks",func():return s.resource_priority.finale_cavern_patrol and FLOOR.all(func(c):return s.revealed.has(c)),15.)
			assert(s.blast_count==1 and counts()==[2,3,2,3] and local_153().size()==5 and local_153().all(func(m):return m.state=="roaming" and m.pos==Vector2(m.den)) and s.crystals==0 and s.active_worker_count()==10)
			save_153();print("M25_PATROL_ACTUAL_FIVE_LOCAL_ROAMING_F5 ",[s.elapsed_ticks,local_153().map(func(m):return [m.den,m.pos,m.state]),counts()]);quit();return
		assert(s.resource_priority.finale_cavern_patrol and local_153().size()==5)
		if "unprotected" in a or "protected" in a:
			assert(counts()==[2,3,2,3] and s.crystals==0 and s.active_worker_count()==10)
			var hits:Array=[];var losses:Array=[];var pickups:Array=[]
			var on_hit:=func(i,m):if s.monsters[m].den in EAST_DENS:hits.append([s.elapsed_ticks,i,s.monsters[m].den,s.monsters[m].cell])
			var on_loss:=func(at,from_bank,_count):
				if not from_bank and at in FLOOR:
					var actors:Array=s.monsters.filter(func(m):return m.cell==at and m.has("rock_meal_remaining") and m.den in EAST_DENS).map(func(m):return m.den)
					losses.append([s.elapsed_ticks,at,actors])
			s.defense_freeze_contact.connect(on_hit);s.crystal_lost.connect(on_loss)
			await alert_153("protected" in a)
			for j in 4:await foot_order_153(j+6,GUARD_DEST[j])
			var targets:=[FLOOR[0],FLOOR[0],FLOOR[1],FLOOR[2],FLOOR[3]]
			for j in 5:await load_one(ids[j],targets[j])
			var before:int=s.delivered_crystals;var start:int=s.elapsed_ticks;var seen:Dictionary={}
			for step in 4800:
				g._process(1./30.);frame+=1
				for i in ids:
					if s.workers[i].cargo_units==["crystal"] and not seen.has(i):seen[i]=s.workers[i].cell;pickups.append([s.elapsed_ticks,i,s.workers[i].cell])
				if "load-f5" in a and seen.size()==5:
					assert(s.delivered_crystals==before and s.crystals==0 and ids.all(func(i):return s.workers[i].cargo_units==["crystal"]) and not hits.is_empty())
					assert(losses.all(func(v):return not v[2].is_empty()),str(losses))
					s.defense_freeze_contact.disconnect(on_hit);s.crystal_lost.disconnect(on_loss);save_153();print("M25_PATROL_FIVE_LOADED_BEFORE_RECEIPTS_F5 ",[s.elapsed_ticks,hits,losses,pickups,counts()]);quit();return
				if ids.all(func(i):return s.workers[i].state=="idle" and s.workers[i].cargo_units.is_empty()):break
			assert(s.delivered_crystals-before==seen.size() and s.crystals==seen.size() and not s.finished and seen.size()>0,str([seen,losses,hits,s.crystals,s.delivered_crystals,before,counts()]))
			assert(not hits.is_empty() if "protected" in a else hits.is_empty())
			assert(losses.all(func(v):return not v[2].is_empty()) and losses.size()==(5 if "protected" in a else 6) and seen.size()==(5 if "protected" in a else 4),str([losses,seen,hits]))
			s.defense_freeze_contact.disconnect(on_hit);s.crystal_lost.disconnect(on_loss);save_153();print("M25_PATROL_FREIGHT_CONTRAST protected=","protected" in a," start=",start," ticks=",s.elapsed_ticks," hits=",hits," losses=",losses," actual pickups=",pickups," receipts=",s.delivered_crystals-before," bank=",s.crystals," floor=",counts());quit();return
		if "receipts" in a:
			assert(s.crystals==0 and ids.all(func(i):return s.workers[i].cargo_units==["crystal"]))
			var bank:int=s.delivered_crystals;var receipts:Array=[];var on_unload:=func(i,units,_seconds):receipts.append([s.elapsed_ticks,i,units.duplicate()])
			s.truck_unloaded.connect(on_unload)
			clock_until("five loaded trucks genuinely unload only after cold Continue",func():return s.delivered_crystals==bank+5 and ids.all(func(i):return s.workers[i].cargo_units.is_empty()),110.)
			assert(receipts.size()==5 and receipts.all(func(v):return v[1] in ids and v[2]==["crystal"]) and s.delivered_crystals==bank+5 and s.crystals==5 and not s.finished and ids.all(func(i):return s.workers[i].cargo_units.is_empty()))
			s.truck_unloaded.disconnect(on_unload);save_153();print("M25_PATROL_FIVE_ACTUAL_COLD_RECEIPTS ",receipts," bank=",s.crystals);quit();return
		if "salvage" in a:assert(s.crystals==47 and s.delivered_crystals==58 and s.cells.values().count("crystal")==0 and s.piles.is_empty())
		assert(("campaign" in a or "salvage" in a) and s.crystals>0 and s.active_worker_count()==10);await reach_campaign_153();quit();return
	assert(not s.resource_priority.has("finale_cavern_patrol"))
	assert(s.cells[MOUTH]=="hard_rock" and s.blast_count==0 and s.workers.any(func(w):return w.state=="blasting" and w.target==MOUTH) and s.workers.filter(func(w):return w.vehicle=="small_truck").size()==5)
	assert(FLOOR.all(func(c):return not s.revealed.has(c)) and s.monsters.size()==3 and s.monsters.all(func(m):return m.kind=="rock" and m.den in HOME_DENS))
	clock_until("archived authentic charge opens eastern floor reserve",func():return s.blast_count==1 and FLOOR.all(func(c):return s.revealed.has(c)),15.)
	assert(counts()==[2,3,2,3] and s.crystals==0 and s.monsters.size()==3 and s.monsters.all(func(m):return m.den in HOME_DENS and m.pos.x<23.0))
	key(KEY_F5);assert(Save.read_slot().state.monsters==s.monsters and Save.read_slot().state.piles==s.piles)
	print("M25_OLD_REVEALED_EAST_HAS_TEN_EC_NO_LOCAL_MONSTERS ",[s.elapsed_ticks,s.monsters.map(func(m):return [m.den,m.pos,m.state]),counts()]);quit()
