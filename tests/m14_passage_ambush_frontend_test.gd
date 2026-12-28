extends "res://tests/m09_ice_pusher_escort_frontend_test.gd"
const FIRST_DEN:=Vector2i(14,6)
const SECOND_DEN:=Vector2i(18,11)
func go():
	root.size=Vector2i(1280,720);captures=false;g=Game.instantiate();root.add_child(g);await process_frame
	var a:=OS.get_cmdline_user_args()
	if "fresh" in a:await launch_row(13,true)
	else:input_click(g.menu._continue_button.get_global_rect().get_center());g.set_process(false);await process_frame
	g.set_process(false);g._process(0.);var s=g.sim
	assert(g.current_id=="m14" and s.monster_kind=="lava")
	for size in [Vector2i(1280,720),Vector2i(800,480)]:
		root.size=size;await process_frame
		key(KEY_F4);assert(g.paused and g.pause_menu.reading_brief and g.pause_menu._brief_text.text.contains("между потоками лавы")==s.resource_priority.has("passage_lava"))
		key(KEY_F4);assert(not g.paused)
	root.size=Vector2i(1280,720);await process_frame
	if "old" in a:
		assert(not s.resource_priority.has("passage_lava") and s.monsters.size()==2 and s.monsters.all(func(m):return m.state=="warning" and m.warning>17.))
		if "fresh" in a:key(KEY_F5);assert(Save.read_slot().state.monsters==s.monsters);print("ORIGINAL_PRE_PASSAGE_SLOT ",s.elapsed_ticks," ",s.monsters.map(func(m):return m.den));quit();return
		clock_until("old unopened mission clock releases both lava actors",func():return s.monsters.all(func(m):return m.state=="roaming"),35.)
		assert(s.elapsed_ticks==540 and not s.revealed.has(FIRST_DEN) and not s.revealed.has(SECOND_DEN) and not s.revealed.has(s.base))
		print("HISTORICAL_M14_TIMER_UNCHANGED t=",s.elapsed_ticks);quit();return
	var south:bool="south" in a
	var first:=Vector2i(10,13) if south else Vector2i(10,7);var second:=Vector2i(19,13) if south else Vector2i(19,6)
	var heard:Array=[];s.threat_dispatch.connect(func(kind,site,creature,actor):heard.append([g.sim.elapsed_ticks,kind,site,creature,g.sim.revealed.has(Vector2i(Vector2(actor.pos).round()))]))
	if "fresh" in a:
		assert(s.monsters.is_empty() and s.resource_priority.passage_lava==0)
		if south:
			clock_until("past the historical time in the still-sealed west chamber",func():return s.elapsed_ticks>=600,28.)
			assert(s.monsters.is_empty() and heard.is_empty() and not s.revealed.has(s.base) and not g._threat_notices.has("monster"))
			await click_map(Vector2i(4,12))
			clock_until("physical late exit from the starting chamber",func():return s.cells[Vector2i(4,12)] in ["floor","rubble"],35.)
		else:
			await route_to(0,Vector2i(7,7));clock_until("one miner escapes the still open west route",func():return s.workers[0].cell==Vector2i(7,7),20.)
		await click_map(first);clock_until("first divide opened by an adjacent driller",func():return s.cells[first] in ["floor","rubble"],35.)
		assert(s.monsters.is_empty() and heard.is_empty() and s.resource_priority.passage_lava==0 and s.revealed.has(FIRST_DEN) and s.workers.all(func(w):return w.cell!=first))
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.resource_priority.passage_lava==0 and slot.state.monsters.is_empty())
		for bad in [-1,3,true,"1"]:
			var edit:=slot.duplicate(true);edit.state.resource_priority.passage_lava=bad;assert(Save._prepare(edit).is_empty())
		var missing:=slot.duplicate(true);missing.state.resource_priority.erase("passage_lava");assert(Save._prepare(missing).is_empty())
		print("M14_PASSAGE_OPENED_NOT_ENTERED_F5 ",a," first=",first," t=",s.elapsed_ticks," den surveyed, no actor / radio");quit();return
	assert(s.get("oxygen_remaining")>0. and not s.finished and not s.failed)
	if "first" in a:
		assert(s.resource_priority.passage_lava==0 and s.monsters.is_empty() and s.revealed.has(FIRST_DEN))
		# Watch a surveyed but empty den for longer than the old entire timer.
		var until:int=s.elapsed_ticks+550
		clock_until("a surveyed empty den remains empty without a crossing",func():return s.elapsed_ticks>=until,25.)
		assert(s.monsters.is_empty() and not g._threat_notices.has("monster"))
		var i:int=s.workers.find_custom(func(w):return w.state=="idle" and s._route(w.cell,first,false,false,false,true)!=null)
		assert(i>=0);await route_to(i,first)
		clock_until("miner actually stands on first gate",func():return s.workers[i].cell==first,28.)
		clock_until("first physical crossing arms exactly one real den",func():return s.monsters.size()==1,1.)
		assert(s.resource_priority.passage_lava==1 and s.monsters[0].den==FIRST_DEN and s.monsters[0].state=="warning" and not g._threat_notices.has("monster") and heard.is_empty())
		steps(45);key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters==s.monsters and slot.state.resource_priority.passage_lava==1)
		var d:=slot.duplicate(true);d.state.monsters.append(d.state.monsters[0].duplicate(true));assert(Save._prepare(d).is_empty())
		d=slot.duplicate(true);d.state.monsters[0].den=SECOND_DEN;assert(Save._prepare(d).is_empty())
		print("M14_FIRST_PHYSICAL_CROSSING_F5 ",a," at=",first," real miner=",i," t=",s.elapsed_ticks," warning left=",s.monsters[0].warning);quit();return
	if "second" in a:
		var old:=Save.read_slot();assert(s.monsters==old.state.monsters and s.resource_priority.passage_lava==1)
		var stamp:int=s.elapsed_ticks;key(KEY_SPACE);steps(60);assert(s.elapsed_ticks==stamp and s.monsters==old.state.monsters);key(KEY_SPACE)
		clock_until("exact first real emergence after resume",func():return not heard.is_empty(),27.)
		assert(heard.size()==1 and heard[0][2]==FIRST_DEN and heard[0][4] and g._threat_notices.monster.count==1 and s.monsters.size()==1)
		key(KEY_1);await click_map(second);clock_until("second passage opens, foot has not entered",func():return s.cells[second] in ["floor","rubble"],35.)
		assert(s.resource_priority.passage_lava==1 and s.monsters.size()==1 and s.revealed.has(s.base) and s.crystals<20 and not s.finished)
		var i:int=s.workers.find_custom(func(w):return w.state=="idle" and s._route(w.cell,second,false,false,false,true)!=null)
		assert(i>=0);await route_to(i,second)
		clock_until("miner physically passes second divide",func():return s.monsters.size()==2,35.)
		assert(s.resource_priority.passage_lava==2 and s.monsters[1].den==SECOND_DEN and s.monsters[1].state=="warning" and s.workers[i].cell==second)
		key(KEY_F5);var slot:=Save.read_slot();assert(slot.state.monsters==s.monsters and slot.state.resource_priority.passage_lava==2)
		print("M14_SECOND_PHYSICAL_CROSSING_F5 ",a," at=",second," real miner=",i," t=",s.elapsed_ticks," first radio=",heard);quit();return
	assert("last" in a and s.resource_priority.passage_lava==2 and s.monsters.size()==2)
	clock_until("second real emergence",func():return heard.any(func(e):return e[2]==SECOND_DEN),25.)
	assert(heard.filter(func(e):return e[2]==SECOND_DEN).size()==1 and s.monsters.size()==2 and s.monsters[0].den==FIRST_DEN)
	print("M14_TWO_GENUINE_WAVES_COLD_OK ",a," events=",heard," count=",s.monsters.size()," air=",s.oxygen_remaining);quit()
