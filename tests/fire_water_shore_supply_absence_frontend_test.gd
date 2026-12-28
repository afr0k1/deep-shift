extends "res://tests/fire_water_shore_supply_frontend_test.gd"
# Independent branch from genuine #55 pickup before any escrow is lifted.
# Exercise no-crew denial via ordinary native HUD and actual support-mode clicks.
func shore_offer()->Dictionary:
	return g.sim._field_support_offer(SOUTH,"support_station",g.sim._construction_terms(SOUTH,"support_station"))
func visible_pixel(p:Vector2i)->Vector2:
	for angle in [-.7,0.,.7,1.4,2.1,2.8,-2.8,-2.1,-1.4]:
		g.world.focus_cell(p,8.,angle);g.world.render(g.sim,0.)
		for z in [-.43,-.28,0.,.28,.43]:
			for x in [-.43,-.28,0.,.28,.43]:
				for y in [.04,.18,.42,.8,1.3,1.7]:
					var v:Vector2=g.world.cam.unproject_position(Vector3(p.x+x,y,p.y+z))
					if not Rect2(330,120,570,360).has_point(v):continue
					if g.world._pick(v)==p and g.world._pick_miner(v,g.world._pick_distance_sq)<0:return v
	return Vector2.INF
func focus_point(p:Vector2i,k:Key):
	key(k);var at:=visible_pixel(p);assert(at.is_finite(),"No visible pixel at "+str(p))
	input_click(at);g._process(0.);await process_frame
func own_board(i:int):
	var w:Dictionary=g.sim.workers[i]
	move_founder(i,SHORE);clock_until("sole founder walks to his actual mooring",func():return w.cell==SHORE and w.state=="idle",35.)
	g.world.miner_pressed.emit(i);g._process(0.);await click_action(g.hud._rapid_mode_button)
	assert(w.vehicle=="rapid_rider" and w.cell==WATER and not w.has("rapid_berth") and g.sim.rapid_rider_manual(i))
func land_again(i:int):
	var w:Dictionary=g.sim.workers[i]
	assert(w.vehicle=="rapid_rider" and w.cell==WATER and g.sim.rapid_rider_manual(i))
	key(KEY_1);g.world.vehicle_pressed.emit(i);g.world.ground_command.emit(SHORE);g._process(0.);g._update_fog()
	assert(w.vehicle=="" and w.cell==SHORE and w.rapid_berth==WATER and w.state=="idle" and not w.ferry_passenger)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	g.set_process(false);input_click(g.menu._continue_button.get_global_rect().get_center());await process_frame;g.set_process(false);g._process(0.)
	var s=g.sim;var a:=OS.get_cmdline_user_args()
	assert(g.current_id=="m19" and s.resource_priority.get("field_site_supply",false) and s.resource_priority.shore_port_crew.is_empty() and not s.finished and not s.failed and s.active_worker_count()==6)
	assert(s.structures[FIELD].powered and s.water_rescued==0 and s.rescued==0)
	var i:=founder_id();assert(i>=0);var w:Dictionary=s.workers[i];var door:Vector2i=FIELD+s.structures[FIELD].field_store_front
	var paid:int=w.get("water_paid_crystals",0);assert(paid==2 and s._route(door,s.base,false)==null and s.cells[GATE]=="wall" and s.cells[EAST_GATE]=="wall")
	if "absent" in a:
		assert(site().has("field_bill") and site().field_bill.bank==Vector2i(2,1) and site().field_bill.ground.is_empty() and site().field_bill.placed==Vector2i.ZERO and w.state=="supply_pickup" and w.cargo=="")
		var before:=Vector2i(s.ore,s.crystals);var credit:int=s.delivered_crystals;var floor:Dictionary=s.piles.duplicate(true)
		await focus_point(SOUTH,KEY_1);assert(g._selected_structure==SOUTH and g.hud._site_cancel.is_visible_in_tree() and not g.hud._site_cancel.disabled)
		input_click(g.hud._site_cancel.get_global_rect().get_center());g._process(0.);await process_frame
		assert(site().is_empty() and not s.structures.has(SOUTH) and Vector2i(s.ore,s.crystals)==before+Vector2i(2,1) and s.piles==floor and s.delivered_crystals==credit)
		switch_air(HOME_AIR);assert(s.structures[HOME_AIR].powered)
		await own_board(i)
		assert(not s.workers.any(func(k):return k.vehicle=="" and k.state!="evacuated" and not k.ferry_passenger and s._route(k.cell,door,false)!=null))
		var money:=Vector2i(s.ore,s.crystals);var fog:Dictionary=s.revealed.duplicate(true);var tick:int=s.elapsed_ticks
		assert(money.x>=2 and money.y>=1 and shore_offer().has("error") and s.single_cell_placement_preview(SOUTH,"support_station").role=="invalid")
		await focus_point(SOUTH,KEY_5)
		assert(site().is_empty() and not s.structures.has(SOUTH) and Vector2i(s.ore,s.crystals)==money and s.revealed==fog and s.piles==floor and s.elapsed_ticks==tick and s.delivered_crystals==credit)
		assert(w.vehicle=="rapid_rider" and w.cell==WATER and w.get("water_paid_crystals",0)==paid and s.active_worker_count()==6 and s.water_rescued==0 and s.pending_reinforcement.is_empty())
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.mission_id=="m19" and slot.state.workers[i].vehicle=="rapid_rider" and not slot.state.construction_sites.has(SOUTH))
		print("M19_SHORE_SUPPORT_NO_CREW_OK canceled undisbursed escrow; sole founder aboard own paid hull at ",WATER,"; visible independent depot + stock ",money," cannot build remote support without foot crew");quit();return
	if "loose_abort" in a:
		assert(site().has("field_bill") and site().field_bill_depot==FIELD and not site().field_bill.stored_crystal and s.crystals==0 and w.rapid_berth==WATER and w.state=="supply_deliver" and w.cargo=="crystal" and w.field_bill_source==SEAM)
		var bank:Vector2i=site().field_bill.bank;var credit:int=s.delivered_crystals;var before:=Vector2i(s.ore,s.crystals)
		var floor:Dictionary=s.piles.duplicate(true);var drop:Vector2i=s._miner_drop_cell(w);assert(drop!=s.NONE)
		await focus_point(SOUTH,KEY_1);assert(g.hud._site_cancel.is_visible_in_tree() and not g.hud._site_cancel.disabled)
		input_click(g.hud._site_cancel.get_global_rect().get_center());await process_frame;g._process(0.)
		assert(site().is_empty() and not s.structures.has(SOUTH) and Vector2i(s.ore,s.crystals)==before+bank and s.delivered_crystals==credit and s.crystals==0)
		var old:Dictionary=floor.get(drop,{});var now:Dictionary=s.piles[drop]
		assert(now.crystal==int(old.get("crystal",0))+1 and int(now.get("return_crystal",0))==int(old.get("return_crystal",0)) and w.cargo=="" and w.rapid_berth==WATER)
		key(KEY_F5);assert(Save.read_slot().state.piles==s.piles and not Save.read_slot().state.construction_sites.has(SOUTH))
		print("M19_SHORE_SUPPORT_MIXED_CANCEL_OK undisbursed bank refunded ",bank," actual fresh crystal dropped at ",drop," with no refund marker or delivery credit");quit();return
	if "loose_finish" in a:
		assert(site().has("field_bill") and site().field_bill_depot==FIELD and not site().field_bill.stored_crystal and s.crystals==0 and s.structures[HOME_AIR].powered and w.rapid_berth==WATER)
		var credit:int=s.delivered_crystals;var ore:int=s.ore;var pickups:Array=[]
		s.resource_handled.connect(func(c,p):if c=="pickup_crystal":pickups.append(p))
		clock_until("all remaining mixed shore materials physically delivered",func():return s.structures.get(SOUTH,{}).get("powered",false),95.)
		assert(s.crystals==0 and s.ore==ore and s.delivered_crystals==credit and not s.finished and not s.failed and s._route(door,s.base,false)==null and w.vehicle=="" and w.rapid_berth==WATER)
		assert(s.piles.get(SEAM,{}).get("crystal",0)==0 and pickups in [[],[SEAM]])
		print("M19_SHORE_SUPPORT_MIXED_FINISHED_OK genuine loose crystal consumed by physical construction after cold, stock remains0 and delivery credit unchanged ",credit);quit();return
	assert(w.vehicle=="rapid_rider" and w.cell==WATER and s.structures[HOME_AIR].powered and site().is_empty() and not s.structures.has(SOUTH))
	if "return" in a:
		var cash:=Vector2i(s.ore,s.crystals);var credit:int=s.delivered_crystals
		land_again(i);assert(shore_offer().get("depot")==FIELD)
		await focus_point(SOUTH,KEY_5);assert(site().field_bill.bank==Vector2i(2,1) and site().field_bill_depot==FIELD and Vector2i(s.ore,s.crystals)==cash-Vector2i(2,1))
		clock_until("legal disembarkation restores actual local physical supply",func():return s.structures.get(SOUTH,{}).get("powered",false),95.)
		assert(w.state=="idle" and w.rapid_berth==WATER and w.vehicle=="" and w.get("water_paid_crystals",0)==paid and s.delivered_crystals==credit and not s.finished and not s.failed and s._route(door,s.base,false)==null)
		print("M19_SHORE_SUPPORT_RELANDED_OK legal re-entry from same hull restores 3 actual local deliveries, no further boat purchase or rescue");quit();return
	assert("loose" in a)
	if "loose" in a:
		assert(s.crystals==1 and s.ore>=4)
		# Spend the last actual banked crystal on a separate legal west-bank
		# support station while old oxygen support stays on. No edited funds.
		var west:=Vector2i(-1,-1)
		for p:Vector2i in [Vector2i(3,7),Vector2i(3,9),Vector2i(2,9),Vector2i(1,8),Vector2i(4,9),Vector2i(1,7),Vector2i(1,6)]:
			if s.single_cell_placement_preview(p,"support_station").get("role","")=="valid" and s._route(p,s.base,false)!=null and visible_pixel(p).is_finite():west=p;break
		assert(west!=s.NONE,"No actual free connected western station site")
		await focus_point(west,KEY_5);assert(s.structures.get(west,{}).get("powered",false) and s.ore>=2 and s.crystals==0 and s.structures[HOME_AIR].powered)
		land_again(i)
		# Pause only the normal mineral collection job, keeping actual mining
		# and construction independent and active.
		if s.job_enabled("haul"):
			if not g.hud._job_rows["haul"][0].is_visible_in_tree():
				input_click(g.hud._job_disclosure.get_global_rect().get_center());await process_frame
			await click_action(g.hud._job_rows["haul"][0])
		assert(not s.job_enabled("haul"))
		var credit:int=s.delivered_crystals
		await focus_point(SEAM,KEY_1)
		clock_until("true local founder physically excavates the east crystal",func():return s.piles.get(SEAM,{}).get("crystal",0)>0 and s.workers[i].state=="idle",80.)
		assert(s.crystals==0 and s.delivered_crystals==credit and w.vehicle=="" and w.rapid_berth==WATER and s._route(SEAM,s.base,false)==null)
		var before:=Vector2i(s.ore,s.crystals);var fog:Dictionary=s.revealed.duplicate(true)
		assert(shore_offer().get("bill",{}).get("ground",{})=={SEAM:Vector2i(0,1)})
		await focus_point(SOUTH,KEY_5)
		assert(site().field_bill.bank==Vector2i(2,0) and site().field_bill.ground=={SEAM:Vector2i(0,1)} and site().field_bill_depot==FIELD and not site().field_bill.stored_crystal)
		assert(s.revealed==fog and Vector2i(s.ore,s.crystals)==before-Vector2i(2,0))
		clock_until("loose east crystal or actual warehouse ore in transit",func():return w.state=="supply_deliver" and w.supply_site==SOUTH,35.)
		assert(w.field_bill_source in [SEAM,door] and s.crystals==0 and s.delivered_crystals==credit)
		key(KEY_F5);assert(Save.read_slot().state.construction_sites[SOUTH].field_bill_depot==FIELD)
		print("M19_SHORE_SUPPORT_MIXED_FUNDING_OK western real spend leaves bank zero EC; genuine east mineral and two stored ore committed, saved with ",w.cargo," source ",w.field_bill_source);quit();return
