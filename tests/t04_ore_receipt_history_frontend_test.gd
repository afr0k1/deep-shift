extends "res://tests/t04_standard_camera_lesson.gd"
const Slot=preload("res://game/mission_save.gd")
func go():
	root.size=Vector2i(1280,720);captures=false
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:
		await launch_lesson(3)
		assert(g.sim.expedition_ore_delivered()==0 and g.sim.expedition_buildings_completed()==0)
		for order in [[Vector2i(1,3),KEY_2],[Vector2i(1,2),KEY_3],[PAD,KEY_4],[AIR,KEY_5]]:
			cell(order[0],order[1])
		cell(AIR,KEY_1);await press(g.hud._transport_action)
		clock_until("driver trained",func():return g.sim.workers.any(func(w):return w.get("driver",false)),40.)
		cell(PAD,KEY_T);clock_until("truck ready",func():return g.sim.workers.any(func(w):return w.vehicle=="small_truck"),40.)
		var truck:int=g.sim.workers.find_custom(func(w):return w.vehicle=="small_truck")
		assert(g.sim.expedition_ore_delivered()==0 and g.sim.expedition_buildings_completed()==3)
		g.hud.priority_requested.emit("prioritize_haul")
		for c in [Vector2i(9,2),Vector2i(10,2),Vector2i(9,3),Vector2i(10,3)]:cell(c,KEY_1)
		clock_until("unclaimed mixed freight",func():return g.sim.piles.size()>=3,50.)
		await press(g.hud._auto_button);assert(g.sim.auto_collect)
		clock_until("two loaded minerals, still in field",func():return g.sim.workers[truck].cargo_units.size()==2,65.)
		assert(g.sim.workers[truck].cargo_units==["ore","crystal"] and g.sim.truck_delivered==0 and g.sim.expedition_ore_delivered()==0)
		key(KEY_F5)
		assert(Slot.read_slot().state.workers[truck].cargo_units==["ore","crystal"])
		print("T04_ORE_HISTORY_PRELOAD_F5_OK stored ore=",g.sim.ore," history=",g.sim.expedition_ore_delivered()," buildings=",g.sim.expedition_buildings_completed());quit();return
	g=Game.instantiate();root.add_child(g);await process_frame
	var previous:=Slot.read_slot()
	input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame;g._process(0.)
	var s=g.sim;assert(g.current_id=="t04")
	var history:int=s.expedition_ore_delivered()
	var buildings:int=s.expedition_buildings_completed()
	if "receipt-cold" in a:
		assert(history==1 and buildings==3 and s.truck_delivered==2)
		print("T04_ORE_HISTORY_RECEIPT_COLD_OK history=",history," buildings=",buildings);quit();return
	assert(history==0 and buildings==3)
	var id:int=s.workers.find_custom(func(w):return w.vehicle=="small_truck");assert(id>=0)
	var w:Dictionary=s.workers[id];var field:Array=[];var depot:Array=[];var sounds:Array=[]
	s.truck_field_unloaded.connect(func(i,units,t):field.append([i,units.duplicate(),t]))
	s.truck_unloaded.connect(func(i,units,t):depot.append([i,units.duplicate(),t]))
	s.mechanism_audio_event.connect(func(c,p):if c=="truck_dump":sounds.append(p))
	if "collect" in a:
		assert(w.state=="truck_field_tipping" and w.progress>0. and w.field_dump_contents==["ore","crystal"] and w.cargo_units.is_empty() and not s.auto_collect and s.truck_delivered==0)
		g.world.render(s,0.);assert(g.world.fleets[id].find_child("TipBed",true,false).rotation.x<-.35)
		var pauses:Array=s._paused_piles.keys().filter(func(v):return s.piles[v].ore==1 and s.piles[v].crystal==1)
		assert(pauses.size()==1)
		var pos:Vector2i=pauses[0];var cash:=[s.ore,s.crystals,s.delivered_crystals]
		for step in 90:g._process(1./30.)
		assert(s.piles[pos].ore==1 and s.piles[pos].crystal==1 and s.truck_delivered==0 and field.is_empty() and sounds.is_empty())
		g.world.focus_cell(pos,8.,-.7);g.world.render(s,0.);g.hud.select_mode("collect");cell(pos,KEY_NONE)
		clock_until("recollect the two tipped resources",func():return w.cargo_units.size()==2,40.)
		assert(not s.piles.has(pos) and s.truck_delivered==0 and s.expedition_ore_delivered()==history and s.expedition_buildings_completed()==buildings)
		clock_until("two actual mineral deliveries from the field",func():return s.truck_delivered>=2,40.)
		assert(s.truck_delivered==2 and depot.size()==1 and depot[0][1].count("ore")==1 and depot[0][1].count("crystal")==1 and sounds==[s.base] and field.is_empty())
		assert([s.ore,s.crystals,s.delivered_crystals]==[cash[0]+1,cash[1]+1,cash[2]+1] and not s.finished and g.world.lesson_display_cell==DOCK)
		assert(s.expedition_ore_delivered()==history+1 and s.expedition_buildings_completed()==buildings)
		key(KEY_F5)
		print("T04_ORE_HISTORY_RECEIPT_OK field minus and reload unchanged; one physical depot ore gives ",history," → ",s.expedition_ore_delivered(),"; buildings unchanged ",buildings)
		if "full" in a:await water_and_flight();return
		quit();return
	if "tip" in a:
		assert(w.state=="truck_field_unload" and w.pos==previous.state.workers[id].pos and w.cargo_units==["ore","crystal"])
		var pos:Vector2i=w.target;var here:Dictionary=s.piles.get(pos,{"ore":0,"crystal":0}).duplicate()
		var cash:=[s.ore,s.crystals,s.truck_delivered,s.delivered_crystals]
		key(KEY_SPACE);for k in 45:g._process(1./30.)
		assert(w.pos==previous.state.workers[id].pos and field.is_empty());key(KEY_SPACE)
		clock_until("truck tips after finishing this exact edge",func():return not field.is_empty(),5.)
		assert(w.cell==pos and w.pos==Vector2(pos) and w.cargo_units.is_empty() and w.cargo=="" and s._paused_piles.has(pos) and s.expedition_ore_delivered()==history and s.expedition_buildings_completed()==buildings)
		assert(s.piles[pos].ore==here.ore+1 and s.piles[pos].crystal==here.crystal+1 and not s.piles[pos].has("return_crystal"))
		assert([s.ore,s.crystals,s.truck_delivered,s.delivered_crystals]==cash and depot.is_empty() and sounds==[pos] and field.size()==1 and field[0][1]==["ore","crystal"])
		g.world.render(s,.05);assert(g.world.fleets[id].get_meta("dump_units",[])==["ore","crystal"])
		var tip:Node3D=g.world.fleets[id].find_child("TipBed",true,false);clock_until("bed visibly tips in scene",func():return tip.rotation.x<-.35,2.)
		assert(w.state=="truck_field_tipping" and w.cell==pos and field.size()==1 and depot.is_empty())
		key(KEY_F5);var after:=Slot.read_slot();assert(after.state._paused_piles.has(pos) and after.state.workers[id].state=="truck_field_tipping")
		for invalid in [[],["stud"],["ore","ore","ore","ore"]]:
			var bad:=after.duplicate(true);bad.state.workers[id].field_dump_contents=invalid;assert(Slot._prepare(bad).is_empty())
		print("T04_ORE_HISTORY_COLD_TIPPED_OK cell=",pos," history=",s.expedition_ore_delivered()," no storage or objective credit");quit();return
	assert(w.cargo_units==["ore","crystal"] and s.truck_delivered==0 and w.state=="collecting" and s.truck_loading_remaining(w)>0.)
	g.world.focus_cell(w.cell,8.,-.7);g.world.render(s,0.);select_actor("vehicle",id);await process_frame;g._process(0.)
	var b:Button=g.hud._vehicle_action
	assert(b.is_visible_in_tree() and b.disabled and b.text=="Погрузка")
	g.hud.truck_field_unload_requested.emit();assert(w.cargo_units.size()==2 and field.is_empty())
	if "claim" not in a:
		assert(s.auto_collect);input_click(g.hud._auto_button.get_global_rect().get_center());await process_frame
		assert(not s.auto_collect and w.state=="hauling" and w.cargo_units.size()==2)
	clock_until("moving bed ready for a deliberate field order",func():return w.pos.distance_to(Vector2(w.cell))>.12 and s.truck_field_unload_status(id)=="ready",10.)
	var origin:Vector2=w.pos;var next:Vector2i=w.path.front();var old_claim:Vector2i=w.pile_cell
	var snapshot:=[s.truck_delivered,s.ore,s.crystals,w.cargo_units.duplicate(),s.piles.duplicate(true)]
	assert(b.is_visible_in_tree() and not b.disabled and b.text=="Выгрузить" and g.hud._vehicle_info.text=="В кузове: 2/3")
	key(KEY_SPACE);input_click(b.get_global_rect().get_center());await process_frame;assert(w.pos==origin and w.state!="truck_field_unload");key(KEY_SPACE)
	input_click(b.get_global_rect().get_center());await process_frame;g._process(0.)
	assert(w.pos==origin and w.state=="truck_field_unload" and w.path==[next] and w.pile_cell==Sim.NONE and w.pile_kind=="" and b.disabled and b.text=="Остановка")
	input_click(b.get_global_rect().get_center());await process_frame;assert(field.is_empty() and snapshot==[s.truck_delivered,s.ore,s.crystals,w.cargo_units,s.piles])
	key(KEY_F5);var slot:=Slot.read_slot();assert(slot.mission_id=="t04" and slot.state.workers[id].pos==origin and slot.state.workers[id].state=="truck_field_unload")
	for issue in ["target","extra_edge","wrong_cargo","wrong_vehicle","claim","not_adjacent","loaded_contact"]:
		var x:Dictionary=slot.duplicate(true);var q:Dictionary=x.state.workers[id]
		match issue:
			"target":q.target=s.base
			"extra_edge":q.path.append(s.base)
			"wrong_cargo":q.cargo="crystal"
			"wrong_vehicle":q.vehicle="small_digger"
			"claim":q.pile_cell=old_claim if old_claim!=Sim.NONE else w.cell;q.pile_kind="ore"
			"not_adjacent":q.path=[s.base];q.target=s.base
			"loaded_contact":q.progress=.5
		assert(Slot._prepare(x).is_empty())
	assert(s.expedition_ore_delivered()==history and s.expedition_buildings_completed()==buildings)
	print("T04_ORE_HISTORY_COLD_PENDING_OK pos=",origin," retained; target=",next," ore history=",history);quit()
